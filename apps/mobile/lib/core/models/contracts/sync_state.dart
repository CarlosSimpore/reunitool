import 'media_asset.dart';

enum SyncState {
  recordingLocal,
  syncPending,
  uploading,
  syncedDurable,
  failedRetryable,
  corruptRejected;

  static SyncState fromString(String val) {
    switch (val) {
      case 'RECORDING_LOCAL':
        return SyncState.recordingLocal;
      case 'SYNC_PENDING':
        return SyncState.syncPending;
      case 'UPLOADING':
        return SyncState.uploading;
      case 'SYNCED_DURABLE':
        return SyncState.syncedDurable;
      case 'FAILED_RETRYABLE':
        return SyncState.failedRetryable;
      case 'CORRUPT_REJECTED':
      default:
        return SyncState.corruptRejected;
    }
  }

  String toContractString() {
    switch (this) {
      case SyncState.recordingLocal:
        return 'RECORDING_LOCAL';
      case SyncState.syncPending:
        return 'SYNC_PENDING';
      case SyncState.uploading:
        return 'UPLOADING';
      case SyncState.syncedDurable:
        return 'SYNCED_DURABLE';
      case SyncState.failedRetryable:
        return 'FAILED_RETRYABLE';
      case SyncState.corruptRejected:
        return 'CORRUPT_REJECTED';
    }
  }
}

class SessionSyncManifest {
  final String sessionId;
  final String meetingId;
  final String captureSourceId;
  final int totalChunks;
  final int totalDurationMs;
  final int totalByteLength;
  final SyncState overallSyncState;
  final List<RecordingChunk> chunks;
  final DateTime createdAtUtc;

  const SessionSyncManifest({
    required this.sessionId,
    required this.meetingId,
    required this.captureSourceId,
    required this.totalChunks,
    required this.totalDurationMs,
    required this.totalByteLength,
    required this.overallSyncState,
    required this.chunks,
    required this.createdAtUtc,
  });

  factory SessionSyncManifest.fromJson(Map<String, dynamic> json) {
    return SessionSyncManifest(
      sessionId: json['sessionId'] as String,
      meetingId: json['meetingId'] as String,
      captureSourceId: json['captureSourceId'] as String,
      totalChunks: json['totalChunks'] as int,
      totalDurationMs: json['totalDurationMs'] as int,
      totalByteLength: json['totalByteLength'] as int,
      overallSyncState: SyncState.fromString(json['overallSyncState'] as String),
      chunks: (json['chunks'] as List<dynamic>)
          .map((e) => RecordingChunk.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'meetingId': meetingId,
      'captureSourceId': captureSourceId,
      'totalChunks': totalChunks,
      'totalDurationMs': totalDurationMs,
      'totalByteLength': totalByteLength,
      'overallSyncState': overallSyncState.toContractString(),
      'chunks': chunks.map((e) => e.toJson()).toList(),
      'createdAtUtc': createdAtUtc.toIso8601String(),
    };
  }
}

class CorruptChunkError {
  final String error;
  final String sessionId;
  final int chunkIndex;
  final String expectedSha256;
  final String actualSha256;
  final DateTime rejectedAtUtc;
  final String message;

  const CorruptChunkError({
    this.error = 'CORRUPT_CHUNK_REJECTED',
    required this.sessionId,
    required this.chunkIndex,
    required this.expectedSha256,
    required this.actualSha256,
    required this.rejectedAtUtc,
    required this.message,
  });

  factory CorruptChunkError.fromJson(Map<String, dynamic> json) {
    return CorruptChunkError(
      error: json['error'] as String? ?? 'CORRUPT_CHUNK_REJECTED',
      sessionId: json['sessionId'] as String,
      chunkIndex: json['chunkIndex'] as int,
      expectedSha256: json['expectedSha256'] as String,
      actualSha256: json['actualSha256'] as String,
      rejectedAtUtc: DateTime.parse(json['rejectedAtUtc'] as String),
      message: json['message'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'error': error,
      'sessionId': sessionId,
      'chunkIndex': chunkIndex,
      'expectedSha256': expectedSha256,
      'actualSha256': actualSha256,
      'rejectedAtUtc': rejectedAtUtc.toIso8601String(),
      'message': message,
    };
  }
}
