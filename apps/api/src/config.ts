export interface ApiConfig {
  databaseUrl: string;
  redisUrl: string;
  s3Endpoint: URL;
  s3Bucket: string;
  s3AccessKeyId: string;
  s3SecretAccessKey: string;
  host: string;
  port: number;
  workerPort: number;
}

export class ConfigurationError extends Error {
  constructor(readonly missingKeys: readonly string[], readonly invalidKeys: readonly string[] = []) {
    const details = [
      missingKeys.length ? `Missing required keys: ${missingKeys.join(', ')}` : '',
      invalidKeys.length ? `Invalid values for keys: ${invalidKeys.join(', ')}` : '',
    ].filter(Boolean);
    super(details.join('. '));
    this.name = 'ConfigurationError';
  }
}

function requireUrl(value: string, key: string, protocols: readonly string[]): URL {
  try {
    const parsed = new URL(value);
    if (!protocols.includes(parsed.protocol)) throw new Error('unsupported protocol');
    return parsed;
  } catch {
    throw new ConfigurationError([], [key]);
  }
}

export function parseDatabaseUrl(env: NodeJS.ProcessEnv): string {
  const value = env.DATABASE_URL?.trim();
  if (!value) throw new ConfigurationError(['DATABASE_URL']);
  requireUrl(value, 'DATABASE_URL', ['postgres:', 'postgresql:']);
  return value;
}

export function parseApiConfig(env: NodeJS.ProcessEnv): ApiConfig {
  const required = [
    'DATABASE_URL',
    'REDIS_URL',
    'S3_ENDPOINT',
    'S3_BUCKET',
    'S3_ACCESS_KEY_ID',
    'S3_SECRET_ACCESS_KEY',
  ] as const;
  const missing = required.filter((key) => !env[key]?.trim());
  if (missing.length) throw new ConfigurationError(missing);

  const databaseUrl = env.DATABASE_URL!.trim();
  const redisUrl = env.REDIS_URL!.trim();
  const endpointValue = env.S3_ENDPOINT!.trim();
  const bucket = env.S3_BUCKET!.trim();
  const invalid: string[] = [];

  try {
    requireUrl(databaseUrl, 'DATABASE_URL', ['postgres:', 'postgresql:']);
  } catch {
    invalid.push('DATABASE_URL');
  }
  try {
    requireUrl(redisUrl, 'REDIS_URL', ['redis:', 'rediss:']);
  } catch {
    invalid.push('REDIS_URL');
  }

  let s3Endpoint: URL;
  try {
    s3Endpoint = requireUrl(endpointValue, 'S3_ENDPOINT', ['http:', 'https:']);
  } catch {
    invalid.push('S3_ENDPOINT');
    s3Endpoint = new URL('http://127.0.0.1');
  }
  if (!/^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$/iu.test(bucket)) invalid.push('S3_BUCKET');
  const apiPort = Number(env.API_PORT ?? '4100');
  const workerPort = Number(env.WORKER_HEALTH_PORT ?? '4101');
  if (!Number.isInteger(apiPort) || apiPort < 1 || apiPort > 65535) invalid.push('API_PORT');
  if (!Number.isInteger(workerPort) || workerPort < 1 || workerPort > 65535) invalid.push('WORKER_HEALTH_PORT');
  if (invalid.length) throw new ConfigurationError([], [...new Set(invalid)]);

  return {
    databaseUrl,
    redisUrl,
    s3Endpoint,
    s3Bucket: bucket,
    s3AccessKeyId: env.S3_ACCESS_KEY_ID!.trim(),
    s3SecretAccessKey: env.S3_SECRET_ACCESS_KEY!.trim(),
    host: env.API_HOST?.trim() || '127.0.0.1',
    port: apiPort,
    workerPort,
  };
}
