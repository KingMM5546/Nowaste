"""Phase B1 one-worker pilot. The CLI can run only the built-in simulation."""

import argparse
import difflib
import hashlib
import json
import re
import sqlite3
import sys
import time
from dataclasses import dataclass
from pathlib import Path

from .studio_pilot_ledger import LIVE_STATES, Ledger, PilotRejected
from .studio_plan import plan
from .studio_plan_schema import OWNER_ID, REPOSITORY, canonical_digest, parse_snapshot, paths_overlap, scope_digest

PILOT_PATH = "docs/studio-pilot-example.md"
RESERVED_UNITS = 3
MAX_SECONDS = 30
MAX_RESULT_BYTES = 4096


@dataclass(frozen=True)
class Grant:
    """A simulated grant passed by the trusted caller, outside the work order."""

    plan_id: str
    issue: int
    scope_sha256: str
    dev_sha: str
    expires_at: int
    max_units: int
    max_seconds: int
    revoked: bool = False


@dataclass(frozen=True)
class Assignment:
    run_id: str
    issue: int
    base_sha: str
    path: str


@dataclass(frozen=True)
class WorkerResult:
    path: str
    text: str
    usage_units: int


class SimulatedCodex:
    """Fixed in-process data generator with no I/O, child process, or model access."""

    def start(self, assignment):
        return worker_id(assignment.run_id)

    def poll(self, _session_id):
        return WorkerResult(PILOT_PATH, "# Simulated Dev handoff\n\nReview this proposed documentation change.\n", 2)


def worker_id(run_id):
    return f"sim-{run_id[:12]}"


def verify_grant(grant, record, report, now):
    if not isinstance(grant, Grant) or grant.revoked is not False:
        raise PilotRejected("grant_missing_or_revoked")
    expected = (report["plan_id"], record["issue"], record["scope_sha256"], report["dev_sha"])
    if type(grant.issue) is not int or (grant.plan_id, grant.issue, grant.scope_sha256, grant.dev_sha) != expected:
        raise PilotRejected("grant_scope_or_snapshot_changed")
    if type(grant.expires_at) is not int or grant.expires_at <= now:
        raise PilotRejected("grant_expired")
    if (type(grant.max_units) is not int or grant.max_units < RESERVED_UNITS
            or type(grant.max_seconds) is not int or not 1 <= grant.max_seconds <= MAX_SECONDS):
        raise PilotRejected("grant_limits_invalid")


def review_handoff(result, run):
    if not isinstance(result, WorkerResult) or result.path != PILOT_PATH:
        raise PilotRejected("result_path_forbidden")
    if type(result.usage_units) is not int or not 0 <= result.usage_units <= run["reserved_units"]:
        raise PilotRejected("usage_out_of_bounds")
    if not isinstance(result.text, str) or not result.text.strip() or not result.text.endswith("\n"):
        raise PilotRejected("result_text_invalid")
    if len(result.text.encode("utf-8")) > MAX_RESULT_BYTES or any(
        ord(char) < 32 and char not in "\n\t" for char in result.text
    ):
        raise PilotRejected("result_text_invalid")
    patch = "".join(difflib.unified_diff([], result.text.splitlines(keepends=True),
                                         fromfile="/dev/null", tofile=f"b/{PILOT_PATH}"))
    return {
        "mode": "simulation",
        "issue": run["issue"],
        "base_ref": "dev",
        "base_sha": run["base_sha"],
        "path": PILOT_PATH,
        "patch": patch,
        "patch_sha256": hashlib.sha256(patch.encode("utf-8")).hexdigest(),
        "usage_units": result.usage_units,
        "proposed_pr_title": "[Project Manager] Review simulated pilot documentation",
        "next_action": "human_review",
    }


