# Block 01 — Shift Zero · Industrial Street Prototype

**Status:** Stage 1 IN-ENGINE ARCHITECTURAL BLOCKOUT. Not a playable game, and not yet a visual-quality-approved scene.

## Why this scene exists
Prove a coherent authored street at player height before creating more models or gameplay systems. Direction C is locked: Industrial Satire. Rectangular geometry, shared material swatches, limited signs and practical lights are **review scaffolding**, not final art.

## Coordinates (Godot metres)
- Street axis: Z; player initially faces -Z.
- Road: x ∈ [-4.5, 4.5], z ∈ [-44, 44], flush top at y≈0.
- West sidewalk: x ∈ [-9.1,-4.5]; east sidewalk x ∈ [4.5,9.1]. Both flush to road for a seamless crossing.
- Crosswalk center: z=0, length≈3.5 m along Z.
- Buildings are set back behind |x|≈9.8, with three fixed storefront footprints on each side.
- Spawn: x=-6.2,z=+36, facing downhill along -Z.
- Recycler: west rear-edge furniture/station zone near x=-8.55,z=-28. Far enough off the route to preserve clearance.
- Furniture/trunks/lamps are nearer x≈±8.15, leaving walking corridors near x≈±6.2.
- Gate endpoints z≈±44 stop walking into unfinished space. Gates are deliberate boundaries, not road obstructions within the navigable test segment.

## Instructions for review
- Import the project root in Godot **4.7.2 Standard** and press F5.
- WASD: walk; Shift: move faster; mouse: look; Esc: release cursor; click: recapture.
- N: toggle review-only day/night lighting. R: reset to spawn. F12: save an unedited actual game-viewport PNG to the Godot user://qa directory, with its full path printed in Godot Output.
- This is NOT a collection prototype: no hand pickup, recycling, economy, residents, audio or workweek yet.
- The industrial 3D geometry is authored in scenes/blocks/industrial_street.tscn, visible in the Godot 3D editor.
- Use Debug > Visible Collision Shapes to inspect collision coverage.
- If the scene looks uniformly grey, check the project is using Forward+ and the correct material resources are loaded.

## Gate 1 review shots
1. From spawn looking down the west walkway at the recycler.
2. On the central crosswalk looking both ways; confirm walkable road→sidewalk transitions.
3. From the recycler looking across the road.
4. Along the east walkway verifying benches and lamps are rear-edge only.
5. Repeat 1 and 3 in night mode; record readability, lighting and silhouettes.

Capture genuine in-engine footage at 1920×1080; do not use AI-rendered artwork as acceptance evidence. See docs/QA_CAPTURE.md.

## Automated checks
- Existing foundation smoke: tests/smoke.gd.
- Blockout routes: tests/blockout_routes.gd performs physics raycasts at head/body height along west, east and crosswalk routes, confirms a set of solid props, and verifies light mode switching.
- Neither automated test establishes beauty, collision-free player motion over **all** surfaces, stable framerate or overall game quality.

## Scope control
Before adding a real hand rig or litter interaction, owner reviews this blockout, requests geometry corrections, and approves a composition and finished model benchmark.
