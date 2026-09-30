import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/services/fake_device_health_service.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';
import 'package:reunitool_mobile/features/home/screens/home_operational_screen.dart';

/// Appareil simulé configurable pour tester les pannes matérielles et refus d'enregistrement
class ControllableAudioDevice extends SimulatedAudioDevice {
  bool failOnStart;

  ControllableAudioDevice({
    this.failOnStart = false,
  });

  @override
  Future<void> start({required String path}) async {
    if (failOnStart) {
      throw Exception('OS Audio Recorder error: Audio server busy (code 0xDEAD).');
    }
    await super.start(path: path);
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 3.7 - Validate Start Meeting Now Real Capture Handoff (Epic 3 : Governance)', () {
    late Directory tempDir;
    late String dbPath;
    late String storageDir;
    late LocalManifestDatabase manifestDb;
    late ControllableAudioDevice audioDevice;
    late FakeDeviceHealthService healthService;
    late FakeMeetingRepository repository;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('reunitool_ticket_3_7_test_');
      dbPath = '${tempDir.path}/manifest_handoff.db';
      storageDir = '${tempDir.path}/audio_storage';

      manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);

      audioDevice = ControllableAudioDevice();
      healthService = FakeDeviceHealthService();

      repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: audioDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(milliseconds: 1500),
        deviceHealthService: healthService,
      );
    });

    tearDown(() async {
      healthService.dispose();
      await repository.dispose();
      if (manifestDb.isOpen) {
        await manifestDb.close();
      }
      if (await tempDir.exists()) {
        try {
          await tempDir.delete(recursive: true);
        } catch (_) {}
      }
    });

    group('Périmètre & Raccordement Bout en Bout (StartMeetingNow -> ResilientCaptureEngine)', () {
      test('AC-1: StartMeetingNow connects to ResilientCaptureEngine and establishes observed local persistence', () async {
        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-nominal-001',
          sourceType: CaptureSourceType.mobileMic,
        );

        // 1. Démarrage de la séance
        final session = await repository.startMeetingNow(command);

        // 2. Vérification des propriétés de la session retournée
        expect(session.status, equals(MeetingSessionStatus.active));
        expect(session.isActive, isTrue);
        expect(session.captureSources.length, equals(1));

        final source = session.captureSources.first;
        expect(source.metadata['offlineFirst'], isTrue);
        expect(source.metadata['observedPersistence'], isTrue);
        expect(source.adapterDescriptor, contains('Local Audio Manifest Recorder'));

        // 3. Vérification du moteur de capture raccordé
        final engine = repository.captureEngine;
        expect(engine, isNotNull);
        expect(engine!.isRecording, isTrue);
        expect(engine.activeSession, isNotNull);
        expect(engine.activeSession!.sessionId, equals(session.id));
        expect(engine.activeSession!.meetingId, equals('mtg-101'));

        // 4. Vérification de la persistance observée au manifest SQLite (ActiveCaptureSession)
        final activeInDb = await manifestDb.getActiveSession();
        expect(activeInDb, isNotNull);
        expect(activeInDb!.sessionId, equals(session.id));
        expect(activeInDb.currentChunkIndex, equals(0));

        // 5. Vérification du premier fichier audio physique initialisé sur le disque
        final firstChunkFile = File(activeInDb.currentChunkFilePath);
        expect(firstChunkFile.existsSync(), isTrue);
        expect(firstChunkFile.lengthSync(), greaterThanOrEqualTo(4)); // Header audio initial
      });

      test('AC-2: Retry strictly idempotent on same key or same active meeting without duplicate capture', () async {
        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-retry-002',
          sourceType: CaptureSourceType.mobileMic,
        );

        final session1 = await repository.startMeetingNow(command);
        expect(session1.status, equals(MeetingSessionStatus.active));

        // Deuxième appel avec la même clé d'idempotence
        final session2 = await repository.startMeetingNow(command);
        expect(session2.id, equals(session1.id));
        expect(session2.startedAt, equals(session1.startedAt));

        // Troisième appel avec une clé différente mais sur la même réunion active
        const commandDifferentKey = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-different-key',
          sourceType: CaptureSourceType.mobileMic,
        );
        final session3 = await repository.startMeetingNow(commandDifferentKey);
        expect(session3.id, equals(session1.id));

        // Vérifier que le moteur est toujours en train d'enregistrer la session unique
        expect(repository.captureEngine!.activeSession!.sessionId, equals(session1.id));
      });

      test('AC-3: Conclude session cleanly seals final in-flight chunk, updates SQLite manifest, and stops engine', () async {
        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-conclude-003',
        );

        final session = await repository.startMeetingNow(command);

        // Laisser tourner un instant pour produire des octets audio
        await Future.delayed(const Duration(milliseconds: 250));

        // Clôture officielle de la séance
        final concluded = await repository.concludeSession(session.id);

        expect(concluded.status, equals(MeetingSessionStatus.concluded));
        expect(concluded.endedAt, isNotNull);

        // Le moteur de captation est arrêté proprement
        expect(repository.captureEngine!.isRecording, isFalse);
        expect(repository.captureEngine!.activeSession, isNull);

        // Vérifier la mise à jour au manifeste SQLite
        final activeInDb = await manifestDb.getActiveSession();
        expect(activeInDb, isNull); // L'entrée de session active est purgée

        final dbSession = await manifestDb.getMeetingSession(session.id);
        expect(dbSession, isNotNull);
        expect(dbSession!.status, equals(MeetingSessionStatus.concluded));

        // Vérifier les chunks scellés avec hash SHA-256
        final chunks = await repository.getSessionChunks(session.id);
        expect(chunks, isNotEmpty);
        final lastChunk = chunks.last;
        expect(lastChunk.sha256, matches(r'^[a-f0-9]{64}$'));
        expect(lastChunk.byteLength, greaterThan(0));

        // Vérification de l'intégrité cryptographique sur disque
        final chunkFile = File(lastChunk.localFilePath!);
        expect(chunkFile.existsSync(), isTrue);
        final diskBytes = chunkFile.readAsBytesSync();
        final expectedHash = sha256.convert(diskBytes).toString();
        expect(lastChunk.sha256, equals(expectedHash));
      });
    });

    group('Robustesse, Gardes & Gestion Honnête des Refus', () {
      test('Refusal 1: Microphone permission denied throws MicrophonePermissionDeniedException without state mutation', () async {
        audioDevice.permissionGranted = false;

        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-perm-denied',
        );

        expect(
          () => repository.startMeetingNow(command),
          throwsA(isA<MicrophonePermissionDeniedException>()),
        );

        // Aucun état pollué ou session créée
        final active = await repository.getActiveSession('mtg-101');
        expect(active, isNull);

        final activeInDb = await manifestDb.getActiveSession();
        expect(activeInDb, isNull);

        expect(repository.captureEngine!.isRecording, isFalse);
      });

      test('Refusal 2: Hardware safety critical (battery/storage) throws DeviceHealthBlockedException without mutation', () async {
        // Simuler batterie critique (3% sans chargeur)
        healthService.updateHealth(
          batteryLevel: 0.03,
          isCharging: false,
          freeStorageBytes: 10 * 1024 * 1024 * 1024,
        );
        expect(healthService.isBlocked, isTrue);

        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-health-blocked',
        );

        expect(
          () => repository.startMeetingNow(command),
          throwsA(isA<DeviceHealthBlockedException>()),
        );

        final active = await repository.getActiveSession('mtg-101');
        expect(active, isNull);
        expect(repository.captureEngine!.isRecording, isFalse);
      });

      test('Refusal 3: Unsupported device profile throws UnsupportedDeviceException without mutation', () async {
        final unsuppRepo = FakeMeetingRepository(
          manifestDb: manifestDb,
          audioCaptureDevice: audioDevice,
          baseStorageDirectory: storageDir,
          deviceProfile: DeviceProfile.androidLegacyApi29Unsupported(),
        );

        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-unsupported-device',
        );

        expect(
          () => unsuppRepo.startMeetingNow(command),
          throwsA(isA<UnsupportedDeviceException>()),
        );

        final active = await unsuppRepo.getActiveSession('mtg-101');
        expect(active, isNull);
      });

      test('Refusal 4: OS Audio Recorder unavailable rolls back state cleanly without ghost artifacts', () async {
        audioDevice.failOnStart = true;

        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-3-7-os-recorder-busy',
        );

        expect(
          () => repository.startMeetingNow(command),
          throwsA(isA<AudioRecorderUnavailableException>()),
        );

        // Aucune session fantôme dans le manifest SQLite
        final activeInDb = await manifestDb.getActiveSession();
        expect(activeInDb, isNull);

        // Aucun état actif dans le repository
        final activeSession = await repository.getActiveSession('mtg-101');
        expect(activeSession, isNull);

        expect(repository.captureEngine!.isRecording, isFalse);
      });
    });

    group('UI Journey: SCR-M01 HomeOperationalScreen', () {
      Future<void> settleScreen(WidgetTester tester) async {
        for (int i = 0; i < 20; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 20));
          if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
            break;
          }
        }
      }

      Future<void> waitForCaptureStart(WidgetTester tester) async {
        for (int i = 0; i < 80; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 50));
          if (find.textContaining('Enregistrement de séance initialisé').evaluate().isNotEmpty) {
            break;
          }
        }
      }

      Future<void> waitForConclusion(WidgetTester tester) async {
        for (int i = 0; i < 80; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 50));
          if (find.textContaining('Séance clôturée avec succès').evaluate().isNotEmpty) {
            break;
          }
        }
      }

      Future<void> pumpAsync(WidgetTester tester, [Duration duration = const Duration(milliseconds: 50)]) async {
        await tester.runAsync(() => Future.delayed(duration));
        await tester.pump(duration);
      }

      testWidgets('SCR-M01: Start Meeting Now establishes observed persistence, never displays recording before confirmation, and concludes cleanly', (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: HomeOperationalScreen(
              repository: repository,
              deviceHealthService: healthService,
            ),
          ),
        );
        await settleScreen(tester);

        // 1. État initial : bouton "DÉMARRER MAINTENANT" présent
        final startBtnFinder = find.byKey(const Key('btn_start_meeting_now'));
        expect(startBtnFinder, findsOneWidget);
        expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);

        // L'UI ne doit PAS afficher "SÉANCE ACTIVE" avant démarrage
        expect(find.textContaining('STATUT OFFICIEL : SÉANCE ACTIVE'), findsNothing);
        expect(find.byKey(const Key('badge_offline_capture_active')), findsNothing);

        // 2. Action : Démarrer la séance
        await tester.ensureVisible(startBtnFinder);
        await tester.tap(startBtnFinder);
        // Attente déterministe que le moteur de captation confirme l'enregistrement et la persistance observée
        await waitForCaptureStart(tester);

        // 3. Persistance observée confirmée :
        // Le SnackBar avec confirmation explicite de persistance observée est affiché
        expect(find.textContaining('Enregistrement de séance initialisé (Captation locale active • Persistance observée)'), findsOneWidget);

        // La carte de réunion affiche désormais le statut officiel actif
        expect(find.textContaining('STATUT OFFICIEL : SÉANCE ACTIVE'), findsOneWidget);

        // Le badge de persistance locale est affiché avec sa mention explicite
        expect(find.byKey(const Key('badge_offline_capture_active')), findsOneWidget);
        expect(find.textContaining('Persistance observée au manifeste local SQLite (1er segment actif)'), findsOneWidget);

        // Le bouton est devenu "REPRENDRE LA SÉANCE EN COURS"
        expect(find.text('REPRENDRE LA SÉANCE EN COURS'), findsOneWidget);

        // Le bouton de marquage Assisted Console (SCR-M03) est disponible
        expect(find.byKey(const Key('btn_home_assisted_console')), findsOneWidget);

        // 4. Clôture de la séance depuis le bouton de clôture
        final concludeBtnFinder = find.byKey(const Key('btn_conclude_session'));
        expect(concludeBtnFinder, findsOneWidget);
        await tester.ensureVisible(concludeBtnFinder);
        ScaffoldMessenger.of(tester.element(concludeBtnFinder)).clearSnackBars();
        await tester.pump();
        await tester.tap(concludeBtnFinder);
        await waitForConclusion(tester);

        expect(find.textContaining('Séance clôturée avec succès'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('SCR-M01: Denial (Microphone Denied) honestly alerts user and NEVER shows active recording', (WidgetTester tester) async {
        audioDevice.permissionGranted = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: HomeOperationalScreen(
              repository: repository,
              deviceHealthService: healthService,
            ),
          ),
        );
        await settleScreen(tester);

        final startBtnFinder = find.byKey(const Key('btn_start_meeting_now'));
        expect(startBtnFinder, findsOneWidget);
        await tester.ensureVisible(startBtnFinder);
        await tester.tap(startBtnFinder);
        await pumpAsync(tester, const Duration(milliseconds: 300));

        // L'UI doit présenter honnêtement l'erreur de microphone
        expect(find.textContaining('autorisation d\'accès au microphone non accordée'), findsOneWidget);

        // RÈGLE STRICTE UX : L'UI ne doit JAMAIS afficher "SÉANCE ACTIVE" ni badge d'enregistrement actif
        expect(find.textContaining('STATUT OFFICIEL : SÉANCE ACTIVE'), findsNothing);
        expect(find.byKey(const Key('badge_offline_capture_active')), findsNothing);
        expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('SCR-M01: Hardware blocked (storage/battery) disables start button and displays warning reason', (WidgetTester tester) async {
        healthService.updateHealth(
          batteryLevel: 0.04,
          isCharging: false,
          freeStorageBytes: 10 * 1024 * 1024 * 1024,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: HomeOperationalScreen(
              repository: repository,
              deviceHealthService: healthService,
            ),
          ),
        );
        await settleScreen(tester);

        // Le bouton affiche le blocage et est désactivé
        final startBtnFinder = find.byKey(const Key('btn_start_meeting_now'));
        expect(startBtnFinder, findsOneWidget);
        expect(find.text('DÉMARRAGE BLOQUÉ (SÉCURITÉ MATÉRIELLE)'), findsOneWidget);

        final elevatedBtn = tester.widget<ElevatedButton>(startBtnFinder);
        expect(elevatedBtn.onPressed, isNull);

        // L'explication explicite est affichée
        expect(find.byKey(const Key('text_start_blocked_reason')), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    });
  });
}
