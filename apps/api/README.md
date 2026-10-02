# API and worker bootstrap

This package is a local engineering shell only. It exposes liveness/readiness and low-cardinality metrics, a transaction-scoped tenant-context helper, and a separate worker process connected to local persistence/broker providers; it has no business endpoints, tenant records, authentication, production job handlers, or domain migrations. Do not deploy it as a production service.

## Local start

1. Copy the root `.env.example` to `.env` and supply local-only values. Keep `.env` untracked. Set `DATABASE_URL`, `REDIS_URL`, `S3_ENDPOINT`, `S3_BUCKET`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, and `POSTGRES_DB`. n8n values are optional.
2. Ensure `DATABASE_URL` uses the same PostgreSQL user, password, database and host port configured for Compose. URL-encode reserved characters in URL credentials.
3. Validate and start local providers:

   ```sh
   npm run services:config
   npm run services:up
   ```

   Compose binds PostgreSQL, Redis and MinIO to loopback only and persists local data in named volumes. `npm run services:down` stops the containers but preserves those volumes. Do not expose this Compose stack on a network or reuse its credentials in production.

4. In separate terminals run `npm run api:dev` and `npm run worker:dev`. Both bind to loopback by default.
5. Check `http://127.0.0.1:4100/health/live`, `/health/ready`, and `http://127.0.0.1:4101/health/ready`. Readiness reports provider state labels only; it never returns connection strings or provider error messages.

Compose builds `reunitool/minio:RELEASE.2025-04-22T22-12-26Z` locally from the exact upstream release APK and verifies its per-architecture SHA-256 before installation. This is a Reunitool runtime wrapper, not an official MinIO container image; the MinIO source repository was archived in April 2026, so this pinned server version has no future upstream security maintenance. The first build needs access to GitHub release assets and Docker Hub's pinned Alpine base. The Alpine base is also pinned by digest: review Alpine security advisories and refresh that digest through a reviewed maintenance change, then rerun the MinIO smoke check; rebuilding alone will not pick up base-image updates.

Run `npm run services:minio:check` to build the wrapper, wait for the actual Compose health check, and verify the executable release and commit. It uses a unique temporary Compose project and removes only that project's temporary volume when finished; it requires Docker and network access on an uncached build.

## Tenant and observability test harnesses

Business queries must use `withTenantTransaction(db, authenticatedTenantId, callback)` from `src/tenancy/tenant-context.ts`. The helper accepts only UUIDs and sets `app.current_tenant_id` with transaction-local scope; callers must derive the tenant from authenticated server context, never directly from a request body. RLS policies must fail closed when the setting is absent.

The test-only RLS integration creates a random schema and non-privileged role, proves tenant isolation and missing-context behavior, then drops both. Set `REUNITOOL_TEST_DATABASE_URL` in local `.env` only to a disposable loopback Reunitool database and run `npm run api:check`. The test refuses non-loopback hosts, connection-string query overrides, or any database name other than `reunitool`. The configured database user must have `CREATEROLE` or `SUPERUSER` privilege for this integration test (the local Compose `POSTGRES_USER` has the required privilege). `api:check` fails closed if this test URL is missing; `npm test` remains the unit-test path and may skip PostgreSQL integration.

Fastify accepts a safe `x-correlation-id` or generates one, returns it in the response header and uses it as the structured request ID. `/metrics` exposes in-memory request totals/durations grouped only by method/status and the last readiness result for fixed dependencies; it deliberately does not label by tenant, URL, user or meeting. The fake queue lives under `test-support/` and is test-only; it does not stand in for BullMQ or prove worker-provider readiness. Logs redact request URLs, credentials, authorization/cookie values and signed/media URLs.

## Migrations

`npm run db:migrate` applies registered additive Kysely migrations; `npm run db:migrate:down` reverses the latest registered migration. Production/domain migrations are intentionally absent from this bootstrap Story. The runner's migration ledger is Kysely-owned and no tenant/business table is created here. BullMQ job handling is also deferred: npm currently rejects the architecture's `bullmq@6.5.1` pin as unpublished, so this Story does not substitute another major version.

`npm run db:migration:smoke` creates a uniquely named disposable schema, applies a temporary probe migration, verifies its row, rolls it back and drops the schema. It requires a reachable disposable PostgreSQL database configured by `DATABASE_URL`; never point it at production or valuable data.

## Verification

- `npm run api:check` requires `REUNITOOL_TEST_DATABASE_URL`, builds the API and runs configuration, health, correlation, redaction, metrics, and actual PostgreSQL RLS isolation tests. Start local providers first and use only the disposable loopback target described above.
- `npm run services:config` validates Compose syntax without resolving or printing local secret values.
- `npm run db:migration:smoke` rehearses migration up/down against disposable local data.

Failures identify configuration keys or a generic provider failure only. Investigate provider details locally without copying secrets into logs, issues, or commits.
