---
type: epic
title: "Lifecycle notifications"
parent: delivery-reunitool-mvp
covers: [DEL-14]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Lifecycle notifications

## Description

Emits deduplicated, privacy-filtered notification intents from committed lifecycle events and delivers the MVP set through in-app and direct adapters; n8n remains an optional P2 outward connector.

## Outcome

Authorized lifecycle notifications remain peripheral to business state.

## Requirements

- NT-01 (DEL-14): Authorized lifecycle notifications remain peripheral to business state.

## Done when

1. Invitation, action assignment, approval request, processing completion, and document publication each emit one authorized intent after the business transaction commits.
2. In-app and email/push adapters retry idempotently without leaking confidential meeting content or cross-tenant recipients.
3. Provider or n8n outage never blocks recording, reconciliation, approval, or authoritative state changes.
4. Replay, preference, redaction, recipient, and dead-letter checks pass.

## Boundaries

Includes notification intents, recipient resolution, in-app inbox, email, appropriate push, preferences, retries, and replay. Excludes marketing campaigns, chat, provider-specific workflow ownership, and any authoritative n8n state.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-14
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, lifecycle notification outcomes adjacent to FR-101, FR-601, and FR-701
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, section 19 and ADR-06

## Entry dependencies and linked decisions

- Entry dependencies: 14.1 follows committed lifecycle events and recipient access; delivery never gates authoritative state.
- UX surfaces: SCR-W01, SCR-M04, SCR-W05 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-06 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
