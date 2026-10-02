import assert from 'node:assert/strict';
import test from 'node:test';
import { ConfigurationError, parseApiConfig, parseDatabaseUrl } from '../dist/config.js';

const validEnvironment = {
  DATABASE_URL: 'postgresql://local-user:local-only-secret@127.0.0.1:5432/reunitool',
  REDIS_URL: 'redis://127.0.0.1:6379',
  S3_ENDPOINT: 'http://127.0.0.1:9000',
  S3_BUCKET: 'reunitool-local',
  S3_ACCESS_KEY_ID: 'local-access-key',
  S3_SECRET_ACCESS_KEY: 'local-only-secret',
};

test('API configuration accepts local provider URLs and loopback defaults', () => {
  const config = parseApiConfig(validEnvironment);

  assert.equal(config.databaseUrl, validEnvironment.DATABASE_URL);
  assert.equal(config.redisUrl, validEnvironment.REDIS_URL);
  assert.equal(config.s3Endpoint.href, validEnvironment.S3_ENDPOINT + '/');
  assert.equal(config.s3Bucket, validEnvironment.S3_BUCKET);
  assert.equal(config.host, '127.0.0.1');
  assert.equal(config.port, 4100);
  assert.equal(config.workerPort, 4101);
});

test('missing configuration reports key names and never supplied secret values', () => {
  assert.throws(() => parseApiConfig({
    DATABASE_URL: 'postgresql://some-private-secret@localhost/db',
  }), (error: unknown) => {
    assert.ok(error instanceof ConfigurationError);
    assert.deepEqual(error.missingKeys, [
      'REDIS_URL', 'S3_ENDPOINT', 'S3_BUCKET', 'S3_ACCESS_KEY_ID', 'S3_SECRET_ACCESS_KEY',
    ]);
    assert.equal(error.message.includes('some-private-secret'), false);
    return true;
  });
});

test('invalid URLs, buckets and ports fail with names only', () => {
  assert.throws(() => parseApiConfig({
    ...validEnvironment,
    DATABASE_URL: 'http://postgres-secret.invalid',
    REDIS_URL: 'https://redis-secret.invalid',
    S3_ENDPOINT: 'file:///secret/path',
    S3_BUCKET: 'Invalid Bucket',
    API_PORT: '70000',
  }), (error: unknown) => {
    assert.ok(error instanceof ConfigurationError);
    assert.deepEqual(error.invalidKeys, ['DATABASE_URL', 'REDIS_URL', 'S3_ENDPOINT', 'S3_BUCKET', 'API_PORT']);
    assert.equal(error.message.includes('secret'), false);
    return true;
  });
});

test('migration configuration requires only a valid PostgreSQL URL', () => {
  assert.equal(parseDatabaseUrl({ DATABASE_URL: validEnvironment.DATABASE_URL }), validEnvironment.DATABASE_URL);
  assert.throws(() => parseDatabaseUrl({ DATABASE_URL: 'redis://private-secret' }), (error: unknown) => {
    assert.ok(error instanceof ConfigurationError);
    assert.deepEqual(error.invalidKeys, ['DATABASE_URL']);
    assert.equal(error.message.includes('private-secret'), false);
    return true;
  });
});
