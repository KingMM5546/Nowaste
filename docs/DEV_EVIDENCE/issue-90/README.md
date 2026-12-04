# Issue 90 — curb traversal and landing

The movement code tested for this footage is `0e7af4b0b3a25b3f9c3ec6f214b0cce7cb4e21ae`, based on Dev `f382486435cede8f147d1b5314ff3dcaa559b5b6`.

## Behavior

- The player keeps the 5.0 m/s walk, 7.2 m/s sprint, and existing 4.8 m/s jump launch. The capsule can follow static walkable treads with rises and drops up to 0.25 m. At a proposed rise, probes check the tread and sweep the whole capsule upward and forward. The physics controller still supplies horizontal travel.
- The reusable ground probes operate on an upright Y-up character body. They use its collision mask and floor angle. A downward sweep may follow a rounded tread edge when the same solid has a walkable top at the contact. These assumptions give a future NPC controller a starting point for grounded movement. Moving platforms and NPC pathfinding are outside this change.
- Grounded step height is eased visually. A harder landing drives a camera-only, critically damped dip capped at 2.4 cm. It returns to the authored eye height and clears with pause and reset. The controller exposes `landing_motion_scale` for reduced-motion configurations.

## Windows evidence

[Uncut day/night gameplay at 1920×1080](day-night-locomotion.mp4) · [Observed telemetry and test output](validation.txt)

Recorded on Windows Godot 4.7.2 Standard `ed1daf0bf`, D3D12 Forward+, Intel Iris Xe. The clip adds a temporary 25 cm test fixture to the loaded street. It shows two walking directions and a regular jump per lighting state. It was recorded at a fixed 30 FPS and transcoded without cuts. The separate real-time run rendered the same route at 45–60 FPS in the observed samples.

All four native curb passes had zero unsupported physics ticks. The live jumps measured a 0.628 m apex and a 1.83–1.84 cm camera dip. The camera returned to the same eye height. The existing jump suite measured 31 ticks to landing in both lighting states.

## Reproduce and verify

To replay the capture, copy the [evidence driver](windows-driver.gd.txt) to a local `.gd` file and set `$nativeEvidenceDriver` to its path.

~~~powershell
./tools/validate.ps1 -GodotExe $godot
& $godot --path . --resolution 1920x1080 --script res://tests/prototype_jump.gd
& $godot --path . --resolution 1920x1080 --script $nativeEvidenceDriver
~~~

The fresh import and headless route suite cover 10, 20, and 25 cm curbs, a 52° approach measured from the curb normal, night sprinting, uneven treads, low headroom, 28 and 42 cm blocked rises, and a gravity-driven 65 cm drop. The same suite verifies the rear recycler ramp using WASD in both lighting states, repeatable landing recovery, pause, reset and zero landing motion. The separate native jump suite checks the movement arc, menu focus, input capture, and all three perimeter blockers under sprint-jumps.

## Independent QA checklist

- Walk over walkable short curbs with WASD, try the rear recycler ramp in both directions, and confirm tall walls stay solid.
- Repeat day and night jumps, including a repeated Space press in midair and after opening and closing the Graphics menu.
- Check the landing dip at a comfortable frame rate. Try Esc and mouse recapture, look up and down, and confirm R restores the camera and spawn.
- Confirm containment at the north sidewalk wing, south sidewalk wing, and east service alley wall.

Gate 1 traversal checks pass for this change. Independent feel review and wider hardware coverage are pending.
