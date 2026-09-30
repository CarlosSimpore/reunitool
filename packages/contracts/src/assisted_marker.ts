/**
 * Shared Assisted Markers contracts for Reunitool
 * Canonical Reference: ARCHITECTURE-SPINE.md & Story 4.6 (Assisted markers)
 */

export type MarkerType =
  | "SPEAKER"
  | "AGENDA"
  | "DECISION"
  | "ACTION"
  | "NOTE";

export interface AssistedMarker {
  id: string; // UUIDv7
  sessionId: string;
  meetingId: string;
  tenantId: string;
  type: MarkerType;
  timestampMs: number;
  createdAtUtc: string; // ISO-8601 UTC
  idempotencyKey: string;
  label?: string;
  speakerId?: string; // Or "UNKNOWN_SPEAKER"
  speakerName?: string;
  agendaItemId?: string;
  agendaItemTitle?: string;
  actionTitle?: string;
  actionAssignee?: string;
  noteText?: string;
  metadata?: Record<string, unknown>;
  syncStatus: "PENDING" | "SYNCED" | "FAILED";
}

export interface CreateMarkerCommand {
  sessionId: string;
  meetingId: string;
  tenantId: string;
  type: MarkerType;
  timestampMs: number;
  idempotencyKey: string;
  label?: string;
  speakerId?: string;
  speakerName?: string;
  agendaItemId?: string;
  agendaItemTitle?: string;
  actionTitle?: string;
  actionAssignee?: string;
  noteText?: string;
  metadata?: Record<string, unknown>;
}

export interface MarkerSyncResult {
  sessionId: string;
  totalMarkers: number;
  syncedMarkers: number;
  pendingMarkers: number;
  isSuccess: boolean;
  syncedAtUtc: string;
}