class Pilot:
    def __init__(self, ledger, lookup_grant, *, worker=None, monotonic=time.monotonic,
                 wall_time=time.time, sleep=time.sleep):
        self.ledger = ledger
        self.lookup_grant = lookup_grant
        self.worker = worker if worker is not None else SimulatedCodex()
        self.monotonic = monotonic
        self.wall_time = wall_time
        self.sleep = sleep

    def reserve(self, report, issue, delivery_id):
        if type(issue) is not int:
            raise PilotRejected("invalid_issue")
        if not isinstance(delivery_id, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,80}", delivery_id):
            raise PilotRejected("invalid_delivery_id")
        record = next((task for task in report["tasks"] if task["issue"] == issue), None)
        if record is None:
            raise PilotRejected("unknown_issue")
        run_id = canonical_digest({"dispatch_key": record["dispatch_key"], "mode": "simulation"})
        request_hash = canonical_digest({"plan_id": report["plan_id"], "run_id": run_id})
        with self.ledger.transaction() as audit:
            receipt = audit.deliveries.get(delivery_id)
            if receipt is not None and receipt != (request_hash, run_id):
                raise PilotRejected("delivery_reused_for_different_request")
            if run_id in audit.runs:
                if receipt is None:
                    audit.append("duplicate_delivery", delivery_id=delivery_id, request_hash=request_hash,
                                 run_id=run_id)
                return dict(audit.runs[run_id]), None
            if audit.stopped:
                raise PilotRejected("pilot_stopped")
            if record["state"] != "eligible":
                reasons = ", ".join(blocker["reason"] for blocker in record["blockers"])
                raise PilotRejected(f"planner_blocked: {reasons or record['state']}")
            if (record["kind"] != "standard" or record["gate"] != 0 or record["pr"] is not None
                    or record["write_paths"] != [PILOT_PATH] or record["target_ref"] != "dev"):
                raise PilotRejected("work_order_outside_pilot")
            grant = self.lookup_grant()
            verify_grant(grant, record, report, self.wall_time())
            for run in audit.runs.values():
                if run["state"] in LIVE_STATES | {"review"} and paths_overlap(run["path"], PILOT_PATH):
                    raise PilotRejected("reserved_path_conflict")
                if run["state"] in LIVE_STATES:
                    raise PilotRejected("worker_already_reserved")
            if audit.available_units() < RESERVED_UNITS:
                raise PilotRejected("simulation_budget_exhausted")
            audit.append("reserved", run_id=run_id, delivery_id=delivery_id, request_hash=request_hash,
                         dispatch_key=record["dispatch_key"], scope_sha256=record["scope_sha256"],
                         plan_id=report["plan_id"], issue=issue, role=record["role"], path=PILOT_PATH,
                         base_sha=report["dev_sha"], reserved_units=RESERVED_UNITS,
                         max_seconds=grant.max_seconds, grant_expires_at=grant.expires_at)
            return dict(audit.runs[run_id]), grant

    def check_live(self, audit, grant, deadline):
        if audit.stopped:
            raise PilotRejected("pilot_stopped")
        current = self.lookup_grant()
        if current != grant or current.revoked is not False or grant.expires_at <= self.wall_time():
            raise PilotRejected("grant_changed_revoked_or_expired")
        if self.monotonic() >= deadline:
            raise TimeoutError("simulation_deadline")

    def run(self, raw_snapshot, issue, delivery_id):
        report = plan(parse_snapshot(raw_snapshot))
        run, grant = self.reserve(report, issue, delivery_id)
        if grant is None:
            return {**run, "receipt": "replay"}
        run_id = run["run_id"]
        state = "reserved"
        deadline = self.monotonic() + grant.max_seconds
        try:
            with self.ledger.transaction() as audit:
                self.check_live(audit, grant, deadline)
                audit.transition(run_id, state, "starting")
            state = "starting"
            session_id = self.worker.start(Assignment(run_id, issue, run["base_sha"], PILOT_PATH))
            if session_id != worker_id(run_id):
                raise PilotRejected("invalid_simulated_acknowledgement")
            with self.ledger.transaction() as audit:
                self.check_live(audit, grant, deadline)
                audit.transition(run_id, state, "running", session_id=session_id)
            state = "running"
            while True:
                with self.ledger.transaction() as audit:
                    self.check_live(audit, grant, deadline)
                    if audit.runs[run_id]["state"] != state:
                        raise PilotRejected("stale_run_transition")
                result = self.worker.poll(session_id)
                if result is not None:
                    handoff = review_handoff(result, run)
                    return self.finish(run, state, "review", handoff=handoff, grant=grant, deadline=deadline)
                self.sleep(min(0.01, max(0, deadline - self.monotonic())))
        except TimeoutError:
            return self.finish(run, state, "timed_out", reason="simulation_deadline")
        except PilotRejected as exc:
            if str(exc) in {"stale_run_transition", "audit_integrity_uncertain"}:
                raise
            terminal = "cancelled" if str(exc) in {"pilot_stopped", "grant_changed_revoked_or_expired"} else "failed"
            return self.finish(run, state, terminal, reason=str(exc))
        except (sqlite3.Error, OSError):
            # Storage or host failures can make acknowledgement uncertain. Leave the reservation for recovery.
            raise
        except Exception:
            return self.finish(run, state, "failed", reason="simulated_worker_error")

    def finish(self, run, expected, terminal, *, reason=None, handoff=None, grant=None, deadline=None):
        with self.ledger.transaction() as audit:
            if handoff is not None:
                self.check_live(audit, grant, deadline)
                charged = handoff["usage_units"]
            else:
                charged = 0 if expected == "reserved" else run["reserved_units"]
            audit.transition(run["run_id"], expected, terminal, charged_units=charged, reason=reason,
                             handoff=handoff)
            return {**audit.runs[run["run_id"]], "receipt": "new"}


