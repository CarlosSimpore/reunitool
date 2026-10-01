import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/services/media_sync_backend.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';
import 'package:reunitool_mobile/features/home/screens/home_operational_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 4.4 - Resumable Chunk Sync (Epic 4 : Resilient Mobile Capture & Sync)', () {
    late Directory tempDir;
    late String dbPath;
    late String storageDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('reunitool_ticket_4_4_sync_test_');
      dbPath = '${tempDir.path}/test_sync_manifest.db';
      storageDir = '${tempDir.path}/audio_storage';
      await Directory(storageDir).create(recursive: true);
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    RecordingChunk createChunkWithFile({
      required String sessionId,
      required int chunkIndex,
      required int sessionStartMs,
      required int durationMs,
      required List<int> contentBytes,
    }) {
      final sessionDir = Directory('$storageDir/$sessionId');
      if (!sessionDir.existsSync()) {
        sessionDir.createSync(recursive: true);
      }

      final filePath = '${sessionDir.path}/${sessionId}_chunk_$chunkIndex.m4a';
      final file = File(filePath);
      file.writeAsBytesSync(contentBytes, flush: true);

      final hashStr = sha256.convert(contentBytes).toString();
      return RecordingChunk(
        sessionId: sessionId,
        chunkIndex: chunkIndex,
        sessionStartMs: sessionStartMs,
        sessionEndMs: sessionStartMs + durationMs,
        durationMs: durationMs,
        byteLength: contentBytes.length,
        sha256: hashStr,
        sealedAtUtc: DateTime.now().toUtc(),
        localFilePath: filePath,
      );
    }

    test('AC 1 & Architecture: Resilient chunk sync state transitions in SQLite: RECORDED -> UPLOADING -> UPLOADED -> VERIFIED_SERVER', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final fakeBackend = FakeMediaSyncBackend();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        mediaSyncBackend: fakeBackend,
        baseStorageDirectory: storageDir,
      );

      const sessionId = 'session-sync-nominal-001';

      // 1. Enregistrement local de 2 segments scellés (État initial RECORDED)
      final chunk0 = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 0,
        sessionStartMs: 0,
        durationMs: 60000,
        contentBytes: List<int>.generate(1024, (i) => i % 256),
      );
      final chunk1 = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 1,
        sessionStartMs: 60000,
        durationMs: 60000,
        contentBytes: List<int>.generate(2048, (i) => (i * 3) % 256),
      );

      await manifestDb.insertChunk(chunk0, syncStatus: 'RECORDED');
      await manifestDb.insertChunk(chunk1, syncStatus: 'RECORDED');

      // Vérification état initial dans SQLite
      final initialRecords = await manifestDb.getChunkRecordsForSession(sessionId);
      expect(initialRecords.length, equals(2));
      expect(initialRecords[0].syncStatus, equals('RECORDED'));
      expect(initialRecords[1].syncStatus, equals('RECORDED'));

      // 2. Déclenchement de la synchronisation résiliente
      final manifest = await repository.syncSessionChunks(sessionId);

      // Vérification du manifest global
      expect(manifest.overallSyncState, equals(SyncState.syncedDurable));
      expect(manifest.totalChunks, equals(2));
      expect(manifest.totalByteLength, equals(1024 + 2048));
      expect(manifest.totalDurationMs, equals(120000));

      // 3. Vérification des transitions SQLite et des reçus durables certifiés
      final postSyncRecords = await manifestDb.getChunkRecordsForSession(sessionId);
      expect(postSyncRecords.length, equals(2));

      for (var i = 0; i < postSyncRecords.length; i++) {
        final record = postSyncRecords[i];
        expect(record.syncStatus, equals('VERIFIED_SERVER'));
        expect(record.isVerifiedServer, isTrue);
        expect(record.uploadedBytes, equals(record.chunk.byteLength));
        expect(record.serverStorageKey, contains('reunitool-media'));
        expect(record.serverEtag, isNotEmpty);
        expect(record.verifiedAtUtc, isNotNull);

        // Vérification du reçu durable certifié
        expect(record.receipt, isA<VerifiedDurableReceipt>());
        final receipt = record.receipt as VerifiedDurableReceipt;
        expect(receipt.status, equals('VERIFIED_DURABLE'));
        expect(receipt.sha256Verified, isTrue);
        expect(receipt.sha256, equals(record.chunk.sha256));
        expect(receipt.isIdempotentReplay, isFalse);
      }

      await repository.dispose();
    });

    test('AC 2: Transparent resumption after network drop without re-uploading from offset 0', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final fakeBackend = FakeMediaSyncBackend();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        mediaSyncBackend: fakeBackend,
        baseStorageDirectory: storageDir,
      );

      const sessionId = 'session-sync-network-drop-002';

      // Segment de 2000 octets
      final contentBytes = List<int>.generate(2000, (i) => i % 256);
      final chunk = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 0,
        sessionStartMs: 0,
        durationMs: 60000,
        contentBytes: contentBytes,
      );
      await manifestDb.insertChunk(chunk, syncStatus: 'RECORDED');

      // 1. Injection d'une coupure réseau après 800 octets
      fakeBackend.networkDropAfterBytes = 800;

      await repository.syncSessionChunks(sessionId);

      // Le segment doit être en FAILED_RETRYABLE avec l'offset sécurisé sauvegardé
      final failedRecord = await manifestDb.getChunkRecord(sessionId, 0);
      expect(failedRecord, isNotNull);
      expect(failedRecord!.syncStatus, equals('FAILED_RETRYABLE'));
      expect(failedRecord.isFailedRetryable, isTrue);
      expect(failedRecord.uploadedBytes, equals(800));
      expect(failedRecord.uploadRetryCount, equals(1));

      // Vérification que le fichier local n'a PAS été supprimé
      expect(File(chunk.localFilePath!).existsSync(), isTrue);

      // 2. Reprise du réseau : synchronisation à partir de l'offset 800
      fakeBackend.networkDropAfterBytes = null; // Réseau rétabli

      final manifestResume = await repository.syncSessionChunks(sessionId);
      expect(manifestResume.overallSyncState, equals(SyncState.syncedDurable));

      final resumedRecord = await manifestDb.getChunkRecord(sessionId, 0);
      expect(resumedRecord!.syncStatus, equals('VERIFIED_SERVER'));
      expect(resumedRecord.uploadedBytes, equals(2000));
      expect(resumedRecord.receipt, isA<VerifiedDurableReceipt>());

      await repository.dispose();
    });

    test('AC 3: Expired upload URL auto-renewal and transparent resumption', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final fakeBackend = FakeMediaSyncBackend();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        mediaSyncBackend: fakeBackend,
        baseStorageDirectory: storageDir,
      );

      const sessionId = 'session-sync-url-expiry-003';
      final chunk = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 0,
        sessionStartMs: 0,
        durationMs: 60000,
        contentBytes: List<int>.generate(1500, (i) => i % 256),
      );
      await manifestDb.insertChunk(chunk, syncStatus: 'RECORDED');

      // 1. Simulation d'URL pré-signée expirée
      fakeBackend.shouldExpireNextUrl = true;

      // Déclenchement de la synchronisation
      final manifest = await repository.syncSessionChunks(sessionId);

      // Le moteur de sync doit avoir détecté l'expiration, renouvelé l'URL et achevé le sync
      expect(manifest.overallSyncState, equals(SyncState.syncedDurable));
      expect(fakeBackend.requestUrlCount, greaterThanOrEqualTo(2)); // Renouvellement effectif

      final record = await manifestDb.getChunkRecord(sessionId, 0);
      expect(record!.syncStatus, equals('VERIFIED_SERVER'));

      await repository.dispose();
    });

    test('AC 4: Idempotent duplicate retry returns verified durable receipt with replay flag and zero duplicate assets', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final fakeBackend = FakeMediaSyncBackend();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        mediaSyncBackend: fakeBackend,
        baseStorageDirectory: storageDir,
      );

      const sessionId = 'session-sync-idempotent-004';
      final chunk = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 0,
        sessionStartMs: 0,
        durationMs: 60000,
        contentBytes: List<int>.generate(1200, (i) => i % 256),
      );
      await manifestDb.insertChunk(chunk, syncStatus: 'RECORDED');

      // 1. Première passe de synchronisation
      await repository.syncSessionChunks(sessionId);

      final recordFirst = await manifestDb.getChunkRecord(sessionId, 0);
      expect(recordFirst!.syncStatus, equals('VERIFIED_SERVER'));
      final firstReceipt = recordFirst.receipt as VerifiedDurableReceipt;
      expect(firstReceipt.isIdempotentReplay, isFalse);

      // 2. Seconde passe de synchronisation sur le même chunk (simulate replay)
      final signedUrl = await fakeBackend.requestUploadUrl(
        tenantId: 'org-001',
        sessionId: sessionId,
        chunkIndex: 0,
        sha256: chunk.sha256,
        byteLength: chunk.byteLength,
      );

      final replayReceipt = await fakeBackend.uploadChunkBytes(
        uploadUrl: signedUrl.uploadUrl,
        tenantId: 'org-001',
        chunk: chunk,
        chunkBytes: List<int>.generate(1200, (i) => i % 256),
        byteOffset: 0,
      );

      expect(replayReceipt, isA<VerifiedDurableReceipt>());
      final verifiedReplay = replayReceipt as VerifiedDurableReceipt;
      expect(verifiedReplay.isIdempotentReplay, isTrue);
      expect(verifiedReplay.storageKey, equals(firstReceipt.storageKey));
      expect(verifiedReplay.sha256, equals(firstReceipt.sha256));

      // Aucune duplication d'objet sur le serveur
      expect(fakeBackend.serverStorage.length, equals(1));

      await repository.dispose();
    });

    test('AC 5: Checksum mismatch rejected as CORRUPT_REJECTED with CorruptChunkError without durable certification', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final fakeBackend = FakeMediaSyncBackend();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        mediaSyncBackend: fakeBackend,
        baseStorageDirectory: storageDir,
      );

      const sessionId = 'session-sync-corrupt-005';
      final chunk = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 0,
        sessionStartMs: 0,
        durationMs: 60000,
        contentBytes: List<int>.generate(800, (i) => i % 256),
      );
      await manifestDb.insertChunk(chunk, syncStatus: 'RECORDED');

      // Injection d'une altération de checksum côté serveur
      fakeBackend.shouldRejectChecksum = true;

      final manifest = await repository.syncSessionChunks(sessionId);
      expect(manifest.overallSyncState, equals(SyncState.corruptRejected));

      final record = await manifestDb.getChunkRecord(sessionId, 0);
      expect(record!.syncStatus, equals('CORRUPT_REJECTED'));
      expect(record.isCorruptRejected, isTrue);
      expect(record.receipt, isNull);

      await repository.dispose();
    });

    test('AC 6 & Safety Rule: Strict prohibition of local file purge before durable certified receipt (VERIFIED_SERVER)', () async {
      final manifestDb = LocalManifestDatabase();
      await manifestDb.init(path: dbPath);
      final fakeBackend = FakeMediaSyncBackend();

      final repository = FakeMeetingRepository(
        manifestDb: manifestDb,
        mediaSyncBackend: fakeBackend,
        baseStorageDirectory: storageDir,
      );

      const sessionId = 'session-sync-safe-purge-006';
      final chunk = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 0,
        sessionStartMs: 0,
        durationMs: 60000,
        contentBytes: List<int>.generate(1000, (i) => i % 256),
      );
      await manifestDb.insertChunk(chunk, syncStatus: 'RECORDED');
      final localFile = File(chunk.localFilePath!);
      expect(localFile.existsSync(), isTrue);

      // 1. TENTATIVE DE PURGE À L'ÉTAT "RECORDED" -> DOIT ÉCHOUER IMMÉDIATEMENT
      expect(
        () async => await repository.purgeChunkLocalFile(sessionId, 0),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Règle de sûreté stricte'),
        )),
      );
      expect(localFile.existsSync(), isTrue); // Fichier intact !

      // 2. TENTATIVE DE PURGE À L'ÉTAT "UPLOADING" -> DOIT ÉCHOUER IMMÉDIATEMENT
      await manifestDb.updateChunkSyncStatus(sessionId, 0, 'UPLOADING');
      expect(
        () async => await repository.purgeChunkLocalFile(sessionId, 0),
        throwsA(isA<StateError>()),
      );
      expect(localFile.existsSync(), isTrue);

      // 3. TENTATIVE DE PURGE À L'ÉTAT "UPLOADED" (sans reçu durable certifié) -> DOIT ÉCHOUER IMMÉDIATEMENT
      await manifestDb.updateChunkSyncStatus(sessionId, 0, 'UPLOADED');
      expect(
        () async => await repository.purgeChunkLocalFile(sessionId, 0),
        throwsA(isA<StateError>()),
      );
      expect(localFile.existsSync(), isTrue);

      // 4. TENTATIVE DE PURGE À L'ÉTAT "FAILED_RETRYABLE" -> DOIT ÉCHOUER IMMÉDIATEMENT
      await manifestDb.updateChunkSyncStatus(sessionId, 0, 'FAILED_RETRYABLE');
      expect(
        () async => await repository.purgeChunkLocalFile(sessionId, 0),
        throwsA(isA<StateError>()),
      );
      expect(localFile.existsSync(), isTrue);

      // 5. SYNCHRONISATION COMPLÈTE JUSQU'À L'ÉTAT "VERIFIED_SERVER"
      await repository.syncSessionChunks(sessionId);
      final verifiedRecord = await manifestDb.getChunkRecord(sessionId, 0);
      expect(verifiedRecord!.syncStatus, equals('VERIFIED_SERVER'));
      expect(verifiedRecord.canPurgeLocalFile, isTrue);

      // 6. PURGE SÉCURISÉE AUTORISÉE
      final purged = await repository.purgeChunkLocalFile(sessionId, 0);
      expect(purged, isTrue);
      expect(localFile.existsSync(), isFalse); // Fichier supprimé en toute sécurité !

      final postPurgeRecord = await manifestDb.getChunkRecord(sessionId, 0);
      expect(postPurgeRecord!.chunk.localFilePath, isNull);

      await repository.dispose();
    });

    test('AC 7: Process restart preserves SQLite sync state and resumes cleanly from stored offset', () async {
      // 1. Initialisation avant coupure
      final manifestDb1 = LocalManifestDatabase();
      await manifestDb1.init(path: dbPath);

      const sessionId = 'session-sync-restart-007';
      final chunk0 = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 0,
        sessionStartMs: 0,
        durationMs: 60000,
        contentBytes: List<int>.generate(1000, (i) => i % 256),
      );
      final chunk1 = createChunkWithFile(
        sessionId: sessionId,
        chunkIndex: 1,
        sessionStartMs: 60000,
        durationMs: 60000,
        contentBytes: List<int>.generate(2000, (i) => (i * 2) % 256),
      );

      await manifestDb1.insertChunk(chunk0, syncStatus: 'VERIFIED_SERVER');
      // Chunk 0 certifié durable
      await manifestDb1.updateChunkSyncProgress(
        sessionId,
        0,
        syncStatus: 'VERIFIED_SERVER',
        uploadedBytes: 1000,
        serverStorageKey: 's3://reunitool-media/org-001/$sessionId/chunks/chunk_0.m4a',
        serverEtag: '"etag-1000"',
        verifiedAtUtc: DateTime.now().toUtc(),
        receipt: VerifiedDurableReceipt(
          sessionId: sessionId,
          chunkIndex: 0,
          storageKey: 's3://reunitool-media/org-001/$sessionId/chunks/chunk_0.m4a',
          sha256Verified: true,
          sha256: chunk0.sha256,
          byteLength: 1000,
          etag: '"etag-1000"',
          verifiedAtUtc: DateTime.now().toUtc(),
        ),
      );

      // Chunk 1 partiellement téléversé au moment de la fermeture brutale
      await manifestDb1.insertChunk(chunk1, syncStatus: 'FAILED_RETRYABLE');
      await manifestDb1.updateChunkSyncProgress(
        sessionId,
        1,
        syncStatus: 'FAILED_RETRYABLE',
        uploadedBytes: 1200,
        uploadRetryCount: 1,
      );

      await manifestDb1.close();

      // 2. Redémarrage de l'application (Nouveau runtime sur la même base SQLite)
      final manifestDb2 = LocalManifestDatabase();
      await manifestDb2.init(path: dbPath);
      final fakeBackend = FakeMediaSyncBackend();
      fakeBackend.partialUploadedOffsets['${sessionId}_chunk_1'] = 1200;

      final repository2 = FakeMeetingRepository(
        manifestDb: manifestDb2,
        mediaSyncBackend: fakeBackend,
        baseStorageDirectory: storageDir,
      );

      // Vérification persistance SQLite post-redémarrage
      final recordsAfterReboot = await manifestDb2.getChunkRecordsForSession(sessionId);
      expect(recordsAfterReboot[0].syncStatus, equals('VERIFIED_SERVER'));
      expect(recordsAfterReboot[1].syncStatus, equals('FAILED_RETRYABLE'));
      expect(recordsAfterReboot[1].uploadedBytes, equals(1200));

      // 3. Reprise de la synchronisation
      final manifestReboot = await repository2.syncSessionChunks(sessionId);
      expect(manifestReboot.overallSyncState, equals(SyncState.syncedDurable));

      final finalChunk1 = await manifestDb2.getChunkRecord(sessionId, 1);
      expect(finalChunk1!.syncStatus, equals('VERIFIED_SERVER'));
      expect(finalChunk1.uploadedBytes, equals(2000));

      await repository2.dispose();
    });

    testWidgets('UI Journey: Operational synchronization card, progress gauge and actions on HomeOperationalScreen', (WidgetTester tester) async {
      final repository = FakeMeetingRepository(
        simulateChunkSync: true,
      );

      // 1. Démarrer une séance pour avoir une session active
      const command = StartMeetingCommand(
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        idempotencyKey: 'idem-4-4-widget-001',
        sourceType: CaptureSourceType.mobileMic,
      );
      await repository.startMeetingNow(command);

      // 2. Rendu de HomeOperationalScreen
      await tester.pumpWidget(
        MaterialApp(
          home: HomeOperationalScreen(repository: repository),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Vérification présence de la carte opérationnelle de synchronisation
      expect(find.byKey(const Key('card_chunk_sync_operational')), findsOneWidget);
      expect(find.text('EN ATTENTE DE SYNCHRONISATION'), findsOneWidget);
      expect(find.byKey(const Key('gauge_chunk_sync_progress')), findsOneWidget);
      expect(find.byKey(const Key('btn_trigger_chunk_sync')), findsOneWidget);

      // 3. Déclenchement de la synchronisation via le bouton UI
      final syncBtn = find.byKey(const Key('btn_trigger_chunk_sync'));
      await tester.ensureVisible(syncBtn);
      await tester.tap(syncBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Vérification du statut après synchronisation UI
      expect(find.text('SYNCHRONISÉ (DURABLE) • REÇU CERTIFIÉ'), findsOneWidget);
      expect(find.text('2/2 segment(s) vérifié(s) (100%)'), findsOneWidget);
      expect(find.byKey(const Key('btn_purge_verified_chunks')), findsOneWidget);

      // 4. Purge sécurisée des segments vérifiés via l'UI
      final purgeBtn = find.byKey(const Key('btn_purge_verified_chunks'));
      await tester.ensureVisible(purgeBtn);
      await tester.tap(purgeBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('2 segment(s) vérifié(s) purgé(s) localement en toute sécurité.'), findsOneWidget);

      await repository.dispose();
    });
  });
}
