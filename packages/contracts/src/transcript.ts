/**
 * Shared transcript, segment, speaker cluster, and uncertainty contracts.
 * Reflects ARCHITECTURE-SPINE Section 8 (Timeline) & Section 12 (Speech & Diarization).
 */

import { TimeRange } from "./timeline.js";

export type SpeakerKind =
  | "IDENTIFIED_CLUSTER"
  | "UNKNOWN"             // AC 4: UNKNOWN remains legal
  | "OVERLAPPING_SPEECH"; // AC 4: OVERLAPPING_SPEECH remains legal

export type TranscriptSourceType =
  | "MICROPHONE_RECORDING"
  | "IMPORTED_AUDIO"
  | "IMPORTED_TRANSCRIPT_ONLY"; // AC 3: Text-only transcripts omit playable audio

export interface TranscriptWord {
  word: string;
  startMs: number;
  endMs: number;
  confidence: number;
}

export interface TranscriptSegment {
  id: string; // UUIDv7
  transcriptId: string;
  segmentIndex: number;
  timeRange: TimeRange;
  speakerKind: SpeakerKind;
  speakerClusterId?: string; // Optional if speakerKind is UNKNOWN or OVERLAPPING_SPEECH
  text: string;
  confidenceScore: number; // 0.0 to 1.0
  words?: TranscriptWord[];
}

export interface SpeakerCluster {
  id: string; // UUIDv7
  clusterLabel: string; // e.g. "Speaker A", "Locuteur 1"
  assignedParticipantId?: string; // Bound during human reconciliation (SCR-W03)
  isAnonymous: boolean;
  totalSpokenDurationMs: number;
}

export interface Transcript {
  id: string; // UUIDv7
  meetingId: string;
  sessionId: string;
  captureSourceId: string;
  sourceType: TranscriptSourceType;
  /**
   * AC 3: Text-only transcripts omit playable audio.
   * If hasAudio is false, mediaAssetId MUST be omitted or null.
   */
  hasAudio: boolean;
  mediaAssetId?: string | null;
  language: string; // BCP-47 (e.g. "fr-FR", "en-US")
  isLanguageUncertain?: boolean;
  segments: TranscriptSegment[];
  speakerClusters: SpeakerCluster[];
  createdAtUtc: string;
  updatedAtUtc: string;
}
