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

This Epic and all its Stories inherit the repository-wide [Multi-Agent Development Workflow](../DEVELOPMENT-WORKFLOW.md) and `AGENTS.md`; these are the canonical pre-flight, dependency, test, integration and handoff rules. Do not duplicate or override them here.

For Carlos's local BMAD Dev work, use [CARLOS-LOOP-SCOPE.md](../CARLOS-LOOP-SCOPE.md) only as the Core/Trust/Backend scope guide. Use one normal Story branch per ticket and merge validated work into local `dev` without fetch, push or PR unless Carlos asks. This does not waive DoR, dependency or POC gates, authorize Flutter/React work, or publish to `origin`. Do not run `bmad-loop`; other team delivery remains governed by the canonical PR workflow.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
