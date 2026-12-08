# [Art] First Street visual overhaul

[Current Dev comparison with the physical recycler installed](integrated/README.md) · [Crossing sign QA correction](integrated/README.md#crossing-plaque-qa-fix)

The playable boundary, road, crossing, recycler, and Operations Hub interactions retain their integrated layout. This pass makes the street read as a working borough. Repeated brick piers, cast stone belts, steel factory sash and foundry enamel connect five old shells. The buildings differentiate by material, light, service entrances, and the stories on their signs. The Second Shift and NoTrash shopfronts remain at grade, beneath new upper stories.

Shift Zero Recovery adds a cantilevered receiving canopy, a numbered bay and staged bales. The Operations Hub gains a materials rack, parts bins, compressed-air runs, work lights, wall finishes and a floor keep-clear line. Practical amber light distinguishes the receiving yard from the cooler street and cloud cover. New cast lamps, slatted benches and autumn trees occupy the existing furnishing zones.

Mara the shift fitter, Soren the borough clerk, and Iman the courier have editable Blender masters and distinct portraits, clothing and silhouettes. They have in-place Idle and Walk on 15-bone skeletons and are staged in a separate Godot scene. Space toggles locomotion there. Each resident's reference speed is defined in the review scene.

## Source and validation

All models, lettering and textures are original under NoWaste project terms. Bfont is the Blender built-in face. Material networks and packed procedural color/normal maps are retained in the .blend masters. LFS holds those masters and their packed .glb exports. See [measured GLB dimensions, triangles, materials and clips](meshes.json). The static exports group geometry by finish and facade zone. Runtime collision uses simple primitives and existing blockers. Godot import LOD is on for static assets. The skinned review exports keep their source silhouettes.

~~~powershell
& $Blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_shift_zero.py -- $PWD.Path
& $Blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_shift_zero_residents.py -- $PWD.Path
python tools/asset_audit.py
pwsh -NoProfile -File tools/validate.ps1 -GodotExe $Godot
& $Godot --headless --path . --script res://tests/first_street_daylight.gd
& $Godot --headless --path . --script res://tests/city_landmark_routes.gd
$render = @('--path', '.', '--rendering-method', 'forward_plus', '--rendering-driver', 'd3d12', '--resolution', '1920x1080', '--position', '0,0')
& $Godot @render --script res://tests/prototype_jump.gd
& $Godot @render --script res://tools/godot/city_integration_review.gd -- after $CityOutput city $ExactSha
& $Godot @render --script res://tools/godot/city_shadow_review.gd -- after $MatchedOutput $ExactSha
& $Godot @render --script res://tools/godot/shift_zero_overhaul_review.gd -- after $StreetOutput $ExactSha
& $Godot @render --script res://tools/godot/shift_zero_resident_capture.gd -- $ResidentOutput
~~~

For the baseline repeat the native capture commands with the baseline project as the render path, before in place of after, and Dev SHA d23ec6cd6046358e56586b00ecd577efd7cace14. Use an absolute path to the overhaul-specific capture driver from the Art branch. The High preset and live game HUD are visible in the direct Windows viewport captures.

## Matched Windows gameplay

Unedited 1920 × 1080 Windows Godot 4.7.2 Standard viewport images. Rendering uses D3D12 Forward+ on Intel Iris Xe. Both branches use the same updated Dev HUD and High preset.

| Camera | Day before | Day after | Night before | Night after |
| --- | --- | --- | --- | --- |
| Spawn and skyline | [before](matched/before-day-spawn.png) | [after](matched/after-day-spawn.png) | [before](matched/before-night-spawn.png) | [after](matched/after-night-spawn.png) |
| Crossing | [before](matched/before-day-crossing.png) | [after](matched/after-day-crossing.png) | [before](matched/before-night-crossing.png) | [after](matched/after-night-crossing.png) |
| East pavement and Print Works | [before](matched/before-day-east-pavement.png) | [after](matched/after-day-east-pavement.png) | [before](matched/before-night-east-pavement.png) | [after](matched/after-night-east-pavement.png) |
| RECLAIM-01 at 6 m | [before](matched/before-day-recycler-6m.png) | [after](matched/after-day-recycler-6m.png) | [before](matched/before-night-recycler-6m.png) | [after](matched/after-night-recycler-6m.png) |
| Recovery Works receiving yard | [before](matched/before-day-receiving-yard.png) | [after](matched/after-day-receiving-yard.png) | [before](matched/before-night-receiving-yard.png) | [after](matched/after-night-receiving-yard.png) |
| Operations Hub entry | [before](matched/before-day-crew-approach.png) | [after](matched/after-day-crew-approach.png) | [before](matched/before-night-crew-approach.png) | [after](matched/after-night-crew-approach.png) |
| Workshop materials and stations | [before](matched/before-day-crew-interior.png) | [after](matched/after-day-crew-interior.png) | [before](matched/before-night-crew-interior.png) | [after](matched/after-night-crew-interior.png) |
| Second Shift frontage | [before](matched/before-day-second-shift.png) | [after](matched/after-day-second-shift.png) | [before](matched/before-night-second-shift.png) | [after](matched/after-night-second-shift.png) |
| NoTrash customer claims frontage | [before](matched/before-day-annex-and-crossing.png) | [after](matched/after-day-annex-and-crossing.png) | [before](matched/before-night-annex-and-crossing.png) | [after](matched/after-night-annex-and-crossing.png) |

[Day workshop walk](day-crew-walk.mp4) · [Night workshop walk](night-crew-walk.mp4). Both are uncut fixed-rate 1080p, 30 FPS Godot Movie Maker captures through the game controller. For recording only, a local override.cfg set the viewport and stretch mode and was removed afterward. The walking clips were recorded on e6f1ad9324b8bdc2e10fb84922eca5225a68a9ee, before the lettering was reoriented and the recovery sign was moved to the canopy. Matched stills and frame timings use final art source 0d082e3515895c56a74f5546702a31d55ea7c059. Timings below are uncapped runs.

[Resident idle lineup](residents/residents-idle.png) · [Walk 0.55 s](residents/residents-walk-055.png) · [Walk 0.89 s](residents/residents-walk-089.png) · [Walk 1.13 s](residents/residents-walk-113.png)

## Frame times

Intel Core i5-1235U and Iris Xe. V-Sync off, High at 100% scale and Performance at 67% scale with the same 1920 × 1080 output. Each row is the median-FPS result from three 1.5-second sampling windows at the matched camera and phase. The CPU/GPU viewport timings and p95 frame intervals come from that same window. The runs were sequential on one shared desktop.

| Preset | Phase | Camera | FPS | CPU ms | GPU ms | p95 wall ms | Visible draws | Shadow draws |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| High | day | spawn | 40.58 → 30.66 | 3.56 → 3.3 | 22.54 → 30.07 | 25.81 → 38.08 | 366 → 465 | 208 → 304 |
| High | day | crossing | 45.15 → 38.13 | 2.26 → 1.91 | 19.8 → 22.48 | 35.55 → 30.56 | 125 → 152 | 134 → 180 |
| High | day | recycler-2m | 47.28 → 38.11 | 3.86 → 3.37 | 18.98 → 22.54 | 22.61 → 31.69 | 159 → 181 | 490 → 599 |
| High | day | recycler-6m | 44.6 → 37.98 | 3.44 → 2.8 | 17.62 → 22.8 | 21.74 → 31.0 | 179 → 201 | 461 → 549 |
| High | night | spawn | 39.04 → 44.23 | 2.59 → 2.76 | 23.22 → 19.06 | 35.99 → 27.24 | 320 → 444 | 0 → 0 |
| High | night | crossing | 44.48 → 50.3 | 1.64 → 1.41 | 20.15 → 16.52 | 34.82 → 24.36 | 92 → 132 | 0 → 0 |
| High | night | recycler-2m | 41.82 → 43.7 | 1.77 → 1.45 | 21.33 → 19.1 | 36.87 → 27.31 | 152 → 174 | 0 → 0 |
| High | night | recycler-6m | 44.29 → 44.13 | 1.85 → 1.53 | 19.58 → 18.95 | 34.66 → 27.05 | 166 → 193 | 0 → 0 |
| Performance | day | spawn | 76.94 → 78.28 | 3.35 → 2.85 | 10.0 → 9.74 | 23.49 → 16.13 | 366 → 465 | 208 → 304 |
| Performance | day | crossing | 96.93 → 96.47 | 1.89 → 1.6 | 7.94 → 7.43 | 22.09 → 13.02 | 125 → 152 | 134 → 180 |
| Performance | day | recycler-2m | 90.84 → 92.61 | 2.81 → 2.34 | 7.91 → 7.93 | 22.23 → 14.32 | 159 → 181 | 490 → 600 |
| Performance | day | recycler-6m | 98.37 → 99.49 | 2.76 → 1.75 | 6.32 → 7.33 | 16.92 → 13.32 | 179 → 201 | 462 → 550 |
| Performance | night | spawn | 102.57 → 92.58 | 2.3 → 1.97 | 7.6 → 8.07 | 10.43 → 13.82 | 320 → 444 | 0 → 0 |
| Performance | night | crossing | 120.99 → 106.63 | 1.2 → 1.02 | 6.21 → 6.78 | 8.84 → 11.89 | 92 → 132 | 0 → 0 |
| Performance | night | recycler-2m | 112.84 → 94.12 | 1.49 → 1.05 | 6.67 → 7.9 | 13.87 → 13.64 | 152 → 174 | 0 → 0 |
| Performance | night | recycler-6m | 117.81 → 92.33 | 1.52 → 1.29 | 6.42 → 7.89 | 9.06 → 13.49 | 166 → 193 | 0 → 0 |

[Complete sample windows, Dev](dev-timings.log) · [Complete sample windows, Art](art-timings.log) · [Frame-time and draw data](frame-times.csv)


The sampled High daytime spawn GPU frame time was 22.54 → 30.07 ms. At High and 6 m from the recycler, daytime GPU time was 17.62 → 22.8 ms and shadow draws were 461 → 549. The same daytime recycler pose in Performance was 6.32 → 7.33 ms. Night lighting kept the directional shadow pass off. The before-and-after results include the cost of the new facades and lighting together on this adapter. Issue #100 remains a separate open investigation.

## Native acceptance

- [x] Fresh import, configured main smoke, integrated recycling and Eli upgrades, blockout collision and settings passed.
- [x] Windows production HUD, E/Q pickup and delivery, purchase and notebook regressions passed.
- [x] Day and night sidewalk sweeps retained 2.04 m. New stock, rack, and canopy collision probes hit their authored solids.
- [x] Both hub entry routes reached all four stations and returned to RECLAIM-01. Crossing, recycler curb round-trip, jump, landing, three repaired barriers and closed districts passed.
- [x] Three 15-bone resident imports exposed animated Idle and Walk in the isolated review scene.

[Selected observed engine markers](native-checks.log)

Technical acceptance passes. The remote perimeter and distant city remain at blockout fidelity. Residents remain preview-only and have no turn, reaction, or litter clips in this pass. The daytime shadow cost on Iris Xe remains a performance limitation. The Creative Director still owns the Gate 1 appearance rating.
