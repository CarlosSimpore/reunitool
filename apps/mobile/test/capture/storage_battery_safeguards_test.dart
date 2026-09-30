import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/services/fake_device_health_service.dart';
import 'package:reunitool_mobile/core/services/resilient_capture_engine.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';
import 'package:reunitool_mobile/features/home/screens/home_operational_screen.dart';
import 'package:reunitool_mobile/features/session/screens/poc1_harness_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 4.5 - Low Storage & Battery Sync States (Epic 4 : Resilient Mobile Capture & Sync)', () {
    late FakeDeviceHealthService healthService;
    late Directory testDir;
    late LocalManifestDatabase manifestDb;

    setUp(() async {
      healthService = FakeDeviceHealthService();
      testDir = await Directory.systemTemp.createTemp('reunitool_health_test_');
      final dbPath = '${testDir.path}/test_manifest.db';
      manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
    });

    tearDown(() async {
      healthService.dispose();
      await manifestDb.close();
      if (await testDir.exists()) {
        await testDir.delete(recursive: true);
      }
    });

    group('Unit & Model Contract Validation', () {
      test('DeviceHealthSnapshot measures storage and battery and detects thresholds correctly', () {
        // 1. Conditions nominales
        final nominal = DeviceHealthSnapshot(
          freeStorageBytes: 10 * 1024 * 1024 * 1024, // 10 Go
          totalStorageBytes: 64 * 1024 * 1024 * 1024, // 64 Go
          batteryLevel: 0.80,
          isCharging: false,
          timestampUtc: DateTime.utc(2026, 9, 30),
        );
        expect(nominal.isStorageCritical, isFalse);
        expect(nominal.isStorageWarning, isFalse);
        expect(nominal.isBatteryCritical, isFalse);
        expect(nominal.isBatteryWarning, isFalse);
        expect(nominal.batteryPercentage, equals(80));
        expect(nominal.freeStorageGb, closeTo(10.0, 0.1));
        expect(nominal.activeIssues, isEmpty);

        // 2. Alerte Stockage (< 500 Mo)
        final storageWarn = nominal.copyWith(
          freeStorageBytes: 400 * 1024 * 1024, // 400 Mo
        );
        expect(storageWarn.isStorageWarning, isTrue);
        expect(storageWarn.isStorageCritical, isFalse);
        expect(storageWarn.activeIssues.first, contains('400.0 Mo'));

        // 3. Blocage Stockage (< 150 Mo)
        final storageCritical = nominal.copyWith(
          freeStorageBytes: 120 * 1024 * 1024, // 120 Mo
        );
        expect(storageCritical.isStorageCritical, isTrue);
        expect(storageCritical.activeIssues.first, contains('120.0 Mo'));

        // 4. Alerte Batterie (≤ 15% sans chargeur)
        final batteryWarn = nominal.copyWith(
          batteryLevel: 0.12, // 12%
          isCharging: false,
        );
        expect(batteryWarn.isBatteryWarning, isTrue);
        expect(batteryWarn.isBatteryCritical, isFalse);
        expect(batteryWarn.activeIssues.first, contains('12%'));

        // 5. Blocage Batterie (≤ 5% sans chargeur)
        final batteryCritical = nominal.copyWith(
          batteryLevel: 0.04, // 4%
          isCharging: false,
        );
        expect(batteryCritical.isBatteryCritical, isTrue);
        expect(batteryCritical.activeIssues.first, contains('4%'));

        // 6. Règle de sûreté : batterie faible mais en charge -> NON bloqué
        final batteryCharging = nominal.copyWith(
          batteryLevel: 0.03, // 3%
          isCharging: true,
        );
        expect(batteryCharging.isBatteryCritical, isFalse);
        expect(batteryCharging.isBatteryWarning, isFalse);

        // 7. Sérialisation JSON
        final json = nominal.toJson();
        final deserialized = DeviceHealthSnapshot.fromJson(json);
        expect(deserialized.freeStorageBytes, equals(nominal.freeStorageBytes));
        expect(deserialized.batteryLevel, equals(nominal.batteryLevel));
        expect(deserialized.isCharging, equals(nominal.isCharging));
      });
    });

    group('Reactive State Machine Transitions: NOMINAL <-> WARNING <-> BLOCKED <-> RECOVERED', () {
      test('Storage pressure transitions: NOMINAL -> WARNING -> BLOCKED -> RECOVERED -> NOMINAL', () async {
        final transitions = <HardwareSafeguardStatus>[];
        final sub = healthService.onSafeguardStatusChanged.listen(transitions.add);

        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.nominal));

        // 1. Pression d'alerte stockage (400 Mo < 500 Mo) -> WARNING
        healthService.simulateStoragePressure(400 * 1024 * 1024);
        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.warning));
        expect(healthService.isWarning, isTrue);
        expect(healthService.isBlocked, isFalse);

        // 2. Pression critique stockage (100 Mo < 150 Mo) -> BLOCKED
        healthService.simulateStoragePressure(100 * 1024 * 1024);
        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.blocked));
        expect(healthService.isBlocked, isTrue);
        expect(healthService.activeIssues.first, contains('100.0 Mo'));

        // 3. Libération de l'espace disque (10 Go) -> RECOVERED
        healthService.simulateStoragePressure(10 * 1024 * 1024 * 1024);
        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.recovered));
        expect(healthService.isRecovered, isTrue);
        expect(healthService.isBlocked, isFalse);

        // 4. Acquittement du rétablissement -> NOMINAL
        healthService.acknowledgeRecovery();
        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.nominal));
        expect(healthService.isNominal, isTrue);

        await Future.delayed(const Duration(milliseconds: 50));
        expect(transitions, equals([
          HardwareSafeguardStatus.warning,
          HardwareSafeguardStatus.blocked,
          HardwareSafeguardStatus.recovered,
          HardwareSafeguardStatus.nominal,
        ]));

        await sub.cancel();
      });

      test('Battery pressure transitions: NOMINAL -> WARNING -> BLOCKED -> RECOVERED', () async {
        final transitions = <HardwareSafeguardStatus>[];
        final sub = healthService.onSafeguardStatusChanged.listen(transitions.add);

        // 1. Décharge modérée sans chargeur (12%) -> WARNING
        healthService.simulateBatteryPressure(0.12, isCharging: false);
        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.warning));

        // 2. Décharge critique sans chargeur (4%) -> BLOCKED
        healthService.simulateBatteryPressure(0.04, isCharging: false);
        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.blocked));
        expect(healthService.isBlocked, isTrue);

        // 3. Raccordement immédiat au chargeur (3% mais en charge) -> RECOVERED
        healthService.simulateBatteryPressure(0.03, isCharging: true);
        expect(healthService.currentSafeguardStatus, equals(HardwareSafeguardStatus.recovered));
        expect(healthService.isRecovered, isTrue);

        await sub.cancel();
      });
    });

    group('Strict Safety Rules & Zero State Mutation on Rejection', () {
      test('StartMeetingCommand is rejected when device is in BLOCKED state without mutating state', () async {
        // Bloquer l'appareil
        healthService.simulateStoragePressure(100 * 1024 * 1024); // 100 Mo (< 150 Mo)
        expect(healthService.isBlocked, isTrue);

        final repository = FakeMeetingRepository(
          deviceHealthService: healthService,
          manifestDb: manifestDb,
        );

        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-blocked-test-01',
          sourceType: CaptureSourceType.mobileMic,
        );

        // Vérification du rejet strict
        expect(
          () => repository.startMeetingNow(command),
          throwsA(isA<DeviceHealthBlockedException>().having(
            (e) => e.message,
            'message',
            contains('sécurité matérielle critique'),
          )),
        );

        // Vérification de la non-mutation d'état (zéro session active créée)
        final activeSession = await repository.getActiveSession('mtg-101');
        expect(activeSession, isNull);

        final chunks = await repository.getSessionChunks('sess-tracer-1');
        expect(chunks, isEmpty);

        // Rétablissement des conditions nominales
        healthService.simulateNominalConditions();
        healthService.acknowledgeRecovery();
        expect(healthService.isBlocked, isFalse);

        // Maintenant le démarrage réussit proprement
        final startedSession = await repository.startMeetingNow(command);
        expect(startedSession.isActive, isTrue);
        expect(startedSession.idempotencyKey, equals('idem-blocked-test-01'));

        await repository.dispose();
      });

      test('ResilientCaptureEngine rejects startCapture when health service is BLOCKED', () async {
        healthService.simulateBatteryPressure(0.03, isCharging: false); // 3% -> BLOCKED
        expect(healthService.isBlocked, isTrue);

        final device = SimulatedAudioDevice();
        final engine = ResilientCaptureEngine(
          device: device,
          manifestDb: manifestDb,
          baseStorageDirectory: testDir.path,
          deviceHealthService: healthService,
        );

        expect(
          () => engine.startCapture(
            sessionId: 'sess-blocked-engine',
            meetingId: 'mtg-101',
            tenantId: 'org-001',
          ),
          throwsA(isA<DeviceHealthBlockedException>()),
        );

        expect(engine.isRecording, isFalse);
        expect(engine.activeSession, isNull);

        await engine.dispose();
      });

      test('ResilientCaptureEngine safely seals and pauses capture when critical pressure arises during session', () async {
        healthService.simulateNominalConditions();
        final device = SimulatedAudioDevice();
        final engine = ResilientCaptureEngine(
          device: device,
          manifestDb: manifestDb,
          baseStorageDirectory: testDir.path,
          deviceHealthService: healthService,
        );

        await engine.startCapture(
          sessionId: 'sess-dynamic-safeguard',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
        );
        expect(engine.isRecording, isTrue);

        // Déclencher une pression critique en cours d'enregistrement (ex: batterie 3%)
        healthService.simulateBatteryPressure(0.03, isCharging: false);

        // Attendre que la sauvegarde et la suspension soient effectives
        int waitCount = 0;
        while (!engine.isInterrupted && waitCount < 40) {
          await Future.delayed(const Duration(milliseconds: 50));
          waitCount++;
        }

        // L'enregistrement doit être suspendu avec sauvegarde pour protéger les données
        expect(engine.isInterrupted, isTrue);

        await engine.dispose();
      });
    });

    group('UI Journey: SCR-M01 HomeOperationalScreen', () {
      testWidgets('SCR-M01 displays health card, gauges, and disables Start button when BLOCKED', (tester) async {
        final repository = FakeMeetingRepository(
          deviceHealthService: healthService,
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
        await tester.pumpAndSettle();

        // 1. État nominal initial
        expect(find.byKey(const Key('card_device_health_safeguard')), findsOneWidget);
        expect(find.byKey(const Key('badge_safeguard_status')), findsOneWidget);
        expect(find.text('NOMINAL'), findsOneWidget);
        expect(find.byKey(const Key('gauge_device_storage')), findsOneWidget);
        expect(find.byKey(const Key('gauge_device_battery')), findsOneWidget);

        // Le bouton Démarrer est activé
        final startBtnInitial = tester.widget<ElevatedButton>(find.byKey(const Key('btn_start_meeting_now')));
        expect(startBtnInitial.onPressed, isNotNull);

        // 2. Injection de condition WARNING (Stockage 400 Mo)
        healthService.simulateStoragePressure(400 * 1024 * 1024);
        await tester.pumpAndSettle();

        expect(find.text('AVERTISSEMENT'), findsOneWidget);
        expect(find.byKey(const Key('banner_safeguard_warning')), findsOneWidget);
        expect(find.textContaining('400.0 Mo'), findsWidgets);

        // 3. Injection de condition BLOCKED (Stockage 100 Mo)
        healthService.simulateStoragePressure(100 * 1024 * 1024);
        await tester.pumpAndSettle();

        expect(find.text('BLOQUÉ (CRITIQUE)'), findsOneWidget);
        expect(find.byKey(const Key('banner_safeguard_blocked')), findsOneWidget);
        expect(find.byKey(const Key('text_start_blocked_reason')), findsOneWidget);

        // Le bouton Démarrer doit être proprement et explicitement DÉSACTIVÉ (onPressed: null)
        final startBtnBlocked = tester.widget<ElevatedButton>(find.byKey(const Key('btn_start_meeting_now')));
        expect(startBtnBlocked.onPressed, isNull);
        expect(find.text('DÉMARRAGE BLOQUÉ (SÉCURITÉ MATÉRIELLE)'), findsOneWidget);

        // 4. Rétablissement des conditions saines -> RECOVERED
        healthService.simulateNominalConditions();
        await tester.pumpAndSettle();

        expect(find.text('RÉTABLI'), findsOneWidget);
        expect(find.byKey(const Key('banner_safeguard_recovered')), findsOneWidget);

        // Le bouton Démarrer redevient actif
        final startBtnRecovered = tester.widget<ElevatedButton>(find.byKey(const Key('btn_start_meeting_now')));
        expect(startBtnRecovered.onPressed, isNotNull);

        // Taper sur Démarrer Maintenant déclenche le démarrage de séance
        await tester.ensureVisible(find.byKey(const Key('btn_start_meeting_now')));
        await tester.tap(find.byKey(const Key('btn_start_meeting_now')));
        await tester.pumpAndSettle();

        expect(find.text('SÉANCE EN COURS'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await repository.dispose();
      });
    });

    group('UI Journey: SCR-M02 POC1CaptureHarnessScreen', () {
      testWidgets('SCR-M02 displays health indicators and supports interactive simulation injection', (tester) async {
        final device = SimulatedAudioDevice();
        final engine = ResilientCaptureEngine(
          device: device,
          manifestDb: manifestDb,
          baseStorageDirectory: testDir.path,
          deviceHealthService: healthService,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: POC1CaptureHarnessScreen(
              engine: engine,
              manifestDb: manifestDb,
              deviceHealthService: healthService,
              autoRefresh: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Présence de la carte de santé matérielle sur le harness
        expect(find.byKey(const Key('card_harness_device_health')), findsOneWidget);
        expect(find.byKey(const Key('badge_harness_safeguard_status')), findsOneWidget);
        expect(find.byKey(const Key('gauge_harness_storage')), findsOneWidget);
        expect(find.byKey(const Key('gauge_harness_battery')), findsOneWidget);

        // 2. Simulation d'espace critique via les boutons du simulateur
        await tester.ensureVisible(find.byKey(const Key('btn_sim_low_storage_blocked')));
        await tester.tap(find.byKey(const Key('btn_sim_low_storage_blocked')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('banner_harness_safeguard_blocked')), findsOneWidget);
        final toggleBtn = tester.widget<ElevatedButton>(find.byKey(const Key('btn_harness_toggle_capture')));
        expect(toggleBtn.onPressed, isNull);

        // 3. Rétablissement via bouton simulateur
        await tester.ensureVisible(find.byKey(const Key('btn_sim_restore_nominal')));
        await tester.tap(find.byKey(const Key('btn_sim_restore_nominal')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('banner_harness_safeguard_recovered')), findsOneWidget);
        final toggleBtnActive = tester.widget<ElevatedButton>(find.byKey(const Key('btn_harness_toggle_capture')));
        expect(toggleBtnActive.onPressed, isNotNull);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await engine.dispose();
        });
      });
    });
  });
}
