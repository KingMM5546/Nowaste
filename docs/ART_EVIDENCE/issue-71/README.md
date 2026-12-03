# [Art] First Street storefront integration

[Issue #71](https://github.com/KingMM5546/Nowaste/issues/71) · [Source pack #68](https://github.com/KingMM5546/Nowaste/pull/68) · [Pinned QA #28](https://github.com/KingMM5546/Nowaste/issues/28) · [Night performance #70](https://github.com/KingMM5546/Nowaste/issues/70)

The WestFactory_2 lot now has **Second Shift** and the facing EastFactory_2 lot has **NoTrash Intake Annex**. The existing buildings, upper facades and whole-wall colliders stay in place. The storefronts replace each bay's placeholder door, rim, low accent and sign. The east lower window row moves up 0.23 m for parapet clearance. Both storefronts sit at ground height and original asset scale, face inward across the crossing, and use the existing day/night rig.

Both facade shells sit at x = ±9.68 m immediately in front of the retained wall at |x| = 9.80 m. Their shallow front collision faces stay beyond |x| = 9.33 m at pedestrian height. The two narrow apron boxes fill the 0.70 m strip from the outer sidewalk edge to the factory walls and bring it flush to y = 0. They end at z = ±4.5 m. The west and east main lanes stay at x = ±6.2 m. Original RECLAIM-01 and its cabinet, furniture, crossing and the repaired perimeter barriers remain in place.

## Windows evidence

The measurements use the actual main scene from pinned Dev `06e45cf85f6cb76cf8fcec2613d1a15397faf97a` and from the placement revision `c0d552196066f859ef96bf82b9938e8df34a7dde`. The evidence commit adds this report and PNGs. The submitted head also ran the clean validation and facade check. The storefront source meshes, materials and manifest remain the assets from PR #68.

Godot 4.7.2 Standard `ed1daf0bf`, Windows Forward+ / D3D12, Intel Core i5-1235U and Iris Xe. All captures are unedited 1920 × 1080 readbacks. The three collision images show Godot's own visible collision shapes.

| Player-height camera | Day | Night |
| --- | --- | --- |
| Spawn | [Day](after-day-spawn.png) | [Night](after-night-spawn.png) |
| West sidewalk | [Day](after-day-west-sidewalk.png) | [Night](after-night-west-sidewalk.png) |
| East sidewalk | [Day](after-day-east-sidewalk.png) | [Night](after-night-east-sidewalk.png) |
| Central crossing | [Day](after-day-crossing.png) | [Night](after-night-crossing.png) |
| Second Shift | [Day](after-day-second-shift.png) | [Night](after-night-second-shift.png) |
| NoTrash Intake Annex | [Day](after-day-intake-annex.png) | [Night](after-night-intake-annex.png) |

- Matched Dev views of [Second Shift slot by day](before-day-second-shift.png), [Second Shift slot by night](before-night-second-shift.png), [Intake Annex slot by day](before-day-intake-annex.png) and [Intake Annex slot by night](before-night-intake-annex.png).
- Native collision overlays for [Second Shift](after-collision-second-shift.png), [Intake Annex](after-collision-intake-annex.png) and [RECLAIM-01](after-collision-recycler.png).
- High-preset distance exports in place at the [west approach](after-day-west-distance.png) and [east approach](after-day-east-distance.png).

## Collision, routes and mesh LOD

The facade driver passed 20 m actual capsule sweeps along each central sidewalk and a 12.4 m crosswalk sweep. Floor rays read y = 0 on both main lanes and the new aprons. Frontage rays hit both facade walls and the separate original RECLAIM-01 cabinet. The repository suite passed fresh import, main-scene smoke, route/night, the north and south sidewalk escapes, the east service-alley escape and graphics settings.

Both source wrappers switched from close to distance and back in the real street using their existing 16–18 m hysteresis band. At each fixed distant view, the diagnostic compared the automatic distance asset against forcing that facade to use the close mesh without changing the camera, lighting or graphics settings. The reported counts are **visible street primitives during that view**, so they include the rest of the scene.

- **Second Shift** at west-distance reduced visible primitives from **75,697 to 60,166**.
- **NoTrash Intake Annex** at east-distance reduced visible primitives from **75,643 to 59,823**.

## Matched performance

Same eye coordinates, directions, native device, lighting state and preset in both builds. High renders its 3D buffer at 100%, Performance at 67%, and output remains 1920 × 1080. VSync was disabled and the FPS cap cleared. Each view warmed for 26 rendered frames, followed by three 1.25-second windows. The table uses the median-FPS window and the draw/primitive counts from that window. The raw samples also include the viewport CPU and GPU render timings and shadow draws.

| Preset | Light | Camera | FPS before → after | FPS change | Visible draws before → after | Visible primitives before → after |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| High | day | second-shift | 46.56 → 60.88 | +30.8% | 35 → 42 | 15,472 → 35,974 |
| High | day | intake-annex | 58.06 → 64.07 | +10.4% | 28 → 35 | 2,772 → 23,128 |
| High | day | west-distance | 60.63 → 63.14 | +4.1% | 225 → 240 | 56,595 → 60,166 |
| High | day | recycler | 34.97 → 59.11 | +69.0% | 136 → 136 | 10,337 → 10,337 |
| High | night | second-shift | 35.55 → 39.35 | +10.7% | 35 → 42 | 15,472 → 35,974 |
| High | night | intake-annex | 30.65 → 36.96 | +20.6% | 28 → 35 | 2,772 → 23,128 |
| High | night | west-distance | 32.49 → 42.82 | +31.8% | 225 → 240 | 56,595 → 60,166 |
| High | night | recycler | 37.82 → 41.23 | +9.0% | 136 → 136 | 10,337 → 10,337 |
| Performance | day | second-shift | 73.93 → 102.88 | +39.2% | 35 → 42 | 15,472 → 30,982 |
| Performance | day | intake-annex | 88.48 → 81.14 | -8.3% | 28 → 35 | 2,772 → 20,116 |
| Performance | day | west-distance | 85.12 → 51.28 | -39.8% | 225 → 240 | 52,357 → 54,847 |
| Performance | day | recycler | 86.62 → 58.35 | -32.6% | 136 → 136 | 9,711 → 9,711 |
| Performance | night | second-shift | 70.39 → 43.94 | -37.6% | 35 → 42 | 15,472 → 30,982 |
| Performance | night | intake-annex | 85.18 → 43.79 | -48.6% | 28 → 35 | 2,772 → 20,116 |
| Performance | night | west-distance | 147.81 → 48.77 | -67.0% | 225 → 240 | 52,357 → 54,847 |
| Performance | night | recycler | 119.29 → 43.93 | -63.2% | 136 → 136 | 9,711 → 9,711 |

The initial Performance pass showed a 63.2% FPS drop at the night recycler despite identical visible geometry (136 draws and 9,711 primitives) and identical shadow draws (148). It also showed drops at both facades. The exact initial numbers are retained above. Two follow-up baseline runs bracketed two candidate runs (base → candidate → candidate → base), each starting directly in the night Performance preset in a new Windows process. The other Godot process count varied from two to four during the brackets, so absolute FPS varied substantially across launches.

| Night Performance camera | Baseline medians in bracket order | Candidate medians in bracket order |
| --- | ---: | ---: |
| Second Shift | 53.28 / 54.65 FPS | 131.35 / 122.33 FPS |
| Intake Annex | 50.06 / 123.87 FPS | 122.56 / 115.98 FPS |
| West distance | 57.79 / 71.83 FPS | 147.53 / 75.77 FPS |
| Recycler | 68.43 / 100.58 FPS | 136.47 / 105.22 FPS |

The large initial drop did not recur in those bracketed runs. A same-process night Performance control then toggled only facade visibility in on/off/off/on order while retaining the camera, aprons, colliders, loaded textures and lighting. The means of its two windows per state show the close-view cost. Wall FPS in this control is a measured sample, with the individual intervals retained in the log.

| Camera | Facades hidden → visible | Visible draws | Visible primitives |
| --- | ---: | ---: | ---: |
| Second Shift | 167.94 → 150.68 FPS (−10.3%) | 30 → 42 | 15,396 → 30,982 |
| Intake Annex | 148.83 → 133.18 FPS (−10.5%) | 23 → 35 | 2,688 → 20,116 |
| Recycler | 136.02 → 138.73 FPS (+2.0%) | 136 → 136 | 9,711 → 9,711 |

The controlled result identifies a modest local facade render cost. It does not establish an additional severe integrated-street regression beyond the existing #70 investigation. Run a one-preset repeat with driver mode `performance-night`, or the same-process visibility comparison with `geometry-control` on the art branch.

These stationary samples quantify the storefront change on one Windows device. They do not establish continuous moving-route frame pacing or cross-hardware performance. Issue #70 remains open for the pre-existing night renderer problem near RECLAIM-01, and #27 remains the lighting pass.

## Reproduce

Use the same Windows Godot console executable for both projects. Run fresh import on each clean worktree, copy the driver from the facade branch into the pinned baseline's `tools/godot/` as an untracked review tool, and pass the exact SHA of the checkout being measured.

~~~powershell
$Driver = 'res://tools/godot/first_street_facade_integration_review.gd'
$Baseline = git -C $BaselineProject rev-parse HEAD
$Candidate = git -C $CandidateProject rev-parse HEAD
& $GodotConsole --headless --path $BaselineProject --import
& $GodotConsole --headless --path $CandidateProject --import
& $GodotConsole --path $BaselineProject --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --script $Driver -- before $CaptureDirectory review $Baseline
& $GodotConsole --path $CandidateProject --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --script $Driver -- after $CaptureDirectory review $Candidate
& $GodotConsole --path $CandidateProject --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --debug --debug-collisions --script $Driver -- after $CaptureDirectory overlay $Candidate
& $GodotConsole --headless --path $CandidateProject --script $Driver -- after $CaptureDirectory verify $Candidate
& (Join-Path $CandidateProject 'tools/validate.ps1') -GodotExe $GodotConsole
~~~

This is the isolated placement acceptance for Issue #71. The complete street still needs independent QA, lighting work and the owner's Gate 1 review under #29.
