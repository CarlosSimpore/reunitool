import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import '../models/contracts/contracts.dart';
import '../models/local_chunk_record.dart';
import '../storage/local_manifest_database.dart';
import 'media_sync_backend.dart';

class ResumableChunkSyncEngine {
  final LocalManifestDatabase manifestDb;
  final MediaSyncBackend backend;

  bool _isSyncing = false;
  final StreamController<SessionSyncProgress> _progressController =
      StreamController<SessionSyncProgress>.broadcast();

  ResumableChunkSyncEngine({
    required this.manifestDb,
    required this.backend,
  });

  bool get isSyncing => _isSyncing;
  Stream<SessionSyncProgress> get onSyncProgress => _progressController.stream;

  Future<void> _notifyProgress(String sessionId) async {
    try {
      final progress = await manifestDb.getSessionSyncProgress(sessionId);
      _progressController.add(progress);
    } catch (_) {}
  }

  /// Synchronizes all sealed chunks for a session through the signed-receipt contract.
  /// Transitions each chunk: RECORDED -> UPLOADING -> UPLOADED -> VERIFIED_SERVER.
  Future<SessionSyncManifest> syncSessionChunks(
    String sessionId, {
    String? tenantId,
  }) async {
    _isSyncing = true;
    final targetTenant = tenantId ?? 'org-001';

    try {
      final records = await manifestDb.getChunkRecordsForSession(sessionId);
      if (records.isEmpty) {
        return SessionSyncManifest(
          sessionId: sessionId,
          meetingId: 'mtg-$sessionId',
          captureSourceId: 'src-$sessionId',
          totalChunks: 0,
          totalDurationMs: 0,
          totalByteLength: 0,
          overallSyncState: SyncState.recordingLocal,
          chunks: const [],
          createdAtUtc: DateTime.now().toUtc(),
        );
      }

      await _notifyProgress(sessionId);

      for (final record in records) {
        // Si le segment est déjà durablement certifié par le serveur, on l'ignore (idempotence)
        if (record.isVerifiedServer) {
          continue;
        }

        final chunk = record.chunk;
        if (chunk.localFilePath == null || chunk.localFilePath!.isEmpty) {
          await manifestDb.updateChunkSyncProgress(
            sessionId,
            chunk.chunkIndex,
            syncStatus: 'FAILED_RETRYABLE',
            uploadRetryCount: record.uploadRetryCount + 1,
          );
          continue;
        }

        final file = File(chunk.localFilePath!);
        if (!await file.exists()) {
          await manifestDb.updateChunkSyncProgress(
            sessionId,
            chunk.chunkIndex,
            syncStatus: 'FAILED_RETRYABLE',
            uploadRetryCount: record.uploadRetryCount + 1,
          );
          continue;
        }

        // 1. Contrôle intégrité local bit-à-bit SHA-256 avant transmission
        final fileBytes = await file.readAsBytes();
        final localHash = sha256.convert(fileBytes).toString();
        if (localHash != chunk.sha256) {
          await manifestDb.updateChunkSyncProgress(
            sessionId,
            chunk.chunkIndex,
            syncStatus: 'CORRUPT_REJECTED',
          );
          await _notifyProgress(sessionId);
          continue;
        }

        // 2. Transition vers UPLOADING
        await manifestDb.updateChunkSyncProgress(
          sessionId,
          chunk.chunkIndex,
          syncStatus: 'UPLOADING',
        );
        await _notifyProgress(sessionId);

        // 3. Demande de pré-signature d'URL d'upload
        SignedUploadUrl signedUrl;
        try {
          signedUrl = await backend.requestUploadUrl(
            tenantId: targetTenant,
            sessionId: sessionId,
            chunkIndex: chunk.chunkIndex,
            sha256: chunk.sha256,
            byteLength: fileBytes.length,
          );
        } catch (e) {
          await manifestDb.updateChunkSyncProgress(
            sessionId,
            chunk.chunkIndex,
            syncStatus: 'FAILED_RETRYABLE',
            uploadRetryCount: record.uploadRetryCount + 1,
          );
          await _notifyProgress(sessionId);
          continue;
        }

        // 4. Interrogation d'offset de reprise sécurisé (Resumable Upload Inquiry)
        int serverOffset = 0;
        try {
          serverOffset = await backend.queryResumableOffset(
            uploadUrl: signedUrl.uploadUrl,
            sessionId: sessionId,
            chunkIndex: chunk.chunkIndex,
          );
        } catch (_) {
          serverOffset = record.uploadedBytes;
        }

        final safeOffset = serverOffset > record.uploadedBytes
            ? serverOffset
            : record.uploadedBytes;

        // 5. Téléversement par blocs avec gestion transparente des coupures et de l'expiration
        UploadReceipt? resultReceipt;
        try {
          resultReceipt = await _attemptUpload(
            targetTenant: targetTenant,
            sessionId: sessionId,
            chunk: chunk,
            fileBytes: fileBytes,
            safeOffset: safeOffset,
            signedUrl: signedUrl,
          );
        } on CorruptChunkException {
          await manifestDb.updateChunkSyncProgress(
            sessionId,
            chunk.chunkIndex,
            syncStatus: 'CORRUPT_REJECTED',
          );
          await _notifyProgress(sessionId);
          continue;
        } catch (e) {
          // Erreur réseau ou coupure : sauvegarde de l'offset atteint et incrément retry
          int finalTransferred = safeOffset;
          try {
            finalTransferred = await backend.queryResumableOffset(
              uploadUrl: signedUrl.uploadUrl,
              sessionId: sessionId,
              chunkIndex: chunk.chunkIndex,
            );
          } catch (_) {}

          await manifestDb.updateChunkSyncProgress(
            sessionId,
            chunk.chunkIndex,
            syncStatus: 'FAILED_RETRYABLE',
            uploadedBytes: finalTransferred,
            uploadRetryCount: record.uploadRetryCount + 1,
          );
          await _notifyProgress(sessionId);
          continue;
        }

        // 6. Transition vers UPLOADED (Reçu d'acceptation serveur des octets)
        final acceptedReceipt = AcceptedUploadReceipt(
          sessionId: sessionId,
          chunkIndex: chunk.chunkIndex,
          byteLength: fileBytes.length,
          receivedSha256: chunk.sha256,
          receivedAtUtc: DateTime.now().toUtc(),
          message: 'Bytes accepted for chunk ${chunk.chunkIndex}',
        );

        await manifestDb.updateChunkSyncProgress(
          sessionId,
          chunk.chunkIndex,
          syncStatus: 'UPLOADED',
          uploadedBytes: fileBytes.length,
          receipt: acceptedReceipt,
        );
        await _notifyProgress(sessionId);

        // 7. Transition vers VERIFIED_SERVER (Reçu durable certifié par le serveur)
        if (resultReceipt is VerifiedDurableReceipt) {
          await manifestDb.updateChunkSyncProgress(
            sessionId,
            chunk.chunkIndex,
            syncStatus: 'VERIFIED_SERVER',
            uploadedBytes: fileBytes.length,
            serverStorageKey: resultReceipt.storageKey,
            serverEtag: resultReceipt.etag,
            verifiedAtUtc: resultReceipt.verifiedAtUtc,
            receipt: resultReceipt,
          );
          await _notifyProgress(sessionId);
        }
      }

      // Construction du manifest final de synchronisation
      final updatedRecords = await manifestDb.getChunkRecordsForSession(sessionId);
      final finalProgress = await manifestDb.getSessionSyncProgress(sessionId);

      int totalDuration = 0;
      int totalBytes = 0;
      for (final r in updatedRecords) {
        totalDuration += r.chunk.durationMs;
        totalBytes += r.chunk.byteLength;
      }

      return SessionSyncManifest(
        sessionId: sessionId,
        meetingId: 'mtg-$sessionId',
        captureSourceId: 'src-local-$sessionId',
        totalChunks: updatedRecords.length,
        totalDurationMs: totalDuration,
        totalByteLength: totalBytes,
        overallSyncState: finalProgress.overallSyncState,
        chunks: updatedRecords.map((r) => r.chunk).toList(),
        createdAtUtc: DateTime.now().toUtc(),
      );
    } finally {
      _isSyncing = false;
      await _notifyProgress(sessionId);
    }
  }

