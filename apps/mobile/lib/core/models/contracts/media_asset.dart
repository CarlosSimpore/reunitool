enum MediaIntegrityStatus {
  verified,
  pendingVerification,
  corrupted;

  static MediaIntegrityStatus fromString(String val) {
    switch (val) {
      case 'VERIFIED':
        return MediaIntegrityStatus.verified;
      case 'CORRUPTED':
        return MediaIntegrityStatus.corrupted;
      case 'PENDING_VERIFICATION':
      default:
        return MediaIntegrityStatus.pendingVerification;
    }
  }

  String toContractString() {
    switch (this) {
      case MediaIntegrityStatus.verified:
        return 'VERIFIED';
      case MediaIntegrityStatus.pendingVerification:
        return 'PENDING_VERIFICATION';
      case MediaIntegrityStatus.corrupted:
        return 'CORRUPTED';
    }
  }
}

class MediaAsset {
  final String id;
  final String tenantId;
  final String meetingId;
  final String sessionId;
  final String captureSourceId;
  final String storageUri;
  final String mimeType;
  final int byteLength;
  final int durationMs;
  final String sha256;
  final MediaIntegrityStatus integrityStatus;
  final DateTime createdAt;
  final DateTime? retentionExpiresAt;

  const MediaAsset({
    required this.id,
    required this.tenantId,
    required this.meetingId,
    required this.sessionId,
    required this.captureSourceId,
    required this.storageUri,
    required this.mimeType,
    required this.byteLength,
    required this.durationMs,
    required this.sha256,
    required this.integrityStatus,
    required this.createdAt,
    this.retentionExpiresAt,
  });

  factory MediaAsset.fromJson(Map<String, dynamic> json) {
    return MediaAsset(
      id: json['id'] as String,
      tenantId: json['tenantId'] as String,
      meetingId: json['meetingId'] as String,
      sessionId: json['sessionId'] as String,
      captureSourceId: json['captureSourceId'] as String,
      storageUri: json['storageUri'] as String,
      mimeType: json['mimeType'] as String,
      byteLength: json['byteLength'] as int,
      durationMs: json['durationMs'] as int,
      sha256: json['sha256'] as String,
      integrityStatus: MediaIntegrityStatus.fromString(json['integrityStatus'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      retentionExpiresAt: json['retentionExpiresAt'] != null
          ? DateTime.parse(json['retentionExpiresAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenantId': tenantId,
      'meetingId': meetingId,
      'sessionId': sessionId,
      'captureSourceId': captureSourceId,
      'storageUri': storageUri,
      'mimeType': mimeType,
      'byteLength': byteLength,
      'durationMs': durationMs,
      'sha256': sha256,
      'integrityStatus': integrityStatus.toContractString(),
      'createdAt': createdAt.toIso8601String(),
      if (retentionExpiresAt != null) 'retentionExpiresAt': retentionExpiresAt!.toIso8601String(),
    };
  }
}

class RecordingChunk {
  final String sessionId;
  final int chunkIndex;
  final int sessionStartMs;
  final int sessionEndMs;
  final int durationMs;
  final int byteLength;
  final String sha256;
  final DateTime sealedAtUtc;
  final String? localFilePath;

  const RecordingChunk({
    required this.sessionId,
    required this.chunkIndex,
    required this.sessionStartMs,
    required this.sessionEndMs,
    required this.durationMs,
    required this.byteLength,
    required this.sha256,
    required this.sealedAtUtc,
    this.localFilePath,
  });

  factory RecordingChunk.fromJson(Map<String, dynamic> json) {
    return RecordingChunk(
      sessionId: json['sessionId'] as String,
      chunkIndex: json['chunkIndex'] as int,
      sessionStartMs: json['sessionStartMs'] as int,
      sessionEndMs: json['sessionEndMs'] as int,
      durationMs: json['durationMs'] as int,
      byteLength: json['byteLength'] as int,
      sha256: json['sha256'] as String,
      sealedAtUtc: DateTime.parse(json['sealedAtUtc'] as String),
      localFilePath: json['localFilePath'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'chunkIndex': chunkIndex,
      'sessionStartMs': sessionStartMs,
      'sessionEndMs': sessionEndMs,
      'durationMs': durationMs,
      'byteLength': byteLength,
      'sha256': sha256,
      'sealedAtUtc': sealedAtUtc.toIso8601String(),
      if (localFilePath != null) 'localFilePath': localFilePath,
    };
  }
}
