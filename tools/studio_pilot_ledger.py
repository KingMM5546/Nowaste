"""Transactional, append-only local audit storage for the simulated pilot."""

import json
import sqlite3
import time
from contextlib import contextmanager
from pathlib import Path

from .studio_plan_schema import canonical_digest

LIVE_STATES = {"reserved", "starting", "running"}
SCHEMA = """
CREATE TABLE IF NOT EXISTS audit (
    sequence INTEGER PRIMARY KEY,
    payload TEXT NOT NULL,
    digest TEXT NOT NULL
);
CREATE TRIGGER IF NOT EXISTS audit_no_update BEFORE UPDATE ON audit BEGIN
    SELECT RAISE(ABORT, 'audit events are append-only');
END;
CREATE TRIGGER IF NOT EXISTS audit_no_delete BEFORE DELETE ON audit BEGIN
    SELECT RAISE(ABORT, 'audit events are append-only');
END;
"""


class PilotRejected(ValueError):
    """The runner cannot establish the preconditions for a safe transition."""


class Audit:
    def __init__(self, connection, mode):
        self.connection = connection
        self.mode = mode
        self.events = []
        self.runs = {}
        self.deliveries = {}
        self.stopped = False
        self.budget = None
        previous = None
        rows = connection.execute("SELECT sequence, payload, digest FROM audit ORDER BY sequence")
        for sequence, payload, digest in rows:
            try:
                event = json.loads(payload)
                if (sequence != len(self.events) + 1 or event["sequence"] != sequence or event["mode"] != mode
                        or event["previous"] != previous or canonical_digest(event) != digest):
                    raise ValueError("invalid chain")
                self.apply(event, digest)
            except (ValueError, KeyError, TypeError) as exc:
                raise PilotRejected("audit_integrity_uncertain") from exc
            previous = digest

    def apply(self, event, digest):
        self.events.append({**event, "digest": digest})
        kind, data = event["event"], event["data"]
        if kind == "initialized":
            self.budget = data["budget_units"]
        elif kind == "stopped":
            self.stopped = True
        elif kind in {"reserved", "duplicate_delivery"}:
            self.deliveries[data["delivery_id"]] = (data["request_hash"], data["run_id"])
        if kind == "reserved":
            self.runs[data["run_id"]] = {**data, "state": kind}
        elif kind not in {"initialized", "stopped", "duplicate_delivery"}:
            run = self.runs[data["run_id"]]
            run.update({**data, "state": kind})

    def append(self, kind, **data):
        event = {
            "schema_version": 1,
            "mode": self.mode,
            "sequence": len(self.events) + 1,
            "previous": self.events[-1]["digest"] if self.events else None,
            "unix_seconds": int(time.time()),
            "event": kind,
            "data": data,
        }
        digest = canonical_digest(event)
        self.connection.execute("INSERT INTO audit VALUES (?, ?, ?)",
                                (event["sequence"], json.dumps(event, sort_keys=True), digest))
        self.apply(event, digest)

    def transition(self, run_id, expected, state, **data):
        run = self.runs.get(run_id)
        if run is None or run["state"] != expected:
            raise PilotRejected("stale_run_transition")
        self.append(state, run_id=run_id, **data)

    def available_units(self):
        committed = sum(run.get("charged_units", run["reserved_units"]) for run in self.runs.values())
        return self.budget - committed


class Ledger:
    def __init__(self, path, *, budget_units=None, mode="simulation"):
        if mode not in {"simulation", "live"}:
            raise PilotRejected("unknown_ledger_mode")
        if budget_units is not None and (type(budget_units) is not int or budget_units < 0):
            raise PilotRejected("invalid_simulation_budget")
        if budget_units is None and not Path(path).is_file():
            raise PilotRejected("ledger_missing")
        self.path = path
        self.mode = mode
        with self.connection() as connection:
            connection.executescript(SCHEMA)
        with self.transaction() as audit:
            if not audit.events:
                if budget_units is None:
                    raise PilotRejected("ledger_has_no_budget")
                audit.append("initialized", budget_units=budget_units)
            elif budget_units is not None and budget_units != audit.budget:
                raise PilotRejected("ledger_budget_changed")

    @contextmanager
    def connection(self):
        connection = sqlite3.connect(self.path, timeout=5, isolation_level=None)
        try:
            connection.execute("PRAGMA synchronous=FULL")
            yield connection
        finally:
            connection.close()

    @contextmanager
    def transaction(self):
        # Lock before replay so two processes cannot reserve from the same old state.
        with self.connection() as connection:
            connection.execute("BEGIN IMMEDIATE")
            with connection:
                yield Audit(connection, self.mode)

    def stop(self):
        with self.transaction() as audit:
            if not audit.stopped:
                audit.append("stopped")

    def recover(self, run_id, *, confirmed_stopped=False):
        with self.transaction() as audit:
            run = audit.runs.get(run_id)
            if run is None:
                raise PilotRejected("unknown_run")
            if run["state"] in LIVE_STATES:
                if not confirmed_stopped:
                    raise PilotRejected("operator_confirmation_required")
                charge = 0 if run["state"] == "reserved" else run["reserved_units"]
                audit.transition(run_id, run["state"], "interrupted", charged_units=charge,
                                 reason="operator_confirmed_runner_stopped")
            return dict(run)
