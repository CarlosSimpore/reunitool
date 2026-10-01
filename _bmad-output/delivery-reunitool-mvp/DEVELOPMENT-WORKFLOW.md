# Reunitool — Multi-Agent Development Workflow

Version: 2026-09-29. This protocol applies to every implementation Story, POC spike, bug fix, developer and AI agent in the Reunitool BMAD initiative. The [delivery plan](DELIVERY-PLAN.md) defines priorities and waves; the canonical ticket entry, parent Epic and any refined Story file define scope. This document governs how that work reaches Git.

## 1. Branch model and ownership

```text
main  ← milestone/release PR only, stable integration
  ↑
dev   ← daily team integration, permanent
  ↑
story/<BMAD-id>-<short-slug> | spike/<BMAD-id>-<short-slug> | fix/<BMAD-id>-<short-slug>
```

- For team PR work, start each Story, spike or fix from updated `origin/dev`, use one ticket branch and PR to `dev`. Never implement directly on `main` or `dev`. Carlos's loop is the local exception: it uses an isolated Story worktree based on local `dev` and merges only validated work back there. After fetching, confirm local `dev` contains the current `origin/dev`; if it is merely ahead because of accepted local-loop commits, preserve those commits for Carlos's dependency chain. If branches diverged or the remote has unreviewed structural changes, stop and reconcile first. Examples: `story/1.12-flutter-shell`, `story/2.2-tenant-rls`, `spike/15.1-mobile-capture`.
- `dev` is the working default even if GitHub's repository default-branch setting still points to `main`. Never rely on GitHub's preselected PR base: select and verify `dev`.
- `main` receives only validated milestone/release PRs from `dev`. The initial leads are Carlos/core, Steve/mobile and Jonas/web; ownership rotates, and reviewers come from another lane.
- **Carlos's loop path:** isolated per-Story worktree → automatic merge into his local `dev`, without a PR or reviewer. This is not implementation directly on `dev`; it is loop merge-back. The local merge is sufficient for Carlos's next dependent Story. It is not yet available to other developers through `origin/dev`; team consumers fetch only after the resulting commits are published through the repository's normal sharing process. This is a local delivery choice, not a GitHub restriction on anyone.
- Keep at most one primary Story or active POC per developer plus one review/assist item. An assigned GitHub issue is backlog coordination, not authorization to start.

## 2. Pre-flight — before any code change

1. Resolve the BMAD ticket with `uv run _bmad/method/scripts/tickets.py --project-root . find _bmad-output/delivery-reunitool-mvp <ID>`. Read its entry or refined Story file, parent Epic, all `after` tickets, DoR, PRD/UX/architecture references, POC gate, mock policy and this protocol. If a Story file exists it is the Story truth; the entry still owns `after`/identity.
2. Confirm the current worktree and branch with `git status -sb` and `git branch --show-current`. Preserve unrelated/uncommitted work; do not switch, reset or overwrite it blindly. If isolation is needed, coordinate or use a clean worktree.
3. Run `git fetch origin`. Confirm `origin/dev` exists and inspect its current SHA. Check dependency BMAD status, associated GitHub PR merge state, and that the merge commit is an ancestor of `origin/dev`. Review migrations/shared contracts that landed since the Story was planned. Use the dependency check below; `tickets.py next` alone is not sufficient.
4. Classify each predecessor as `DEPENDENCY MERGED INTO DEV`, `DEPENDENCY CAN BE MOCKED` (approved, contract-bound scope only), or `DEPENDENCY NOT READY`. A branch, open PR, developer claim or BMAD `built` is **not** a satisfied code dependency. The POC report must be accepted before its production path is READY.
5. Refine the ticket if needed using BMAD; make or update its implementation plan, including baseline revision, migrations/contracts, test evidence and dependency decisions. Check the Definition of Ready in the delivery plan. If a required choice, gate or real dependency is missing and no approved mock path exists, set `BLOCKED` with ticket, reason and expected PR; suggest the next genuinely READY ticket. Do not create contradictory local code.
6. For team PR work only, create a new branch after `git switch dev` and `git pull --ff-only origin dev`, then `git switch -c story/<ID>-<slug>` (or `spike/` or `fix/`); verify its base is current `origin/dev`. For Carlos's loop, bmad-loop creates the isolated Story worktree from local target `dev`; verify local `dev` contains fetched `origin/dev` and preserve any accepted local-only loop commits. If local and remote `dev` diverged, stop for reconciliation rather than silently rebasing or discarding either side. If a branch already exists, fetch and integrate the appropriate base under §4 before proceeding. Do not recreate it or lose work.

If any mandatory pre-flight fact cannot be confirmed, STOP or mark BLOCKED; never silently assume readiness.

## 3. Dependency protocol — the authoritative gate

```text
DONE_FOR_TEAM_DEPENDENTS =
  BMAD ticket accepted as done
  AND associated PR merged into dev
  AND the integration commit present in the consumer's dev base
  AND required migration/contract available and compatible on origin/dev
```

For Carlos's own local queue, a local Story dependency is satisfied only after
BMAD acceptance, successful isolated-worktree merge into local `dev`, and
required migration/contract compatibility on that local branch. It is not a
team dependency until published and verified on `origin/dev`.

