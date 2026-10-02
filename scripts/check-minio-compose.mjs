import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { setTimeout as delay } from 'node:timers/promises';

const projectName = `reunitool-minio-smoke-${randomUUID().replaceAll('-', '').slice(0, 12)}`;
const expectedRelease = 'RELEASE.2025-04-22T22-12-26Z';
const expectedCommit = '0d7408fc9969caf07de6a8c3a84f9fbb10a6739e';
const smokeEnvironment = {
  ...process.env,
  POSTGRES_USER: 'minio-smoke-user',
  POSTGRES_PASSWORD: 'minio-smoke-unused-password',
  POSTGRES_DB: 'reunitool',
  S3_ACCESS_KEY_ID: 'minio-smoke-user',
  S3_SECRET_ACCESS_KEY: 'minio-smoke-secret-not-for-reuse',
};

function compose(args, options = {}) {
  return execFileSync('docker', ['compose', '--project-name', projectName, ...args], {
    cwd: process.cwd(),
    env: smokeEnvironment,
    encoding: 'utf8',
    stdio: options.inherit ? 'inherit' : ['ignore', 'pipe', 'pipe'],
    maxBuffer: 1024 * 1024,
  });
}

let containerId;

try {
  compose(['build', 'minio'], { inherit: true });
  const runOutput = compose(['run', '--detach', '--no-deps', 'minio']);
  containerId = [...runOutput.matchAll(/(?:^|\n)([0-9a-f]{12,64})(?=\s|$)/gu)].at(-1)?.[1];
  assert.match(containerId, /^[0-9a-f]{12,64}$/u, 'Compose returned the temporary MinIO container');

  const deadline = Date.now() + 120_000;
  let health = 'starting';
  while (Date.now() < deadline) {
    health = execFileSync('docker', ['inspect', '--format={{.State.Health.Status}}', containerId], {
      encoding: 'utf8',
    }).trim();
    if (health === 'healthy') break;
    if (health === 'unhealthy') throw new Error('The Compose MinIO health check reported unhealthy.');
    await delay(1_000);
  }
  assert.equal(health, 'healthy', 'the Compose MinIO health check becomes healthy');

  const version = execFileSync('docker', ['exec', containerId, 'minio', '--version'], {
    encoding: 'utf8',
  });
  assert.ok(version.includes(expectedRelease), 'MinIO reports the pinned release');
  assert.ok(version.includes(expectedCommit), 'MinIO reports the pinned upstream commit');
  console.log(`MinIO Compose smoke passed: ${expectedRelease} (${expectedCommit}).`);
} finally {
  try {
    if (/^[0-9a-f]{12,64}$/u.test(containerId)) {
      execFileSync('docker', ['rm', '--force', '--volumes', containerId], { stdio: 'ignore' });
    }
  } catch {
    // The unique smoke container may not have been created if Docker/build failed.
  }
  try {
    compose(['down', '--volumes', '--remove-orphans'], { inherit: true });
  } catch {
    // The unique smoke project may not have been created if Docker/build failed.
  }
}
