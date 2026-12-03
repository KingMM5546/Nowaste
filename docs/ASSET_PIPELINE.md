# Blender → Godot asset pipeline

**Pinned tools:** Blender 5.2 LTS for 3D art, Godot 4.7.2 Standard / Forward+. Blender 5.2 LTS: https://www.blender.org/download/lts/ ; Godot recommends glTF 2.0 / .glb: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html

## Asset states, never skip provenance

1. planned — brief and owner; no physical source required.
2. generator_ready — scripted procedural source exists; .blend and .glb are **not claimed**.
3. in_review — actual Blender .blend and GLB have been exported and pushed to Git LFS; their exact scene/scale reviewed.
4. approved — an authored Godot wrapper scene with appropriate collider, observed in-engine images, and creative-director signoff.

Record every asset in assets/asset_manifest.json, including origin/license, generator (if relevant), source, GLB, intended Godot wrapper, bounds and measured triangle count (when available), plus a plan for LOD and quality benchmarking; **never enforce a fixed triangle ceiling**. Reject unknown sources, unapproved third-party IP, missing manifests or unverified visual claims.

## First pilot: RECLAIM-01 recycler

- See docs/ASSET_BRIEFS/RECLAIM_01.md. First model is intentionally a **procedural art base**, not a production-approved hero asset.
- Geometry dimensions approximately 2.55 m wide × 1.85 m deep × 2.6 m tall; grounded at Z=0 in Blender.
- Blender is Z-up; glTF export handles axis conversion to Godot. Confirm which face points to the player's approach **in-engine** before instancing the model.
- Major components have stable object names. Use bevelled mechanical silhouettes, transparent/metallic differentiation, orange hazard framing, and visible recycling rollers.
- Generated files under assets/source/ and assets/models/ are **binary**; commit with Git LFS through GitHub Desktop, never via a plain text editor.

## Create the first asset on Windows

1. Install official Blender 5.2 LTS if it isn't installed; use its actual blender.exe path.
2. From PowerShell with your clone at C:\NoWaste, run:

~~~powershell
& "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python tools\blender\build_reclaim01.py -- --project-root "C:\NoWaste"
~~~

Adjust the Blender executable path if yours differs. The script must print an explicit output summary. It does NOT import or place the model in Godot for you.

3. Verify outputs: assets/source/reclaim_01_terminal.blend and assets/models/reclaim_01_terminal.glb.
4. In GitHub Desktop check that *.blend and *.glb are Git LFS tracked, then commit the two generated files on the art worktree, update asset status to in_review and push.
5. Import the GLB in Godot and create a wrapper scene with collision; **do not remove the original blockout station until the new model matches its size and physical footprint**.
6. Capture real 1080p images and compare day/night.

## Programmatic validation

- python3 tools/asset_audit.py checks manifest structure, safe paths, allowed origins, and files required for each status.
- CI runs a Python syntax check for the Blender generator; that is **not** Blender execution.
- The 3D asset only becomes "in_review" when source/export binaries actually exist in the **remote GitHub checkout**.
- Record triangle counts, origin, forward-facing direction, scale and any errors in the PR.

## Uncapped source detail and scalable runtime quality

- **No per-asset or global maximum triangle count.** Design, skin and detail the highest-quality source first. A previously listed `triangle_budget` of 12,000 for RECLAIM-01 was only a provisional target and is retired.
- The manifest must not contain `triangle_budget`. An optional `triangle_count` records the observed exported geometry without imposing a ceiling. Include true geometry count, material count, memory/VRAM if measurable, and the test hardware in review notes.
- Preserve the original high-detail `.blend` source. Export `.glb` with LOD generation enabled when suitable, and verify LOD geometry and silhouettes in actual Godot. Godot can generate mesh LODs on import for eligible scene meshes; quality settings only influence meshes with LOD data.
- For deforming characters, delicate silhouettes or meshes where automatic decimation breaks details, author separate lower-detail variants and use tested HLOD/visibility rules. High-level textures and materials can require separate optimized variants; reducing mesh triangles does not automatically lower texture memory.
- Use simplified gameplay collision, irrespective of high-fidelity render mesh density; never derive physical colliders from all visual triangles by default.
- Performance acceptance uses **real-world profiling and visual QA**, not polygon-count rejection. Record frame time/FPS, draw calls, rendered primitives, memory, shadows and day/night readability in an integrated scene at all supported settings. Fix measurable bottlenecks and prevent runaway resource usage.
- User-selectable Ultra, High, Balanced, Performance, and Custom graphics settings are specified in `docs/GRAPHICS_SCALING.md` and tracked by issue #16; the menu is **not yet implemented**.
