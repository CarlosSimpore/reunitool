import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/services/resilient_capture_engine.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';
import 'package:reunitool_mobile/features/home/screens/home_operational_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 4.3 - Crash Recovery (Epic 4 : Resilient Mobile Capture & Sync)', () {
    late Directory tempDir;
    late String dbPath;
    late String storageDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('reunitool_ticket_4_3_crash_test_');
      dbPath = '${tempDir.path}/test_crash_recovery_manifest.db';
      storageDir = '${tempDir.path}/audio_storage';
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    test('AC-1: Intact sealed chunk restoration and bit-for-bit SHA-256 verification after simulated process crash', () async {
      // Phase 1: Session d'enregistrement nominale avec rotation de chunks
      final manifestDb1 = LocalManifestDatabase();
      await manifestDb1.init(path: dbPath);
      final simulatedDevice1 = SimulatedAudioDevice();

      final engine1 = ResilientCaptureEngine(
        device: simulatedDevice1,
        manifestDb: manifestDb1,
        baseStorageDirectory: storageDir,
        // Chunks de 150ms pour produire rapidement des segments scellés intègres
      );

      const sessionId = 'sess-crash-ac1-001';
      const meetingId = 'mtg-101';
      const tenantId = 'org-001';

      await engine1.startCapture(
        sessionId: sessionId,
        meetingId: meetingId,
        tenantId: tenantId,
        chunkDuration: const Duration(milliseconds: 100),
      );

      // Laisser tourner pour sceller au moins 2 chunks (0 et 1)
      int waitLoops = 0;
      while (waitLoops < 25) {
        final existing = await manifestDb1.getChunksForSession(sessionId);
        if (existing.length >= 2) break;
        await Future.delayed(const Duration(milliseconds: 50));
        waitLoops++;
      }

      // Phase 2: Arrêt brutal du processus / crash OS (simulate kill -9)
      // Ni stopCapture() ni concludeSession() ne sont appelés
      await engine1.dispose();

      // Phase 3: Redémarrage de l'application sur la même base SQLite
      final manifestDb2 = LocalManifestDatabase();
      await manifestDb2.init(path: dbPath);
      final simulatedDevice2 = SimulatedAudioDevice();

      final engine2 = ResilientCaptureEngine(
        device: simulatedDevice2,
        manifestDb: manifestDb2,
        baseStorageDirectory: storageDir,
      );

      // Vérifier que la session est en attente de récupération
      final active = await manifestDb2.getActiveSession();
      expect(active, isNotNull);
      expect(active!.sessionId, equals(sessionId));

      // Lancement de la procédure de réconciliation et restauration au démarrage
      final recovery = await engine2.recoverUnsealedSessionOnStartup(resumeRecording: false);
      expect(recovery.sessionRecovered, isTrue);
      expect(recovery.sessionId, equals(sessionId));

      // Vérification que tous les segments scellés sont intègres avec leur signature SHA-256 bit-à-bit
      final isIntegrityValid = await engine2.verifySessionIntegrity(sessionId);
      expect(isIntegrityValid, isTrue);

      final chunks = await manifestDb2.getChunksForSession(sessionId);
      expect(chunks.length, greaterThanOrEqualTo(2));

      for (final chunk in chunks) {
        final file = File(chunk.localFilePath!);
        expect(file.existsSync(), isTrue);
        final bytes = file.readAsBytesSync();
        final expectedHash = sha256.convert(bytes).toString();
        expect(chunk.sha256, equals(expectedHash));
      }

      await engine2.dispose();
      await manifestDb2.close();
    });

    test('AC-2: Maximum loss bound strictly to unsealed segment (POC-1 bound, chunks 5-10s)', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repo = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(milliseconds: 100),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-3-loss-bound-002',
      );

      final session = await repo.startMeetingNow(command);

      // Rotation de 2 chunks complets (0 et 1)
      await Future.delayed(const Duration(milliseconds: 400));

      // Interruption brutale du device sans fermeture propre
      await repo.dispose();

      // Nouvelle instance simulant le relancement de l'application
      final manifestDbRecover = LocalManifestDatabase();
      await manifestDbRecover.init(path: dbPath);
      final repoRecover = FakeMeetingRepository(
        manifestDb: manifestDbRecover,
        audioCaptureDevice: SimulatedAudioDevice(),
        baseStorageDirectory: storageDir,
      );

      final recovery = await repoRecover.recoverUnsealedSession();
      expect(recovery.sessionRecovered, isTrue);

      // Les chunks scellés avant le crash sont préservés
      final chunks = await repoRecover.getSessionChunks(session.id);
      expect(chunks.length, greaterThanOrEqualTo(2));

      // Aucun chunk scellé antérieur n'a été corrompu ou perdu
      expect(chunks[0].chunkIndex, equals(0));
      expect(chunks[1].chunkIndex, equals(1));
      expect(chunks.every((c) => c.byteLength > 0), isTrue);

      await repoRecover.dispose();
    });

    test('AC-3: Zero bogus continuity with explicit TimelineGap (APP_CRASH_RECOVERY) between last sealed chunk and recovery instant', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repo = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(milliseconds: 150),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-3-continuity-003',
      );

      final session = await repo.startMeetingNow(command);
      await Future.delayed(const Duration(milliseconds: 250));

      // Crash
      await repo.dispose();

      // Pause réelle simulant le temps d'arrêt de l'application / redémarrage
      await Future.delayed(const Duration(milliseconds: 100));

      // Restauration
      final manifestDb2 = LocalManifestDatabase();
      await manifestDb2.init(path: dbPath);
      final repo2 = FakeMeetingRepository(
        manifestDb: manifestDb2,
        audioCaptureDevice: SimulatedAudioDevice(),
        baseStorageDirectory: storageDir,
      );

      final recovery = await repo2.recoverUnsealedSession();
      expect(recovery.sessionRecovered, isTrue);
      expect(recovery.crashGap, isNotNull);
      expect(recovery.crashGap!.reason, equals(GapReason.appCrashRecovery));

      // Zéro extrapolation fictive : l'intervalle est explicitement enregistré dans SQLite
      final gaps = await repo2.getSessionGaps(session.id);
      expect(gaps.length, equals(1));
      expect(gaps.first.reason, equals(GapReason.appCrashRecovery));
      expect(gaps.first.endMs, greaterThan(gaps.first.startMs));
      expect(gaps.first.durationMs, greaterThan(0));

      // Clôture propre
      final concluded = await repo2.concludeSession(session.id);
      expect(concluded.status, equals(MeetingSessionStatus.concluded));

      await repo2.dispose();
    });

    test('AC-4: Filesystem sanitation: purges corrupt / orphan / zero-byte files from disk while preserving sealed chunks', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repo = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(milliseconds: 100),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-3-sanitize-004',
      );

      final session = await repo.startMeetingNow(command);
      await Future.delayed(const Duration(milliseconds: 350));

      // Crash
      await repo.dispose();

      // Injection délibérée de fichiers orphelins et corrompus dans le dossier de la session
      final sessionDir = Directory('$storageDir/${session.id}');
      expect(sessionDir.existsSync(), isTrue);

      final corruptTmpFile = File('${sessionDir.path}/incomplete_upload.tmp');
      await corruptTmpFile.writeAsString('corrupted temp garbage data');

      final emptyOrphanFile = File('${sessionDir.path}/${session.id}_orphan_empty.m4a');
      await emptyOrphanFile.writeAsBytes([]);

      expect(corruptTmpFile.existsSync(), isTrue);
      expect(emptyOrphanFile.existsSync(), isTrue);

      // Redémarrage et réconciliation
      final manifestDb2 = LocalManifestDatabase();
      await manifestDb2.init(path: dbPath);
      final repo2 = FakeMeetingRepository(
        manifestDb: manifestDb2,
        audioCaptureDevice: SimulatedAudioDevice(),
        baseStorageDirectory: storageDir,
      );

      final recovery = await repo2.recoverUnsealedSession();
      expect(recovery.sessionRecovered, isTrue);

      // Vérification de la purge : les fichiers temporaires/orphelins/vides sont supprimés
      expect(recovery.purgedOrphanFilesCount, greaterThanOrEqualTo(2));
      expect(corruptTmpFile.existsSync(), isFalse);
      expect(emptyOrphanFile.existsSync(), isFalse);

      // Les fichiers scellés intègres sont préservés
      final chunks = await repo2.getSessionChunks(session.id);
      expect(chunks.isNotEmpty, isTrue);
      for (final chunk in chunks) {
        expect(File(chunk.localFilePath!).existsSync(), isTrue);
      }

      await repo2.dispose();
    });

    test('AC-5: Operational resumption: Seamless recording resumption creates subsequent chunk after crash gap', () async {
      final manifestDb1 = LocalManifestDatabase();
      await manifestDb1.init(path: dbPath);
      final simulatedDevice1 = SimulatedAudioDevice();

      final engine1 = ResilientCaptureEngine(
        device: simulatedDevice1,
        manifestDb: manifestDb1,
        baseStorageDirectory: storageDir,
      );

      const sessionId = 'sess-crash-resume-005';
      const meetingId = 'mtg-101';
      const tenantId = 'org-001';

      await engine1.startCapture(
        sessionId: sessionId,
        meetingId: meetingId,
        tenantId: tenantId,
        chunkDuration: const Duration(milliseconds: 150),
      );

      await Future.delayed(const Duration(milliseconds: 250));
      await engine1.dispose();

      // Redémarrage avec reprise active de l'enregistrement
      final manifestDb2 = LocalManifestDatabase();
      await manifestDb2.init(path: dbPath);
      final simulatedDevice2 = SimulatedAudioDevice();

      final engine2 = ResilientCaptureEngine(
        device: simulatedDevice2,
        manifestDb: manifestDb2,
        baseStorageDirectory: storageDir,
      );

      final recovery = await engine2.recoverUnsealedSessionOnStartup(resumeRecording: true);
      expect(recovery.sessionRecovered, isTrue);
      expect(engine2.isRecording, isTrue);
      expect(engine2.activeSession, isNotNull);
      expect(engine2.activeSession!.sessionId, equals(sessionId));

      // Laisser tourner le nouvel enregistrement
      await Future.delayed(const Duration(milliseconds: 200));

      final finalChunks = await engine2.stopCapture();
      expect(finalChunks.length, greaterThanOrEqualTo(2));

      // Vérification que le nouveau chunk a un index supérieur
      final lastChunk = finalChunks.last;
      expect(lastChunk.sessionStartMs, greaterThanOrEqualTo(recovery.crashGap!.endMs));

      await engine2.dispose();
      await manifestDb2.close();
    });

    testWidgets('AC-6 & UI Journey: HomeOperationalScreen detects unsealed session, displays emergency banner, allows resume or clean conclusion', (WidgetTester tester) async {
      final repository = FakeMeetingRepository(
        simulatePendingCrash: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeOperationalScreen(
            repository: repository,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. Détection au lancement : affichage de la carte de reprise d'urgence
      expect(find.byKey(const Key('card_crash_recovery_emergency')), findsOneWidget);
      expect(find.text('INCIDENT SYSTÈME DÉTECTÉ • SESSION NON CONCLUE'), findsOneWidget);
      expect(find.textContaining('sess-crash-simulated-001'), findsOneWidget);
      expect(find.byKey(const Key('btn_crash_resume_recording')), findsOneWidget);
      expect(find.byKey(const Key('btn_crash_conclude_session')), findsOneWidget);

      // 2. Action: Reprendre l'enregistrement
      final resumeBtnFinder = find.byKey(const Key('btn_crash_resume_recording'));
      await tester.ensureVisible(resumeBtnFinder);
      await tester.tap(resumeBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // La carte d'urgence disparaît après la reprise
      expect(find.byKey(const Key('card_crash_recovery_emergency')), findsNothing);
      expect(find.textContaining('Session restaurée'), findsOneWidget);

      await repository.dispose();
    });

    testWidgets('AC-6 & UI Journey (Finalisation alternative): Cleanly concludes crashed session from emergency card', (WidgetTester tester) async {
      final repository = FakeMeetingRepository(
        simulatePendingCrash: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeOperationalScreen(
            repository: repository,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('card_crash_recovery_emergency')), findsOneWidget);

      // Action: Finaliser proprement la séance
      final concludeBtnFinder = find.byKey(const Key('btn_crash_conclude_session'));
      await tester.ensureVisible(concludeBtnFinder);
      await tester.tap(concludeBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // La carte d'urgence disparaît et la session est archivée
      expect(find.byKey(const Key('card_crash_recovery_emergency')), findsNothing);
      expect(find.textContaining('Session post-incident finalisée'), findsOneWidget);

      await repository.dispose();
    });
  });
}
