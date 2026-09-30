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

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
