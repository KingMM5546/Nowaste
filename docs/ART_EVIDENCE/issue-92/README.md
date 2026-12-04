# [Art] Issue #92 city integration evidence

Issue #100 comparison baseline ba3f4d3451268cea775e080ab8d74c46ca854c1a. The final art implementation and native capture revision is f1efa1e53e1fe0398d0c53194a9a8c31e2157aa3. The evidence commit adds this report and the recorded files. Windows Godot 4.7.2 Standard ed1daf0bf, D3D12 Forward+, Intel Core i5-1235U and Iris Xe.

[Dimensioned layout, marker locations and closed boundaries](../../CITY_LAYOUT.md) · [Plan view](layout-plan.png)

## Matched screenshots

The High preset and cameras match across builds. These are unedited 1920 × 1080 root viewport images.

| View | Day before | Day after | Night before | Night after |
| --- | --- | --- | --- | --- |
| Spawn | [Day before](matched/before-day-spawn.png) | [Day after](matched/after-day-spawn.png) | [Night before](matched/before-night-spawn.png) | [Night after](matched/after-night-spawn.png) |
| Crossing | [Day before](matched/before-day-crossing.png) | [Day after](matched/after-day-crossing.png) | [Night before](matched/before-night-crossing.png) | [Night after](matched/after-night-crossing.png) |
| RECLAIM-01 at 2 m | [Day before](matched/before-day-recycler-2m.png) | [Day after](matched/after-day-recycler-2m.png) | [Night before](matched/before-night-recycler-2m.png) | [Night after](matched/after-night-recycler-2m.png) |
| RECLAIM-01 at 6 m | [Day before](matched/before-day-recycler-6m.png) | [Day after](matched/after-day-recycler-6m.png) | [Night before](matched/before-night-recycler-6m.png) | [Night after](matched/after-night-recycler-6m.png) |

## Integrated landmark and street views

| View | Day | Night |
| --- | --- | --- |
| Workshop and skyline at spawn | [Day](city/after-day-spawn.png) | [Night](city/after-night-spawn.png) |
| Eli's crew entry from the sidewalk | [Day](city/after-day-crew-approach.png) | [Night](city/after-night-crew-approach.png) |
| Workshop aisle | [Day](city/after-day-crew-interior.png) | [Night](city/after-night-crew-interior.png) |
| Upgrade bench and skills notebook | [Day](city/after-day-crew-workbench.png) | [Night](city/after-night-crew-workbench.png) |
| Crown sightline from the crossing | [Day](city/after-day-crossing-skyline.png) | [Night](city/after-night-crossing-skyline.png) |
| HQ from inside the closed gate | [Day](city/after-day-north-gate.png) | [Night](city/after-night-north-gate.png) |
| East wall and service spur | [Day](city/after-day-east-service.png) | [Night](city/after-night-east-service.png) |
| HQ plot inspection in the closed ward | [Day](city/after-day-hq-plot-inspection.png) | [Night](city/after-night-hq-plot-inspection.png) |
| Elevated layout inspection | [Day](city/after-day-city-overview.png) | [Night](city/after-night-city-overview.png) |

[Uncut daytime crew walk](crew-walk-day.mp4) · [Uncut night crew walk](crew-walk-night.mp4)

The walking clips use the production controller and fixed 30 FPS Godot Movie Maker capture at 1920 × 1080, encoded to MP4 and checked with ffprobe. For recording, a temporary local override.cfg set display/window/size/viewport_width and viewport_height to 1920/1080 and display/window/stretch/mode to viewport. The override was used only for capture and removed afterward. [Godot Movie Maker documentation](https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html) The timed results below come from separate uncapped runs. The elevated overview and HQ plot inspection use inspection cameras beyond the playable route.

## Collision, lighting and LOD