  Future<UploadReceipt> _attemptUpload({
    required String targetTenant,
    required String sessionId,
    required RecordingChunk chunk,
    required List<int> fileBytes,
    required int safeOffset,
    required SignedUploadUrl signedUrl,
  }) async {
    SignedUploadUrl currentUrl = signedUrl;
    if (currentUrl.isExpired) {
      currentUrl = await backend.requestUploadUrl(
        tenantId: targetTenant,
        sessionId: sessionId,
        chunkIndex: chunk.chunkIndex,
        sha256: chunk.sha256,
        byteLength: fileBytes.length,
      );
    }

    try {
      return await backend.uploadChunkBytes(
        uploadUrl: currentUrl.uploadUrl,
        tenantId: targetTenant,
        chunk: chunk,
        chunkBytes: fileBytes,
        byteOffset: safeOffset,
      );
    } on HttpException catch (_) {
      // Expiration URL pendant le transfert -> renouvellement automatique et reprise
      final renewedUrl = await backend.requestUploadUrl(
        tenantId: targetTenant,
        sessionId: sessionId,
        chunkIndex: chunk.chunkIndex,
        sha256: chunk.sha256,
        byteLength: fileBytes.length,
      );
      return await backend.uploadChunkBytes(
        uploadUrl: renewedUrl.uploadUrl,
        tenantId: targetTenant,
        chunk: chunk,
        chunkBytes: fileBytes,
        byteOffset: safeOffset,
      );
    }
  }

  /// Purges local files only if strictly verified durable on server.
  Future<int> purgeVerifiedChunks(String sessionId) async {
    final count = await manifestDb.purgeVerifiedChunksForSession(sessionId);
    await _notifyProgress(sessionId);
    return count;
  }

  /// Purge individual chunk with strict safety verification.
  Future<bool> purgeChunkLocalFile(String sessionId, int chunkIndex) async {
    final res = await manifestDb.purgeChunkLocalFile(
      sessionId: sessionId,
      chunkIndex: chunkIndex,
    );
    await _notifyProgress(sessionId);
    return res;
  }

  Future<void> dispose() async {
    await _progressController.close();
  }
}
