---
title: 'Publish shared domain and API contracts'
type: 'feature'
ticket: '2'
created: '2026-10-02'
status: 'built'
baseline_revision: '647cf9c4f16ab4998079b695f519c0ead903e75e'
route: 'direct-agent-dev'
route_source: 'user-directed'
review: 'self'
review_source: 'user-directed local implementation'
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md'
  - '{project-root}/_bmad-output/delivery-reunitool-mvp/epic-foundational-contracts/epic-foundational-contracts.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md'
warnings:
  - 'Integrated only into Carlos local dev; no fetch or push was performed. Human contract review remains recommended before team publication.'
deferred: []
integration_method: local-merge-no-push
integration_commit: 61a7cef6cf424ee47f40cbb05081931b49e1ac78
---

<intent-contract>

## Intent

Publish the smallest stable, versioned core vocabulary that lets Mobile, Web, and API implement tenant-scoped Meeting work independently without allowing a client-supplied tenant to become authorization authority.

## Boundaries & Constraints

**Always:** Keep Meeting (governance record), MeetingSession (temporal execution), and CaptureSource (one of N session inputs) distinct. Derive tenant and capabilities from authenticated server context. Keep idempotency in the UUIDv7 HTTP header. Preserve the existing MeetingSession/CaptureSource consumers.

**Never:** Add API endpoints, persistence, migrations, organization permissions, Meeting lifecycle behavior, agenda/participants, or client application features in this contract Story. Do not expand the current local session or merge/push a branch to a remote.

## Dependency decision

Ticket 1.1 was merged into Carlos's local `dev` as `fd91342` before this Story was integrated as `61a7cef`. The user explicitly requested local implementation without fetching or pushing. `origin/dev` is intentionally unchanged; the integration receipt is local only. Work is limited to shared schemas, types, parsers, and fixtures. A cross-stream contract review remains recommended before publication.

</intent-contract>

## Code Map

- `packages/contracts/src/meeting.ts` — version, capabilities, request/context/domain types and boundary parsers.
- `packages/contracts/schemas/` — Organization, Meeting, aggregate, authenticated context, client request, Problem Details and idempotency schemas.
- `packages/contracts/fixtures/golden/` — cross-language request, context, error, and Meeting→Session→CaptureSource fixtures.
- `apps/mobile/lib/core/models/contracts/meeting_contract.dart` — Dart decoding/encoding and aggregate invariants, without changing the app's existing presentation model.
- `packages/contracts/test/meeting_contracts.test.mjs` and `apps/mobile/test/contracts/core_domain_contracts_test.dart` — schema/boundary and round-trip regression tests.

## Tasks & Acceptance

- [x] Define the bounded capability vocabulary from ARCHITECTURE-SPINE §15.1.
- [x] Define versioned Organization, Meeting, and MeetingAggregate records while preserving the existing MeetingSession and N CaptureSources.
- [x] Define authenticated tenant context separately from client create/start request bodies; reject client-provided tenant authority.
- [x] Define RFC 7807 Problem Details, UUIDv7 Idempotency-Key validation, and replay/conflict semantics without implementing persistence or a retention period.
- [x] Round-trip shared golden fixtures in TypeScript and Dart; reject cross-tenant/session ownership mismatches.
- [x] Keep schemas dependency-free and allow request/response consumers to use the same fixture source.

## Verification

- `npm test` — PASS; TypeScript build plus workspace and Meeting contract tests.
- `npm run verify:workspace` — PASS under Node.js 24.11.0.
- `npm run check:env -- --sample` — PASS; n8n remains optional.
- `flutter analyze --no-pub lib/core/models/contracts/meeting_contract.dart test/contracts/core_domain_contracts_test.dart` — PASS; no issues.
- `flutter test test/contracts --no-pub` — PASS; all existing shared contract tests and new core-domain contract tests.
- JSON syntax checks for all eight versioned core schemas — PASS.
- `git diff --check` — PASS.

## Implementation Notes

The canonical request DTOs intentionally omit `tenantId`, `organizationId`, and body `idempotencyKey`. `AuthenticatedTenantContext` is server-derived. The additive Flutter DTO names use `...Contract` so they do not collide with the existing presentation `Meeting` model consumed by the mobile app.

## Known Limitations

- No HTTP route, auth middleware, idempotency store, database migration, or replay implementation is included.
- The v1 contract sets no idempotency retention duration; that is server configuration and must be decided before persistence behavior ships.
- The Story is merged into local `dev` as `61a7cef`; no remote fetch or push was performed. Human cross-stream contract review and user-managed publication remain outstanding.
