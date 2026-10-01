import 'dart:convert';

/// Types de marqueurs assistés disponibles en séance (Surface SCR-M03)
enum MarkerType {
  speaker,
  agenda,
  decision,
  action,
  note;

  static MarkerType fromString(String val) {
    switch (val.toUpperCase()) {
      case 'SPEAKER':
        return MarkerType.speaker;
      case 'AGENDA':
        return MarkerType.agenda;
      case 'DECISION':
        return MarkerType.decision;
      case 'ACTION':
        return MarkerType.action;
      case 'NOTE':
      default:
        return MarkerType.note;
    }
  }

  String toContractString() {
    switch (this) {
      case MarkerType.speaker:
        return 'SPEAKER';
      case MarkerType.agenda:
        return 'AGENDA';
      case MarkerType.decision:
        return 'DECISION';
      case MarkerType.action:
        return 'ACTION';
      case MarkerType.note:
        return 'NOTE';
    }
  }
}

/// Constantes pour les orateurs non identifiés
class MarkerSpeakerConstants {
  static const String unknownSpeakerId = 'UNKNOWN_SPEAKER';
  static const String unknownSpeakerName = 'Orateur Inconnu';
}

/// Marqueur assisté horodaté posé en cours de séance (SCR-M03).
/// Règle d'or : De simples indications candidates qui ne préemptent jamais l'arbitrage humain ultérieur.
class AssistedMarker {
  final String id;
  final String sessionId;
  final String meetingId;
  final String tenantId;
  final MarkerType type;
  final int timestampMs;
  final DateTime createdAtUtc;
  final String idempotencyKey;
  final String? label;
  final String? speakerId;
  final String? speakerName;
  final String? agendaItemId;
  final String? agendaItemTitle;
  final String? actionTitle;
  final String? actionAssignee;
  final String? noteText;
  final Map<String, dynamic> metadata;
  final String syncStatus;

  const AssistedMarker({
    required this.id,
    required this.sessionId,
    required this.meetingId,
    required this.tenantId,
    required this.type,
    required this.timestampMs,
    required this.createdAtUtc,
    required this.idempotencyKey,
    this.label,
    this.speakerId,
    this.speakerName,
    this.agendaItemId,
    this.agendaItemTitle,
    this.actionTitle,
    this.actionAssignee,
    this.noteText,
    this.metadata = const {},
    this.syncStatus = 'PENDING',
  });

  /// Indique si l'orateur est inconnu
  bool get isUnknownSpeaker =>
      type == MarkerType.speaker &&
      (speakerId == null || speakerId == MarkerSpeakerConstants.unknownSpeakerId);

  AssistedMarker copyWith({
    String? syncStatus,
    Map<String, dynamic>? metadata,
  }) {
    return AssistedMarker(
      id: id,
      sessionId: sessionId,
      meetingId: meetingId,
      tenantId: tenantId,
      type: type,
      timestampMs: timestampMs,
      createdAtUtc: createdAtUtc,
      idempotencyKey: idempotencyKey,
      label: label,
      speakerId: speakerId,
      speakerName: speakerName,
      agendaItemId: agendaItemId,
      agendaItemTitle: agendaItemTitle,
      actionTitle: actionTitle,
      actionAssignee: actionAssignee,
      noteText: noteText,
      metadata: metadata ?? this.metadata,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sessionId': sessionId,
      'meetingId': meetingId,
      'tenantId': tenantId,
      'type': type.toContractString(),
      'timestampMs': timestampMs,
      'createdAtUtc': createdAtUtc.toIso8601String(),
      'idempotencyKey': idempotencyKey,
      if (label != null) 'label': label,
      if (speakerId != null) 'speakerId': speakerId,
      if (speakerName != null) 'speakerName': speakerName,
      if (agendaItemId != null) 'agendaItemId': agendaItemId,
      if (agendaItemTitle != null) 'agendaItemTitle': agendaItemTitle,
      if (actionTitle != null) 'actionTitle': actionTitle,
      if (actionAssignee != null) 'actionAssignee': actionAssignee,
      if (noteText != null) 'noteText': noteText,
      'metadata': metadata,
      'syncStatus': syncStatus,
    };
  }

