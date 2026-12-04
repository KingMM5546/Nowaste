# [Art] First Street night lighting review

[Issue #27](https://github.com/KingMM5546/Nowaste/issues/27) · [QA #77](https://github.com/KingMM5546/Nowaste/issues/77) · [Performance investigation #70](https://github.com/KingMM5546/Nowaste/issues/70)

## Lighting and preservation

Steel-blue ambient fill and deeper distance haze keep sidewalk edges and the crossing legible between warm pools. The six existing street lamps use tighter radii and differentiated warm colors. The station light is warmer-neutral, tighter and biased toward the intake face so the orange frame and console read separately. A compact, shadowless wall-mounted spotlight illuminates the east service alley's ground and approach to its sealed end. Its two housing meshes reuse street fixture resources. The night directional light supplies blue fill without rendering a shadow map. The original daytime palette, fog density and directional shadows are restored from the day rig.

The street diff is limited to existing lights plus the alley housing, lens and spotlight. The facade instances, RECLAIM-01 and its approach collider, the curb ramp, the jump controller and the repaired perimeter geometry keep their baseline definitions. The jump and curb checks ran on the exact submitted revision.

## Unedited Windows Godot comparisons

Before `84f67e99e5cad09f3b51cf042a34b360368bd9a8` versus lighting revision `688eb33d0522867dc1ca96adee756af7d18b3190`. The baseline contains required Dev ancestor `e074e309cd34a8ae31d8613a5b73d0788e8db32b`. Images are direct 1920 × 1080 High-preset readbacks of the actual street and its existing HUD. The driver fixes the same player-height camera pose on both revisions. The evidence commit adds these images and this report. The submitted head also ran a fresh Windows import and regression suite.

| Camera | Before day | After day | Before night | After night |
| --- | --- | --- | --- | --- |
| Spawn | [Before](before-day-spawn.png) | [After](after-day-spawn.png) | [Before](before-night-spawn.png) | [After](after-night-spawn.png) |
| West sidewalk | [Before](before-day-west-sidewalk.png) | [After](after-day-west-sidewalk.png) | [Before](before-night-west-sidewalk.png) | [After](after-night-west-sidewalk.png) |
| East sidewalk | [Before](before-day-east-sidewalk.png) | [After](after-day-east-sidewalk.png) | [Before](before-night-east-sidewalk.png) | [After](after-night-east-sidewalk.png) |
| Crossing | [Before](before-day-crossing.png) | [After](after-day-crossing.png) | [Before](before-night-crossing.png) | [After](after-night-crossing.png) |
| East service alley | [Before](before-day-east-alley.png) | [After](after-day-east-alley.png) | [Before](before-night-east-alley.png) | [After](after-night-east-alley.png) |
| Second Shift | [Before](before-day-second-shift.png) | [After](after-day-second-shift.png) | [Before](before-night-second-shift.png) | [After](after-night-second-shift.png) |
| NoTrash Intake Annex | [Before](before-day-intake-annex.png) | [After](after-day-intake-annex.png) | [Before](before-night-intake-annex.png) | [After](after-night-intake-annex.png) |
| RECLAIM-01 at 2 m | [Before](before-day-recycler-2m.png) | [After](after-day-recycler-2m.png) | [Before](before-night-recycler-2m.png) | [After](after-night-recycler-2m.png) |
| RECLAIM-01 at 6 m | [Before](before-day-recycler-6m.png) | [After](after-day-recycler-6m.png) | [Before](before-night-recycler-6m.png) | [After](after-night-recycler-6m.png) |

The pair uses the original street scene at each revision. The new daytime alley fixture is visible in its mounted position. Existing night practicals and the dedicated alley cone switch with N through the same review script.

## Native verification

Windows Godot 4.7.2 Standard `ed1daf0bf`, Forward+ / D3D12, Intel Iris Xe and Core i5-1235U.

- Fresh import, smoke, original recycler fit and approach, route/night, curb round trip, north/south sidewalks and east service-alley perimeter stops, and graphics settings passed.
- The Space jump regression passed. The check verifies takeoff, landing, floor requirements and input behavior in the existing character controller.
- The review tool verified that the night fixtures switch off when day returns, and that daytime fog density and shadows are restored. At night it verified the alley spotlight and shadowless night rig.

## Matched renderer measurements

VSync and FPS cap off. 1920 × 1080 fixed output. High uses 100% render scale and Performance 67%. The driver holds each pose for 26 rendered frames before measuring three 1.25-second intervals. Each row uses the median-FPS interval and its CPU and GPU viewport times and draw counts. Counter values include the actual street. Captures use the High preset.

| Preset | Light | Camera | FPS before → after | CPU ms before → after | GPU ms before → after | Visible draws before → after | Shadow draws before → after |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| High | day | spawn | 46.10 → 58.58 | 3.66 → 2.04 | 19.59 → 14.99 | 264 → 264 | 389 → 389 |
| High | day | crossing | 41.08 → 61.78 | 2.29 → 1.12 | 20.48 → 14.42 | 61 → 63 | 296 → 296 |
| High | day | east-alley | 52.28 → 77.55 | 1.34 → 0.65 | 15.67 → 11.09 | 6 → 8 | 60 → 60 |
| High | day | second-shift | 45.06 → 56.32 | 1.78 → 1.09 | 20.08 → 15.68 | 66 → 66 | 122 → 122 |
| High | day | intake-annex | 44.21 → 54.09 | 1.77 → 1.08 | 20.69 → 16.58 | 66 → 68 | 124 → 124 |
| High | day | recycler-2m | 43.65 → 62.36 | 2.31 → 1.14 | 20.60 → 14.12 | 137 → 137 | 149 → 149 |
| High | day | recycler-6m | 46.69 → 62.98 | 2.62 → 1.49 | 19.27 → 13.80 | 151 → 151 | 168 → 168 |
| High | night | spawn | 53.27 → 63.17 | 3.64 → 1.42 | 16.24 → 13.79 | 264 → 264 | 389 → 0 |
| High | night | crossing | 50.31 → 70.95 | 1.94 → 0.74 | 17.89 → 12.04 | 61 → 63 | 296 → 0 |
| High | night | east-alley | 61.06 → 69.69 | 1.07 → 0.60 | 14.52 → 12.36 | 6 → 8 | 60 → 0 |
| High | night | second-shift | 49.03 → 58.50 | 1.44 → 0.87 | 18.50 → 15.04 | 66 → 66 | 122 → 0 |
| High | night | intake-annex | 45.58 → 61.04 | 1.44 → 0.74 | 19.86 → 14.44 | 66 → 68 | 124 → 0 |
| High | night | recycler-2m | 42.14 → 55.83 | 2.27 → 1.22 | 21.73 → 15.84 | 137 → 137 | 149 → 0 |
| High | night | recycler-6m | 40.54 → 52.49 | 2.57 → 1.38 | 22.58 → 16.77 | 151 → 151 | 168 → 0 |
| Performance | day | spawn | 64.09 → 124.20 | 1.93 → 2.16 | 5.52 → 5.92 | 264 → 264 | 389 → 389 |
| Performance | day | crossing | 68.54 → 115.32 | 1.41 → 1.52 | 5.49 → 6.30 | 61 → 63 | 297 → 297 |
| Performance | day | east-alley | 95.10 → 134.85 | 0.62 → 0.83 | 3.51 → 4.33 | 6 → 8 | 60 → 60 |
| Performance | day | second-shift | 84.06 → 153.51 | 0.69 → 0.84 | 4.03 → 4.65 | 66 → 66 | 122 → 122 |
| Performance | day | intake-annex | 82.23 → 152.75 | 0.73 → 0.72 | 4.45 → 4.48 | 66 → 68 | 124 → 124 |
| Performance | day | recycler-2m | 76.68 → 154.04 | 0.82 → 0.99 | 4.38 → 4.68 | 137 → 137 | 149 → 149 |
| Performance | day | recycler-6m | 75.50 → 177.37 | 1.02 → 0.82 | 4.60 → 3.91 | 151 → 151 | 168 → 168 |
| Performance | night | spawn | 64.54 → 141.95 | 1.93 → 1.09 | 6.47 → 4.97 | 264 → 264 | 389 → 0 |
| Performance | night | crossing | 61.00 → 143.08 | 1.25 → 0.69 | 6.67 → 5.15 | 61 → 63 | 297 → 0 |
| Performance | night | east-alley | 86.26 → 182.33 | 0.61 → 0.42 | 4.14 → 3.74 | 6 → 8 | 60 → 0 |
| Performance | night | second-shift | 59.28 → 132.74 | 0.94 → 0.72 | 6.06 → 5.55 | 66 → 66 | 122 → 0 |
| Performance | night | intake-annex | 56.35 → 130.77 | 1.43 → 0.82 | 7.48 → 5.71 | 66 → 68 | 124 → 0 |
| Performance | night | recycler-2m | 59.47 → 131.30 | 1.41 → 0.88 | 7.43 → 5.70 | 137 → 137 | 149 → 0 |
| Performance | night | recycler-6m | 64.58 → 115.14 | 1.24 → 1.16 | 8.20 → 6.19 | 151 → 151 | 168 → 0 |

Across the seven initial fixed night views, the median paired change in GPU viewport time was **−5.42 ms at High** and **−1.52 ms at Performance**. The median night shadow-draw reduction was 149 draws in both presets. Night shadow draws reached zero in each measured view. Visible draws stayed level or rose by two where the alley housing and lens were in view. CPU render time also fell in the initial night pairs, although absolute frame rates vary with run order and hardware.

The follow-up reversed the build order (lighting first, then baseline), used fresh processes starting in Performance, and took three 2.5-second windows after warm-up. All three repeat pairs showed lower GPU time. Values are baseline → lighting.

| Night Performance repeat | FPS | CPU ms | GPU ms | Visible draws | Shadow draws |
| --- | ---: | ---: | ---: | ---: | ---: |
| East service alley | 134.68 → 161.33 | 0.87 → 0.51 | 5.21 → 4.13 | 6 → 8 | 60 → 0 |
| RECLAIM-01 at 2 m | 106.75 → 133.49 | 1.19 → 0.80 | 7.23 → 5.45 | 137 → 137 | 149 → 0 |
| RECLAIM-01 at 6 m | 113.17 → 126.97 | 1.34 → 0.94 | 6.85 → 5.68 | 151 → 151 | 168 → 0 |

The repeat supports the cost of this lighting rig on the tested device. The recycler's visible draw counts and source geometry are unchanged by the pass.

[Issue #70](https://github.com/KingMM5546/Nowaste/issues/70) remains open. This compares lighting on a baseline that already contains the recycler and storefronts. It does not compare pre- and post-recycler asset integration, measure terrain-route frame pacing across hardware, or isolate the recycler's opaque render pass. The viewport GPU times are renderer measurements on one device, and FPS varies between native runs.

## Reproduction

Run from Windows with the Godot 4.7.2 console binary and two imported worktrees. Copy the exact driver from the lighting branch into the pinned baseline's `tools/godot/` as an untracked tool. Replace the worktree and destination variables with local paths.

~~~powershell
$Driver = 'res://tools/godot/first_street_night_review.gd'
$BaselineSha = git -C $BaselineProject rev-parse HEAD
$CandidateSha = git -C $CandidateProject rev-parse HEAD
& $GodotConsole --headless --path $BaselineProject --import
& $GodotConsole --headless --path $CandidateProject --import
& $GodotConsole --path $BaselineProject --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --script $Driver -- before $CaptureDirectory review $BaselineSha
& $GodotConsole --path $CandidateProject --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --script $Driver -- after $CaptureDirectory review $CandidateSha
& (Join-Path $CandidateProject 'tools/validate.ps1') -GodotExe $GodotConsole
& $GodotConsole --path $CandidateProject --rendering-method forward_plus --rendering-driver d3d12 --resolution 1280x720 --script res://tests/prototype_jump.gd
& $GodotConsole --headless --path $CandidateProject --script $Driver -- after $CaptureDirectory verify $CandidateSha
~~~

For a fresh-process repeat of night Performance at the service alley and the two #70 recycler poses, replace driver mode `review` with `night-repeat`. That mode measures three 2.5-second windows per pose. Raw runs are attached alongside this report.

Technical acceptance covers the lighting pass. Independent Windows QA and the Creative Director's complete Gate 1 review remain with #77 and #29.
