# @reunitool/contracts

Shared domain, media sync, timeline, and transcript contracts for Reunitool (MVP).

## Scope & Architectural References

* **Ticket**: 1.15 (*Publish media sync and transcript contracts*)
* **Architecture References**:
  * `ARCHITECTURE-SPINE.md` Section 8: Modèle de Timeline Unifiée & Evidence / Provenance (`session_time_ms`, `wall_clock_utc`, `TimelineGap`).
  * `ARCHITECTURE-SPINE.md` Section 9: Architecture Mobile Offline-First & Moteur de Capture Résilient (`RecordingChunk`, hash SHA-256 scellé, manifest SQLite).
  * `ARCHITECTURE-SPINE.md` Section 10-11: Stratégie de Synchronisation & Stockage Média (`MediaAsset`, `AcceptedUploadReceipt` vs `VerifiedDurableReceipt`, idempotence sur `(sessionId, chunkIndex)`).
  * `ARCHITECTURE-SPINE.md` Section 12: Pipeline de Traitement IA & Transcription (`Transcript`, `TranscriptSegment`, `SpeakerCluster`, gestion d'incertitude `UNKNOWN` et `OVERLAPPING_SPEECH`, mode Text-Only sans audio).

## Structure

* `src/timeline.ts` : Représentation temporelle, plages `TimeRange`, et interruptions `TimelineGap`.
* `src/media_sync.ts` : Modèles `MediaAsset`, `RecordingChunk`, `AcceptedUploadReceipt`, `VerifiedDurableReceipt`, `SessionSyncManifest`.
* `src/transcript.ts` : Modèles `Transcript`, `TranscriptSegment`, `SpeakerCluster`, incertitude locuteur et mode sans audio.
* `schemas/` : Schémas JSON conformes Draft 2020-12 pour validation inter-langages.
* `fixtures/golden/` : Fixtures officielles de référence utilisées par les suites de tests Flutter et Web/Backend.

## Acceptance Criteria Verified

1. **Accepted upload and verified durable receipt are distinct**: Validated by `accepted_upload_receipt.json` vs `verified_upload_receipt.json`.
2. **Duplicate chunk index is idempotent**: Validated by `duplicate_chunk_idempotent.json` returning `isIdempotentReplay: true` with stable durable receipt.
3. **Text-only transcripts omit playable audio**: Validated by `text_only_transcript_no_audio.json` (`hasAudio: false`, `mediaAssetId: null`).
4. **UNKNOWN and OVERLAPPING_SPEECH remain legal**: Validated by `uncertain_overlapping_speech_transcript.json`.
