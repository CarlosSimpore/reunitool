import 'package:flutter/foundation.dart';

/// Reasons explaining purge eligibility or refusal according to Reunitool Retention Policy.
enum PurgeRefusalReason {
  eligible,
  acceptedOnlyNotDurable,
  partialUpload,
  corruptChecksumMismatch,
  activeLegalHold,
  unauthorizedTenant,
  unknownSession;

  String toSerializedString() {
    switch (this) {
      case PurgeRefusalReason.eligible:
        return 'ELIGIBLE';
      case PurgeRefusalReason.acceptedOnlyNotDurable:
        return 'ACCEPTED_ONLY_NOT_DURABLE';
      case PurgeRefusalReason.partialUpload:
        return 'PARTIAL_UPLOAD';
      case PurgeRefusalReason.corruptChecksumMismatch:
        return 'CORRUPT_CHECKSUM_MISMATCH';
      case PurgeRefusalReason.activeLegalHold:
        return 'ACTIVE_LEGAL_HOLD';
      case PurgeRefusalReason.unauthorizedTenant:
        return 'UNAUTHORIZED_TENANT';
      case PurgeRefusalReason.unknownSession:
        return 'UNKNOWN_SESSION';
    }
  }

  String get label {
    switch (this) {
      case PurgeRefusalReason.eligible:
        return 'Éligible à la purge sécurisée (reçus durables certifiés)';
      case PurgeRefusalReason.acceptedOnlyNotDurable:
        return 'Refus : téléversement accepté mais non encore certifié durable par le serveur';
      case PurgeRefusalReason.partialUpload:
        return 'Refus : téléversement partiel, des segments locaux ne sont pas synchronisés';
      case PurgeRefusalReason.corruptChecksumMismatch:
        return 'Refus : corruption détectée ou discordance de hash SHA-256 avec le serveur';
      case PurgeRefusalReason.activeLegalHold:
        return 'Refus : gel juridique actif (Legal Hold), conservation obligatoire de la preuve';
      case PurgeRefusalReason.unauthorizedTenant:
        return 'Refus : tenant non autorisé ou droits insuffisants';
      case PurgeRefusalReason.unknownSession:
        return 'Refus : session inconnue';
    }
  }

  static PurgeRefusalReason fromString(String val) {
    switch (val.toUpperCase()) {
      case 'ELIGIBLE':
        return PurgeRefusalReason.eligible;
      case 'ACCEPTED_ONLY_NOT_DURABLE':
        return PurgeRefusalReason.acceptedOnlyNotDurable;
      case 'PARTIAL_UPLOAD':
        return PurgeRefusalReason.partialUpload;
      case 'CORRUPT_CHECKSUM_MISMATCH':
        return PurgeRefusalReason.corruptChecksumMismatch;
      case 'ACTIVE_LEGAL_HOLD':
        return PurgeRefusalReason.activeLegalHold;
      case 'UNAUTHORIZED_TENANT':
        return PurgeRefusalReason.unauthorizedTenant;
      case 'UNKNOWN_SESSION':
        return PurgeRefusalReason.unknownSession;
      default:
        throw ArgumentError('Unknown PurgeRefusalReason: $val');
    }
  }
}

/// Signed local purge eligibility certifying durable server storage and legal hold clearance.
@immutable
class LocalPurgeEligibility {
  final String sessionId;
  final String tenantId;
  final String meetingId;
  final bool isEligible;
  final PurgeRefusalReason reason;
  final int totalChunks;
  final int verifiedChunks;
  final bool hasActiveLegalHold;
  final String signature;
  final DateTime evaluatedAt;

  const LocalPurgeEligibility({
    required this.sessionId,
    required this.tenantId,
    required this.meetingId,
    required this.isEligible,
    required this.reason,
    required this.totalChunks,
    required this.verifiedChunks,
    required this.hasActiveLegalHold,
    required this.signature,
    required this.evaluatedAt,
  });

  bool get isSignatureValid =>
      signature.isNotEmpty && signature.startsWith('sig-srv-cert-');

