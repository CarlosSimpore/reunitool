import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/services/device_matrix_service.dart';
import 'package:reunitool_mobile/core/services/fake_device_health_service.dart';
import 'package:reunitool_mobile/core/services/recorder_state_machine.dart';
import 'package:reunitool_mobile/core/services/resilient_capture_engine.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';
import 'package:reunitool_mobile/features/session/screens/poc1_harness_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 4.7 - Refactor Device Matrix (Epic 4 : Resilient Mobile Capture & Sync)', () {
    // =========================================================================
    // 1. Modèles & Matrice de Support Appareils & OS (DeviceMatrixService)
    // =========================================================================
    group('1. Matrice de Support & Profils d\'Appareils', () {
      late DeviceMatrixService matrixService;

      setUp(() {
        matrixService = DefaultDeviceMatrixService();
      });

      test('AC-1 : Qualification Tier 1 (Android 14 API 34 Pixel 8 & iOS 17 iPhone 15 Pro)', () {
        // Android Tier 1
        final pixel8 = DeviceProfile.androidPixel8Tier1();
        final evalPixel = matrixService.evaluateDevice(pixel8);

        expect(evalPixel.tier, equals(DeviceSupportTier.tier1Supported));
        expect(evalPixel.isSupported, isTrue);
        expect(evalPixel.isDegraded, isFalse);
        expect(evalPixel.canRecordTwoHoursOffline, isTrue);
        expect(evalPixel.blockingErrors, isEmpty);
        expect(evalPixel.supportedCapabilities, isNotEmpty);
        expect(evalPixel.diagnosticSummary, contains('certifié Tier 1'));

        // iOS Tier 1
        final iphone15 = DeviceProfile.iosIphone15Tier1();
        final evalIphone = matrixService.evaluateDevice(iphone15);

        expect(evalIphone.tier, equals(DeviceSupportTier.tier1Supported));
        expect(evalIphone.isSupported, isTrue);
        expect(evalIphone.isDegraded, isFalse);
        expect(evalIphone.canRecordTwoHoursOffline, isTrue);
        expect(evalIphone.blockingErrors, isEmpty);
      });

      test('AC-2 : Qualification Tier 2 Compatible Dégradé (Android 12 API 31 & iOS 16)', () {
        // Android 12 Tier 2
        final galaxyS21 = DeviceProfile.androidGalaxyS21Tier2();
        final evalGalaxy = matrixService.evaluateDevice(galaxyS21);

        expect(evalGalaxy.tier, equals(DeviceSupportTier.tier2CompatibleDegraded));
        expect(evalGalaxy.isSupported, isTrue);
        expect(evalGalaxy.isDegraded, isTrue);
        expect(evalGalaxy.activeLimitations, isNotEmpty);
        expect(evalGalaxy.activeLimitations.first, contains('Android 12'));
        expect(evalGalaxy.warnings, isNotEmpty);

        // iOS 16 Tier 2
        final iphone11 = DeviceProfile.iosIphone11Tier2();
        final evalIphone11 = matrixService.evaluateDevice(iphone11);

        expect(evalIphone11.tier, equals(DeviceSupportTier.tier2CompatibleDegraded));
        expect(evalIphone11.isSupported, isTrue);
        expect(evalIphone11.isDegraded, isTrue);
        expect(evalIphone11.activeLimitations, isNotEmpty);
        expect(evalIphone11.warnings, isNotEmpty);
      });

      test('AC-3 : Détection et Rejet Explicite des Configurations Non Supportées', () {
        // Android < 12 (API 29)
        final legacyAndroid = DeviceProfile.androidLegacyApi29Unsupported();
        final evalLegacy = matrixService.evaluateDevice(legacyAndroid);

        expect(evalLegacy.tier, equals(DeviceSupportTier.unsupported));
        expect(evalLegacy.isSupported, isFalse);
        expect(evalLegacy.blockingErrors, isNotEmpty);
        expect(evalLegacy.blockingErrors.first, contains('Android 12+ requis'));

        // iOS < 16 (iOS 14)
        final legacyIos = DeviceProfile.ios14Unsupported();
        final evalIos = matrixService.evaluateDevice(legacyIos);

        expect(evalIos.tier, equals(DeviceSupportTier.unsupported));
        expect(evalIos.isSupported, isFalse);
        expect(evalIos.blockingErrors.first, contains('iOS 16+ requis'));

        // Matériel sans microphone
        final noMic = DeviceProfile.missingMicrophoneUnsupported();
        final evalNoMic = matrixService.evaluateDevice(noMic);

        expect(evalNoMic.tier, equals(DeviceSupportTier.unsupported));
        expect(evalNoMic.blockingErrors.any((e) => e.contains('aucun microphone')), isTrue);

        // Permission microphone refusée
        final noPerm = DeviceProfile.permissionDeniedUnsupported();
        final evalNoPerm = matrixService.evaluateDevice(noPerm);

        expect(evalNoPerm.tier, equals(DeviceSupportTier.unsupported));
        expect(evalNoPerm.blockingErrors.any((e) => e.contains('Permission système refusée')), isTrue);
      });

      test('AC-4 : assertDeviceCanStart lève UnsupportedDeviceException avec remédiation claire', () {
        final legacy = DeviceProfile.androidLegacyApi29Unsupported();

        expect(
          () => matrixService.assertDeviceCanStart(legacy),
          throwsA(
            isA<UnsupportedDeviceException>()
                .having((e) => e.message, 'message', contains('non supportée'))
                .having((e) => e.evaluation.tier, 'tier', equals(DeviceSupportTier.unsupported))
                .having((e) => e.remediation, 'remediation', contains('Android 12+ ou iOS 16+')),
          ),
        );
      });
    });

    // =========================================================================
    // 2. Profils Audio & Évaluation de la Capacité 2 Heures Hors-Ligne
    // =========================================================================
    group('2. Capacités Audio & Évaluation 2 Heures Hors-Ligne', () {
      late DeviceMatrixService matrixService;

      setUp(() {
        matrixService = DefaultDeviceMatrixService();
      });

      test('AudioHardwareProfile calcule précisément le débit et le volume pour 2 heures', () {
        const audio = AudioHardwareProfile(
          codec: 'AAC-LC',
          sampleRateHz: 44100,
          bitRate: 128000,
          channels: 1,
        );

        // 128 000 bits/sec = 16 000 octets/sec
        expect(audio.bytesPerSecond, equals(16000));
        // 1h = 16 000 * 3 600 = 57 600 000 octets (~54.9 Mo)
        expect(audio.estimatedBytesPerHour, equals(57600000));
        // 2h = 57 600 000 * 2 = 115 200 000 octets (~109.8 Mo)
        expect(audio.estimatedBytesFor2Hours, equals(115200000));

        // Avec 200 Mo libre : suffisant pour 115.2 Mo audio + 50 Mo marge = 165.2 Mo
        expect(audio.canSustainTwoHours(200 * 1024 * 1024), isTrue);
        // Avec 100 Mo libre : insuffisant
        expect(audio.canSustainTwoHours(100 * 1024 * 1024), isFalse);
      });

      test('Évaluation croisée avec DeviceHealthSnapshot pour la garantie 2h', () {
        final profile = DeviceProfile.androidPixel8Tier1();

        // 1. Snapshot nominal avec 2 Go d'espace libre et 80% batterie
        final nominalSnap = DeviceHealthSnapshot(
          freeStorageBytes: 2 * 1024 * 1024 * 1024,
          totalStorageBytes: 64 * 1024 * 1024 * 1024,
          batteryLevel: 0.80,
          isCharging: false,
          timestampUtc: DateTime.now(),
        );

        final evalNominal = matrixService.evaluateDevice(profile, healthSnapshot: nominalSnap);
        expect(evalNominal.canRecordTwoHoursOffline, isTrue);
        expect(evalNominal.warnings, isEmpty);

        // 2. Snapshot avec stockage faible (< 167.6 Mo nécessaires pour 2h, ex: 155 Mo)
        final lowStorageSnap = DeviceHealthSnapshot(
          freeStorageBytes: 155 * 1024 * 1024,
          totalStorageBytes: 64 * 1024 * 1024 * 1024,
          batteryLevel: 0.80,
          isCharging: false,
          timestampUtc: DateTime.now(),
        );

        final evalLowStorage = matrixService.evaluateDevice(profile, healthSnapshot: lowStorageSnap);
        expect(evalLowStorage.canRecordTwoHoursOffline, isFalse);
        expect(evalLowStorage.warnings.any((w) => w.contains('2h nécessite au moins')), isTrue);
        expect(evalLowStorage.tier, equals(DeviceSupportTier.tier2CompatibleDegraded));

        // 3. Snapshot avec stockage critique (< 150 Mo, seuil de sûreté)
        final criticalStorageSnap = DeviceHealthSnapshot(
          freeStorageBytes: 100 * 1024 * 1024,
          totalStorageBytes: 64 * 1024 * 1024 * 1024,
          batteryLevel: 0.80,
          isCharging: false,
          timestampUtc: DateTime.now(),
        );

        final evalCritical = matrixService.evaluateDevice(profile, healthSnapshot: criticalStorageSnap);
        expect(evalCritical.tier, equals(DeviceSupportTier.unsupported));
        expect(evalCritical.blockingErrors.any((e) => e.contains('Espace disque critique')), isTrue);
      });
    });

    // =========================================================================
    // 3. Machine à États Unifiée du Recorder (RecorderStateMachine)
    // =========================================================================
    group('3. Consolidation & Dédoublonnage : RecorderStateMachine', () {
      late RecorderStateMachine fsm;

      setUp(() {
        fsm = RecorderStateMachine();
      });

      tearDown(() {
        fsm.dispose();
      });

      test('Cycle nominal complet valide et transitions ordonnées', () {
        expect(fsm.state, equals(RecorderState.idle));
        expect(fsm.isIdle, isTrue);

        // idle -> recording
        fsm.startRecording();
        expect(fsm.state, equals(RecorderState.recording));
        expect(fsm.isRecording, isTrue);

        // recording -> rotating
        fsm.beginRotation();
        expect(fsm.state, equals(RecorderState.rotating));
        expect(fsm.isRotating, isTrue);

        // rotating -> recording
        fsm.completeRotation();
        expect(fsm.state, equals(RecorderState.recording));

        // recording -> stopping
        fsm.beginStop();
        expect(fsm.state, equals(RecorderState.stopping));
        expect(fsm.isStopping, isTrue);

        // stopping -> idle
        fsm.completeStop();
        expect(fsm.state, equals(RecorderState.idle));

        expect(fsm.transitionHistory.length, equals(5));
      });

      test('Cycle interruption et reprise sans divergence', () {
        fsm.startRecording();
        expect(fsm.isRecording, isTrue);

        // Interruption
        fsm.interrupt(reason: 'CALL_INCOMING');
        expect(fsm.state, equals(RecorderState.interrupted));
        expect(fsm.isInterrupted, isTrue);

        // Reprise
        fsm.resumeRecording();
        expect(fsm.state, equals(RecorderState.recording));
        expect(fsm.isRecording, isTrue);

        fsm.beginStop();
        fsm.completeStop();
        expect(fsm.isIdle, isTrue);
      });

      test('Transitions illégales rejetées strictement sans mutation partielle', () {
        expect(fsm.state, equals(RecorderState.idle));

        // Rotation impossible depuis idle
        expect(
          () => fsm.beginRotation(),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('Transition interdite'),
            ),
          ),
        );
        expect(fsm.state, equals(RecorderState.idle)); // État intact

        // Démarrage nominal
        fsm.startRecording();
        expect(fsm.state, equals(RecorderState.recording));

        // Start impossible si déjà en cours
        expect(
          () => fsm.startRecording(),
          returnsNormally, // Idempotent car déjà recording
        );
        expect(fsm.state, equals(RecorderState.recording));

        // Interruption
        fsm.interrupt();
        expect(fsm.isInterrupted, isTrue);

        // Rotation impossible pendant interruption
        expect(
          () => fsm.beginRotation(),
          throwsA(isA<StateError>()),
        );
        expect(fsm.isInterrupted, isTrue); // État intact
      });
    });

    // =========================================================================
    // 4. Intégration FakeMeetingRepository & ResilientCaptureEngine
    // =========================================================================
    group('4. Intégration FakeMeetingRepository, Rejet & Robustesse', () {
      late Directory tempDir;
      late LocalManifestDatabase db;
      late SimulatedAudioDevice audioDevice;

      setUp(() async {
        tempDir = await Directory.systemTemp.createTemp('reunitool_device_matrix_test_');
        final dbPath = '${tempDir.path}/manifest.db';
        db = LocalManifestDatabase();
        await db.init(path: dbPath);
        audioDevice = SimulatedAudioDevice();
      });

      tearDown(() async {
        await audioDevice.dispose();
        await db.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      test('Commande startMeetingNow rejetée sans mutation partielle si appareil non supporté', () async {
        final unsupportedProfile = DeviceProfile.androidLegacyApi29Unsupported();

        final repo = FakeMeetingRepository(
          manifestDb: db,
          audioCaptureDevice: audioDevice,
          baseStorageDirectory: '${tempDir.path}/audio',
          deviceProfile: unsupportedProfile,
        );

        final command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-matrix-unsupported-001',
        );

        expect(
          () => repo.startMeetingNow(command),
          throwsA(isA<UnsupportedDeviceException>()),
        );

        // Vérification de la non-mutation d'état (AC Strict)
        final activeSession = await repo.getActiveSession('mtg-101');
        expect(activeSession, isNull);

        final storedSessions = await db.getMeetingSessionsForMeeting('mtg-101');
        expect(storedSessions, isEmpty);

        // La réunion reste dans son statut d'origine (non conclue, non démarrée)
        final meetings = await repo.getMeetings('org-001');
        final meeting = meetings.firstWhere((m) => m.id == 'mtg-101');
        expect(meeting.status, isNot(equals(MeetingStatus.inProgress)));
      });

      test('Captation nominale 2h simulée sur appareil Tier 1 avec scellement SHA-256 sans fuite', () async {
        final tier1Profile = DeviceProfile.androidPixel8Tier1();

        final engine = ResilientCaptureEngine(
          device: audioDevice,
          manifestDb: db,
          baseStorageDirectory: '${tempDir.path}/audio',
          deviceProfile: tier1Profile,
          deviceMatrixService: DefaultDeviceMatrixService(initialProfile: tier1Profile),
        );

        expect(engine.recorderState, equals(RecorderState.idle));

        await engine.startCapture(
          sessionId: 'sess_2h_test_001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          chunkDuration: const Duration(milliseconds: 100),
        );

        expect(engine.recorderState, equals(RecorderState.recording));

        // Laisser tourner pour simuler la succession de plusieurs segments (headroom pour runner parallèle)
        await Future.delayed(const Duration(milliseconds: 1200));

        final sealedChunks = await engine.stopCapture();
        expect(sealedChunks.length, greaterThanOrEqualTo(2));

        for (final chunk in sealedChunks) {
          expect(chunk.sha256, matches(r'^[a-f0-9]{64}$'));
          expect(File(chunk.localFilePath!).existsSync(), isTrue);
        }

        expect(engine.recorderState, equals(RecorderState.idle));
        await engine.dispose();
      });

      test('Interruption et Crash Recovery unifiés sous RecorderStateMachine', () async {
        final engine = ResilientCaptureEngine(
          device: audioDevice,
          manifestDb: db,
          baseStorageDirectory: '${tempDir.path}/audio',
        );

        await engine.startCapture(
          sessionId: 'sess_fsm_recovery_001',
          meetingId: 'mtg-102',
          tenantId: 'org-001',
          chunkDuration: const Duration(seconds: 10),
        );

        // Interruption
        await Future.delayed(const Duration(milliseconds: 100));
        final chunkOnCall = await engine.handleInterruptionStart(GapReason.callIncoming);

        expect(engine.isInterrupted, isTrue);
        expect(engine.recorderState, equals(RecorderState.interrupted));
        expect(chunkOnCall, isNotNull);

        // Reprise
        final gap = await engine.handleInterruptionResume();
        expect(gap, isNotNull);
        expect(engine.isRecording, isTrue);
        expect(engine.recorderState, equals(RecorderState.recording));

        // Arrêt forcé (simulation de crash)
        await audioDevice.dispose();

        // Nouveau moteur de récupération
        final recoveryEngine = ResilientCaptureEngine(
          device: SimulatedAudioDevice(),
          manifestDb: db,
          baseStorageDirectory: '${tempDir.path}/audio',
        );

        final result = await recoveryEngine.recoverUnsealedSessionOnStartup();
        expect(result.sessionRecovered, isTrue);
        expect(result.crashGap, isNotNull);
        expect(result.crashGap!.reason, equals(GapReason.appCrashRecovery));
        expect(recoveryEngine.recorderState, equals(RecorderState.idle));

        await recoveryEngine.dispose();
      });
    });

    // =========================================================================
    // 5. UI Journey : SCR-M02 POC1CaptureHarnessScreen & Matrice Interactive
    // =========================================================================
    group('5. UI Journey : POC1CaptureHarnessScreen (SCR-M02)', () {
      late Directory tempDir;
      late LocalManifestDatabase db;
      late SimulatedAudioDevice audioDevice;
      late ResilientCaptureEngine engine;
      late FakeDeviceHealthService healthService;
      late FakeMeetingRepository repository;

      setUp(() async {
        tempDir = await Directory.systemTemp.createTemp('reunitool_harness_ui_test_');
        final dbPath = '${tempDir.path}/manifest.db';
        db = LocalManifestDatabase();
        await db.init(path: dbPath);
        audioDevice = SimulatedAudioDevice();
        healthService = FakeDeviceHealthService();
        repository = FakeMeetingRepository(
          manifestDb: db,
          deviceHealthService: healthService,
          audioCaptureDevice: audioDevice,
          baseStorageDirectory: '${tempDir.path}/audio',
        );
        engine = ResilientCaptureEngine(
          device: audioDevice,
          manifestDb: db,
          baseStorageDirectory: '${tempDir.path}/audio',
          deviceHealthService: healthService,
        );
      });

      tearDown(() async {
        await engine.dispose();
        await audioDevice.dispose();
        await db.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      testWidgets('SCR-M02 affiche la carte Matrice Appareils & OS et permet l\'injection de profils', (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: POC1CaptureHarnessScreen(
              engine: engine,
              manifestDb: db,
              deviceHealthService: healthService,
              repository: repository,
              autoRefresh: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Vérification présence de la carte matrice et du badge Tier 1 initial
        expect(find.byKey(const Key('card_harness_device_matrix')), findsOneWidget);
        expect(find.byKey(const Key('badge_device_matrix_tier')), findsOneWidget);
        expect(find.text('TIER 1 - PLEINEMENT SUPPORTÉ'), findsOneWidget);
        expect(find.textContaining('Google Pixel 8 • ANDROID 14'), findsOneWidget);

        // 2. Bascule vers Galaxy S21 (Tier 2 Compatible Dégradé)
        final btnGalaxy = find.byKey(const Key('btn_matrix_profile_galaxy_tier2'));
        expect(btnGalaxy, findsOneWidget);
        await tester.ensureVisible(btnGalaxy);
        await tester.tap(btnGalaxy);
        await tester.pumpAndSettle();

        expect(find.text('TIER 2 - COMPATIBLE DÉGRADÉ'), findsOneWidget);
        expect(find.textContaining('Samsung Galaxy S21 • ANDROID 12'), findsOneWidget);

        // 3. Bascule vers Legacy API 29 (Non Supporté)
        final btnLegacy = find.byKey(const Key('btn_matrix_profile_legacy_unsupported'));
        expect(btnLegacy, findsOneWidget);
        await tester.ensureVisible(btnLegacy);
        await tester.tap(btnLegacy);
        await tester.pumpAndSettle();

        expect(find.text('NON SUPPORTÉ'), findsOneWidget);
        expect(find.textContaining('Android 12+ requis'), findsOneWidget);

        // 4. Bascule vers Sans Micro (Non Supporté)
        final btnNoMic = find.byKey(const Key('btn_matrix_profile_no_mic_unsupported'));
        expect(btnNoMic, findsOneWidget);
        await tester.ensureVisible(btnNoMic);
        await tester.tap(btnNoMic);
        await tester.pumpAndSettle();

        expect(find.text('NON SUPPORTÉ'), findsOneWidget);
        expect(find.textContaining('aucun microphone'), findsOneWidget);

        // 5. Rétablissement Pixel 8 Tier 1
        final btnPixel = find.byKey(const Key('btn_matrix_profile_pixel8_tier1'));
        expect(btnPixel, findsOneWidget);
        await tester.ensureVisible(btnPixel);
        await tester.tap(btnPixel);
        await tester.pumpAndSettle();

        expect(find.text('TIER 1 - PLEINEMENT SUPPORTÉ'), findsOneWidget);
      });
    });
  });
}
