# Install this foundation overlay into C:\NoWaste

These are project governance and CI support files ONLY. They do not include or replace your `project.godot`, scenes, assets, or old NoWaste source. Do not copy previous alpha code into this new project.

## Before copying
1. Close Godot and Codex editing sessions.
2. In GitHub Desktop, ensure the local repository is `C:\NoWaste` and no uncommitted files are lost.
3. Create a dedicated branch, e.g. `chore/foundation-quality-gates`.
4. Extract the foundation ZIP into `C:\NoWaste`, preserving the contained directory structure.
5. Do not overwrite any pre-existing file without reviewing its diff. New files are safe to add if absent.

## Ensure Godot metadata is ignored
If `.gitignore` exists, append these missing entries (do NOT replace existing rules):

```gitignore
.godot/
*.translation
/build/
/dist/
/godot-import.log
/godot-smoke.log
```

`.godot/` is generated engine cache and must not be committed. Game source, `project.godot`, `*.tscn`, `*.gd`, and source art should remain tracked.

## Check the main scene
In Godot, set Project > Project Settings > Application > Run > Main Scene to your test scene (e.g. `res://scenes/main.tscn`). The smoke test intentionally FAILS if none is configured.

## Local validation
If the Godot 4.7.2 executable is on PATH:

```powershell
Set-Location C:\NoWaste
powershell -ExecutionPolicy Bypass -File .\tools\validate.ps1
```

Otherwise supply the real Godot executable path:

```powershell
Set-Location C:\NoWaste
.\tools\validate.ps1 -GodotExe 'C:\Path\To\Godot_v4.7.2-stable_win64.exe'
```

The executable path above is a placeholder. Logs are written to the project root and excluded from Git by the suggested ignore rules.

## Push and review
Commit these foundation files on the dedicated branch, push, and open a PR against `main`. Confirm the `Godot Validation` action passes; then approve/merge. CI does not render or judge the art direction.

## Fix ChatGPT GitHub visibility
The connector currently cannot see this repository. Open https://github.com/apps/chatgpt-codex-connector/installations/select_target, authorize the correct GitHub account, and grant access to `KingMM5546/Nowaste`. If you changed the repo to private, reselect it after that change. This GitHub app is separate from GitHub Desktop's credentials. Once installation access propagates, ChatGPT can inspect the actual code and review PRs.

## Follow-on milestones
0. Reproducible build and source control (this package)
1. Visual direction approval (concepts, then real Godot renders)
2. One street and first-person collection vertical slice
3. Persistent citizens and waste, night pressure, Voss, economy
4. Three districts and at least four workweeks with win/loss
