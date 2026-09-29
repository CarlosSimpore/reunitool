import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 4.1 - Local Capture Manifest (Epic 4 : Resilient Mobile Capture & Sync)', () {
    late Directory tempDir;
    late String dbPath;
    late String storageDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('reunitool_ticket_4_1_test_');
      dbPath = '${tempDir.path}/test_manifest.db';
      storageDir = '${tempDir.path}/audio_storage';
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    test('AC-1 & Architecture: Offline recording, sequential chunking (~60s), SHA-256 seal & SQLite manifest behind FakeMeetingRepository', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(milliseconds: 200),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-1-nominal-001',
        sourceType: CaptureSourceType.mobileMic,
      );

      // 1. Démarrage de la séance avec captation locale
      final session = await repository.startMeetingNow(command);
      expect(session.status, equals(MeetingSessionStatus.active));
      expect(session.isActive, isTrue);
      expect(session.captureSources.length, equals(1));

      final source = session.captureSources.first;
      expect(source.adapterDescriptor, contains('Local Audio Manifest Recorder'));
      expect(source.metadata['offlineFirst'], isTrue);

      // 2. Laisser tourner la captation pour produire au moins 2 rotations de chunks
      await Future.delayed(const Duration(milliseconds: 700));

      // 3. Clôture de la séance : scellement du dernier chunk en vol
      final concludedSession = await repository.concludeSession(session.id);
      expect(concludedSession.status, equals(MeetingSessionStatus.concluded));
      expect(concludedSession.endedAt, isNotNull);

      // 4. Vérification du manifest append-only SQLite
      final chunks = await repository.getSessionChunks(session.id);
      expect(chunks.length, greaterThanOrEqualTo(2));

      for (int i = 0; i < chunks.length; i++) {
        final chunk = chunks[i];
        expect(chunk.sessionId, equals(session.id));
        expect(chunk.chunkIndex, equals(i));
        expect(chunk.sha256, matches(r'^[a-f0-9]{64}$'));
        expect(chunk.byteLength, greaterThan(0));
        expect(chunk.sessionEndMs, greaterThanOrEqualTo(chunk.sessionStartMs));

        // Vérification cryptographique : le hash SHA-256 correspond bit-à-bit au fichier sur disque flash
        final file = File(chunk.localFilePath!);
        expect(file.existsSync(), isTrue);
        final fileBytes = file.readAsBytesSync();
        final actualHash = sha256.convert(fileBytes).toString();
        expect(chunk.sha256, equals(actualHash));
      }

      // Vérification des métriques de session
      final metrics = await repository.getCaptureMetrics(session.id);
      expect(metrics, isNotNull);
      expect(metrics!.totalChunksSealed, equals(chunks.length));
      expect(metrics.totalBytes, greaterThan(0));
      expect(metrics.isResilient, isTrue);

      await repository.dispose();
    });

    test('AC-1 & Fault Tolerance: Restores manifest and salvages in-flight chunk after process death (crash recovery)', () async {
      // 1. Première exécution de l'application
      final manifestDb1 = LocalManifestDatabase();
      await manifestDb1.init(path: dbPath);
      final simulatedDevice1 = SimulatedAudioDevice();

      final repo1 = FakeMeetingRepository(
        manifestDb: manifestDb1,
        audioCaptureDevice: simulatedDevice1,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(seconds: 10),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-1-crash-002',
      );

      final session1 = await repo1.startMeetingNow(command);

      // Laisser écrire des données audio
      await Future.delayed(const Duration(milliseconds: 250));

      // 2. Mort subite du processus (Crash OS / coupure batterie / mémoire saturée)
      // L'instance 1 est interrompue sans appeler concludeSession()
      await repo1.dispose();

      // 3. Redémarrage de l'application : nouvelle instance FakeMeetingRepository sur la même base SQLite
      final manifestDb2 = LocalManifestDatabase();
      await manifestDb2.init(path: dbPath);
      final simulatedDevice2 = SimulatedAudioDevice();

      final repo2 = FakeMeetingRepository(
        manifestDb: manifestDb2,
        audioCaptureDevice: simulatedDevice2,
        baseStorageDirectory: storageDir,
      );

      // Récupération de la session active persistée en base locale
      final recoveredActive = await repo2.getActiveSession('mtg-101');
      expect(recoveredActive, isNotNull);
      expect(recoveredActive!.id, equals(session1.id));
      expect(recoveredActive.status, equals(MeetingSessionStatus.active));

      // Exécution de la procédure de reprise sur incident
      final recovery = await repo2.recoverUnsealedSession();
      expect(recovery.sessionRecovered, isTrue);
      expect(recovery.salvagedChunk, isNotNull);
      expect(recovery.salvagedChunk!.byteLength, greaterThan(0));
      expect(recovery.salvagedChunk!.sha256, matches(r'^[a-f0-9]{64}$'));

      // Vérification de la présence de l'écart explicite TimelineGap (sans extrapolation temporelle fictive)
      expect(recovery.crashGap, isNotNull);
      expect(recovery.crashGap!.reason, equals(GapReason.appCrashRecovery));

      final gaps = await repo2.getSessionGaps(session1.id);
      expect(gaps.length, equals(1));
      expect(gaps.first.reason, equals(GapReason.appCrashRecovery));

      // Vérification du manifest restauré
      final chunks = await repo2.getSessionChunks(session1.id);
      expect(chunks.length, equals(1));
      expect(chunks.first.chunkIndex, equals(0));

      // Clôture normale de la session récupérée
      final concluded = await repo2.concludeSession(session1.id);
      expect(concluded.status, equals(MeetingSessionStatus.concluded));

      await repo2.dispose();
    });

    test('AC-1 & Resilience: Zero network loss (all media, hashes and metadata reside locally on flash)', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(milliseconds: 150),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-1-offline-003',
      );

      final session = await repository.startMeetingNow(command);

      // Simulation d'une session complète en zone blanche (hors-réseau total)
      await Future.delayed(const Duration(milliseconds: 400));
      await repository.concludeSession(session.id);

      final chunks = await repository.getSessionChunks(session.id);
      expect(chunks.isNotEmpty, isTrue);

      // Aucun chunk n'a été perdu et tous les fichiers sont intègres sur flash locale
      for (final chunk in chunks) {
        final f = File(chunk.localFilePath!);
        expect(f.existsSync(), isTrue);
        expect(f.lengthSync(), equals(chunk.byteLength));
      }

      await repository.dispose();
    });

    test('AC-2 & Security: Invalid or unauthorized commands fail without partial state mutation', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: SimulatedAudioDevice(),
        baseStorageDirectory: storageDir,
      );

      // 1. Commande avec tenant non autorisé
      const unauthorizedCommand = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-pirate-999',
        idempotencyKey: 'idem-unauthorized',
      );

      expect(
        () => repository.startMeetingNow(unauthorizedCommand),
        throwsA(isA<ArgumentError>()),
      );

      // Vérification de l'absence de mutation d'état
      final active = await repository.getActiveSession('mtg-101');
      expect(active, isNull);
      final storedSessions = await manifestDb.getMeetingSessionsForMeeting('mtg-101');
      expect(storedSessions, isEmpty);

      // 2. Commande avec réunion inexistante
      const invalidMeetingCommand = StartMeetingCommand(
        meetingId: 'mtg-non-existent-999',
        tenantId: 'org-001',
        idempotencyKey: 'idem-invalid-mtg',
      );

      expect(
        () => repository.startMeetingNow(invalidMeetingCommand),
        throwsA(isA<ArgumentError>()),
      );

      // 3. Commande avec champs vides
      expect(
        () => const StartMeetingCommand(
          meetingId: '',
          tenantId: 'org-001',
          idempotencyKey: 'idem-blank',
        ).validate(),
        throwsArgumentError,
      );

      await repository.dispose();
    });

    test('Edges & Idempotency: Duplicate or stale command returns active session without duplicate recording', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final simulatedDevice = SimulatedAudioDevice();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        audioCaptureDevice: simulatedDevice,
        baseStorageDirectory: storageDir,
        chunkDuration: const Duration(milliseconds: 200),
      );

      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-1-idempotency-key',
      );

      final session1 = await repository.startMeetingNow(command);

      // Deuxième appel avec la même clé d'idempotence (ex: double-clic ou retry)
      final session2 = await repository.startMeetingNow(command);

      expect(session2.id, equals(session1.id));
      expect(session2.startedAt, equals(session1.startedAt));

      // La séance reste active sans avoir dupliqué la session en base locale
      final sessionsInDb = await manifestDb.getMeetingSessionsForMeeting('mtg-101');
      expect(sessionsInDb.length, equals(1));

      await repository.concludeSession(session1.id);
      await repository.dispose();
    });
  });
}

