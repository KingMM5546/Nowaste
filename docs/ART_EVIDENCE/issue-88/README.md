# [Art] Issue #88 · Shift Zero daylight review

Windows Godot 4.7.2 Standard ed1daf0bf, Forward+, D3D12, 1920 × 1080. Intel Core i5-1235U and Iris Xe. Dev baseline f382486435cede8f147d1b5314ff3dcaa559b5b6. Art implementation revision a75a084abcf6182686168dbccd8be76dee5927e4. The evidence commit adds this report, native logs and screenshots.

## Matched engine captures

The existing player-height review cameras and High preset are identical across builds. The PNGs are the unedited root viewport output.

| View | Day before | Day after | Night before | Night after | Changed night pixels |
| --- | --- | --- | --- | --- | ---: |
| Spawn / south sidewalk | [Day before](before-day-spawn.png) | [Day after](after-day-spawn.png) | [Night before](before-night-spawn.png) | [Night after](after-night-spawn.png) | 0 |
| Central crossing | [Day before](before-day-crossing.png) | [Day after](after-day-crossing.png) | [Night before](before-night-crossing.png) | [Night after](after-night-crossing.png) | 0 |
| West sidewalk | [Day before](before-day-west-sidewalk.png) | [Day after](after-day-west-sidewalk.png) | [Night before](before-night-west-sidewalk.png) | [Night after](after-night-west-sidewalk.png) | 0 |
| East sidewalk | [Day before](before-day-east-sidewalk.png) | [Day after](after-day-east-sidewalk.png) | [Night before](before-night-east-sidewalk.png) | [Night after](after-night-east-sidewalk.png) | 0 |
| East service alley | [Day before](before-day-east-alley.png) | [Day after](after-day-east-alley.png) | [Night before](before-night-east-alley.png) | [Night after](after-night-east-alley.png) | 0 |
| Second Shift Storefront | [Day before](before-day-second-shift.png) | [Day after](after-day-second-shift.png) | [Night before](before-night-second-shift.png) | [Night after](after-night-second-shift.png) | 0 |
| NoTrash Intake Annex | [Day before](before-day-intake-annex.png) | [Day after](after-day-intake-annex.png) | [Night before](before-night-intake-annex.png) | [Night after](after-night-intake-annex.png) | 0 |
| RECLAIM-01 at 2 m | [Day before](before-day-recycler-2m.png) | [Day after](after-day-recycler-2m.png) | [Night before](before-night-recycler-2m.png) | [Night after](after-night-recycler-2m.png) | 0 |
| RECLAIM-01 at 6 m | [Day before](before-day-recycler-6m.png) | [Day after](after-day-recycler-6m.png) | [Night before](before-night-recycler-6m.png) | [Night after](after-night-recycler-6m.png) | 0 |

Night comparison counted pixels with any different RGB channel across 2,073,600 pixels per view. 9 of nine views are pixel-identical. The largest per-view count is 0. Approved night fog, blue fill, eight practicals and zero directional shadow draws were verified in the renderer. [Pixel comparison](pixel-compare.log)

## Daytime art and placement

Daylight rakes across the recycler intake, ground, shutters and cornices. A cooler sky grounds the shadows on the east side. The six factory shells share a steel trim rhythm, jointed cladding and mullioned windows. Material occlusion deepens panel joints and plinths. Pavement scoring, asphalt patches, timber grain and mottled autumn foliage give existing surfaces a closer scale. NoTrash and Second Shift keep their own frontages, and the new civic signs share an enamel finish.

Coordinates are world (x, y, z) in meters. The facing surfaces under the plaque backs retain the existing building collision. Ground details terminate at the existing pavement and have a maximum surface offset of 0.017 m. The scene uses authored material occlusion and two daytime sun cascades out to 48 m.

| Dressing | World placement |
| --- | --- |
| Six factory trim sets | Wall planes at x=±9.80, centered at z=−28, 0, 28 |
| South Gate transit plate | (−9.776, 1.80, 23.50) beside Citizen Foundry |
| Crossing transit plate | (9.776, 1.79, 5.60) beside the annex |
| Second Shift notice | (−9.776, 2.14, 5.60) above the furniture line |
| Recycler sorting notice | (−9.776, 1.79, −32.54) off the intake approach |
| East service-yard notice | (17.45, 1.64, 10.525) on the alley's north wall |
| Access covers | On the pavement at x/z (−6.95, 29.20), (7.12, 3.23), (−7.00, −22.80), (7.13, −24.50) |
| Crossing contrast bands | At x=±4.91 and z=0 on the pavement |
| Service-zone stripes and stencil | x=15.84–19.56, z=12.15–15.72 on the existing alley slab |

Scene-native geometry, artwork and procedural finishes were created for NoWaste. The Godot Label3D default typeface supplies the plaque lettering. All dressing is attached to existing geometry or flush surfacing. [Asset manifest](../../../assets/asset_manifest.json)

## Render measurements

Windows output remained at 1920 × 1080, V-Sync off and uncapped. High renders the 3D buffer at 100% with LOD threshold 1.0. Performance renders it at 67% with threshold 4.0. The driver warms 26 completed frames per pose, preset and phase and records three windows. Table values are the median-FPS window and the corresponding mean CPU/GPU render times and draw counts. These stationary probes used one graphics adapter on an active Windows desktop. Frame-time and throughput differences can vary across runs even when the night draw counts match.

### Recycler replay · 2.50 seconds per window

