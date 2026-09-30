import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import '../models/contracts/contracts.dart';

class SignedUploadUrl {
  final String uploadUrl;
  final String token;
  final DateTime expiresAtUtc;
  final Map<String, String> headers;

  const SignedUploadUrl({
    required this.uploadUrl,
    required this.token,
    required this.expiresAtUtc,
    this.headers = const {},
  });

  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAtUtc);
}

class CorruptChunkException implements Exception {
  final CorruptChunkError error;
  const CorruptChunkException(this.error);

  @override
  String toString() => 'CorruptChunkException: ${error.message} (chunk ${error.chunkIndex})';
}

abstract class MediaSyncBackend {
  /// Issues short-lived tenant-scoped pre-signed upload URL.
  Future<SignedUploadUrl> requestUploadUrl({
    required String tenantId,
    required String sessionId,
    required int chunkIndex,
    required String sha256,
    required int byteLength,
  });

  /// Inquires server for byte offset already received (standard resumable upload protocol).
  Future<int> queryResumableOffset({
    required String uploadUrl,
    required String sessionId,
    required int chunkIndex,
  });

  /// Uploads chunk bytes starting at byteOffset.
  Future<UploadReceipt> uploadChunkBytes({
    required String uploadUrl,
    required String tenantId,
    required RecordingChunk chunk,
    required List<int> chunkBytes,
    required int byteOffset,
    void Function(int bytesUploaded, int totalBytes)? onProgress,
  });

  /// Synchronise les marqueurs assistés de manière idempotente vers le serveur
  Future<MarkerSyncResult> syncMarkers({
    required String tenantId,
    required String sessionId,
    required List<AssistedMarker> markers,
  });
}


class FakeMediaSyncBackend implements MediaSyncBackend {
  final Map<String, List<int>> serverStorage = {};
  final Map<String, int> partialUploadedOffsets = {};
  final Map<String, VerifiedDurableReceipt> durableReceipts = {};
  final Map<String, List<AssistedMarker>> serverMarkers = {};

  int? networkDropAfterBytes;
  bool shouldExpireNextUrl = false;
  bool shouldRejectChecksum = false;
  bool shouldFailMarkerSync = false;
  int simulatedDelayMs = 0;

  int uploadAttemptsCount = 0;
  int requestUrlCount = 0;
  int queryOffsetCount = 0;
  int markerSyncCount = 0;

  void reset() {
    serverStorage.clear();
    partialUploadedOffsets.clear();
    durableReceipts.clear();
    serverMarkers.clear();
    networkDropAfterBytes = null;
    shouldExpireNextUrl = false;
    shouldRejectChecksum = false;
    shouldFailMarkerSync = false;
    simulatedDelayMs = 0;
    uploadAttemptsCount = 0;
    requestUrlCount = 0;
    queryOffsetCount = 0;
    markerSyncCount = 0;
  }

  String _chunkKey(String sessionId, int chunkIndex) => '${sessionId}_chunk_$chunkIndex';

