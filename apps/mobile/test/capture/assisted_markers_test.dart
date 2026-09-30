import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/services/fake_device_health_service.dart';
import 'package:reunitool_mobile/core/services/feature_flag_service.dart';
import 'package:reunitool_mobile/core/services/media_sync_backend.dart';
import 'package:reunitool_mobile/core/services/resilient_capture_engine.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';
import 'package:reunitool_mobile/features/home/screens/home_operational_screen.dart';
import 'package:reunitool_mobile/features/session/screens/poc1_harness_screen.dart';
import 'package:reunitool_mobile/features/session/widgets/assisted_marker_drawer.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 4.6 - Assisted markers (Epic 4 : Resilient Mobile Capture & Sync)', () {
    late Directory tempDir;
    late String dbPath;
    late String storageDir;
    late LocalManifestDatabase manifestDb;
    late SimulatedAudioDevice simulatedDevice;
    late FakeDeviceHealthService healthService;
    late FeatureFlagService featureFlags;
    late FakeMediaSyncBackend syncBackend;
    late FakeMeetingRepository repository;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('reunitool_assisted_markers_test_');
      dbPath = '${tempDir.path}/test_manifest.db';
      storageDir = '${tempDir.path}/audio_storage';

      manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);

      simulatedDevice = SimulatedAudioDevice();
      healthService = FakeDeviceHealthService();
      featureFlags = FeatureFlagService(assistedMarkersEnabled: true);
      syncBackend = FakeMediaSyncBackend();

      repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(seconds: 60),
        deviceHealthService: healthService,
        featureFlags: featureFlags,
        mediaSyncBackend: syncBackend,
      );
    });

    tearDown(() async {
      await repository.dispose();
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    // =========================================================================
    // 1. UNIT & CONTRACT VALIDATION
    // =========================================================================
    group('1. Unit & Contract Validation', () {
      test('CreateMarkerCommand validates required non-empty fields & non-negative timestamp', () {
        // Validation nominale
        const validCmd = CreateMarkerCommand(
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.decision,
          timestampMs: 12500,
          idempotencyKey: 'idem-cmd-001',
        );
        expect(() => validCmd.validate(), returnsNormally);

        // Erreur : sessionId vide
        const invalidSession = CreateMarkerCommand(
          sessionId: '   ',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.decision,
          timestampMs: 12500,
          idempotencyKey: 'idem-cmd-001',
        );
        expect(() => invalidSession.validate(), throwsA(isA<InvalidMarkerCommandException>()));

        // Erreur : tenantId vide
        const invalidTenant = CreateMarkerCommand(
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: '',
          type: MarkerType.decision,
          timestampMs: 12500,
          idempotencyKey: 'idem-cmd-001',
        );
        expect(() => invalidTenant.validate(), throwsA(isA<InvalidMarkerCommandException>()));

        // Erreur : idempotencyKey vide
        const invalidIdem = CreateMarkerCommand(
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.decision,
          timestampMs: 12500,
          idempotencyKey: '',
        );
        expect(() => invalidIdem.validate(), throwsA(isA<InvalidMarkerCommandException>()));

        // Erreur : timestamp négatif
        const invalidTimestamp = CreateMarkerCommand(
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.decision,
          timestampMs: -100,
          idempotencyKey: 'idem-cmd-001',
        );
        expect(() => invalidTimestamp.validate(), throwsA(isA<InvalidMarkerCommandException>()));
      });

      test('AssistedMarker serializes and deserializes to JSON and SQLite cleanly', () {
        final now = DateTime.now().toUtc();
        final marker = AssistedMarker(
          id: 'marker-unit-001',
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.speaker,
          timestampMs: 5400,
          createdAtUtc: now,
          idempotencyKey: 'idem-marker-001',
          speakerId: MarkerSpeakerConstants.unknownSpeakerId,
          speakerName: MarkerSpeakerConstants.unknownSpeakerName,
          label: 'Orateur non identifié',
          metadata: {'confidence': 0.82},
          syncStatus: 'PENDING',
        );

        expect(marker.isUnknownSpeaker, isTrue);

        // JSON roundtrip
        final json = marker.toJson();
        final fromJson = AssistedMarker.fromJson(json);
        expect(fromJson.id, marker.id);
        expect(fromJson.sessionId, marker.sessionId);
        expect(fromJson.type, MarkerType.speaker);
        expect(fromJson.speakerId, MarkerSpeakerConstants.unknownSpeakerId);
        expect(fromJson.isUnknownSpeaker, isTrue);

        // SQLite roundtrip
        final sqliteMap = marker.toSqliteMap();
        final fromSqlite = AssistedMarker.fromSqliteMap(sqliteMap);
        expect(fromSqlite.id, marker.id);
        expect(fromSqlite.timestampMs, 5400);
        expect(fromSqlite.idempotencyKey, marker.idempotencyKey);
        expect(fromSqlite.syncStatus, 'PENDING');
      });

      test('MarkerSyncResult round-trips correctly', () {
        final now = DateTime.now().toUtc();
        final result = MarkerSyncResult(
          sessionId: 'sess-001',
          totalMarkers: 5,
          syncedMarkers: 5,
          pendingMarkers: 0,
          isSuccess: true,
          syncedAtUtc: now,
        );

        final json = result.toJson();
        final fromJson = MarkerSyncResult.fromJson(json);
        expect(fromJson.sessionId, 'sess-001');
        expect(fromJson.totalMarkers, 5);
        expect(fromJson.syncedMarkers, 5);
        expect(fromJson.isSuccess, isTrue);
      });
    });

    // =========================================================================
    // 2. SQLITE PERSISTENCE & IDEMPOTENCE
    // =========================================================================
    group('2. SQLite Manifest Persistence & Idempotency', () {
      test('Writes timestamped markers offline and retrieves them in chronological order', () async {
        final now = DateTime.now().toUtc();
        final m1 = AssistedMarker(
          id: 'm1',
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.agenda,
          timestampMs: 1000,
          createdAtUtc: now,
          idempotencyKey: 'idem-m1',
          label: 'Point 1 : PV',
        );
        final m2 = AssistedMarker(
          id: 'm2',
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.decision,
          timestampMs: 5000,
          createdAtUtc: now.add(const Duration(seconds: 4)),
          idempotencyKey: 'idem-m2',
          label: 'Décision candidate',
        );

        await manifestDb.insertMarker(m1);
        await manifestDb.insertMarker(m2);

        final markers = await manifestDb.getMarkersForSession('sess-001');
        expect(markers.length, 2);
        expect(markers[0].id, 'm1');
        expect(markers[0].timestampMs, 1000);
        expect(markers[1].id, 'm2');
        expect(markers[1].timestampMs, 5000);
      });

      test('Idempotency: duplicate marker with same idempotencyKey returns existing without duplication', () async {
        final now = DateTime.now().toUtc();
        final m1 = AssistedMarker(
          id: 'm-orig',
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.action,
          timestampMs: 3000,
          createdAtUtc: now,
          idempotencyKey: 'idem-duplicate-check',
          actionTitle: 'Rédiger compte-rendu',
        );

        final inserted1 = await manifestDb.insertMarker(m1);
        expect(inserted1.id, 'm-orig');

        // Deuxième appel avec un ID différent mais la MÊME idempotency_key
        final mDuplicate = AssistedMarker(
          id: 'm-should-be-ignored',
          sessionId: 'sess-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.action,
          timestampMs: 3000,
          createdAtUtc: now,
          idempotencyKey: 'idem-duplicate-check',
          actionTitle: 'Rédiger compte-rendu',
        );

        final inserted2 = await manifestDb.insertMarker(mDuplicate);
        expect(inserted2.id, 'm-orig'); // Renvoie l'enregistrement d'origine

        final total = await manifestDb.getMarkersCountForSession('sess-001');
        expect(total, 1); // Exactement 1 ligne en base
      });
    });

    // =========================================================================
    // 3. BUSINESS LOGIC, SECURITY & AUDIO ISOLATION
    // =========================================================================
    group('3. Business Logic, Security & Isolation Rules', () {
      test('AC-1: SCR-M03 writes markers offline via repository and handles UNKNOWN_SPEAKER', () async {
        const cmdSpeaker = CreateMarkerCommand(
          sessionId: 'sess-active-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.speaker,
          timestampMs: 2500,
          idempotencyKey: 'cmd-speaker-unknown',
          speakerId: MarkerSpeakerConstants.unknownSpeakerId,
          speakerName: MarkerSpeakerConstants.unknownSpeakerName,
        );

        final marker = await repository.addAssistedMarker(cmdSpeaker);
        expect(marker.type, MarkerType.speaker);
        expect(marker.isUnknownSpeaker, isTrue);
        expect(marker.speakerId, 'UNKNOWN_SPEAKER');
        expect(marker.syncStatus, 'PENDING');

        final markers = await repository.getAssistedMarkers('sess-active-001');
        expect(markers.length, 1);
      });

      test('Security: unauthorized tenant fails without partial state mutation', () async {
        const unauthorizedCmd = CreateMarkerCommand(
          sessionId: 'sess-active-001',
          meetingId: 'mtg-101',
          tenantId: 'unauthorized-hacker-org',
          type: MarkerType.decision,
          timestampMs: 4000,
          idempotencyKey: 'cmd-unauthorized',
        );

        expect(
          () => repository.addAssistedMarker(unauthorizedCmd),
          throwsA(isA<UnauthorizedTenantException>()),
        );

        final markers = await repository.getAssistedMarkers('sess-active-001');
        expect(markers, isEmpty); // Aucune mutation partielle
      });

      test('Feature flag disabled: fails gracefully and leaves audio capture completely unaffected', () async {
        // Démarrage d'une capture audio
        final engine = ResilientCaptureEngine(
          device: simulatedDevice,
          manifestDb: manifestDb,
          baseStorageDirectory: storageDir,
        );
        await engine.startCapture(
          sessionId: 'sess-audio-safe-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
        );
        expect(engine.isRecording, isTrue);

        // Désactivation du feature flag
        featureFlags.setAssistedMarkersEnabled(false);
        expect(featureFlags.isAssistedMarkersEnabled, isFalse);

        const cmd = CreateMarkerCommand(
          sessionId: 'sess-audio-safe-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.note,
          timestampMs: 1500,
          idempotencyKey: 'cmd-flag-disabled',
          noteText: 'Ceci doit être rejeté sans toucher à l\'audio',
        );

        expect(
          () => repository.addAssistedMarker(cmd),
          throwsA(isA<FeatureFlagDisabledException>()),
        );

        // VÉRIFICATION CRITIQUE : L'enregistrement audio continue sans interruption
        expect(engine.isRecording, isTrue);
        expect(engine.isInterrupted, isFalse);

        await engine.stopCapture();
        await engine.dispose();
      });

      test('Idempotent sync: synchronizes pending markers and handles downstream network failure', () async {
        // 1. Ajout de 2 marqueurs
        await repository.addAssistedMarker(const CreateMarkerCommand(
          sessionId: 'sess-sync-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.agenda,
          timestampMs: 1000,
          idempotencyKey: 'cmd-sync-1',
          agendaItemTitle: 'Point 1',
        ));
        await repository.addAssistedMarker(const CreateMarkerCommand(
          sessionId: 'sess-sync-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.decision,
          timestampMs: 2000,
          idempotencyKey: 'cmd-sync-2',
          label: 'Décision 1',
        ));

        // 2. Première synchronisation nominale
        final sync1 = await repository.syncAssistedMarkers('sess-sync-001');
        expect(sync1.isSuccess, isTrue);
        expect(sync1.totalMarkers, 2);
        expect(sync1.syncedMarkers, 2);

        final stored = await repository.getAssistedMarkers('sess-sync-001');
        expect(stored.every((m) => m.syncStatus == 'SYNCED'), isTrue);

        // 3. Seconde synchronisation (replay idempotent)
        final sync2 = await repository.syncAssistedMarkers('sess-sync-001');
        expect(sync2.isSuccess, isTrue);
        expect(syncBackend.serverMarkers['sess-sync-001']!.length, 2); // Pas de duplication

        // 4. Simulation panne downstream (503) : les marqueurs restent en sécurité locale
        syncBackend.shouldFailMarkerSync = true;
        await repository.addAssistedMarker(const CreateMarkerCommand(
          sessionId: 'sess-sync-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          type: MarkerType.note,
          timestampMs: 3000,
          idempotencyKey: 'cmd-sync-3',
          noteText: 'Note offline',
        ));

        expect(
          () => repository.syncAssistedMarkers('sess-sync-001'),
          throwsA(isA<OSError>()),
        );

        // Le nouveau marqueur reste en PENDING localement sans perte
        final all = await repository.getAssistedMarkers('sess-sync-001');
        expect(all.length, 3);
        expect(all.last.syncStatus, 'PENDING');
      });
    });

    // =========================================================================
    // 4. UI JOURNEY : SCR-M03 CONSOLE ASSISTED & ACTIONS RAPIDES
    // =========================================================================
    group('4. UI Journey: SCR-M03 AssistedMarkerDrawer & Screen Integration', () {
      late FakeMeetingRepository uiRepository;

      setUp(() {
        uiRepository = FakeMeetingRepository(
          audioCaptureDevice: simulatedDevice,
          baseStorageDirectory: storageDir,
          featureFlags: featureFlags,
          mediaSyncBackend: syncBackend,
        );
      });

      testWidgets('SCR-M03 Console renders 5 action pills, adds candidate markers, and triggers sync', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: Scaffold(
              body: AssistedMarkerDrawer(
                sessionId: 'sess-ui-001',
                meetingId: 'mtg-101',
                tenantId: 'org-001',
                repository: uiRepository,
                getCurrentTimestampMs: () => 14500,
                agendaPoints: const [
                  'Point 1 : Approbation du PV',
                  'Point 2 : Gouvernance OHADA',
                ],
                participants: const [
                  'Jean Dupont (Président)',
                  'Mariam Ouedraogo (Secrétaire)',
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Présence de l'en-tête et des 5 pilules d'action rapide
        expect(find.byKey(const Key('assisted_marker_drawer')), findsOneWidget);
        expect(find.text('CONSOLE ASSISTED (SCR-M03)'), findsOneWidget);
        expect(find.byKey(const Key('btn_action_agenda')), findsOneWidget);
        expect(find.byKey(const Key('btn_action_speaker')), findsOneWidget);
        expect(find.byKey(const Key('btn_action_decision')), findsOneWidget);
        expect(find.byKey(const Key('btn_action_action')), findsOneWidget);
        expect(find.byKey(const Key('btn_action_note')), findsOneWidget);
        expect(find.byKey(const Key('box_empty_markers')), findsOneWidget);

        // 2. Action rapide : Décision candidate
        await tester.tap(find.byKey(const Key('btn_action_decision')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('item_marker_0')), findsOneWidget);
        expect(find.text('CANDIDAT'), findsOneWidget);

        // 3. Action rapide : Pointer Orateur (avec UNKNOWN_SPEAKER)
        await tester.tap(find.byKey(const Key('btn_action_speaker')));
        await tester.pumpAndSettle();

        expect(find.text('POINTER L\'ORATEUR EN COURS'), findsOneWidget);
        expect(find.byKey(const Key('item_speaker_${MarkerSpeakerConstants.unknownSpeakerId}')), findsOneWidget);

        await tester.tap(find.byKey(const Key('item_speaker_${MarkerSpeakerConstants.unknownSpeakerId}')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('item_marker_1')), findsOneWidget);

        // 4. Action rapide : Pointer l'Ordre du Jour
        await tester.tap(find.byKey(const Key('btn_action_agenda')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('item_agenda_2')), findsOneWidget);
        await tester.tap(find.byKey(const Key('item_agenda_2')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('item_marker_2')), findsOneWidget);

        // 5. Bouton de synchronisation
        expect(find.byKey(const Key('btn_sync_markers')), findsOneWidget);
        await tester.tap(find.byKey(const Key('btn_sync_markers')));
        await tester.pumpAndSettle();

        // Les marqueurs sont passés en SYNCED
        final markers = await uiRepository.getAssistedMarkers('sess-ui-001');
        expect(markers.length, 3);
        expect(markers.every((m) => m.syncStatus == 'SYNCED'), isTrue);

        // Draine les SnackBars et timers restants
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });

      testWidgets('SCR-M02 POC1CaptureHarnessScreen embeds toggle for Assisted console (SCR-M03)', (tester) async {
        final engine = ResilientCaptureEngine(
          device: simulatedDevice,
          manifestDb: manifestDb,
          baseStorageDirectory: storageDir,
          deviceHealthService: healthService,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: POC1CaptureHarnessScreen(
              engine: engine,
              manifestDb: manifestDb,
              deviceHealthService: healthService,
              repository: uiRepository,
              autoRefresh: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Bouton d'accès au mode Assisted
        expect(find.byKey(const Key('btn_open_assisted_console')), findsOneWidget);
        expect(find.text('Afficher la console d\'assistance (Assisted)'), findsOneWidget);
        expect(find.byKey(const Key('assisted_marker_drawer')), findsNothing);

        // Déploiement de la console Assisted
        await tester.ensureVisible(find.byKey(const Key('btn_open_assisted_console')));
        await tester.tap(find.byKey(const Key('btn_open_assisted_console')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('assisted_marker_drawer')), findsOneWidget);
        expect(find.text('CONSOLE ASSISTED (SCR-M03)'), findsOneWidget);

        // Masquage de la console
        await tester.ensureVisible(find.byKey(const Key('btn_open_assisted_console')));
        await tester.tap(find.byKey(const Key('btn_open_assisted_console')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('assisted_marker_drawer')), findsNothing);

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await engine.dispose();
        });
      });

      testWidgets('SCR-M01 HomeOperationalScreen displays Assisted console button when session is active', (tester) async {
        // Démarrage préalable d'une session
        await uiRepository.startMeetingNow(const StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-home-assisted-001',
        ));

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: HomeOperationalScreen(
              repository: uiRepository,
              deviceHealthService: healthService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Le bouton de la console Assisted apparaît sur la carte de session active
        expect(find.byKey(const Key('btn_home_assisted_console')), findsOneWidget);

        // Clic pour ouvrir le bottom sheet
        await tester.ensureVisible(find.byKey(const Key('btn_home_assisted_console')));
        await tester.tap(find.byKey(const Key('btn_home_assisted_console')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('assisted_marker_drawer')), findsOneWidget);
        expect(find.text('CONSOLE ASSISTED (SCR-M03)'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    });
  });
}
