import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/contracts/contracts.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 13.3: Local Purge Eligibility & Retention Verification (Epic 13)', () {
    final fixturesDir = Directory('../../packages/contracts/fixtures/golden');

    String loadFixture(String filename) {
      final file = File('${fixturesDir.path}/$filename');
      if (!file.existsSync()) {
        throw StateError('Fixture file not found at: ${file.path}');
      }
      return file.readAsStringSync();
    }

    test('AC 1 & Contract: LocalPurgeEligibility deserializes from golden fixtures and roundtrips', () {
      // 1. Eligible fixture
      final eligibleJson = jsonDecode(loadFixture('local_purge_eligible.json')) as Map<String, dynamic>;
      final eligible = LocalPurgeEligibility.fromJson(eligibleJson);

      expect(eligible.sessionId, 'ses-2026-09-28-codir-001');
      expect(eligible.tenantId, 'org-001');
      expect(eligible.meetingId, 'meet-2026-09-28-codir');
      expect(eligible.isEligible, isTrue);
      expect(eligible.reason, PurgeRefusalReason.eligible);
      expect(eligible.totalChunks, 4);
      expect(eligible.verifiedChunks, 4);
      expect(eligible.hasActiveLegalHold, isFalse);
      expect(eligible.isSignatureValid, isTrue);
      expect(eligible.signature, startsWith('sig-srv-cert-'));

      final serializedEligible = eligible.toJson();
      expect(serializedEligible['isEligible'], isTrue);
      expect(serializedEligible['reason'], 'ELIGIBLE');

      // 2. Held fixture
      final heldJson = jsonDecode(loadFixture('local_purge_held.json')) as Map<String, dynamic>;
      final held = LocalPurgeEligibility.fromJson(heldJson);

      expect(held.sessionId, 'ses-2026-09-28-litigation-002');
      expect(held.isEligible, isFalse);
      expect(held.reason, PurgeRefusalReason.activeLegalHold);
      expect(held.hasActiveLegalHold, isTrue);
      expect(held.isSignatureValid, isFalse);
    });

    test('Failure Mode 1: Accepted-only upload retains local media and refuses purge', () async {
      // Setup mock sync progress where chunks are uploaded but not verified durable
      final repository = FakeMeetingRepository(simulateChunkSync: true);

      // In simulateChunkSync, initially totalChunks=2, verifiedChunks=0, recordedChunks=2
      final eligibility = await repository.evaluateLocalPurgeEligibility('sess-mock-sync-001');

      expect(eligibility.isEligible, isFalse);
      expect(eligibility.reason, PurgeRefusalReason.partialUpload);
      expect(eligibility.isSignatureValid, isFalse);

      // Attempting purge with an uneligible token fails
      final cmd = ExecuteLocalPurgeCommand(
        sessionId: 'sess-mock-sync-001',
        tenantId: 'org-001',
        actorId: 'usr-operator',
        eligibilityToken: eligibility,
      );
      expect(() => repository.executeVerifiedLocalPurge(cmd), throwsA(isA<LocalPurgeRefusalException>()));
    });

    test('Failure Mode 2: Active Legal Hold strictly blocks purge even when all chunks are verified durable', () async {
      final repository = FakeMeetingRepository(simulateChunkSync: true);

      // Sync session chunks to make them 100% verified durable
      await repository.syncSessionChunks('sess-mock-sync-001');

      // Evaluate eligibility WITH simulated legal hold
      final eligibilityWithHold = await repository.evaluateLocalPurgeEligibility(
        'sess-mock-sync-001',
        simulateLegalHold: true,
      );

      expect(eligibilityWithHold.hasActiveLegalHold, isTrue);
      expect(eligibilityWithHold.isEligible, isFalse);
      expect(eligibilityWithHold.reason, PurgeRefusalReason.activeLegalHold);

      final cmd = ExecuteLocalPurgeCommand(
        sessionId: 'sess-mock-sync-001',
        tenantId: 'org-001',
        actorId: 'usr-operator',
        eligibilityToken: eligibilityWithHold,
      );
      expect(() => repository.executeVerifiedLocalPurge(cmd), throwsA(isA<LocalPurgeLegalHoldException>()));
    });

    test('Failure Mode 3: Cross-tenant purge attempt fails closed without file deletion', () async {
      final repository = FakeMeetingRepository(simulateChunkSync: true);
      await repository.syncSessionChunks('sess-mock-sync-001');

      // Eligible token for authorized tenant
      final validEligibility = await repository.evaluateLocalPurgeEligibility('sess-mock-sync-001');

      // Attempting purge on another tenant
      final crossTenantCmd = ExecuteLocalPurgeCommand(
        sessionId: 'sess-mock-sync-001',
        tenantId: 'cross-tenant-intruder',
        actorId: 'usr-attacker',
        eligibilityToken: validEligibility, // contains org-001
      );

      expect(() => repository.executeVerifiedLocalPurge(crossTenantCmd), throwsA(isA<LocalPurgeTenantMismatchException>()));
    });

    test('Failure Mode 4: Forged or unsigned eligibility token is rejected', () {
      final forgedToken = LocalPurgeEligibility(
        sessionId: 'ses-forged',
        tenantId: 'org-001',
        meetingId: 'meet-001',
        isEligible: true,
        reason: PurgeRefusalReason.eligible,
        totalChunks: 2,
        verifiedChunks: 2,
        hasActiveLegalHold: false,
        signature: 'fake-unsigned-token', // Missing 'sig-srv-cert-'
        evaluatedAt: DateTime.parse('2026-09-28T18:00:00.000Z'),
      );

      final cmd = ExecuteLocalPurgeCommand(
        sessionId: 'ses-forged',
        tenantId: 'org-001',
        actorId: 'usr-operator',
        eligibilityToken: forgedToken,
      );

      expect(() => cmd.validate(), throwsA(isA<LocalPurgeRefusalException>()));
    });

    test('Happy Path: Fully verified session without legal hold purges verified manifest and logs audit', () async {
      final repository = FakeMeetingRepository(simulateChunkSync: true);

      // 1. Synchronisation des segments jusqu'au statut durable vérifié
      await repository.syncSessionChunks('sess-mock-sync-001');
      final progress = await repository.getSessionSyncProgress('sess-mock-sync-001');
      expect(progress.verifiedChunks, progress.totalChunks);
      expect(progress.verifiedChunks, 2);

      // 2. Évaluation de l'éligibilité : accordée et signée
      final eligibility = await repository.evaluateLocalPurgeEligibility('sess-mock-sync-001');
      expect(eligibility.isEligible, isTrue);
      expect(eligibility.reason, PurgeRefusalReason.eligible);
      expect(eligibility.isSignatureValid, isTrue);
      expect(eligibility.signature, startsWith('sig-srv-cert-'));

      // 3. Exécution de la purge locale certifiée
      final cmd = ExecuteLocalPurgeCommand(
        sessionId: 'sess-mock-sync-001',
        tenantId: 'org-001',
        actorId: 'usr-operator-pat',
        eligibilityToken: eligibility,
      );
      final result = await repository.executeVerifiedLocalPurge(cmd);

      expect(result.sessionId, 'sess-mock-sync-001');
      expect(result.purgedChunksCount, 2);
      expect(result.isFullyPurged, isTrue);
      expect(result.auditEntryId, startsWith('audit-purge-'));

      // 4. Vérification de l'enregistrement d'audit immuable
      final audits = await repository.getPurgeAudits('sess-mock-sync-001');
      expect(audits, isNotEmpty);
      final latest = audits.last;
      expect(latest.sessionId, 'sess-mock-sync-001');
      expect(latest.actorId, 'usr-operator-pat');
      expect(latest.purgedChunksCount, 2);
      expect(latest.serverReceiptStorageKeys, isNotEmpty);
    });

    test('Database Level: purgeChunkLocalFile strictly enforces verified durable receipt and SHA-256 match', () async {
      final tempDir = await Directory.systemTemp.createTemp('purge_db_test_');
      final dbPath = '${tempDir.path}/purge_test.db';
      final db = LocalManifestDatabase();
      await db.init(path: dbPath);

      // Chunk 0: ACCEPTED only (not verified durable)
      final chunk0 = RecordingChunk(
        chunkIndex: 0,
        sessionId: 'ses-db-test',
        sessionStartMs: 0,
        sessionEndMs: 60000,
        durationMs: 60000,
        sha256: 'sha256-chunk0-test',
        byteLength: 1024,
        localFilePath: 'mock_path_0.m4a',
        sealedAtUtc: DateTime.now().toUtc(),
      );
      await db.insertChunk(chunk0);
      await db.updateChunkSyncProgress(
        'ses-db-test',
        0,
        syncStatus: 'ACCEPTED',
        receipt: AcceptedUploadReceipt(
          sessionId: 'ses-db-test',
          chunkIndex: 0,
          byteLength: 1024,
          receivedSha256: 'sha256-chunk0-test',
          receivedAtUtc: DateTime.now().toUtc(),
          message: 'in progress',
        ),
      );

      // Attempting to purge chunk 0 fails closed with StateError
      expect(
        () => db.purgeChunkLocalFile(sessionId: 'ses-db-test', chunkIndex: 0),
        throwsA(isA<StateError>()),
      );

      // Chunk 1: VERIFIED_SERVER but with mismatched checksum
      final chunk1 = RecordingChunk(
        chunkIndex: 1,
        sessionId: 'ses-db-test',
        sessionStartMs: 60000,
        sessionEndMs: 120000,
        durationMs: 60000,
        sha256: 'sha256-chunk1-local',
        byteLength: 1024,
        localFilePath: 'mock_path_1.m4a',
        sealedAtUtc: DateTime.now().toUtc(),
      );
      await db.insertChunk(chunk1);
      await db.updateChunkSyncProgress(
        'ses-db-test',
        1,
        syncStatus: 'VERIFIED_SERVER',
        receipt: VerifiedDurableReceipt(
          sessionId: 'ses-db-test',
          chunkIndex: 1,
          byteLength: 1024,
          sha256Verified: true,
          etag: 'etag-1',
          storageKey: 's3://reunitool-media/org-001/ses-db-test/chunk_1.m4a',
          sha256: 'sha256-mismatch-corrupt', // Mismatch!
          verifiedAtUtc: DateTime.now().toUtc(),
        ),
      );

      // Attempting to purge chunk 1 fails closed
      expect(
        () => db.purgeChunkLocalFile(sessionId: 'ses-db-test', chunkIndex: 1),
        throwsA(isA<StateError>()),
      );

      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });
  });
}