For each `after = ["X.Y"]`, run the read-only dependency check documented in §11. For PR integration, record its URL and merge SHA; for Carlos's loop path, record `integration_method: local-loop-merge` and the integrated commit SHA in the predecessor plan. The loop may mark `done` after a successful local merge and acceptance checks. Carlos may consume it from his local `dev`; other developers still require the commit on their `origin/dev`. A branch or open PR alone cannot satisfy either gate.

An explicit `mock` field can allow **only** contract-first work against an approved schema, fake repository, fixture or mock server while the real predecessor is outstanding. Record the exact approved contract revision and the integration boundary in the plan/PR. The real adapter, migration or authoritative business state remains blocked until its predecessor is merged. If the ticket's mock permission is ambiguous, seek review; do not infer permission from the architecture.

At any later dependency point in a long Story: check the predecessor PR, `git fetch origin`, integrate the newest `origin/dev`, rerun contract/migration tests, then proceed. Never copy implementation from another developer's branch. After a dependency merges, downstream agents refresh their branches before consuming it.

## 4. Synchronizing an existing Story branch

- Fetch first: `git fetch origin`. Compare `git merge-base HEAD origin/dev`, `git log --oneline --left-right HEAD...origin/dev`, and pending migrations/contracts.
- A local, unshared branch may use `git rebase origin/dev`, then rerun tests. Do not force-push unless the branch owner confirms nobody else uses it and the PR policy permits it.
- For a shared branch, coordinate and use a non-history-rewriting merge from `origin/dev` or another agreed safe strategy. Never rebase/force-push another person's shared work.
- If two agents touch one migration, shared contract, state machine or central module, pause the overlapping edits, name a temporary owner, merge the first PR, then refresh the second branch and adapt it. Resolve architectural conflicts openly.
- Do not continue with uncommitted conflicts or a failed `--ff-only` pull; investigate and coordinate.

## 5. Story implementation and post-flight

```text
SYNC DEV → READ STORY → CHECK DEPENDENCIES/POC → STORY BRANCH
→ BMAD REFINE/PLAN → IMPLEMENT → STORY TESTS → SELF-REVIEW
→ FETCH/INTEGRATE DEV → MIGRATION/CONTRACT CHECK → FINAL REGRESSION
→ UPDATE BMAD PLAN/STATUS/NOTES → COMMIT → PUSH STORY BRANCH
→ OPEN OR UPDATE PR TO DEV → RETURN PR URL → STOP
```

For Carlos's loop path, replace the final PR step with `loop merge-back → verify local dev → update BMAD integration commit/status → STOP`. bmad-loop 0.13.0 supports the local merge-back. Other team members may continue using the PR path above.

The agent updates its BMAD plan with test commands/results, migration and contract impact, implementation notes, known limitations, baseline revision and either PR URL or local merge commit SHA. The loop may mark `done` only after acceptance and the applicable integration is verified: a PR merge on `origin/dev` for team work, or successful isolated-worktree merge on Carlos's local `dev` for his local loop. Finish with `git status -sb` and a clean/understood diff. Do not start another Story in the same agent run after integration.

Before the final push/PR: fetch again, assess `dev` drift, integrate it when dependencies or shared areas changed, validate forward migration and existing-data compatibility, run contract and full Story tests plus relevant regressions, and self-review the diff against the Story AC. No tests or physical-device evidence may be claimed without execution.

## 6. Migration and shared-contract safety

For every persistence change, include an explicit migration and versioning plan; test forward application against current `origin/dev` plus representative existing data, and describe rollback or mitigation when reversal is unsafe. Immediately before finalizing the migration, `git fetch origin` and inspect concurrent migrations. If another migration touched the same tables, reconcile sequentially; never merge both blindly. RLS, tenant context, confidentiality and audit are part of the migration review.

For Meeting, MeetingSession, CaptureSource, sync, Transcript, AISuggestion, EvidenceAnchor, Decision, ActionItem, RuleEvaluation or DocumentProjection changes: identify all consumers in the PR, update fixtures/mocks and contract tests, and test old/new compatibility. Prefer **expand → migrate consumers → contract**. Any breaking change requires explicit architecture/integration review and a planned consumer migration; no silent schema drift.

## 7. Test and PR protocol

For PR-based Stories and POCs, use one PR per ticket branch, **base `dev`**. A PR must use [the repository template](../../.github/pull_request_template.md) and state: BMAD ID, Epic/title, change summary, every AC checkbox, executed tests/results (physical devices when applicable), migration or `No migration`, shared-contract impact or `No shared contract changed`, RLS/capability/audit impact, consumed dependencies with PR/SHA, POC gate/result, risks and limitations. An unexecuted check remains unchecked. Carlos's loop path skips the PR and records the same integration details plus the local merge SHA in its BMAD plan.

For PR-based work, push only the ticket branch, verify the PR base, and require the normal human review. Carlos's loop path has no PR or reviewer, but still must pass CI/test, migration, contract, tenant and security gates before local merge-back. This choice does not impose a special GitHub restriction on other developers. Carlos remains Integration Lead for structural changes; high-risk code still warrants pairing or post-integration review even when his local path is used.

