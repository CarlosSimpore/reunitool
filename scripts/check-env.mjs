import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const samplePath = fileURLToPath(new URL('../.env.example', import.meta.url));
export const REQUIRED_ENV_KEYS = Object.freeze([
  'DATABASE_URL',
  'REDIS_URL',
  'S3_ENDPOINT',
  'S3_BUCKET',
  'S3_ACCESS_KEY_ID',
  'S3_SECRET_ACCESS_KEY',
  'POSTGRES_USER',
  'POSTGRES_PASSWORD',
  'POSTGRES_DB',
]);
export const OPTIONAL_ENV_KEYS = Object.freeze(['N8N_WEBHOOK_URL', 'N8N_WEBHOOK_SECRET']);

export function formatEnvironmentError(missing, sample = false) {
  const remediation = sample
    ? 'Add each required key to .env.example; values are intentionally omitted.'
    : 'Set these keys in the environment before starting the owning service. Values are not displayed.';
  return [
    `Missing required environment keys: ${missing.join(', ')}`,
    remediation,
  ];
}

export function validateEnvExample(contents) {
  const declaredKeys = [];
  const malformedLines = [];
  const duplicateKeys = new Set();
  const nonEmptyKeys = new Set();
  const seen = new Set();

  contents.split(/\r?\n/u).forEach((rawLine, index) => {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) return;
    const assignment = /^([A-Z_][A-Z0-9_]*)=(.*)$/u.exec(line);
    if (!assignment) {
      malformedLines.push(index + 1);
      return;
    }

    const [, key, value] = assignment;
    declaredKeys.push(key);
    if (seen.has(key)) duplicateKeys.add(key);
    seen.add(key);
    if (value.trim()) nonEmptyKeys.add(key);
  });

  const keys = new Set(declaredKeys);
  const missingRequired = REQUIRED_ENV_KEYS.filter((key) => !keys.has(key));
  const missingOptional = OPTIONAL_ENV_KEYS.filter((key) => !keys.has(key));
  return {
    ok: missingRequired.length === 0 && missingOptional.length === 0 && malformedLines.length === 0
      && duplicateKeys.size === 0 && nonEmptyKeys.size === 0,
    missingRequired,
    missingOptional,
    malformedLines,
    duplicateKeys: [...duplicateKeys],
    nonEmptyKeys: [...nonEmptyKeys],
  };
}

export function formatSampleEnvironmentError(result) {
  const lines = [];
  if (result.missingRequired.length) lines.push(`Missing required keys from .env.example: ${result.missingRequired.join(', ')}`);
  if (result.missingOptional.length) lines.push(`Missing optional keys from .env.example: ${result.missingOptional.join(', ')}`);
  if (result.malformedLines.length) lines.push(`Malformed KEY=value assignment at line(s): ${result.malformedLines.join(', ')}`);
  if (result.duplicateKeys.length) lines.push(`Duplicate environment keys: ${result.duplicateKeys.join(', ')}`);
  if (result.nonEmptyKeys.length) lines.push(`Example values must be empty for: ${result.nonEmptyKeys.join(', ')}`);
  lines.push('Correct .env.example using inert, empty values; supplied values are never displayed.');
  return lines;
}

export async function checkEnvironment({ env = process.env, sample = false } = {}) {
  if (sample) {
    return validateEnvExample(await readFile(samplePath, 'utf8'));
  }

  const missing = REQUIRED_ENV_KEYS.filter((key) => !env[key]?.trim());
  return { ok: missing.length === 0, missing };
}

async function main(args) {
  const sample = args.includes('--sample');
  const result = await checkEnvironment({ sample });
  if (sample && !result.ok) {
    for (const line of formatSampleEnvironmentError(result)) console.error(line);
    process.exitCode = 1;
    return;
  }
  if (!sample && result.missing.length > 0) {
    for (const line of formatEnvironmentError(result.missing, sample)) console.error(line);
    process.exitCode = 1;
    return;
  }

  console.log(sample
    ? 'Environment sample lists all required keys; n8n remains optional.'
    : 'Required environment keys are present; n8n remains optional.');
}

if (process.argv[1] && fileURLToPath(import.meta.url) === resolve(process.argv[1])) {
  await main(process.argv.slice(2));
}
