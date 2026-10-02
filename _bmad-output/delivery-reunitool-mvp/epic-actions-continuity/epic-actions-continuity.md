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

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
- Decision: 2026-09-29 — P2 consolidated reporting is decision-gated and does not block Pilot MVP epic exit; it remains planned until PO scope is resolved.
