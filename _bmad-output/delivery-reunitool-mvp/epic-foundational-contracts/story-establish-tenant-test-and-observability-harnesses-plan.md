---
title: 'Establish tenant, test, and observability harnesses'
type: 'feature'
ticket: '4'
created: '2026-10-02'
status: built
baseline_revision: 'bd41e44375043007f4fdad8c3dbd1149ce6364cb'
route: 'direct-agent-dev'
route_source: 'user-directed'
review: 'recommended'
review_source: 'user-directed local implementation'
context:
  - '{project-root}/AGENTS.md'
  - '{project-root}/_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md'
  - '{project-root}/_bmad-output/delivery-reunitool-mvp/epic-foundational-contracts/epic-foundational-contracts.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md'
warnings:
  - 'Story 1.11 is locally integrated but not DONE: exact MinIO image tag is unavailable. The Product Owner approved this Story to use PostgreSQL/Redis plus test-only fake queue seams; it must not claim MinIO or BullMQ runtime readiness.'
deferred: []
---

<intent-contract>

## Intent

**Problem:** Backend stories need a repeatable, fail-closed way to bind each PostgreSQL transaction to an authenticated tenant, detect cross-tenant leakage, and correlate API/test-worker activity without logging secrets.

**Approach:** Add a transaction-scoped tenant-context helper, isolated disposable-schema RLS test utilities, safe correlation-ID propagation, structured-log redaction, a fake queue for tests, and low-cardinality baseline metrics.

## Boundaries & Constraints

**Always:** Use PostgreSQL RLS and `app.current_tenant_id`; scope context to one transaction with `set_config(..., true)`; require UUID tenant IDs; fail closed with missing context; keep correlation IDs opaque and safe; keep logs free of credentials, signed URLs and media content; use fakes only in tests.

**Never:** Add business tables, production domain endpoints, authorization policy decisions, an audit ledger, a production queue implementation, BullMQ dependency substitution, object-storage substitution, or any MinIO image/version change. Do not treat a test fake as provider readiness.

## Dependency decision

- `1.2` shared contracts are locally merged into `dev` at `61a7cef6cf424ee47f40cbb05081931b49e1ac78`; no fetch or push was performed.
- `1.11` API/provider foundation is locally merged at `e5fff22a5f2f774500a4230280ba8eafb199456e`. PostgreSQL 18.2 and Redis 8.0.2 are healthy and Kysely migration up/down passed. The exact pinned MinIO image tag cannot be pulled from tested registries, so 1.11 remains `built`, not `done`.
- The Product Owner explicitly approved this bounded Story to use live PostgreSQL/Redis and an in-memory fake queue for tests only. No object-storage or BullMQ readiness is claimed; no changes are made to their versions or Compose references.

</intent-contract>

## Code Map

- `apps/api/src/tenancy/` — validated tenant context and transaction-scoped Kysely helper.
- `apps/api/test/` and `apps/api/test-support/` — disposable-schema RLS tests and test-only fake queue.
- `apps/api/src/observability/` — correlation ID, safe Fastify logger policy, bounded metrics.
- `apps/api/src/health.ts` and `apps/api/src/api.ts` — health and API request correlation integration only.

## Tasks & Acceptance

- [x] Bind each business/test callback to an explicit valid tenant UUID inside one database transaction; missing/invalid context cannot execute queries.
- [x] Provide isolated, disposable tenant fixtures and an actual PostgreSQL RLS regression proving tenant A cannot read tenant B and no-context reads return no rows.
- [x] Propagate a validated or generated correlation ID from HTTP request into response headers, structured logs and a test fake job/worker callback.
- [x] Redact authorization/cookie headers, connection credentials, signed object URLs and media content from application logs.
- [x] Provide deterministic fake-queue helpers and low-cardinality request/readiness metrics without adding a production queue dependency.
- [x] Document local/test usage and explicitly distinguish real PostgreSQL/Redis checks from test-only fakes.

## Verification

- `npm test` — PASS (5 test files, 0 failures; unit path).
- `REUNITOOL_TEST_DATABASE_URL=<loopback reunitool URL> npm run api:check` — PASS (strict TypeScript build; 12 tests, 0 failures, including actual PostgreSQL RLS integration).
- PostgreSQL integration — PASS: tenant A cannot read tenant B; absent context returns no rows; transaction-local context does not leak through the pool.
- Correlation test — PASS: same ID in request, response, structured log, fake job and fake worker completion.
- Secret sentinel tests — PASS: credentials, signed URL and media URL sentinels absent from serialized logs.
- `npm run verify:workspace` — PASS.
- `npm run check:env -- --sample` — PASS.
- `npm run services:config` — PASS (Compose syntax/pins validated; MinIO image is not pulled or claimed available).
- `npm run db:migration:smoke` — PASS on PostgreSQL 18.2 (no Story migration added).
- `git diff --check` — PASS.

