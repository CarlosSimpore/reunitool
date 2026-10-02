import Fastify, { type FastifyInstance } from 'fastify';

export interface DependencyProbes {
  postgres(): Promise<void>;
  redis(): Promise<void>;
  objectStorage(): Promise<void>;
}

export function createHealthApp(probes: DependencyProbes): FastifyInstance {
  const app = Fastify({ logger: false });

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
    return reply.code(ready ? 200 : 503).send({
      status: ready ? 'ready' : 'not_ready',
      dependencies,
    });
  });

  return app;
}
