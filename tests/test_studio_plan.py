import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from tools.studio_plan import audit_events, main, plan
from tools.studio_plan_schema import OWNER_ID, REPOSITORY, REQUIRED_CHECKS, parse_snapshot, read_task, scope_digest

DEV_SHA = "a" * 40
HEAD_SHA = "b" * 40
STREET = "scenes/blocks/industrial_street.tscn"
RUN_URL = f"https://github.com/{REPOSITORY}/actions/runs/1"


def comment(issue):
    return f"https://github.com/{REPOSITORY}/issues/{issue}#issuecomment-1"


def task(issue=81, **changes):
    return {
        "issue": issue, "role": "Project Manager", "priority": 1, "gate": 1,
        "kind": "standard", "objective": "Validate the dry-run planner", "depends_on": [],
        "write_paths": [], "excluded_paths": [], "acceptance": ["Review the plan"],
        "state": "queued", "completion": None, "security_hold": None, "pr": None,
        "target_ref": "dev", **changes,
    }


def approval(value):
    issue = value["issue"]
    return {"issue": issue, "owner_id": OWNER_ID, "evidence": comment(issue),
            "scope_sha256": scope_digest(read_task(value, "example"))}


def snapshot(tasks, issue_approvals=(), gate_approvals=(), **changes):
    validation = {"dev_sha": changes.get("dev_sha", DEV_SHA), "status": "success",
                  "run_url": RUN_URL}
    return {
        "schema_version": 1, "repository": REPOSITORY, "base_ref": "dev", "dev_sha": DEV_SHA,
        "dev_validation": validation, "max_in_flight": 4,
        "tasks": list(tasks), "issue_approvals": list(issue_approvals),
        "gate_approvals": list(gate_approvals), **changes,
    }


def result(value):
    return plan(parse_snapshot(json.dumps(value)))


def by_issue(output):
    return {record["issue"]: record for record in output["tasks"]}


def pr(**changes):
    checks = [{"name": name, "head_sha": HEAD_SHA, "event": "pull_request",
               "status": "success", "run_url": RUN_URL} for name in REQUIRED_CHECKS]
    return {"number": 82, "base_ref": "dev", "base_sha": DEV_SHA, "head_sha": HEAD_SHA,
            "head_repository": REPOSITORY, "head_includes_base": True, "checks": checks, **changes}


