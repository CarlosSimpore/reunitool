if (!process.env.REUNITOOL_TEST_DATABASE_URL?.trim()) {
  console.error('api:check requires REUNITOOL_TEST_DATABASE_URL for PostgreSQL RLS integration tests. Set a disposable loopback test target in .env.');
  process.exitCode = 1;
}
