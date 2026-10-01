/// AC 1: Accepted upload and verified durable receipt are distinct.
sealed class UploadReceipt {
  final String status;
  final String sessionId;
  final int chunkIndex;

  const UploadReceipt({
    required this.status,
    required this.sessionId,
    required this.chunkIndex,
  });

  factory UploadReceipt.fromJson(Map<String, dynamic> json) {
    final status = json['status'] as String?;
    if (status == 'VERIFIED_DURABLE') {
      return VerifiedDurableReceipt.fromJson(json);
    } else if (status == 'ACCEPTED') {
      return AcceptedUploadReceipt.fromJson(json);
    }
    throw FormatException('Unknown UploadReceipt status: $status');
  }

  Map<String, dynamic> toJson();
}

class AcceptedUploadReceipt extends UploadReceipt {
  final int byteLength;
  final String receivedSha256;
  final DateTime receivedAtUtc;
  final String message;

  const AcceptedUploadReceipt({
    required super.sessionId,
    required super.chunkIndex,
    required this.byteLength,
    required this.receivedSha256,
    required this.receivedAtUtc,
    required this.message,
  }) : super(status: 'ACCEPTED');

  factory AcceptedUploadReceipt.fromJson(Map<String, dynamic> json) {
    return AcceptedUploadReceipt(
      sessionId: json['sessionId'] as String,
      chunkIndex: json['chunkIndex'] as int,
      byteLength: json['byteLength'] as int,
      receivedSha256: json['receivedSha256'] as String,
      receivedAtUtc: DateTime.parse(json['receivedAtUtc'] as String),
      message: json['message'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'sessionId': sessionId,
      'chunkIndex': chunkIndex,
      'byteLength': byteLength,
      'receivedSha256': receivedSha256,
      'receivedAtUtc': receivedAtUtc.toIso8601String(),
      'message': message,
    };
  }
}

class VerifiedDurableReceipt extends UploadReceipt {
  final String storageKey;
  final bool sha256Verified;
  final String sha256;
  final int byteLength;
  final String etag;
  final DateTime verifiedAtUtc;
  final bool isIdempotentReplay;

  const VerifiedDurableReceipt({
    required super.sessionId,
    required super.chunkIndex,
    required this.storageKey,
    required this.sha256Verified,
    required this.sha256,
    required this.byteLength,
    required this.etag,
    required this.verifiedAtUtc,
    this.isIdempotentReplay = false,
  }) : super(status: 'VERIFIED_DURABLE');

  factory VerifiedDurableReceipt.fromJson(Map<String, dynamic> json) {
    return VerifiedDurableReceipt(
      sessionId: json['sessionId'] as String,
      chunkIndex: json['chunkIndex'] as int,
      storageKey: json['storageKey'] as String,
      sha256Verified: json['sha256Verified'] as bool,
      sha256: json['sha256'] as String,
      byteLength: json['byteLength'] as int,
      etag: json['etag'] as String,
      verifiedAtUtc: DateTime.parse(json['verifiedAtUtc'] as String),
      isIdempotentReplay: json['isIdempotentReplay'] as bool? ?? false,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'sessionId': sessionId,
      'chunkIndex': chunkIndex,
      'storageKey': storageKey,
      'sha256Verified': sha256Verified,
      'sha256': sha256,
      'byteLength': byteLength,
      'etag': etag,
      'verifiedAtUtc': verifiedAtUtc.toIso8601String(),
      'isIdempotentReplay': isIdempotentReplay,
    };
  }
}
