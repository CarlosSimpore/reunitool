---
title: 'Bootstrap Fastify and local data services'
type: 'chore'
ticket: '11'
created: '2026-10-02'
status: done
baseline_revision: '177987a'
route: 'full'
route_source: 'manual'
review: 'thorough'
review_source: 'manual'
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md'
warnings:
  - 'The upstream MinIO repository was archived on 2026-04-25. Docker Hub has no manifest for the exact image tag. The local workaround builds a clearly named Reunitool wrapper from the exact upstream release APK, with SHA-256 verification; this is not the upstream container image and receives no upstream image-layer/security maintenance.'
deferred: []
integration_method: local-merge-no-push
integration_commit: 83da6a01bb4ac067f2b2e985e973ecbda9b58b63
---

<intent-contract>

## Intent

**Problem:** The workspace has no runnable API/worker or local persistence/broker/object-store substrate, so backend stories cannot start consistently.

**Approach:** Add a minimal Fastify API and worker runtime, validated external configuration, local-only PostgreSQL/Redis/MinIO services, and a reversible Kysely migration path. Health checks expose dependency readiness without adding domain endpoints or treating health as tenant-authorized business access.

## Boundaries & Constraints

**Always:** Keep the modular-monolith/worker boundary; use Node 24, Fastify 5.12.1, Kysely 0.29.3, PostgreSQL 18, Redis 8 and additive/reversible migrations. Never print configuration values. Keep n8n peripheral and optional. The MinIO executable must report exactly `RELEASE.2025-04-22T22-12-26Z` and upstream commit `0d7408fc9969caf07de6a8c3a84f9fbb10a6739e`; verify the release APK SHA-256 before installing it in the local wrapper. Do not call the wrapper an official MinIO image or publish it under the upstream image namespace.

**Never:** Add domain endpoints/tables, production credentials, permissive DB defaults, public exposure, tenant-unsafe query helpers, deployment automation or an n8n runtime dependency. Do not claim local provider availability without an executed check.

</intent-contract>

## Code Map

- `apps/api/` — Fastify API shell, worker shell, config validation, database/broker connections and migrations.
- `compose.yaml` — loopback-only local PostgreSQL/Redis/MinIO services with required externally supplied secrets; MinIO is built locally as `reunitool/minio:<exact upstream release>`.
- `docker/minio/Dockerfile` — reproducible wrapper around the exact upstream MinIO release package, with immutable base digest and per-architecture asset checksums.
- `.env.example`, root workspace scripts and READMEs — safe local setup and runnable verification.
- `packages/contracts/` — existing package; this Story consumes but does not redefine domain contracts.

## Tasks & Acceptance

- [x] Add a Node 24 / TypeScript API workspace using the approved Fastify/Kysely versions and PostgreSQL/Redis clients.
- [x] Implement fail-fast environment parsing; no value-bearing config is logged; readiness fails closed if required providers are unavailable.
- [x] Add API and worker entry points with liveness/readiness probes and graceful shutdown; no business/domain/job handlers.
- [x] Define loopback-bound PostgreSQL 18, Redis 8 and MinIO local services; require user-provided credentials and keep n8n optional/outside core startup.
- [x] Build a clearly named local MinIO wrapper from the exact upstream release package, verifying amd64 and arm64 SHA-256 values before installation without changing the MinIO release.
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
- `docker compose build minio`; inspect image version and health; verify the API and worker readiness endpoints.
- `git diff --check`

**Executed:** `docker compose build minio` PASS; the exact x86_64 and aarch64 release package hashes match the published GitHub release API digests; the x86_64 binary reports `RELEASE.2025-04-22T22-12-26Z`, commit `0d7408fc9969caf07de6a8c3a84f9fbb10a6739e`, Go 1.24.2; `npm run services:up` PASS; `docker compose ps` shows PostgreSQL 18.2, Redis 8.0.2 and MinIO healthy; MinIO runs as UID 10001; API and worker `/health/ready` both returned `ready` for PostgreSQL, Redis and objectStorage; `npm test`, `api:check` with the real loopback RLS database, workspace/env checks, Compose config and migration smoke PASS.

**Not executed:** arm64 image build/runtime was not run on this amd64 host, although the official arm64 package hash and architecture metadata were independently verified.

## Dependency Decision

- `after = [1.1]`: Story 1.1 is present in local `dev` at `fd91342`; no remote fetch was performed by request. This Story's initial code was locally merged into `dev` at `e5fff22`; exact-release local MinIO wrapper and full readiness are verified on this completion branch.
- POC gate: none for this local-provider foundation Story.
- Story 1.2 is not required by this ticket and is intentionally not included in this branch base.

## Implementation Notes

Implemented API/worker shells under `apps/api`, strict secret-safe config parsing, loopback-only pinned local provider services in `compose.yaml`, Kysely `FileMigrationProvider` up/down commands, a temporary-schema migration rehearsal, `/health/live` and `/health/ready`, workspace scripts and setup docs. No domain endpoints, table migrations, authentication, or worker job handlers were added.

The accepted architecture lists BullMQ `6.5.1`, but npm registry resolution returned `ETARGET` for `bullmq@6.5.1`. This Story avoids silently substituting another version and therefore leaves BullMQ job handling for an explicit engineering/architecture decision before a queue-consuming Story. Redis itself is present and health-checked.

The implementation follow-up commit `ce50bba` on `fix/1.11-pinned-minio-dev-image` was merged into local `dev` at `83da6a01bb4ac067f2b2e985e973ecbda9b58b63`. No fetch or push was performed. Docker Hub has no exact upstream image tag, but the local wrapper uses the exact upstream release executable whose published package digests were verified. The wrapper is not represented as an upstream container image. The upstream MinIO repository was archived on 2026-04-25; this is an ongoing support/security risk for any future production use and must be reviewed before Pilot. The architecture-pinned Fastify/Kysely/MinIO versions remain unchanged. BullMQ 6.5.1 remains outside this Story's acceptance criteria and no substitute was installed. Story 1.11 was marked `done` after the user-directed acceptance check and the required tests/integration passed.

## Code Review

### 2026-10-02 — Review corrections

- [x] Add `npm run services:minio:check`, a repeatable isolated Compose build/health/version smoke check for the pinned MinIO release and commit.
- [x] Document that the pinned Alpine digest requires a security-advisory review and an explicit reviewed refresh; a routine rebuild does not update it.
- `npm run services:minio:check` — PASS; Compose health became healthy and `minio --version` matched `RELEASE.2025-04-22T22-12-26Z` / `0d7408fc9969caf07de6a8c3a84f9fbb10a6739e`; temporary Compose resources were removed.
- `npm run services:config` — PASS.
- `git diff --check` — PASS.
