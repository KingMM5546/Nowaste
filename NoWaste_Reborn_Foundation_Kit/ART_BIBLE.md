# NoWaste - Visual & Interaction Art Bible (Provisional)

**Status:** Working direction only. Final style requires creative-director approval from actual Godot renders.

## Intended identity
A handcrafted, semi-stylized first-person town that feels lived in: warm late-afternoon sunlight, dark green planting, muted brass/copper machinery, pale stone and warm brick, lively foliage, small signs of neglect, and convincing cleanup transformation. Whimsy from motion and personality, not haphazard floating decoration.

## Visual hierarchy
1. Traversable world and collectible objects: immediately readable.
2. Beautiful environmental composition: clear sightlines to the recycler and meaningful destinations.
3. Materials/lighting and animated residents: make the town feel alive.
4. UI, effects and Voss messages: remain secondary; never obscure what the player is doing.

## World art rules
- Establish street centerlines, road widths, curb edges, paths and lots before placing furniture.
- Use a consistent scale in meters; document dimensions of doors, sidewalks and player capsule.
- Sidewalk and crossing geometry must not overlap at identical heights. Roads connect without curb barricades.
- Every tree, lamp, bench, planter and sign must be grounded, intentionally placed and appropriately collidable. No unreachable trash spawn spots.
- Respect path clearances for the player, NPCs, and future upgrades. Validate travel routes in-engine.
- Deliberately dress the world with repeatable kits; vary color, condition, plants and proportions to avoid obvious duplication.
- No decorative floating props, sky primitives, or placeholder geometry in release candidates.

## Character & hand rules
- First-person hands are a hero asset, not an afterthought. Rig and animate idle, reach, grasp, carry, deposit, equip and use.
- The picked-up object's visual attaches to the palm/hand attachment socket at the grasp frame; its orientation remains stable as the hand moves.
- Define a consistent pickup timing: anticipation -> contact -> attachment -> carry -> release -> recover.
- Residents have idle, walk, turn, drop-litter and reaction states, with transitions that don't snap visibly.

## Lighting & atmosphere
- Begin with one tested daylight look and one tested after-dark look; validate 1080p image readability.
- Use the Godot Forward+ renderer as the baseline, with modest particles and measured performance.
- Wind and leaf motion are welcome where they make sense; atmospheric effects must be anchored to a source.
- Ambient audio and reactive cleanup feedback matter as much as specular highlights.

## HUD guidance
- Minimal always-on essentials: time, collection capacity, cash, a compact pollution direction indicator.
- Contextual interact prompt near the lower edge; objective in a notebook or peripheral panel.
- Conrad Voss appears in a small bottom-right communicator only when relevant.
- No persistent center-screen paragraphs, oversized stacked notifications, or duplicated tutorial instructions.

## Asset pipeline
- Concept exploration (image generation) -> approve front/side/scale reference -> model and UV in Blender -> rig/animate where needed -> export GLB -> import to Godot -> collision/navigation -> test in a real scene.
- A concept image or generated cinematic is NOT evidence that a playable 3D asset exists.
- Track source, license, import settings and scale for each external asset.

## Visual sign-off
Capture real Godot screenshots at eye level from: spawn, street corner, recycling station, shaded sidewalk, and night. Show a 15-second unedited hand pickup clip. All required views must pass visual review before expanding the map.
