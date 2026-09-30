---
type: epic
title: "Media ingestion and integrity"
parent: delivery-reunitool-mvp
covers: [DEL-05]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Media ingestion and integrity

## Description

Accepts mobile and imported sources through a checksum-bound, tenant-scoped ingestion protocol, starting with a fake receipt for the Walking Skeleton and replacing it with signed durable upload verification.

## Outcome

Mobile and imported sources become verified MediaAssets.

## Requirements

- MI-01 (DEL-05): Mobile and imported sources become verified MediaAssets.

## Done when

1. The Walking Skeleton attaches a fake CaptureSource and receives a contract-conformant fake durable receipt without S3.
2. Real uploads are tenant-scoped, resumable, checksum-verified, idempotent, and distinguish accepted bytes from durable completion.
3. Audio, video, and transcript-only imports expose explicit corrupt, unsupported, quarantined, retry, and ready states.
4. Storage-key isolation, signed-URL expiry, migration, and integration suites pass.

## Boundaries

Includes CaptureSource/MediaAsset metadata, fake and real upload receipts, signed URLs, checksums, ingestion state, imports, quarantine, and retry. Excludes mobile recording, ASR, long-term retention policy, and n8n-owned storage state.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-05
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-204
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 10-11 and 16

## Entry dependencies and linked decisions

- Entry dependencies: 1.2/1.3 enable fake source metadata; verified upload begins after 1.4; import and mobile are independent producers.
- UX surfaces: SCR-M02, SCR-W02 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-01, ADR-02, ADR-08 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
