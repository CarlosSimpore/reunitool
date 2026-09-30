import 'dart:convert';
import 'contracts/media_asset.dart';
import 'contracts/sync_state.dart';
import 'contracts/upload_receipt.dart';

enum ChunkSyncStatus {
  recorded,
  uploading,
  uploaded,
  verifiedServer,
  failedRetryable,
  corruptRejected;

  static ChunkSyncStatus fromString(String val) {
    switch (val) {
      case 'RECORDED':
        return ChunkSyncStatus.recorded;
      case 'UPLOADING':
        return ChunkSyncStatus.uploading;
      case 'UPLOADED':
        return ChunkSyncStatus.uploaded;
      case 'VERIFIED_SERVER':
        return ChunkSyncStatus.verifiedServer;
      case 'FAILED_RETRYABLE':
        return ChunkSyncStatus.failedRetryable;
      case 'CORRUPT_REJECTED':
      default:
        return ChunkSyncStatus.corruptRejected;
    }
  }

  String toContractString() {
    switch (this) {
      case ChunkSyncStatus.recorded:
        return 'RECORDED';
      case ChunkSyncStatus.uploading:
        return 'UPLOADING';
      case ChunkSyncStatus.uploaded:
        return 'UPLOADED';
      case ChunkSyncStatus.verifiedServer:
        return 'VERIFIED_SERVER';
      case ChunkSyncStatus.failedRetryable:
        return 'FAILED_RETRYABLE';
      case ChunkSyncStatus.corruptRejected:
        return 'CORRUPT_REJECTED';
    }
  }
}

class LocalChunkRecord {
  final RecordingChunk chunk;
  final ChunkSyncStatus status;
  final int uploadedBytes;
  final int uploadRetryCount;
  final String? serverStorageKey;
  final String? serverEtag;
  final DateTime? verifiedAtUtc;
  final UploadReceipt? receipt;

  const LocalChunkRecord({
    required this.chunk,
    required this.status,
    this.uploadedBytes = 0,
    this.uploadRetryCount = 0,
    this.serverStorageKey,
    this.serverEtag,
    this.verifiedAtUtc,
    this.receipt,
  });

  String get syncStatus => status.toContractString();

  bool get isRecorded => status == ChunkSyncStatus.recorded;
  bool get isUploading => status == ChunkSyncStatus.uploading;
  bool get isUploaded => status == ChunkSyncStatus.uploaded;
  bool get isVerifiedServer => status == ChunkSyncStatus.verifiedServer;
  bool get isFailedRetryable => status == ChunkSyncStatus.failedRetryable;
  bool get isCorruptRejected => status == ChunkSyncStatus.corruptRejected;

  /// AC & Safety Rule: Strict prohibition of local file purge if not VERIFIED_SERVER with a valid VerifiedDurableReceipt
  bool get canPurgeLocalFile =>
      isVerifiedServer &&
      receipt is VerifiedDurableReceipt &&
      (receipt as VerifiedDurableReceipt).sha256Verified &&
      (receipt as VerifiedDurableReceipt).sha256 == chunk.sha256;

  Map<String, dynamic> toMap() {
    return {
      'session_id': chunk.sessionId,
      'chunk_index': chunk.chunkIndex,
      'session_start_ms': chunk.sessionStartMs,
      'session_end_ms': chunk.sessionEndMs,
      'duration_ms': chunk.durationMs,
      'byte_length': chunk.byteLength,
      'sha256': chunk.sha256,
      'sealed_at_utc': chunk.sealedAtUtc.toIso8601String(),
      'local_file_path': chunk.localFilePath ?? '',
      'sync_status': status.toContractString(),
      'upload_retry_count': uploadRetryCount,
      'uploaded_bytes': uploadedBytes,
      'server_storage_key': serverStorageKey,
      'server_etag': serverEtag,
      'verified_at_utc': verifiedAtUtc?.toIso8601String(),
      'receipt_json': receipt != null ? jsonEncode(receipt!.toJson()) : null,
    };
  }

  factory LocalChunkRecord.fromMap(Map<String, dynamic> map) {
    final chunk = RecordingChunk(
      sessionId: map['session_id'] as String,
      chunkIndex: map['chunk_index'] as int,
      sessionStartMs: map['session_start_ms'] as int,
      sessionEndMs: map['session_end_ms'] as int,
      durationMs: map['duration_ms'] as int,
      byteLength: map['byte_length'] as int,
      sha256: map['sha256'] as String,
      sealedAtUtc: DateTime.parse(map['sealed_at_utc'] as String),
      localFilePath: (map['local_file_path'] as String?)?.isNotEmpty == true
          ? map['local_file_path'] as String
          : null,
    );

    UploadReceipt? receipt;
    final receiptStr = map['receipt_json'] as String?;
    if (receiptStr != null && receiptStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(receiptStr) as Map<String, dynamic>;
        receipt = UploadReceipt.fromJson(decoded);
      } catch (_) {}
    }

    return LocalChunkRecord(
      chunk: chunk,
      status: ChunkSyncStatus.fromString(map['sync_status'] as String? ?? 'RECORDED'),
      uploadedBytes: (map['uploaded_bytes'] as int?) ?? 0,
      uploadRetryCount: (map['upload_retry_count'] as int?) ?? 0,
      serverStorageKey: map['server_storage_key'] as String?,
      serverEtag: map['server_etag'] as String?,
      verifiedAtUtc: map['verified_at_utc'] != null
          ? DateTime.parse(map['verified_at_utc'] as String)
          : null,
      receipt: receipt,
    );
  }
}

class SessionSyncProgress {
  final String sessionId;
  final int totalChunks;
  final int verifiedChunks;
  final int uploadedChunks;
  final int uploadingChunks;
  final int recordedChunks;
  final int failedChunks;
  final int corruptChunks;
  final int totalBytes;
  final int uploadedBytes;
  final double progressRatio; // 0.0 to 1.0
  final SyncState overallSyncState;

  const SessionSyncProgress({
    required this.sessionId,
    required this.totalChunks,
    required this.verifiedChunks,
    required this.uploadedChunks,
    required this.uploadingChunks,
    required this.recordedChunks,
    required this.failedChunks,
    required this.corruptChunks,
    required this.totalBytes,
    required this.uploadedBytes,
    required this.progressRatio,
    required this.overallSyncState,
  });

  bool get isFullySynced => totalChunks > 0 && verifiedChunks == totalChunks;
  bool get hasErrors => failedChunks > 0 || corruptChunks > 0;
  bool get isUploading => uploadingChunks > 0;
}
