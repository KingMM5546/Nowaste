<!-- REQUIRED: New AI PR titles begin [Art], [Dev], [QA], [Design], [Project Manager],
[Research], [Audio], [Cinematic], [Release], or [Security]. Personally
performed Creative Director actions begin "* ". AI agents NEVER use "* ".
See docs/ATTRIBUTION_POLICY.md. -->

## Goal / player-facing behavior

## Deliverable / linked GitHub issue

## Responsible production track (if relevant)
- [ ] Art / Blender
- [ ] World / Godot
- [ ] QA / Validation
- [ ] Project Management / Documentation
- [ ] Other / non-studio change

## Changed files / systems, scope exclusions, and risks

## How to test (exact steps)

## Automated verification (record actual commands, output and commit SHA)
- [ ] Fresh Godot 4.7.2 import
- [ ] Main-scene `tests/smoke.gd` and relevant route/night tests run
- [ ] GitHub `Godot Validation` action passed (link exact run)
- [ ] No blocking parser/runtime errors
- [ ] Asset manifest/audit passed if asset work
- [ ] Blender generator/export actually executed if new art; attach real .blend and .glb (syntax check alone is insufficient)

## Visual / physical QA (if relevant)
- [ ] Real unedited Godot screenshots/video attached
- [ ] Day and night readability checked
- [ ] Collision and accessible routes tested
- [ ] HUD and controls checked from first-person view
- [ ] Scale, FPS and authoring platform recorded
- [ ] Current quality gate met

## Risks, remaining defects, limitations, and what was not tested

## Dev merge ownership vs release approval
- [ ] Scoped Dev feature: responsible AI agent may merge **only to dev** after `tools/dev_merge_guard.py` reports READY and exact-head 3/3 CI pass
- [ ] If governance/security workflow files changed, seek Creative Director review; no agent self-merge
- [ ] Staging/Production promotion: only personal Creative Director approval and merge
- [ ] If broken post-merge, follow `docs/DEV_ROLLBACK.md` (revert PR, no force-push)

## Branch and environment
- [ ] Feature/art/QA PR into dev (normal)
- [ ] dev → staging (release-candidate review)
- [ ] staging → main (production release, explicit owner approval)
- [ ] Head/base follows promotion policy; Godot Validation + Attribution + Promotion exact-head checks pass; current dev base (for Dev PRs)

## Environment promotion only
Release candidate SHA:
Godot engine / Windows build evidence:
Exact CI links and check outcomes:
Known blockers / accepted defects:
Creative Director: APPROVE / REJECT
