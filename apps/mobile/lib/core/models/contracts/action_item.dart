import 'package:flutter/foundation.dart';

/// Priority levels for an action item.
enum ActionPriority {
  low,
  medium,
  high,
  urgent;

  String toSerializedString() {
    switch (this) {
      case ActionPriority.low:
        return 'LOW';
      case ActionPriority.medium:
        return 'MEDIUM';
      case ActionPriority.high:
        return 'HIGH';
      case ActionPriority.urgent:
        return 'URGENT';
    }
  }

  String get label {
    switch (this) {
      case ActionPriority.low:
        return 'BASSE';
      case ActionPriority.medium:
        return 'MOYENNE';
      case ActionPriority.high:
        return 'ÉLEVÉE';
      case ActionPriority.urgent:
        return 'URGENT';
    }
  }

  static ActionPriority fromString(String val) {
    switch (val.toUpperCase()) {
      case 'LOW':
        return ActionPriority.low;
      case 'MEDIUM':
        return ActionPriority.medium;
      case 'HIGH':
        return ActionPriority.high;
      case 'URGENT':
        return ActionPriority.urgent;
      default:
        throw ArgumentError('Unknown ActionPriority: $val');
    }
  }
}

/// Lifecycle status of an action item according to Reunitool Governance.
/// Canonical: OPEN / PENDING, IN_PROGRESS, BLOCKED, DONE / COMPLETED, CANCELLED.
enum ActionStatus {
  pending,
  inProgress,
  blocked,
  completed,
  cancelled;

  String toSerializedString() {
    switch (this) {
      case ActionStatus.pending:
        return 'OPEN';
      case ActionStatus.inProgress:
        return 'IN_PROGRESS';
      case ActionStatus.blocked:
        return 'BLOCKED';
      case ActionStatus.completed:
        return 'DONE';
      case ActionStatus.cancelled:
        return 'CANCELLED';
    }
  }

  String get label {
    switch (this) {
      case ActionStatus.pending:
        return 'À faire';
      case ActionStatus.inProgress:
        return 'En cours';
      case ActionStatus.blocked:
        return 'Bloqué';
      case ActionStatus.completed:
        return 'Terminé';
      case ActionStatus.cancelled:
        return 'Annulé';
    }
  }

  static ActionStatus fromString(String val) {
    switch (val.toUpperCase()) {
      case 'OPEN':
      case 'PENDING':
        return ActionStatus.pending;
      case 'IN_PROGRESS':
      case 'INPROGRESS':
        return ActionStatus.inProgress;
      case 'BLOCKED':
        return ActionStatus.blocked;
      case 'DONE':
      case 'COMPLETED':
        return ActionStatus.completed;
      case 'CANCELLED':
      case 'CANCELED':
        return ActionStatus.cancelled;
      default:
        throw ArgumentError('Unknown ActionStatus: $val');
    }
  }
}

/// Evidence Anchor pointing to oral origin in audio or transcript.
@immutable
class ActionEvidenceAnchor {
  final String meetingId;
  final String? meetingTitle;
  final String? sessionId;
  final int? audioStartOffsetMs;
  final int? audioEndOffsetMs;
  final int? audioDurationSeconds;
  final String? label;
  final String? transcriptSnippet;

  const ActionEvidenceAnchor({
    required this.meetingId,
    this.meetingTitle,
    this.sessionId,
    this.audioStartOffsetMs,
    this.audioEndOffsetMs,
    this.audioDurationSeconds,
    this.label,
    this.transcriptSnippet,
  });

