import { parseDatabaseUrl } from '../config.js';
import { createMigrationRunner } from './runner.js';

async function main() {
  let runner: ReturnType<typeof createMigrationRunner> | undefined;
  try {
    const databaseUrl = parseDatabaseUrl(process.env);
    runner = createMigrationRunner(databaseUrl);
    const direction = process.argv[2];
    if (direction !== 'up' && direction !== 'down') {
      console.error('Usage: db:migrate [up|down]');
      process.exitCode = 2;
      return;
    }
    const result = direction === 'up' ? await runner.up() : await runner.down();
    if (result.error) throw result.error;
    const changed = result.results?.map(({ migrationName, direction: migrationDirection }) =>
      `${migrationName}:${migrationDirection}`) ?? [];
    console.log(changed.length ? `Migrations applied: ${changed.join(', ')}` : 'No pending migrations.');
  } catch {
    console.error('Migration command failed. Verify provider availability and migration state; connection details are suppressed.');
    process.exitCode = 1;
  } finally {
    await runner?.close();
  }
}

await main();
