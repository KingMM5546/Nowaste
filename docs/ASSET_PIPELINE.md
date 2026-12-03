# Blender → Godot asset pipeline

**Pinned tools:** Blender 5.2 LTS for 3D art, Godot 4.7.2 Standard / Forward+. Blender 5.2 LTS: https://www.blender.org/download/lts/ ; Godot recommends glTF 2.0 / .glb: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html

## Asset states, never skip provenance

1. planned — brief and owner; no physical source required.
2. generator_ready — scripted procedural source exists; .blend and .glb are **not claimed**.
3. in_review — actual Blender .blend and GLB have been exported and pushed to Git LFS; their exact scene/scale reviewed.
4. approved — an authored Godot wrapper scene with appropriate collider, observed in-engine images, and creative-director signoff.

Record every asset in assets/asset_manifest.json, including origin/license, generator (if relevant), source, GLB, intended Godot wrapper, bounds and triangle target. Reject unknown sources, unapproved third-party IP, missing manifests or unverified visual claims.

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
