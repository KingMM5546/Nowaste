#!/usr/bin/env python3
"""Normal PR gate: feature -> dev -> staging -> main; branch rules must enforce it."""
import argparse
import sys

PREFIXES = ("feat/", "fix/", "chore/", "art/", "qa/", "docs/", "test/", "refactor/", "perf/", "hotfix/")

def validate(base: str, head: str) -> str:
    if base == "dev":
        if not head.startswith(PREFIXES):
            raise ValueError("dev only accepts a scoped feature/fix/art/QA/chore PR")
        return "feature -> dev"
    if base == "staging":
        if head != "dev":
            raise ValueError("staging only accepts PRs from dev")
        return "dev -> staging"
    if base == "main":
        if head != "staging":
            raise ValueError("main only accepts PRs from staging")
        return "staging -> main"
    raise ValueError(f"unexpected protected target: {base}")

def self_test() -> None:
    cases = [
        ("dev", "feat/first-street", True),
        ("dev", "art/recycler", True),
        ("dev", "main", False),
        ("staging", "dev", True),
        ("staging", "feat/first-street", False),
        ("main", "staging", True),
        ("main", "dev", False),
        ("main", "hotfix/urgent", False),
        ("unexpected", "dev", False),
    ]
    for base, head, allowed in cases:
        try:
            validate(base, head)
            result = True
        except ValueError:
            result = False
        if result != allowed:
            raise AssertionError(f"Bad routing policy: {head} -> {base}")
    print("NOWASTE_PROMOTION_TEST_OK: allow/deny matrix passes")

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--base")
    parser.add_argument("--head")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if not args.base or not args.head:
        parser.error("Both --base and --head are required")
    try:
        path = validate(args.base, args.head)
    except ValueError as exc:
        print("NOWASTE_PROMOTION_BLOCKED:", exc, file=sys.stderr)
        return 1
    print("NOWASTE_PROMOTION_OK:", path)
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