  factory LocalPurgeEligibility.fromJson(Map<String, dynamic> json) {
    return LocalPurgeEligibility(
      sessionId: json['sessionId'] as String,
      tenantId: json['tenantId'] as String,
      meetingId: json['meetingId'] as String,
      isEligible: json['isEligible'] as bool,
      reason: PurgeRefusalReason.fromString(json['reason'] as String),
      totalChunks: json['totalChunks'] as int,
      verifiedChunks: json['verifiedChunks'] as int,
      hasActiveLegalHold: json['hasActiveLegalHold'] as bool,
      signature: json['signature'] as String,
      evaluatedAt: DateTime.parse(json['evaluatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'sessionId': sessionId,
    'tenantId': tenantId,
    'meetingId': meetingId,
    'isEligible': isEligible,
    'reason': reason.toSerializedString(),
    'totalChunks': totalChunks,
    'verifiedChunks': verifiedChunks,
    'hasActiveLegalHold': hasActiveLegalHold,
    'signature': signature,
    'evaluatedAt': evaluatedAt.toIso8601String(),
  };
}

/// Command to execute local purge with certified server proof.
@immutable
class ExecuteLocalPurgeCommand {
  final String sessionId;
  final String tenantId;
  final String actorId;
  final LocalPurgeEligibility eligibilityToken;

  const ExecuteLocalPurgeCommand({
    required this.sessionId,
    required this.tenantId,
    required this.actorId,
    required this.eligibilityToken,
  });

  void validate() {
    if (sessionId.trim().isEmpty) {
      throw const LocalPurgeRefusalException(
        PurgeRefusalReason.unknownSession,
        'L\'identifiant de session ne peut être vide.',
      );
    }
    if (tenantId.trim().isEmpty) {
      throw const LocalPurgeRefusalException(
        PurgeRefusalReason.unauthorizedTenant,
        'L\'identifiant du tenant est requis.',
      );
    }
    if (actorId.trim().isEmpty) {
      throw const LocalPurgeRefusalException(
        PurgeRefusalReason.unauthorizedTenant,
        'L\'identifiant de l\'acteur est requis.',
      );
    }
    if (eligibilityToken.sessionId != sessionId) {
      throw const LocalPurgeRefusalException(
        PurgeRefusalReason.unknownSession,
        'Discordance entre la session de commande et le jeton d\'éligibilité.',
      );
    }
    if (eligibilityToken.tenantId != tenantId) {
      throw const LocalPurgeTenantMismatchException(
        'Discordance multi-tenant : le jeton ne correspond pas au tenant appelant.',
      );
    }
    if (eligibilityToken.hasActiveLegalHold) {
      throw const LocalPurgeLegalHoldException(
        'Purge interdite : un gel juridique (Legal Hold) est actif sur cette séance.',
      );
    }
    if (!eligibilityToken.isEligible) {
      throw LocalPurgeRefusalException(
        eligibilityToken.reason,
        'Purge refusée : la séance n\'est pas éligible (${eligibilityToken.reason.label}).',
      );
    }
    if (!eligibilityToken.isSignatureValid) {
      throw const LocalPurgeRefusalException(
        PurgeRefusalReason.acceptedOnlyNotDurable,
        'Jeton d\'éligibilité invalide ou signature serveur absente.',
      );
    }
  }
}

/// Summary result of a completed verified local purge.
@immutable
class LocalPurgeResult {
  final String sessionId;
  final String tenantId;
  final int purgedChunksCount;
  final int retainedChunksCount;
  final int purgedBytes;
  final DateTime purgedAt;
  final String auditEntryId;
  final bool isFullyPurged;

  const LocalPurgeResult({
    required this.sessionId,
    required this.tenantId,
    required this.purgedChunksCount,
    required this.retainedChunksCount,
    required this.purgedBytes,
    required this.purgedAt,
    required this.auditEntryId,
    required this.isFullyPurged,
  });

  factory LocalPurgeResult.fromJson(Map<String, dynamic> json) {
    return LocalPurgeResult(
      sessionId: json['sessionId'] as String,
      tenantId: json['tenantId'] as String,
      purgedChunksCount: json['purgedChunksCount'] as int,
      retainedChunksCount: json['retainedChunksCount'] as int,
      purgedBytes: json['purgedBytes'] as int,
      purgedAt: DateTime.parse(json['purgedAt'] as String),
      auditEntryId: json['auditEntryId'] as String,
      isFullyPurged: json['isFullyPurged'] as bool,
    );
  }

  Map<String, dynamic> toJson() => {
    'sessionId': sessionId,
    'tenantId': tenantId,
    'purgedChunksCount': purgedChunksCount,
    'retainedChunksCount': retainedChunksCount,
    'purgedBytes': purgedBytes,
    'purgedAt': purgedAt.toIso8601String(),
    'auditEntryId': auditEntryId,
    'isFullyPurged': isFullyPurged,
  };
}

/// Audit entry recorded whenever local audio files are purged.
@immutable
class LocalPurgeAuditRecord {
  final String id;
  final String sessionId;
  final String tenantId;
  final String actorId;
  final int purgedChunksCount;
  final int purgedBytes;
  final DateTime purgedAt;
  final List<String> serverReceiptStorageKeys;

  const LocalPurgeAuditRecord({
    required this.id,
    required this.sessionId,
    required this.tenantId,
    required this.actorId,
    required this.purgedChunksCount,
    required this.purgedBytes,
    required this.purgedAt,
    required this.serverReceiptStorageKeys,
  });
}

/// Generic exception thrown when local purge is refused.
class LocalPurgeRefusalException implements Exception {
  final PurgeRefusalReason reason;
  final String message;
  const LocalPurgeRefusalException(this.reason, this.message);
  @override
  String toString() => 'LocalPurgeRefusalException: [$reason] $message';
}

/// Exception thrown when legal hold prevents purge.
class LocalPurgeLegalHoldException implements Exception {
  final String message;
  const LocalPurgeLegalHoldException([this.message = 'Gel juridique (Legal Hold) actif : purge suspendue.']);
  @override
  String toString() => 'LocalPurgeLegalHoldException: $message';
}

/// Exception thrown on tenant cross-leakage or unauthorized purge attempt.
class LocalPurgeTenantMismatchException implements Exception {
  final String message;
  const LocalPurgeTenantMismatchException([this.message = 'Accès refusé : isolation multi-tenant violée lors de la purge.']);
  @override
  String toString() => 'LocalPurgeTenantMismatchException: $message';
}
