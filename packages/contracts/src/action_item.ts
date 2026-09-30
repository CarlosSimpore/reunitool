/**
 * Shared ActionItem, EvidenceAnchor, and Action Lifecycle contracts for Reunitool
 * Canonical Reference: ARCHITECTURE-SPINE.md Section 15-17, PRD FR-701-703 & Story 12.3
 */

export type ActionPriority = "LOW" | "MEDIUM" | "HIGH" | "URGENT";

export type ActionStatus =
  | "OPEN"
  | "IN_PROGRESS"
  | "BLOCKED"
  | "DONE"
  | "CANCELLED";

export interface ActionEvidenceAnchor {
  meetingId: string;
  meetingTitle?: string;
  sessionId?: string;
  audioStartOffsetMs?: number;
  audioEndOffsetMs?: number;
  audioDurationSeconds?: number;
  label?: string; // E.g. "Extrait source (18s)"
  transcriptSnippet?: string;
}

export interface ActionItem {
  id: string; // UUIDv7 or stable ID
  tenantId: string;
  meetingId: string;
  meetingTitle: string;
  title: string;
  description?: string;
  assigneeId: string;
  assigneeName: string;
  dueDate: string; // ISO-8601 UTC
  priority: ActionPriority;
  status: ActionStatus;
  evidence?: ActionEvidenceAnchor;
  progressNote?: string;
  revision: number;
  createdAt: string; // ISO-8601 UTC
  updatedAt: string; // ISO-8601 UTC
}

export interface UpdateActionStatusCommand {
  actionId: string;
  tenantId: string;
  actorId: string;
  newStatus: ActionStatus;
  expectedRevision: number;
}

export interface UpdateActionProgressNoteCommand {
  actionId: string;
  tenantId: string;
  actorId: string;
  progressNote: string;
  expectedRevision: number;
}

export interface ActionMutationAudit {
  actionId: string;
  tenantId: string;
  actorId: string;
  timestamp: string;
  previousStatus?: ActionStatus;
  newStatus?: ActionStatus;
  previousProgressNote?: string;
  newProgressNote?: string;
  revision: number;
}
