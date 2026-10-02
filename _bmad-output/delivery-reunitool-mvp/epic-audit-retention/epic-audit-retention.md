---
type: epic
title: "Audit retention and data lifecycle"
parent: delivery-reunitool-mvp
covers: [DEL-13]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Audit retention and data lifecycle

## Description

Introduces append-only critical mutation audit in Iteration 1, then adds configurable retention, legal hold, verified local purge eligibility, and server purge jobs without delaying the tracer flow.

## Outcome

Critical history is append-only and retention safely ages eligible data.

## Requirements

- AR-01 (DEL-13): Critical history is append-only and retention safely ages eligible data.

## Done when

1. Critical mutators cannot ship until they emit an immutable tenant-scoped AuditEntry with actor, before/after, entity, and correlation data.
2. Audit rows reject update/delete and unauthorized audit.read access.
3. Retention and legal hold compute eligibility deterministically; local media purges only after durable server verification and server purge preserves required hashes/audit.
4. Dry-run, replay, recovery, and destructive-boundary tests pass on disposable data.

## Boundaries

Includes AuditEntry append-only enforcement, critical mutation instrumentation contract, policy/version evaluation, legal hold, local purge eligibility, and server purge jobs. Excludes analytics, SIEM implementation, arbitrary event sourcing, and deletion of immutable official history.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-13
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-602 and FR-801
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 17-18 and 24

## Entry dependencies and linked decisions

- Entry dependencies: 13.1 follows shared tenant contracts/harness and precedes critical mutators, including bootstrap; retention/purge follows verified receipts and policy choice.
- UX surfaces: SCR-M02, SCR-W05 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-02, ADR-04 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
