---
title: 'Repair BMAD runner bootstrap and launch Carlos scoped loop'
type: 'chore'
ticket: ''
created: '2026-10-01'
status: 'in-progress'
baseline_revision: 'fffb4a2dada219b8b2d3856446cd80674295859b'
route: 'oneshot'
route_source: 'auto'
review: ''
review_source: ''
lenses_ran: []
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md'
  - '_bmad-output/delivery-reunitool-mvp/CARLOS-LOOP-SCOPE.md'
warnings: []
deferred: []
---

<intent-contract>

## Intent

**Problem:** The official BMAD build-auto bootstrap could not resolve PyPI during its first attempt, preventing the requested Carlos-only implementation loop from starting. The local branch also needed to be reconciled with the latest remote `dev` before dispatch.

**Approach:** Keep the BMAD workflow and existing loop policy intact, restore the bootstrap prerequisite through an authorized network-enabled retry, confirm the scoped queue and synchronized local `dev`, then launch only the configured Carlos Core/Trust/Backend loop. Do not push or begin client-owned Flutter/React work.

## Implementation Notes

This is an operational one-shot; no application code, backlog, runner policy, or remote repository setting is to be changed. The official skill bootstrap succeeded on retry with temporary dependency installation. Local `dev` was reconciled with fetched `origin/dev` while preserving local commits. Remaining work is to execute the generated BMAD instructions, verify Carlos scope, and launch the configured loop without a push.

## Plan Change Log

## Review Triage Log

## Verification

**Commands:**
- `uv run --no-cache _bmad/scripts/render_skill.py ... --skill .agents/skills/bmad-build-auto` -- expected: prints an absolute workflow path; succeeded on the network-enabled retry.
- `git status -sb` and compare `dev` with `origin/dev` -- expected: clean worktree and fetched remote tip is an ancestor of local `dev`.
- `python3 _bmad/custom/reunitool_sprint_bridge.py --check --scope carlos` and `bmad-loop run --dry-run --project .` -- expected: only Carlos-owned Core/Trust/Backend work is queued; no client-owned Flutter/React stories.
- `BMAD_LOOP_STATE_DIR=/tmp/reunitool-bmad-loop-state bmad-loop run --project .` -- expected: starts the configured scoped run; no remote push.

</intent-contract>
