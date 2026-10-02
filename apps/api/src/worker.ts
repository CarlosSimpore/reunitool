import { parseApiConfig } from './config.js';
import { createHealthApp } from './health.js';
import { createDependencyProbes, createProviders } from './providers.js';

async function main() {
  let providers: ReturnType<typeof createProviders> | undefined;
  let app: ReturnType<typeof createHealthApp> | undefined;
  try {
    const config = parseApiConfig(process.env);
    providers = createProviders(config);
    app = createHealthApp(createDependencyProbes(config, providers));
    await app.listen({ host: config.host, port: config.workerPort });
    console.log(`Reunitool worker shell ready on ${config.host}:${config.workerPort}`);

    const shutdown = async () => {
      await app?.close();
      await providers?.close();
    };
    process.once('SIGINT', () => void shutdown().then(() => process.exit(0)));
    process.once('SIGTERM', () => void shutdown().then(() => process.exit(0)));
  } catch (error) {
    await app?.close().catch(() => undefined);
    await providers?.close().catch(() => undefined);
    if (error instanceof Error && error.name === 'ConfigurationError') {
      console.error(error.message);
    } else {
      console.error('Worker startup failed. Configuration and connection values are suppressed.');
    }
    process.exitCode = 1;
  }
}

await main();
