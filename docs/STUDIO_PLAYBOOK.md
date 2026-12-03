# NoWaste — AI Production Studio (v1)

**Authority:** The creative director approves appearance and feel. The GitHub repository is the source of truth; design proposals are not shipped assets.

## Studio roles and tools

| Role | Primary tool | Actual deliverable |
| --- | --- | --- |
| Creative director | You + ChatGPT | Approvals, clear constraints, scored playtests, release decisions |
| Game producer / design lead | ChatGPT | Bounded issue specs, milestones, risk reviews, economy model only when authorized |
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
- RECLAIM-01's original Blender/GLB asset is delivered in dev via PR #15. The next integration is #7: the agent may place the model in the repaired Dev street after technical checks without individual owner art signoff. The Creative Director judges the full integrated Dev scene at Gate 1 #29 before Staging.

## Concurrency and ownership

**At most two active production worktrees to start.** More parallel agents means more merge conflict and inconsistent art if there is no completed review pipeline.

| Track | Branch prefix | Owns | Must not edit |
| --- | --- | --- | --- |
| Art / Blender | art/ | tools/blender/, assets/source/, assets/models/, manifest, prop briefs | world layout, economy, player controller |
| QA / presentation | qa/ | tests/, tools/, evidence capture, docs/QA_* | art source, major layout |
| Integration (serial) | feat/ | scenes/blocks/, scenes/props/, player script (approved changes only) | unrelated branches/worktrees |

Never have two agents editing the same scene or AGENTS.md concurrently. Build separate pull requests; agents may merge green PRs into dev in dependency order, using [DEV_AUTOMERGE.md](DEV_AUTOMERGE.md). A broken Dev merge triggers [DEV_ROLLBACK.md](DEV_ROLLBACK.md). The interactive machine and hand rig are separate future work.

## Definition of Done for every deliverable

1. Issue with objective, scope exclusions, owner role, reproducible acceptance checks.
2. Focused PR with complete files and exact commit SHA.
3. CI Godot 4.7.2 import/smoke/route checks green; asset work passes provenance validation.
4. New visual changes include **real** Godot images from the actual branch, never concept image substitutes.
5. Show open defects and what was **not** tested. Do not claim an export or playable game without running it.
6. Responsible agent verifies the exact-head CI gate and may **merge scoped PRs into dev autonomously**. The Creative Director later approves the integrated Dev build's look/feel and personally controls staging/main release promotions. Governance/security changes are owner-reviewed.

## How to delegate in Codex

Open C:\NoWaste in Codex. For each issue, assign **one narrow task** and give its GitHub issue URL. Ask Codex to read AGENTS.md, ART_BIBLE.md, the issue, and applicable asset/QA instructions. Have it work on a fresh branch/worktree and deliver a PR with validation results. No "build the whole game" prompts.

Suggested current prompts:
- **[Dev] #7 (integration):** "Instance the existing RECLAIM-01 wrapper into the current dev street, preserving the x≈−6.2 sidewalk clearance and perimeter repair, with actual Godot Windows before/after captures and tests. Open a PR into dev, verify the three exact-head CI checks and self-merge through the guard. Do not touch staging/main or gameplay economics."
- **[Art] #26 (independent detail pack):** "Create two or three original Industrial Satire storefront facade/signage/finish assets with editable Blender sources, GLBs, provenance and true Godot review captures. Do not edit scenes/blocks/industrial_street.tscn while #7 integrates the recycler; merge your scoped asset PR into dev after checks."
- **[QA] #28 (after integration):** "Measure actual RECLAIM-01 GLB LOD behavior and visible FPS/primitive changes on integrated Dev at Ultra/High/Balanced/Performance, distinguishing render resolution from mesh detail. Log findings as independent issues and block Staging readiness for serious problems."

Keep all tests and captures attached to their originating PR. Codex may act on local worktrees, but ChatGPT's GitHub connector does not access files on your Windows disk unless you commit/push them.

## Next quality gate

The owner's **Staging-readiness visual** signoff requires genuine 1080p Godot captures of spawn, crossings, recycler and night; real Windows performance tests; no obvious glitches; and a personal 8/10 or higher appearance rating. This quality gate controls **release-candidate readiness and authorizing new blocked milestone scope**, not every feature merge to dev.
