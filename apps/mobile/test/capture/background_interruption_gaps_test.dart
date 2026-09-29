import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';
import 'package:reunitool_mobile/features/home/screens/home_operational_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 4.2 - Background & Interruption Gaps (Epic 4 : Resilient Mobile Capture & Sync)', () {
    late Directory tempDir;
    late String dbPath;
    late String storageDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('reunitool_ticket_4_2_test_');
      dbPath = '${tempDir.path}/test_interruption_manifest.db';
      storageDir = '${tempDir.path}/audio_storage';
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    test('AC-1: Multi-interruption resilience (call, lock/sleep, audio focus loss, alarm) with zero bogus continuity claims', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(seconds: 30),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-2-interruptions-001',
      );

      final session = await repository.startMeetingNow(command);
      expect(session.id, isNotEmpty);
      expect(repository.isCaptureInterrupted, isFalse);

      // Phase 1: Enregistrement initial
      await Future.delayed(const Duration(milliseconds: 100));

      // Interruption 1: Appel téléphonique entrant
      final chunkBeforeCall = await repository.simulateInterruption(GapReason.callIncoming);
      expect(chunkBeforeCall, isNotNull);
      expect(chunkBeforeCall!.chunkIndex, equals(0));
      expect(chunkBeforeCall.sha256, matches(r'^[a-f0-9]{64}$'));
      expect(repository.isCaptureInterrupted, isTrue);
      expect(repository.currentInterruptionReason, equals(GapReason.callIncoming));

      // L'appel dure un moment
      await Future.delayed(const Duration(milliseconds: 60));

      // Reprise 1
      final gapCall = await repository.resumeAfterInterruption();
      expect(gapCall, isNotNull);
      expect(gapCall!.reason, equals(GapReason.callIncoming));
      expect(gapCall.endMs, greaterThanOrEqualTo(gapCall.startMs));
      expect(gapCall.durationMs, greaterThanOrEqualTo(0));
      expect(repository.isCaptureInterrupted, isFalse);

      // Phase 2: Enregistrement puis mise en veille OEM / Verrouillage écran
      await Future.delayed(const Duration(milliseconds: 80));
      final chunkBeforeLock = await repository.simulateInterruption(GapReason.screenLockOemSleep);
      expect(chunkBeforeLock, isNotNull);
      expect(chunkBeforeLock!.chunkIndex, equals(1));
      expect(repository.isCaptureInterrupted, isTrue);
      expect(repository.currentInterruptionReason, equals(GapReason.screenLockOemSleep));

      await Future.delayed(const Duration(milliseconds: 50));

      // Reprise 2
      final gapLock = await repository.resumeAfterInterruption();
      expect(gapLock, isNotNull);
      expect(gapLock!.reason, equals(GapReason.screenLockOemSleep));
      expect(repository.isCaptureInterrupted, isFalse);

      // Phase 3: Perte de focus audio (autre application média prioritaire)
      await Future.delayed(const Duration(milliseconds: 80));
      final chunkBeforeFocus = await repository.simulateInterruption(GapReason.audioFocusLoss);
      expect(chunkBeforeFocus, isNotNull);
      expect(chunkBeforeFocus!.chunkIndex, equals(2));
      expect(repository.isCaptureInterrupted, isTrue);
      expect(repository.currentInterruptionReason, equals(GapReason.audioFocusLoss));

      await Future.delayed(const Duration(milliseconds: 50));

      // Reprise 3
      final gapFocus = await repository.resumeAfterInterruption();
      expect(gapFocus, isNotNull);
      expect(gapFocus!.reason, equals(GapReason.audioFocusLoss));

      // Phase 4: Alarme prioritaire
      await Future.delayed(const Duration(milliseconds: 80));
      final chunkBeforeAlarm = await repository.simulateInterruption(GapReason.priorityAlarm);
      expect(chunkBeforeAlarm, isNotNull);
      expect(chunkBeforeAlarm!.chunkIndex, equals(3));
      expect(repository.isCaptureInterrupted, isTrue);

      await Future.delayed(const Duration(milliseconds: 50));

      // Reprise 4
      final gapAlarm = await repository.resumeAfterInterruption();
      expect(gapAlarm, isNotNull);
      expect(gapAlarm!.reason, equals(GapReason.priorityAlarm));
      expect(repository.isCaptureInterrupted, isFalse);

      // Clôture normale de la séance
      await Future.delayed(const Duration(milliseconds: 60));
      final concluded = await repository.concludeSession(session.id);
      expect(concluded.status, equals(MeetingSessionStatus.concluded));

      // Vérification complète de la chronologie SQLite
      final gaps = await repository.getSessionGaps(session.id);
      expect(gaps.length, equals(4));
      expect(gaps[0].reason, equals(GapReason.callIncoming));
      expect(gaps[1].reason, equals(GapReason.screenLockOemSleep));
      expect(gaps[2].reason, equals(GapReason.audioFocusLoss));
      expect(gaps[3].reason, equals(GapReason.priorityAlarm));

      // Vérification stricte des intervalles sans chevauchement ni continuité factice
      for (int i = 0; i < gaps.length; i++) {
        expect(gaps[i].endMs, greaterThanOrEqualTo(gaps[i].startMs));
        if (i > 0) {
          expect(gaps[i].startMs, greaterThanOrEqualTo(gaps[i - 1].endMs));
        }
      }

      // Vérification des chunks scellés (5 chunks au total : 0, 1, 2, 3, 4)
      final chunks = await repository.getSessionChunks(session.id);
      expect(chunks.length, equals(5));
      for (int idx = 0; idx < chunks.length; idx++) {
        expect(chunks[idx].chunkIndex, equals(idx));
        expect(chunks[idx].sha256, matches(r'^[a-f0-9]{64}$'));
        expect(chunks[idx].byteLength, greaterThan(0));
      }

      await repository.dispose();
    });

    test('AC-1 & Hardware: Microphone permission revocation prevents resumption until re-granted', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-2-perm-002',
      );

      final session = await repository.startMeetingNow(command);

      await Future.delayed(const Duration(milliseconds: 100));

      // Révocation de permission micro pendant la séance
      simulatedDevice.permissionGranted = false;
      await repository.simulateInterruption(GapReason.permissionRevoked);

      expect(repository.isCaptureInterrupted, isTrue);
      expect(repository.currentInterruptionReason, equals(GapReason.permissionRevoked));

      // Tentative de reprise alors que la permission est absente
      final failedResume = await repository.resumeAfterInterruption();
      expect(failedResume, isNull, reason: 'La reprise doit être bloquée tant que la permission micro est révoquée');
      expect(repository.isCaptureInterrupted, isTrue);

      // L\'utilisateur réaccorde la permission
      simulatedDevice.permissionGranted = true;

      // La reprise réussit désormais
      final successfulResume = await repository.resumeAfterInterruption();
      expect(successfulResume, isNotNull);
      expect(successfulResume!.reason, equals(GapReason.permissionRevoked));
      expect(repository.isCaptureInterrupted, isFalse);

      await repository.concludeSession(session.id);
      await repository.dispose();
    });

    test('AC-1 & Integrity: Concluding a session during an active interruption seals the in-flight gap into SQLite', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-2-stop-during-gap-003',
      );

      final session = await repository.startMeetingNow(command);

      await Future.delayed(const Duration(milliseconds: 100));

      // Déclenchement d'un appel téléphonique entrant
      await repository.simulateInterruption(GapReason.callIncoming);
      expect(repository.isCaptureInterrupted, isTrue);

      await Future.delayed(const Duration(milliseconds: 50));

      // Clôture de la séance pendant que l'interruption est toujours active
      final concluded = await repository.concludeSession(session.id);
      expect(concluded.status, equals(MeetingSessionStatus.concluded));

      // Le gap en cours doit avoir été scellé et archivé jusqu'à l'instant de fin
      final gaps = await repository.getSessionGaps(session.id);
      expect(gaps.length, equals(1));
      expect(gaps.first.reason, equals(GapReason.callIncoming));
      expect(gaps.first.endMs, greaterThanOrEqualTo(gaps.first.startMs));

      await repository.dispose();
    });

    testWidgets('UI Journey: Interruption badge, alert box, gaps counter and resume action in HomeOperationalScreen', (WidgetTester tester) async {
      final repository = FakeMeetingRepository(simulateOfflineManifest: true);

      await tester.pumpWidget(
        MaterialApp(
          home: HomeOperationalScreen(
            repository: repository,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. Démarrage de la séance
      final startBtnFinder = find.byKey(const Key('btn_start_meeting_now'));
      expect(startBtnFinder, findsOneWidget);
      await tester.tap(startBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      // Vérification séance en cours active
      expect(find.byKey(const Key('badge_session_active')), findsOneWidget);
      expect(find.text('SÉANCE EN COURS'), findsOneWidget);

      // 2. Déclenchement d'une interruption système (Appel entrant)
      await repository.simulateInterruption(GapReason.callIncoming);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Vérification de l'affichage du statut d'interruption
      expect(find.byKey(const Key('badge_session_interrupted')), findsOneWidget);
      expect(find.text('INTERRUPTION DÉTECTÉE'), findsOneWidget);
      expect(find.byKey(const Key('box_interruption_details')), findsOneWidget);
      expect(find.textContaining('Appel entrant (CALL_INCOMING)'), findsOneWidget);
      expect(find.textContaining('Compteur de gaps enregistrés : 0 coupure(s)'), findsOneWidget);

      // 3. Reprise après interruption via le bouton UI officiel
      final resumeBtnFinder = find.byKey(const Key('btn_resume_after_interruption'));
      expect(resumeBtnFinder, findsOneWidget);
      await tester.ensureVisible(resumeBtnFinder);
      await tester.tap(resumeBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Vérification du retour à la séance active avec le compteur de gaps mis à jour
      expect(find.byKey(const Key('badge_session_active')), findsOneWidget);
      expect(find.byKey(const Key('box_timeline_gaps_count')), findsOneWidget);
      expect(find.textContaining('Timeline vérifiée : 1 interruption(s) archivée(s)'), findsOneWidget);

      // 4. Clôture de la séance
      final concludeBtnFinder = find.byKey(const Key('btn_conclude_session'));
      expect(concludeBtnFinder, findsOneWidget);
      await tester.ensureVisible(concludeBtnFinder);
      await tester.tap(concludeBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Retour à l'état de repos
      expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);
      expect(find.byKey(const Key('badge_session_active')), findsNothing);

      await repository.dispose();
    });
  });
}
