import { Kysely, PostgresDialect } from 'kysely';
import { Redis } from 'ioredis';
import { Pool } from 'pg';
import type { ApiConfig } from './config.js';

export interface ReunitoolDatabase {}

export function createProviders(config: ApiConfig) {
  const pool = new Pool({ connectionString: config.databaseUrl, max: 10 });
  const db = new Kysely<ReunitoolDatabase>({ dialect: new PostgresDialect({ pool }) });
  const redis = new Redis(config.redisUrl, {
    maxRetriesPerRequest: null,
    enableReadyCheck: true,
  });
  return {
    pool,
    db,
    redis,
    async close() {
      await Promise.allSettled([
        redis.quit(),
        db.destroy(),
      ]);
    },
  };
}

export function createDependencyProbes(
  config: ApiConfig,
  providers: ReturnType<typeof createProviders>,
) {
  return {
    async postgres() {
      await providers.pool.query('SELECT 1');
    },
    async redis() {
      const pong = await providers.redis.ping();
      if (pong !== 'PONG') throw new Error('Redis probe failed');
    },
    async objectStorage() {
      const url = new URL('minio/health/ready', config.s3Endpoint.href.endsWith('/')
        ? config.s3Endpoint
        : `${config.s3Endpoint.href}/`);
      const response = await fetch(url, { signal: AbortSignal.timeout(1500) });
      if (!response.ok) throw new Error('Object storage probe failed');
    },
  };
}
