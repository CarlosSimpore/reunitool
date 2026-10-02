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

## Code Review

### 2026-10-02

**Code review complete.** 0 `decision-needed`, 8 `patch`, 1 `defer`, 2 rejected.

- [x] [Review][Patch] Make the path Meeting ID authoritative — remove `meetingId` from the request body; carry the path ID into the server command and include it in the idempotency scope/fingerprint so a key cannot replay against a different meeting [packages/contracts/src/meeting.ts:66]
- [x] [Review][Patch] Align v1 unknown-field policy — tolerate and ignore additive unknown fields on response/read objects (aggregate, organization, meeting, session, capture source) while keeping client request bodies strict and rejecting authority fields; align schemas, TypeScript/Dart decoders, README and tests [packages/contracts/README.md:27]
- [x] [Review][Patch] Preserve MeetingSession v1 compatibility — keep `updatedAt` optional in v1 and require it only in a new contract version, preserving the prior schema's immutable meaning [packages/contracts/schemas/meeting_session.schema.json:15]
- [x] [Review][Patch] Aggregate schema references do not resolve against their declared `$id`; the test checks filesystem filenames rather than validating the references [packages/contracts/schemas/meeting_aggregate.schema.json:3]
- [x] [Review][Patch] TypeScript and Dart date-time parsers accept date-only values despite the `date-time` schema format [packages/contracts/src/meeting.ts:132]
- [x] [Review][Patch] CreateMeetingRequest schema accepts whitespace-only titles that the TypeScript parser rejects [packages/contracts/schemas/create_meeting_request.schema.json:10]
- [x] [Review][Patch] Dart aggregate decoding substitutes defaults when required session/source values are present as null [apps/mobile/lib/core/models/contracts/meeting_contract.dart:219]
- [x] [Review][Patch] UUIDv7 tests do not reject a syntactically valid UUIDv4 regression in either language [packages/contracts/test/meeting_contracts.test.mjs:52]
- [x] [Review][Defer] Aggregate JSON Schema does not enforce tenant and ownership equality [packages/contracts/schemas/meeting_aggregate.schema.json:8] — deferred: determine whether any consumer validates aggregates using only JSON Schema and bypasses the TypeScript/Dart semantic parsers, which currently enforce the relationships.

**Patch execution (2026-10-02)**

- Path-only meeting identity; idempotency scope now explicitly includes tenant, actor, operation and path meeting ID.
- Read/response contracts tolerate additive fields while request schemas remain strict; v1 `updatedAt` remains optional and decoders map absence to `createdAt` without mutating the input payload.
- JSON Schema refs now match registered `$id` values; request title and date-time validation are aligned across schemas and parsers; required null values fail closed; UUIDv4 regression tests added.
- `npm test` — PASS (5 tests); `flutter test --no-pub test/contracts/core_domain_contracts_test.dart` — PASS (9 tests); targeted `flutter analyze --no-pub ...` — PASS; `git diff --check` — PASS.

**Rejected**

- Mixed JSON Schema dialect declarations — each schema declares its own `$schema`; mixed draft declarations alone do not demonstrate a validator failure.
- Missing API/Web runtime and authentication tests — this contract Story explicitly excludes API routes/auth middleware and tests contract adapters; the plan records those as known limitations, not as implemented runtime enforcement.

### 2026-10-02 — Review rerun of `47313e76515c79cae4d4c2ed2b1e5ad19f688c38`

**Code review complete.** 0 `decision-needed`, 3 `patch`, 2 `defer`, 1 rejected. The intent-alignment layer failed to start because its required prompt renderer could not fetch `jinja2` from PyPI; review may be incomplete.

- [x] [Review][Patch] Reject explicit nulls for optional Start Meeting Session request fields consistently — Dart treats present `null` values for `sourceType`, `clientSessionId`, and `startedAt` as omitted, while TypeScript and the request schema reject them; align the Dart decoder and add parity tests [apps/mobile/lib/core/models/contracts/meeting_contract.dart:431]
- [x] [Review][Patch] Ignore additive response fields consistently — the published policy says v1 consumers ignore unknown response fields, but TypeScript returns them (and the new test expects access) while Dart drops them; project only declared fields in the TypeScript decoder and align tests [packages/contracts/src/meeting.ts:307]
- [x] [Review][Patch] Pin invalid date-time boundaries in both parsers — add shared TypeScript and Flutter cases for impossible calendar dates and out-of-range time components so regressions in the new validators are detected [packages/contracts/test/meeting_contracts.test.mjs:40]
- [x] [Review][Defer] Validate CaptureSource metadata shape in the TypeScript aggregate parser [packages/contracts/src/meeting.ts:284] — deferred: this parser gap predates the reviewed commit; parser accepts non-object metadata despite the schema declaring an object.
- [x] [Review][Defer] Apply strict v1 validation in the standalone MeetingSession decoder [apps/mobile/lib/core/models/contracts/meeting_session.dart:178] — deferred: this permissive decoder predates the reviewed commit; direct callers can accept date-only timestamps and default required `sessionNumber` / `captureSources`, although aggregate parsing prevalidates those fields.

**Rejected**

- Add an executing JSON Schema validator to contract tests — the current tests do not validate aggregate instances through a JSON Schema engine, but the finding demonstrates no failing current schema or consumer; adding a validator dependency/harness is a low-value expansion for this patch review.

**Review patch execution (2026-10-02)**

- Dart Start Meeting Session parsing now rejects explicit nulls for all optional request fields, matching the TypeScript and schema policy.
- TypeScript MeetingAggregate parsing now constructs the declared v1 projection and drops additive unknown fields at aggregate, organization, meeting, session and capture-source levels, matching Flutter behavior.
- TypeScript and Flutter contract tests now reject impossible calendar dates, out-of-range hours, and out-of-range UTC offsets; request tests pin null rejection for each optional session-start field.
- `npm test` — PASS (5 suites); `flutter test --no-pub test/contracts/core_domain_contracts_test.dart` — PASS (8 tests); targeted `flutter analyze --no-pub ...` — PASS; `git diff --check` — PASS.

### 2026-10-02 — Review rerun of `c3d66b4`

**Code review complete.** 0 `decision-needed`, 1 `patch`, 2 `defer`, 0 rejected. All four review lenses reported; the intent auditor found the cross-language contract changes aligned with this Story's scope, and the verification-gap lens found no additional test gaps.

- [x] [Review][Patch] Consolidate duplicate Story 1.2 review headings in the deferred-work register [_bmad-output/implementation-artifacts/deferred-work.md:5]
- [x] [Review][Defer] Validate optional CaptureSource metadata as an object in both contract decoders [packages/contracts/src/meeting.ts:313] — deferred: this parser gap predates the reviewed commit and is already tracked; the rerun additionally confirms Flutter maps explicit null to an empty object.
- [x] [Review][Defer] Tighten the standalone Flutter MeetingSession JSON decoder [apps/mobile/lib/core/models/contracts/meeting_session.dart:178] — deferred: this permissive direct decoder predates the reviewed commit and is already tracked; the aggregate contract path prevalidates its required fields.

**Rejected**

- None.

**Review follow-up patch (2026-10-02)**

- Consolidated the duplicate Story 1.2/date heading in `deferred-work.md`; all recorded deferred entries remain under one heading.
- `git diff --check` — PASS.