  @override
  Future<SignedUploadUrl> requestUploadUrl({
    required String tenantId,
    required String sessionId,
    required int chunkIndex,
    required String sha256,
    required int byteLength,
  }) async {
    requestUrlCount++;
    if (simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: simulatedDelayMs));
    }

    final now = DateTime.now().toUtc();
    final expiresAt = shouldExpireNextUrl
        ? now.subtract(const Duration(minutes: 5)) // Expired URL
        : now.add(const Duration(minutes: 15));

    return SignedUploadUrl(
      uploadUrl: 'https://storage.reunitool.com/upload/$tenantId/$sessionId/chunk_$chunkIndex?token=signed_${DateTime.now().millisecondsSinceEpoch}',
      token: 'token_${sessionId}_$chunkIndex',
      expiresAtUtc: expiresAt,
      headers: {
        'x-reunitool-tenant': tenantId,
        'x-reunitool-sha256': sha256,
      },
    );
  }

  @override
  Future<int> queryResumableOffset({
    required String uploadUrl,
    required String sessionId,
    required int chunkIndex,
  }) async {
    queryOffsetCount++;
    if (simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: simulatedDelayMs));
    }

    final key = _chunkKey(sessionId, chunkIndex);
    if (serverStorage.containsKey(key)) {
      return serverStorage[key]!.length;
    }
    return partialUploadedOffsets[key] ?? 0;
  }

  @override
  Future<UploadReceipt> uploadChunkBytes({
    required String uploadUrl,
    required String tenantId,
    required RecordingChunk chunk,
    required List<int> chunkBytes,
    required int byteOffset,
    void Function(int bytesUploaded, int totalBytes)? onProgress,
  }) async {
    uploadAttemptsCount++;
    if (simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: simulatedDelayMs));
    }

    final key = _chunkKey(chunk.sessionId, chunk.chunkIndex);

    // 1. Simuler expiration d'URL
    if (shouldExpireNextUrl) {
      shouldExpireNextUrl = false;
      throw const HttpException('403 Forbidden: Pre-signed URL has expired.');
    }

    // 2. Idempotence exacte : si déjà scellé et vérifié au serveur, retour immédiat du reçu durable avec replay flag
    if (durableReceipts.containsKey(key)) {
      final existing = durableReceipts[key]!;
      onProgress?.call(chunkBytes.length, chunkBytes.length);
      return VerifiedDurableReceipt(
        sessionId: existing.sessionId,
        chunkIndex: existing.chunkIndex,
        storageKey: existing.storageKey,
        sha256Verified: true,
        sha256: existing.sha256,
        byteLength: existing.byteLength,
        etag: existing.etag,
        verifiedAtUtc: DateTime.now().toUtc(),
        isIdempotentReplay: true,
      );
    }

    // 3. Simuler coupure réseau à un offset d'octets précis
    if (networkDropAfterBytes != null && networkDropAfterBytes! > 0) {
      final dropAt = networkDropAfterBytes!;
      networkDropAfterBytes = null; // Un seul décrochage réseau

      final transferred = byteOffset + dropAt < chunkBytes.length
          ? byteOffset + dropAt
          : chunkBytes.length;
      partialUploadedOffsets[key] = transferred;
      onProgress?.call(transferred, chunkBytes.length);

      throw const SocketException('Connection reset by peer (simulated network interruption).');
    }

    // Progression nominale
    partialUploadedOffsets[key] = chunkBytes.length;
    onProgress?.call(chunkBytes.length, chunkBytes.length);

    // 4. Vérification d'intégrité SHA-256 bit-à-bit côté serveur
    final computedHash = sha256.convert(chunkBytes).toString();
    if (shouldRejectChecksum || computedHash != chunk.sha256) {
      shouldRejectChecksum = false;
      final error = CorruptChunkError(
        sessionId: chunk.sessionId,
        chunkIndex: chunk.chunkIndex,
        expectedSha256: chunk.sha256,
        actualSha256: computedHash,
        rejectedAtUtc: DateTime.now().toUtc(),
        message: 'Checksum mismatch on server: expected ${chunk.sha256} but got $computedHash',
      );
      throw CorruptChunkException(error);
    }

    // 5. Stockage persistant côté serveur
    serverStorage[key] = List<int>.from(chunkBytes);
    partialUploadedOffsets.remove(key);

    final durableReceipt = VerifiedDurableReceipt(
      sessionId: chunk.sessionId,
      chunkIndex: chunk.chunkIndex,
      storageKey: 's3://reunitool-media/$tenantId/${chunk.sessionId}/chunks/chunk_${chunk.chunkIndex}.m4a',
      sha256Verified: true,
      sha256: computedHash,
      byteLength: chunkBytes.length,
      etag: '"etag-${computedHash.substring(0, 16)}"',
      verifiedAtUtc: DateTime.now().toUtc(),
      isIdempotentReplay: false,
    );

    durableReceipts[key] = durableReceipt;
    return durableReceipt;
  }

  @override
  Future<MarkerSyncResult> syncMarkers({
    required String tenantId,
    required String sessionId,
    required List<AssistedMarker> markers,
  }) async {
    markerSyncCount++;
    if (simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: simulatedDelayMs));
    }

    if (shouldFailMarkerSync) {
      throw const OSError('Downstream markers ingestion service unavailable (HTTP 503)', 503);
    }

    final currentList = serverMarkers.putIfAbsent(sessionId, () => []);
    int syncedCount = 0;

    for (final marker in markers) {
      // Idempotence : dédoublonnage par idempotencyKey
      final idx = currentList.indexWhere((m) => m.idempotencyKey == marker.idempotencyKey);
      if (idx >= 0) {
        // Déjà présent côté serveur : replay idempotent sans duplication
        syncedCount++;
      } else {
        currentList.add(marker.copyWith(syncStatus: 'SYNCED'));
        syncedCount++;
      }
    }

    return MarkerSyncResult(
      sessionId: sessionId,
      totalMarkers: markers.length,
      syncedMarkers: syncedCount,
      pendingMarkers: markers.length - syncedCount,
      isSuccess: true,
      syncedAtUtc: DateTime.now().toUtc(),
    );
  }
}
