import { access, readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { DART_PIN_SOURCES, containsIndependentDartPin, nodePinMismatchMessage } from './workspace-pins.mjs';

const root = new URL('../', import.meta.url);
const metadataOnly = process.argv.includes('--metadata-only');
const path = (relative) => new URL(relative, root);
const read = async (relative) => readFile(path(relative), 'utf8');
const fail = (message) => {
  console.error(`Workspace verification failed: ${message}`);
  process.exitCode = 1;
};

const [packageText, lockText, nvmrc, fvmrc, mobileManifest, toolchain] = await Promise.all([
  read('package.json'), read('package-lock.json'), read('.nvmrc'), read('.fvmrc'),
  read('apps/mobile/pubspec.yaml'), read('TOOLCHAIN.md'),
]);
const manifest = JSON.parse(packageText);
const lock = JSON.parse(lockText);
const fvm = JSON.parse(fvmrc);
const expectedNode = nvmrc.trim();

if (expectedNode !== '24.11.0' || manifest.engines?.node !== '>=24.11.0 <25') {
  fail('Node.js must be pinned to 24.11.0 in .nvmrc and package.json.');
}
if (!manifest.workspaces?.includes('packages/contracts')) {
  fail('packages/contracts must be listed as an installable workspace.');
}
if (manifest.workspaces?.some((workspace) => workspace === 'apps/*' || workspace === 'apps/**')) {
  fail('future API/Web/mobile app shells must not be treated as installed workspaces.');
}
if (manifest.devDependencies?.typescript !== '5.9.2' || lock.packages?.['node_modules/typescript']?.version !== '5.9.2') {
  fail('TypeScript must resolve to the approved exact version 5.9.2.');
}
if (fvm.flutter !== '3.47.5' || !toolchain.includes('Flutter | `3.47.5`')) {
  fail('Flutter must be pinned to 3.47.5 in .fvmrc and documented.');
}
if (!mobileManifest.includes('sdk: ^3.12.2')) {
  fail('Mobile must retain a Dart compatibility range; Flutter remains the Dart SDK authority.');
}
for (const independentDartPin of DART_PIN_SOURCES) {
  try {
    const contents = await readFile(path(independentDartPin), 'utf8');
    if (containsIndependentDartPin(independentDartPin, contents)) {
      fail(`remove the independent Dart pin in ${independentDartPin}; Dart is bundled with Flutter.`);
    }
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
}

const surfaces = [
  { name: 'API', owner: 'apps/api', exists: false, docs: 'README.md' },
  { name: 'Web', owner: 'apps/web', exists: false, docs: 'README.md' },
  { name: 'Mobile', owner: 'apps/mobile', exists: true, docs: 'apps/mobile/README.md' },
];
for (const surface of surfaces) {
  const docs = await read(surface.docs);
  if (!docs.includes(surface.owner)) fail(`${surface.name} ownership path ${surface.owner} is not discoverable.`);
  try {
    await access(path(surface.owner));
    if (!surface.exists) fail(`${surface.name} is documented as future but its app directory exists; review the surface map.`);
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
    if (surface.exists) fail(`${surface.name} directory ${surface.owner} is missing.`);
  }
}

if (!metadataOnly) {
  const nodeMismatch = nodePinMismatchMessage(process.version, expectedNode);
  if (nodeMismatch) fail(nodeMismatch);
}

if (process.exitCode !== 1) {
  console.log(metadataOnly
    ? `Workspace metadata verified: Node.js pin ${expectedNode}, Flutter pin metadata ${fvm.flutter} (confirm the active SDK with \`fvm flutter --version\`), TypeScript 5.9.2, and all three surface entry points. Runtime version check skipped.`
    : `Workspace verified: Node.js runtime matches ${expectedNode}; Flutter pin metadata is ${fvm.flutter} (confirm the active SDK with \`fvm flutter --version\`); TypeScript 5.9.2 resolves and all three surface entry points are documented.`);
}
