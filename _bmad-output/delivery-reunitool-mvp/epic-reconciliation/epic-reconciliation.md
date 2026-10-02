---
type: epic
title: "Human reconciliation and evidence"
parent: delivery-reunitool-mvp
covers: [DEL-08]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Human reconciliation and evidence

## Description

Provides the two-pane Web workstation where authorized humans inspect transcript/audio evidence, confirm, edit or reject AI suggestions, and safely correct speaker attribution. Confirmation is the only boundary that can create human-confirmed Decisions or Actions from an AISuggestion.

## Outcome

Authorized humans create audited Decisions and Actions from evidence.

## Requirements

- RC-01 (DEL-08, FR-401): SCR-W03 presents a sequential review queue whose truth labels distinguish AI, uncertain, human-confirmed, and discarded states without color alone.
- RC-02 (DEL-08, FR-401, FIT-01): `decision.confirm`/authorized commands confirm, edit, or reject one suggestion at a time and create audited human entities without an AI-side write path.
- RC-03 (DEL-08, FR-402, NFR-301): Transcript selection, evidence cards, and the audio player navigate bidirectionally by canonical time range, with a defined transcript-only degradation state.
- RC-04 (DEL-08, FR-403): Named-speaker reassignment supports preview, partial selection, confidence display, explicit apply, undo, and audit; UNKNOWN and overlap remain valid outcomes.
- RC-05 (DEL-08, INV-06): Tenant, meeting confidentiality, capability, optimistic-version conflict, and stale-suggestion checks protect every read and mutation.

## Done when

1. A secretary can review a mixed queue, hear/read its proof, confirm/edit/reject items, and observe audited human entities while a participant without `transcript.review` cannot access the workspace.
2. Speaker bulk correction cannot apply before preview, is partially selectable and undoable, and never forces UNKNOWN/overlap into a named person.
3. Missing media, transcript-only input, expired playback URL, stale revision, duplicate confirmation, inaccessible evidence, and cross-tenant requests have explicit recoverable states.
4. Contract, capability, RLS, audit, keyboard/accessibility, evidence-navigation performance, optimistic conflict, and end-to-end tests pass; n8n is absent from the truth transition.

## Boundaries

Included: review queue, truth-state presentation, confirm/edit/reject commands, EvidenceAnchor navigation, speaker correction preview/undo, conflicts, audit and accessibility. Excluded: transcript generation (Epic 6), extraction quality (Epic 7), document editing (Epic 9), blind bulk validation, voice biometrics, and participant-default access to DRAFT_AI.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-08
- PRD — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-401-FR-403, NFR-301, EC-01-EC-02, section 6
- UX — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-W03 and sections 8-9, 14-15
- design — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/DESIGN.md, sections 2.2, 7.1, 7.3-7.4, 8
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 8, 12, 15-17, 20-21 and FIT-01/FIT-02

## Entry dependencies and linked decisions

- Entry dependencies: 8.1 consumes contract fakes; 8.2 depends on audit 13.1; audio navigation waits for 5.2/6.2.
- UX surfaces: SCR-W03 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-02, ADR-04 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
