---
type: epic
title: "Deterministic document engine"
parent: delivery-reunitool-mvp
covers: [DEL-09]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Deterministic document engine

## Description

Projects a validated Meeting Record snapshot into a format-neutral document model, combines immutable deterministic bindings with supervised narrative blocks, and renders the two MVP templates to DOCX and PDF through the path selected by POC-2.

## Outcome

Facts and supervised narrative produce versioned DOCX and PDF.

## Requirements

- DE-01 (DEL-09, FR-502, INV-04): The projection contract separates deterministic facts from narrative blocks; no LLM path can rewrite attendance, quorum, votes, dates, bureau, decisions, or action owners.
- DE-02 (DEL-09, FR-501): Versioned templates support conditional sections and long tables and ship two MVP outputs: Relevé de décisions and formal Compte Rendu/PV.
- DE-03 (DEL-09, FR-501, POC Gate 2): The POC-selected renderers produce compatible DOCX and stable PDF from the same projection, including deterministic hash and failure diagnostics.
- DE-04 (DEL-09, FR-304): Human-supervised narrative blocks retain provenance and revision history and are injected only after deterministic projection.
- DE-05 (DEL-09, NFR-201): Projections, previews, templates and rendered artifacts are tenant/confidentiality scoped and stored through authorized object-storage access.

## Done when

1. Before POC-2, a contract-bound fake preview supports the walking skeleton without selecting a renderer; production DOCX/PDF tickets remain blocked on the accepted POC path.
2. Both MVP templates render fixtures with long attendance/action tables, absent optional sections, and supervised narrative while deterministic values exactly match the Meeting Record snapshot.
3. Invalid template, missing binding, renderer crash, incompatible output, retry, unauthorized preview and cross-tenant access fail explicitly without corrupting the projection or existing versions.
4. Contract, deterministic-field, template-version migration, golden structural/visual, office-compatibility, RLS/capability, object-storage and worker retry tests pass; publication remains Epic 11 and n8n owns no state.

## Boundaries

Included: projection schema, deterministic bindings, supervised narrative blocks, versioned templates, conditional sections, preview, DOCX/PDF rendering and golden artifacts. Excluded: source fact editing, RuleEvaluation (Epic 10), official approval/immutability (Epic 11), certified signature, arbitrary WYSIWYG alteration of deterministic fields, and renderer choice before POC-2.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-09
- PRD — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-304, FR-501-FR-502, POC Gate 2
- UX — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-W04 and sections 10, 13
- design — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/DESIGN.md, sections 3.2 and 8
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 13, 21-22, 25-26 and ADR-04

## Entry dependencies and linked decisions

- Entry dependencies: 9.1 consumes fake projection; 9.2 needs confirmed truth and RuleEvaluation; DOCX/PDF wait for POC-2.
- UX surfaces: SCR-W04 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-04 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
