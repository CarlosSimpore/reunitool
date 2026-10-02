---
title: 'Establish workspace conventions and baseline pins'
type: 'chore'
ticket: '1'
created: '2026-10-02'
status: 'built'
baseline_revision: '01a1996c7d798ee54865757d54ad7d11f95e0775'
route: 'full'
route_source: 'auto'
review: 'thorough'
review_source: 'auto'
lenses_ran: ['blind-hunter', 'edge-case-hunter', 'verification-gap', 'intent-alignment']
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md'
warnings: []
deferred: []
---

<intent-contract>

## Intent

**Problem:** Contributors lack a single, reproducible map of the repository's independent surfaces and approved toolchain baseline, so later bootstraps risk conflicting pins and undocumented setup assumptions.

**Approach:** Establish a minimal root workspace/toolchain convention, make the three surface entry points discoverable without pretending unbuilt apps already run, and document required environment keys without embedding credentials.

## Boundaries & Constraints

**Always:** Match the refreshed architecture baseline and distinguish repository-enforced pins from technology choices. Treat Flutter as the source of its bundled Dart version. Ensure clean-checkout commands are deterministic and missing configuration reports key names only.

**Never:** Bootstrap API, Web, Flutter, CI, databases, or local services owned by Stories 1.11–1.14; add credentials or usable-looking secrets; claim placeholder commands start applications; add nonstandard package-manager plugins or duplicate tool pins that can drift.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Clean workspace verification | Fresh checkout with supported Node and Flutter toolchain | Approved repository pins and surface ownership resolve reproducibly | Fail with the mismatched tool/key name and remediation, without exposing values classified as secrets |
| Missing optional integration configuration | Required keys absent; optional n8n not configured | Environment check identifies missing required keys; core workspace verification remains usable without n8n | Report names only; do not print secret values |

</intent-contract>

## Code Map

- `_bmad-output/delivery-reunitool-mvp/epic-foundational-contracts/tickets.toml` -- canonical Story 1.1 scope and acceptance; keep API, Flutter, Web, CI, and local dependency bootstraps out of this change.
- `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md` -- sections 23–29 define the approved baseline and pinning policy; Flutter bundles Dart.
- `README.md` -- contributor entry point; add a concise workspace/surface map and link to the toolchain policy.
- `.gitignore` -- preserve existing user/runtime ignores while adding only conventions required by this workspace.
- `apps/mobile/README.md` and `apps/mobile/pubspec.yaml` -- existing mobile shell and package declaration; document the authoritative Flutter pin without independently pinning Dart.
- `packages/contracts/package.json` and `packages/contracts/tsconfig.json` -- existing TypeScript package; preserve behavior unless root workspace resolution proves a minimal compatible adjustment is required.
- `package.json`, `package-lock.json`, `.nvmrc`, `.fvmrc`, `TOOLCHAIN.md`, `.env.example`, `scripts/check-env.mjs`, `scripts/verify-workspace.mjs`, `scripts/workspace-pins.mjs`, and `test/workspace.test.mjs` -- likely minimal additions; do not create API or Web applications.

## Tasks & Acceptance

**Execution:**
- [x] `package.json` and its lockfile -- define the minimal JS workspace metadata and reproducible verification/surface-discovery commands; list only existing installable packages and explicitly identify future API/Web entry points as not bootstrapped.
- [x] `.nvmrc`, `.fvmrc`, and `TOOLCHAIN.md` -- record the repository's exact Node/Flutter pins and explain bundled Dart plus the distinction between enforced pins and architecture baseline versions.
- [x] `.env.example` and `scripts/check-env.mjs` -- inventory only currently known configuration keys with inert placeholders; fail on missing required keys while printing key names, never values, and treat n8n as peripheral/optional.
- [x] `README.md` and `apps/mobile/README.md` -- show each independent surface's ownership, current status, and entry command; state clearly which apps are not started by this Story.
- [x] `scripts/verify-workspace.mjs` and `test/workspace.test.mjs` -- verify root/package resolution, approved effective pins, required surface discoverability, secret-safe missing-key output, and optional n8n behavior from a clean checkout.

**Acceptance Criteria:**
- Given a clean checkout with the documented supported toolchain, when a contributor follows the workspace verification instructions, then the lockfile resolves and the verifier confirms the approved repository pins and all three surface entry points without requiring Docker or application bootstraps.
- Given the Flutter pin is installed, when toolchain metadata is inspected, then Flutter is authoritative for Dart and no independent Dart pin can silently drift from it.
- Given required environment values are missing, when the environment check runs, then it identifies missing key names and remediation without printing any provided secret values.
- Given n8n is unavailable or unconfigured, when core workspace checks run, then they succeed and do not treat n8n as a core startup dependency.
- Given a contributor follows the surface map, when they select API, Web, or Mobile, then the repository identifies the owning path and whether a runnable bootstrap exists, without claiming future placeholders are working apps.

## Implementation Notes

- Added a root npm workspace containing only the existing `packages/contracts` package and pinned the TypeScript compiler used by its build script. API and Web remain future entry points; no app bootstrap or service definition was added.
- Recorded Node.js `24.11.0` and Flutter `3.47.5`; Dart remains supplied by Flutter. Documented architecture baselines separately from repository-enforced pins.
- Added inert, empty environment placeholders for API/local-service configuration and optional n8n integration. Diagnostics print missing key names and remediation only.
- Added root and mobile contributor maps, a metadata/runtime verifier, and focused workspace/environment tests.
- Review corrections route every mobile Flutter command through FVM, distinguish Flutter metadata from active SDK verification, and detect independent Dart pins in common tool-version files.
- Environment sample validation now rejects malformed/duplicate assignments and non-empty example values; subprocess tests cover the user-facing environment and Node verification commands.

