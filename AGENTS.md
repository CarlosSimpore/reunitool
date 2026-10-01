# Reunitool agent instructions

For all web browsing, use the gstack `/browse` skill. Never use `mcp__claude-in-chrome__*` tools.

All implementation Stories, POC spikes and fixes **inherit** the [Multi-Agent Development Workflow](_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md). Read it in full before any code change, along with the BMAD Story entry/file, parent Epic, predecessors and references.

Mandatory pre-flight: `git fetch origin`; inspect worktree/current branch and `origin/dev`; check BMAD, PR and merge evidence for every `after` dependency; inspect POC gates and changed migrations/contracts; update the BMAD plan; branch from current `dev` as `story/<id>-<slug>`, `spike/<id>-<slug>` or `fix/<id>-<slug>`. A dependency is not technically available merely because its branch, PR or BMAD `built` status exists. Only an accepted, merged-into-`dev` dependency satisfies real-code consumption; an explicit approved mock permits only its bounded contract-first work.

Mandatory post-flight: fetch/integrate current `origin/dev` safely; run migration, contract, Story and relevant regression checks; self-review; update the BMAD plan and status; then either open/update a PR targeting `dev` or follow Carlos's configured BMAD-loop path. That path uses an isolated Story worktree merged automatically into Carlos's local `dev`, with no PR/reviewer required. This local merge is enough for Carlos to continue his own dependent work; it is not yet shared on `origin/dev` for other developers. Other developers may use normal repository-authorized merge paths. Nobody may implement directly on `main` or start another Story in the same run.

Cross-review is required for the PR path; Carlos's loop path omits a reviewer but still requires automated validation and an integration-wave check. If a dependency, POC gate, migration collision or shared-contract conflict cannot be resolved safely, STOP/BLOCKED and report the specific predecessor/PR; never improvise contradictory code.

For Carlos's local `bmad-loop run`, the generated queue is scoped to Core/Trust/Backend and shared backend enablers as defined in [_bmad-output/delivery-reunitool-mvp/CARLOS-LOOP-SCOPE.md](_bmad-output/delivery-reunitool-mvp/CARLOS-LOOP-SCOPE.md). It explicitly excludes Steve's Flutter and Jonas's React implementation. The scoped sprint board is only an execution projection; `tickets.toml` remains canonical, and a runnable queue status never means a dependency or POC is accepted.
