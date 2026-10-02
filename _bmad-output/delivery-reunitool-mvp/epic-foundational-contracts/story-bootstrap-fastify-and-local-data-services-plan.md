---
title: 'Bootstrap Fastify and local data services'
type: 'chore'
ticket: '11'
created: '2026-10-02'
status: built
baseline_revision: '647cf9c4f16ab4998079b695f519c0ead903e75e'
route: 'full'
route_source: 'manual'
review: 'thorough'
review_source: 'manual'
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md'
warnings:
  - 'The exact MinIO image tag RELEASE.2025-04-22T22-12-26Z could not be pulled from Docker Hub (access denied) or Quay (manifest absent); no replacement version was made. Full object-storage readiness remains blocked.'
deferred: []
integration_method: local-merge-no-push
integration_commit: e5fff22a5f2f774500a4230280ba8eafb199456e
---

<intent-contract>

## Intent

**Problem:** The workspace has no runnable API/worker or local persistence/broker/object-store substrate, so backend stories cannot start consistently.

**Approach:** Add a minimal Fastify API and worker runtime, validated external configuration, local-only PostgreSQL/Redis/MinIO services, and a reversible Kysely migration path. Health checks expose dependency readiness without adding domain endpoints or treating health as tenant-authorized business access.

## Boundaries & Constraints

**Always:** Keep the modular-monolith/worker boundary; use Node 24, Fastify 5.12.1, Kysely 0.29.3, PostgreSQL 18, Redis 8 and additive/reversible migrations. Never print configuration values. Keep n8n peripheral and optional. This local Story branch is based on the local Story 1.1 commit because remote fetch/push is explicitly deferred by Carlos; it is not a claim that either Story is integrated into `dev`.

**Never:** Add domain endpoints/tables, production credentials, permissive DB defaults, public exposure, tenant-unsafe query helpers, deployment automation or an n8n runtime dependency. Do not claim local provider availability without an executed check.

</intent-contract>

## Code Map

- `apps/api/` — Fastify API shell, worker shell, config validation, database/broker connections and migrations.
- `compose.yaml` — loopback-only local PostgreSQL/Redis/MinIO services with required externally supplied secrets.
- `.env.example`, root workspace scripts and READMEs — safe local setup and runnable verification.
- `packages/contracts/` — existing package; this Story consumes but does not redefine domain contracts.

## Tasks & Acceptance

- [x] Add a Node 24 / TypeScript API workspace using the approved Fastify/Kysely versions and PostgreSQL/Redis clients.
- [x] Implement fail-fast environment parsing; no value-bearing config is logged; readiness fails closed if required providers are unavailable.
- [x] Add API and worker entry points with liveness/readiness probes and graceful shutdown; no business/domain/job handlers.
- [x] Define loopback-bound PostgreSQL 18, Redis 8 and MinIO local services; require user-provided credentials and keep n8n optional/outside core startup.
- [x] Implement Kysely migration discovery/up/down with explicit reversible migration files and a disposable-schema rehearsal command.
- [x] Add automated tests for configuration errors, secret redaction, readiness failures, and clean workspace startup; provide a separate disposable PostgreSQL migration rehearsal.
- [x] Document local commands, provider health, migration usage and recovery/cleanup steps.

## Verification

- `npm test`
- `npm run verify:workspace`
- `npm run check:env -- --sample`
- `npm run api:check`
- `npm run services:config`
- `npm run db:migration:smoke` (requires local PostgreSQL only when explicitly invoked)
- `git diff --check`

**Executed:** `npm run api:check` PASS; `npm test` PASS (4 suites, 0 failures); `npm run verify:workspace` PASS on Node 24.11.0; `npm run check:env -- --sample` PASS; `npm run services:config` PASS; `git diff --check` PASS; PostgreSQL 18.2 and Redis 8.0.2 pulled and became healthy under rootless Docker; disposable Kysely migration `up/down` smoke PASS.

**Not executed / blocked:** MinIO `RELEASE.2025-04-22T22-12-26Z` cannot be pulled from the configured Docker Hub repository (`pull access denied`) and the same exact tag has no manifest at `quay.io/minio/minio`. No image/version substitution was made. Full API/worker readiness across all three providers is therefore not verified. The rootless Docker daemon is active; Postgres and Redis alone are healthy.

## Dependency Decision

- `after = [1.1]`: Story 1.1 was merged into local `dev` at `fd91342`; no remote fetch was performed by request. This Story's code was locally merged into `dev` at `e5fff22` after test and Postgres/Redis smoke evidence. The missing MinIO image remains an acceptance limitation, not a silently satisfied provider dependency.
- POC gate: none for this local-provider foundation Story.
- Story 1.2 is not required by this ticket and is intentionally not included in this branch base.

## Implementation Notes

Implemented API/worker shells under `apps/api`, strict secret-safe config parsing, loopback-only pinned local provider services in `compose.yaml`, Kysely `FileMigrationProvider` up/down commands, a temporary-schema migration rehearsal, `/health/live` and `/health/ready`, workspace scripts and setup docs. No domain endpoints, table migrations, authentication, or worker job handlers were added.

The accepted architecture lists BullMQ `6.5.1`, but npm registry resolution returned `ETARGET` for `bullmq@6.5.1`. This Story avoids silently substituting another version and therefore leaves BullMQ job handling for an explicit engineering/architecture decision before a queue-consuming Story. Redis itself is present and health-checked.

The Story is integrated into Carlos's local `dev` at `e5fff22`; no fetch or push was performed. Its status remains `built`, not `done`, because the exact MinIO image is unavailable and the complete three-provider readiness acceptance is unverified. The architecture-pinned Fastify/Kysely versions remain unchanged. BullMQ 6.5.1 also remains pending an explicit dependency availability/architecture decision; no substitute was installed.
