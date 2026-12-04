# NoWaste — AI Production Studio (v1)

**Authority:** The creative director approves appearance and feel. The GitHub repository is the source of truth; design proposals are not shipped assets.

## Studio roles and tools

| Role | Primary tool | Actual deliverable |
| --- | --- | --- |
| Creative Director | Human owner | Creative direction, priorities, scored playtests, milestone and release decisions |
| Co-Director | NoWaste ChatGPT project | Collaborative design, milestone proposals and acceptance criteria |
| [Project Manager] | Codex | Technical planning, GitHub backlog, agent assignments, dependencies, integration readiness and consolidated Dev build handoff |
| World/engine specialist | Codex in an isolated Git worktree + Godot | Real scenes/scripts, collision tests, logs and Windows captures |
| 3D asset specialist | Codex + Blender 5.2 LTS | Editable blend source, exported GLB, asset manifest, dimensional and provenance report |
| Visual concept specialist | ChatGPT image generation | ORIGINAL style/prop sheets for approval only; never a fake Godot screenshot |
| Motion/cinematic specialist | Sora, when actually needed | Timing and camera references, not a rig or Godot animation by itself |
| Research reviewer | ChatGPT Work, when available | Reference/competitor briefs and asset provenance; no direct scene edits |
| QA/integration | CI + independent Codex review + human | Fresh imports, route tests, asset audit, unedited in-game evidence |

No tool replaces creative-director judgment or the Godot renderer. Additional tools are added **only when they produce an approved deliverable**.

## Current state: Gate 0 and Gate 1

- Foundation PR #1 and subsequent studio/asset infrastructure are merged into their intended environment; use live GitHub PR status rather than old pre-merge snapshots.
- Industrial street PR #3: CI passed; user reports basics work. **Architectural blockout accepted as basis for art production**, NOT the final 8/10 visual-quality signoff.
- Direction C (Industrial Satire) is approved. See ART_BIBLE.md.
- Active objective: One compelling first street, not another district or full campaign.
- RECLAIM-01 source PR #15 and in-street integration PR #69 are merged into dev. Storefront-source PR #68 is also merged; source assets are not yet installed in the street. QA #28 is independently testing the integrated recycler and opened P1 nighttime performance finding #70. The Creative Director judges the full integrated Dev scene at Gate 1 #29 before Staging.

## Concurrency and ownership

**Owner capacity update (December 3, 2026): no fixed two-agent cap.** Use additional specialized Codex agents when their scopes and files are genuinely independent. Start with four productive concurrent tracks where available; expand or reduce based on GitHub CI throughput, conflicts and review overhead, not an arbitrary global slot number. Each task has one accountable role, its own branch/worktree, explicit dependencies and a written file-ownership boundary.

| Track | Branch prefix | Owns | Must not edit |
| --- | --- | --- | --- |
| Art / Blender | art/ | tools/blender/, assets/source/, assets/models/, manifest, prop briefs | world layout, economy, player controller |
| QA / presentation | qa/ | tests/, tools/, evidence capture, docs/QA_* | art source, major layout |
| World integration (one editor per scene) | feat/, art/ | Shared authored street scene and related layout tests for its designated PR | concurrent edits to that same world scene, recycler source unless explicitly assigned |
| Dev build/release tooling | feat/, chore/ | Windows export presets, `docs/DEV_BUILD_PLAYTEST.md`, scoped `.github/workflows/` tasks | live world geometry, collider, art source; workflow PRs need owner review |
| Performance investigation | perf/, fix/ | Dedicated profiling probes, diagnostic scripts, recycler-specific materials/wrapper changes after evidence | the shared street scene when the facade agent owns it; graphics presets without regression evidence |
| Design/specification | docs/ | Early standalone future-loop narrative/design briefs, no gameplay code | current Gate 1 scene or authorizing Gate 2 implementation |

## Parallel-work coordination contract