## Plan Change Log

## Review Triage Log

### 2026-10-02 — Review pass
- verdicts: 12 findings — high 0, medium 6, low 4, false 2, maybe-false 0
- findings:
  - `[medium]` `[patch]` Mobile commands bypassed the Flutter pin — changed the mobile instructions to use FVM and documented installation of the `.fvmrc` version.
  - `[medium]` `[patch]` Workspace verification appeared to verify the active Flutter SDK — its output now explicitly reports Flutter pin metadata and directs contributors to `fvm flutter --version` for the active SDK.
  - `[false]` `[reject]` Optional n8n keys were allegedly made runtime-required by sample inventory — runtime validation checks only `REQUIRED_ENV_KEYS`; optional-key listing validates documentation completeness, not runtime configuration.
  - `[low]` `[patch]` Sample inventory accepted non-empty example values — validation now requires inert empty values and diagnostics never echo values.
  - `[low]` `[patch]` Sample inventory accepted malformed/duplicate assignments — parser now validates assignment syntax and rejects duplicates with line/key-only diagnostics.
  - `[medium]` `[patch]` Environment CLI output/exit behavior lacked a boundary test — subprocess coverage now checks nonzero status, missing-key output, and sentinel-value omission.
  - `[low]` `[patch]` Sample remediation called optional declarations required — diagnostics now distinguish missing required and optional inventory keys.
  - `[medium]` `[patch]` Node pin runtime branch was not covered — tests now invoke the verifier in default and metadata-only modes and assert behavior against `.nvmrc`.
  - `[medium]` `[patch]` Environment CLI boundary was not exercised — same subprocess test as above covers the command-level status and captured output.
  - `[false]` `[reject]` Surface-level bootstrap expectations allegedly diverged from the ticket — canonical Story 1.1 scope excludes API/Web/mobile bootstraps and requires only discoverable surface ownership/entry points.
  - `[medium]` `[patch]` Standard independent Dart pins could evade detection — the verifier now checks `.tool-versions` and common mise configuration paths in addition to Dart-specific pin files.
  - `[low]` `[patch]` README rewrite removed direct Product Brief/addendum/decision-log links — all three links are restored under the new workspace map.

## Verification

**Commands:**
- `npm ci` -- PASS; installed 2 packages, audit reported 0 vulnerabilities. Local Node 22.22.2 emitted the expected engine warning because the repository pin is 24.11.0.
- `npm run verify:workspace` -- BLOCKED by the local Node 22.22.2 runtime; it correctly requests Node 24.11.0. `node scripts/verify-workspace.mjs --metadata-only` PASS for workspace paths and recorded pins.
- `npm run check:env -- --sample` -- PASS; reports sample inventory complete with n8n optional.
- Controlled missing-key run -- PASS; reports `REDIS_URL` only and omits supplied sentinel values.
- `npm test` -- PASS; focused workspace, pin, environment, and command-boundary suite (no skipped tests).
- `node --test test/workspace.test.mjs` -- PASS after review corrections.
- `npm run build --workspace @reunitool/contracts` -- PASS.
- `git diff --check` -- PASS.

**Manual checks:**
- Confirm no real or usable-looking credentials were added and only Story 1.1-owned files changed.
- Confirm API/Web are identified as future surfaces where appropriate, not represented as bootstrapped applications.
- Active Flutter inspection was not run: FVM is not installed and the installed Flutter tool attempted to update an engine cache under its read-only external SDK directory. The repository pin is checked from `.fvmrc`; the README documents `fvm flutter --version` for local confirmation.

## Auto Run Result

- Summary: implemented Story 1.1 workspace conventions, version pins, environment inventory, surface discovery, and focused verification without bootstrapping API, Web, Flutter, CI, or local services.
- Files changed: `.gitignore` adds `node_modules/`; `README.md` documents surfaces and preserves Product Brief links; `apps/mobile/README.md` documents FVM commands; `.env.example` inventories inert required/optional keys; `.nvmrc` and `.fvmrc` pin Node and Flutter; `TOOLCHAIN.md` distinguishes enforced pins from future technology baselines; `package.json` and `package-lock.json` define the minimal contracts workspace; `scripts/check-env.mjs` validates environment inventory and secret-safe diagnostics; `scripts/verify-workspace.mjs` checks pins and surface ownership; `scripts/workspace-pins.mjs` checks independent Dart pins and Node runtime comparison; `test/workspace.test.mjs` covers workspace, pin, environment, and command behavior; this plan records implementation and review evidence.
- Review findings: 8 grouped patch entries (5 medium, 3 low; 10 finding rows) applied; 2 false findings rejected with evidence; 0 deferred findings. No high-severity patches.
- Follow-up review recommendation: true. The exact Node 24.11.0 runtime and active Flutter 3.47.5 SDK remain unverified in this environment; local Node is 22.22.2 and FVM is unavailable.
- Verification: `npm ci` passed; `npm test` passed with no skipped tests; `node --test test/workspace.test.mjs` passed; `npm run check:env -- --sample` passed; controlled missing-key CLI check returned nonzero and printed only `REDIS_URL`; `node scripts/verify-workspace.mjs --metadata-only` passed; `npm run verify:workspace` correctly rejected Node 22.22.2 and requested 24.11.0; contracts build passed; `git diff --check` passed.
- Residual risks: repeat strict Node verification with Node 24.11.0 and confirm Flutter/Dart using FVM on an environment with writable SDK cache before treating all local toolchain execution checks as complete.
