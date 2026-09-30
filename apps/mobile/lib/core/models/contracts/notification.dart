import 'package:flutter/foundation.dart';
import 'action_item.dart';

/// Event types emitted during Reunitool meeting lifecycle.
enum NotificationEventType {
  actionAssigned,
  invitationReceived,
  approvalRequested,
  transcriptionReady,
  published;

  String toSerializedString() {
    switch (this) {
      case NotificationEventType.actionAssigned:
        return 'ACTION_ASSIGNED';
      case NotificationEventType.invitationReceived:
        return 'INVITATION_RECEIVED';
      case NotificationEventType.approvalRequested:
        return 'APPROVAL_REQUESTED';
      case NotificationEventType.transcriptionReady:
        return 'TRANSCRIPTION_READY';
      case NotificationEventType.published:
        return 'PUBLISHED';
    }
  }

  String get label {
    switch (this) {
      case NotificationEventType.actionAssigned:
        return 'Action assignée';
      case NotificationEventType.invitationReceived:
        return 'Convocation reçue';
      case NotificationEventType.approvalRequested:
        return 'Approbation requise';
      case NotificationEventType.transcriptionReady:
        return 'Transcription disponible';
      case NotificationEventType.published:
        return 'Procès-verbal publié';
    }
  }

  static NotificationEventType fromString(String val) {
    switch (val.toUpperCase()) {
      case 'ACTION_ASSIGNED':
        return NotificationEventType.actionAssigned;
      case 'INVITATION_RECEIVED':
        return NotificationEventType.invitationReceived;
      case 'APPROVAL_REQUESTED':
        return NotificationEventType.approvalRequested;
      case 'TRANSCRIPTION_READY':
        return NotificationEventType.transcriptionReady;
      case 'PUBLISHED':
        return NotificationEventType.published;
      default:
        throw ArgumentError('Unknown NotificationEventType: $val');
    }
  }
}

/// Delivery channels for lifecycle notifications.
enum NotificationChannel {
  inApp,
  email,
  push;

  String toSerializedString() {
    switch (this) {
      case NotificationChannel.inApp:
        return 'IN_APP';
      case NotificationChannel.email:
        return 'EMAIL';
      case NotificationChannel.push:
        return 'PUSH';
    }
  }

  static NotificationChannel fromString(String val) {
    switch (val.toUpperCase()) {
      case 'IN_APP':
        return NotificationChannel.inApp;
      case 'EMAIL':
        return NotificationChannel.email;
      case 'PUSH':
        return NotificationChannel.push;
      default:
        throw ArgumentError('Unknown NotificationChannel: $val');
    }
  }
}

/// Delivery status of a notification intent.
enum NotificationDeliveryStatus {
  pending,
  delivered,
  failed,
  discarded;

  String toSerializedString() {
    switch (this) {
      case NotificationDeliveryStatus.pending:
        return 'PENDING';
      case NotificationDeliveryStatus.delivered:
        return 'DELIVERED';
      case NotificationDeliveryStatus.failed:
        return 'FAILED';
      case NotificationDeliveryStatus.discarded:
        return 'DISCARDED';
    }
  }

  static NotificationDeliveryStatus fromString(String val) {
    switch (val.toUpperCase()) {
      case 'PENDING':
        return NotificationDeliveryStatus.pending;
      case 'DELIVERED':
        return NotificationDeliveryStatus.delivered;
      case 'FAILED':
        return NotificationDeliveryStatus.failed;
      case 'DISCARDED':
        return NotificationDeliveryStatus.discarded;
      default:
        throw ArgumentError('Unknown NotificationDeliveryStatus: $val');
    }
  }
}

/// Outbox-backed notification intent emitted after committed lifecycle events.
@immutable
class NotificationIntent {
  final String id;
  final String tenantId;
  final NotificationEventType eventType;
  final String recipientId;
  final String? recipientEmail;
  final String? recipientName;
  final String meetingId;
  final String meetingTitle;
  final String? entityId;
  final String title;
  final String body;
  final String deepLink;
  final List<NotificationChannel> channels;
  final String priority;
  final NotificationDeliveryStatus status;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime? processedAt;

