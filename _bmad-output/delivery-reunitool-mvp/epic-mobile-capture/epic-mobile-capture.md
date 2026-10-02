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

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
