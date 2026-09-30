---
type: epic
title: "Identity organization and scoped permissions"
parent: delivery-reunitool-mvp
covers: [DEL-02]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Identity organization and scoped permissions

## Description

Establishes the tenant security boundary before business resources: organization bootstrap, membership invitations, capability presets, meeting-scoped guest access, and PostgreSQL RLS.

## Outcome

Users access only explicitly granted tenant and meeting resources.

## Requirements

- IOP-01 (DEL-02): Users access only explicitly granted tenant and meeting resources.

## Done when

1. An invited user joins exactly one intended organization and receives only explicit capabilities.
2. Every business table introduced by this epic is tenant-keyed and cross-tenant reads and writes fail closed under PostgreSQL RLS.
3. Meeting-scoped guest access expires or is revoked without granting organization-wide visibility.
4. Permission, migration, audit, replay, and negative isolation suites pass in CI.

## Boundaries

Includes tenant context, Organization, User, Membership, invitation lifecycle, role presets, capabilities, meeting grants, and RLS policy tests. Excludes SSO/SCIM, custom enterprise IAM, billing, and business-resource lifecycle behavior owned by other epics.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-02
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, section 6 and NFR-202
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 15-16 and ADR-02

## Entry dependencies and linked decisions

- Entry dependencies: 1.2/1.4 and audit 13.1 open bootstrap; 2.7 precedes RLS 2.2; resource stories depend on scoped capabilities.
- UX surfaces: SCR-W01, SCR-M01 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-02, ADR-07, ADR-11 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
