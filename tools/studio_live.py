"""Owner-signed, single-run Codex pilot. Produces a local review receipt only."""

import argparse
import hashlib
import http.client
import json
import math
import os
import re
import sqlite3
import stat
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from .studio_live_runtime import OfflineRuntime, TerminationUnverified
from .studio_pilot import PILOT_PATH, WorkerResult, review_handoff
from .studio_pilot_ledger import LIVE_STATES, Ledger, PilotRejected
from .studio_plan import plan
from .studio_plan_schema import (
    REPOSITORY, REQUIRED_CHECKS, canonical_digest, fields, hex_id, integer, parse_snapshot, reject_duplicate_keys,
)

POLICY_DIR = Path("/etc/nowaste-studio")
STATE_DIR = Path("/var/lib/nowaste-studio")
ISSUE = 85
BACKEND = "codex-oss-ollama"
PERMISSIONS = "offline-read-only-proposal"
SIGNER = "creative-director"
NAMESPACE = "nowaste-live-dispatch"
PERMIT_FIELDS = (
    "schema_version", "repository", "issue", "nonce", "scope_sha256", "plan_id", "base_ref", "base_sha",
    "backend", "permissions", "path", "model", "image", "expires_at", "seconds", "cpu_millis",
    "memory_mib", "log_bytes", "max_cost_usd",
)


def json_input(raw):
    return json.loads(raw, object_pairs_hook=reject_duplicate_keys)


def trusted_directory(path):
    for directory in (path, *path.parents):
        st = directory.lstat()
        if st.st_uid != 0 or not stat.S_ISDIR(st.st_mode) or st.st_mode & 0o022:
            raise PilotRejected("untrusted_policy_directory")


def trusted_file(name, max_bytes=32768):
    # Fail closed on a writable trust root or symlink. Policy is provisioned outside Git.
    trusted_directory(POLICY_DIR)
    path = POLICY_DIR / name
    with os.fdopen(os.open(path, os.O_RDONLY | os.O_NOFOLLOW), "rb") as handle:
        st = os.fstat(handle.fileno())
        if st.st_uid != 0 or not stat.S_ISREG(st.st_mode) or st.st_mode & 0o022:
            raise PilotRejected("untrusted_policy_file")
        return bounded_read(handle, max_bytes)


def bounded_read(handle, limit):
    data = handle.read(limit + 1)
    if len(data) > limit:
        raise PilotRejected("bounded_input_too_large")
    return data


def read_input(path, limit=131072):
    with path.open("rb") as handle:
        return bounded_read(handle, limit)


def verify_signature(raw, signature, signers, tool="/usr/bin/ssh-keygen"):
    with tempfile.TemporaryDirectory(prefix="nowaste-approval-") as directory:
        path = Path(directory) / "permit.sig"
        path.write_bytes(signature)
        result = subprocess.run(
            [tool, "-Y", "verify", "-f", str(signers), "-I", SIGNER, "-n", NAMESPACE, "-s", str(path)],
            input=raw, capture_output=True, timeout=5, check=False,
        )
    if result.returncode != 0:
        raise PilotRejected("owner_signature_invalid")


def verify_owner(raw, signature):
    trusted_file("allowed_signers")
    verify_signature(raw, signature, POLICY_DIR / "allowed_signers")


def require_current(permit, now):
    revoked = json_input(trusted_file("revoked.json"))
    if not isinstance(revoked, list) or any(not isinstance(nonce, str) for nonce in revoked):
        raise PilotRejected("revocation_list_invalid")
    if permit["nonce"] in revoked or now >= permit["expires_at"]:
        raise PilotRejected("owner_permit_revoked_or_expired")