1. **One issue, one owner, one worktree per agent.** The [Project Manager] records each active task's owned paths, excluded paths, prerequisite merge SHA and whether it is source-only or changes the integrated world.
2. **Single writer for collision hotspots.** Only one agent at a time may edit `scenes/blocks/industrial_street.tscn`, the same asset/manifest section, a shared Godot UI scene or a specific CI/workflow file. Other agents may build non-conflicting source assets, review a pinned SHA, or produce diagnostic evidence in separate paths. Coordinate shared `assets/asset_manifest.json` changes explicitly.
3. **QA pins the version under test.** QA can test Dev while other agents work on feature branches. Record the exact baseline SHA; do not silently compare the QA baseline against a newly merged scene. Recheck current Dev after the change merges.
4. **Integrate serially, develop in parallel.** When branches are ready, merge them into `dev` one at a time, resynchronizing each following branch and rerunning all three exact-head PR checks. Freeze new merges temporarily if post-merge Dev validation fails; use [DEV_ROLLBACK.md](DEV_ROLLBACK.md) to fix or revert.
5. **Scale by throughput rather than slot counts.** A useful starting assignment is [QA] #28 (read-only performance/collision), [Dev] #67 (Windows preview export), [Art] #71 (street facade placement, sole owner of world scene), and [Dev] (performance) #70 (independent recycler rendering diagnosis, avoiding the shared street scene). Additional source-only design/art tasks are fine if dependencies permit. Later Gate 2 implementation remains blocked until Gate 1 acceptance.
6. **Owner authority unchanged.** Agents may integrate passing scoped changes into `dev` under [DEV_AUTOMERGE.md](DEV_AUTOMERGE.md), but cannot self-merge security/CI policy changes or promote `dev → staging → main`. No agent may impersonate personal `*` approval.

The interactive machine and hand rig remain separate future work. Keep each PR focused, evidence-backed and reversible.

## Definition of Done for every deliverable

1. Issue with objective, scope exclusions, owner role, reproducible acceptance checks.
2. Focused PR with complete files and exact commit SHA.
3. CI Godot 4.7.2 import/smoke/route checks green; asset work passes provenance validation.
4. New visual changes include **real** Godot images from the actual branch, never concept image substitutes.
5. Show open defects and what was **not** tested. Do not claim an export or playable game without running it.
6. Responsible agent verifies the exact-head CI gate and may **merge scoped PRs into dev autonomously**. The Creative Director later approves the integrated Dev build's look/feel and personally controls staging/main release promotions. Governance/security changes are owner-reviewed.

## How to delegate in Codex

Open C:\NoWaste in Codex. For each issue, assign **one narrow task** and give its GitHub issue URL. Ask Codex to read AGENTS.md, ART_BIBLE.md, the issue, and applicable asset/QA instructions. Have it work on a fresh branch/worktree and deliver a PR with validation results. No "build the whole game" prompts.

Suggested next tasks (see the issue for full acceptance and owned paths):
- **[QA] #28:** Validate actual RECLAIM-01 GLB LOD, perf and collisions on pinned merged Dev; publish issues for objective regressions.
- **[Dev] #67:** Build an on-demand downloadable Windows Dev preview workflow/artifact. Treat `.github/workflows/` as security-sensitive: owner reviews the PR; do not self-merge.
- **[Art] #71:** Place the two completed PR #68 storefront models into the industrial street, taking exclusive ownership of that scene and preserving tested recycler/boundary routes. Coordinate merge timing with QA baselines.
- **[Dev] (performance) #70:** Diagnose and fix the measured night-frame regression via independent probes and recycler-specific changes; do not edit the world street scene while #71 owns it. Verify improvement on exact benchmark views, not guesses.
- **[Design] #30 (optional draft only):** Write a bounded first-five-minute-loop design proposal without implementing Gate 2 before Gate 1 approval.

Keep all tests and captures attached to their originating PR. Codex may act on local worktrees, but ChatGPT's GitHub connector does not access files on your Windows disk unless you commit/push them.

## Next quality gate

The owner's **Staging-readiness visual** signoff requires genuine 1080p Godot captures of spawn, crossings, recycler and night; real Windows performance tests; no obvious glitches; and a personal 8/10 or higher appearance rating. This quality gate controls **release-candidate readiness and authorizing new blocked milestone scope**, not every feature merge to dev.
