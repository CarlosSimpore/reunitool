import assert from 'node:assert/strict';
import { Writable } from 'node:stream';
import test from 'node:test';
import { createHealthApp } from '../dist/health.js';
import { FakeJobQueue } from '../test-support/fake-job-queue.ts';

const available = {
  async postgres() { return undefined; },
  async redis() { return undefined; },
  async objectStorage() { return undefined; },
};

test('liveness is independent of provider availability', async () => {
  const app = createHealthApp({
    async postgres() { throw new Error('provider-secret'); },
    async redis() { throw new Error('provider-secret'); },
    async objectStorage() { throw new Error('provider-secret'); },
  });

  try {
    const response = await app.inject({ method: 'GET', url: '/health/live' });
    assert.equal(response.statusCode, 200);
    assert.deepEqual(response.json(), { status: 'live' });
  } finally {
    await app.close();
  }
});

test('readiness reports unavailable labels and suppresses dependency errors', async () => {
  const app = createHealthApp({
    async postgres() { return undefined; },
    async redis() { throw new Error('password-in-connection-url'); },
    async objectStorage() { return undefined; },
  });

  try {
    const response = await app.inject({ method: 'GET', url: '/health/ready' });
    assert.equal(response.statusCode, 503);
    assert.deepEqual(response.json(), {
      status: 'not_ready',
      dependencies: { postgres: 'ready', redis: 'unavailable', objectStorage: 'ready' },
    });
    assert.equal(response.body.includes('password-in-connection-url'), false);
  } finally {
    await app.close();
  }
});

test('readiness is 200 only after every required local provider passes', async () => {
  const app = createHealthApp(available);

  try {
    const response = await app.inject({ method: 'GET', url: '/health/ready' });
    assert.equal(response.statusCode, 200);
    assert.deepEqual(response.json(), {
      status: 'ready',
      dependencies: { postgres: 'ready', redis: 'ready', objectStorage: 'ready' },
    });
  } finally {
    await app.close();
  }
});

test('request correlation ID is validated, returned, and propagated to a fake job', async () => {
  const logRecords: string[] = [];
  const app = createHealthApp(available, {
    logStream: new Writable({
      write(chunk, _encoding, callback) {
        logRecords.push(String(chunk));
        callback();
      },
    }),
  });
  const queue = new FakeJobQueue<{ kind: string }>();
  let workerCorrelationId: string | undefined;
  app.post('/test/fake-job', async (request) => {
    queue.add({ id: 'job-1', correlationId: request.id, data: { kind: 'probe' } });
    return { correlationId: request.id };
  });

  try {
    const response = await app.inject({
      method: 'POST',
      url: '/test/fake-job',
      headers: { 'x-correlation-id': 'request-42:abc' },
    });
    assert.equal(response.statusCode, 200);
    assert.equal(response.headers['x-correlation-id'], 'request-42:abc');
    assert.deepEqual(response.json(), { correlationId: 'request-42:abc' });
    await queue.processNext(async (job) => { workerCorrelationId = job.correlationId; });
    assert.equal(workerCorrelationId, 'request-42:abc');
    await new Promise<void>((resolve) => setImmediate(resolve));
    assert.ok(logRecords.join('').includes('request-42:abc'), 'structured request log carries the same correlation ID');

    const invalid = await app.inject({
      method: 'GET',
      url: '/health/live',
      headers: { 'x-correlation-id': 'bad\r\nforged' },
    });
    assert.equal(invalid.statusCode, 200);
    assert.notEqual(invalid.headers['x-correlation-id'], 'bad\r\nforged');
    assert.match(String(invalid.headers['x-correlation-id']), /^[0-9a-f-]{36}$/iu);
  } finally {
    await app.close();
  }
});

test('metrics are low-cardinality and expose method/status only', async () => {
  const app = createHealthApp(available);
  try {
    await app.inject({ method: 'GET', url: '/health/live?tenant=private-tenant' });
    await app.inject({ method: 'GET', url: '/health/ready' });
    const response = await app.inject({ method: 'GET', url: '/metrics' });
    assert.equal(response.statusCode, 200);
    assert.match(response.headers['content-type'] ?? '', /text\/plain/u);
    assert.match(response.body, /http_server_requests_total\{method="GET",status_code="200"\} 2/u);
    const durationSum = response.body.match(/http_server_request_duration_ms_sum\{method="GET",status_code="200"\} ([0-9.]+)/u);
    const durationCount = response.body.match(/http_server_request_duration_ms_count\{method="GET",status_code="200"\} ([0-9]+)/u);
    assert.ok(durationSum, 'request duration sum is exposed');
    assert.ok(Number(durationSum[1]) >= 0, 'request duration sum is a non-negative number');
    assert.equal(durationCount?.[1], '2', 'one duration is recorded per completed request');
    assert.match(response.body, /reunitool_dependency_ready\{dependency="postgres"\} 1/u);
    assert.equal(response.body.includes('private-tenant'), false);
    assert.equal(response.body.includes('/health/live'), false);
  } finally {
    await app.close();
  }
});

test('application logs redact credentials, signed URLs, and media URLs', async () => {
  const records: string[] = [];
  const stream = new Writable({
    write(chunk, _encoding, callback) {
      records.push(String(chunk));
      callback();
    },
  });
  const app = createHealthApp(available, { logStream: stream });
  app.log.info({
    password: 'password-sentinel',
    token: 'token-sentinel',
    apiKey: 'api-key-sentinel',
    accessKeyId: 'access-key-id-sentinel',
    secretAccessKey: 'secret-access-key-sentinel',
    databaseUrl: 'postgres://db-sentinel',
    mediaUrl: 'https://media.invalid/audio?sig=media-sentinel',
    s3SecretAccessKey: 's3-sentinel',
    headers: { 'x-api-key': 'api-header-sentinel' },
    DATABASE_URL: 'postgres://uppercase-db-sentinel',
    mediaContent: 'recording-content-sentinel',
    req: {
      url: '/audio?X-Amz-Signature=signed-sentinel',
      headers: { authorization: 'auth-sentinel', cookie: 'cookie-sentinel', 'x-api-key': 'request-api-sentinel' },
      body: { mediaContent: 'request-recording-sentinel' },
    },
  }, 'redaction-check');

  try {
    await app.close();
    const output = records.join('');
    for (const sentinel of [
      'password-sentinel', 'token-sentinel', 'api-key-sentinel', 'access-key-id-sentinel',
      'secret-access-key-sentinel', 'db-sentinel', 'media-sentinel',
      's3-sentinel', 'signed-sentinel', 'auth-sentinel', 'cookie-sentinel',
      'api-header-sentinel', 'uppercase-db-sentinel', 'recording-content-sentinel',
      'request-api-sentinel', 'request-recording-sentinel',
    ]) assert.equal(output.includes(sentinel), false, `${sentinel} leaked to logs`);
    assert.match(output, /\[REDACTED\]/u);
  } finally {
    await app.close();
  }
});