def validate_permit(raw, snapshot_raw, policy, now):
    permit = fields(json_input(raw), PERMIT_FIELDS, "permit")
    expected = {"schema_version": 1, "repository": REPOSITORY, "issue": ISSUE, "base_ref": "dev",
                "backend": BACKEND, "permissions": PERMISSIONS, "path": PILOT_PATH,
                "model": policy["model"], "image": policy["image"], "max_cost_usd": 0}
    if (any(permit[key] != value for key, value in expected.items())
            or type(permit["max_cost_usd"]) is not int or type(permit["schema_version"]) is not int):
        raise PilotRejected("permit_outside_live_pilot")
    hex_id(permit["nonce"], 32, "permit.nonce")
    hex_id(permit["base_sha"], 40, "permit.base_sha")
    for key, lower, upper in (("seconds", 1, 300), ("cpu_millis", 250, 4000),
                              ("memory_mib", 4096, 49152), ("log_bytes", 1024, 65536)):
        integer(permit[key], lower, min(upper, policy[key]), f"permit.{key}")
    integer(permit["expires_at"], math.ceil(now) + permit["seconds"], int(now) + 900, "permit.expires_at")
    report = plan(parse_snapshot(snapshot_raw))
    task = next((task for task in report["tasks"] if task["issue"] == ISSUE), None)
    if (task is None or task["state"] != "eligible" or task["role"] != "[Dev]" or task["gate"] != 0
            or task["kind"] != "standard" or task["write_paths"] != [PILOT_PATH]
            or task["depends_on"] or task["target_ref"] != "dev" or task["pr"] is not None):
        raise PilotRejected("work_order_not_eligible_for_live_pilot")
    if (permit["base_sha"] != report["dev_sha"] or permit["plan_id"] != report["plan_id"]
            or permit["scope_sha256"] != task["scope_sha256"]):
        raise PilotRejected("permit_does_not_bind_current_work_order")
    return permit, task, report["dev_validation"]["run_url"].rsplit("/", 1)[1]


def github_get(path, expected=200):
    connection = http.client.HTTPSConnection("api.github.com", timeout=5)
    try:
        connection.request("GET", f"/repos/{REPOSITORY}/{path}", headers={
            "Accept": "application/vnd.github+json", "User-Agent": "nowaste-studio-live",
        })
        response = connection.getresponse()
        if response.status != expected:
            raise PilotRejected("github_evidence_unavailable_or_mismatched")
        return json_input(bounded_read(response, 524288))
    finally:
        connection.close()


def verify_github(permit, run_number, integration_pr, get=github_get):
    sha = permit["base_sha"]
    branch = get("branches/dev")
    if branch.get("protected") is not True or branch["commit"]["sha"] != sha:
        raise PilotRejected("dev_changed_or_unprotected")
    rules = get("rules/branches/dev")
    strict_checks = {
        check["context"] for rule in rules if rule["type"] == "required_status_checks"
        and rule["parameters"].get("strict_required_status_checks_policy") is True
        for check in rule["parameters"]["required_status_checks"]
    }
    if not set(REQUIRED_CHECKS) <= strict_checks or not any(rule["type"] == "pull_request" for rule in rules):
        raise PilotRejected("required_dev_rules_not_verified")
    issue = get(f"issues/{ISSUE}")
    if issue["state"] != "open" or issue.get("pull_request"):
        raise PilotRejected("pilot_issue_not_open")
    integration = get(f"pulls/{integration_pr}")
    if integration.get("merged") is not True or integration["base"]["ref"] != "dev":
        raise PilotRejected("live_controller_governance_pr_not_merged")
    merged_sha = hex_id(integration["merge_commit_sha"], 40, "integration.merge_commit_sha")
    if merged_sha != sha:
        comparison = get(f"compare/{merged_sha}...{sha}")
        if comparison["status"] != "ahead" or comparison["merge_base_commit"]["sha"] != merged_sha:
            raise PilotRejected("live_controller_merge_absent_from_dev")
    run = get(f"actions/runs/{run_number}")
    if any(run.get(key) != value for key, value in {
        "head_sha": sha, "head_branch": "dev", "event": "push", "status": "completed",
        "conclusion": "success", "path": ".github/workflows/godot-validation.yml",
    }.items()):
        raise PilotRejected("live_dev_ci_not_verified")
    jobs = get(f"actions/runs/{run_number}/jobs?filter=latest")["jobs"]
    checks = [job for job in jobs if job.get("name") == "validate"]
    if (len(checks) != 1 or checks[0].get("conclusion") != "success"
            or checks[0].get("status") != "completed"):
        raise PilotRejected("live_validate_job_not_verified")
    # A 404 from the pinned public repo is required because this pilot proposes an addition only.
    get(f"contents/{PILOT_PATH}?ref={sha}", expected=404)