  const NotificationIntent({
    required this.id,
    required this.tenantId,
    required this.eventType,
    required this.recipientId,
    this.recipientEmail,
    this.recipientName,
    required this.meetingId,
    required this.meetingTitle,
    this.entityId,
    required this.title,
    required this.body,
    required this.deepLink,
    this.channels = const [NotificationChannel.inApp],
    this.priority = 'NORMAL',
    this.status = NotificationDeliveryStatus.pending,
    this.metadata = const {},
    required this.createdAt,
    this.processedAt,
  });

  /// Validates confidentiality compliance: previews must never leak raw audio
  /// transcripts, verbatim internal audio timestamps, or unredacted raw chunks.
  bool get isConfidentialityCompliant {
    // Reject body containing raw audio transcript timestamps (e.g. 00:01:23)
    final rawTimestampPattern = RegExp(r'\b\d{2}:\d{2}:\d{2}\b');
    if (rawTimestampPattern.hasMatch(body)) return false;

    // Reject raw transcript uncertainty tags
    if (body.contains('[UNCERTAIN:') || body.contains('[OVERLAPPING_SPEECH]')) {
      return false;
    }

    // Reject internal audio offset indicators
    if (body.contains('audioStartOffsetMs') || body.contains('chunkIndex:')) {
      return false;
    }

    return true;
  }

