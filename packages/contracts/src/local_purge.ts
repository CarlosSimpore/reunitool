/**
 * Shared Local Purge Eligibility and Retention Contracts for Reunitool
 * Canonical Reference: ARCHITECTURE-SPINE.md Section 18, PRD FR-602/801 & Story 13.3
 */

export type PurgeRefusalReason =
  | "ELIGIBLE"
  | "ACCEPTED_ONLY_NOT_DURABLE"
  | "PARTIAL_UPLOAD"
  | "CORRUPT_CHECKSUM_MISMATCH"
  | "ACTIVE_LEGAL_HOLD"
  | "UNAUTHORIZED_TENANT"
  | "UNKNOWN_SESSION";

export interface LocalPurgeEligibility {
  sessionId: string;
  tenantId: string;
  meetingId: string;
  isEligible: boolean;
  reason: PurgeRefusalReason;
  totalChunks: number;
  verifiedChunks: number;
  hasActiveLegalHold: boolean;
  signature: string; // Server cryptographic or HMAC token certifying durable receipt
  evaluatedAt: string; // ISO-8601 UTC
}

export interface ExecuteLocalPurgeCommand {
  sessionId: string;
  tenantId: string;
  actorId: string;
  eligibilityToken: LocalPurgeEligibility;
}

export interface LocalPurgeResult {
  sessionId: string;
  tenantId: string;
  purgedChunksCount: number;
  retainedChunksCount: number;
  purgedBytes: number;
  purgedAt: string; // ISO-8601 UTC
  auditEntryId: string;
  isFullyPurged: boolean;
}

export interface LocalPurgeAuditRecord {
  id: string;
  sessionId: string;
  tenantId: string;
  actorId: string;
  purgedChunksCount: number;
  purgedBytes: number;
  purgedAt: string;
  serverReceiptStorageKeys: string[];
}