  factory AssistedMarker.fromJson(Map<String, dynamic> json) {
    return AssistedMarker(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      meetingId: json['meetingId'] as String,
      tenantId: json['tenantId'] as String,
      type: MarkerType.fromString(json['type'] as String),
      timestampMs: json['timestampMs'] as int,
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      idempotencyKey: json['idempotencyKey'] as String,
      label: json['label'] as String?,
      speakerId: json['speakerId'] as String?,
      speakerName: json['speakerName'] as String?,
      agendaItemId: json['agendaItemId'] as String?,
      agendaItemTitle: json['agendaItemTitle'] as String?,
      actionTitle: json['actionTitle'] as String?,
      actionAssignee: json['actionAssignee'] as String?,
      noteText: json['noteText'] as String?,
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : const {},
      syncStatus: (json['syncStatus'] as String?) ?? 'PENDING',
    );
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'meeting_id': meetingId,
      'tenant_id': tenantId,
      'type': type.toContractString(),
      'timestamp_ms': timestampMs,
      'created_at_utc': createdAtUtc.toIso8601String(),
      'idempotency_key': idempotencyKey,
      'label': label,
      'speaker_id': speakerId,
      'speaker_name': speakerName,
      'agenda_item_id': agendaItemId,
      'agenda_item_title': agendaItemTitle,
      'action_title': actionTitle,
      'action_assignee': actionAssignee,
      'note_text': noteText,
      'metadata_json': jsonEncode(metadata),
      'sync_status': syncStatus,
    };
  }

  factory AssistedMarker.fromSqliteMap(Map<String, dynamic> map) {
    Map<String, dynamic> meta = {};
    if (map['metadata_json'] != null && (map['metadata_json'] as String).isNotEmpty) {
      try {
        meta = jsonDecode(map['metadata_json'] as String) as Map<String, dynamic>;
      } catch (_) {}
    }

    return AssistedMarker(
      id: map['id'] as String,
      sessionId: map['session_id'] as String,
      meetingId: map['meeting_id'] as String,
      tenantId: map['tenant_id'] as String,
      type: MarkerType.fromString(map['type'] as String),
      timestampMs: map['timestamp_ms'] as int,
      createdAtUtc: DateTime.parse(map['created_at_utc'] as String),
      idempotencyKey: map['idempotency_key'] as String,
      label: map['label'] as String?,
      speakerId: map['speaker_id'] as String?,
      speakerName: map['speaker_name'] as String?,
      agendaItemId: map['agenda_item_id'] as String?,
      agendaItemTitle: map['agenda_item_title'] as String?,
      actionTitle: map['action_title'] as String?,
      actionAssignee: map['action_assignee'] as String?,
      noteText: map['note_text'] as String?,
      metadata: meta,
      syncStatus: (map['sync_status'] as String?) ?? 'PENDING',
    );
  }
}

/// Commande de création d'un marqueur assisté avec validation stricte
class CreateMarkerCommand {
  final String sessionId;
  final String meetingId;
  final String tenantId;
  final MarkerType type;
  final int timestampMs;
  final String idempotencyKey;
  final String? label;
  final String? speakerId;
  final String? speakerName;
  final String? agendaItemId;
  final String? agendaItemTitle;
  final String? actionTitle;
  final String? actionAssignee;
  final String? noteText;
  final Map<String, dynamic> metadata;

  const CreateMarkerCommand({
    required this.sessionId,
    required this.meetingId,
    required this.tenantId,
    required this.type,
    required this.timestampMs,
    required this.idempotencyKey,
    this.label,
    this.speakerId,
    this.speakerName,
    this.agendaItemId,
    this.agendaItemTitle,
    this.actionTitle,
    this.actionAssignee,
    this.noteText,
    this.metadata = const {},
  });

  /// Valide que la commande est complète et autorisée sans champ invalide.
  /// Lève [InvalidMarkerCommandException] si invalide.
  void validate() {
    if (sessionId.trim().isEmpty) {
      throw const InvalidMarkerCommandException('Le sessionId est obligatoire et non-vide.');
    }
    if (meetingId.trim().isEmpty) {
      throw const InvalidMarkerCommandException('Le meetingId est obligatoire et non-vide.');
    }
    if (tenantId.trim().isEmpty) {
      throw const InvalidMarkerCommandException('Le tenantId est obligatoire et non-vide.');
    }
    if (idempotencyKey.trim().isEmpty) {
      throw const InvalidMarkerCommandException('La clé d\'idempotence est obligatoire.');
    }
    if (timestampMs < 0) {
      throw const InvalidMarkerCommandException('Le timestampMs ne peut pas être négatif.');
    }
  }
}

class InvalidMarkerCommandException implements Exception {
  final String message;
  const InvalidMarkerCommandException(this.message);

  @override
  String toString() => 'InvalidMarkerCommandException: $message';
}

class UnauthorizedTenantException implements Exception {
  final String message;
  const UnauthorizedTenantException(this.message);

  @override
  String toString() => 'UnauthorizedTenantException: $message';
}

class FeatureFlagDisabledException implements Exception {
  final String featureName;
  const FeatureFlagDisabledException(this.featureName);

  @override
  String toString() => 'FeatureFlagDisabledException: Fonctionnalité "$featureName" désactivée.';
}

/// Résultat de la synchronisation de marqueurs
class MarkerSyncResult {
  final String sessionId;
  final int totalMarkers;
  final int syncedMarkers;
  final int pendingMarkers;
  final bool isSuccess;
  final DateTime syncedAtUtc;

  const MarkerSyncResult({
    required this.sessionId,
    required this.totalMarkers,
    required this.syncedMarkers,
    required this.pendingMarkers,
    required this.isSuccess,
    required this.syncedAtUtc,
  });

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'totalMarkers': totalMarkers,
      'syncedMarkers': syncedMarkers,
      'pendingMarkers': pendingMarkers,
      'isSuccess': isSuccess,
      'syncedAtUtc': syncedAtUtc.toIso8601String(),
    };
  }

  factory MarkerSyncResult.fromJson(Map<String, dynamic> json) {
    return MarkerSyncResult(
      sessionId: json['sessionId'] as String,
      totalMarkers: json['totalMarkers'] as int,
      syncedMarkers: json['syncedMarkers'] as int,
      pendingMarkers: json['pendingMarkers'] as int,
      isSuccess: json['isSuccess'] as bool,
      syncedAtUtc: DateTime.parse(json['syncedAtUtc'] as String),
    );
  }
}
