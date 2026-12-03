# NoWaste: Reborn

A new, original first-person environmental cleanup and incremental game, currently in **pre-production**.

## Development foundation
- Godot **4.7.2 Standard**, GDScript and Forward+.
- Canonical Godot project: the **repository root** (the folder containing this README and `project.godot`).
- Local clone on Windows: `C:\NoWaste`.
- Project governance: [AGENTS.md](AGENTS.md), [GAME_VISION.md](GAME_VISION.md), [ART_BIBLE.md](ART_BIBLE.md) and [Quality Gates](docs/QUALITY_GATES.md).
- [Setup and validation guide](docs/BOOTSTRAP.md).

## First startup
1. Clone the repository using GitHub Desktop and install Git LFS.
2. Import `C:\NoWaste\project.godot` in Godot 4.7.2. Use the **Standard** edition.
3. Press F5 to run the intentionally minimal main scene. This is a technical test, not playable gameplay.
4. Run the PowerShell validator, then check the GitHub Actions **Godot Validation** workflow.

## Validation (Windows PowerShell)
```powershell
Set-Location C:\NoWaste
.\tools\validate.ps1 -GodotExe 'C:\path\to\Godot_v4.7.2-stable_win64.exe'
```
Replace the executable path with the location of your actual installation.

## Scope
The first milestone is one visually cohesive street with enjoyable trash collection and a clear upgrade. No old NoWaste alpha source should be silently copied here. **No engine test or playable release is implied by the presence of this repository.**

## Development environments
- `dev` is the feature integration branch.
- `staging` holds release candidates.
- `main` is production (stable release source).
- Every new PR goes into `dev` first; promotion must follow `dev → staging → main`.
- See [Environment policy](docs/ENVIRONMENTS.md), [Release ownership](docs/REVIEW_OWNERSHIP.md) and [Branch protection setup](docs/BRANCH_PROTECTION.md).
- Scoped feature agents may merge their **own passing PRs to dev** after required CI and merge-guard checks. The Creative Director playtests integrated Dev builds and alone authorizes staging/production promotions. Read [Autonomous Dev integration](docs/DEV_AUTOMERGE.md) and [Rollback](docs/DEV_ROLLBACK.md).

## Studio operations
- See docs/STUDIO_PLAYBOOK.md for Codex worktrees, AI specialist roles and merge controls.
- See docs/ASSET_PIPELINE.md and docs/ASSET_BRIEFS/RECLAIM_01.md for the Blender-to-Godot first hero asset.
- See docs/QA_CAPTURE.md: in the running Godot prototype press F12 to capture a **real, unedited viewport**; the saved path appears in Output.
- Run python3 tools/asset_audit.py for provenance validation (CI runs this automatically).
- Gameplay and final art are NOT complete. A procedurally described Blender prop is not a shipped/approved model.

## High-fidelity graphics roadmap
No Waste II's source art is **not limited by a fixed triangle budget**. Runtime optimization is based on measured performance, automatic/authored mesh levels of detail, and adjustable graphics quality. See [Uncapped art and Graphics settings specification](docs/GRAPHICS_SCALING.md). Graphics Settings PR #19 is in dev; production model/character LOD testing remains in issue #28.

## Production roadmap and assignments
Track the current phase, GitHub epics, issue-level agent assignments, PR dependencies, and owner approval gates in [No Waste II — Production Roadmap](docs/ROADMAP.md). GitHub Projects board setup is tracked in issue #62; no agent starts a blocked gate without explicit owner approval.
