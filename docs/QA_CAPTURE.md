# Real in-engine visual evidence — NoWaste

**Scope:** Real Godot 4.7.2 Windows renderer, never AI concept art. This process is separate from static/CI validation.

## New controls on the prototype branch
- F12 — capture the actual current Godot viewport as a PNG.
- N — toggle day/night environment; R — return to spawn; WASD/Shift/mouse for navigation.
- Shots save under Godot's user://qa/ folder. After saving, the debug Output logs the actual absolute path. This folder is **not part of Git** until you explicitly attach the captured images to a PR or issue.

## Standard shot list
- D1: initial spawn, sunset lighting, look down the intended walking route.
- D2: center crossing, verify road and sidewalk meet without overlapping pavement.
- D3: about 2m from the recycling station; review affordance and working height.
- D4: east pavement showing tree, bench, lamp and storefront relation.
- N1: night from spawn, night visibility and destination lights.
- N2: night at the recycler, inspection of signal lights and shadowing.

Capture at 1920 × 1080 if possible using the real game window. Exporting a concept image is not a substitute. Capture a separate 15-second unedited walking clip and report measured FPS using the Godot debugger/monitor.

## Quality review rubric (0–10, actual in-engine)
- Coherent street anatomy (sidewalks/crossings/lots).
- Composition and intentional placement.
- Art style identity, materials and architectural richness.
- Day/night readability and dramatic mood.
- Scale of the first-person viewpoint.
- Colliders and navigation for all primary routes.

**Blocking defects:** z-fighting, floating props, sidewalks cutting through the road, player passing through prominent solids, inaccessible station, malformed signs, stutter/major loading errors.

Attach both evidence and a specific defect list to the PR; 8/10 is required for Gate 1 approval, not merely a green test pipeline.
