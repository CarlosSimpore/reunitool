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

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