  factory ActionEvidenceAnchor.fromJson(Map<String, dynamic> json) {
    return ActionEvidenceAnchor(
      meetingId: json['meetingId'] as String,
      meetingTitle: json['meetingTitle'] as String?,
      sessionId: json['sessionId'] as String?,
      audioStartOffsetMs: json['audioStartOffsetMs'] as int?,
      audioEndOffsetMs: json['audioEndOffsetMs'] as int?,
      audioDurationSeconds: json['audioDurationSeconds'] as int?,
      label: json['label'] as String?,
      transcriptSnippet: json['transcriptSnippet'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'meetingId': meetingId,
    if (meetingTitle != null) 'meetingTitle': meetingTitle,
    if (sessionId != null) 'sessionId': sessionId,
    if (audioStartOffsetMs != null) 'audioStartOffsetMs': audioStartOffsetMs,
    if (audioEndOffsetMs != null) 'audioEndOffsetMs': audioEndOffsetMs,
    if (audioDurationSeconds != null) 'audioDurationSeconds': audioDurationSeconds,
    if (label != null) 'label': label,
    if (transcriptSnippet != null) 'transcriptSnippet': transcriptSnippet,
  };
}

/// Core domain entity for an Action Item (Commitment) committed in a meeting.
@immutable
class ActionItem {
  final String id;
  final String tenantId;
  final String meetingId;
  final String meetingTitle;
  final String title;
  final String? description;
  final String assigneeId;
  final String assigneeName;
  final DateTime dueDate;
  final ActionPriority priority;
  final ActionStatus status;
  final ActionEvidenceAnchor? evidence;
  final String? progressNote;
  final int revision;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ActionItem({
    required this.id,
    this.tenantId = 'org-001',
    this.meetingId = 'meet-default',
    this.meetingTitle = 'Séance de Direction',
    required this.title,
    this.description,
    this.assigneeId = 'usr-001',
    required this.assigneeName,
    required this.dueDate,
    required this.priority,
    required this.status,
    this.evidence,
    this.progressNote,
    this.revision = 1,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? dueDate,
        updatedAt = updatedAt ?? dueDate;

  String? get audioEvidenceLabel =>
      evidence?.label ??
      (evidence?.audioDurationSeconds != null
          ? 'Extrait source (${evidence!.audioDurationSeconds}s)'
          : null);

  int? get audioEvidenceDurationSeconds => evidence?.audioDurationSeconds;

  bool get isOverdue =>
      status != ActionStatus.completed &&
      status != ActionStatus.cancelled &&
      DateTime.now().isAfter(dueDate);

  ActionItem copyWith({
    String? id,
    String? tenantId,
    String? meetingId,
    String? meetingTitle,
    String? title,
    String? description,
    String? assigneeId,
    String? assigneeName,
    DateTime? dueDate,
    ActionPriority? priority,
    ActionStatus? status,
    ActionEvidenceAnchor? evidence,
    String? progressNote,
    int? revision,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ActionItem(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      meetingId: meetingId ?? this.meetingId,
      meetingTitle: meetingTitle ?? this.meetingTitle,
      title: title ?? this.title,
      description: description ?? this.description,
      assigneeId: assigneeId ?? this.assigneeId,
      assigneeName: assigneeName ?? this.assigneeName,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      evidence: evidence ?? this.evidence,
      progressNote: progressNote ?? this.progressNote,
      revision: revision ?? this.revision,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ActionItem.fromJson(Map<String, dynamic> json) {
    return ActionItem(
      id: json['id'] as String,
      tenantId: (json['tenantId'] as String?) ?? 'org-001',
      meetingId: (json['meetingId'] as String?) ?? 'meet-default',
      meetingTitle: (json['meetingTitle'] as String?) ?? 'Séance Officielle',
      title: json['title'] as String,
      description: json['description'] as String?,
      assigneeId: (json['assigneeId'] as String?) ?? 'usr-default',
      assigneeName: (json['assigneeName'] as String?) ?? 'Utilisateur',
      dueDate: DateTime.parse(json['dueDate'] as String),
      priority: ActionPriority.fromString(json['priority'] as String),
      status: ActionStatus.fromString(json['status'] as String),
      evidence: json['evidence'] != null
          ? ActionEvidenceAnchor.fromJson(json['evidence'] as Map<String, dynamic>)
          : null,
      progressNote: json['progressNote'] as String?,
      revision: (json['revision'] as int?) ?? 1,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'meetingId': meetingId,
    'meetingTitle': meetingTitle,
    'title': title,
    if (description != null) 'description': description,
    'assigneeId': assigneeId,
    'assigneeName': assigneeName,
    'dueDate': dueDate.toIso8601String(),
    'priority': priority.toSerializedString(),
    'status': status.toSerializedString(),
    if (evidence != null) 'evidence': evidence!.toJson(),
    if (progressNote != null) 'progressNote': progressNote,
    'revision': revision,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

/// Command to update an action status with optimistic concurrency control.
class UpdateActionStatusCommand {
  final String actionId;
  final String tenantId;
  final String actorId;
  final ActionStatus newStatus;
  final int expectedRevision;

  const UpdateActionStatusCommand({
    required this.actionId,
    required this.tenantId,
    required this.actorId,
    required this.newStatus,
    required this.expectedRevision,
  });

  void validate() {
    if (actionId.trim().isEmpty) {
      throw const ActionValidationException('L\'identifiant de l\'action ne peut être vide.');
    }
    if (tenantId.trim().isEmpty) {
      throw const ActionValidationException('L\'identifiant du tenant est requis.');
    }
    if (actorId.trim().isEmpty) {
      throw const ActionValidationException('L\'identifiant de l\'acteur est requis.');
    }
    if (expectedRevision < 1) {
      throw const ActionValidationException('Le numéro de révision attendu doit être >= 1.');
    }
  }
}

/// Command to update progress note bounded to 500 characters and plain text.
class UpdateActionProgressNoteCommand {
  final String actionId;
  final String tenantId;
  final String actorId;
  final String progressNote;
  final int expectedRevision;

  const UpdateActionProgressNoteCommand({
    required this.actionId,
    required this.tenantId,
    required this.actorId,
    required this.progressNote,
    required this.expectedRevision,
  });

  void validate() {
    if (actionId.trim().isEmpty) {
      throw const ActionValidationException('L\'identifiant de l\'action ne peut être vide.');
    }
    if (tenantId.trim().isEmpty) {
      throw const ActionValidationException('L\'identifiant du tenant est requis.');
    }
    if (actorId.trim().isEmpty) {
      throw const ActionValidationException('L\'identifiant de l\'acteur est requis.');
    }
    if (expectedRevision < 1) {
      throw const ActionValidationException('Le numéro de révision attendu doit être >= 1.');
    }
    if (progressNote.length > 500) {
      throw ActionValidationException(
        'La note d\'avancement ne peut excéder 500 caractères (${progressNote.length} caractères fournis).',
      );
    }
    // Reject unsafe control characters (below 0x20 except space/newline/tab)
    final controlCharRegex = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]');
    if (controlCharRegex.hasMatch(progressNote)) {
      throw const ActionValidationException(
        'La note contient des caractères de contrôle non autorisés.',
      );
    }
  }
}

/// Audit entry recorded whenever an action is mutated.
@immutable
class ActionMutationAudit {
  final String actionId;
  final String tenantId;
  final String actorId;
  final DateTime timestamp;
  final ActionStatus? previousStatus;
  final ActionStatus? newStatus;
  final String? previousProgressNote;
  final String? newProgressNote;
  final int revision;

  const ActionMutationAudit({
    required this.actionId,
    required this.tenantId,
    required this.actorId,
    required this.timestamp,
    this.previousStatus,
    this.newStatus,
    this.previousProgressNote,
    this.newProgressNote,
    required this.revision,
  });
}

/// Exception thrown on tenant cross-leakage or unauthorized access.
class ActionTenantMismatchException implements Exception {
  final String message;
  const ActionTenantMismatchException([this.message = 'Accès refusé : isolation multi-tenant violée.']);
  @override
  String toString() => 'ActionTenantMismatchException: $message';
}

/// Exception thrown when optimistic concurrency detects a stale revision.
class ActionStaleRevisionException implements Exception {
  final String message;
  final int currentRevision;
  final int expectedRevision;
  const ActionStaleRevisionException({
    required this.currentRevision,
    required this.expectedRevision,
    this.message = 'Conflit de révision concurrente : la ressource a été modifiée par un autre intervenant.',
  });
  @override
  String toString() => 'ActionStaleRevisionException: $message (Actuelle: $currentRevision, Attendue: $expectedRevision)';
}

/// Exception thrown when an action is not found.
class ActionNotFoundException implements Exception {
  final String actionId;
  const ActionNotFoundException(this.actionId);
  @override
  String toString() => 'ActionNotFoundException: Action $actionId introuvable.';
}

/// Exception thrown on validation error (length, control chars, empty fields).
class ActionValidationException implements Exception {
  final String message;
  const ActionValidationException(this.message);
  @override
  String toString() => 'ActionValidationException: $message';
}