- [x] The live controller walked from spawn through the crew door, reached all four original station pads, returned to the sidewalk, and reached RECLAIM-01 in daylight and at night.
- [x] All three perimeter barriers stopped walking and sprint-jump attempts. Standing-height rays checked both yards and the north and south gate lines. Support rays hit the original street, the connected roads, workshop and HQ plot.
- [x] Fresh import, smoke, recycling fixture, graphics, rear recycler curb round trips, ground steps and landing regressions passed. Both sidewalks retained 2.04 m of swept clearance in both phases.
- [x] The 39.5 m crown has a clear physics sightline from spawn, crossing and the recycler approach. The existing plaza, podium and closed portal collision work independently of HQ display LOD.
- [x] Engine checks exercised both directions of the LOD hysteresis at 40/46 m for Eli and 23/29 m for NoTrash HQ. The original collision and markers stay active. The 3,936-triangle HQ mesh handles player-area sightlines. The close source appears during the plot inspection.
- [x] The original day and night rigs, crossings, storefronts and recycler remain in place. The replaced west-south shell becomes the reachable hub. Only two bounded workshop lights were added. [Engine markers](native-checks.log) · [Independent Windows exact-source verification](https://github.com/KingMM5546/Nowaste/issues/92#issuecomment-7416599145) · [Capture LOD telemetry](city-captures.log)

## Before and after frame times

1080p output, V-Sync off and FPS uncapped. High uses 100% and Performance 67% internal 3D resolution. The driver warms 26 completed frames at each pose and records three 1.50 s windows. Each row uses the median-FPS window and its corresponding average viewport CPU/GPU time, p95 completed-frame interval and draw counters.

| Preset | Phase | View | FPS | CPU ms | GPU ms | p95 wall ms | Visible draws | Shadow draws | Shadow primitives |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| High | day | Spawn | 57.53 → 57.26 | 2.05 → 1.67 | 15.51 → 15.83 | 18.81 → 18.47 | 321 → 351 | 185 → 199 | 81,503 → 87,947 |
| High | day | Crossing | 62.43 → 63.48 | 0.91 → 1.04 | 14.27 → 14.03 | 17.43 → 16.91 | 96 → 123 | 132 → 132 | 64,208 → 64,208 |
| High | day | RECLAIM-01 at 2 m | 62.24 → 65.26 | 1.73 → 1.67 | 14.27 → 13.59 | 18.05 → 16.71 | 144 → 153 | 472 → 471 | 103,765 → 102,709 |
| High | day | RECLAIM-01 at 6 m | 63.18 → 65.83 | 1.72 → 1.67 | 14.10 → 13.53 | 17.08 → 16.40 | 164 → 173 | 449 → 447 | 104,053 → 102,997 |
| High | night | Spawn | 78.67 → 64.07 | 1.15 → 1.20 | 10.99 → 13.81 | 13.55 → 16.96 | 264 → 305 | 0 → 0 | 0 → 0 |
| High | night | Crossing | 74.16 → 69.62 | 0.78 → 0.96 | 11.70 → 12.62 | 15.75 → 15.05 | 63 → 90 | 0 → 0 | 0 → 0 |
| High | night | RECLAIM-01 at 2 m | 70.33 → 71.93 | 0.91 → 1.01 | 12.47 → 12.16 | 15.38 → 14.63 | 137 → 146 | 0 → 0 | 0 → 0 |
| High | night | RECLAIM-01 at 6 m | 75.02 → 64.14 | 0.94 → 1.22 | 11.51 → 13.69 | 15.65 → 17.28 | 151 → 160 | 0 → 0 | 0 → 0 |
| Performance | day | Spawn | 145.63 → 74.03 | 1.50 → 1.57 | 4.93 → 6.21 | 7.17 → 9.56 | 321 → 351 | 185 → 199 | 80,284 → 86,728 |
| Performance | day | Crossing | 172.19 → 97.30 | 0.64 → 1.58 | 4.16 → 6.93 | 6.24 → 21.26 | 96 → 123 | 132 → 132 | 46,024 → 46,024 |
| Performance | day | RECLAIM-01 at 2 m | 177.48 → 92.42 | 0.98 → 2.19 | 3.97 → 8.27 | 6.05 → 16.13 | 144 → 153 | 472 → 471 | 101,336 → 100,280 |
| Performance | day | RECLAIM-01 at 6 m | 167.27 → 100.82 | 1.22 → 2.25 | 4.30 → 7.48 | 7.34 → 15.24 | 164 → 173 | 450 → 448 | 101,160 → 100,104 |
| Performance | night | Spawn | 164.53 → 92.61 | 1.08 → 1.92 | 4.40 → 8.51 | 6.70 → 15.66 | 264 → 305 | 0 → 0 | 0 → 0 |
| Performance | night | Crossing | 174.66 → 105.52 | 0.49 → 1.11 | 4.03 → 6.88 | 6.19 → 14.71 | 63 → 90 | 0 → 0 | 0 → 0 |
| Performance | night | RECLAIM-01 at 2 m | 168.15 → 106.41 | 0.62 → 1.06 | 4.28 → 7.26 | 6.47 → 13.57 | 137 → 146 | 0 → 0 | 0 → 0 |
| Performance | night | RECLAIM-01 at 6 m | 173.00 → 109.98 | 0.60 → 1.02 | 4.13 → 6.86 | 6.26 → 12.90 | 151 → 160 | 0 → 0 | 0 → 0 |

The moving test covers the same three WASD legs from spawn, across the marked crossing and down the east sidewalk on both builds. The values are averages over each route.

| Preset | Phase | FPS | CPU render ms | GPU render ms |
| --- | --- | ---: | ---: | ---: |
| High | day | 44.76 → 58.79 | 1.73 → 1.57 | 19.65 → 15.26 |
| High | night | 56.79 → 71.02 | 1.00 → 1.03 | 15.10 → 12.33 |
| Performance | day | 119.59 → 152.60 | 1.15 → 1.10 | 5.62 → 4.85 |
| Performance | night | 141.08 → 115.68 | 0.89 → 1.35 | 5.14 → 6.75 |

Independent QA reproduced the inherited daylight shadow increase in #100. This placement preserves the approved sun direction. It leaves the HQ and distant hub out of the shadow pass and uses the hub's already authored distance geometry as a shadow-only silhouette when the close mesh is active. At the two Performance recycler views, shadow draws measured 472 → 471 at 2 m and 450 → 448 at 6 m. Maximum night shadow draws stayed at 0. The shipped High spawn view measured 57.53 → 57.26 FPS, 15.51 → 15.83 ms GPU and 81,503 → 87,947 shadow primitives against Dev.

### Isolated workshop caster comparison

The same build, sun, camera, and visible meshes run with one caster state per process. The launch order was detailed, proxy, proxy, then detailed. A live caster reversal stalled on this adapter, so the repeated runs use fixed caster state at launch. Each row expresses detailed → proxy, with sample order shown separately.

| Preset | Sample order | Shadow primitives | CPU render ms | GPU render ms | p95 wall ms |
| --- | --- | ---: | ---: | ---: | ---: |
| High | Detailed then proxy | 184,043 → 87,947 | 1.87 → 2.41 | 16.04 → 17.49 | 22.54 → 24.14 |
| High | Proxy then detailed | 184,043 → 87,947 | 2.59 → 2.32 | 22.56 → 17.31 | 33.10 → 23.35 |
| Performance | Detailed then proxy | 131,456 → 86,728 | 1.03 → 1.41 | 4.69 → 5.87 | 7.49 → 9.64 |
| Performance | Proxy then detailed | 131,456 → 86,728 | 2.03 → 1.73 | 8.29 → 6.75 | 16.14 → 12.34 |

[Detailed workshop shadow](spawn-detailed-caster.png) · [Authored proxy shadow](spawn-authored-proxy.png) · [Raw fixed-state samples](shadow-proxy.log) · [Probe driver](city_hub_proxy_probe.gd.txt). Save the probe as a local .gd file and run it with the same $Render arguments and the four user arguments $Output $Sha detailed|proxy $Index. It keeps the close visual meshes active. The comparison only changes which workshop geometry casts shadows.

### Isolated city-edge visibility

The exact Art build ran in Performance with one skyline-visibility setting per launch. The four launches held the camera and gameplay scene constant and used visible, hidden, hidden, then visible order. Each row shows the two visible-minus-hidden deltas. The physics scene stays active and hiding is a diagnostic only.

| Phase | Pose | Visible draw delta | GPU delta ms | p95 wall delta ms |
| --- | --- | ---: | ---: | ---: |
| day | recycler-2m | +9, +9 | -0.37, -0.22 | -0.87, +0.58 |
| day | recycler-6m | +9, +9 | -0.64, -0.03 | -0.74, -0.91 |
| night | recycler-2m | +9, +9 | +1.24, +0.15 | +4.07, +0.11 |
| night | recycler-6m | +9, +9 | +0.52, -0.31 | +0.16, -0.50 |

The separate Dev-to-Art matrix showed wider timing swings across the whole frame. Rendering counters and these short pairs are needed to weigh how much of that timing belongs to the new city's geometry. [City-edge measurements](edge-isolation.log) · [Probe driver](city_edge_cost_probe.gd.txt). Use the same $Render arguments and user arguments $Sha visible|hidden $Index.

[Dev matrix](before-counters.log) · [Art matrix](after-counters.log) · [Dev walking](before-motion.log) · [Art walking](after-motion.log) · [Independent QA #100 report](https://github.com/KingMM5546/Nowaste/issues/100#issuecomment-7416009275). Results characterize one shared-GPU Windows system. A different GPU, power state or desktop load can change FPS and timing.

## Reproduce

~~~powershell
pwsh -NoProfile -File tools/validate.ps1 -GodotExe $Godot
& $Godot --headless --path . --script res://tests/first_street_daylight.gd
& $Godot --headless --path . --script res://tests/city_landmark_routes.gd
& $Godot --path . --rendering-method forward_plus --rendering-driver d3d12 --resolution 1280x720 --script res://tests/prototype_jump.gd

$Render = @('--path','.', '--rendering-method','forward_plus','--rendering-driver','d3d12','--resolution','1920x1080','--position','0,0')
& $Godot @Render --script $TimingDriver -- $Subject $Output $Sha
& $Godot @Render --script $CityDriver -- after $Output city $Sha
& $Godot @Render --script $CityDriver -- $Subject $Output motion $Sha
& $Godot @Render --write-movie $DayAvi --fixed-fps 30 --script $CityDriver -- after $Output walk-day $Sha
& $Godot @Render --write-movie $NightAvi --fixed-fps 30 --script $CityDriver -- after $Output walk-night $Sha
~~~

$TimingDriver and $CityDriver are paths to tools/godot/city_shadow_review.gd and tools/godot/city_integration_review.gd from the Art worktree. Use absolute paths for both drivers when running the untouched Dev baseline. The base and art processes ran separately on the same device after independent QA timing. An alternating-launch experiment compares the workshop caster variants with fixed state.

Technical layout, collision and movement checks pass. Rail, civic and corporate buildings surrounding the landmarks are staged massing. The HQ lobby, future districts and crew-station interactions remain closed for this placement pass. Gate 1 visual approval is separate.
