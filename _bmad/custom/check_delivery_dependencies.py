#!/usr/bin/env python3
"""Read-only, fail-closed BMAD dependency check against origin/dev.

Run after `git fetch origin`. Record integration_method (`pull-request` or
`loop-direct-push`) and integration_commit in an accepted predecessor's BMAD
plan. PR entries additionally require integration_pr and
integration_pr_merged: true; direct loop pushes require the recorded commit to
be present in origin/dev. Use --verify-github for PRs when `gh` is authenticated.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import tomllib
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
INITIATIVE = PROJECT_ROOT / "_bmad-output" / "delivery-reunitool-mvp"
TICKETS = PROJECT_ROOT / "_bmad" / "method" / "scripts" / "tickets.py"
COMMIT_RE = re.compile(r"^[0-9a-fA-F]{7,40}$")


def run(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(args, cwd=PROJECT_ROOT, text=True, capture_output=True, check=False)


def find_ticket(ref: str) -> dict:
    result = run(sys.executable, str(TICKETS), "--project-root", str(PROJECT_ROOT), "find", str(INITIATIVE), ref)
    if result.returncode:
        raise RuntimeError(result.stdout.strip() or result.stderr.strip() or f"Cannot find {ref}")
    return json.loads(result.stdout)


def plan_frontmatter(path: str) -> dict[str, str]:
    target = Path(path)
    if not target.is_file():
        return {}
    lines = target.read_text(encoding="utf-8").splitlines()
    if not lines or lines[0].strip() != "---":
        return {}
    values: dict[str, str] = {}
    for line in lines[1:]:
        if line.strip() == "---":
            break
        if ":" in line and not line.startswith((" ", "\t")):
            key, value = line.split(":", 1)
            values[key.strip()] = value.strip().strip("'\"")
    return values


def entry_mock_policy(ticket: dict) -> str:
    source = Path(ticket["epic_file"]).parent / "tickets.toml"
    for entry in tomllib.loads(source.read_text(encoding="utf-8")).get("entry", []):
        if entry["id"] == ticket["id"]:
            return str(entry.get("mock", ""))
    return ""


def github_pr_merged(pr: str, expected_commit: str) -> tuple[bool, str]:
    try:
        result = run("gh", "pr", "view", pr, "--json", "mergedAt,baseRefName,mergeCommit")
    except OSError as exc:
        return False, f"GitHub PR state unavailable: {exc}"
    if result.returncode:
        return False, "GitHub PR state unavailable: " + (result.stderr.strip() or result.stdout.strip())
    try:
        info = json.loads(result.stdout)
        merged = info.get("mergedAt") is not None
        base_ok = info.get("baseRefName") == "dev"
        actual_commit = (info.get("mergeCommit") or {}).get("oid", "")
        commit_ok = bool(actual_commit) and (
            actual_commit.startswith(expected_commit) or expected_commit.startswith(actual_commit)
        )
        return merged and base_ok and commit_ok, f"merged={merged}; base={info.get('baseRefName')}; merge SHA={actual_commit}"
    except (ValueError, TypeError) as exc:
        return False, f"Cannot parse GitHub PR state: {exc}"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ticket", help="BMAD reference such as 4.1")
    parser.add_argument("--verify-github", action="store_true", help="also verify merged PR using authenticated gh")
    args = parser.parse_args()

    remote = run("git", "rev-parse", "--verify", "refs/remotes/origin/dev")
    if remote.returncode:
        print(json.dumps({"error": "origin/dev not found; run git fetch origin first"}, ensure_ascii=False))
        return 2

    try:
        ticket = find_ticket(args.ticket)
        current_epic = args.ticket.split(".", 1)[0]
        results = []
        for raw in ticket.get("after", []):
            ref = str(raw) if isinstance(raw, str) else f"{current_epic}.{raw}"
            predecessor = find_ticket(ref)
            meta = plan_frontmatter(predecessor["plan"])
            accepted = predecessor.get("status") == "done"
            method = meta.get("integration_method", "pull-request")
            pr = meta.get("integration_pr", "")
            commit = meta.get("integration_commit", "")
            attested = meta.get("integration_pr_merged", "").lower() == "true"
            ancestor = bool(COMMIT_RE.fullmatch(commit)) and run(
                "git", "merge-base", "--is-ancestor", commit, "refs/remotes/origin/dev"
            ).returncode == 0
            live_ok = True
            live_detail = "fetched origin/dev ancestry verified"
            if method == "loop-direct-push":
                attested = bool(accepted and ancestor)
                live_detail = "direct-push commit must be present in freshly fetched origin/dev"
            elif method != "pull-request":
                live_ok = False
                live_detail = f"unsupported integration_method: {method}"
            elif args.verify_github:
                live_ok, live_detail = github_pr_merged(pr, commit) if pr else (False, "No integration_pr recorded")
            elif accepted and pr and attested and ancestor:
                live_detail = "not requested; stored PR attestation plus fetched origin/dev ancestry"
            merged = bool(accepted and (method == "loop-direct-push" or pr) and attested and ancestor and live_ok)
            results.append(
                {
                    "ticket": ref,
                    "verdict": "DEPENDENCY MERGED INTO DEV" if merged else "DEPENDENCY NOT READY",
                    "bmad_status": predecessor.get("status") or "planned",
                    "integration_pr": pr or None,
                    "integration_method": method,
                    "integration_commit": commit or None,
                    "integration_attested": attested,
                    "commit_in_origin_dev": ancestor,
                    "github_check": live_detail,
                }
            )
        all_merged = all(row["verdict"] == "DEPENDENCY MERGED INTO DEV" for row in results)
        mock = entry_mock_policy(ticket)
        mock_candidate = bool(mock) and any(
            word in mock.lower() for word in ("allowed", "required", "fake", "mock", "contract-bound")
        )
        print(
            json.dumps(
                {
                    "ticket": args.ticket,
                    "origin_dev": remote.stdout.strip(),
                    "dependencies": results,
                    "ready_for_real_code_dependencies": all_merged,
                    "mock_policy": mock,
                    "mock_review_required": not all_merged and mock_candidate,
                    "warning": "Run git fetch origin first; verify POC, GitHub PR, contract/migration and DoR separately. A mock candidate is not automatic approval.",
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return 0 if all_merged else 2
    except (OSError, KeyError, RuntimeError, ValueError) as exc:
        print(json.dumps({"error": str(exc)}, ensure_ascii=False))
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
