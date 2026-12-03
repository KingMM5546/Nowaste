# RECLAIM-01 · Industrial recycling terminal

**Assignment:** Original Blender/GLB pilot for Direction C, source delivered by PR #15. Agents may integrate into the Dev street after technical CI/QA. The Creative Director approves its in-world appearance as part of the full Dev build Gate 1 review **before Staging**, not before every Dev model placement.

## Narrative design purpose
The first real piece of machinery should explain why the player bothers to collect trash. Make it visibly mechanical, slightly over-engineered, and absurdly corporate; the city needs this system, but NoTrash wants to own it.

## Intended form
- Footprint ~2.55 W × 1.85 D × 2.60 H meters at Blender origin Z=0 (reconfirm via dimensions).
- Body: oxidized teal service housing with petroleum-blue chassis and graphite industrial rollers.
- Front: oversized orange intake frame, exposed rollers, simple interaction panel, amber indicator lights.
- Narrative details: tasteful RECLAIM-01 lettering, serial plate, hazard stripes, bolts, exhaust vents, mechanical braces, legs, service seams.
- At eye height, the intake is the focal point. No unreadable tiny body copy. No flying gizmos.
- Mesh normals clean; consistent material response; purposeful bevels; practical shade and contrast.

## Interaction provisions (NOT gameplay yet)
- Anchor intake to a stable pivot. Preserve clearance around the player-facing opening.
- Future deposit animations use a clear intake threshold and visible roller axis.
- Collision should be a simple separate static volume roughly matching chassis, not triangle mesh collisions against every bolt.
- Keep sidewalk route at x≈-6.2 m unobstructed. Site model near the current station without increasing the tested obstruction envelope.

## Acceptance

- Source .blend AND exported .glb are in GitHub LFS, with original provenance and manifest status updated.
- Blender automation runs locally without exceptions, reports bounds and triangle counts.
- Godot import does not yield missing materials or resources; wrapper scene references GLB and includes separate collision.
- Real eye-level screenshots from 2m, 6m, night, and rear/side inspection show credible silhouettes.
- Art direction C used consistently. Validate actual in-street appearance via [Dev]/[QA]; Creative Director judges full Dev street Gate 1 visuals before Staging promotion.
- No claim that script-alone output is a reviewed, finished art asset.
