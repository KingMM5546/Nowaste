#!/usr/bin/env python3
"""NoWaste asset manifest gate: real files, explicit provenance, and safe paths."""

import argparse
import json
import re
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
ALLOWED = {"planned", "generator_ready", "in_review", "approved"}
ORIGINS = {"original", "cc0", "cc-by", "commercial"}


def safe_file(root: Path, item: Any) -> bool:
    if not isinstance(item, str) or not item or "\\" in item or item.startswith("/"):
        return False
    pure = Path(item)
    if ".." in pure.parts or pure.is_absolute():
        return False
    try:
        (root / pure).resolve().relative_to(root.resolve())
        return True
    except ValueError:
        return False


def audit(data: Any, root: Path) -> list[str]:
    problems = []
    if not isinstance(data, dict) or data.get("schema_version") != 1:
        return ["manifest must be an object with schema_version=1"]
    entries = data.get("assets")
    if not isinstance(entries, list):
        return ["assets must be a list"]
    seen = set()
    for i, entry in enumerate(entries):
        prefix = f"assets[{i}]"
        if not isinstance(entry, dict):
            problems.append(f"{prefix}: expected object")
            continue
        asset_id = entry.get("id")
        if not isinstance(asset_id, str) or not re.fullmatch(r"[a-z][a-z0-9_]*", asset_id):
            problems.append(f"{prefix}: invalid id")
        elif asset_id in seen:
            problems.append(f"{prefix}: duplicate id {asset_id}")
        seen.add(asset_id)
        status = entry.get("status")
        if status not in ALLOWED:
            problems.append(f"{prefix}: unsupported status {status!r}")
            continue
        if entry.get("origin") not in ORIGINS:
            problems.append(f"{prefix}: source origin must be explicit")
        if entry.get("origin") != "original" and not entry.get("license_evidence"):
            problems.append(f"{prefix}: external source requires license_evidence")
        # Geometry is uncapped by policy. Keep counts for diagnostics only.
        # Reject the old ceiling field so it cannot quietly become a hard limit again.
        if "triangle_budget" in entry:
            problems.append(f"{prefix}: triangle_budget is obsolete; use optional triangle_count and measured LOD/performance evidence")
        triangle_count = entry.get("triangle_count")
        if triangle_count is not None and (type(triangle_count) is not int or triangle_count < 0):
            problems.append(f"{prefix}: triangle_count must be a non-negative integer when provided")
        dimensions = entry.get("expected_meters")
        if (not isinstance(dimensions, list) or len(dimensions) != 3 or
                any(not isinstance(v, (int, float)) or v <= 0 for v in dimensions)):
            problems.append(f"{prefix}: expected_meters must be 3 positive numbers")
        mandatory = ["brief", "generator", "source_blend", "export_glb", "godot_scene"]
        for field in mandatory:
            path = entry.get(field)
            if not safe_file(root, path):
                problems.append(f"{prefix}: invalid {field} path")
                continue
            required = (field == "brief" or
                        field == "generator" and status != "planned" or
                        field in ("source_blend", "export_glb") and status in ("in_review", "approved") or
                        field == "godot_scene" and status == "approved")
            if required and not (root / path).is_file():
                problems.append(f"{prefix}: {field} missing: {path}")
        if entry.get("origin") != "original" and entry.get("license_evidence"):
            path = entry["license_evidence"]
            if not safe_file(root, path) or not (root / path).is_file():
                problems.append(f"{prefix}: missing license_evidence")
    return problems


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        sample = {"schema_version": 1, "assets": [
            {"id": "duplicate", "status": "nonsense"},
            {"id": "duplicate", "status": "nonsense"},
        ]}
        errors = audit(sample, ROOT)
        if len(errors) < 2:
            raise AssertionError("asset audit did not detect invalid test data")
        # Accept arbitrarily detailed meshes without a fixed polygon cap.
        prototype = {
            "id": "high_fidelity_model", "status": "planned",
            "origin": "original", "expected_meters": [1.0, 1.0, 1.0],
            "brief": "docs/ASSET_BRIEFS/RECLAIM_01.md",
            "generator": "tools/blender/build_reclaim01.py",
            "source_blend": "assets/source/high_fidelity_model.blend",
            "export_glb": "assets/models/high_fidelity_model.glb",
            "godot_scene": "scenes/props/high_fidelity_model.tscn",
            "triangle_count": 10_000_000,
        }
        valid = {"schema_version": 1, "assets": [prototype]}
        if audit(valid, ROOT):
            raise AssertionError("uncapped model was incorrectly rejected")
        no_count = dict(prototype)
        no_count.pop("triangle_count")
        if audit({"schema_version": 1, "assets": [no_count]}, ROOT):
            raise AssertionError("optional triangle_count incorrectly required")
        legacy = dict(prototype)
        legacy["triangle_budget"] = 12000
        if not any("obsolete" in p for p in audit({"schema_version": 1, "assets": [legacy]}, ROOT)):
            raise AssertionError("legacy triangle budget was not rejected")
        negative = dict(prototype)
        negative["triangle_count"] = -1
        if not any("triangle_count" in p for p in audit({"schema_version": 1, "assets": [negative]}, ROOT)):
            raise AssertionError("invalid diagnostic triangle_count was not rejected")
        print("NOWASTE_ASSET_TEST_OK: invalid manifests rejected and uncapped geometry accepted")
        return 0
    manifest = ROOT / "assets" / "asset_manifest.json"
    try:
        contents = json.loads(manifest.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"NOWASTE_ASSET_FAIL: unable to read manifest: {exc}")
        return 1
    problems = audit(contents, ROOT)
    for problem in problems:
        print("NOWASTE_ASSET_FAIL:", problem)
    if problems:
        return 1
    print(f"NOWASTE_ASSET_OK: {len(contents['assets'])} assets checked; only listed status gates claimed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
