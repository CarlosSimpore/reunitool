/**
 * Shared timeline & interval models for Reunitool
 * Canonical time reference: session_time_ms (t = 0 at start of MeetingSession)
 */

export interface TimeRange {
  startMs: number;
  endMs: number;
}

export type GapReason =
  | "OS_INTERRUPTION"
  | "CALL_INCOMING"
  | "AUDIO_FOCUS_LOSS"
  | "SCREEN_LOCK_OEM_SLEEP"
  | "PERMISSION_REVOKED"
  | "PRIORITY_ALARM"
  | "NETWORK_OFFLINE"
  | "APP_CRASH_RECOVERY"
  | "MANUAL_PAUSE";

export interface TimelineGap {
  id: string; // UUIDv7
  sessionId: string;
  startMs: number;
  endMs: number;
  reason: GapReason;
  observedAtUtc: string; // ISO-8601 UTC
}
