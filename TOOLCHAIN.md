# Toolchain and version policy

This file separates versions enforced by this repository from technology baselines recorded by the architecture. A repository pin is exact and consumed by workspace tooling; a baseline is the approved family for the Story that later bootstraps that technology.

## Repository-enforced pins

| Tool | Exact pin | Source of truth |
| --- | --- | --- |
| Node.js | `24.11.0` | `.nvmrc` and root `package.json` engine range |
| Flutter | `3.47.5` | `.fvmrc` |
| TypeScript | `5.9.2` | Root `package.json` and `package-lock.json` |

Flutter supplies its bundled Dart SDK. There is deliberately no independent Dart version file or Dart pin; `apps/mobile/pubspec.yaml` declares a compatibility range only.

## Architecture baselines, not yet installed here

The following are technology choices and supported baselines from Architecture Spine sections 23 and 27–29. They are not root workspace dependencies or running services in this Story. Their exact pins become repository-enforced when the owning bootstrap Story adds those surfaces.

| Surface / technology | Approved baseline | Owning bootstrap |
| --- | --- | --- |
| API: Node.js, Fastify, PostgreSQL, Kysely, Redis, BullMQ | Node 24 LTS; Fastify 5.12.x; PostgreSQL 18 GA; Kysely 0.29.x; Redis 8; BullMQ 6 | Story 1.11 |
| Web: React, Vite, Tailwind CSS | React 19.3.x; Vite 8.1.x; Tailwind CSS 4.x | Story 1.13 |
| Mobile: Flutter and Dart | Flutter 3.47.5; bundled Dart 3.13.4 baseline | Existing `apps/mobile/` shell |
| Peripheral integration: n8n | n8n 1.85.2 baseline | Integration work when scheduled |

The architecture's initial exact pins for future surfaces are reference values, not packages installed or services bootstrapped by this workspace. Do not duplicate those values into unrelated package-manager files.

## Workspace commands

```sh
npm ci
npm run verify:workspace
npm run check:env -- --sample
npm test
```

Install FVM once with `dart pub global activate fvm`. From the repository root, run `fvm install` to install the version selected by `.fvmrc`, then `fvm flutter --version` to confirm the active Flutter and bundled Dart versions. Mobile commands must use `fvm flutter` (for example, `cd apps/mobile && fvm flutter test`) so they resolve through the repository pin.

The only npm workspace currently installed is `packages/contracts`. API and Web remain documented future entry points. Workspace verification does not need Docker, n8n, a database, or application startup.
