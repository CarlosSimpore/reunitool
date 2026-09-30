---
type: epic
title: "Versioned governance Rule Packs"
parent: delivery-reunitool-mvp
covers: [DEL-10]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Versioned governance Rule Packs

## Description

Defines immutable RulePackVersions in a declarative sandbox, evaluates a version against a frozen Meeting Record snapshot, and preserves the resulting RuleEvaluation. `OHADA_BOARD` is versioned seed data, never product-wide hard-coded behavior or autonomous legal advice.

## Outcome

A sandboxed evaluator records immutable versioned results.

## Requirements

- RP-01 (DEL-10, FR-503, INV-07): RulePack/RulePackVersion schemas are immutable, tenant-scoped, declarative and rejected if they contain unsupported operators or executable code.
- RP-02 (DEL-10, FR-503): A pure evaluator consumes attendance, representation/proxy, quorum, votes, bureau and expected-signature inputs and persists an immutable, reproducible RuleEvaluation snapshot.
- RP-03 (DEL-10, FR-503): `OHADA_BOARD@v1.0` is installed as tested seed/versioned migration data covering the approved Articles 454/458/459 rules, without claiming universal legal compliance.
- RP-04 (DEL-10, INV-06): Authorized administrators can validate and activate a version with actionable errors; historical meetings remain bound to their original pack/version and result.

## Done when

1. Golden Meeting Record fixtures reproduce the same RuleEvaluation for a given pack/evaluator version and cover quorum boundaries, attendance movements, proxy inputs, vote results and expected signatures.
2. Invalid DSL/operator, missing source fact, pack upgrade, duplicate evaluation, cross-tenant pack and unauthorized activation fail safely without arbitrary code execution or historical mutation.
3. `OHADA_BOARD` can be replaced by another seed pack through data/configuration only; old meetings and evaluations remain readable against their exact logical versions.
4. Schema, sandbox, golden, migration/version, RLS/capability, audit and immutable-snapshot tests pass; n8n never evaluates or owns Rule Pack state.

## Boundaries

Included: RulePack/RulePackVersion, declarative validation, pure evaluator, immutable RuleEvaluation, source-fact input contract, OHADA seed and admin validation/activation. Excluded: hard-coded OHADA branches, arbitrary JS/Python/eval, legal certification, source attendance/vote editing, document rendering, and PO decision on whether proxy-limit breaches block or warn.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-10
- PRD — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-503, UJ-01, UJ-11, section 6
- UX — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-W02, SCR-W05, SCR-W07 and sections 11, 13
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 14, 25, 29 ADR-05 and open decision 31.3

## Entry dependencies and linked decisions

- Entry dependencies: 10.1 follows contracts/capabilities; 10.2 needs attendance/representation; OHADA seed follows evaluator validation.
- UX surfaces: SCR-W02, SCR-W05 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-05 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
