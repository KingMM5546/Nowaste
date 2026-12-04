# [Art] First collectible litter pack

Art delivery for [Issue #91](https://github.com/KingMM5546/Nowaste/issues/91). The six originals are staged for the Dev prototype. The pack can be reviewed independently in the current street lighting. The review harness instantiates the assets at runtime and makes no edits to the street, player, or recycler scenes.

## Source and handoff

For each ID below, the editable master is `assets/source/litter/litter_<id>.blend`, the runtime export is `assets/models/litter/litter_<id>.glb`, and the wrapper is `scenes/props/litter/litter_<id>.tscn`. The editable Blender masters retain individual parts, UVs, editable materials, packed print images, and sheet finishing modifiers. The GLB applies those modifiers and batches the parts into one mesh per asset. The models, lettering, packaging marks, and texture art are original NoWaste contributions under the project's own terms. They use zero external models, brands, texture dependencies, or stock imagery. Source and export binaries are Git LFS files.

Godot transforms use meters, +Y up and +Z toward the intended presentation side. The origin is on the resting plane. On the can and bottle the lid/cap is toward +X. The `PickupAnchor` and `GripAnchor` share a local, right-handed transform at the illustrated contact. Gameplay can aim toward the former and align the latter to a hand socket to attach the item. Query layer 2 (`0b10`) for the `PickupCollider`, or include world layer 1 (`0b01`) in the same query to test line of sight. The static collider is a targeting proxy. Movement and rigid-body behavior belong to the gameplay integration.

The `center_of_mass_m` metadata is a placement assumption in Godot-local `(x, y, z)` meters, biased toward the bottle body, the scrap flange, or the lower fill of the bag as applicable. Values are geometric authoring estimates. Gameplay mass, score, and reach belong to the first-shift design.

| ID | Material and silhouette | W × D × H (cm) | Collider / intended contact | Assumed center of mass (m) | Export triangles / Godot surfaces |
| --- | --- | --- | --- | --- | ---: |
| `crushed_can` | Crushed red printed aluminum, exposed rolled rims and open pull tab | 13.1 × 7.4 × 6.4 | Horizontal cylinder / dented shoulder | `(0, .028, 0)` | 11,472 / 3 |
| `plastic_bottle` | Pale blue PET, dark sleeve, ribbed heel and cobalt cap | 23.1 × 7.8 × 6.6 | Horizontal capsule / indented body | `(-.021, .029, .002)` | 14,464 / 3 |
| `cardboard` | Matte kraft carton panel with a fold, stencil, and exposed flutes | 27.7 × 18.6 × 3.3 | Thin box / front half of the panel | `(-.008, .010, 0)` | 10,292 / 3 |
| `food_wrapper` | Purple and gold wrinkled film with serrated seals and turned-back foil | 17.8 × 11.6 × 3.0 | Thin box / sealed end | `(0, .010, -.006)` | 39,696 / 2 |
| `scrap_metal` | Bent galvanized bracket with holes, rusted edges, and return flange | 20.7 × 12.1 × 6.9 | Two boxes / flat gripping edge | `(-.005, .018, -.017)` | 8,918 / 2 |
| `refuse_bag` | Filled slate polyethylene with stretched creases, knot, and ties | 37.7 × 29.8 × 34.0 | Tapered convex hull / knot | `(-.006, .116, -.004)` | 29,392 / 2 |

## In-engine review

The 1920 × 1080 PNGs are unedited Godot 4.7.2 Windows Forward+ viewport captures using the street's own sidewalk, sun and night practicals. Left to right in all views are can, bottle, cardboard, wrapper, scrap, and bag.

| View | Day | Night |
| --- | --- | --- |
| 1.68 m eye height with the player camera's 77° FOV | [Day eye](day-eye.png) | [Night eye](night-eye.png) |
| Closer inspection of materials, creases and grounding | [Day detail](day-detail.png) | [Night detail](night-detail.png) |

- All six silhouettes and material families are distinguishable in the matched views. Small label text is a close-view detail. The night review covers a lit sidewalk. The night preset uses shadowless practicals, so verify ground contact using the daylight view and geometry checks.
- Each visible mesh rests at local Y = 0. At each item's test position, the clear approach ray from 1.68 m above the pavement and 1.22 m forward hits both the render geometry and the expected collision proxy. Actual eye-to-anchor distance ranged from 1.85 to 2.06 m. The nearest rendered surface on the ray fell within 4–12 mm of the marker, and all collider hits fell within 17 mm. A temporary solid world obstacle occluded all six on a combined mask. The world-only mask hit the sidewalk.
- Godot import generates mesh LODs and keeps the artwork embedded as Basis Universal textures. On an isolated pack with the same camera and a mesh LOD threshold change from 0.01 to 12, the visible pass drew 114,234 → 5,834 primitives in 15 draws at both settings. The actual transition distances vary with projected size and graphics settings.
- One 1080p eye-height sample of the street and six assets used 4× MSAA and LOD threshold 1 on a Core i5-1235U with Intel Iris Xe (D3D12). Across 30 frames, day averaged 39.8 FPS (3.00 ms CPU render, 23.51 ms GPU render) and night averaged 45.1 FPS (1.09 ms CPU render, 20.28 ms GPU render). Both recorded 47 visible draws, 48,262 visible primitives, and 435.1 MiB reported render allocation. These are whole-view measurements on one system. Spawn density, gameplay frame time and per-asset scaling remain integration checks.

## Reproduce

Run at the repository root with `blender` set to Blender 5.2 LTS and `godot` set to the Godot 4.7.2 Standard console executable. The generator rebuilds all six masters and exports. `-- --asset litter_crushed_can` rebuilds just one.

```powershell
blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_first_litter_pack.py
python tools/asset_audit.py --self-test
python tools/asset_audit.py
git lfs fsck
./tools/validate.ps1 -GodotExe godot
godot --headless --path . --script res://tools/godot/first_litter_review.gd
godot --path . --resolution 960x540 --script res://tests/prototype_jump.gd
$output = (Resolve-Path docs/ASSET_REVIEWS/FIRST_LITTER_PACK).Path
godot --path . --resolution 1920x1080 --position 0,0 --script res://tools/godot/first_litter_review.gd -- capture $output
```

## Acceptance checklist

- [x] Six original editable masters, real GLB exports, import settings, and passive Godot wrappers.
- [x] 1080p day/night review at matched player-eye and detail views, measured scale, targeting shapes, grip positions, and occlusion.
- [x] Observed imported LOD and logged hardware measurements.
- [x] Confirm the shared street, project settings, and collection code are outside the diff.
- [ ] Append the six original-source entries to `assets/asset_manifest.json` after landmark issue [#89](https://github.com/KingMM5546/Nowaste/issues/89) merges, then rerun audit and exact-head checks.

The isolated art and runtime checks pass. Issue acceptance stays pending on the serial manifest integration. Gate 1 appearance and Gate 2 collection feel remain Creative Director milestone decisions.
