import Fastify, { type FastifyInstance } from 'fastify';
import { randomUUID } from 'node:crypto';
import type { Writable } from 'node:stream';
import { createRequestMetrics } from './observability/metrics.js';

export interface DependencyProbes {
  postgres(): Promise<void>;
  redis(): Promise<void>;
  objectStorage(): Promise<void>;
}

const CORRELATION_ID_PATTERN = /^[a-zA-Z0-9._:-]{1,128}$/u;
const LOG_REDACTIONS = [
  'req.headers.authorization',
  'req.headers.cookie',
  'req.headers.x-api-key',
  'req.url',
  'headers.authorization',
  'headers.cookie',
  'headers.x-api-key',
  'authorization',
  'cookie',
  'x-api-key',
  'password',
  'token',
  'apiKey',
  'accessKeyId',
  'secretAccessKey',
  'S3_ACCESS_KEY_ID',
  'databaseUrl',
  'DATABASE_URL',
  'database_url',
  'connectionString',
  'S3_SECRET_ACCESS_KEY',
  's3SecretAccessKey',
  'signedUrl',
  'mediaUrl',
  'mediaContent',
  'media_content',
  'req.body',
];

export interface HealthAppOptions {
  logStream?: Writable;
}

export function createHealthApp(
  probes: DependencyProbes,
  options: HealthAppOptions = {},
): FastifyInstance {
  const metrics = createRequestMetrics();
  const logger = {
    level: 'info',
    redact: { paths: LOG_REDACTIONS, censor: '[REDACTED]' },
    ...(options.logStream ? { stream: options.logStream } : {}),
  };
  const app = Fastify({
    logger,
    genReqId(request) {
      const candidate = request.headers['x-correlation-id'];
      return typeof candidate === 'string' && CORRELATION_ID_PATTERN.test(candidate)
        ? candidate
        : randomUUID();
    },
  });

  app.addHook('onRequest', async (request, reply) => {
    reply.header('x-correlation-id', request.id);
  });
  app.addHook('onResponse', async (request, reply) => {
    metrics.record(request.method, reply.statusCode, reply.elapsedTime);
  });

  app.get('/health/live', async () => ({ status: 'live' }));
  app.get('/health/ready', async (_request, reply) => {
    const checks = await Promise.all(Object.entries(probes).map(async ([name, probe]) => {
      try {
        await probe();
        return [name, 'ready'] as const;
      } catch {
        return [name, 'unavailable'] as const;
      }
    }));
    const dependencies = Object.fromEntries(checks);
    const ready = checks.every(([, status]) => status === 'ready');
    metrics.recordReadiness(Object.fromEntries(checks.map(([name, status]) => [name, status === 'ready'])));
    return reply.code(ready ? 200 : 503).send({
      status: ready ? 'ready' : 'not_ready',
      dependencies,
    });
  });

  app.get('/metrics', async (_request, reply) => {
    return reply
      .type('text/plain; version=0.0.4; charset=utf-8')
      .send(metrics.render());
  });

  return app;
}
