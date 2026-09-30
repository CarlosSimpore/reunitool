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

- Start every normal Story, spike or fix from an updated `origin/dev`; target `dev` in its PR. Never implement or push directly on `main` or `dev`. One independent ticket per branch and PR. Examples: `story/1.12-flutter-shell`, `story/2.2-tenant-rls`, `spike/15.1-mobile-capture`.
- `dev` is the working default even if GitHub's repository default-branch setting still points to `main`. Never rely on GitHub's preselected PR base: select and verify `dev`.
- `main` receives only validated milestone/release PRs from `dev`. The initial leads are Carlos/core, Steve/mobile and Jonas/web; ownership rotates, and reviewers come from another lane.
- Keep at most one primary Story or active POC per developer plus one review/assist item. An assigned GitHub issue is backlog coordination, not authorization to start.

## 2. Pre-flight — before any code change

1. Resolve the BMAD ticket with `uv run _bmad/method/scripts/tickets.py --project-root . find _bmad-output/delivery-reunitool-mvp <ID>`. Read its entry or refined Story file, parent Epic, all `after` tickets, DoR, PRD/UX/architecture references, POC gate, mock policy and this protocol. If a Story file exists it is the Story truth; the entry still owns `after`/identity.
2. Confirm the current worktree and branch with `git status -sb` and `git branch --show-current`. Preserve unrelated/uncommitted work; do not switch, reset or overwrite it blindly. If isolation is needed, coordinate or use a clean worktree.
3. Run `git fetch origin`. Confirm `origin/dev` exists and inspect its current SHA. Check dependency BMAD status, associated GitHub PR merge state, and that the merge commit is an ancestor of `origin/dev`. Review migrations/shared contracts that landed since the Story was planned. Use the dependency check below; `tickets.py next` alone is not sufficient.
4. Classify each predecessor as `DEPENDENCY MERGED INTO DEV`, `DEPENDENCY CAN BE MOCKED` (approved, contract-bound scope only), or `DEPENDENCY NOT READY`. A branch, open PR, developer claim or BMAD `built` is **not** a satisfied code dependency. The POC report must be accepted before its production path is READY.
5. Refine the ticket if needed using BMAD; make or update its implementation plan, including baseline revision, migrations/contracts, test evidence and dependency decisions. Check the Definition of Ready in the delivery plan. If a required choice, gate or real dependency is missing and no approved mock path exists, set `BLOCKED` with ticket, reason and expected PR; suggest the next genuinely READY ticket. Do not create contradictory local code.
6. For a new branch only: `git switch dev`, `git pull --ff-only origin dev`, then `git switch -c story/<ID>-<slug>` (or `spike/` or `fix/`). Verify the merge base is the current `origin/dev`. If the branch already exists, fetch and integrate `origin/dev` under §4 before proceeding. Do not recreate it or lose work.

If any mandatory pre-flight fact cannot be confirmed, STOP or mark BLOCKED; never silently assume readiness.

## 3. Dependency protocol — the authoritative gate

```text
DONE_FOR_DEPENDENTS =
  BMAD ticket accepted as done by human/integration owner
  AND associated PR merged into dev
  AND the merge commit present in origin/dev
  AND required migration/contract available and compatible on origin/dev
```

For each `after = ["X.Y"]`, run the read-only dependency check documented in §11 and inspect the GitHub PR. After human acceptance, the integration owner records `integration_pr: <URL>`, `integration_pr_merged: true` and `integration_commit: <merge SHA>` in the predecessor's BMAD plan frontmatter, then marks it `done`; `tickets.py mark` preserves those extra fields. A BMAD `built`/`in-review` state, issue closure, branch existence or merely opened PR cannot satisfy this gate.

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

The agent updates its BMAD plan with test commands/results, migration and contract impact, implementation notes, known limitations, baseline revision and PR URL. It may reach `in-review`/`built`, never self-mark `done`. Finish with `git status -sb` and a clean/understood diff. Do not start another Story in the same agent run after opening the PR.

Before the final push/PR: fetch again, assess `dev` drift, integrate it when dependencies or shared areas changed, validate forward migration and existing-data compatibility, run contract and full Story tests plus relevant regressions, and self-review the diff against the Story AC. No tests or physical-device evidence may be claimed without execution.

## 6. Migration and shared-contract safety

For every persistence change, include an explicit migration and versioning plan; test forward application against current `origin/dev` plus representative existing data, and describe rollback or mitigation when reversal is unsafe. Immediately before finalizing the migration, `git fetch origin` and inspect concurrent migrations. If another migration touched the same tables, reconcile sequentially; never merge both blindly. RLS, tenant context, confidentiality and audit are part of the migration review.

For Meeting, MeetingSession, CaptureSource, sync, Transcript, AISuggestion, EvidenceAnchor, Decision, ActionItem, RuleEvaluation or DocumentProjection changes: identify all consumers in the PR, update fixtures/mocks and contract tests, and test old/new compatibility. Prefer **expand → migrate consumers → contract**. Any breaking change requires explicit architecture/integration review and a planned consumer migration; no silent schema drift.

## 7. Test and PR protocol

