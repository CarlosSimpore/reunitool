# Reunitool agent instructions

For all web browsing, use the gstack `/browse` skill. Never use `mcp__claude-in-chrome__*` tools.

All implementation Stories, POC spikes and fixes **inherit** the [Multi-Agent Development Workflow](_bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md). Read it in full before any code change, along with the BMAD Story entry/file, parent Epic, predecessors and references.

Mandatory pre-flight: `git fetch origin`; inspect worktree/current branch and `origin/dev`; check BMAD, PR and merge evidence for every `after` dependency; inspect POC gates and changed migrations/contracts; update the BMAD plan; branch from current `dev` as `story/<id>-<slug>`, `spike/<id>-<slug>` or `fix/<id>-<slug>`. A dependency is not technically available merely because its branch, PR or BMAD `built` status exists. Only an accepted, merged-into-`dev` dependency satisfies real-code consumption; an explicit approved mock permits only its bounded contract-first work.

Mandatory post-flight: fetch/integrate current `origin/dev` safely; run migration, contract, Story and relevant regression checks; self-review; update the BMAD plan and status to at most `in-review`/`built`; commit and push **one ticket branch**; open/update a PR targeting `dev`; return the PR URL and STOP. Do not merge your own PR, mark your Story `done`, implement directly on `dev`/`main`, or start another Story in the same run.

Human cross-review and integration-wave validation are required. If a dependency, POC gate, migration collision or shared-contract conflict cannot be resolved safely, STOP/BLOCKED and report the specific predecessor/PR; never improvise contradictory code.