| Preset | Phase | Pose | FPS before → after | CPU render ms | GPU render ms | Visible draws | Shadow draws |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| High | day | 2 m | 51.28 → 52.76 | 2.34 → 2.40 | 17.43 → 17.02 | 137 → 144 | 149 → 472 |
| High | day | 6 m | 52.92 → 61.86 | 2.29 → 1.93 | 16.85 → 14.35 | 151 → 164 | 168 → 449 |
| High | night | 2 m | 54.07 → 62.34 | 1.51 → 1.15 | 16.42 → 14.13 | 137 → 137 | 0 → 0 |
| High | night | 6 m | 54.85 → 55.10 | 1.56 → 1.62 | 16.11 → 16.01 | 151 → 151 | 0 → 0 |
| Performance | day | 2 m | 138.60 → 116.65 | 1.24 → 2.41 | 5.26 → 6.39 | 137 → 144 | 149 → 472 |
| Performance | day | 6 m | 141.70 → 116.64 | 1.29 → 2.30 | 4.97 → 6.20 | 151 → 164 | 168 → 450 |
| Performance | night | 2 m | 147.50 → 113.79 | 0.73 → 1.25 | 5.00 → 6.67 | 137 → 137 | 0 → 0 |
| Performance | night | 6 m | 152.34 → 122.52 | 0.79 → 1.29 | 4.77 → 6.05 | 151 → 151 | 0 → 0 |

### Other daylight views · 1.25 seconds per window

| Preset | Pose | FPS before → after | CPU render ms | GPU render ms | Visible draws | Shadow draws |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| High | Spawn / south sidewalk | 37.44 → 27.40 | 2.89 → 2.57 | 24.00 → 27.94 | 264 → 321 | 389 → 185 |
| High | Central crossing | 44.27 → 27.53 | 1.83 → 1.15 | 20.08 → 25.66 | 63 → 96 | 296 → 132 |
| High | East service alley | 60.29 → 63.41 | 1.04 → 0.95 | 13.96 → 13.79 | 8 → 17 | 60 → 10 |
| High | Second Shift Storefront | 63.31 → 51.99 | 0.82 → 1.25 | 14.05 → 17.28 | 66 → 94 | 122 → 148 |
| High | NoTrash Intake Annex | 57.68 → 47.69 | 1.03 → 1.66 | 15.52 → 18.79 | 68 → 99 | 124 → 128 |
| Performance | Spawn / south sidewalk | 111.61 → 160.45 | 2.21 → 1.10 | 6.02 → 4.53 | 264 → 321 | 389 → 185 |
| Performance | Central crossing | 126.70 → 125.73 | 1.16 → 1.08 | 5.50 → 6.02 | 63 → 96 | 297 → 132 |
| Performance | East service alley | 162.49 → 148.16 | 0.64 → 0.70 | 4.03 → 4.72 | 8 → 17 | 60 → 10 |
| Performance | Second Shift Storefront | 129.98 → 121.88 | 0.94 → 1.17 | 5.30 → 6.02 | 66 → 94 | 122 → 148 |
| Performance | NoTrash Intake Annex | 95.95 → 135.59 | 1.25 → 0.98 | 7.16 → 5.20 | 68 → 99 | 124 → 128 |

The full capture/profile ran baseline then Art. The longer recycler replay ran Art then baseline. The complete logs also record the shorter recycler windows, night timing and primitive counts. [Dev review](before-review.log) · [Art review](after-review.log) · [Dev recycler replay](before-repeat.log) · [Art recycler replay](after-repeat.log)

Daylight raised visible and shadow submissions at the recycler. In the longer Performance replay, day throughput fell about 16–18% and GPU time rose about 1.1–1.2 ms at the two poses. In that same replay High GPU time fell, while the shorter High profile was slower on Art. The higher daytime shadow draw counts are repeatable, and the timing results vary across render loads. Night drew the same geometry and retained zero shadow draws.

Plaque lettering culls at 32 m. The concrete, cladding and cast-metal details put fine shapes in material patterns. The imported storefront distance variants and RECLAIM-01 mesh LOD stay on their existing paths. The new native trim has a fixed mesh reused across six walls. [Issue #70](https://github.com/KingMM5546/Nowaste/issues/70) remains open for recycler performance. A single adapter and stationary sequence are the limits of these results.

## Reproduction and native checks

Run each capture command in its corresponding checkout. For the longer Dev replay, set $Driver to the absolute path of the Art QA driver and keep --path . inside the baseline checkout.

~~~powershell
& $GodotExe --version
& $GodotExe --headless --path . --import
pwsh -NoProfile -File tools/validate.ps1 -GodotExe $GodotExe
& $GodotExe --headless --path . --script res://tests/first_street_daylight.gd
& $GodotExe --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1280x720 --script res://tests/prototype_jump.gd

& $GodotExe --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --script res://tools/godot/first_street_night_review.gd -- before $BeforeOutput review $BeforeSha
& $GodotExe --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --script res://tools/godot/first_street_night_review.gd -- after $AfterOutput review $ArtSha
& $GodotExe --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1920x1080 --position 0,0 --script $Driver -- $Subject $Output recycler-repeat $Sha
~~~

- [x] Fresh import, smoke, crossing, sidewalk centerlines, graphics settings and both directions of the recycler curb loop passed.
- [x] Capsule sweeps verified 2.04 m of clear route width on each sidewalk in both phases, from z=39 m to z=−39 m.
- [x] All 123 visible RECLAIM-01 meshes fit the existing cabinet envelope. Intake orientation and first contact stayed on the original cabinet.
- [x] North, south and east barriers stopped the live controller during walking and during jumping. Day and night jump arcs were approximately 0.63 m.
- [x] Reviewed matched captures for readable street approaches, plaque fit, grounded dressing and visibly stable night navigation. [Native check markers](native-checks.log)

Technical Gate 1 checks for this issue pass. Factory side walls, tree silhouettes and the distant perimeter remain visibly coarse blockout. Distant day shadows fade at the bounded cascade range. The combined street's 8/10 rating and promotion remain owner decisions.
