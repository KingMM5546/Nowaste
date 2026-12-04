"""Validate and normalize the version 1 NoWaste studio snapshot."""

import hashlib
import json
import re
from graphlib import CycleError, TopologicalSorter

from .check_attribution import ROLES
from .dev_merge_guard import REPOSITORY

OWNER_ID = 364495736
GATE_ISSUES = {1: 29, 2: 43, 3: 54}
# Existing game milestones in docs/ROADMAP.md give these issues a minimum gate.
GATE_FLOORS = ((range(30, 44), 2), (range(44, 55), 3), (range(55, 62), 4))
TASK_STATES = {"queued", "held", "active", "review", "accepted"}
TARGETS = {"dev", "staging", "main"}
SECURITY_HOLDS = {"owner_hold", "security_review", "protected_diff"}
REQUIRED_CHECKS = ("validate", "verify_provenance", "verify_role")
SCOPE_KEYS = (
    "issue", "role", "priority", "gate", "kind", "objective", "depends_on",
    "write_paths", "excluded_paths", "acceptance", "target_ref",
)
COMMENT = re.compile(
    rf"https://github\.com/{re.escape(REPOSITORY)}/issues/([1-9][0-9]*)"
    r"#issuecomment-[1-9][0-9]*"
)
ACTION_RUN = re.compile(rf"https://github\.com/{re.escape(REPOSITORY)}/actions/runs/[1-9][0-9]*")
PATH_COMPONENT = re.compile(r"[A-Za-z0-9_. -]+")
WINDOWS_DEVICES = {"con", "prn", "aux", "nul"} | {
    f"{prefix}{number}" for prefix in ("com", "lpt") for number in range(10)
}


def fail(location, message):
    raise ValueError(f"{location}: {message}")


def fields(value, expected, location):
    if not isinstance(value, dict):
        fail(location, "expected an object")
    missing = sorted(set(expected) - value.keys())
    extra = sorted(value.keys() - set(expected))
    if missing or extra:
        fail(location, f"missing fields {missing}; unknown fields {extra}")
    return value


def array(value, location):
    if not isinstance(value, list):
        fail(location, "expected an array")
    return value


def integer(value, minimum, maximum, location):
    if type(value) is not int or not minimum <= value <= maximum:
        fail(location, f"expected an integer from {minimum} to {maximum}")
    return value


def issue_number(value, location):
    return integer(value, 1, 2**31 - 1, location)


def nonempty(value, location):
    if not isinstance(value, str) or not value.strip() or value != value.strip():
        fail(location, "expected a nonempty string without outer whitespace")
    return value


def hex_id(value, length, location):
    if not isinstance(value, str) or not re.fullmatch(rf"[0-9a-f]{{{length}}}", value):
        fail(location, f"expected {length} lowercase hexadecimal characters")
    return value


def evidence(value, location, issue=None):
    match = COMMENT.fullmatch(nonempty(value, location))
    if not match or (issue is not None and match[1] != str(issue)):
        fail(location, "expected a same-repository GitHub issue comment URL")
    return value


def unique(values, location):
    seen = set()
    for value in values:
        if value in seen:
            fail(location, f"duplicate value {value!r}")
        seen.add(value)
    return values


def paths_overlap(left, right):
    return left == right or left.startswith(right + "/") or right.startswith(left + "/")


def normalize_paths(value, location):
    paths = []
    for raw_path in array(value, location):
        parts = nonempty(raw_path, location).lower().split("/")
        for part in parts:
            if (not PATH_COMPONENT.fullmatch(part) or part.startswith(" ")
                    or part.endswith((" ", "."))
                    or part.split(".")[0] in WINDOWS_DEVICES or part == ".git"):
                fail(location, f"unsafe or non-portable path {raw_path!r}")
        paths.append("/".join(parts))
    return sorted(unique(paths, location))


