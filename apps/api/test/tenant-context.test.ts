import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import test from 'node:test';
import { Kysely, PostgresDialect, sql } from 'kysely';
import { Pool } from 'pg';
import { parseTenantId, TenantContextError, withTenantTransaction } from '../dist/tenancy/tenant-context.js';

const databaseUrl = process.env.REUNITOOL_TEST_DATABASE_URL;

function assertSafeTenantTestDatabaseUrl(connectionString: string): void {
  const url = new URL(connectionString);
  assert.ok(['127.0.0.1', 'localhost', '::1'].includes(url.hostname), 'tenant RLS test is restricted to loopback databases');
  assert.equal(url.searchParams.size, 0, 'tenant RLS test database URL must not contain connection overrides');
  assert.equal(url.pathname.replace(/^\//u, ''), 'reunitool', 'tenant RLS test only runs against the local reunitool database');
}

test('tenant IDs must be UUIDs before any transaction starts', async () => {
  assert.equal(parseTenantId('4cb1b98d-5220-4f3e-aafd-25c6b1e0c22e'), '4cb1b98d-5220-4f3e-aafd-25c6b1e0c22e');
  assert.throws(() => parseTenantId(''), TenantContextError);
  assert.throws(() => parseTenantId('tenant-a'), TenantContextError);
  assert.throws(() => parseTenantId(null), TenantContextError);
});

test('tenant RLS test refuses connection-string overrides', () => {
  assert.throws(
    () => assertSafeTenantTestDatabaseUrl('postgres://test:test@127.0.0.1:5432/reunitool?host=203.0.113.99'),
    /connection overrides/u,
  );
});

test('transaction-local tenant context enforces RLS and does not leak through the pool', {
  skip: !databaseUrl && 'Set REUNITOOL_TEST_DATABASE_URL to a disposable local Reunitool database.',
  timeout: 20_000,
}, async () => {
  assert.ok(databaseUrl);
  assertSafeTenantTestDatabaseUrl(databaseUrl);

  const pool = new Pool({ connectionString: databaseUrl, max: 1 });
  const db = new Kysely<Record<string, never>>({ dialect: new PostgresDialect({ pool }) });
  const schema = `tenant_test_${randomUUID().replaceAll('-', '')}`;
  const role = `tenant_test_${randomUUID().replaceAll('-', '')}`;
  const relation = sql.raw(`"${schema}"."records"`);
  const tenantA = parseTenantId(randomUUID());
  const tenantB = parseTenantId(randomUUID());

  try {
    await sql.raw(`CREATE ROLE "${role}" NOLOGIN NOBYPASSRLS`).execute(db);
    await sql.raw(`CREATE SCHEMA "${schema}"`).execute(db);
    await sql.raw(`CREATE TABLE "${schema}"."records" (tenant_id uuid NOT NULL, value text NOT NULL)`).execute(db);
    await sql.raw(`ALTER TABLE "${schema}"."records" ENABLE ROW LEVEL SECURITY`).execute(db);
    await sql.raw(`ALTER TABLE "${schema}"."records" FORCE ROW LEVEL SECURITY`).execute(db);
    await sql.raw(`CREATE POLICY tenant_isolation ON "${schema}"."records" USING (tenant_id = NULLIF(current_setting('app.current_tenant_id', true), '')::uuid) WITH CHECK (tenant_id = NULLIF(current_setting('app.current_tenant_id', true), '')::uuid)`).execute(db);
    await sql.raw(`GRANT USAGE ON SCHEMA "${schema}" TO "${role}"`).execute(db);
    await sql.raw(`GRANT SELECT, INSERT ON "${schema}"."records" TO "${role}"`).execute(db);

    for (const [tenantId, value] of [[tenantA, 'tenant-a-only'], [tenantB, 'tenant-b-only']] as const) {
      await withTenantTransaction(db, tenantId, async (transaction) => {
        await sql.raw(`SET LOCAL ROLE "${role}"`).execute(transaction);
        await sql`INSERT INTO ${relation} (tenant_id, value) VALUES (${tenantId}, ${value})`.execute(transaction);
      });
    }

    const visibleToA = await withTenantTransaction(db, tenantA, async (transaction) => {
      await sql.raw(`SET LOCAL ROLE "${role}"`).execute(transaction);
      return sql<{ value: string }>`SELECT value FROM ${relation} ORDER BY value`.execute(transaction);
    });
    assert.deepEqual(visibleToA.rows.map(({ value }) => value), ['tenant-a-only']);

    const visibleWithoutContext = await db.transaction().execute(async (transaction) => {
      await sql.raw(`SET LOCAL ROLE "${role}"`).execute(transaction);
      return sql<{ count: string }>`SELECT count(*)::text AS count FROM ${relation}`.execute(transaction);
    });
    assert.equal(visibleWithoutContext.rows[0]?.count, '0');

    const afterTenantTransaction = await pool.query<{ current: string | null }>(
      "SELECT NULLIF(current_setting('app.current_tenant_id', true), '') AS current",
    );
    assert.equal(afterTenantTransaction.rows[0]?.current, null);
  } finally {
    await sql.raw(`DROP SCHEMA IF EXISTS "${schema}" CASCADE`).execute(db).catch(() => undefined);
    await sql.raw(`DROP ROLE IF EXISTS "${role}"`).execute(db).catch(() => undefined);
    await db.destroy();
  }
});