def verify_result(capture, run):
    if capture.reason or capture.returncode:
        raise PilotRejected(capture.reason or "worker_process_failed")
    session = message = usage = None
    allowed = {"thread.started", "turn.started", "turn.completed", "item.started", "item.updated", "item.completed"}
    started = completed = False
    for line in capture.stdout.splitlines():
        event = json_input(line)
        if completed or not isinstance(event, dict) or event.get("type") not in allowed:
            raise PilotRejected("unexpected_worker_event")
        event_type = event["type"]
        if event_type == "thread.started":
            candidate = event.get("thread_id")
            if session or not isinstance(candidate, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,100}", candidate):
                raise PilotRejected("worker_session_invalid")
            session = candidate
        elif event_type == "turn.started":
            if not session or started:
                raise PilotRejected("expected_one_worker_turn")
            started = True
        elif event_type.startswith("item."):
            if not started:
                raise PilotRejected("worker_item_before_turn")
            item = event["item"]
            if item.get("type") not in {"reasoning", "agent_message"}:
                raise PilotRejected("worker_used_disallowed_tool")
            if event_type == "item.completed" and item["type"] == "agent_message":
                message = item["text"]
        elif event_type == "turn.completed":
            usage = event.get("usage")
            completed = True
    keys = ("input_tokens", "cached_input_tokens", "output_tokens")
    if (not session or not started or not message or not isinstance(usage, dict)
            or any(type(usage.get(key)) is not int or usage[key] < 0 for key in keys)
            or usage["cached_input_tokens"] > usage["input_tokens"]):
        raise PilotRejected("worker_result_or_usage_missing")
    result = fields(json_input(message), ("path", "content"), "worker result")
    if not isinstance(result["content"], str) or len(result["content"].splitlines()) > 30:
        raise PilotRejected("worker_markdown_line_limit")
    if re.search(r"[<>]|(?:https?://|!\[|\x1b)", result["content"], re.IGNORECASE):
        raise PilotRejected("worker_markdown_contains_active_content")
    handoff = review_handoff(WorkerResult(result["path"], result["content"], 0), run)
    del handoff["usage_units"]
    return {**handoff, "mode": "live", "session_id": session, "backend": BACKEND,
            "proposed_pr_title": "[Dev] Add a studio pilot handoff checklist", "token_usage": {key: usage[key] for key in keys},
            "publication_authorized": False}


def execute(ledger, raw, signature, snapshot, policy, *, runtime=None, authenticate=verify_owner,
            current=require_current, evidence=verify_github, clock=time.time):
    authenticate(raw, signature)
    permit, task, validation_run = validate_permit(raw, snapshot, policy, clock())
    current(permit, clock())
    evidence(permit, validation_run, policy["integration_pr"])
    runtime = runtime if runtime is not None else OfflineRuntime()
    runtime.preflight(permit["image"])
    run_id = canonical_digest({"mode": "live", "dispatch_key": task["dispatch_key"]})
    name = f"nowaste-pilot-{permit['nonce']}"
    units = math.ceil(permit["cpu_millis"] * permit["seconds"] / 1000)
    with ledger.transaction() as audit:
        if audit.stopped:
            raise PilotRejected("live_pilot_stopped")
        if audit.deliveries or audit.runs:
            raise PilotRejected("single_live_pilot_already_reserved")
        if audit.available_units() < units:
            raise PilotRejected("compute_reserve_exhausted")
        current(permit, clock())
        if clock() + permit["seconds"] > permit["expires_at"]:
            raise PilotRejected("owner_permit_expires_before_deadline")
        audit.append("reserved", run_id=run_id, delivery_id=permit["nonce"], request_hash=canonical_digest(permit),
                     dispatch_key=task["dispatch_key"], issue=ISSUE, base_sha=permit["base_sha"],
                     path=PILOT_PATH, reserved_units=units, container=name,
                     signature_sha256=hashlib.sha256(signature).hexdigest(),
                     permit=permit, validation_run=validation_run)
        run = dict(audit.runs[run_id])
        audit.transition(run_id, "reserved", "starting")

    def check(audit):
        if audit.stopped:
            raise PilotRejected("live_pilot_stopped")
        current(permit, clock())

    def poll():
        with ledger.transaction() as audit:
            check(audit)

    def acknowledge():
        with ledger.transaction() as audit:
            check(audit)
            audit.transition(run_id, "starting", "running")

    job = {"model": permit["model"], "path": PILOT_PATH,
           "prompt": (f"You are the [Dev] worker on NoWaste II issue #{ISSUE} for Dev {permit['base_sha']}. "
                      f"{task['objective']} {' '.join(task['acceptance'])} "
                      "Return path and Markdown content as the final JSON. Use no tools or shell commands.")}
    try:
        capture = runtime.run(permit, name, job, poll, acknowledge)
    except TerminationUnverified:
        # Keep the reservation pending an operator-confirmed termination.
        raise
    handoff, failure = None, None
    try:
        handoff = verify_result(capture, run)
        evidence(permit, validation_run, policy["integration_pr"])
    except (ValueError, KeyError, TypeError, OSError, http.client.HTTPException) as exc:
        failure = str(exc) if isinstance(exc, PilotRejected) else "result_or_live_evidence_invalid"
        handoff = None
    with ledger.transaction() as audit:
        if handoff is not None:
            try:
                check(audit)
            except (ValueError, OSError, KeyError):
                handoff, failure = None, "live_grant_no_longer_current"
        state = audit.runs[run_id]["state"]
        if state not in LIVE_STATES:
            raise PilotRejected("stale_run_transition")
        logs = {"stdout": capture.stdout.decode(errors="replace"), "stderr": capture.stderr.decode(errors="replace")}
        audit.transition(run_id, state, "review" if handoff else "failed", handoff=handoff,
                         reason=failure, logs=logs, charged_units=units)
        return {"run_id": run_id, "state": audit.runs[run_id]["state"], "reason": failure, "handoff": handoff}


