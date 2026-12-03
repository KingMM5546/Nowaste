# [Art] RECLAIM-01 review

[Issue #5](https://github.com/KingMM5546/Nowaste/issues/5) · [Studio PR #4](https://github.com/KingMM5546/Nowaste/pull/4) · Direction C, Industrial Satire

RECLAIM-01 has a recessed feed throat with two supported rollers, an orange intake frame and hazard markings, a readable operator deck, and a tapered crown with an amber signal. The side risers seat into sockets on the housing. The rear has a separate service hatch, filter bank, disconnect, and unit mark. All mesh and material work is original to NoWaste. Stencil geometry uses Blender's bundled Bfont. The GLB has self-contained PBR materials and needs no external maps.

## Windows reproduction

Run from the isolated art worktree in PowerShell. The project-root argument resolves to that checkout, so the export goes into the art worktree.

~~~powershell
$Blender = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
$Godot = 'C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$Python = 'C:\Program Files\Blender Foundation\Blender 5.2\5.2\python\bin\python.exe'
$CaptureDir = Join-Path (Get-Location).Path 'review-captures'
& $Blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_reclaim01.py -- --project-root (Get-Location).Path
& $Python -B tools/asset_audit.py --self-test
& $Python -B tools/asset_audit.py
& ./tools/validate.ps1 -GodotExe $Godot
& $Godot --headless --path . --script res://tools/godot/reclaim_01_review.gd
& $Godot --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1280x720 --script res://tools/godot/reclaim_01_review.gd -- --capture-dir $CaptureDir
& $Godot --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1280x720 --quit-after 45
git lfs ls-files --long
git lfs fsck --objects --pointers HEAD
~~~

Use a fresh checkout or empty Godot project cache for a clean import. Blender 5.2.5 LTS build `5f2fd03c4701` and Godot 4.7.2 Standard build `ed1daf0bf` ran on Windows. Godot identified Forward+ / D3D12 on Intel Iris Xe Graphics.

## Observed results

- The unmodified studio generator ran at studio commit `669ff2f` with the same Blender command. `NOWASTE_BLENDER_EXPORT_OK` reported 67 objects and 11,020 triangles. Reopening its source in Blender measured approximately 2.634 × 1.947 × 2.525 m (W × D × H), with feet starting 5 mm above the origin. Its rollers projected in front of the intake backing plate. Both baseline binaries were produced.
- The first refined build stopped at the 12,000-triangle budget with 13,189 triangles. Reducing small bevel segments and roller-ring topology preserved the silhouette. Godot then flagged 64 near-zero-area triangles on three thin details. Narrowing those bevels cleared the check.
- The final Blender export printed `NOWASTE_BLENDER_EXPORT_OK` with 123 objects, 10,181 triangles, min XYZ `(-1.275, -0.934, 0)`, and max XYZ `(1.275, 0.928, 2.6)`. Width × depth × height is 2.550 × 1.862 × 2.600 m. The intake faces Blender −Y and Godot +Z. The Godot origin is at ground height.
- Godot reported `RECLAIM_IMPORT_OK` with 123 mesh instances, 10,181 triangles, 10 imported PBR materials, zero duplicate triangles at 1 µm coordinate precision, and zero degenerate faces at the script's area threshold. The amber material retained emission. The separate chassis box hit the approach ray at `(0, 1.4, 0.875)` and left the offset ray at x = 1.4 m clear.
- The asset audit and its self-test passed. Fresh import, `NOWASTE_SMOKE_OK`, and `NOWASTE_BLOCKOUT_OK` passed. The main project also launched in Forward+ and exited after 45 frames.
- The sandboxed baseline run logged a Blender thumbnail-write error and a Blender deprecation warning. The sandboxed Godot run logged a Windows certificate-store error and attempted to treat the authoring `.blend` as an engine asset. The final Blender and Godot reruns used the installed tools under the Windows user account. The source folder's `.gdignore` lets Godot import the GLB independently of Blender.

- The two Git LFS objects were retrieved from GitHub into an empty LFS store before marking the asset in_review. SHA-256 matched both local payloads. The source is 177,526 bytes and the export is 425,808 bytes.

## Engine frames

All four 1920 × 1080 images are direct Godot viewport readbacks of the standalone wrapper, at a 1.68 m eye height. Camera distances are horizontal from the near face. The 2 m and night views use a wider field of view to show the whole silhouette at their measured distances.

| View | Evidence | What to inspect |
| --- | --- | --- |
| 2 m day | [Front, 2 m](reclaim-01-front-2m.png) | Intake aperture, rollers, feed label and operator deck |
| 6 m day | [Front, 6 m](reclaim-01-front-6m.png) | Face hierarchy, orange frame and unit-name readability |
| 2.4 m night | [Night](reclaim-01-night.png) | Amber emission, contrast and readable feed point |
| 2.8 m rear | [Rear three-quarter](reclaim-01-rear.png) | Anchored risers, side louvers and rear service panel |

## Integration and signoff

- [x] Editable Blender source and matching GLB generated, with original provenance and LFS tracking.
- [x] Godot checks for scale, orientation, triangles, materials and standalone collision.
- [x] Four real Godot images for creative review.
- [ ] Creative director visual approval and Gate 1 signoff.
- [ ] Validate placement and player clearance when the street integration is authorized.

The simplified chassis collider is 2.40 × 1.75 × 2.50 m (W × D × H). Its approach depth exceeds the current street cabinet collider's 1.35 m depth when oriented toward the route. Check placement and route clearance in a separate integration pass before swapping the placeholder. The night frame uses review-bay lighting and demonstrates the asset's readability under that setup. The capture FPS samples include shader warm-up and viewport readback, so they do not measure street performance. The art pilot has no deposit animation or interaction.
