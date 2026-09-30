---
type: epic
title: "Meeting governance and preparation"
parent: delivery-reunitool-mvp
covers: [DEL-03]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Meeting governance and preparation

## Description

Builds the governed Meeting shell in thin slices: draft metadata, session creation, participants/attendance/representation, two-level agenda, and minimal recurrence.

## Outcome

Users prepare and run the Meeting Record governance shell.

## Requirements

- MG-01 (DEL-03): Users prepare and run the Meeting Record governance shell.

## Done when

1. An authorized secretary creates and revises a tenant-isolated Meeting with participants and a two-level agenda.
2. Start Meeting Now creates an idempotent MeetingSession through the fake contract path; actual capture handoff passes only after POC-1 and the mobile capture slice.
3. Attendance, representation, roles, lifecycle transitions, and series linkage reject stale revisions and unauthorized actors with audit evidence.
4. Web SCR-W02 and Mobile SCR-M01 contract/E2E checks pass.

## Boundaries

Includes Meeting, MeetingSession governance, metadata, participants, attendance, representation, agenda, minimal series, and permissions. Excludes audio persistence, MediaAsset ingestion, transcription, calendaring sync, and advanced recurrence.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-03
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-101 through FR-104
- ux — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-M01 and SCR-W02
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 6-7 and 15-17

## Entry dependencies and linked decisions

- Entry dependencies: 2.2 enables protected Meeting writes; 3.2 uses fakes; 3.7 waits for POC-1 and 4.1.
- UX surfaces: SCR-W02, SCR-M01 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-01–ADR-03 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
