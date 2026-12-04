#!/usr/bin/env python3
"""NoWaste title attribution grammar. This validates syntax, not human identity."""
import argparse
import re
import sys

ROLES = ("Art", "Dev", "QA", "Design", "Project Manager", "Research", "Audio",
         "Cinematic", "Release", "Security")
ROLE_REGEX = re.compile(r"^\[(?:" + "|".join(map(re.escape, ROLES)) + r")\] \S")
OWNER_REGEX = re.compile(r"^\* \S")


def validate(title: str) -> str:
    if not isinstance(title, str) or not title.strip():
        raise ValueError("Title must be nonempty")
    if ROLE_REGEX.match(title):
        return "role-tagged AI"
    if OWNER_REGEX.match(title):
        return "owner-starred"
    roles = ", ".join(f"[{role}]" for role in ROLES)
    raise ValueError(f"Title must begin with an approved role ({roles}), "
                     "or '* ' for the human owner")


def self_test() -> None:
    samples = [
        ("[Art] Build the recycler", True),
        ("[Dev] Fix street geometry", True),
        ("[QA] Check collision", True),
        ("[Design] Set visual direction", True),
        ("[Project Manager] Plan the next Dev build", True),
        ("[Research] Verify references", True),
        ("[Audio] Add recycler sounds", True),
        ("[Cinematic] Draft the opening timing", True),
        ("[Release] Promote staging", True),
        ("[Security] Review rules", True),
        ("* Approved staging candidate", True),
        ("[AI] Fix everything", False),
        ("[ART] Wrong case", False),
        ("[Producer] Retired role on a new submission", False),
        ("[Project manager] Wrong case", False),
        ("[Project  Manager] Extra space inside the role", False),
        ("[Project Manager]Missing separator", False),
        ("[Project Manager] ", False),
        ("[Dev] ", False),
        ("Milestone 1", False),
        ("[Dev]No space", False),
        ("  [QA] Leading spaces", False),
        ("* ", False),
        ("", False),
    ]
    for title, expected in samples:
        try:
            validate(title)
            result = True
        except ValueError:
            result = False
        if result != expected:
            raise AssertionError("Attribution case failed: " + repr(title))
    print("NOWASTE_ATTRIBUTION_TEST_OK: role and owner cases validated")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--title")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if args.title is None:
        parser.error("Specify --title or --self-test")
    try:
        result = validate(args.title)
    except ValueError as exc:
        print("NOWASTE_ATTRIBUTION_FAIL:", exc, file=sys.stderr)
        return 1
    print("NOWASTE_ATTRIBUTION_OK:", result)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
