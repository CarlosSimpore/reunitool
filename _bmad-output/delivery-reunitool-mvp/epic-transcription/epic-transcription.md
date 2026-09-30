---
type: epic
title: "Transcription and speaker clusters"
parent: delivery-reunitool-mvp
covers: [DEL-06]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Transcription and speaker clusters

## Description

Transforms an integrity-checked CaptureSource into a versioned, timestamped transcript through a replaceable ASR/diarization adapter. The slice preserves honest uncertainty (`SPEAKER_UNKNOWN`, `OVERLAPPING_SPEECH`, inaudible ranges), language metadata, retry history, and canonical session-time alignment.

## Outcome

Media yields timestamped transcripts with honest speaker uncertainty.

## Requirements

- TR-01 (DEL-06, FR-301): A transcript and every segment expose processing state, language, canonical `session_time_ms` bounds, source identity, and text suitable for evidence navigation.
- TR-02 (DEL-06, FR-301, EC-02, EC-07): Diarization produces non-nominative SpeakerClusters and preserves `SPEAKER_UNKNOWN`, `OVERLAPPING_SPEECH`, and inaudible intervals without invented attribution or text.
- TR-03 (DEL-06, NFR-302): The first ASR adapter runs asynchronously, reports progress/failure, and can retry without overwriting a prior run or transcript revision.
- TR-04 (DEL-06, INV-03): Transcript processing remains tenant-scoped, provider-neutral, and traceable to the exact CaptureSource/MediaAsset and adapter configuration.

## Done when

1. An authorized reviewer can process a valid MediaAsset and navigate every transcript segment by canonical time range, including an explicit transcript-only/no-audio degradation state.
2. Provider failure, partial output, duplicate delivery, retry, overlap, unknown speaker, and inaudible audio are represented without silent data loss or fabricated attribution.
3. Cross-tenant access, provider contract, timeline alignment, retry/idempotency, and processing-state tests pass; correlation IDs span API, queue, and worker.
4. ASR/diarization adapters write transcript-domain results only; n8n is not in the processing path and no transcript state becomes a confirmed Decision or Action.

## Boundaries

Included: transcript runs, segments, timestamps, language, anonymous speaker clusters, uncertainty states, progress, failure, and retry/supersession. Excluded: media upload/normalization (Epic 5), named-speaker reconciliation (Epic 8), decision/action extraction (Epic 7), voice biometrics, and conferencing bots.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-06
- PRD — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-301, EC-02, EC-07, EC-15, NFR-302
- UX — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-W03 and sections 8-9
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 8, 12, 20, 22, 24-25

## Entry dependencies and linked decisions

- Entry dependencies: 6.1 consumes fake 5.1; 6.2 needs real imported media 5.3; 6.3/6.4 consume versioned segments.
- UX surfaces: SCR-W03 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-01, ADR-08 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
