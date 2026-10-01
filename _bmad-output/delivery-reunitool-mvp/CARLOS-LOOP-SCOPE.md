# Carlos BMAD Loop Scope (Local)

This is an execution view over the existing ticket backlog, not a new backlog
and not a reassignment of the team. The canonical ticket identities,
acceptance criteria, ownership, dependencies and POC gates remain in
`tickets.toml`, the Epic files and their references.

## Scope

The local `bmad-loop run` queue is limited to Carlos's Core / Trust / Backend
implementation. It excludes Steve's Flutter work, Jonas's React work, and
shared stories whose acceptance requires real client shells, a three-surface
integration, or real mobile handoff. Specifically it excludes 1.8, 1.9, 1.12,
1.13, 1.14, 3.7, 8.2, 12.3, 12.4 and 14.2. POC-1 and POC-2 remain owned by
their leads; Carlos's review/support role does not put their implementation in
his queue.

The projection is generated into `../implementation-artifacts/sprint-status.yaml`
with:

```bash
python3 _bmad/custom/reunitool_sprint_bridge.py --write --scope carlos
python3 _bmad/custom/reunitool_sprint_bridge.py --check --scope carlos
bmad-loop run --project . --dry-run
```

The default `--scope all` projection still mirrors canonical readiness from
`tickets.py next`. Do not use it for Carlos's local run: it is intentionally
not an assignment filter.

## Meaning of queue status and dependencies

`ready-for-dev` in the Carlos projection means only that the existing ticket
belongs to this local implementation scope and can be dispatched in a
topological sequence. It does **not** mean the canonical ticket is accepted,
done, or integrated. Internal Carlos predecessors are ordered before their
consumers; the loop must successfully integrate them into local `dev` before
the dependent Story proceeds. For a peer-owned predecessor, the consumer's
explicit `mock` field permits only the bounded contract-first work described
by that field. A real implementation or authoritative state remains blocked
until that predecessor is accepted and present on the applicable `dev`.

Every agent still performs the full pre-flight in
`DEVELOPMENT-WORKFLOW.md`. This queue does not waive repository sync,
dependency verification, migration/contract checks, DoR, tests, or local
merge validation. If the repository or branch cannot be fetched/synchronized,
the agent stops; it must not treat stale local state as current.

## POC-3 boundary

Ticket 15.3 may prepare the evaluation harness and schema against explicitly
synthetic/curated fixtures. It cannot be accepted as a passed POC from mocks
or synthetic examples alone. Before reporting the gate as accepted, the team
must provide a lawful/consented representative corpus, document provider
retention/data-processing terms, reproduce the held-out metrics, and review
precision, recall, false positives/negatives, abstention, provenance,
ambiguity, cost and latency. If that input is unavailable, update 15.3 to
`awaiting-operator`/`blocked` with the exact missing decision; do not mark it
`done`. Stories 7.2, 7.3, 7.4 and 7.6 remain blocked until the accepted POC-3
decision and any linked security/data approvals exist.

## Work that remains outside this local queue

The excluded client Stories remain valid team backlog and should become
actionable for Steve/Jonas under the shared delivery protocol. Their status
is not a reason to hold Carlos's independent backend work where an approved
contract/mock boundary exists. Conversely, this local queue does not claim
that the complete three-surface product, Walking Skeleton, Alpha or Pilot is
ready. Team integration and release gates remain collective.

## Stop conditions

- Do not continue on a real-code dependency that is not merged into the
  applicable `dev`; use only an explicitly approved bounded mock or stop.
- Do not cross an unresolved POC, security, data-governance, migration, or
  shared-contract gate.
- Do not implement Flutter or React Stories from Carlos's loop.
- Do not change the canonical backlog merely to make the queue look green.
- Do not publish local loop merges to `origin` as part of this local setup.
