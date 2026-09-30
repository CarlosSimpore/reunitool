/**
 * Shared NotificationIntent and InboxNotification contracts for Reunitool
 * Canonical Reference: ARCHITECTURE-SPINE.md Section 19, ADR-06 & Story 14.1 / 14.2
 */

export type NotificationEventType =
  | "ACTION_ASSIGNED"
  | "INVITATION_RECEIVED"
  | "APPROVAL_REQUESTED"
  | "TRANSCRIPTION_READY"
  | "PUBLISHED";

export type NotificationChannel = "IN_APP" | "EMAIL" | "PUSH";

export type NotificationPriority = "LOW" | "NORMAL" | "HIGH" | "URGENT";

export type NotificationDeliveryStatus =
  | "PENDING"
  | "DELIVERED"
  | "FAILED"
  | "DISCARDED";

export interface NotificationIntent {
  id: string; // UUIDv7 or stable ID
  tenantId: string;
  eventType: NotificationEventType;
  recipientId: string;
  recipientEmail?: string;
  recipientName?: string;
  meetingId: string;
  meetingTitle: string;
  entityId?: string; // e.g. action item ID, document ID
  title: string; // Privacy-safe title
  body: string; // Sanitized preview body (no raw audio/transcript leaks)
  deepLink: string; // Deep link URL or route, e.g. "reunitool://app/actions/{actionId}"
  channels: NotificationChannel[];
  priority: NotificationPriority;
  status: NotificationDeliveryStatus;
  metadata?: Record<string, unknown>;
  createdAt: string; // ISO-8601 UTC
  processedAt?: string; // ISO-8601 UTC
}

export interface InboxNotificationItem {
  id: string;
  tenantId: string;
  recipientId: string;
  eventType: NotificationEventType;
  title: string;
  body: string;
  meetingId: string;
  meetingTitle: string;
  deepLink: string;
  isRead: boolean;
  readAt?: string; // ISO-8601 UTC or undefined
  createdAt: string; // ISO-8601 UTC
  actionId?: string;
  actionPriority?: string;
  actorName?: string;
}

export interface MarkNotificationReadCommand {
  notificationId: string;
  tenantId: string;
  userId: string;
  isRead: boolean;
}

export interface MarkAllNotificationsReadCommand {
  tenantId: string;
  userId: string;
}