After PR merge or verified loop direct-push into `dev`, record the integration evidence and confirm the Story acceptance criteria. Downstream agents fetch and refresh. A merged PR alone is not BMAD acceptance; BMAD `done` alone is not proof of code on `dev`.

## 8. Integration waves and releases

One wave is roughly one primary Story per Carlos, Steve and Jonas, possibly with a POC/enabler. Carlos's loop merges completed worktrees into his local `dev`; other developers may use PRs or repository-authorized merge paths. Work completes asynchronously: a developer who finishes early reviews peers, pairs on a critical area or pulls another independent READY ticket. Nobody waits for an artificial simultaneous finish or bypasses an unmet predecessor. After a coherent group is present on shared `dev`, the team runs migrations, contract compatibility, Walking Skeleton and security regressions together. Decide the next wave before an entire Epic necessarily closes.

Only at R0/R1/R2/R3 milestone validation does the Integration Lead propose `dev → main` as a release PR. Verify full integration, migrations, POC/quality gates, release checks and human approval. No individual Story PR targets `main`.

Hotfix for stable `main`: create `fix/<ID>-<slug>` from updated `origin/main`, PR to `main`, human review/merge, then immediately forward-port via PR/cherry-pick into `dev`, test, and verify both branches contain the fix. Never let `dev` silently lose a production correction.

## 9. POCs

Use `spike/15.1-mobile-capture`, `spike/15.2-document-engine`, or `spike/15.3-ai-extraction`, each from `dev`. The POC report, evidence and accept/rework/stop decision are mandatory. Merge a POC harness/code only if maintainable and safe; otherwise merge only durable documentation, fixtures or results via PR to `dev`. A POC's production consumer remains blocked until the gate is accepted, not merely until its PR merges.

## 10. GitHub coordination and protection

BMAD remains the ticket/dependency source of truth. When a Story is pulled/READY, create or update its GitHub Issue with BMAD ID, assignee, predecessors, expected branch, target `dev`, status, POC gate and link back to the canonical ticket. Do not create all 95 issues or assign future work as if active. The initial six issues are mapped in the delivery plan. Every issue/PR should link its counterpart.

Recommended GitHub rulesets (apply manually only after confirming the actual CI check names and emergency access):

| Target | Rules |
|---|---|
| `dev` | Keep force-push/delete disabled and CI checks visible. Carlos's loop integrates locally; remote publishing remains a separate team operation. No actor-specific restriction on other developers is requested. |
| `main` | same plus release PR from `dev`, full release checks and two-person approval including Integration Lead for structural/release changes; prohibit force-push/delete |

Configure at **Repository Settings → Rules → Rulesets → New branch ruleset** for exact target `dev` and `main`. Verify admin/bypass and private-repository plan behavior on a harmless test PR before enforcing. Set **Repository Settings → General → Default branch → dev** if available; until then every agent explicitly selects `dev` for branch base/PR. This document does not claim those settings have already been applied.

Verified on 2026-10-01: remote `dev` exists and GitHub repository metadata reports `dev` as the default branch. The connected GitHub integration lacks branch-protection administration access, and local `gh` authentication is invalid, so existing `dev`/`main` protections could not be inspected or changed. No branch protection was changed during this delivery-config update.

## 11. Read-only dependency check

Run `python3 _bmad/custom/check_delivery_dependencies.py <BMAD-ID>` after `git fetch origin`; add `--verify-github` for PRs when `gh` is authenticated. It reads native BMAD `after` entries and each predecessor's plan, checks accepted status and that the recorded `integration_commit` is an ancestor of `origin/dev`; PRs also require merge attestation, while published loop commits use `integration_method: loop-direct-push`. This helper verifies the shared-team gate only; it cannot attest a local-only Carlos merge. For that case, inspect local `dev` ancestry and the loop's successful merge receipt. It does **not** replace migration/contract review. If evidence is missing or remote ancestry cannot be verified, the team dependency remains NOT READY. An approved mock is reported separately, never silently treated as merged code.

## AI DEVELOPMENT AGENT CONTRACT

- I never implement directly on `dev` or `main`; Carlos's loop may merge a completed, isolated Story worktree into local `dev`.
- I always fetch before starting and verify the current branch and `origin/dev`.
- I always read the BMAD Story, Epic, references, POC gate and every dependency.
- I treat a code dependency as available only when accepted and merged into `dev`, unless an explicit approved contract/mock bounds my work.
- I sync my branch when required dependencies land and never copy code from another developer's branch.
- I never bypass POC gates, change shared contracts silently or introduce migrations without checking current `dev`.
- I run Story tests and relevant regressions before the PR, and report only tests actually executed.
- The default team path is one Story branch and PR to `dev`; Carlos may use his loop to merge locally without a PR/reviewer.
- Local merge is enough for Carlos's local dependents once BMAD acceptance and migration/contract checks pass. Other developers require the integration commit on their `origin/dev`.
- After local loop merge, report the commit SHA and tests, then stop. For PR-based work, return the PR URL and stop for review.
