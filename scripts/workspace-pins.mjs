export const DART_PIN_SOURCES = Object.freeze([
  '.dart-version',
  '.dart_tool-version',
  '.tool-versions',
  '.mise.toml',
  'mise.toml',
  '.config/mise/config.toml',
]);

export function containsIndependentDartPin(file, contents) {
  if (file === '.dart-version' || file === '.dart_tool-version') return true;

  const activeLines = contents
    .split(/\r?\n/u)
    .map((line) => line.split('#', 1)[0].trim())
    .filter(Boolean);

  if (file === '.tool-versions') {
    return activeLines.some((line) => line.split(/\s+/u, 1)[0] === 'dart');
  }

  return activeLines.some((line) => /^dart\s*=/u.test(line));
}

export function nodePinMismatchMessage(actualVersion, expectedVersion) {
  return actualVersion === `v${expectedVersion}`
    ? null
    : `running Node.js ${actualVersion.replace(/^v/u, '')}; use ${expectedVersion} from .nvmrc.`;
}