def demo_work_order():
    """Synthetic scope, GitHub references, and approval shape for the CLI demo only."""
    issue = 85001
    task = {
        "issue": issue, "role": "Project Manager", "priority": 1, "gate": 0, "kind": "standard",
        "objective": "Propose a sample Markdown handoff for human review", "depends_on": [],
        "write_paths": [PILOT_PATH], "excluded_paths": [".github", "scenes", "scripts"],
        "acceptance": ["Return one proposed Markdown addition"], "target_ref": "dev",
        "state": "queued", "completion": None, "security_hold": None, "pr": None,
    }
    sha = "a" * 40
    return {
        "schema_version": 1, "repository": REPOSITORY, "base_ref": "dev", "dev_sha": sha,
        "dev_validation": {"dev_sha": sha, "status": "success",
                           "run_url": f"https://github.com/{REPOSITORY}/actions/runs/1"},
        "max_in_flight": 1, "tasks": [task], "gate_approvals": [],
        "issue_approvals": [{"issue": issue, "scope_sha256": scope_digest(task), "owner_id": OWNER_ID,
                             "evidence": f"https://github.com/{REPOSITORY}/issues/{issue}#issuecomment-1"}],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    for name in ("demo", "audit", "stop", "recover"):
        command = sub.add_parser(name)
        command.add_argument("ledger", type=Path)
        if name == "recover":
            command.add_argument("run_id")
            command.add_argument("--confirm-stopped", action="store_true")
    args = parser.parse_args()
    try:
        ledger = Ledger(args.ledger, budget_units=RESERVED_UNITS if args.command == "demo" else None)
        if args.command == "demo":
            snapshot = json.dumps(demo_work_order())
            report = plan(parse_snapshot(snapshot))
            task = report["tasks"][0]
            grant = Grant(report["plan_id"], task["issue"], task["scope_sha256"], report["dev_sha"],
                          int(time.time()) + 60, RESERVED_UNITS, 5)
            result = Pilot(ledger, lambda: grant).run(snapshot, task["issue"], "sim-demo-85")
        elif args.command == "audit":
            with ledger.transaction() as audit:
                for event in audit.events:
                    print(json.dumps(event, sort_keys=True))
            return 0
        elif args.command == "stop":
            ledger.stop()
            result = {"mode": "simulation", "state": "stopped"}
        else:
            result = ledger.recover(args.run_id, confirmed_stopped=args.confirm_stopped)
        print(json.dumps({"mode": "simulation", **result}, indent=2, sort_keys=True))
        return 1 if args.command == "demo" and result["state"] != "review" else 0
    except (ValueError, OSError, sqlite3.Error) as exc:
        print(f"Pilot refused: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
