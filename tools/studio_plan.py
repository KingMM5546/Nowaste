"""Print an offline studio plan with python -B -m tools.studio_plan SNAPSHOT.json."""

import argparse
import json
import sys
from pathlib import Path

from .dev_merge_guard import PROTECTED_EXACT, PROTECTED_PREFIXES
from .studio_plan_schema import (
    GATE_ISSUES, REPOSITORY, REQUIRED_CHECKS, canonical_digest, minimum_gate, parse_snapshot, paths_overlap,
    scope_digest,
)

RESERVED = {"active", "review"}
WORKFLOWS = ".github/workflows"
PROTECTED = {path.lower() for path in PROTECTED_EXACT} | {
    path.rstrip("/").lower() for path in PROTECTED_PREFIXES
}


def path_conflicts(task, reservations):
    conflicts = []
    for issue, reserved in sorted(reservations.items()):
        if issue == task["issue"]:
            continue
        for path in task["write_paths"]:
            for reserved_path in reserved["write_paths"]:
                if paths_overlap(path, reserved_path):
                    conflicts.append({"issue": issue, "path": path, "reserved_path": reserved_path})
    return conflicts


def task_requirements(task, digest, issue_approvals, gate_approvals):
    approval = issue_approvals.get(task["issue"])
    scope = "missing"
    if approval is not None:
        scope = "recorded" if approval["scope_sha256"] == digest else "stale"
    gates = []
    for gate in range(1, max(task["gate"], minimum_gate(task["issue"]))):
        record = gate_approvals.get(gate)
        gates.append({
            "gate": gate,
            "issue": GATE_ISSUES[gate],
            "status": "recorded" if record else "missing",
            "evidence": record["evidence"] if record else None,
            "accepted_dev_sha": record["accepted_dev_sha"] if record else None,
        })
    protected_scope = any(paths_overlap(path, protected) for path in task["write_paths"]
                          for protected in PROTECTED)
    return {
        "owner_scope": {"status": scope, "evidence": approval["evidence"] if approval else None},
        "owner_gate_approvals": gates,
        "owner_review_and_merge": task["kind"] != "standard" or protected_scope,
    }


def dev_blockers(dev_sha, validation, reservation_conflicts):
    blockers = []
    if validation is None:
        blockers.append({"reason": "dev_validation_missing"})
    elif validation["dev_sha"] != dev_sha:
        blockers.append({"reason": "dev_validation_stale"})
    elif validation["status"] != "success":
        blockers.append({"reason": f"dev_validation_{validation['status']}"})
    if reservation_conflicts:
        blockers.append({"reason": "existing_reservation_conflicts"})
    return blockers


def task_blockers(task, tasks, requirements, conflicts):
    blockers = []
    if task["state"] == "held":
        blockers.append({"reason": "held"})
    scope = requirements["owner_scope"]["status"]
    if scope != "recorded":
        blockers.append({"reason": f"owner_scope_{scope}"})
    for gate in requirements["owner_gate_approvals"]:
        if gate["status"] == "missing":
            blockers.append({"reason": "owner_gate_approval_missing",
                             "gate": gate["gate"], "issue": gate["issue"]})
    floor = minimum_gate(task["issue"])
    if task["gate"] < floor:
        blockers.append({"reason": "gate_classification_understated", "minimum_gate": floor})
    for dependency in task["depends_on"]:
        previous = tasks.get(dependency)
        if previous is None:
            blockers.append({"reason": "dependency_missing", "issue": dependency})
        elif previous["state"] != "accepted":
            blockers.append({"reason": "dependency_not_accepted", "issue": dependency})
    if task["target_ref"] != "dev":
        blockers.append({"reason": "target_ref_out_of_scope", "target_ref": task["target_ref"]})
    if task["security_hold"]:
        blockers.append({"reason": "security_hold", "hold": task["security_hold"]})
    for path in task["write_paths"]:
        if paths_overlap(path, WORKFLOWS):
            blockers.append({"reason": "workflow_write_out_of_scope", "path": path})
    blockers.extend({"reason": "path_conflict", **conflict} for conflict in conflicts)
    return blockers


