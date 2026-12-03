# NoWaste - Development Rules for AI Agents

## Purpose
Build a beautiful, readable, genuinely fun first-person environmental-cleanup incremental game. The authoritative first milestone is ONE complete street, not an entire city.

## Source of truth
- The Git repository is canonical. Never rebuild from an old ZIP or silently import a previous NoWaste implementation.
- Read `GAME_VISION.md`, `ART_BIBLE.md`, and `docs/QUALITY_GATES.md` before starting work.
- Preserve approved art, scene layouts, interactions, and design decisions. Propose a change in a PR before replacing any approved work.
- Use Godot 4.7.2 Standard, GDScript, and Forward+ unless the project owner approves a different version or renderer.
- Keep changes focused and reviewable. Each PR must have one objective and explicit acceptance criteria.

## Mandatory workflow
1. Inspect the affected scenes, scripts, dependencies, tests, and project settings.
2. State the intended behavior, relevant risks, and the files to be changed.
3. Implement the smallest complete change on a dedicated branch or worktree. Do not edit other agents' worktrees.
4. Run a fresh project import, script/test checks, and the automated smoke test. Record the exact commands and results.
5. If the change affects appearance, controls, collision, navigation, or pacing, run the project in the actual Godot renderer and attach genuine in-engine screenshots or video.
6. Include a manual acceptance checklist and any unresolved defects. Request review; do not merge unapproved milestones.

## Non-negotiable quality rules
- Never claim 'tested,' 'playable,' or 'zero errors' unless the exact submitted revision was actually executed in Godot. Static reference checks are not engine tests.
- Do not fabricate screenshots or use concept art as evidence of in-game rendering.
- Zero fatal parser/runtime errors are required. Blocking issues cannot be waived with static audits.
- Streets, crossings, sidewalks, curb ramps, and lots must be authored as one coherent layout. Avoid overlapping coplanar surfaces (z-fighting).
- Every solid tree, bench, sign, building, or prop needs appropriate simplified collision. Prove critical travel routes remain navigable.
- Don't scatter random decorative props in walking lanes or place unsupported floating objects.
- First-person hand animation must use a deliberate grip/contact pose; held objects follow a dedicated attachment socket or hand bone during carry.
- HUD text must not obscure the crosshair, target, or central view. Prefer contextual hints and screen edges.
- Don't create inaccessible unlocks, economy loopholes, or one-day progression skips. Record balance assumptions before tuning.
- Asset provenance matters: original work, clearly licensed stock, or approved placeholders only. No unlicensed third-party game assets.
- No major scope expansion until the current quality gate is approved by the creative director.

## Pull-request deliverables
Each PR must state: intent; files changed; how to reproduce; validation commands and observed results; in-engine visual evidence when relevant; known limitations; and an explicit pass/fail against the quality gate.

## Project layout
Use `scenes/`, `scripts/`, `assets/`, `tests/`, `tools/`, and `docs/` as the project grows. Keep reusable systems separate from visual scenes. Avoid giant all-purpose scripts.

## Safety
Never commit API keys, credentials, private data, export signing secrets, editor caches, or local machine paths. Keep `.godot/` out of Git. Do not change GitHub repository settings or merge/force-push without authorization.

## Studio specialization (read before delegation)
- Read docs/STUDIO_PLAYBOOK.md for track boundaries; use docs/ASSET_PIPELINE.md for all model work and docs/QA_CAPTURE.md for all visual claims.
- Use at most two independent worktrees (Art and QA) until reviewed integration. Do not assign multiple agents to the same scene or asset.
- Every model requires a license/origin record in assets/asset_manifest.json. Generator code is not a model; an unexecuted generator is not an approved 3D asset.
- Initial asset priority is RECLAIM-01; never silently import code or art from the previous failed NoWaste project.
- CI asset syntax/audit is not proof Blender exported a successful GLB or that the model looks good in Godot.
