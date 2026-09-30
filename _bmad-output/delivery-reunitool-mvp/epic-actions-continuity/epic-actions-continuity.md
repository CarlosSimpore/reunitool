---
type: epic
title: "Actions and N to N plus 1 continuity"
parent: delivery-reunitool-mvp
covers: [DEL-12]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Actions and N to N plus 1 continuity

## Description

Turns a human-confirmed action candidate into a scoped meeting commitment, exposes authorized personal and meeting registers, and explicitly proposes still-open commitments during preparation of the next meeting in the same series.

## Outcome

Meeting commitments remain attributable and proposed to the next meeting.

## Requirements

- AC-01 (DEL-12, FR-701): A confirmed suggestion can create one ActionItem with description, evidence, meeting origin, optional owner/due date and initial `OPEN` state; AI cannot create it directly.
- AC-02 (DEL-12, FR-701, section 6): Authorized transitions support `OPEN`, `IN_PROGRESS`, `BLOCKED`, `DONE`, `CANCELLED`, owner-scoped updates and manager reassignment with audit.
- AC-03 (DEL-12, FR-701): `My Actions` Web/Mobile and the meeting action register expose only authorized commitments and navigable source evidence.
- AC-04 (DEL-12, FR-703): Meeting N+1 preparation proposes open/blocked actions from the previous meeting in the same series; a secretary explicitly selects insertions and nothing is injected silently.
- AC-05 (DEL-12, FR-702): A bounded plain-text progress note is P2 and does not introduce comments, threads, attachments, subtasks or dependencies.
- AC-06 (DEL-12, SCR-W06): Organization-wide consolidated reporting/export is P2, feature-flagged and not Pilot MVP READY until the PO resolves its scope.

## Done when

1. A secretary confirms an action suggestion, assigns/reassigns it, and the owner updates its allowed lifecycle while unauthorized users cannot read the evidence or mutate the commitment.
2. `My Actions` and meeting registers handle unassigned/no-due-date, cancelled, overdue, confidential and missing-media cases without inventing values or leaking source context.
3. Creating meeting N+1 produces a reviewable proposal from eligible N actions; explicit selection inserts agenda references, completed/cancelled items are not selected by default, and retries do not duplicate them.
4. Contract, transition, capability/RLS, confidentiality, audit, idempotency, N-to-N+1 and Web/Mobile E2E tests pass; n8n may notify but owns no action state.

## Boundaries

Included: ActionItem creation after human confirmation, simple lifecycle, assignment/due date, evidence, My Actions, meeting register and explicit N-to-N+1 proposal. Optional P2: bounded progress note and PO-gated organization reporting. Excluded: subtasks, dependencies, discussions, attachments, Gantt/Kanban, general project management, and silent agenda injection.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-12
- PRD — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-701-FR-703, EC-09-EC-11, section 6
- UX — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-M04, SCR-W02, SCR-W06 and sections 12-13
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 6, 8, 15-17 and open decision 31.1

## Entry dependencies and linked decisions

- Entry dependencies: 12.1 follows human confirmation 8.2; personal registers follow lifecycle rights; N-to-N+1 follows 3.5.
- UX surfaces: SCR-M04, SCR-W02, SCR-W06 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-02 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
- Decision: 2026-09-29 — P2 consolidated reporting is decision-gated and does not block Pilot MVP epic exit; it remains planned until PO scope is resolved.
