# NoWaste — Uncapped art and player graphics quality

**Status:** Runtime graphics settings are in review for issue #16. See the [Windows validation and remaining acceptance checks](QA_EVIDENCE/issue-16/README.md).

## Creative direction and asset contract

Author the richest, clearest original high-fidelity source model that achieves the approved art direction. **There is no fixed polygon or triangle ceiling per asset or for the project.** The former RECLAIM-01 12,000-triangle target is retired as a production gate. Large geometry counts are not automatically better: model time, memory, skinning and draw calls still matter. Keep the source `.blend` and importable `.glb` under version control/LFS.

In asset reviews, record triangle counts, dimensions, material and draw-call counts (where measured), source provenance, actual import, and visual evidence. The manifest may include `triangle_count` as informational metadata; do not use `triangle_budget` or reject an asset solely for its polygon count. Accept/reject based on aesthetics, navigability, asset integrity, LOD correctness, and observed performance.

## How the graphics scaling works

- **Mesh LOD:** Godot can generate simplified LODs when importing eligible 3D scene meshes from glTF. A viewport's `mesh_lod_threshold` can favor those versions based on camera distance. A mesh without LOD variants will not respond to this knob.
- **Manual HLOD / visibility ranges:** Use where authored proxy meshes or scene groups should replace expensive geometry at range, especially for architecture, clutter, foliage and complex scene hierarchies. Independently test transition distances.
- **Characters and delicate meshes:** Examine skinned/deforming meshes, hair, hands and transparency for automatic LOD corruption. Use authored alternatives when necessary to retain silhouettes and animation quality.
- **3D resolution scaling:** `get_tree().root.scaling_3d_scale` adjusts only the 3D rendering resolution; preserve crisp 2D HUD. Lower resolution helps when GPU fill-rate is the bottleneck, not necessarily when draw calls, CPU or physics dominate.
- **Shadows, lights, effects and visibility:** Expose tested, real runtime controls, not labels that silently do nothing. Keep lamps, recycler affordances, collectible outlines and collision gameplay consistent across presets.
- **Textures:** Mesh LOD is not a texture-quality toggle. Use mipmapping, appropriate compression, and validated smaller texture variants/streaming if players need lower VRAM usage; do not promise unimplemented VRAM savings.

Official Godot references:
- Mesh LOD via [Viewport.mesh_lod_threshold](https://docs.godotengine.org/en/stable/classes/class_viewport.html).
- [3D resolution scaling](https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html).
- [Visibility ranges/HLOD](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html).

## Settings > Graphics

Open Settings from the upper-right button or press F10. The game pauses while Graphics is open. Changes apply immediately and save to `user://graphics.cfg`. Editing an individual option moves the preset to Custom. Restore Defaults reapplies and saves High.

| Preset | Mesh LOD threshold | 3D render scale | Sun shadow atlas | 3D anti-aliasing |
| --- | ---: | ---: | ---: | --- |
| Ultra | 0.25 | 100% | 8192 | 4× MSAA |
| High (default) | 1.00 | 100% | 4096 | 2× MSAA |
| Balanced | 2.00 | 85% | 2048 | Off |
| Performance | 4.00 | 67% | 1024 | Off |
| Custom | Player-defined | Player-defined | Player-defined | Player-defined |

The renderer scales the 3D buffer while the interface renders at the output resolution. Mesh detail applies to models with LOD data. The street blockout uses fixed-detail meshes, and the standalone `scenes/qa/graphics_preview.tscn` supplies known LODs for comparison. Sun shadow resolution and MSAA controls are exposed on Forward+. View distance and texture quality remain future work when the corresponding assets and ranges are available.

## Implementation and QA (issue #16)

1. Implement a reusable graphics settings service, an accessible Settings > Graphics menu, persist values in `user://` using `ConfigFile`, and gracefully handle unsupported settings and corrupt files.
2. Start with the root `Viewport.mesh_lod_threshold` and `Viewport.scaling_3d_scale` controls. Verify on Godot 4.7.2 Standard Forward+ that the preset changes affect supported geometry and pixels *at runtime*.
3. Test high-detail machines, buildings and characters for LOD transitions, silhouette integrity and absence of popping. Confirm physics collision and gameplay logic do not change with graphical quality.
4. Profile one reproducible integrated street route in day and night lighting on realistic high/mid/low hardware. Record FPS, CPU/GPU frame time where measurable, primitives, VRAM/memory, shadow cost and settings values. Aim for 1080p/60 FPS on target hardware without claiming it as universal.
5. Ship screenshots of every preset and an independent QA report. Do not call the menu complete merely because this document exists.

## Scope and sequencing

Retiring hard caps is a production policy change. Use real hardware measurements to judge runtime asset cost. Issue #16 proceeds independently of Gate 1 perimeter repair #13, Art PR #15, and recycler placement #7. Keep stage/prod releases under human approval.