class StudioPlanTest(unittest.TestCase):
    def test_deterministic_priority_issue_order_and_planned_conflict(self):
        preferred = task(80, priority=0, role="Art", write_paths=[STREET])
        competing = task(79, priority=1, write_paths=["SCENES/blocks"])
        unrelated = task(78, priority=0, write_paths=["scripts/player/prototype_walker.gd"])
        read_only = task(77, role="QA")
        tasks = [preferred, competing, unrelated, read_only]
        approvals = [approval(value) for value in tasks]
        output = result(snapshot(tasks, approvals))
        self.assertEqual(output, result(snapshot(reversed(tasks), reversed(approvals))))
        self.assertEqual(output["eligible_order"], [78, 80, 77])
        self.assertEqual(by_issue(output)[80]["role"], "[Art]")
        self.assertEqual(by_issue(output)[79]["blockers"], [{
            "reason": "path_conflict", "issue": 80, "path": "scenes/blocks", "reserved_path": STREET,
        }])

    def test_dependencies_need_explicit_accepted_completion_and_holds_persist(self):
        completed = task(74, state="accepted", completion={"dev_sha": DEV_SHA, "qa_evidence": comment(77)})
        review = task(75, state="review")
        dependent = task(77, depends_on=[74, 75, 76])
        held = task(78, state="held")
        output = result(snapshot([completed, review, dependent, held], [approval(dependent), approval(held)]))
        self.assertEqual(by_issue(output)[77]["blockers"], [
            {"reason": "dependency_not_accepted", "issue": 75},
            {"reason": "dependency_missing", "issue": 76},
        ])
        self.assertEqual(by_issue(output)[78]["blockers"], [{"reason": "held"}])

    def test_gate_two_waits_for_separate_gate_one_approval(self):
        next_gate = task(36, gate=2, role="Dev")
        waiting = result(snapshot([next_gate], [approval(next_gate)]))
        self.assertEqual(by_issue(waiting)[36]["blockers"], [
            {"reason": "owner_gate_approval_missing", "gate": 1, "issue": 29},
        ])
        gate = {"gate": 1, "owner_id": OWNER_ID, "evidence": comment(29), "accepted_dev_sha": "b" * 40}
        approved = result(snapshot([next_gate], [approval(next_gate)], [gate]))
        self.assertEqual(approved["eligible_order"], [36])
        downgraded = task(36, gate=0, role="Dev")
        queue = result(snapshot([downgraded], [approval(downgraded)]))
        self.assertEqual(by_issue(queue)[36]["blockers"], [
            {"reason": "owner_gate_approval_missing", "gate": 1, "issue": 29},
            {"reason": "gate_classification_understated", "minimum_gate": 2},
        ])

    def test_parallel_capacity_applies_to_existing_and_expected_worktrees(self):
        tasks = [task(70, state="active"), task(71, state="review"), task(72), task(73)]
        approvals = [approval(value) for value in tasks]
        output = result(snapshot(tasks, approvals, max_in_flight=3))
        self.assertEqual(output["eligible_order"], [72])
        self.assertEqual(output["parallel_capacity"], {
            "limit": 3, "in_flight": 2, "available_before_plan": 1, "remaining_after_plan": 0,
        })
        self.assertEqual(by_issue(output)[73]["blockers"], [{"reason": "parallel_capacity_exhausted"}])
        disabled = result(snapshot(tasks, approvals, max_in_flight=0))
        self.assertEqual(disabled["eligible_order"], [])

    def test_scope_revision_and_stable_dispatch_key(self):
        queued = task(write_paths=["tools"], excluded_paths=["scenes"])
        approved = approval(queued)
        original = by_issue(result(snapshot([queued], [approved])))[81]
        new_sha = by_issue(result(snapshot([queued], [approved], dev_sha="b" * 40)))[81]
        self.assertEqual(original["dispatch_key"], new_sha["dispatch_key"])
        edited = {**queued, "role": "Dev"}
        stale = by_issue(result(snapshot([edited], [approved])))[81]
        self.assertNotEqual(stale["dispatch_key"], original["dispatch_key"])
        self.assertEqual(stale["blockers"], [{"reason": "owner_scope_stale"}])

    def test_missing_unsuccessful_and_stale_dev_validation_block_planning(self):
        queued = task()
        valid = snapshot([queued], [approval(queued)])
        check = valid["dev_validation"]
        for validation, reason in ((None, "missing"), ({**check, "status": "pending"}, "pending"),
                                   ({**check, "status": "failure"}, "failure"),
                                   ({**check, "dev_sha": "b" * 40}, "stale")):
            with self.subTest(reason=reason):
                output = result({**valid, "dev_validation": validation})
                self.assertEqual(output["eligible_order"], [])
                self.assertEqual(by_issue(output)[81]["blockers"], [{"reason": f"dev_validation_{reason}"}])

    def test_active_and_review_reserve_paths_and_existing_collision_halts_planning(self):
        active = task(27, state="active", write_paths=[STREET])
        review = task(74, state="review", write_paths=["scenes/blocks"])
        queued = task(70, write_paths=["tools/godot"])
        output = result(snapshot([active, review, queued], [approval(queued)]))
        self.assertEqual(output["eligible_order"], [])
        self.assertEqual(output["reservation_conflicts"], [{
            "task": 27, "issue": 74, "path": STREET, "reserved_path": "scenes/blocks",
        }])
        self.assertEqual(by_issue(output)[70]["blockers"], [{"reason": "existing_reservation_conflicts"}])
        overlap = task(28, write_paths=[STREET.upper()])
        output = result(snapshot([active, overlap], [approval(overlap)]))
        self.assertEqual(by_issue(output)[28]["blockers"][0]["issue"], 27)

    def test_protected_scope_and_workflow_writes(self):
        governance = task(80, write_paths=["AGENTS.md"])
        security = task(81, kind="security")
        workflows = task(82, write_paths=[".GITHUB"])
        tasks = [governance, security, workflows]
        output = result(snapshot(tasks, map(approval, tasks)))
        self.assertEqual(output["eligible_order"], [80, 81])
        for record in output["tasks"]:
            self.assertTrue(record["required_approvals"]["owner_review_and_merge"])
        self.assertEqual(by_issue(output)[82]["blockers"], [
            {"reason": "workflow_write_out_of_scope", "path": ".github"},
        ])

    def test_non_dev_and_security_held_work_are_blocked_by_policy(self):
        staging = task(81, target_ref="staging")
        held = task(82, security_hold="security_review")
        output = result(snapshot([staging, held], [approval(staging), approval(held)]))
        self.assertEqual(output["eligible_order"], [])
        self.assertEqual(by_issue(output)[81]["blockers"], [
            {"reason": "target_ref_out_of_scope", "target_ref": "staging"},
        ])
        self.assertEqual(by_issue(output)[82]["blockers"], [
            {"reason": "security_hold", "hold": "security_review"},
        ])

    def test_pr_ci_requires_every_check_on_current_head_and_pull_request_event(self):
        validate, provenance, role = pr()["checks"]
        partial = [{**validate, "head_sha": DEV_SHA}, {**provenance, "event": "workflow_dispatch"}]
        review = task(state="review", pr=pr(checks=partial, head_includes_base=False))
        output = result(snapshot([review], [approval(review)]))
        self.assertEqual(by_issue(output)[81]["blockers"], [
            {"reason": "pr_base_stale", "pr": 82},
            {"reason": "pr_check_wrong_head_or_event", "pr": 82, "check": "validate"},
            {"reason": "pr_check_wrong_head_or_event", "pr": 82, "check": "verify_provenance"},
            {"reason": "pr_check_missing", "pr": 82, "check": "verify_role"},
        ])
        failed = task(pr=pr(checks=[validate, provenance, {**role, "status": "failure"}]))
        self.assertEqual(by_issue(result(snapshot([failed], [approval(failed)])))[81]["blockers"], [
            {"reason": "pr_check_failure", "pr": 82, "check": "verify_role"},
        ])
        green = task(state="review", pr=pr())
        output = result(snapshot([green], [approval(green)]))
        self.assertEqual(by_issue(output)[81]["blockers"], [])
        self.assertEqual(output["eligible_order"], [])

    def test_audit_events_are_stable_on_replay_and_proposed_plan_changes_change_ids(self):
        tasks = [task(81), task(80)]
        approvals = [approval(value) for value in tasks]
        output = result(snapshot(tasks, approvals))
        first = list(audit_events(output))
        replay = list(audit_events(result(snapshot(reversed(tasks), reversed(approvals)))))
        self.assertEqual(first, replay)
        self.assertEqual([event["event"] for event in first], ["plan_computed", "task_evaluated", "task_evaluated"])
        self.assertEqual([event["event_id"] for event in first], [f"{output['plan_id']}:{i}" for i in range(3)])
        self.assertEqual(first[0]["eligible_order"], [80, 81])
        changed = result(snapshot(tasks, approvals, max_in_flight=1))
        self.assertNotEqual(output["plan_id"], changed["plan_id"])

    def test_reject_ambiguous_or_unsafe_snapshots(self):
        valid = task()
        rejected = [
            (snapshot([valid, valid]), "duplicate issue"),
            (snapshot([valid], [approval(valid), approval(valid)]), "duplicate approval"),
            (snapshot([task(81, pr=pr()), task(82, pr=pr())]), "PR assignments"),
            (snapshot([task(71, depends_on=[81]), task(81, depends_on=[71])]), "dependency cycle"),
            (snapshot([task(state="accepted")]), "completion"),
            (snapshot([valid], base_ref="main"), "base_ref"),
            (snapshot([task(priority=True)]), "integer"),
            (snapshot([valid], [{**approval(valid), "owner_id": 3}]), "Creative Director"),
            (snapshot([valid], [{**approval(valid), "evidence": comment(77)}]), "issue comment URL"),
            (snapshot([task(write_paths=["tools"], excluded_paths=["TOOLS/godot"])]), "exclusion"),
            (snapshot([task(write_paths=[STREET, STREET.upper()])]), "duplicate value"),
            (snapshot([task(role="Producer")]), "unrecognized value"),
            (snapshot([valid], max_in_flight=-1), "max_in_flight"),
        ]
        for value, message in rejected:
            with self.subTest(message=message), self.assertRaisesRegex(ValueError, message):
                result(value)
        with self.assertRaisesRegex(ValueError, "duplicate property"):
            parse_snapshot('{"base_ref":"main","base_ref":"dev"}')
        for path in ("../docs", "docs//gate", "C:/private", "docs\\gate", "docs/aux.md",
                     ".git/config", "docs/gate.", "docs/gate /child", "docs/*.md"):
            with self.subTest(path=path), self.assertRaisesRegex(ValueError, "path"):
                result(snapshot([task(write_paths=[path])]))

    def test_cli_is_read_only_and_rejects_invalid_snapshot_without_output_plan(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "snapshot.json"
            raw = json.dumps(snapshot([task()]))
            path.write_text(raw, encoding="utf-8")
            stdout = io.StringIO()
            with patch("sys.argv", ["studio_plan", str(path)]), contextlib.redirect_stdout(stdout):
                self.assertEqual(main(), 0)
            record = json.loads(stdout.getvalue())["tasks"][0]
            self.assertEqual(record["blockers"], [{"reason": "owner_scope_missing"}])
            self.assertEqual(path.read_text(encoding="utf-8"), raw)
            stdout = io.StringIO()
            with (patch("sys.argv", ["studio_plan", str(path), "--format", "audit-jsonl"]),
                  contextlib.redirect_stdout(stdout)):
                self.assertEqual(main(), 0)
            self.assertEqual([json.loads(line)["event"] for line in stdout.getvalue().splitlines()],
                             ["plan_computed", "task_evaluated"])
            path.write_text("{}", encoding="utf-8")
            stdout, stderr = io.StringIO(), io.StringIO()
            with (patch("sys.argv", ["studio_plan", str(path)]), contextlib.redirect_stdout(stdout),
                  contextlib.redirect_stderr(stderr)):
                self.assertEqual(main(), 2)
            self.assertEqual(stdout.getvalue(), "")
            self.assertIn("Studio snapshot rejected", stderr.getvalue())
