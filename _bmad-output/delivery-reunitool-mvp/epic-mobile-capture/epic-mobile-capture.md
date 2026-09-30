---
type: epic
title: "Resilient mobile capture and sync"
parent: delivery-reunitool-mvp
covers: [DEL-04]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Resilient mobile capture and sync

## Description

Turns the accepted POC-1 support matrix into offline-first recording behavior with observable persistence, bounded crash loss, interruption gaps, resumable sync, and optional assisted markers.

## Outcome

Supported devices capture locally recover sealed media and sync idempotently.

## Requirements

- MC-01 (DEL-04): Supported devices capture locally recover sealed media and sync idempotently.

## Done when

1. Supported physical devices complete the accepted two-hour offline scenario with zero network-caused local audio loss and bounded crash loss.
2. Lock/background/interruption states never claim continuity that was not observed; gaps are persisted and surfaced.
3. Sealed chunks resume idempotently and local purge remains impossible before durable server verification.
4. SCR-M01/M02/M03 accessibility, recovery, storage, battery, permission, and device-matrix checks pass.

## Boundaries

Includes on-device recorder state, local manifest, segment sealing, recovery, sync state, upload handoff, storage/battery safeguards, and assisted markers behind a flag. Excludes server ingestion internals, ASR, conferencing bots, voice biometrics, and unsupported devices rejected by POC-1.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-04
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-201 through FR-205 and NFR-101 through NFR-103
- ux — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-M01 through SCR-M03
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 9-10 and ADR-03

## Entry dependencies and linked decisions

- Entry dependencies: 1.2/1.3 enable mock-backed work; POC-1 gates 4.1; 5.2 enables real upload sync.
- UX surfaces: SCR-M01–M03 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-03, ADR-10 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
