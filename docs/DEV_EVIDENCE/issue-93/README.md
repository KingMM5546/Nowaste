# [Dev] Issue #93 recycling playtest

This opt-in Godot scene runs the collection loop on the existing first street and uses the existing RECLAIM-01 intake marker. The street and the normal game entry point are owned by #92 during this phase. Issue #93 stays open for installation into the normal game after #92 merges and releases ownership.

## Play the prototype

Import the repository in Godot 4.7.2 Standard. Open `res://scenes/gameplay/collection_playtest.tscn` and press F6, or run:

~~~powershell
godot --path . res://scenes/gameplay/collection_playtest.tscn
~~~

You start on the west sidewalk near the first wrapper. Look at litter within reach and press **E** to pick it up. **Q** drops the item onto clear ground ahead. Keep to the sidewalk and walk toward RECLAIM-01. Look at the mouth and press **E** to feed the item. Watch it enter and disintegrate, then check the payout and wallet. **N** switches lighting and **R** uses the existing spawn reset.

## Manual acceptance

- Retrieve the wrapper, drop it, pick up the same wrapper, and carry it to RECLAIM-01 in daylight.
- Collect and feed the bottle and cardboard at night. Wallet totals should read 1, 3, and 5 after the three cycles.
- Try **E** beyond reach, behind a solid obstruction, with occupied hands, and at the empty or busy intake. Try **Q** against a barrier. Check the status text and confirm the item remains held when the action is blocked.
- Jump and walk the existing curb and recycler return route. Check that litter sits to the side of the sidewalk travel line. Check the north and south stops and east alley blocker.

## Reproduce validation

~~~powershell
./tools/validate.ps1 -GodotExe godot
godot --path . --script res://tests/blockout_routes.gd
godot --path . --script res://tests/prototype_jump.gd
godot --path . --resolution 1920x1080 --script res://tests/recycling_native_review.gd
~~~

The smoke test runs real Jolt queries against the playable street. It checks seeded rotation, six real wrappers, rejection of occupied, unsupported and wall-obstructed positions, reach, occlusion, grip alignment, drop/retrieval, rejection feedback, and the three-item ledger through reset. The native review uses mouse events, **E**, **Q**, **WASD**, and **N**. Its Movie Maker recording uses a local viewport override of 1920 × 1080 and `--write-movie <path.avi> --fixed-fps 30`.

## Native Windows evidence

The gameplay implementation recorded here is `774aad325b477e89b35d4b3c60a789ee16859366`. The run uses Godot 4.7.2 Standard Forward+ / D3D12 on Intel Iris Xe at the High preset. The clip is one continuous gameplay run, encoded to MP4 with all frames preserved. Movie Maker timing measures rendering during capture. The 30 FPS output is the recording cadence.

- [27-second 1080p gameplay recording](recycling-windows-1080p.mp4)
- [Wrapper held in the review glove by day](wrapper-grip-day.png)
- [Bottle visibly breaking up in the intake at night](bottle-processing-night.png)
- [Cardboard payout and 5-credit wallet at night](cardboard-payout-night.png)
- [Validation and native renderer output](verification.txt)

## Prototype limits

The wallet and consumed-item ledger persist for the running scene, including player reset. Reloading starts a new session. The six placements, mass, and credit values are provisional. Each slot supplies one item per session and the intake processes items serially. The glove, shred fragments and HUD are review implementations. The original cabinet bezel still shows its molded READY label during processing. There is no final hand animation, machine audio, save data, purchases, or route-wide litter distribution yet.

The isolated feature checks pass. In-world installation and the two quality gates remain separate.
