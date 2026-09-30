---
type: epic
title: "Foundational contracts and engineering skeleton"
parent: delivery-reunitool-mvp
covers: [DEL-01]
after: []
assignee: ""
risk: high
estimate: L
estimate_basis: entries
---

# Foundational contracts and engineering skeleton

## Description

A short Milestone 0 establishes the monorepo shells, executable contracts, local infrastructure, test/CI baseline, fakes, and observability. The POC gates are tracked by epic-poc-gates and run in parallel.

## Outcome

Carlos, Steve, and Jonas can develop against the same versioned domain/API contracts from day one, run all surfaces locally, and replace mocks without changing consumers.

## Requirements

- FC-01 (DEL-01): Bootstrap Flutter, React/Vite, Fastify, workers, PostgreSQL 18, Redis 8, MinIO, Kysely migrations, config, lint, tests, and CI in one runnable workspace.
- FC-02 (DEL-01): Publish versioned contracts for tenant context, capabilities, Meeting, MeetingSession, CaptureSource, upload/sync, Transcript, AISuggestion, EvidenceAnchor, Decision, ActionItem, document projection, and RuleEvaluation.
- FC-03 (DEL-01): Provide generated clients or adapters, fixtures, fake repositories, and a mock server whose schemas are contract-tested.
- FC-04 (DEL-01): Establish correlation IDs, structured logs, health checks, migration rehearsal, and baseline observability.

## Done when

1. One documented command starts the three surfaces plus required local dependencies and CI validates all workspaces.
2. Mobile and Web render the same fake Meeting from published schemas without importing backend internals.
3. A fake asynchronous processing event crosses API, queue, and clients with one correlation ID.
4. The fake Walking Skeleton completes the end-to-end trust chain without production capture, AI, or document rendering.

## Boundaries

Shared kernel, contracts, dev/test substrate, and risk spikes only. No production meeting behavior, real capture implementation, real AI extraction, or final renderer.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-01
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 4, 5, 20, 23-29
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, section 9.2

## Entry dependencies and linked decisions

- Entry dependencies: J1 none; 1.2 precedes consumer fixtures; 1.8 waits for three shells; 1.9 waits for thin tracer entries.
- UX surfaces: SCR-M01, SCR-W01, SCR-W03–W05 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-01, ADR-02, ADR-07–ADR-12 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Contract publication and mock conformance are the first tracer bullet; no client waits for endpoint implementation.
- Decision: 2026-09-29 — The three investigations live in epic-poc-gates; their decisions gate production stories but not the foundation or fake Walking Skeleton.
