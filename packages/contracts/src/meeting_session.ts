/**
 * Shared MeetingSession, CaptureSource, and Session Commands contracts for Reunitool
 * Canonical Reference: ARCHITECTURE-SPINE.md Section 7 & Story 3.2
 */

export type CaptureSourceType =
  | "MOBILE_MIC"
  | "ROOM_MIC"
  | "IMPORTED_AUDIO"
  | "IMPORTED_TRANSCRIPT";

export interface CaptureSource {
  id: string; // UUIDv7
  sessionId: string;
  type: CaptureSourceType;
  name: string;
  isPrimary: boolean;
  isMock: boolean;
  adapterDescriptor: string; // E.g. "Fake Tracer Adapter (No physical recording)"
  metadata?: Record<string, unknown>;
}

export type MeetingSessionStatus =
  | "ACTIVE"
  | "PAUSED"
  | "CONCLUDED"
  | "CANCELLED";

export interface MeetingSession {
  id: string; // UUIDv7
  meetingId: string;
  tenantId: string;
  sessionNumber: number;
  status: MeetingSessionStatus;
  startedAt: string; // ISO-8601 UTC
  endedAt?: string | null; // ISO-8601 UTC
  captureSources: CaptureSource[];
  idempotencyKey: string;
  createdAt: string; // ISO-8601 UTC
  updatedAt: string; // ISO-8601 UTC
}

export interface StartMeetingCommand {
  meetingId: string;
  tenantId: string;
  idempotencyKey: string;
  sourceType?: CaptureSourceType;
  clientSessionId?: string; // Optional client-generated UUID
  startedAt?: string; // ISO-8601 UTC
}

export interface ConcludeMeetingSessionCommand {
  sessionId: string;
  meetingId: string;
  tenantId: string;
  concludedAt?: string; // ISO-8601 UTC
}
