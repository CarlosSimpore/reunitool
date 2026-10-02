import { randomUUID } from 'node:crypto';
import { Kysely, PostgresDialect, sql } from 'kysely';
import { Migrator, type MigrationProvider } from 'kysely/migration';
import { Pool } from 'pg';
import { parseDatabaseUrl } from '../config.js';

async function main() {
  const databaseUrl = parseDatabaseUrl(process.env);
  const pool = new Pool({ connectionString: databaseUrl, max: 1 });
  const db = new Kysely<Record<string, never>>({ dialect: new PostgresDialect({ pool }) });
  const schema = `delivery_smoke_${randomUUID().replaceAll('-', '')}`;
  const provider: MigrationProvider = {
    async getMigrations() {
      return {
        disposable_probe: {
          async up(database) {
            await sql.raw(`CREATE TABLE "${schema}"."migration_probe" (id text PRIMARY KEY)`).execute(database);
            await sql.raw(`INSERT INTO "${schema}"."migration_probe" (id) VALUES ('up-ok')`).execute(database);
          },
          async down(database) {
            await sql.raw(`DROP TABLE IF EXISTS "${schema}"."migration_probe"`).execute(database);
          },
        },
      };
    },
  };

  try {
    await sql.raw(`CREATE SCHEMA "${schema}"`).execute(db);
    const migrator = new Migrator({
      db,
      provider,
      migrationTableSchema: schema,
    });
    const applied = await migrator.migrateToLatest();
    if (applied.error || !applied.results?.some((result) => result.status === 'Success')) {
      throw new Error('Migration up was not successful');
    }
    const row = await pool.query(`SELECT id FROM "${schema}"."migration_probe"`);
    if (row.rows[0]?.id !== 'up-ok') throw new Error('Migrated data was not visible');

    const reverted = await migrator.migrateDown();
    if (reverted.error || !reverted.results?.some((result) => result.status === 'Success')) {
      throw new Error('Migration down was not successful');
    }
    const table = await pool.query('SELECT to_regclass($1) AS name', [`${schema}.migration_probe`]);
    if (table.rows[0]?.name !== null) throw new Error('Rollback left the probe table behind');
    console.log('Disposable Kysely migration up/down passed.');
  } catch {
    console.error('Migration rehearsal failed; provider details are suppressed.');
    process.exitCode = 1;
  } finally {
    await sql.raw(`DROP SCHEMA IF EXISTS "${schema}" CASCADE`).execute(db).catch(() => undefined);
    await db.destroy();
  }
}

await main();
