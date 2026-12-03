# NoWaste — Art Bible
## Approved direction: C · INDUSTRIAL SATIRE

**Creative-director decision:** APPROVED December 3, 2026. This locks the high-level visual identity, **not** the final quality of any individual in-engine asset. Current phase: 3D world blockout and lighting prototype; gameplay is not yet authorized.

### Visual thesis
A striking, slightly absurd city run by a ruthless waste corporation. Beneath hard metal and arrogant corporate branding is an ordinary, appealing neighborhood worth saving. The satire comes from contrast: warm human activity versus immaculate executive profits and oppressive logistics. Dramatic, original and readable; not a generic gloomy dystopia.

### Palette and material targets
| Role | sRGB hex | Treatment |
| --- | --- | --- |
| Deep petroleum blue | #17343D | Architectural shadows and machinery |
| Oxidized teal | #287785 | Industrial cladding, recycling infrastructure |
| Hazard orange | #E87939 | Controlled high-visibility accents; not everywhere |
| Brass / amber | #E9AF59 | Night lamps and processing feedback |
| Weathered concrete | #8E9998 | Footpaths and structural relief |
| Asphalt / graphite | #263039 | Roads, framing and corporate surfaces |
| Autumn foliage | #BC7945 | Rare warmth and texture contrast |
| Cool storm sky | #567585 | Day and atmospheric depth |

Colors are targets, not texture maps. Weathering must be concentrated at joints, drains and hand-contact surfaces rather than applied as uniform noise. Emissive accents must remain legible by day.

### Composition and hierarchy
1. The route and ground plane are immediately understood from player height; nobody should mistake a sidewalk for a blocked road.
2. Recycler, crossings and purposeful destinations are visible through framing, contrast, and physically grounded lighting.
3. Buildings vary in silhouette but share a disciplined module, real door heights and intentional entries.
4. NPCs and collectible litter must eventually have readable silhouettes against the environment.
5. Voss is a small bottom-right communicator, never a wall of text at the crosshair.

### First authored environment · Block 01 / "Shift Zero"
- One approximately 88 m long industrial high street, 9 m road, sidewalks approximately 4.5 m wide.
- Six framed factory storefront shells on fixed lots; no random placement.
- A west-side recycling station; an unobstructed route from player spawn to station.
- Two-sided sidewalk travel and one flush, navigable pedestrian crossing in the middle.
- Lamps, trees and benches placed only in a rear-edge furniture zone (far from primary walking lines).
- A strong industrial gateway at either end; gates openly signal the blockout boundary.
- First-person eye height approximately 1.68 m; character capsule approximate radius 0.32 m, height 1.76 m.
- One tested warm overcast sunset and one moody, lamp-lit blue night preset, switchable for review.

### Geometry and collision rules
- Author a road, two non-overlapping sidewalks, a clear crossing, and setback lots before props.
- Main sidewalk route follows x≈±6.15 m, street axis follows z. Crossing follows z≈0 m.
- Critical walking routes maintain >2 m practical clear width; all essential locations are ground-accessible.
- Every solid bench, trunk, lamp, gate, machine, facade and planter must have a simplified StaticBody3D shape.
- No physics collider on painted road marks, decorative facade trim or elevated foliage.
- Avoid coplanar surfaces, floating adornments, signs across travel lanes, and primitives masquerading as final production models.
- Real asset work follows: blockout → visual review → model/UV in Blender → consistent .glb scale → Godot import → collision/nav test → unedited capture.

### Character and first-person art (later Gate 2)
Hands are a hero asset. Rig, contact timing and object sockets must be approved before full collection implementation. A carried item attaches on its grasp frame to a dedicated hand bone/attachment point; no trailing or independently orbiting pickup visuals.
NPCs eventually need idle, walking, turning, littering and reaction animations, with clear eye focus.

### Lighting, audio and atmosphere
Moody ≠ dark: foreground affordances and distant destinations must remain visible. Use a warm orange sun over steel blue, with practical lamps and a darkening horizon. Do not add unsupported flying props or atmospheric specks. Future audio should communicate machinery, wind, pedestrian life and the brief corporate pager.

### Required evidence
Real Godot 4.7.2 captures from spawn, street crossing, recycling station, left and right pavements, and the night preset; a collision route test; and an actual observed framerate. Promotional concept images do not count.

**Approval gates:** Gate 0 CI and local import first; Gate 1 architectural world and visuals approved by the owner; Gate 2 pickup and hand rig after Gate 1. No district expansions until those gates pass.

### Master-detail-first art policy
The Creative Director has retired numeric polygon/triangle ceilings. Model high-quality original machines, characters, hands, storefronts and environmental props first; preserve detailed editable masters. Lower runtime settings will select tested LOD meshes, visibility, materials and rendering quality instead of forcing all source assets to be low-poly. A detailed close-up must not lose its intended silhouette merely to satisfy a legacy triangle target. Keep physics colliders simple and profile integrated performance on real hardware. See `docs/GRAPHICS_SCALING.md`.
