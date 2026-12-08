# [Art] First Street with physical recycling

Before Dev 62dfb3c3bf35af0b0865218cf6159eb16751e84c. After synchronized Art 18a780fa056df6fd2fee108c28f12d16131fb4f2. Both are Windows Godot 4.7.2 Standard, Vulkan Forward+ on Intel Iris Xe. Same production HUD, gloves, physical processing and return, cameras and 1920 × 1080 High viewport.

| Camera | Day before | Day after | Night before | Night after |
| --- | --- | --- | --- | --- |
| Spawn | [before](before-day-spawn.png) | [after](after-day-spawn.png) | [before](before-night-spawn.png) | [after](after-night-spawn.png) |
| Crossing | [before](before-day-crossing.png) | [after](after-day-crossing.png) | [before](before-night-crossing.png) | [after](after-night-crossing.png) |
| Receiving yard | [before](before-day-receiving-yard.png) | [after](after-day-receiving-yard.png) | [before](before-night-receiving-yard.png) | [after](after-night-receiving-yard.png) |
| Press and return | [before](before-day-recycler-6m.png) | [after](after-day-recycler-6m.png) | [before](before-night-recycler-6m.png) | [after](after-night-recycler-6m.png) |
| Operations Hub workshop | [before](before-day-crew-interior.png) | [after](after-day-crew-interior.png) | [before](before-night-crew-interior.png) | [after](after-night-crew-interior.png) |

## Frame time

Both runs use High at 100% or Performance at 67% internal render scale and 1080p output. Each value is from the median-FPS window of three uncapped 1.5-second samples. The CSV includes all 16 matching pairs, visible/shadow primitives and draws. These are two sequential runs on a shared Windows machine.

| Preset | Phase | Pose | FPS | CPU ms | GPU ms | p95 wall ms | Visible draws | Shadow draws |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| High | day | spawn | 39.85 → 36.78 | 2.68 → 3.39 | 22.83 → 25.76 | 33.29 → 28.09 | 383 → 482 | 208 → 304 |
| High | day | recycler-6m | 51.49 → 4.33 | 2.36 → 2.54 | 17.51 → 223.9 | 29.87 → 373.55 | 190 → 212 | 483 → 571 |
| High | night | recycler-2m | 56.97 → 41.06 | 1.44 → 1.72 | 15.81 → 22.93 | 23.13 → 26.36 | 163 → 185 | 0 → 0 |
| Performance | day | recycler-6m | 133.44 → 76.72 | 1.73 → 2.75 | 5.77 → 9.88 | 12.31 → 15.95 | 190 → 212 | 484 → 572 |
| Performance | night | recycler-2m | 110.44 → 90.62 | 1.3 → 1.3 | 7.32 → 9.52 | 13.95 → 13.51 | 163 → 185 | 0 → 0 |

[Full timing CSV](frame-times.csv) · [Before sample windows](before-timings.log) · [After sample windows](after-timings.log)

## Native acceptance

- [x] Fresh import, production smoke, graphics and blockout tests.
- [x] Both 2.04 m sidewalk corridors, new solid contacts, four Operations Hub stations, original curb, crossing, jump and repaired perimeter.
- [x] Native physical intake, press output, return, wallet and reset in daylight and at night. Native upgrade and notebook UI still pass.
- [x] Existing day/night triggers and landmarks, three isolated rig imports, and 1080p before-and-after views.

The upstream manifest's three collection pieces and nine scene/audio records were preserved alongside 13 new Shift Zero entries. No gameplay or expansion changes are added by this Art PR.

[Observed engine markers](native-checks.log) · [Source, original D3D12 captures, and commands](../README.md)

## Daylight repeat and LOD

The first High pass at 6 m had two slow windows of 273.73 and 223.90 ms GPU and a third of 29.07 ms. The raw results remain in the first matrix. A separate run warmed the same poses, reversed build order (Art then Dev), and captured three longer 2.5-second windows in the same Vulkan setup. The extreme stall did not recur. Its cause remains unisolated.

| Preset | Day view | FPS before → after | GPU ms before → after |
| --- | --- | ---: | ---: |
| High | Spawn | 53.40 → 44.18 | 16.60 → 21.44 |
| High | Recycler at 6 m | 60.33 → 32.55 | 13.60 → 29.06 |
| Performance | Recycler at 6 m | 76.73 → 112.86 | 6.10 → 6.03 |

High daylight has a measurable cost on this Iris Xe device. The repeat High recycler view increased shadow draws from 483 to 571 and shadow primitives from 110,551 to 374,301. The older D3D12 comparison had a smaller High cost. These are measurements of the whole art pass and one adapter. Issue #100 remains open. [Dev repeat windows](before-repeat.log) · [Art repeat windows](after-repeat.log)

With the same High render scale and both scenes at 1920 × 1080, changing only the mesh LOD threshold from 1 to 4 reduced visible primitives at spawn from 333,795 to 230,066, at the crossing from 154,226 to 100,226, and at the recycler from 97,122 to 78,778. Draw counts stayed at 482, 152 and 212 respectively. [Native LOD telemetry](lod.log)

For these integrated runs use the parent report's Windows render arguments with the driver set to vulkan. Run the repeat and LOD probes from local .gd copies so they stay out of gameplay. The repeat takes before|after, an output directory, and the exact revision after the -- separator. The LOD probe takes no user arguments. [Repeat driver](shift_zero_timing_repeat.gd.txt) · [LOD probe](shift_zero_lod_probe.gd.txt)

## Crossing plaque QA fix

Independent QA observed the NoTrash Claims Annex letters obscured at player height. The same rail clipped the Second Shift Co-operative plaque. The rail projects 0.43 m in Blender; each plaque assembly now sits 0.163 m farther forward on its face. The storefronts, rail geometry, lamps, and original floor-level collision keep their positions.

These matched 1080p frames use the same production camera and Vulkan renderer. Clipped frames are from the integrated Art measurement SHA listed above. Corrected frames are from 6f943de47daf01d098afb32a408d07fdade70f8f.

| Sign | Day clipped | Day fixed | Night clipped | Night fixed |
| --- | --- | --- | --- | --- |
| NoTrash Claims Annex | [clipped](crossing-signs/clipped-day-annex-and-crossing.png) | [fixed](crossing-signs/fixed-day-annex-and-crossing.png) | [clipped](crossing-signs/clipped-night-annex-and-crossing.png) | [fixed](crossing-signs/fixed-night-annex-and-crossing.png) |
| Second Shift Co-operative | [clipped](crossing-signs/clipped-day-second-shift.png) | [fixed](crossing-signs/fixed-day-second-shift.png) | [clipped](crossing-signs/clipped-night-second-shift.png) | [fixed](crossing-signs/fixed-night-second-shift.png) |

[Native validation on the crossing correction](crossing-signs/native-checks.log)