One PR per Story or POC branch, **base `dev`**. A PR must use [the repository template](../../.github/pull_request_template.md) and state: BMAD ID, Epic/title, change summary, every AC checkbox, executed tests/results (physical devices when applicable), migration or `No migration`, shared-contract impact or `No shared contract changed`, RLS/capability/audit impact, consumed dependencies with PR/SHA, POC gate/result, risks and limitations. An unexecuted check remains unchecked.

Before opening, push only the ticket branch and verify the PR base. An AI agent does **not** merge its own PR. CI green and an agent's assertion are not human approval. Require at least one review from another developer. Carlos acts as Integration Lead for structural changes, not as exclusive reviewer. Strengthened Carlos/PO/integration review is required for DB migrations, shared contracts, RLS/auth, Meeting Record, CaptureSource/sync, truth tiering/Decision confirmation, deterministic documents, Rule Packs, official publication, and retention/destruction. Reviewers check architecture, backward compatibility, tenant isolation, migrations and already-integrated Stories.

After human review and merge into `dev`, the integration owner verifies the criteria and records the PR URL/merge SHA in the BMAD plan, then may mark `done` via the ticketing workflow. Downstream agents fetch and refresh. A merged PR alone is not BMAD acceptance; BMAD `done` alone is not proof of code on `dev`.

## 8. Integration waves and releases

One wave is roughly one primary Story per Carlos, Steve and Jonas, possibly with a POC/enabler. PRs arrive asynchronously: a developer who finishes early reviews peers, pairs on a critical area or pulls another independent READY ticket. They never wait idly for an artificial simultaneous finish, nor bypass an unmet predecessor. After a coherent group merges, the team runs `dev` together: migrations, contract compatibility, Walking Skeleton, security regressions and defects. Decide the next wave before an entire Epic necessarily closes.

Only at R0/R1/R2/R3 milestone validation does the Integration Lead propose `dev → main` as a release PR. Verify full integration, migrations, POC/quality gates, release checks and human approval. No individual Story PR targets `main`.

Hotfix for stable `main`: create `fix/<ID>-<slug>` from updated `origin/main`, PR to `main`, human review/merge, then immediately forward-port via PR/cherry-pick into `dev`, test, and verify both branches contain the fix. Never let `dev` silently lose a production correction.

## 9. POCs

Use `spike/15.1-mobile-capture`, `spike/15.2-document-engine`, or `spike/15.3-ai-extraction`, each from `dev`. The POC report, evidence and accept/rework/stop decision are mandatory. Merge a POC harness/code only if maintainable and safe; otherwise merge only durable documentation, fixtures or results via PR to `dev`. A POC's production consumer remains blocked until the gate is accepted, not merely until its PR merges.

## 10. GitHub coordination and protection

BMAD remains the ticket/dependency source of truth. When a Story is pulled/READY, create or update its GitHub Issue with BMAD ID, assignee, predecessors, expected branch, target `dev`, status, POC gate and link back to the canonical ticket. Do not create all 95 issues or assign future work as if active. The initial six issues are mapped in the delivery plan. Every issue/PR should link its counterpart.

Recommended GitHub rulesets (apply manually only after confirming the actual CI check names and emergency access):

| Target | Rules |
|---|---|
| `dev` | block direct pushes; require PR, passing named CI checks, at least one non-author approval, resolved conversations and reasonably current branch; prohibit force-push/delete |
| `main` | same plus release PR from `dev`, full release checks and two-person approval including Integration Lead for structural/release changes; prohibit force-push/delete |

Configure at **Repository Settings → Rules → Rulesets → New branch ruleset** for exact target `dev` and `main`. Verify admin/bypass and private-repository plan behavior on a harmless test PR before enforcing. Set **Repository Settings → General → Default branch → dev** if available; until then every agent explicitly selects `dev` for branch base/PR. This document does not claim those settings have already been applied.

Verified on 2026-09-29: remote `dev` exists from `bd254df`, but GitHub still reports `main` as its default branch. The connected repository tool has no default-branch/ruleset mutation operation and local `gh` authentication is invalid; the PO/repository admin must apply and verify those settings manually. No branch protection was changed by this delivery-config PR.

## 11. Read-only dependency check

Run `python3 _bmad/custom/check_delivery_dependencies.py <BMAD-ID>` after `git fetch origin`; add `--verify-github` when `gh` is authenticated. It reads native BMAD `after` entries and each predecessor's plan, checks accepted status, reviewer-attested merged PR and whether its recorded `integration_commit` is an ancestor of `origin/dev`, and prints a conservative verdict. It does **not** replace migration/contract review. If the merge evidence has not yet been recorded or GitHub cannot be verified, the output remains NOT READY until a reviewer verifies and records it. An approved mock is reported separately, never silently treated as merged code.

## AI DEVELOPMENT AGENT CONTRACT

- I never implement directly on `dev` or `main`.
- I always fetch before starting and verify the current branch and `origin/dev`.
- I always read the BMAD Story, Epic, references, POC gate and every dependency.
- I treat a code dependency as available only when accepted and merged into `dev`, unless an explicit approved contract/mock bounds my work.
- I sync my branch when required dependencies land and never copy code from another developer's branch.
- I never bypass POC gates, change shared contracts silently or introduce migrations without checking current `dev`.
- I run Story tests and relevant regressions before the PR, and report only tests actually executed.
- I push one Story per branch and open a PR targeting `dev`.
- I do not merge my own PR or mark the Story `done`.
- I return the PR URL and stop for human/integration review.
