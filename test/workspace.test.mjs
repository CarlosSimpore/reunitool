import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { spawnSync } from 'node:child_process';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import {
  checkEnvironment,
  formatEnvironmentError,
  formatSampleEnvironmentError,
  REQUIRED_ENV_KEYS,
  validateEnvExample,
} from '../scripts/check-env.mjs';
import { containsIndependentDartPin } from '../scripts/workspace-pins.mjs';

test('workspace verifier checks default Node runtime and allows metadata-only verification', async (t) => {
  const pin = (await readFile(new URL('../.nvmrc', import.meta.url), 'utf8')).trim();
  const verifier = fileURLToPath(new URL('../scripts/verify-workspace.mjs', import.meta.url));
  const env = { PATH: process.env.PATH };
  const metadata = spawnSync(process.execPath, [verifier, '--metadata-only'], { encoding: 'utf8', env });
  if (metadata.error?.code === 'EPERM') {
    return t.skip('this runtime forbids child processes; CLI assertions run in an unrestricted test environment');
  }
  const metadataOutput = `${metadata.stdout}${metadata.stderr}`;
  assert.equal(metadata.status, 0, metadataOutput);
  assert.match(metadataOutput, /Workspace metadata verified/u);
  assert.match(metadataOutput, /Runtime version check skipped/u);

  const full = spawnSync(process.execPath, [verifier], { encoding: 'utf8', env });
  const fullOutput = `${full.stdout}${full.stderr}`;
  if (process.version === `v${pin}`) {
    assert.equal(full.status, 0, fullOutput);
    assert.match(fullOutput, new RegExp(`Node\\.js runtime matches ${pin}`));
  } else {
    assert.equal(full.status, 1, fullOutput);
    assert.match(fullOutput, new RegExp(`running Node\\.js ${process.version.slice(1)}; use ${pin}`));
  }
});

test('workspace verifier recognizes independent Dart pins in standard tool files', () => {
  assert.equal(containsIndependentDartPin('.tool-versions', 'nodejs 24.11.0\ndart 3.13.4\n'), true);
  assert.equal(containsIndependentDartPin('.tool-versions', '# dart 3.13.4\nnodejs 24.11.0\n'), false);
  assert.equal(containsIndependentDartPin('.mise.toml', '[tools]\ndart = "3.13.4"\n'), true);
  assert.equal(containsIndependentDartPin('mise.toml', '[tools]\nnode = "24.11.0"\n'), false);
});

test('all three surfaces are discoverable without claiming future apps run', async () => {
  const readme = await readFile(new URL('../README.md', import.meta.url), 'utf8');
  assert.match(readme, /apps\/api\//u);
  assert.match(readme, /apps\/web\//u);
  assert.match(readme, /apps\/mobile\//u);
  assert.match(readme, /apps\/web\/.*aucune commande de démarrage disponible/u);
});

test('environment diagnostics identify missing keys without exposing values', async () => {
  const sentinel = 'do-not-print-this-secret';
  const env = Object.fromEntries(REQUIRED_ENV_KEYS.map((key) => [key, 'configured']));
  env.DATABASE_URL = sentinel;
  env.REDIS_URL = '';
  const result = await checkEnvironment({ env });
  assert.deepEqual(result, { ok: false, missing: ['REDIS_URL'] });
  assert.ok(!JSON.stringify(result).includes(sentinel));

  const diagnostic = formatEnvironmentError(result.missing).join('\n');
  assert.match(diagnostic, /REDIS_URL/u);
  assert.ok(!diagnostic.includes(sentinel));
});

test('sample inventory passes while optional n8n remains unconfigured', async () => {
  assert.equal((await checkEnvironment({ sample: true })).ok, true);
});

test('sample inventory validates syntax, duplicates, empty values, and optional-key wording', () => {
  const requiredOnly = REQUIRED_ENV_KEYS.map((key) => `${key}=`).join('\n');
  const optionalMissing = validateEnvExample(requiredOnly);
  assert.deepEqual(optionalMissing.missingRequired, []);
  assert.deepEqual(optionalMissing.missingOptional, ['N8N_WEBHOOK_URL', 'N8N_WEBHOOK_SECRET']);
  const optionalMessage = formatSampleEnvironmentError(optionalMissing).join('\n');
  assert.match(optionalMessage, /Missing optional keys/u);
  assert.doesNotMatch(optionalMessage, /Missing required keys from \.env\.example: N8N_/u);

  const sentinel = 'never-echo-this-example-value';
  const invalid = validateEnvExample(`${requiredOnly}\nDATABASE_URL=duplicate\ninvalid line ${sentinel}\nS3_BUCKET=${sentinel}\n`);
  assert.deepEqual(invalid.malformedLines, [requiredOnly.split('\n').length + 2]);
  assert.deepEqual(invalid.duplicateKeys, ['DATABASE_URL', 'S3_BUCKET']);
  assert.deepEqual(invalid.nonEmptyKeys, ['DATABASE_URL', 'S3_BUCKET']);
  const diagnostics = formatSampleEnvironmentError(invalid).join('\n');
  assert.ok(!diagnostics.includes(sentinel));
});

test('n8n keys are not required by core environment validation', async () => {
  const env = Object.fromEntries(REQUIRED_ENV_KEYS.map((key) => [key, 'configured']));
  assert.deepEqual(await checkEnvironment({ env }), { ok: true, missing: [] });
});

test('environment CLI reports a missing key and never prints supplied secret values', (t) => {
  const sentinel = 'never-echo-this-cli-secret';
  const env = { PATH: process.env.PATH };
  for (const key of REQUIRED_ENV_KEYS) env[key] = 'configured';
  env.REDIS_URL = '';
  env.DATABASE_URL = sentinel;
  const checker = fileURLToPath(new URL('../scripts/check-env.mjs', import.meta.url));
  const result = spawnSync(process.execPath, [checker], { encoding: 'utf8', env });
  if (result.error?.code === 'EPERM') {
    return t.skip('this runtime forbids child processes; CLI assertions run in an unrestricted test environment');
  }
  const output = `${result.stdout}${result.stderr}`;
  assert.equal(result.status, 1, output);
  assert.match(output, /REDIS_URL/u);
  assert.ok(!output.includes(sentinel));
});