  factory NotificationIntent.fromJson(Map<String, dynamic> json) {
    return NotificationIntent(
      id: json['id'] as String,
      tenantId: json['tenantId'] as String,
      eventType: NotificationEventType.fromString(json['eventType'] as String),
      recipientId: json['recipientId'] as String,
      recipientEmail: json['recipientEmail'] as String?,
      recipientName: json['recipientName'] as String?,
      meetingId: json['meetingId'] as String,
      meetingTitle: json['meetingTitle'] as String,
      entityId: json['entityId'] as String?,
      title: json['title'] as String,
      body: json['body'] as String,
      deepLink: json['deepLink'] as String,
      channels: (json['channels'] as List<dynamic>?)
              ?.map((c) => NotificationChannel.fromString(c as String))
              .toList() ??
          [NotificationChannel.inApp],
      priority: (json['priority'] as String?) ?? 'NORMAL',
      status: json['status'] != null
          ? NotificationDeliveryStatus.fromString(json['status'] as String)
          : NotificationDeliveryStatus.pending,
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
      createdAt: DateTime.parse(json['createdAt'] as String),
      processedAt: json['processedAt'] != null
          ? DateTime.parse(json['processedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'eventType': eventType.toSerializedString(),
        'recipientId': recipientId,
        if (recipientEmail != null) 'recipientEmail': recipientEmail,
        if (recipientName != null) 'recipientName': recipientName,
        'meetingId': meetingId,
        'meetingTitle': meetingTitle,
        if (entityId != null) 'entityId': entityId,
        'title': title,
        'body': body,
        'deepLink': deepLink,
        'channels': channels.map((c) => c.toSerializedString()).toList(),
        'priority': priority,
        'status': status.toSerializedString(),
        if (metadata.isNotEmpty) 'metadata': metadata,
        'createdAt': createdAt.toIso8601String(),
        if (processedAt != null) 'processedAt': processedAt!.toIso8601String(),
      };
}

/// In-app notification item presented to the authenticated user.
@immutable
class InboxNotificationItem {
  final String id;
  final String tenantId;
  final String recipientId;
  final NotificationEventType eventType;
  final String title;
  final String body;
  final String meetingId;
  final String meetingTitle;
  final String deepLink;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;
  final String? actionId;
  final ActionPriority? actionPriority;
  final String? actorName;

  const InboxNotificationItem({
    required this.id,
    required this.tenantId,
    required this.recipientId,
    required this.eventType,
    required this.title,
    required this.body,
    required this.meetingId,
    required this.meetingTitle,
    required this.deepLink,
    this.isRead = false,
    this.readAt,
    required this.createdAt,
    this.actionId,
    this.actionPriority,
    this.actorName,
  });

  InboxNotificationItem copyWith({
    String? id,
    String? tenantId,
    String? recipientId,
    NotificationEventType? eventType,
    String? title,
    String? body,
    String? meetingId,
    String? meetingTitle,
    String? deepLink,
    bool? isRead,
    DateTime? readAt,
    DateTime? createdAt,
    String? actionId,
    ActionPriority? actionPriority,
    String? actorName,
  }) {
    return InboxNotificationItem(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      recipientId: recipientId ?? this.recipientId,
      eventType: eventType ?? this.eventType,
      title: title ?? this.title,
      body: body ?? this.body,
      meetingId: meetingId ?? this.meetingId,
      meetingTitle: meetingTitle ?? this.meetingTitle,
      deepLink: deepLink ?? this.deepLink,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
      actionId: actionId ?? this.actionId,
      actionPriority: actionPriority ?? this.actionPriority,
      actorName: actorName ?? this.actorName,
    );
  }

  factory InboxNotificationItem.fromJson(Map<String, dynamic> json) {
    return InboxNotificationItem(
      id: json['id'] as String,
      tenantId: json['tenantId'] as String,
      recipientId: json['recipientId'] as String,
      eventType: NotificationEventType.fromString(json['eventType'] as String),
      title: json['title'] as String,
      body: json['body'] as String,
      meetingId: json['meetingId'] as String,
      meetingTitle: json['meetingTitle'] as String,
      deepLink: json['deepLink'] as String,
      isRead: (json['isRead'] as bool?) ?? false,
      readAt: json['readAt'] != null
          ? DateTime.parse(json['readAt'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      actionId: json['actionId'] as String?,
      actionPriority: json['actionPriority'] != null
          ? ActionPriority.fromString(json['actionPriority'] as String)
          : null,
      actorName: json['actorName'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'recipientId': recipientId,
        'eventType': eventType.toSerializedString(),
        'title': title,
        'body': body,
        'meetingId': meetingId,
        'meetingTitle': meetingTitle,
        'deepLink': deepLink,
        'isRead': isRead,
        if (readAt != null) 'readAt': readAt!.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        if (actionId != null) 'actionId': actionId,
        if (actionPriority != null)
          'actionPriority': actionPriority!.toSerializedString(),
        if (actorName != null) 'actorName': actorName,
      };
}

/// Command to mark a notification as read or unread.
class MarkNotificationReadCommand {
  final String notificationId;
  final String tenantId;
  final String userId;
  final bool isRead;

  const MarkNotificationReadCommand({
    required this.notificationId,
    required this.tenantId,
    required this.userId,
    required this.isRead,
  });

  void validate() {
    if (notificationId.trim().isEmpty) {
      throw const NotificationValidationException(
          'L\'identifiant de la notification ne peut être vide.');
    }
    if (tenantId.trim().isEmpty) {
      throw const NotificationValidationException(
          'L\'identifiant du tenant est requis.');
    }
    if (userId.trim().isEmpty) {
      throw const NotificationValidationException(
          'L\'identifiant de l\'utilisateur est requis.');
    }
  }
}

/// Command to mark all notifications as read for a user.
class MarkAllNotificationsReadCommand {
  final String tenantId;
  final String userId;

  const MarkAllNotificationsReadCommand({
    required this.tenantId,
    required this.userId,
  });

  void validate() {
    if (tenantId.trim().isEmpty) {
      throw const NotificationValidationException(
          'L\'identifiant du tenant est requis.');
    }
    if (userId.trim().isEmpty) {
      throw const NotificationValidationException(
          'L\'identifiant de l\'utilisateur est requis.');
    }
  }
}

/// Exception thrown on cross-tenant access violation.
class NotificationTenantMismatchException implements Exception {
  final String message;
  const NotificationTenantMismatchException(
      [this.message = 'Accès refusé : isolation multi-tenant violée.']);
  @override
  String toString() => 'NotificationTenantMismatchException: $message';
}

/// Exception thrown when a notification is not found.
class NotificationNotFoundException implements Exception {
  final String notificationId;
  const NotificationNotFoundException(this.notificationId);
  @override
  String toString() =>
      'NotificationNotFoundException: Notification $notificationId introuvable.';
}

/// Exception thrown when notification parameters fail validation.
class NotificationValidationException implements Exception {
  final String message;
  const NotificationValidationException(this.message);
  @override
  String toString() => 'NotificationValidationException: $message';
}
