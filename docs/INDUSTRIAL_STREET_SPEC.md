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
- Recycler: RECLAIM-01 sits at the existing cabinet center x=-8.35,z=-29. Its +Z intake turns toward +X and the west sidewalk. The street instance fits the original 1.35 × 2.70 × 2.45 m cabinet box (world X/Y/Z) with a visual-only scale of 0.96 × 1.00 × 0.72 (asset local X/Y/Z). The street cabinet box remains the active collider. The approach and walking lane at x≈-6.2 stay clear.
- Furniture/trunks/lamps are nearer x≈±8.15, leaving walking corridors near x≈±6.2.
- Gate wings at z≈±43.6 extend the existing road gates across both sidewalk ends and connect to the rear yard walls at x≈±21.7. Brass strips mark pedestrian ends and the walls behind the service alleys. The wings sit beyond the walking-lane test segment, and the yard walls sit behind the storefronts.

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
- Blockout routes: tests/blockout_routes.gd raycasts the two sidewalks, crossing and recycler approach, confirms solid props, and verifies night lighting. It holds movement keys on the actual player to test the north sidewalk, south sidewalk and east service-alley escapes. Each check requires barrier contact, travel into the expected stopping range, and grounded footing.
- Neither automated test establishes beauty, collision-free player motion over **all** surfaces, stable framerate or overall game quality.

## Scope control
Before adding a real hand rig or litter interaction, owner reviews this blockout, requests geometry corrections, and approves a composition and finished model benchmark.