def read_task(value, location):
    value = fields(value, (*SCOPE_KEYS, "state", "completion", "security_hold", "pr"), location)
    task = dict(value)
    task["issue"] = issue_number(value["issue"], f"{location}.issue")
    location = f"task #{task['issue']}"
    for key, choices in (("role", ROLES), ("kind", ("standard", "governance", "security")),
                         ("state", TASK_STATES), ("target_ref", TARGETS)):
        if nonempty(value[key], f"{location}.{key}") not in choices:
            fail(f"{location}.{key}", "unrecognized value")
    integer(value["priority"], 0, 3, f"{location}.priority")
    integer(value["gate"], 0, 4, f"{location}.gate")
    nonempty(value["objective"], f"{location}.objective")
    task["depends_on"] = sorted(unique([
        issue_number(dependency, f"{location}.depends_on")
        for dependency in array(value["depends_on"], f"{location}.depends_on")
    ], f"{location}.depends_on"))
    for key in ("write_paths", "excluded_paths"):
        task[key] = normalize_paths(value[key], f"{location}.{key}")
    for owned in task["write_paths"]:
        for excluded in task["excluded_paths"]:
            if paths_overlap(owned, excluded):
                fail(location, f"write path {owned!r} overlaps exclusion {excluded!r}")
    task["acceptance"] = [nonempty(check, f"{location}.acceptance") for check in
                          array(value["acceptance"], f"{location}.acceptance")]
    if not task["acceptance"]:
        fail(f"{location}.acceptance", "provide at least one acceptance check")
    hold = task["security_hold"]
    if hold is not None and nonempty(hold, f"{location}.security_hold") not in SECURITY_HOLDS:
        fail(f"{location}.security_hold", "unrecognized hold")
    task["pr"] = read_pr(value["pr"], f"{location}.pr")
    if task["state"] == "accepted":
        completion = fields(value["completion"], ("dev_sha", "qa_evidence"),
                            f"{location}.completion")
        hex_id(completion["dev_sha"], 40, f"{location}.completion.dev_sha")
        evidence(completion["qa_evidence"], f"{location}.completion.qa_evidence")
    elif value["completion"] is not None:
        fail(f"{location}.completion", "use null until the task is accepted")
    return task


def read_pr(value, location):
    if value is None:
        return None
    value = fields(value, ("number", "base_ref", "base_sha", "head_sha", "head_repository",
                           "head_includes_base", "checks"), location)
    issue_number(value["number"], f"{location}.number")
    if nonempty(value["base_ref"], f"{location}.base_ref") not in TARGETS:
        fail(f"{location}.base_ref", "unrecognized base branch")
    nonempty(value["head_repository"], f"{location}.head_repository")
    if type(value["head_includes_base"]) is not bool:
        fail(f"{location}.head_includes_base", "expected a boolean from the GitHub comparison")
    for key in ("base_sha", "head_sha"):
        hex_id(value[key], 40, f"{location}.{key}")
    checks = {}
    for check in array(value["checks"], f"{location}.checks"):
        check = fields(check, ("name", "head_sha", "event", "status", "run_url"), f"{location}.checks")
        name = nonempty(check["name"], f"{location}.checks.name")
        if name not in REQUIRED_CHECKS or name in checks:
            fail(f"{location}.checks", f"unexpected or duplicate check {name!r}")
        hex_id(check["head_sha"], 40, f"{location}.checks.head_sha")
        nonempty(check["event"], f"{location}.checks.event")
        if nonempty(check["status"], f"{location}.checks.status") not in (
            "success", "pending", "failure", "skipped"
        ):
            fail(f"{location}.checks.status", "unrecognized status")
        run_url(check["run_url"], f"{location}.checks.run_url")
        checks[name] = check
    return {**value, "checks": checks}


