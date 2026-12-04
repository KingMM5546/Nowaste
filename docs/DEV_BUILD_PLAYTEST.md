# Windows Dev preview playtest

## Generate and download

1. Open the repository's **Actions** tab and select **Godot Validation**.
2. Select **Run workflow**, choose **dev**, and run it. A manual run on dev first runs Godot Validation, then starts the Windows Dev Preview job. Push and pull request runs continue to run validation.
3. Open the completed run. In **Artifacts**, download **NoWaste-Dev-<shortsha>-Windows**. The short SHA is the first 12 characters of the dispatched dev commit. Repository Actions access is required, and the artifact expires after 14 days.
4. Open the Actions download and extract the inner preview ZIP to a new directory. Keep **NoWaste.exe**, **NoWaste.pck**, **BUILD_INFO.txt** and any runtime companions together. Check the full SHA and Actions run in **BUILD_INFO.txt** against the run summary.
5. Launch **NoWaste.exe**. The Windows x86-64 debug build is unsigned. Use the artifact from the verified repository run and follow your organization's policy for opening unsigned applications.

The Windows job verifies the SHA and actual LFS asset bytes, installs the pinned Godot 4.7.2 Standard Windows editor and debug export template from the matching official release, and runs the local validation script before packaging. It extracts the preview to a separate folder and boots that Windows executable headlessly before uploading the artifact. If any of those steps fails, inspect the job log. A successful headless boot establishes that the packaged scene loads. Visual quality and runtime performance require a Windows playtest.

## Playtest Gate 1

- Walk both sidewalks, take the crosswalk and approach the west-side recycler from the front. Check that there is space to walk past and around it.
- Try the north and south sidewalk ends and the east service alley. Check that each perimeter prevents falling off.
- Toggle day and night with **N**, open the Graphics menu with **F10**, and press **F12** to capture evidence. Note the test machine's GPU, renderer, resolution and observed frame rate where available.
- Include the full SHA, Actions run URL, reproduction steps, expected and observed behavior, and any capture or errors in a Dev issue or PR. The preview covers the street walkthrough, lighting, settings and recycler exterior. It has no playable recycling or economy loop.

## Reproduce locally

Use a fresh Windows worktree at the Dev commit under test. Hydrate LFS with `git lfs pull`. Install the official Godot 4.7.2 **Standard** Windows editor and matching export templates. With PowerShell 7.2 or later, run from the worktree root and use a fresh output directory outside it.

```powershell
$sha = git rev-parse HEAD
$godot = 'C:\Tools\Godot_v4.7.2-stable_win64_console.exe'
./tools/build_windows_dev.ps1 -GodotExe $godot -ExpectedCommit $sha -OutputDirectory "$env:TEMP\nowaste-preview"
```

Use the real editor path on your machine. The tool prints the ZIP path and SHA-256 after validating and launching the extracted package. Local builds identify themselves in **BUILD_INFO.txt**. Use the Actions artifact for Creative Director distribution and refer to the approved promotion policy for any release activity.
