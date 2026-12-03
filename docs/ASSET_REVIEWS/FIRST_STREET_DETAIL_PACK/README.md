# [Art] First Street detail pack review

[Issue #26](https://github.com/KingMM5546/Nowaste/issues/26) · [Asset brief](../../ASSET_BRIEFS/FIRST_STREET_DETAIL_PACK.md)

The pack contains the jade and brass **Second Shift** repair shop and the stepped, shuttered **NoTrash Intake Annex**. Each master keeps named components, editable stencil text, non-destructive bevels and packed original material textures. Each close or distance GLB batches its facade into one mesh with material surfaces. The glazing is stylized as frosted privacy glass.

## Dimensions, material inventory and LOD

| Facade | Width × depth × height | Mesh triangles close → distance | PBR surfaces close → distance | Weathered and emissive surfaces |
| --- | --- | ---: | ---: | --- |
| Second Shift | 7.680 × 1.134 × 5.050 m | 26,848 → 1,747 | 12 → 12 | Nine textured and two emissive in each variant |
| NoTrash Intake Annex | 8.240 × 0.967 × 5.440 m | 29,308 → 1,984 | 12 → 11 | Nine → eight textured and two emissive in each variant |

The asset masters use Blender −Y as front. Godot imports both levels facing +Z with ground-centered Y = 0 and matching close/distance bounds. Exact Godot XYZ extrema for Second Shift are `(-3.8425, 0, -0.445)` to `(3.8375, 5.05, 0.689)` and for NoTrash Intake Annex `(-4.12, 0, -0.445)` to `(4.12, 5.44, 0.522)`. Geometry counts are measured, with no fixed ceiling. Original materials are embedded in each export. The inspection prints the complete PBR surface inventory. The four Godot import sidecars use [Basis Universal embedded textures](https://docs.godotengine.org/en/4.7/classes/class_gltfstate.html#enum-gltfstate-handlebinaryimagemode) to keep the textures in the imported scene.

The authored distance variant retains the silhouette, lettering, shutter rhythm, door shapes and PBR finish. It reduces fine bevels, hardware and lettering tessellation. The Godot wrappers switch against camera-to-facade-center distance, holding close until 18 m and distance until under 16 m. Only one version of each facade renders at a time. A separate wall collider remains active in either state. The structural test checked both collider rays, both imported variants, bounds and material availability. The rendered test exercised both switch thresholds and the deadband.

## Commands and results

Run from the isolated asset worktree. The source and runtime exports are written under `assets/source` and `assets/models`.

~~~powershell
$Blender = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
$Godot = 'C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$Python = 'C:\Program Files\Blender Foundation\Blender 5.2\5.2\python\bin\python.exe'
$Capture = Join-Path $env:TEMP 'nowaste-first-street-review'
& $Blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_first_street_detail_pack.py -- --project-root (Get-Location).Path
& $Python -B tools/asset_audit.py --self-test
& $Python -B tools/asset_audit.py
& ./tools/validate.ps1 -GodotExe $Godot
& $Godot --headless --path . res://scenes/qa/first_street_detail_review.tscn -- --verify
& $Godot --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1280x720 res://scenes/qa/first_street_detail_review.tscn -- --capture-dir $Capture
git lfs fsck --objects --pointers HEAD
~~~

Blender **5.2.5 LTS**, build `5f2fd03c4701`, printed `DETAIL_PACK_EXPORT` for all four meshes. Blender reopened the two sources with editable stencil objects and packed textures. An initial sandbox render reported a thumbnail-write failure while exporting valid binaries. The final export ran under the native Windows user account. Thumbnail generation completed without that error.

Godot **4.7.2 Standard**, build `ed1daf0bf`, passed fresh import, main-scene smoke, blockout routes and graphics settings. The facade checks printed `DETAIL_PACK_ASSET` for both facade groups and `DETAIL_PACK_HYSTERESIS_OK` for actual graphical LOD switches. Identical SHA-256 digests were confirmed by downloading both masters and all four exports from GitHub LFS into a separate empty store. The provenance audit and its self-test passed.

## Unedited Windows Godot frames

The 1920 × 1080 PNGs are direct viewport readbacks. Close views are about 8 m from the facade plane at 1.68 m eye height. Shared distance views are about 24.6 m from the facade plane and show both authored distance meshes. Night practicals are part of the review bay. The facades' emissive materials are part of the exported assets.

| View | Day | Night |
| --- | --- | --- |
| Second Shift close | [Day](second-shift-close-day.png) | [Night](second-shift-close-night.png) |
| NoTrash Intake Annex close | [Day](intake-annex-close-day.png) | [Night](intake-annex-close-night.png) |
| Both facades at distance | [Day](facades-distant-day.png) | [Night](facades-distant-night.png) |

## Isolated renderer measurements

Windows Forward+ / D3D12, Intel Iris Xe Graphics. The benchmark kept the same day camera and forced each detail level in turn at 24.6 m. It used 16 warm-up frames and 36 measured inter-frame intervals per row, with VSync disabled. The quality presets apply the project's matching resolution scale, automatic mesh LOD threshold, MSAA and directional shadow atlas size. Visible counts include the review pad and both facades. Renderer memory is Godot's global reported allocation, including both loaded detail levels and render targets.

| Preset | Meshes | Mean FPS | Mean / p95 ms | Visible draws | Visible primitives | Renderer MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Ultra | Close forced | 25.1 | 39.81 / 43.13 | 37 | 51870 | 444.3 |
| Ultra | Distance | 26.2 | 38.11 / 41.1 | 36 | 3887 | 444.3 |
| High | Close forced | 37.2 | 26.91 / 28.15 | 37 | 39002 | 271.9 |
| High | Distance | 44.6 | 22.44 / 23.31 | 36 | 3887 | 271.9 |
| Balanced | Close forced | 63.8 | 15.68 / 16.24 | 37 | 34674 | 172 |
| Balanced | Distance | 61.4 | 16.29 / 16.92 | 36 | 3887 | 172 |
| Performance | Close forced | 80.3 | 12.45 / 13.36 | 37 | 21128 | 151.4 |
| Performance | Distance | 92.3 | 10.83 / 11.59 | 36 | 3887 | 151.4 |

The authored LOD reduces submitted geometry substantially. The surface counts stay similar and both variants remain resident, so draw calls and measured allocation remain similar within each quality pair. Inter-frame time includes engine and driver work and varies by hardware. Balanced showed a slightly slower mean in this sample despite the lower primitive count. This was an isolated bay run. System RAM, integrated street frame rates and memory residency across a full level were outside this source pass.

## Acceptance and follow-up

- [x] Two original uncapped Blender masters with high-detail and authored distance GLBs.
- [x] Engine import, scale, PBR materials, collision rays and camera-distance transitions verified.
- [x] Six unedited 1080p Windows frames and four measured quality profiles.
- [ ] Street placement, sidewalk clearance and integrated profiling in the later art integration pass.
- [ ] Independent QA and Creative Director rating of the integrated street under Gate 1.

The asset source checks pass. The complete street's visual acceptance remains a separate Gate 1 review.
