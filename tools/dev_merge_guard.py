#!/usr/bin/env python3
"""Fail-closed helper for AI-agent-owned GitHub PR merges into dev only.

Run from a trusted, current dev checkout; never from code in the PR under review.
Requires an authenticated GitHub CLI ("gh"). GitHub server branch rules remain
necessary to make this protocol enforceable against direct pushes/bypass.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys

REPOSITORY = "KingMM5546/Nowaste"
BASE_BRANCH = "dev"
MAX_CHANGED_FILES = 300
ALLOWED_HEAD_PREFIXES = (
    "feat/", "fix/", "chore/", "art/", "qa/", "docs/",
    "test/", "refactor/", "perf/", "hotfix/",
)
REQUIRED_WORKFLOWS = (
    "godot-validation.yml",
    "promotion-policy.yml",
    "attribution-policy.yml",
)
BLOCKING_LABELS = {
    "hold", "blocked", "do-not-merge", "needs-owner",
    "security-review", "release-only", "changes-requested",
}
PROTECTED_EXACT = {
    "AGENTS.md",
    "docs/ENVIRONMENTS.md",
    "docs/REVIEW_OWNERSHIP.md",
    "docs/BRANCH_PROTECTION.md",
    "docs/DEV_AUTOMERGE.md",
    "docs/ATTRIBUTION_POLICY.md",
    "docs/STUDIO_ORCHESTRATION.md",
    "docs/STUDIO_PILOT.md",
    "docs/STUDIO_LIVE_PILOT.md",
    "tests/test_studio_plan.py",
    "tests/test_studio_pilot.py",
    "tests/test_studio_live.py",
    "tools/dev_merge_guard.py",
    "tools/promotion_policy.py",
    "tools/check_attribution.py",
    "tools/studio_plan.py",
    "tools/studio_plan_schema.py",
    "tools/studio_pilot.py",
    "tools/studio_pilot_ledger.py",
    "tools/studio_live.py",
    "tools/studio_live_runtime.py",
    ".github/CODEOWNERS",
}
PROTECTED_PREFIXES = (".github/workflows/",)


def gh_api(path: str, *, method: str = "GET", fields: dict[str, str] | None = None) -> dict | list:
    args = ["gh", "api", "--method", method, "-H", "Accept: application/vnd.github+json"]
    for key, value in (fields or {}).items():
        args.extend(["-f", f"{key}={value}"])
    args.append(path)
    try:
        result = subprocess.run(args, text=True, capture_output=True, check=False)
    except FileNotFoundError as exc:
        raise RuntimeError('GitHub CLI "gh" is required and must be authenticated') from exc
    if result.returncode:
        raise RuntimeError(f"GitHub API failed for {path}: {result.stderr.strip()}")
    try:
        return json.loads(result.stdout)
    except ValueError as exc:
        raise RuntimeError(f"Invalid GitHub API JSON for {path}") from exc


def changed_pr_files(number: int) -> list[str]:
    names: list[str] = []
    for page in range(1, 5):
        data = gh_api(f"repos/{REPOSITORY}/pulls/{number}/files?per_page=100&page={page}")
        if not isinstance(data, list):
            raise RuntimeError("Changed-file API did not return a list")
        names.extend(item["filename"] for item in data)
        if len(names) > MAX_CHANGED_FILES:
            raise RuntimeError(f"PR touches over {MAX_CHANGED_FILES} files: owner review required")
        if len(data) < 100:
            return names
    raise RuntimeError("PR file pagination exceeded safety limit")


def latest_pr_review_states(reviews: list[dict]) -> dict[str, str]:
    states: dict[str, str] = {}
    for review in sorted(reviews, key=lambda r: (r.get("submitted_at") or "", r.get("id", 0))):
        state = review.get("state")
        login = (review.get("user") or {}).get("login")
        if state in ("APPROVED", "CHANGES_REQUESTED") and login:
            states[login] = state
    return states


def decide(
    pr: dict,
    comparison: dict,
    changed: list[str],
    workflow_runs: dict[str, list[dict]],
    reviews: list[dict],
) -> list[str]:
    """Pure validation used by real PR checks and self-tests."""
    errors: list[str] = []
    number = pr.get("number")
    base = pr.get("base") or {}
    head = pr.get("head") or {}
    head_repo = head.get("repo") or {}
    head_sha = head.get("sha")
    head_ref = head.get("ref", "")
    if pr.get("state") != "open" or pr.get("merged_at") or pr.get("draft"):
        errors.append("PR must be open, non-draft and not already merged")
    if base.get("ref") != BASE_BRANCH:
        errors.append("PR must target dev only; staging/main require the human owner")
    if not head_ref.startswith(ALLOWED_HEAD_PREFIXES):
        errors.append("Head must use a scoped feature/art/QA/fix branch prefix")
    if head_ref in ("dev", "staging", "main"):
        errors.append("Environment branches cannot be self-merged")
    if head_repo.get("full_name", "").lower() != REPOSITORY.lower():
        errors.append("Forked or external PRs cannot self-merge")
    if not isinstance(head_sha, str) or not re.fullmatch(r"[a-f0-9]{40}", head_sha):
        errors.append("PR head SHA is invalid")
    if pr.get("mergeable") is not True or pr.get("mergeable_state") != "clean":
        errors.append("GitHub must report mergeable=true and mergeable_state=clean")
    if not re.match(r"^\[[A-Za-z][A-Za-z0-9 -]*\]\s+", pr.get("title", "")):
        errors.append("AI PR title requires an explicit [Role] prefix")
    for label in pr.get("labels", []):
        if label.get("name", "").lower() in BLOCKING_LABELS:
            errors.append(f"Blocking label: {label.get('name')}")
    if comparison.get("status") != "ahead" or comparison.get("behind_by") != 0:
        errors.append("PR must contain current dev, not be stale or diverged")
    if not isinstance(comparison.get("ahead_by"), int) or comparison["ahead_by"] <= 0:
        errors.append("PR needs at least one commit ahead of dev")
    if (comparison.get("base_commit") or {}).get("sha") != base.get("sha"):
        errors.append("Compared base SHA differs from current PR base SHA")
    if not changed:
        errors.append("PR has no changed files")
    for filename in changed:
        if filename in PROTECTED_EXACT or filename.startswith(PROTECTED_PREFIXES):
            errors.append(f"Protected workflow/governance file needs owner approval: {filename}")
    blocked_reviews = [who for who, state in latest_pr_review_states(reviews).items()
                       if state == "CHANGES_REQUESTED"]
    if blocked_reviews:
        errors.append(f"Unresolved review changes requested by: {', '.join(blocked_reviews)}")
    for workflow in REQUIRED_WORKFLOWS:
        valid = [
            run for run in workflow_runs.get(workflow, [])
            if run.get("head_sha") == head_sha
            and run.get("head_branch") == head_ref
            and run.get("event") == "pull_request"
            # GitHub sometimes returns an empty pull_requests array for valid
            # PR workflow runs; bind by SHA, branch, event, creation time and
            # the unique open PR for that branch instead.
            and run.get("created_at", "") >= pr.get("created_at", "")
            and (not run.get("pull_requests")
                 or any(item.get("number") == number
                        for item in run.get("pull_requests", [])))
        ]
        if not valid:
            errors.append(f"No exact-head pull_request CI run found for {workflow}")
            continue
        latest = max(valid, key=lambda run: (
            run.get("created_at", ""), run.get("run_attempt", 0), run.get("id", 0)
        ))
        if latest.get("status") != "completed" or latest.get("conclusion") != "success":
            errors.append(
                f"Latest {workflow} run is not successful: "
                f"{latest.get('status')}/{latest.get('conclusion')}"
            )
    return errors


def fetch_snapshot(number: int) -> tuple[dict, dict, list[str], dict[str, list[dict]], list[dict]]:
    pr = gh_api(f"repos/{REPOSITORY}/pulls/{number}")
    if not isinstance(pr, dict):
        raise RuntimeError("Unexpected pull-request data")
    base_ref = (pr.get("base") or {}).get("ref")
    head_ref = (pr.get("head") or {}).get("ref")
    if base_ref != BASE_BRANCH or not head_ref or not head_ref.startswith(ALLOWED_HEAD_PREFIXES):
        raise RuntimeError("Non-dev or unscoped PR; refused before fetching additional data")
    matches = gh_api(
        f"repos/{REPOSITORY}/pulls?state=open&head={REPOSITORY.split('/')[0]}:{head_ref}&per_page=100"
    )
    if not isinstance(matches, list) or len(matches) != 1 or matches[0].get("number") != number:
        raise RuntimeError("Head branch must have exactly one open pull request")
    comparison = gh_api(f"repos/{REPOSITORY}/compare/{BASE_BRANCH}...{head_ref}")
    changed = changed_pr_files(number)
    reviews = gh_api(f"repos/{REPOSITORY}/pulls/{number}/reviews?per_page=100")
    if not isinstance(reviews, list) or len(reviews) >= 100:
        raise RuntimeError("Review history incomplete; owner review required")
    sha = (pr.get("head") or {}).get("sha", "")
    workflows: dict[str, list[dict]] = {}
    for workflow in REQUIRED_WORKFLOWS:
        data = gh_api(
            f"repos/{REPOSITORY}/actions/workflows/{workflow}/runs"
            f"?head_sha={sha}&event=pull_request&per_page=100"
        )
        if not isinstance(data, dict) or not isinstance(data.get("workflow_runs"), list):
            raise RuntimeError(f"Workflow API returned invalid data for {workflow}")
        if data.get("total_count", 0) > 100:
            raise RuntimeError(f"Too many {workflow} runs; require independent review")
        workflows[workflow] = data["workflow_runs"]
    return pr, comparison, changed, workflows, reviews


def self_test() -> int:
    sha = "a" * 40
    pr = {
        "number": 81, "state": "open", "draft": False, "merged_at": None,
        "title": "[Dev] Add component", "mergeable": True, "mergeable_state": "clean",
        "created_at": "2026-12-02T00:00:00Z",
        "base": {"ref": "dev", "sha": "b" * 40},
        "head": {"ref": "feat/clean", "sha": sha,
                 "repo": {"full_name": REPOSITORY}},
        "labels": [],
    }
    comp = {"status": "ahead", "behind_by": 0, "ahead_by": 1,
            "base_commit": {"sha": "b" * 40}}
    run = {
        "head_sha": sha, "head_branch": "feat/clean", "event": "pull_request",
        "pull_requests": [{"number": 81}], "status": "completed",
        "conclusion": "success", "created_at": "2026-12-03T00:00:00Z",
        "run_attempt": 1, "id": 5,
    }
    good = {name: [run.copy()] for name in REQUIRED_WORKFLOWS}
    if decide(pr, comp, ["scenes/props/test.tscn"], good, []):
        raise AssertionError("Clean, current, checked dev PR should pass")
    def reject(p=pr, c=comp, files=None, runs=good, reviews=None):
        if not decide(p, c, ["scenes/main.tscn"] if files is None else files,
                      runs, [] if reviews is None else reviews):
            raise AssertionError("Unsafe PR was not rejected")
    reject(p={**pr, "base": {"ref": "main", "sha": "b" * 40}})
    reject(p={**pr, "draft": True})
    reject(p={**pr, "mergeable": False})
    reject(p={**pr, "labels": [{"name": "needs-owner"}]})
    reject(p={**pr, "head": {**pr["head"], "repo": {"full_name": "evil/fork"}}})
    reject(c={**comp, "behind_by": 1, "status": "diverged"})
    reject(files=[".github/workflows/fail.yml"])
    reject(files=["AGENTS.md"])
    reject(files=["tools/studio_plan.py"])
    reject(files=["tools/studio_pilot.py"])
    reject(files=["tools/studio_live.py"])
    reject(runs={**good, "godot-validation.yml": []})
    reject(runs={**good, "promotion-policy.yml":
                 [{**run, "conclusion": "failure"}]})
    reject(runs={**good, "attribution-policy.yml":
                 [{**run, "pull_requests": [{"number": 99}]}]})
    reject(reviews=[{"state": "CHANGES_REQUESTED", "submitted_at": "2026-12-03T01:00:00Z",
                     "user": {"login": "reviewer"}, "id": 1}])
    print("NOWASTE_DEV_MERGE_GUARD_OK: allowed and blocked cases verified")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pr", type=int, help="GitHub PR number")
    parser.add_argument("--merge", action="store_true", help="Merge if and only if all gates pass")
    parser.add_argument("--self-test", action="store_true", help="Run offline guard tests")
    args = parser.parse_args()
    if args.self_test:
        return self_test()
    if args.pr is None or args.pr <= 0:
        parser.error("--pr must be a positive pull request number")
    try:
        pr, comp, changed, runs, reviews = fetch_snapshot(args.pr)
        problems = decide(pr, comp, changed, runs, reviews)
        if problems:
            for problem in problems:
                print("NOWASTE_DEV_MERGE_BLOCKED:", problem, file=sys.stderr)
            return 2
        head_sha = pr["head"]["sha"]
        base_sha = pr["base"]["sha"]
        print(f"NOWASTE_DEV_MERGE_READY: PR #{args.pr}, head {head_sha}, dev {base_sha}")
        if not args.merge:
            print("DRY RUN: pass --merge to merge this PR into dev")
            return 0

        # Revalidate because another agent could have advanced dev between checks.
        refreshed = gh_api(f"repos/{REPOSITORY}/pulls/{args.pr}")
        if (refreshed.get("head", {}).get("sha") != head_sha or
                refreshed.get("base", {}).get("sha") != base_sha):
            raise RuntimeError("Head or dev branch advanced; resync and rerun checks")
        result = gh_api(
            f"repos/{REPOSITORY}/pulls/{args.pr}/merge", method="PUT",
            fields={"sha": head_sha, "merge_method": "merge"},
        )
        if not isinstance(result, dict) or result.get("merged") is not True:
            raise RuntimeError("GitHub did not confirm the merge")
        print(f"NOWASTE_DEV_MERGED: PR #{args.pr}, merge SHA {result.get('sha')}")
        print("Next: verify post-merge dev CI; revert via PR if it breaks.")
        return 0
    except (RuntimeError, KeyError, TypeError, ValueError) as exc:
        print("NOWASTE_DEV_MERGE_BLOCKED:", str(exc), file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
