# @reunitool/contracts

Shared organization, tenant, meeting/session, media sync, timeline, and transcript contracts for Reunitool (MVP).

## Scope & Architectural References

* **Tickets**: 1.2 (*Publish shared domain and API contracts*), 1.15 (*Publish media sync and transcript contracts*)
* **Architecture References**:
  * `ARCHITECTURE-SPINE.md` Section 8: Modèle de Timeline Unifiée & Evidence / Provenance (`session_time_ms`, `wall_clock_utc`, `TimelineGap`).
  * `ARCHITECTURE-SPINE.md` Section 9: Architecture Mobile Offline-First & Moteur de Capture Résilient (`RecordingChunk`, hash SHA-256 scellé, manifest SQLite).
  * `ARCHITECTURE-SPINE.md` Section 10-11: Stratégie de Synchronisation & Stockage Média (`MediaAsset`, `AcceptedUploadReceipt` vs `VerifiedDurableReceipt`, idempotence sur `(sessionId, chunkIndex)`).
  * `ARCHITECTURE-SPINE.md` Section 12: Pipeline de Traitement IA & Transcription (`Transcript`, `TranscriptSegment`, `SpeakerCluster`, gestion d'incertitude `UNKNOWN` et `OVERLAPPING_SPEECH`, mode Text-Only sans audio).

## Structure

* `src/timeline.ts` : Représentation temporelle, plages `TimeRange`, et interruptions `TimelineGap`.
* `src/meeting.ts` : Organisation, Meeting versionné, contexte tenant authentifié, capabilities, requête Create Meeting, Problem Details et règles de clé d'idempotence.
* `src/media_sync.ts` : Modèles `MediaAsset`, `RecordingChunk`, `AcceptedUploadReceipt`, `VerifiedDurableReceipt`, `SessionSyncManifest`.
* `src/transcript.ts` : Modèles `Transcript`, `TranscriptSegment`, `SpeakerCluster`, incertitude locuteur et mode sans audio.
* `schemas/` : Schémas JSON inter-langages; les contrats core sont versionnés par identifiant `/v1`.
* `fixtures/golden/` : Fixtures officielles de référence utilisées par les suites de tests Flutter et Web/Backend.

## Core domain contract boundary

`CreateMeetingRequest` et `StartMeetingSessionRequest` ne transportent pas `tenantId` ou `organizationId`. Le serveur construit `AuthenticatedTenantContext` depuis l'identité et l'adhésion authentifiées; les capabilities du corps client ne sont jamais une autorité. `Idempotency-Key` est un en-tête UUIDv7 des opérations mutantes sensibles, distinct du corps métier. Dans la même portée tenant/acteur/opération, la répétition d'une clé avec le même contenu rejoue le résultat original; la réutilisation de la même clé avec un contenu différent est un conflit. La durée de conservation de ces clés relève de la configuration serveur, pas du contrat de données.

`MeetingAggregate.contractVersion` et les schémas `.../v1` fixent cette version majeure. Les champs optionnels additifs peuvent évoluer sans changer la version; changement de sémantique ou suppression de champ exige un schéma `/v2` et une migration des consumers avant retrait de v1. `MeetingAggregate` est une projection : un Meeting réfère à une organisation et plusieurs MeetingSessions; chaque session conserve sa propre liste de CaptureSources.

## Acceptance Criteria Verified

1. **Accepted upload and verified durable receipt are distinct**: Validated by `accepted_upload_receipt.json` vs `verified_upload_receipt.json`.
2. **Duplicate chunk index is idempotent**: Validated by `duplicate_chunk_idempotent.json` returning `isIdempotentReplay: true` with stable durable receipt.
3. **Text-only transcripts omit playable audio**: Validated by `text_only_transcript_no_audio.json` (`hasAudio: false`, `mediaAssetId: null`).
4. **UNKNOWN and OVERLAPPING_SPEECH remain legal**: Validated by `uncertain_overlapping_speech_transcript.json`.