def load_policy():
    hooks = POLICY_DIR / "empty-hooks"
    trusted_directory(hooks)
    if any(hooks.iterdir()):
        raise PilotRejected("custom_container_hooks_forbidden")
    trusted_file("containers.conf")
    raw = json_input(trusted_file("policy.json"))
    policy = fields(raw, ("image", "model", "integration_pr", "seconds", "cpu_millis", "memory_mib",
                          "log_bytes", "compute_units"), "policy")
    if (not isinstance(policy["image"], str) or not re.fullmatch(r"sha256:[a-f0-9]{64}", policy["image"])
            or not isinstance(policy["model"], str) or not re.fullmatch(r"[a-z0-9_-]+:[a-z0-9_-]+", policy["model"])):
        raise PilotRejected("policy_requires_local_pinned_image_and_model")
    for key in ("integration_pr", "seconds", "cpu_millis", "memory_mib", "log_bytes", "compute_units"):
        integer(policy[key], 1, 2**31 - 1, f"policy.{key}")
    return policy


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    dispatch = actions.add_parser("dispatch")
    for name in ("permit", "signature", "snapshot"):
        dispatch.add_argument(name, type=Path)
    actions.add_parser("stop")
    actions.add_parser("audit")
    actions.add_parser("preflight")
    recover = actions.add_parser("recover")
    recover.add_argument("run_id")
    recover.add_argument("--confirm-controller-stopped", action="store_true")
    args = parser.parse_args()
    try:
        if sys.platform != "linux" or os.geteuid() == 0:
            raise PilotRejected("dedicated_rootless_linux_required")
        os.umask(0o077)
        policy = load_policy()
        if args.action == "preflight":
            OfflineRuntime().preflight(policy["image"])
            print("Rootless runtime and pinned local image verified; no worker started")
            return 0
        st = STATE_DIR.lstat()
        if not stat.S_ISDIR(st.st_mode) or st.st_uid != os.geteuid() or st.st_mode & 0o077:
            raise PilotRejected("live_ledger_directory_must_be_private")
        database = STATE_DIR / "pilot.sqlite3"
        if database.is_symlink() or (database.exists() and database.stat().st_mode & 0o077):
            raise PilotRejected("live_ledger_file_must_be_private")
        ledger = Ledger(database, budget_units=policy["compute_units"], mode="live")
        if args.action == "stop":
            ledger.stop()
        elif args.action == "audit":
            with ledger.transaction() as audit:
                for event in audit.events:
                    print(json.dumps(event, sort_keys=True))
        elif args.action == "recover":
            with ledger.transaction() as audit:
                record = audit.runs.get(args.run_id)
                if not audit.stopped or not record or not args.confirm_controller_stopped:
                    raise PilotRejected("live_stop_and_operator_confirmation_required")
                if record["state"] in LIVE_STATES:
                    OfflineRuntime().remove(record["container"])
                    audit.transition(args.run_id, record["state"], "interrupted", charged_units=record["reserved_units"],
                                     reason="controller_and_container_stopped")
                print(json.dumps({"run_id": args.run_id, "state": record["state"]}))
        else:
            result = execute(ledger, read_input(args.permit, 8192), read_input(args.signature, 8192),
                             read_input(args.snapshot), policy)
            print(json.dumps(result, indent=2, sort_keys=True))
            return 0 if result["state"] == "review" else 1
        return 0
    except (ValueError, OSError, KeyError, TypeError, sqlite3.Error, subprocess.TimeoutExpired,
            http.client.HTTPException) as exc:
        reason = str(exc) if isinstance(exc, PilotRejected) else type(exc).__name__
        print(f"Live pilot refused or held: {reason}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
