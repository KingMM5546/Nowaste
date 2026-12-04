# [Art] Issue #89 standalone landmark review

Two original buildings for NoWaste II. Eli’s workshop has a passable crew entrance and furnished locations for the upgrade bench, skills notebook, tool lockers, and rest nook. NoTrash Headquarters has a closed lobby and a skyline crown above two stepped office wings. Refer to the [dimensioned placement proposal](../../ASSET_BRIEFS/ELI_AND_NOTRASH_LANDMARKS.md) for wrapper origins, door orientation, proposed lots and sightlines.

## Native 1920 × 1080 captures

Unedited viewport frames from Godot 4.7.2 Standard on Windows, Forward+ / D3D12, Intel Iris Xe. The review scene supplies its own lighting and floor. The wrappers supply the actual meshes, emissive materials, authored collision, LODs and markers.

| View | Day | Night |
|---|---|---|
| Eli’s entrance and façade | [Day](eli-exterior-day.png) | [Night](eli-exterior-night.png) |
| Four workshop stations | [Day](eli-interior-day.png) | [Night](eli-interior-night.png) |
| NoTrash HQ podium and crown | [Day](notrash-tower-day.png) | [Night](notrash-tower-night.png) |
| Both buildings at authored distance LOD | [Day](paired-skyline-day.png) | [Night](paired-skyline-night.png) |

## Reproduction and observed results

Run from the project root, with Blender 5.2 LTS, Godot 4.7.2 Standard, Git LFS and Python on the path. To reproduce the editable source and exports, use the Blender command below. To review the committed files, start with the asset audit. Open `scenes/qa/landmarks_review.tscn` and run the current scene for interactive camera presets. Keys `1`–`4` select the four shots and `N` switches day/night.

```powershell
blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_landmarks.py
python -m py_compile tools/blender/build_landmarks.py
python tools/asset_audit.py --self-test
python tools/asset_audit.py
./tools/validate.ps1 -GodotExe godot
godot --headless --path . res://scenes/qa/landmarks_review.tscn -- --verify
godot --path . --resolution 1280x720 res://scenes/qa/landmarks_review.tscn -- --capture-dir docs/ASSET_REVIEWS/ISSUE_89_LANDMARKS
```

- Blender 5.2.5 LTS exported two close and two distance GLBs and saved both editable `.blend` masters. Bfont supplies all text. No external textures or models are required.
- Godot imported five manifest assets and the new review scene. Main-scene smoke, blockout routes and graphics settings passed. The standalone scene verified a 2 m clear entrance envelope in both directions, capsule paths to all four furnished stations, threshold/standing support, closed HQ lobby collision, and an unobstructed review-scene line of sight to the HQ crown.
- Both visuals switch to their authored distance meshes before the paired skyline view. Native checks exercised both sides of the hysteresis bands. The bounds and emissive materials matched their intended roles across both variants.

| Imported geometry | Close triangles | Distance triangles | Close / distance material surfaces |
|---|---:|---:|---:|
| Eli’s Operations Hub | 53,992 | 3,876 | 19 / 15 |
| NoTrash Headquarters | 62,144 | 3,936 | 10 / 10 |

The renderer sampled the same paired 1080p daytime camera for 40 uncapped frames per variant, with MSAA 2×. Close and distance measured 21.21 and 18.72 ms mean frame time (47.1 and 53.4 fps), respectively. Visible primitives fell from 46,078 to 8,064 and draw calls from 50 to 46. Reported renderer memory was 326.6 MiB for both, with both variants resident. This is a standalone camera comparison on one GPU. Full street profiling remains part of placement QA.

## Acceptance checklist

- [x] Verify open crew door, threshold, interior station staging, and closed corporate portal in the native review scene.
- [x] Inspect day/night readability of the hub wayfinding, the executive wordmark and both silhouettes.
- [x] Confirm the wrappers use simple authored collision independent of both visual LODs.
- [x] Confirm the editable sources, actual GLBs and recorded provenance are included with the asset batch.
- [ ] Verify the proposed approach, crown sightlines, practical lighting and frame timings on the integrated street in #92.
- [ ] Creative Director assessment of the combined Dev build for Gate 1 and Staging.

**Gate result.** Standalone asset checks passed. The buildings appear only in the separate review scene. In-world placement, independent integrated QA, and the Gate 1 score remain pending. The hub’s four markers reserve future interaction locations and the HQ doors are static.
