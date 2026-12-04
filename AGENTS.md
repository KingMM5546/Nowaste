# NoWaste - Development Rules for AI Agents

## Purpose
Build a beautiful, readable, genuinely fun first-person environmental-cleanup incremental game. The authoritative first milestone is ONE complete street, not an entire city.

## Source of truth
- The Git repository is canonical. Never rebuild from an old ZIP or silently import a previous NoWaste implementation.
- Read `GAME_VISION.md`, `ART_BIBLE.md`, and `docs/QUALITY_GATES.md` before starting work.
- Before starting a task, check `docs/ROADMAP.md`, its Gate and dependencies, and the current GitHub Issue/PR status. The roadmap lists future backlog; it is not authorization to code a blocked gate. Run as many **independent** role-specific worktrees as the owner authorizes; there is no fixed two-agent limit. Declare file ownership/dependencies before parallel execution and serialize conflicting changes. The user's personal `*` decisions control stage/production and milestone acceptance, not ordinary dev merging.
- Preserve approved art, scene layouts, interactions, and design decisions. Propose a change in a PR before replacing any approved work.
- Use Godot 4.7.2 Standard, GDScript, and Forward+ unless the project owner approves a different version or renderer.
- Keep changes focused and reviewable. Each PR must have one objective and explicit acceptance criteria.

## Mandatory workflow
1. Inspect the affected scenes, scripts, dependencies, tests, and project settings.
2. State the intended behavior, relevant risks, and the files to be changed.
3. Implement the smallest complete change on a dedicated branch or worktree. Do not edit other agents' worktrees.
4. Run a fresh project import, script/test checks, and the automated smoke test. Record the exact commands and results.
5. If the change affects appearance, controls, collision, navigation, or pacing, run the project in the actual Godot renderer and attach genuine in-engine screenshots or video.
6. Include a manual acceptance checklist and unresolved defects. For scoped feature PRs into `dev`, the responsible agent **is authorized to merge after exact-head required CI is green** and the [Dev merge guard](docs/DEV_AUTOMERGE.md) passes. Creative Director visual/feel quality gates apply to **staging promotion**, not routine Dev integration.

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
Never commit API keys, credentials, private data, export signing secrets, editor caches, or local machine paths. Keep `.godot/` out of Git. Agent self-merges are authorized **only for guarded PRs into `dev`**; no direct branch pushes, no force pushes, no autonomous governance/security PR merges, and no staging/main promotions.

## Three-environment branching (mandatory)
- `dev`: the agent owning a scoped art/QA/feature PR may self-merge it **after three exact-head green CI workflows, up-to-date base, safe diff and guard check**. No direct pushes; follow `docs/DEV_AUTOMERGE.md`.
- `staging`: only an owner-authorized candidate PR from dev after the Creative Director's full Dev build playtest.
- `main`: production only; only accepts a PR from staging with the Creative Director's explicit final release decision.
- Never target main or staging from a feature branch. **AI agents may merge ONLY into dev** via checked PRs; staging/main are strictly owner-controlled.
- Promotion checks exist in GitHub Actions; **server branch rules are still required** to physically prevent bypass/direct pushes. GitHub's native auto-merge is not enabled here; agents perform the authorized merge themselves after verification.
- Read `docs/ENVIRONMENTS.md`, `docs/BRANCH_PROTECTION.md`, `docs/REVIEW_OWNERSHIP.md`, `docs/DEV_AUTOMERGE.md`, and `docs/DEV_ROLLBACK.md`.


## Attribution: identify the origin of each submission
- Read docs/ATTRIBUTION_POLICY.md before posting. Every AI-authored PR title, issue title, commit subject, comment, review summary, or status entry begins with its functional role, such as [Art], [Dev], [QA], [Design], [Project Manager], [Research], [Audio], [Cinematic], [Release], or [Security]. Use [Project Manager] for new project-management submissions and preserve existing [Producer] attribution.
- Only actions personally taken by the Creative Director begin with a literal asterisk (*). Never post the human marker for an AI action or invent personal approval. AI implementation of a user request is still [Dev], [Art], etc.
- AI assistants may authenticate through the owner's GitHub account; provenance comes from the prefix, not the shared GitHub username.
- The Attribution Policy CI checks new PR titles. Other submission surfaces must also follow the convention even when not CI-enforced.

## Studio specialization (read before delegation)
- Read docs/STUDIO_PLAYBOOK.md for track boundaries; use docs/ASSET_PIPELINE.md for all model work and docs/QA_CAPTURE.md for all visual claims.
- **No arbitrary agent-slot cap.** Multiple agents may operate concurrently when each has a separate issue, branch/worktree, scoped file ownership and nonconflicting dependencies. Do not assign two agents to edit the same scene, asset, manifest or workflow at the same time. Each PR must incorporate current `dev`, pass exact-head CI and use the merge guard. For overlapping work, split it into serial integration steps or separate source-only tasks. See `docs/STUDIO_PLAYBOOK.md`.
- Every model requires a license/origin record in assets/asset_manifest.json. Generator code is not a model; an unexecuted generator is not an approved 3D asset.
- Initial asset priority is RECLAIM-01; never silently import code or art from the previous failed NoWaste project.
- CI asset syntax/audit is not proof Blender exported a successful GLB or that the model looks good in Godot.

## High-fidelity art and scalable graphics (owner direction, December 3, 2026)
- **Do not impose a fixed polygon/triangle budget** on original artwork. Retire legacy `triangle_budget` checks and fields. Record measured `triangle_count` optionally for diagnostics only.
- Produce and preserve the best high-resolution, editable source model; use tested automatic mesh LOD or authored variants/HLOD to improve runtime performance. Keep separate simple collision shapes.
- Judge acceptance by in-game readability, artistic quality, real FPS/frame-time/memory measurements and functional integration, not by a fixed geometry count.
- Read `docs/GRAPHICS_SCALING.md` for user-selectable quality tiers; PR #19 implemented the settings UI in dev. Actual production-asset LOD still needs QA under issue #28.
- Do not change model authoring solely to pass an obsolete triangle-count gate; optimize with evidence and preserve full-detail sources.
