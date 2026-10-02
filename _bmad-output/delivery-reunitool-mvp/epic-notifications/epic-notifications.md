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

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