def pr_blockers(task, dev_sha):
    pr = task["pr"]
    if pr is None:
        if task["state"] == "review" and task["write_paths"]:
            return [{"reason": "pr_evidence_missing"}]
        return []
    blockers = []
    if pr["base_ref"] != "dev" or pr["head_repository"].casefold() != REPOSITORY.casefold():
        blockers.append({"reason": "pr_route_out_of_scope", "pr": pr["number"]})
    if pr["base_sha"] != dev_sha or not pr["head_includes_base"]:
        blockers.append({"reason": "pr_base_stale", "pr": pr["number"]})
    for name in REQUIRED_CHECKS:
        check = pr["checks"].get(name)
        if check is None:
            reason = "pr_check_missing"
        elif check["head_sha"] != pr["head_sha"] or check["event"] != "pull_request":
            reason = "pr_check_wrong_head_or_event"
        elif check["status"] != "success":
            reason = f"pr_check_{check['status']}"
        else:
            continue
        blockers.append({"reason": reason, "pr": pr["number"], "check": name})
    return blockers


def plan(snapshot):
    dev_sha, validation, capacity, tasks, issue_approvals, gate_approvals = snapshot
    reserved = {issue: task for issue, task in tasks.items() if task["state"] in RESERVED}
    reservation_conflicts = [
        {"task": issue, **conflict}
        for issue, task in sorted(reserved.items())
        for conflict in path_conflicts(task, reserved) if issue < conflict["issue"]
    ]
    global_blockers = dev_blockers(dev_sha, validation, reservation_conflicts)
    reservations = dict(reserved)
    available_slots = max(0, capacity - len(reserved))
    ordered = sorted(tasks.values(), key=lambda task: (task["priority"], task["issue"]))
    eligible = []
    records = []
    for task in ordered:
        issue = task["issue"]
        digest = scope_digest(task)
        requirements = task_requirements(task, digest, issue_approvals, gate_approvals)
        status = task["state"]
        blockers = []
        if status != "accepted":
            blockers = (global_blockers + task_blockers(task, tasks, requirements,
                                                        path_conflicts(task, reservations))
                        + pr_blockers(task, dev_sha))
        if status in {"queued", "held"}:
            if not blockers and len(eligible) >= available_slots:
                blockers.append({"reason": "parallel_capacity_exhausted"})
            status = "blocked" if blockers else "eligible"
            if status == "eligible":
                eligible.append(issue)
                reservations[issue] = task
        records.append({
            "issue": issue,
            "role": f"[{task['role']}]",
            "priority": f"P{task['priority']}",
            "gate": task["gate"],
            "kind": task["kind"],
            "objective": task["objective"],
            "target_ref": task["target_ref"],
            "state": status,
            "scope_sha256": digest,
            "dispatch_key": f"{REPOSITORY}#{issue}:{digest}",
            "depends_on": task["depends_on"],
            "write_paths": task["write_paths"],
            "excluded_paths": task["excluded_paths"],
            "acceptance": task["acceptance"],
            "completion": task["completion"],
            "pr": task["pr"],
            "required_approvals": requirements,
            "blockers": blockers,
        })
    output = {
        "schema_version": 1,
        "mode": "offline_dry_run",
        "repository": REPOSITORY,
        "target_ref": "dev",
        "dev_sha": dev_sha,
        "dev_validation": validation,
        "eligible_order": eligible,
        "parallel_capacity": {"limit": capacity, "in_flight": len(reserved),
                              "available_before_plan": available_slots,
                              "remaining_after_plan": available_slots - len(eligible)},
        "reservation_conflicts": reservation_conflicts,
        "tasks": records,
    }
    return {**output, "plan_id": canonical_digest(output)}


def audit_events(output):
    """Emit proposed decisions, with stable IDs for rerun deduplication."""
    common = {"schema_version": 1, "mode": output["mode"], "plan_id": output["plan_id"],
              "repository": output["repository"], "dev_sha": output["dev_sha"]}
    yield {**common, "event_id": f"{output['plan_id']}:0", "event": "plan_computed",
           "eligible_order": output["eligible_order"], "parallel_capacity": output["parallel_capacity"],
           "reservation_conflicts": output["reservation_conflicts"],
           "dev_validation": output["dev_validation"]}
    for index, task in enumerate(output["tasks"], 1):
        yield {**common, "event_id": f"{output['plan_id']}:{index}", "event": "task_evaluated", **task}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path, help="Local version 1 JSON snapshot")
    parser.add_argument("--format", choices=("json", "audit-jsonl"), default="json")
    args = parser.parse_args()
    try:
        snapshot = parse_snapshot(args.snapshot.read_text(encoding="utf-8"))
        output = plan(snapshot)
        if args.format == "audit-jsonl":
            for event in audit_events(output):
                print(json.dumps(event, sort_keys=True))
        else:
            print(json.dumps(output, indent=2, sort_keys=True))
    except (OSError, ValueError) as exc:
        print(f"Studio snapshot rejected: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
