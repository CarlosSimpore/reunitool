import { promises as fs } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { Kysely, PostgresDialect } from 'kysely';
import { FileMigrationProvider, Migrator } from 'kysely/migration';
import { Pool } from 'pg';

export function createMigrationRunner(databaseUrl: string) {
  const pool = new Pool({ connectionString: databaseUrl, max: 2 });
  const db = new Kysely<Record<string, never>>({ dialect: new PostgresDialect({ pool }) });
  const migrator = new Migrator({
    db,
    provider: new FileMigrationProvider({
      fs,
      path,
      migrationFolder: fileURLToPath(new URL('./migrations/', import.meta.url)),
    }),
  });
  return {
    async up() {
      return migrator.migrateToLatest();
    },
    async down() {
      return migrator.migrateDown();
    },
    async close() {
      await db.destroy();
    },
  };
}
