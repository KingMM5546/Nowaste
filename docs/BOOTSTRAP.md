# NoWaste bootstrap and first verification

## Repository and project location
- GitHub: `KingMM5546/Nowaste` (private).
- Local clone: `C:\NoWaste`.
- Godot project: `C:\NoWaste\project.godot` **at repository root**.
- Engine: **Godot 4.7.2 Standard**; GDScript and Forward+.
- First scene: `res://scenes/main.tscn`.

The initial Godot wizard created `no-waste/project.godot`, and an earlier ZIP was unpacked under `NoWaste_Reborn_Foundation_Kit/`. This foundation branch consolidates the tracked files into the repository root. **Do not copy or relocate files manually** when using this branch. Git performs the tracked moves for you.

## Update your Windows clone
1. Save and close the Godot editor; ensure GitHub Desktop has no uncommitted work you want to preserve.
2. In GitHub Desktop for `C:\NoWaste`, select **Fetch origin**.
3. Switch to branch `chore/foundation-quality-gates`; if it is already selected, pull the updated branch.
4. Confirm `C:\NoWaste\project.godot`, `C:\NoWaste\scenes\main.tscn`, `C:\NoWaste\tests\smoke.gd` now exist.
5. In Godot Project Manager, remove the *stale entry* for the former `C:\NoWaste\no-waste` path from the project list only; do **not** choose "delete project files".
6. Import `C:\NoWaste\project.godot`. Press F5. The first scene is intentionally blank.

## Run actual engine validation
Open PowerShell:
```powershell
Set-Location C:\NoWaste
.\tools\validate.ps1 -GodotExe 'C:\path\to\Godot_v4.7.2-stable_win64.exe'
```
If PowerShell blocks script execution, launch with `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\validate.ps1 -GodotExe 'C:\path\to\Godot_v4.7.2-stable_win64.exe'`.
A passing run prints `NOWASTE_SMOKE_OK` in `godot-smoke.log`. Godot's import and smoke logs are not tracked. **The run has not passed until the actual engine executes it successfully.**

## GitHub Actions and merging
The workflow is located at `.github/workflows/godot-validation.yml` and runs on pull requests and pushes to main. Inspect the PR's checks for both headless import and the main-scene smoke test, then review the changed files and merge only after all required tests pass. Do not merge the bundled ZIP or nested foundation folder from earlier attempts.

## Next gate
Read `docs/QUALITY_GATES.md`. Gate 0 concerns reproducibility only. Gate 1 is an approved visual target and deliberately designed Godot environment; no random scenery or multi-district implementation yet.
