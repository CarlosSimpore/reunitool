---
type: epic
title: "Approval and official versioning"
parent: delivery-reunitool-mvp
covers: [DEL-11]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Approval and official versioning

## Description

Implements the authorized submission, executive review, correction-request and official publication workflow. Publication freezes an immutable DocumentVersion snapshot; later changes create explicit version/decision relations rather than overwriting history.

## Outcome

Submission and publication preserve immutable official history.

## Requirements

- AV-01 (DEL-11, FR-601): A secretary with `document.submit` can submit a rendered draft and a president with `document.approve` can approve/publish or request changes with a reason.
- AV-02 (DEL-11, FR-601, FIT-03): `OFFICIAL_PUBLISHED` freezes bytes, hash, deterministic snapshot, narrative revision, RuleEvaluation and actor/time; in-place update/delete is rejected.
- AV-03 (DEL-11, FR-601): Correction, amendment, supersession and revocation create new immutable history with explicit typed relations and no silent retroactive change.
- AV-04 (DEL-11, UJ-08): Expected external signature status is tracked separately as `Pending`, `Recorded`, `External`, or `Not applicable`; application approval never claims certified e-signature.
- AV-05 (DEL-11, FR-602): Every submit, request-changes, approve, publish and evolution command is capability/meeting scoped and append-only audited.

## Done when

1. The approval surface shows the exact projected document, RuleEvaluation warnings/failures, decisions/actions and expected-signature status before a president publishes.
2. Unauthorized role/capability, stale version, failed RuleEvaluation policy, missing artifact, duplicate approval, request changes, and cross-tenant access follow explicit states with auditable reasons.
3. Database/storage guards reject modification of an official version; correction/amend/supersede/revoke links preserve both old and new artifacts and hashes.
4. Capability, RLS, audit, immutable trigger/storage, optimistic concurrency, lifecycle E2E and migration tests pass; external delivery may use n8n only after core publication is committed.

## Boundaries

Included: submit, executive review, request changes, approve/publish, immutable official snapshots, evolution relations and external signature-status tracking. Excluded: certified e-signature/PKI, document rendering (Epic 9), Rule Pack computation (Epic 10), source Meeting Record edits and n8n-owned workflow state.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-11
- PRD — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-601-FR-602, EC-12, section 6.2
- UX — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-W05 and sections 9, 11, 13
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 13, 17, 21 and FIT-03

## Entry dependencies and linked decisions

- Entry dependencies: 11.1 uses fake 9.1; official publication waits for artifacts, RuleEvaluation and audited review transitions.
- UX surfaces: SCR-W05 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-04 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
