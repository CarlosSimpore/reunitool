---
type: epic
title: "Technical POC gates"
parent: delivery-reunitool-mvp
covers: [DEL-15]
after: []
risk: high
estimate: M
estimate_basis: entries
---

# Technical POC gates

## Description

Three time-boxed investigations measure the risks that can change supported mobile devices, document renderer choice, or AI extraction activation.

## Outcome

The team has reviewable evidence and an accept, rework, or stop decision before it commits to the corresponding production path.

## Requirements

- POC-01 (DEL-15): Measure mobile capture resilience, DOCX/PDF rendering, and structured AI extraction against the PRD's three named gates; record results, limitations, owner, sign-off, and affected story changes.

## Done when

1. POC-1 reports physical-device, network, interruption, crash, recovery, storage, battery, and segmentation results with a supported device policy.
2. POC-2 reports deterministic field fidelity, narratives, long tables, conditional sections, DOCX/PDF rendering and visual compatibility.
3. POC-3 reports precision, recall, false positives, false negatives, abstention, provenance and ambiguity on a documented evaluation set.
4. Carlos, Steve, and Jonas review all three reports; each gate records accept, rework, or stop and links production tickets.

## Boundaries

Investigations and decision records only. They do not implement production capture, renderer, or AI adapters. The fake Walking Skeleton does not wait for these gates.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-15
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, section 9.2
- research — _bmad-output/planning-artifacts/research/recon-reunitool-feasibility-2026-09-28/research.md, section 13
- ux — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, section 15
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, section 26

## Entry dependencies and linked decisions

- Entry dependencies: POC-1 needs 1.2/1.12; POC-2/3 need 1.16; each gates its production path.
- UX surfaces: SCR-M01–M03, SCR-W03–W04 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-03, ADR-04, ADR-08 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Steve leads POC-1, Jonas POC-2, Carlos or Jonas by expertise POC-3; all conclusions need collective review.
- Decision: 2026-09-29 — A failed gate cannot be waived by an optimistic story estimate. It triggers a scoped re-plan and explicit PO decision if MVP cost, security, or schedule changes.
