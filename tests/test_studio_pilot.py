import hashlib
import json
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from dataclasses import replace
from pathlib import Path

from tools.studio_pilot import (
    PILOT_PATH, RESERVED_UNITS, Grant, Pilot, SimulatedCodex, WorkerResult, demo_work_order,
)
from tools.studio_pilot_ledger import Ledger, PilotRejected
from tools.studio_plan import plan
from tools.studio_plan_schema import parse_snapshot, scope_digest


class Interrupted(BaseException):
    pass


def snapshot_for(**changes):
    snapshot = demo_work_order()
    task = snapshot["tasks"][0]
    task.update(changes)
    approval = snapshot["issue_approvals"][0]
    approval.update(issue=task["issue"], scope_sha256=scope_digest(task))
    approval["evidence"] = f"https://github.com/{snapshot['repository']}/issues/{task['issue']}#issuecomment-1"
    return snapshot


class FakeClock:
    seconds = 0

    def read(self):
        return self.seconds

    def advance(self, seconds):
        self.seconds += seconds


class StudioPilotTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name) / "pilot.sqlite3"
        self.ledger = Ledger(self.path, budget_units=RESERVED_UNITS * 2)
        self.clock = FakeClock()

    def prepare(self, snapshot=None, worker=None, grant_change=None):
        snapshot = snapshot if snapshot is not None else snapshot_for()
        raw = json.dumps(snapshot)
        report = plan(parse_snapshot(raw))
        record = report["tasks"][0]
        grant = Grant(report["plan_id"], record["issue"], record["scope_sha256"], report["dev_sha"],
                      60, RESERVED_UNITS, 1)
        self.grant = grant_change(grant) if grant_change else grant
        pilot = Pilot(self.ledger, lambda: self.grant, worker=worker, monotonic=self.clock.read,
                      wall_time=self.clock.read, sleep=self.clock.advance)
        return pilot, raw, record["issue"]

    def current(self):
        with Ledger(self.path).transaction() as audit:
            return list(audit.events), dict(audit.runs), audit.available_units()

    def test_assignment_acknowledgement_result_and_local_review_handoff(self):
        ledger = self.ledger

        class ObservedWorker(SimulatedCodex):
            def start(self, assignment):
                with ledger.transaction() as audit:
                    if audit.runs[assignment.run_id]["state"] != "starting":
                        raise AssertionError("launch intent was not committed before invocation")
                return super().start(assignment)

        pilot, raw, issue = self.prepare(worker=ObservedWorker())
        received = pilot.run(raw, issue, "delivery-1")
        self.assertEqual(received["state"], "review")
        self.assertEqual(received["session_id"][:4], "sim-")
        handoff = received["handoff"]
        self.assertEqual((handoff["base_ref"], handoff["path"], handoff["next_action"]),
                         ("dev", PILOT_PATH, "human_review"))
        self.assertIn(f"+++ b/{PILOT_PATH}\n", handoff["patch"])
        self.assertEqual(handoff["patch_sha256"], hashlib.sha256(handoff["patch"].encode()).hexdigest())
        events, runs, available = self.current()
        self.assertEqual([row["event"] for row in events], ["initialized", "reserved", "starting", "running", "review"])
        self.assertEqual(runs[received["run_id"]]["handoff"], handoff)
        self.assertEqual(available, 4)
        self.assertFalse((self.path.parent / PILOT_PATH).exists())

    def test_duplicate_dispatch_and_alternate_delivery_replay_without_start(self):
        class CountedWorker(SimulatedCodex):
            starts = 0

            def start(self, assignment):
                self.starts += 1
                return super().start(assignment)

        worker = CountedWorker()
        pilot, raw, issue = self.prepare(worker=worker)
        one = pilot.run(raw, issue, "original")
        same = pilot.run(raw, issue, "original")
        alias = pilot.run(raw, issue, "another-delivery")
        self.assertEqual((same["handoff"], alias["handoff"], worker.starts), (one["handoff"], one["handoff"], 1))
        self.assertEqual(alias["receipt"], "replay")
        changed, raw, issue = self.prepare(snapshot_for(objective="Changed scope"))
        with self.assertRaisesRegex(PilotRejected, "delivery_reused_for_different_request"):
            changed.run(raw, issue, "another-delivery")

    def test_parallel_starts_cannot_acquire_a_second_reservation(self):
        pilot, raw, issue = self.prepare()
        report = plan(parse_snapshot(raw))
        with ThreadPoolExecutor(max_workers=2) as pool:
            attempts = [pool.submit(pilot.reserve, report, issue, "race") for _ in range(2)]
        self.assertEqual(sum(result.result()[1] is not None for result in attempts), 1)
        self.assertEqual([event["event"] for event in self.current()[0]], ["initialized", "reserved"])

    def test_stale_snapshot_cannot_bypass_an_existing_path_reservation(self):
        pilot, raw, issue = self.prepare()
        pilot.reserve(plan(parse_snapshot(raw)), issue, "first")
        other, raw, issue = self.prepare(snapshot_for(issue=85002))
        with self.assertRaisesRegex(PilotRejected, "reserved_path_conflict"):
            other.run(raw, issue, "competing")

    def test_planner_vetoes_dependencies_conflicts_ci_and_wrong_branch(self):
        conflict = snapshot_for()
        active = {**conflict["tasks"][0], "issue": 85002, "state": "active"}
        conflict["tasks"].append(active)
        conflict["max_in_flight"] = 2
        failed_dev = snapshot_for()
        failed_dev["dev_validation"]["status"] = "failure"
        missing_dev = {**snapshot_for(), "dev_validation": None}
        no_checks = snapshot_for()
        no_checks["tasks"][0]["pr"] = {
            "number": 123, "base_ref": "dev", "base_sha": no_checks["dev_sha"],
            "head_sha": "b" * 40, "head_repository": no_checks["repository"],
            "head_includes_base": True, "checks": [],
        }
        failed_check = json.loads(json.dumps(no_checks))
        failed_check["tasks"][0]["pr"]["checks"] = [{
            "name": "validate", "head_sha": "b" * 40, "event": "pull_request", "status": "failure",
            "run_url": failed_check["dev_validation"]["run_url"],
        }]
        for snapshot, reason in (
            (snapshot_for(depends_on=[900]), "dependency_missing"), (conflict, "path_conflict"),
            (snapshot_for(target_ref="staging"), "target_ref_out_of_scope"),
            (snapshot_for(gate=2), "owner_gate_approval_missing"), (failed_dev, "dev_validation_failure"),
            (missing_dev, "dev_validation_missing"), (no_checks, "pr_check_missing"),
            (failed_check, "pr_check_failure"),
        ):
            with self.subTest(reason=reason), self.assertRaisesRegex(PilotRejected, reason):
                pilot, raw, issue = self.prepare(snapshot)
                pilot.run(raw, issue, "blocked")
        self.assertEqual(len(self.current()[1]), 0)

    def test_approval_is_separate_from_work_order_and_binds_scope_snapshot_and_limit(self):
        for override, reason in (
            (lambda _grant: None, "grant_missing_or_revoked"),
            (lambda grant: replace(grant, revoked=True), "grant_missing_or_revoked"),
            (lambda grant: replace(grant, expires_at=0), "grant_expired"),
            (lambda grant: replace(grant, scope_sha256="b" * 64), "grant_scope_or_snapshot_changed"),
            (lambda grant: replace(grant, plan_id="b" * 64), "grant_scope_or_snapshot_changed"),
            (lambda grant: replace(grant, max_units=2), "grant_limits_invalid"),
            (lambda grant: replace(grant, max_seconds=31), "grant_limits_invalid"),
        ):
            with self.subTest(reason=reason), self.assertRaisesRegex(PilotRejected, reason):
                pilot, raw, issue = self.prepare(grant_change=override)
                pilot.run(raw, issue, "blocked")
        for approvals, reason in (([], "owner_scope_missing"),
                                  ([{**snapshot_for()["issue_approvals"][0], "scope_sha256": "b" * 64}],
                                   "owner_scope_stale")):
            with self.subTest(reason=reason), self.assertRaisesRegex(PilotRejected, reason):
                pilot, raw, issue = self.prepare({**snapshot_for(), "issue_approvals": approvals})
                pilot.run(raw, issue, "unapproved")
        self.assertEqual(len(self.current()[1]), 0)

    def test_workflows_gameplay_and_unapproved_docs_paths_are_blocked(self):
        for path, reason in ((".github/workflows/check.yml", "workflow_write_out_of_scope"),
                             ("scripts/gameplay.gd", "work_order_outside_pilot"),
                             ("docs/another.md", "work_order_outside_pilot")):
            with self.subTest(path=path), self.assertRaisesRegex(PilotRejected, reason):
                pilot, raw, issue = self.prepare(snapshot_for(write_paths=[path], excluded_paths=[]))
                pilot.run(raw, issue, "blocked")
        self.assertEqual(len(self.current()[1]), 0)

    def test_worker_cannot_publish_bad_path_bad_usage_or_oversized_content(self):
        cases = [
            (WorkerResult(".github/workflows/changed.yml", "bad\n", 1), "result_path_forbidden"),
            (WorkerResult(PILOT_PATH, "valid\n", 4), "usage_out_of_bounds"),
            (WorkerResult(PILOT_PATH, "x" * 4097 + "\n", 1), "result_text_invalid"),
        ]
        for index, (result, reason) in enumerate(cases):
            with self.subTest(reason=reason):
                self.ledger = Ledger(self.path.with_name(f"invalid-{index}.sqlite3"), budget_units=RESERVED_UNITS)

                class InjectedWorker(SimulatedCodex):
                    def poll(self, _session_id):
                        return result

                pilot, raw, issue = self.prepare(worker=InjectedWorker())
                reply = pilot.run(raw, issue, "invalid")
                self.assertEqual((reply["state"], reply["reason"], reply["handoff"], reply["charged_units"]),
                                 ("failed", reason, None, RESERVED_UNITS))

    def test_timeout_and_late_result_spend_the_reservation_without_handoff(self):
        clock = self.clock

        class PendingWorker(SimulatedCodex):
            def poll(self, _session_id):
                return None

        class LateWorker(SimulatedCodex):
            def poll(self, session_id):
                clock.advance(2)
                return super().poll(session_id)

        for index, worker in enumerate((PendingWorker(), LateWorker())):
            with self.subTest(worker=type(worker).__name__):
                pilot, raw, issue = self.prepare(snapshot_for(issue=85001 + index), worker=worker)
                reply = pilot.run(raw, issue, f"timeout-{index}")
                self.assertEqual((reply["state"], reply["handoff"], reply["charged_units"]),
                                 ("timed_out", None, RESERVED_UNITS))
        pilot, raw, issue = self.prepare(snapshot_for(issue=85009))
        with self.assertRaisesRegex(PilotRejected, "simulation_budget_exhausted"):
            pilot.run(raw, issue, "out-of-budget")

    def test_worker_failure_is_logged_and_duplicate_does_not_retry(self):
        class FailedWorker(SimulatedCodex):
            def poll(self, _session_id):
                raise RuntimeError("untrusted worker error text")

        pilot, raw, issue = self.prepare(worker=FailedWorker())
        reply = pilot.run(raw, issue, "failed")
        self.assertEqual((reply["state"], reply["reason"]), ("failed", "simulated_worker_error"))
        self.assertNotIn("untrusted worker error text", json.dumps(self.current()[0]))
        self.assertEqual(pilot.run(raw, issue, "failed")["receipt"], "replay")

    def test_stop_switch_blocks_new_runs_and_a_result_arriving_after_stop(self):
        ledger = self.ledger

        class StopDuringPoll(SimulatedCodex):
            def poll(self, session_id):
                ledger.stop()
                return super().poll(session_id)

        pilot, raw, issue = self.prepare(worker=StopDuringPoll())
        reply = pilot.run(raw, issue, "stopped-running")
        self.assertEqual((reply["state"], reply["reason"], reply["handoff"]), ("cancelled", "pilot_stopped", None))
        pilot, raw, issue = self.prepare(snapshot_for(issue=85002))
        with self.assertRaisesRegex(PilotRejected, "pilot_stopped"):
            pilot.run(raw, issue, "stopped-new")

    def test_grant_revoked_after_ack_discards_the_result(self):
        case = self

        class RevokeDuringPoll(SimulatedCodex):
            def poll(self, session_id):
                case.grant = replace(case.grant, revoked=True)
                return super().poll(session_id)

        pilot, raw, issue = self.prepare(worker=RevokeDuringPoll())
        reply = pilot.run(raw, issue, "revoked-running")
        self.assertEqual((reply["state"], reply["reason"], reply["handoff"]),
                         ("cancelled", "grant_changed_revoked_or_expired", None))

    def test_recovery_before_call_before_ack_and_after_ack_never_relaunches(self):
        class CrashBeforeAck(SimulatedCodex):
            def start(self, _assignment):
                raise Interrupted()

        class CrashAfterAck(SimulatedCodex):
            def poll(self, _session_id):
                raise Interrupted()

        for state, worker in (("reserved", None), ("starting", CrashBeforeAck()), ("running", CrashAfterAck())):
            with self.subTest(state=state):
                self.ledger = Ledger(self.path.with_name(f"{state}.sqlite3"), budget_units=RESERVED_UNITS)
                pilot, raw, issue = self.prepare(worker=worker)
                if worker is None:
                    pilot.reserve(plan(parse_snapshot(raw)), issue, "crash")
                else:
                    with self.assertRaises(Interrupted):
                        pilot.run(raw, issue, "crash")
                reopened = Ledger(self.ledger.path)
                with reopened.transaction() as audit:
                    run = next(iter(audit.runs.values()))
                self.assertEqual(run["state"], state)
                with self.assertRaisesRegex(PilotRejected, "operator_confirmation_required"):
                    reopened.recover(run["run_id"])
                recovered = reopened.recover(run["run_id"], confirmed_stopped=True)
                self.assertEqual(recovered["state"], "interrupted")
                self.assertEqual(recovered["charged_units"], 0 if state == "reserved" else RESERVED_UNITS)
                replay = Pilot(reopened, lambda: self.grant).run(raw, issue, "crash")
                self.assertEqual((replay["state"], replay["receipt"]), ("interrupted", "replay"))

    def test_result_after_recovery_cannot_overwrite_the_terminal_state(self):
        pilot, raw, issue = self.prepare()
        run, grant = pilot.reserve(plan(parse_snapshot(raw)), issue, "late")
        with self.ledger.transaction() as audit:
            audit.transition(run["run_id"], "reserved", "starting")
            audit.transition(run["run_id"], "starting", "running")
        self.ledger.recover(run["run_id"], confirmed_stopped=True)
        with self.assertRaisesRegex(PilotRejected, "stale_run_transition"):
            pilot.finish(run, "running", "review", handoff={"usage_units": 1}, grant=grant, deadline=10)
        self.assertEqual(self.current()[1][run["run_id"]]["state"], "interrupted")

    def test_process_exit_after_launch_intent_preserves_a_recoverable_reservation(self):
        child = """
import json, os, sys, time
from tools.studio_pilot import Grant, Pilot, SimulatedCodex, demo_work_order
from tools.studio_pilot_ledger import Ledger
from tools.studio_plan import plan
from tools.studio_plan_schema import parse_snapshot

class ExitBeforeAck(SimulatedCodex):
    def start(self, assignment):
        os._exit(73)

raw = json.dumps(demo_work_order())
report = plan(parse_snapshot(raw))
task = report['tasks'][0]
grant = Grant(report['plan_id'], task['issue'], task['scope_sha256'], report['dev_sha'],
              int(time.time()) + 60, 3, 2)
Pilot(Ledger(sys.argv[1]), lambda: grant, worker=ExitBeforeAck()).run(raw, task['issue'], 'exit')
"""
        result = subprocess.run([sys.executable, "-B", "-c", child, str(self.path)], timeout=15, check=False)
        self.assertEqual(result.returncode, 73)
        _events, runs, available = self.current()
        run_id, run = next(iter(runs.items()))
        self.assertEqual((run["state"], available), ("starting", RESERVED_UNITS))
        self.assertEqual(Ledger(self.path).recover(run_id, confirmed_stopped=True)["state"], "interrupted")

    def test_audit_prevents_normal_updates_and_rejects_modified_payload(self):
        with self.ledger.connection() as connection:
            with self.assertRaisesRegex(sqlite3.IntegrityError, "append-only"):
                connection.execute("UPDATE audit SET payload='{}'")
            connection.execute("DROP TRIGGER audit_no_update")
            connection.execute("UPDATE audit SET payload='{}'")
        with self.assertRaisesRegex(PilotRejected, "audit_integrity_uncertain"):
            Ledger(self.path)