def read_approvals(values, subject, revision_field, length):
    location = f"{subject}_approvals"
    approvals = {}
    for value in array(values, location):
        value = fields(value, (subject, revision_field, "owner_id", "evidence"), location)
        if subject == "gate":
            key = integer(value[subject], 1, 3, f"{location}.{subject}")
            evidence_issue = GATE_ISSUES[key]
        else:
            key = issue_number(value[subject], f"{location}.{subject}")
            evidence_issue = key
        if key in approvals:
            fail(location, f"duplicate approval for {subject} {key}")
        if type(value["owner_id"]) is not int or value["owner_id"] != OWNER_ID:
            fail(location, "approval record must identify the Creative Director")
        evidence(value["evidence"], f"{location}.evidence", issue=evidence_issue)
        hex_id(value[revision_field], length, f"{location}.{revision_field}")
        approvals[key] = value
    return approvals


def reject_duplicate_keys(pairs):
    values = {}
    for key, value in pairs:
        if key in values:
            fail("JSON", f"duplicate property {key!r}")
        values[key] = value
    return values


def read_dev_validation(value):
    if value is None:
        return None
    location = "dev_validation"
    value = fields(value, ("dev_sha", "status", "run_url"), location)
    hex_id(value["dev_sha"], 40, f"{location}.dev_sha")
    if nonempty(value["status"], f"{location}.status") not in ("success", "pending", "failure"):
        fail(f"{location}.status", "unrecognized status")
    run_url(value["run_url"], f"{location}.run_url")
    return value


def run_url(value, location):
    if not ACTION_RUN.fullmatch(nonempty(value, location)):
        fail(location, "expected a same-repository GitHub Actions run URL")


def parse_snapshot(raw):
    snapshot = fields(json.loads(raw, object_pairs_hook=reject_duplicate_keys), (
        "schema_version", "repository", "base_ref", "dev_sha", "dev_validation", "max_in_flight", "tasks",
        "issue_approvals", "gate_approvals",
    ), "snapshot")
    integer(snapshot["schema_version"], 1, 1, "schema_version")
    if snapshot["repository"] != REPOSITORY or snapshot["base_ref"] != "dev":
        fail("snapshot", f"repository and base_ref must be {REPOSITORY} and dev")
    hex_id(snapshot["dev_sha"], 40, "dev_sha")
    dev_validation = read_dev_validation(snapshot["dev_validation"])
    capacity = integer(snapshot["max_in_flight"], 0, 100, "max_in_flight")
    tasks = {}
    for index, value in enumerate(array(snapshot["tasks"], "tasks")):
        task = read_task(value, f"tasks[{index}]")
        if task["issue"] in tasks:
            fail("tasks", f"duplicate issue #{task['issue']}")
        tasks[task["issue"]] = task
    graph = {issue: task["depends_on"] for issue, task in sorted(tasks.items())}
    try:
        TopologicalSorter(graph).prepare()
    except CycleError as exc:
        cycle = " -> ".join(f"#{issue}" for issue in exc.args[1])
        fail("tasks", f"dependency cycle {cycle}")
    issue_approvals = read_approvals(snapshot["issue_approvals"], "issue", "scope_sha256", 64)
    gate_approvals = read_approvals(snapshot["gate_approvals"], "gate", "accepted_dev_sha", 40)
    for issue in sorted(issue_approvals.keys() - tasks.keys()):
        fail("issue_approvals", f"approval for unknown issue #{issue}")
    unique([task["pr"]["number"] for task in tasks.values() if task["pr"]], "PR assignments")
    return snapshot["dev_sha"], dev_validation, capacity, tasks, issue_approvals, gate_approvals


def scope_digest(task):
    scope = {key: task[key] for key in SCOPE_KEYS}
    return canonical_digest(scope)


def minimum_gate(issue):
    return next((gate for issues, gate in GATE_FLOORS if issue in issues), 0)


def canonical_digest(value):
    canonical = json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True)
    return hashlib.sha256(canonical.encode("ascii")).hexdigest()
