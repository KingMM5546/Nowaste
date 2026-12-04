import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path

from tools.studio_live import (
    BACKEND, NAMESPACE, PERMISSIONS, SIGNER, execute, validate_permit, verify_github, verify_signature,
)
from tools.studio_live_runtime import Capture, OfflineRuntime, TerminationUnverified
from tools.studio_pilot import PILOT_PATH, demo_work_order
from tools.studio_pilot_ledger import Ledger, PilotRejected
from tools.studio_plan import plan
from tools.studio_plan_schema import parse_snapshot, scope_digest

NOW = 1000
IMAGE = "sha256:" + "d" * 64
POLICY = {"image": IMAGE, "model": "gpt-oss:20b", "integration_pr": 123, "seconds": 300,
          "cpu_millis": 4000, "memory_mib": 24576, "log_bytes": 65536, "compute_units": 1200}
USAGE = {"input_tokens": 800, "cached_input_tokens": 0, "output_tokens": 80}


def inputs(**changes):
    snapshot = demo_work_order()
    task = snapshot["tasks"][0]
    task.update(issue=85, role="Dev", **changes)
    snapshot["issue_approvals"][0].update(issue=85, scope_sha256=scope_digest(task),
                                        evidence="https://github.com/KingMM5546/Nowaste/issues/85#issuecomment-1")
    raw = json.dumps(snapshot)
    report = plan(parse_snapshot(raw))
    permit = {"schema_version": 1, "repository": snapshot["repository"], "issue": 85, "nonce": "f" * 32,
              "scope_sha256": report["tasks"][0]["scope_sha256"], "plan_id": report["plan_id"],
              "base_ref": "dev", "base_sha": report["dev_sha"], "backend": BACKEND, "permissions": PERMISSIONS,
              "path": PILOT_PATH, "model": POLICY["model"], "image": IMAGE, "max_cost_usd": 0,
              "expires_at": NOW + 400, "seconds": 120, "cpu_millis": 2000, "memory_mib": 24576, "log_bytes": 16000}
    return raw, permit


def output(path=PILOT_PATH, content="# Review checklist\n", usage=USAGE, extra=()):
    events = [{"type": "thread.started", "thread_id": "fixture-thread"}, {"type": "turn.started"}, *extra,
              {"type": "item.completed", "item": {"type": "agent_message",
                                                    "text": json.dumps({"path": path, "content": content})}},
              {"type": "turn.completed", "usage": usage}]
    return Capture("\n".join(json.dumps(event) for event in events).encode(), b"", 0)


class FixtureRuntime:
    def __init__(self, ledger, capture=None, hook=None):
        self.ledger = ledger
        self.capture = capture if capture is not None else output()
        self.hook = hook
        self.calls = 0

    def preflight(self, image):
        if image != IMAGE:
            raise AssertionError("unexpected worker image")

    def run(self, permit, name, job, poll, acknowledge):
        self.calls += 1
        with self.ledger.transaction() as audit:
            if next(iter(audit.runs.values()))["state"] != "starting":
                raise AssertionError("launch intent was not durable")
        poll()
        acknowledge()
        if self.hook:
            self.hook()
        return self.capture


class StudioLiveTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.directory = Path(temp.name)
        self.ledger = Ledger(self.directory / "live.sqlite3", mode="live", budget_units=1200)
        self.snapshot, self.permit = inputs()
        self.runtime = FixtureRuntime(self.ledger)
        self.revoked = False
        self.evidence_count = 0

    def authenticate(self, raw, signature):
        if signature != b"test-only evidence":
            raise PilotRejected("owner_signature_invalid")

    def current(self, permit, now):
        if self.revoked or now >= permit["expires_at"]:
            raise PilotRejected("owner_permit_revoked_or_expired")

    def evidence(self, permit, run, integration):
        self.evidence_count += 1
        if (run, integration) != ("1", 123):
            raise AssertionError("unexpected evidence inputs")

    def execute(self, signature=b"test-only evidence", evidence=None):
        raw = json.dumps(self.permit).encode()
        return execute(self.ledger, raw, signature, self.snapshot, POLICY, runtime=self.runtime,
                       authenticate=self.authenticate, current=self.current, evidence=evidence or self.evidence,
                       clock=lambda: NOW)

    def test_signed_scope_runs_once_and_returns_only_review_artifact(self):
        run = self.execute()
        self.assertEqual(run["state"], "review")
        self.assertEqual(run["handoff"]["session_id"], "fixture-thread")
        self.assertEqual(run["handoff"]["token_usage"], USAGE)
        self.assertFalse(run["handoff"]["publication_authorized"])
        self.assertEqual(self.evidence_count, 2)
        with self.assertRaisesRegex(PilotRejected, "single_live_pilot_already_reserved"):
            self.execute()
        self.assertEqual(self.runtime.calls, 1)
        with self.ledger.transaction() as audit:
            self.assertEqual([event["event"] for event in audit.events],
                             ["initialized", "reserved", "starting", "running", "review"])
            self.assertTrue(all(event["mode"] == "live" for event in audit.events))

    def test_signature_stale_scope_cost_and_expiry_refuse_before_reservation(self):
        with self.assertRaisesRegex(PilotRejected, "owner_signature_invalid"):
            self.execute(signature=b"invalid")
        for key, value, reason in (("base_sha", "b" * 40, "permit_does_not_bind"),
                                   ("max_cost_usd", 1, "permit_outside_live_pilot"),
                                   ("seconds", 301, "permit.seconds"),
                                   ("expires_at", NOW + 20, "permit.expires_at"),
                                   ("path", ".github/workflows/unsafe.yml", "permit_outside_live_pilot")):
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, reason):
                original = self.permit[key]
                self.permit[key] = value
                try:
                    self.execute()
                finally:
                    self.permit[key] = original
        self.assertEqual(self.runtime.calls, 0)
        with self.ledger.transaction() as audit:
            self.assertFalse(audit.runs)

    def test_protected_paths_and_new_milestone_are_ineligible_even_with_permit(self):
        for changes in ({"write_paths": [".github/workflows/new.yml"], "excluded_paths": []}, {"gate": 2}):
            with self.subTest(changes=changes), self.assertRaisesRegex(PilotRejected, "work_order_not_eligible"):
                self.snapshot, self.permit = inputs(**changes)
                self.execute()
        self.assertEqual(self.runtime.calls, 0)

    def test_budget_stop_and_missing_preflight_block_launch(self):
        self.ledger = Ledger(self.directory / "budget.sqlite3", mode="live", budget_units=1)
        with self.assertRaisesRegex(PilotRejected, "compute_reserve_exhausted"):
            self.execute()
        self.ledger.stop()
        with self.assertRaisesRegex(PilotRejected, "live_pilot_stopped"):
            self.execute()
        self.assertEqual(self.runtime.calls, 0)

        class MissingRuntime(FixtureRuntime):
            def preflight(self, image):
                raise PilotRejected("reviewed_local_image_missing")

        self.runtime = MissingRuntime(self.ledger)
        with self.assertRaisesRegex(PilotRejected, "reviewed_local_image_missing"):
            self.execute()
        self.assertEqual(self.runtime.calls, 0)

    def test_stop_or_revocation_quarantines_a_completed_worker_result(self):
        self.runtime.hook = lambda: setattr(self, "revoked", True)
        run = self.execute()
        self.assertEqual((run["state"], run["reason"], run["handoff"]),
                         ("failed", "live_grant_no_longer_current", None))

    def test_dev_drift_after_worker_prevents_review_handoff(self):
        def changed(permit, run, integration):
            self.evidence(permit, run, integration)
            if self.evidence_count == 2:
                raise PilotRejected("dev_changed_or_unprotected")

        result = self.execute(evidence=changed)
        self.assertEqual((result["state"], result["reason"], result["handoff"]),
                         ("failed", "dev_changed_or_unprotected", None))

    def test_worker_tool_use_wrong_path_missing_usage_and_timeout_are_rejected(self):
        cases = [(output(path="scripts/worker.gd"), "result_path_forbidden"),
                 (output(content="![tracking](https://example.invalid/pixel)\n"),
                  "worker_markdown_contains_active_content"),
                 (output(usage=None), "worker_result_or_usage_missing"),
                 (output(extra=[{"type": "item.started", "item": {"type": "command_execution"}}]),
                  "worker_used_disallowed_tool"),
                 (replace(output(), reason="wall_deadline"), "wall_deadline")]
        for index, (capture, reason) in enumerate(cases):
            with self.subTest(reason=reason):
                self.ledger = Ledger(self.directory / f"case-{index}.sqlite3", mode="live", budget_units=1200)
                self.runtime = FixtureRuntime(self.ledger, capture=capture)
                result = self.execute()
                self.assertEqual((result["state"], result["reason"], result["handoff"]), ("failed", reason, None))

    def test_uncertain_termination_keeps_the_reservation(self):
        def lose_ack():
            raise TerminationUnverified("container_exit_unverified")

        self.runtime.hook = lose_ack
        with self.assertRaises(TerminationUnverified):
            self.execute()
        with self.ledger.transaction() as audit:
            self.assertEqual(next(iter(audit.runs.values()))["state"], "running")
        with self.assertRaisesRegex(PilotRejected, "single_live_pilot_already_reserved"):
            self.execute()

    def test_simulated_ledger_cannot_be_opened_as_live(self):
        path = self.directory / "simulated.sqlite3"
        Ledger(path, budget_units=3)
        with self.assertRaisesRegex(PilotRejected, "audit_integrity_uncertain"):
            Ledger(path, mode="live")

    def test_git_hub_proof_requires_governance_merge_exact_protected_dev_and_real_push_check(self):
        sha = self.permit["base_sha"]
        run = {"head_sha": sha, "head_branch": "dev", "event": "push", "status": "completed",
               "conclusion": "success", "path": ".github/workflows/godot-validation.yml"}
        responses = {
            "branches/dev": {"protected": True, "commit": {"sha": sha}},
            "rules/branches/dev": [{"type": "pull_request"}, {"type": "required_status_checks", "parameters": {
                "strict_required_status_checks_policy": True,
                "required_status_checks": [{"context": name} for name in ("validate", "verify_role", "verify_provenance")],
            }}],
            "issues/85": {"state": "open"},
            "pulls/123": {"merged": True, "merge_commit_sha": sha, "base": {"ref": "dev"}},
            "actions/runs/1": run,
            "actions/runs/1/jobs?filter=latest": {"jobs": [
                {"name": "validate", "status": "completed", "conclusion": "success"}
            ]},
            f"contents/{PILOT_PATH}?ref={sha}": {},
        }

        def get(path, expected=200):
            self.assertEqual(expected, 404 if path.startswith("contents/") else 200)
            return responses[path]

        verify_github(self.permit, "1", 123, get)
        run["event"] = "workflow_dispatch"
        with self.assertRaisesRegex(PilotRejected, "live_dev_ci_not_verified"):
            verify_github(self.permit, "1", 123, get)
        responses["pulls/123"]["merged"] = False
        with self.assertRaisesRegex(PilotRejected, "live_controller_governance_pr_not_merged"):
            verify_github(self.permit, "1", 123, get)

    def test_container_command_and_inspection_fail_closed_on_host_mount_or_missing_limits(self):
        memory = self.permit["memory_mib"] * 1024**2
        podman_config = {"HostConfig": {"NetworkMode": "none", "ReadonlyRootfs": True, "Privileged": False,
                                        "PidsLimit": 128, "CpuPeriod": 100000, "CpuQuota": 200000,
                                        "Memory": memory, "MemorySwap": memory},
                         "Config": {"User": "65532:65532"}, "Mounts": [{"Type": "tmpfs", "Destination": "/tmp"}]}
        runtime = OfflineRuntime()
        runtime.podman = lambda *_args: subprocess.CompletedProcess([], 0, json.dumps([podman_config]).encode(), b"")
        cmd = runtime.command(self.permit, "fixture")
        self.assertIn("--network=none", cmd)
        self.assertIn("--pull=never", cmd)
        self.assertIn("--timeout=120", cmd)
        runtime.inspect("fixture", self.permit)
        podman_config["Mounts"].append({"Type": "bind", "Destination": "/run/secrets"})
        with self.assertRaisesRegex(PilotRejected, "container_isolation_or_limits_mismatch"):
            runtime.inspect("fixture", self.permit)
        podman_config["Mounts"].pop()
        podman_config["HostConfig"]["CpuQuota"] = 0
        with self.assertRaisesRegex(PilotRejected, "container_isolation_or_limits_mismatch"):
            runtime.inspect("fixture", self.permit)

    def test_openssh_verifies_exact_message_using_only_the_public_key(self):
        tool = shutil.which("ssh-keygen")
        self.assertIsNotNone(tool, "OpenSSH client is required for the live-approval test")
        key = self.directory / "ephemeral-test-key"
        message = self.directory / "fixture-permit.json"
        signers = self.directory / "allowed_signers"
        message.write_bytes(b'{"fixture":true}')
        subprocess.run([tool, "-q", "-t", "ed25519", "-N", "", "-f", str(key)], check=True, capture_output=True)
        signers.write_text(f"{SIGNER} {key.with_suffix('.pub').read_text().strip()}\n", encoding="ascii")
        subprocess.run([tool, "-Y", "sign", "-f", str(key), "-n", NAMESPACE, str(message)],
                       check=True, capture_output=True)
        signature = message.with_suffix(".json.sig").read_bytes()
        key.unlink()
        verify_signature(message.read_bytes(), signature, signers, tool)
        with self.assertRaisesRegex(PilotRejected, "owner_signature_invalid"):
            verify_signature(b'{"fixture":false}', signature, signers, tool)

    @unittest.skipUnless(sys.platform == "linux", "production pipe selector is Linux-only")
    def test_inert_process_transport_bounds_logs_and_wall_time(self):
        class InertRuntime(OfflineRuntime):
            def environment(self):
                return {}

            def inspect(self, name, permit):
                pass

            def remove(self, name):
                self.removed = True

        cases = [
            ("import sys; print(sys.stdin.read())", None),
            ("print('x' * 10000)", "worker_log_limit"),
            ("import time; time.sleep(10)", "wall_deadline"),
        ]
        for script, expected in cases:
            with self.subTest(expected=expected):
                def spawn(_command, **kwargs):
                    return subprocess.Popen((sys.executable, "-B", "-c", script), **kwargs)

                runtime = InertRuntime(invoke=lambda *args, **kw: subprocess.CompletedProcess([], 0, b"", b""),
                                       spawn=spawn)
                permit = {**self.permit, "seconds": 1, "log_bytes": 1024}
                capture = runtime.run(permit, "fixture", {"prompt": "inert"}, lambda: None, lambda: None)
                self.assertEqual(capture.reason, expected)
                self.assertLessEqual(len(capture.stdout) + len(capture.stderr), 1024)
                self.assertTrue(runtime.removed)
