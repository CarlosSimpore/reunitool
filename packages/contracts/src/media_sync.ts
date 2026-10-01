/**
 * Shared media asset, recording chunk, and upload sync contracts.
 * Reflects ADR-03, Section 9 (Mobile Local-First) & Section 10-11 (Media Storage & Lifecycle).
 */

export type CodecFormat =
  | 'audio/mp4; codecs="mp4a.40.2"'
  | "audio/ogg; codecs=opus"
  | "audio/aac"
  | "audio/wav";

export type MediaIntegrityStatus = "VERIFIED" | "PENDING_VERIFICATION" | "CORRUPTED";

export interface MediaAsset {
  id: string; // UUIDv7
  tenantId: string;
  meetingId: string;
  sessionId: string;
  captureSourceId: string;
  storageUri: string; // s3://reunitool-media/{tenantId}/{meetingId}/{sessionId}/...
  mimeType: CodecFormat;
  byteLength: number;
  durationMs: number;
  sha256: string; // 64-char lowercase hex
  integrityStatus: MediaIntegrityStatus;
  createdAt: string; // ISO-8601 UTC
  retentionExpiresAt?: string; // ISO-8601 UTC
}

export interface RecordingChunk {
  sessionId: string;
  chunkIndex: number; // 0-based sequential
  sessionStartMs: number;
  sessionEndMs: number;
  durationMs: number;
  byteLength: number;
  sha256: string; // 64-char lowercase hex computed upon chunk seal
  sealedAtUtc: string; // ISO-8601 UTC
  localFilePath?: string; // Client-local SQLite reference only
}

export type SyncState =
  | "RECORDING_LOCAL"
  | "SYNC_PENDING"
  | "UPLOADING"
  | "SYNCED_DURABLE"
  | "FAILED_RETRYABLE"
  | "CORRUPT_REJECTED";

/**
 * AC 1: Accepted upload and verified durable receipt are distinct.
 */
export interface AcceptedUploadReceipt {
  status: "ACCEPTED";
  sessionId: string;
  chunkIndex: number;
  byteLength: number;
  receivedSha256: string;
  receivedAtUtc: string;
  message: string;
}

export interface VerifiedDurableReceipt {
  status: "VERIFIED_DURABLE";
  sessionId: string;
  chunkIndex: number;
  storageKey: string;
  sha256Verified: true;
  sha256: string;
  byteLength: number;
  etag: string;
  verifiedAtUtc: string;
  isIdempotentReplay?: boolean; // AC 2: duplicate chunk index is idempotent
}

export type UploadReceipt = AcceptedUploadReceipt | VerifiedDurableReceipt;

/**
 * Manifest of chunks recorded locally for an entire MeetingSession.
 */
export interface SessionSyncManifest {
  sessionId: string;
  meetingId: string;
  captureSourceId: string;
  totalChunks: number;
  totalDurationMs: number;
  totalByteLength: number;
  overallSyncState: SyncState;
  chunks: RecordingChunk[];
  createdAtUtc: string;
}

export interface CorruptChunkError {
  error: "CORRUPT_CHUNK_REJECTED";
  sessionId: string;
  chunkIndex: number;
  expectedSha256: string;
  actualSha256: string;
  rejectedAtUtc: string;
  message: string;
}
