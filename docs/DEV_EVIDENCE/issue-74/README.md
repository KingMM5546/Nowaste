# Issue 74 — RECLAIM-01 curb return

## Location and repair

On Dev `f29ad39ea1ca4df5a05bce8f65c215abf77836f1` with PR #76’s facades integrated, I walked off the west sidewalk north of RECLAIM-01, followed the rear gap, then held **D** to return east at z ≈ −24.35 m. The capsule stalled grounded at `(-9.332895, -0.120802, -24.34995)`. Jolt reported contact on `Ground/WestSidewalk` at `(-9.097969, -0.002188, -24.34994)`. Floor rays measured −0.10 m on `Ground/EarthBase` and 0.00 m on the sidewalk. This identifies the reproduced trap. The owner report supplied no recorded position.

The repair adds a concrete ramp centered at z = −24.40 m south of the cabinet. It rises 0.10 m over 0.70 m, is 2.40 m wide at full height, and has 0.85 m flares at both ends for traffic along the rear gap. One convex collider uses the same six vertices as the visible wedge. On implementation commit `57590e0efa67c6d0378ad146f94025b7385135d7`, the same walk reached `(-6.214384, -0.019129, -24.35897)`, descended and climbed again, then closed the loop on the west sidewalk. The entire route used movement keys.

## Windows evidence

Godot 4.7.2 Standard `ed1daf0bf`, Windows D3D12 Forward+, Intel Iris Xe, 1920×1080. The MP4s contain the full fixed-rate 30 FPS Godot Movie Maker recordings, transcoded without cuts. Separate real-time runs verified movement through the production player controller.

| View | Before | After |
| --- | --- | --- |
| Matched view toward the return | [Concrete edge](before-ramp-context.png) | [Flared ramp](after-ramp-context.png) |
| Matched collision overlay | [Vertical collider](before-ramp-context-collision.png) | [Convex ramp collider](after-ramp-context-collision.png) |
| Collision walkthrough | [Capsule stalls](before-collision-walk.mp4) | [Walks out and closes the loop](after-collision-walk.mp4) |

The live path check walked both sidewalks and crossed in both directions. At night, the cabinet stopped the capsule at x = −7.355 on a first contact at x = −7.675. Retreat toward the sidewalk passed. Frame rates varied in the live capture. This was a traversal check on one GPU.

## Reproduce and validate

1. From the west sidewalk, start at x ≈ −6.2 m and z ≈ −31.6 m. Walk west into the gap and head south behind the recycler to z ≈ −24.4 m.
2. Walk east up the return ramp to the sidewalk. Walk west down the same ramp, then east again. Walk north along the sidewalk to close the loop.
3. Use `tools/validate.ps1` with Godot 4.7.2. The existing `tests/blockout_routes.gd` entry now proves all six legs using the real capsule and WASD. Against the unmodified Dev scene, it fails on the south return at `WestSidewalk`. With the ramp, it passes along with fresh import, smoke, recycler fit and intake, day/night, graphics, and all three perimeter containment checks.

[Measured Windows and test output](validation.txt)
