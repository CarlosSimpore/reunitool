import assert from 'node:assert/strict';
import test from 'node:test';
import { createHealthApp } from '../dist/health.js';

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
  const app = createHealthApp({
    async postgres() { return undefined; },
    async redis() { return undefined; },
    async objectStorage() { return undefined; },
  });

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
