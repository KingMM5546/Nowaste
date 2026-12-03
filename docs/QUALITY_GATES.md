# NoWaste - Quality Gates

## Gate 0 - Reproducible foundation
- `project.godot` and the committed main scene exist at the repo root and import on a clean clone.
- `.godot/` and generated builds are excluded from Git. Source scenes, scripts and project settings are committed.
- Godot version is pinned to 4.7.2 for local development and CI.
- `tools/validate.ps1` succeeds locally and GitHub Actions runs `Godot Validation` successfully.
- The bootstrap smoke test instantiates the configured main scene without blocking errors.
- Status: ENGINE CI PASSED on foundation branch (https://github.com/KingMM5546/Nowaste/actions/runs/47165214316); user reports foundation works on local Windows PC. Foundation PR #1 remains a draft until authorized merge; preserve local run evidence in the PR.

Gate 1 progress: Direction C approved; actual 3D blockout route/night CI passed (https://github.com/KingMM5546/Nowaste/actions/runs/47166326689). User says basics work and authorizes progression to the first art pilot. This is NOT a final 8/10 visual approval.

## Gate 1 - Art prototype
- One carefully laid-out block with connected roads, sidewalks and pedestrian routes.
- Zero z-fighting, floating props, inaccessible paths or missing collision on prominent solids.
- Lighting, materials, foliage and readable environmental hierarchy work in actual Godot captures.
- Spawn composition is deliberate, and recycler/route targets are easy to see.
- Creative director rates in-engine visuals >= 8/10.

## Gate 2 - Fun vertical slice
- Pickup, carry, deposit and tool use animate with correct contact and hand attachment.
- Persistent and comprehensible trash generation, collection, processing, earnings and the first upgrade.
- NPC movement and trash spawning are deterministic/testable, with no unreachable items.
- Night risk is signaled and survivable; first Voss message is short and contextual.
- No fatal errors; critical collisions/nav paths pass manual review; save/reload works.
- Creative director rates collection feel >= 8/10.

## Gate 3 - Expansion & balancing (future)
- Three coherent districts with measurable pollution growth and increasing logistical pressure.
- Four-week economy simulation exhibits reasonable win/loss paths and no easy first-day exploit.
- Each upgraded piece of equipment addresses a measurable bottleneck.
- Skills/powerups improve choices rather than simply inflating numbers.

## Scalable visual-quality requirement (all graphics-relevant milestones)
- **No hard polygon or triangle cap** on high-fidelity Blender originals. Geometry counts are observed diagnostics, not pass/fail gates.
- Imported mesh LOD or explicitly authored variants must demonstrably preserve near-field appearance while using less detail in the distance or under lower quality settings.
- Benchmark real gameplay on multiple graphics settings; record hardware, GPU/CPU frame time where available, FPS, memory, draw calls, and artifact regressions. No untested frame-rate guarantees.
- Issue #16 tracks the Graphics menu and its own [rendering validation](QA_EVIDENCE/issue-16/README.md). Gate 1 visual and collision approval is tracked separately.
- Quality settings must not remove essential feedback, interactive markers, accessible routes, collision or gameplay-critical objects.

## Gate 4 - Release candidate (future)
- Verified native Godot import, CI run, and Windows export from the same commit SHA.
- Human test of first five minutes, one full progression run, win and both loss branches.
- Archive includes correct project files, provenance, changelog and known limitations.

## Required evidence per milestone
1. Commit SHA and Godot engine version.
2. Exact commands and captured stdout/stderr; CI link.
3. Unedited Godot screenshots/video for visual, movement or interaction changes.
4. Known failures and reproducible steps.
5. Owner milestone/gate approval **before staging promotion**. Routine passing feature PRs can be agent-merged into Dev under [DEV_AUTOMERGE.md](DEV_AUTOMERGE.md); a static script/resource scan never substitutes for actual engine execution.