## Migration / Contract / Security Impact

- No production DB migration and no shared domain contract change.
- Uses PostgreSQL transaction-local session context; tests create and drop a uniquely named disposable schema.
- Tenant authorization remains derived from server-authenticated context. Test fixtures do not authorize real users.
- Review recommended for RLS helper and log-redaction policy; no mutation audit table is introduced by this infrastructure ticket.

## Known Limitations

- Live queue-provider/worker integration remains blocked on the architecture-pinned BullMQ package resolving; the fake queue proves the test propagation seam only.
- MinIO is not available under the exact current image reference, and this Story does not claim object-store health.
- If the local PostgreSQL/Redis services stop, integration evidence must be rerun before acceptance.

## Integration

Source branch: `story/1.4-establish-tenant-test-observability-harnesses`, implementation commit `9670633`, based on local `dev` commit `bd41e44375043007f4fdad8c3dbd1149ce6364cb`. Integrated by local merge into `dev` at `19555ef974e2e32ec97955d107435056b7b0d4ac` (`integration_method: local-merge-no-push`). No fetch or push was performed. Ticket state is `built`, not `done`; review/acceptance remains available before a final accepted status.

## Code Review

### 2026-10-02

**Code review complete.** 0 `decision-needed`, 7 `patch`, 1 `defer`, 6 rejected.

- [x] [Review][Patch] Reject connection-string query overrides before opening the RLS test pool [apps/api/test/tenant-context.test.ts:22]
  Evidence: `pg-connection-string` accepts `?host=203.0.113.99` over the loopback hostname checked by `new URL()`, so the test can connect to a non-loopback server. Sources: `edge-case-hunter`.
- [x] [Review][Patch] Document the PostgreSQL CREATEROLE/superuser prerequisite for the RLS integration test [apps/api/README.md:27]
  Evidence: the test creates and drops a cluster role, which requires elevated PostgreSQL privileges not stated in the setup instructions. Source: `blind-hunter`.
- [x] [Review][Patch] Cover common secret and media field names in structured-log redaction [apps/api/src/health.ts:13]
  Evidence: direct structured logs containing `headers.x-api-key`, `DATABASE_URL`, or `mediaContent` serialize those values because the redaction paths do not cover them. Sources: `blind-hunter+edge-case-hunter`.
- [x] [Review][Patch] Make the PostgreSQL RLS integration gate explicit in routine verification [package.json:17]
  Evidence: `api:check` can pass with `REUNITOOL_TEST_DATABASE_URL` unset, skipping the only integration assertion of transaction-local tenant binding and cross-tenant isolation. Source: `verification-gap`.
- [x] [Review][Patch] Assert request duration sum/count output in the metrics test [apps/api/test/health.test.ts:108]
  Evidence: the test checks totals and readiness but would still pass if both duration metrics disappeared. Source: `verification-gap`.
- [ ] [Review][Patch] Add a repeatable local MinIO image/version/health smoke check [compose.yaml:33]
  Evidence: the current image build, pinned executable version, and Compose health are recorded as a manual run; normal tests and `services:config` do not exercise them. Source: `verification-gap`.
- [ ] [Review][Patch] Document maintenance review for the pinned Alpine base digest [docker/minio/Dockerfile:1]
  Evidence: rebuilding keeps this digest fixed and will not pick up Alpine security updates; current documentation notes MinIO’s archived status but not base-image refresh review. Source: `blind-hunter`.
- [x] [Review][Defer] Clarify fetch/rebase instructions for Carlos’s local-only path [_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md:56] — deferred: the correction edits the canonical development-workflow spec.
  Evidence: the local mode says not to fetch unless asked, while later unqualified instructions still say to fetch/integrate `dev` and permit rebasing onto `origin/dev`. Sources: `blind-hunter`.

### Rejected

- `false` (`blind-hunter`) — “Tests before PR” is not a gap for Carlos’s local path: Story tests precede integration in the workflow, and local merges explicitly require CI/tests.
- `false` (`blind-hunter`) — The workflow does specify migration/contract compatibility checks in its dependency protocol and migration/shared-contract section.
- `false` (`blind-hunter`) — The RLS test creates a random schema and role and only inserts into that temporary schema; it does not drop or overwrite existing application data in a valuable `reunitool` database.
- `false` (`blind-hunter`) — Unbounded method cardinality is not demonstrated: a raw `UNLISTED1` request receives HTTP 400 before it is recorded in metrics.
- `false` (`edge-case-hunter`) — Same cardinality claim: an unsupported method returns 400 before Fastify’s response hook records it; this is separately retained from the blind-hunter verdict.
- `false` (`intent-alignment`) — The production-enforcement reading is excluded by the Story’s explicit boundaries; this Story implements the specified reusable helper and test-only harness, not business handlers.
