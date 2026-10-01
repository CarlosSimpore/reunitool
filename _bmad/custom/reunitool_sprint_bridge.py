#!/usr/bin/env python3
"""Export Reunitool's canonical repo-ticket store to BMAD Loop sprint-status.

The initiative/epic tickets.toml files remain the source of truth. This bridge
creates only a BMAD Loop queue view; it does not create or rewrite stories.
The default `all` view mirrors canonical readiness. The bounded `carlos` view
orders his local implementation queue and permits only ticket-approved mocks
for outstanding peer work. Neither view changes canonical ticket state, and
agents still verify every real dependency during pre-flight. In BMAD Loop,
`backlog` is runnable, so planned work not selected by a view is `blocked`.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import tomllib
from pathlib import Path


PROJECT = Path(__file__).resolve().parents[2]
TICKETS_ROOT = PROJECT / "_bmad-output" / "delivery-reunitool-mvp"
BOARD = PROJECT / "_bmad-output" / "implementation-artifacts" / "sprint-status.yaml"
TICKETS_CLI = PROJECT / "_bmad" / "method" / "scripts" / "tickets.py"

# Carlos's local loop owns Core/Trust/Backend work, not Steve's Flutter or
# Jonas's React implementation. These tickets are explicitly client-surface
# stories (or require real capture handoff) even where Carlos is named as a
# reviewer/secondary lead in the shared delivery map.
CARLOS_EXCLUDED_REFS = {
    "1.8",   # shared three-surface shell integration
    "1.9",   # shared end-to-end Walking Skeleton integration
    "1.12",  # Steve / Flutter
    "1.13",  # Jonas / React
    "1.14",  # shared CI requires all three real workspace shells
    "3.7",   # real mobile capture handoff / POC-1 exit evidence
    "8.2",   # Jonas reconciliation UI with a paired command boundary
    "12.3",  # combined Web/Mobile My Actions surface
    "12.4",  # meeting action register surface
    "14.2",  # in-app inbox surface
}


def _read_toml(path: Path) -> dict:
    with path.open("rb") as handle:
        return tomllib.load(handle)


def _slug(value: str) -> str:
    text = value.lower()
    text = re.sub(r"[^a-z0-9]+", "-", text).strip("-")
    return text or "story"


def _json_value(value: str) -> str:
    # JSON strings are valid YAML scalars and keep quoting unambiguous.
    return json.dumps(value, ensure_ascii=False)


def _repo_status() -> dict[str, dict]:
    result = subprocess.run(
        [sys.executable, str(TICKETS_CLI), "--project-root", str(PROJECT), "status"],
        check=True,
        capture_output=True,
        text=True,
    )
    return json.loads(result.stdout)


def _ready_refs() -> set[str]:
    result = subprocess.run(
        [sys.executable, str(TICKETS_CLI), "--project-root", str(PROJECT), "next"],
        check=True,
        capture_output=True,
        text=True,
    )
    board = json.loads(result.stdout)
    return {row["ref"] for row in board.get("ready_to_start", [])}


def _status_for(row: dict, ready_refs: set[str]) -> str:
    state = row.get("state", "planned")
    status = row.get("status", "")
    if state == "done" or status == "done":
        return "done"
    if state == "dropped" or status == "dropped":
        return "dropped"
    if status == "awaiting-operator":
        return "awaiting-operator"
    if status in {"in-progress", "blocked"} or state == "in_progress":
        return "in-progress"
    if status in {"in-review", "built"} or state == "review":
        return "review"
    # `backlog` is an actionable BMAD Loop state, so it cannot represent a
    # planned-but-not-ready repo ticket. `tickets.py next` already verifies
    # every `after` prerequisite; do not reject a candidate merely because it
    # has dependencies once the repo store says they are accepted.
    if row.get("ref") in ready_refs:
        return "ready-for-dev"
    return "blocked"


def _ticket_rows() -> tuple[list[dict], dict[str, dict]]:
    initiative = _read_toml(TICKETS_ROOT / "tickets.toml")
    rows: list[dict] = []
    by_ref: dict[str, dict] = {}
    for epic in initiative.get("epic", []):
        epic_id = int(epic["id"])
        path = TICKETS_ROOT / epic["slug"] / "tickets.toml"
        for entry in _read_toml(path).get("entry", []):
            row = {**entry, "ref": f"{epic_id}.{entry['id']}", "epic_id": epic_id}
            rows.append(row)
            by_ref[row["ref"]] = row
    return rows, by_ref


def _has_explicit_mock(row: dict) -> bool:
    mock = str(row.get("mock", "")).strip().lower()
    return bool(mock) and not any(term in mock for term in ("not allowed", "not applicable", "n/a", "none"))


def _carlos_candidates(rows: list[dict]) -> list[dict]:
    candidates = []
    for row in rows:
        ref = row["ref"]
        stream = str(row.get("stream", "")).lower()
        has_carlos_ownership = (
            "carlos lead" in stream
            or "dev-a lead" in stream
            or stream.strip() == "carlos"
            or stream.startswith("carlos with")
            or "carlos integration driver" in stream
        )
        if has_carlos_ownership and ref not in CARLOS_EXCLUDED_REFS:
            candidates.append(row)
    return candidates


def _carlos_queue(rows: list[dict]) -> tuple[list[dict], set[str]]:
    """Return topologically ordered local-loop work and refs held by real gates.

    Queue readiness is not canonical ticket completion. Internal predecessors
    are dispatched first so their local loop merges can satisfy dependents;
    unresolved peer predecessors are allowed only for an explicit mock boundary.
    A production ticket behind a POC is never made actionable by this view.
    """
    all_rows, by_ref = _ticket_rows()
    by_ref.update({row["ref"]: row for row in rows})
    candidates = {row["ref"]: row for row in _carlos_candidates(all_rows)}

    # Only the named spike itself can be queued as a POC gate. Its consumers
    # remain blocked until the POC is accepted in the canonical ticket store.
    held_by_poc = {
        ref
        for ref, row in candidates.items()
        if not str(row.get("requires_poc", "no")).strip().lower().startswith("no")
        and row.get("requires_poc", "") != "this is the gate"
        and bool(row.get("requires_poc", ""))
    }
    runnable = set(candidates) - held_by_poc
    def dependencies(row: dict) -> list[str]:
        result = []
        for raw in row.get("after", []):
            result.append(str(raw) if isinstance(raw, str) else f"{row['epic_id']}.{raw}")
        return result

    def queued_dependencies(row: dict) -> set[str]:
        """Include Carlos ancestors behind mockable peer tickets for safe order."""
        found: set[str] = set()
        seen: set[str] = set()
        pending = list(dependencies(row))
        while pending:
            dep_ref = pending.pop()
            if dep_ref in seen:
                continue
            seen.add(dep_ref)
            if dep_ref in runnable:
                found.add(dep_ref)
                continue
            dep = by_ref.get(dep_ref)
            if dep is None:
                continue
            if dep_ref in held_by_poc:
                continue
            if not _has_explicit_mock(row):
                continue
            # A peer-owned dependency is not implemented here. Its explicitly
            # approved mock may be used, but Carlos-owned contract/domain
            # ancestors behind it still run first when they are in this queue.
            pending.extend(dependencies(dep))
        return found

    # Remove work whose only path through an outstanding predecessor is an
    # unapproved mock or a POC-gated story. Iterate to propagate those holds.
    changed = True
    while changed:
        changed = False
        for ref in sorted(tuple(runnable), key=lambda value: tuple(map(int, value.split(".")))):
            row = candidates[ref]
            for dep_ref in dependencies(row):
                if dep_ref in runnable or dep_ref not in by_ref:
                    continue
                dep = by_ref[dep_ref]
                dep_state = dep.get("state", dep.get("status", "planned"))
                if dep_state in {"done", "dropped"}:
                    continue
                if dep_ref in held_by_poc or not _has_explicit_mock(row):
                    runnable.remove(ref)
                    changed = True
                    break

    ordered: list[dict] = []
    remaining = set(runnable)
    while remaining:
        ready = [
            ref for ref in remaining
            if all(dep not in remaining for dep in queued_dependencies(candidates[ref]))
        ]
        if not ready:
            raise ValueError("Carlos local queue contains a dependency cycle")
        ready.sort(key=lambda value: tuple(map(int, value.split("."))))
        for ref in ready:
            ordered.append(candidates[ref])
            remaining.remove(ref)
    return ordered, held_by_poc | (set(candidates) - runnable)


def _existing_carlos_statuses() -> dict[str, str]:
    """Preserve loop-owned lifecycle states when regenerating its scoped view."""
    if not BOARD.is_file():
        return {}
    content = BOARD.read_text(encoding="utf-8")
    if "--scope carlos" not in content.splitlines()[0]:
        return {}
    states = {}
    for match in re.finditer(r"^  ([a-z0-9-]+): ([a-z-]+)", content, re.MULTILINE):
        states[match.group(1)] = match.group(2)
    return states


def render(scope: str = "all") -> str:
    initiative = _read_toml(TICKETS_ROOT / "tickets.toml")
    repo_board = _repo_status()
    by_ref = {row["ref"]: row for row in repo_board.get("tickets", [])}
    ready_refs = _ready_refs()
    rows, _ = _ticket_rows()
    if scope == "carlos":
        queue, held = _carlos_queue(rows)
        existing_statuses = _existing_carlos_statuses()
        queue_refs = {row["ref"] for row in queue}
        lines = [
            "# Generated by _bmad/custom/reunitool_sprint_bridge.py --scope carlos.",
            "# Local execution projection only; canonical ownership/dependencies remain in tickets.toml.",
            "# READY entries are Carlos Core/Trust/Backend work, ordered after in-queue predecessors.",
            "# External predecessors use only each ticket's explicit mock boundary; POC consumers stay blocked.",
            "# Excludes Steve's Flutter, Jonas's React, and shared real-capture handoff stories.",
            "development_status:",
        ]
        for row in queue:
            ref = row["ref"]
            repo_row = by_ref.get(ref, {})
            key = f"{row['epic_id']}-{row['id']}-{_slug(row['title'])}"
            status = _status_for(repo_row, ready_refs)
            if status == "blocked":
                status = "ready-for-dev"
            previous = existing_statuses.get(key)
            if previous in {"done", "dropped", "in-progress", "review", "awaiting-operator"}:
                status = previous
            lines.append(f"  {key}: {status}  # local execution view; canonical ticket lifecycle is separate")
        selected = {row["ref"] for row in _carlos_candidates(rows)}
        for row in rows:
            ref = row["ref"]
            if ref in queue_refs or ref not in selected:
                continue
            repo_row = by_ref.get(ref, {})
            if repo_row.get("state") == "dropped" or repo_row.get("status") == "dropped":
                continue
            key = f"{row['epic_id']}-{row['id']}-{_slug(row['title'])}"
            reason = "POC/real predecessor gate remains unresolved" if ref in held else "not in runnable local scope"
            lines.append(f"  {key}: blocked  # {reason}")
        return "\n".join(lines) + "\n"

    lines = [
        "# Generated by _bmad/custom/reunitool_sprint_bridge.py.",
        "# Canonical tickets and dependencies remain in delivery-reunitool-mvp/tickets.toml.",
        "# Only repo-store candidates whose prerequisites are accepted are ready-for-dev.",
        "development_status:",
    ]

    epics = initiative.get("epic", [])
    for epic in epics:
        epic_id = int(epic["id"])
        path = TICKETS_ROOT / epic["slug"] / "tickets.toml"
        breakdown = _read_toml(path)
        for entry in breakdown.get("entry", []):
            ref = f"{epic_id}.{entry['id']}"
            row = by_ref.get(ref)
            if row is None:
                raise ValueError(f"repo ticket store has no row for {ref} ({path})")
            if row.get("state") == "dropped" or row.get("status") == "dropped":
                continue  # dropped tickets are not runnable BMAD Loop stories
            key = f"{epic_id}-{entry['id']}-{_slug(entry['title'])}"
            status = _status_for(row, ready_refs)
            dep_note = ""
            if status == "blocked":
                dep_note = "  # repo-store state=planned; readiness/merge gate not satisfied"
            lines.append(f"  {key}: {status}{dep_note}")
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="write sprint-status.yaml")
    parser.add_argument("--check", action="store_true", help="check the existing file")
    parser.add_argument("--scope", choices=("all", "carlos"), default="all", help="queue projection")
    args = parser.parse_args()
    if args.write == args.check:
        parser.error("choose exactly one of --write or --check")

    expected = render(args.scope)
    if args.write:
        BOARD.parent.mkdir(parents=True, exist_ok=True)
        BOARD.write_text(expected, encoding="utf-8")
        print(f"wrote {BOARD.relative_to(PROJECT)}")
        return 0

    if not BOARD.is_file():
        print(f"missing {BOARD.relative_to(PROJECT)}", file=sys.stderr)
        return 1
    actual = BOARD.read_text(encoding="utf-8")
    if actual != expected:
        print("sprint-status.yaml differs from the current repo-ticket projection", file=sys.stderr)
        return 1
    print(f"OK: {BOARD.relative_to(PROJECT)} matches the current repo-ticket projection")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
