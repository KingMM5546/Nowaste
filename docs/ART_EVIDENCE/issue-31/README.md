# [Art] Physical collection review

Issue [#31](https://github.com/KingMM5546/Nowaste/issues/31) covers the visual kit. The review uses the authored RECLAIM-01 model, litter meshes and item anchors. The [asset handoff](../../ASSET_BRIEFS/PHYSICAL_COLLECTION.md) lists the Blender masters, GLBs, integration scene and animation events.

## Reproduce

Run these commands from the worktree. Set `$GodotExe` to the Windows Godot 4.7.2 Standard console executable and `$BlenderExe` to Blender 5.2 LTS.

```powershell
& $BlenderExe -b -t 4 --factory-startup --python-exit-code 1 --python tools/blender/build_physical_collection.py -- --project-root .
& $GodotExe --headless --path . --import
.\tools\validate.ps1 -GodotExe $GodotExe
$review = 'res://scenes/qa/physical_collection_review.tscn'
& $GodotExe --headless --path . $review -- --check-collection-art
$shots = "$pwd/docs/ART_EVIDENCE/issue-31"
& $GodotExe --path . --resolution 1920x1080 $review -- "--collection-shots=$shots"
& $GodotExe --path . --resolution 1920x1080 --disable-vsync $review -- --collection-profile
& $GodotExe --path . --resolution 1280x720 --write-movie "$pwd/physical-collection.avi" --fixed-fps 30 $review -- --collection-motion
python -B tools/asset_audit.py
python -B tools/asset_audit.py --self-test
git diff --check
```

## Observed on Windows

Godot 4.7.2 Standard ran Forward+ on D3D12 using Intel Iris Xe Graphics. The validator passed import, main-scene smoke, route, locomotion and graphics checks. The separate art check reported `COLLECTION_ART_OK` for animation import, positive socket bases, socket motion, item follow and release. The asset audit and the Art title check passed.

The screenshots are unedited 1920 × 1080 viewport captures. [Pinch](01-pinch-contact.png), [bottle wrap](02-wrap-carry.png), [two-hand support](03-heavy-support.png), [H-02 harness](04-harness-cradle.png), [R-01 grabber](05-grabber-contact.png), [intake offer](06-intake-offer.png) and [release onto the tray](07-intake-release.png).

The [motion reel](collection-motion.mp4) is the continuous 342-frame Godot Movie Maker output, transcoded to H.264. The engine recorded 1152 × 648 at 30 FPS and reported `COLLECTION_MOTION_OK`. CPU and GPU render counters averaged 3.00 and 11.30 ms per frame in that capture. The recording clock fixes playback speed.

In the isolated 1080p renderer profile, the 90-frame mean was 23.83 ms (42.0 FPS) with the kit hidden and 25.69 ms (38.9 FPS) with the gloves and cradle visible. The corresponding total draw counts were 680 and 708. These measurements include the fixture environment, and integrated street performance still needs profiling.

## Acceptance

- Verify wrapper pinch, bottle wrap and bulky two-hand support as visibly distinct poses. Scrub the motion and check that there is no lag between the object and the socket.
- Verify that the H-02 visible cradle and retainer move together and the R-01 trigger and jaws move in sync.
- Feed the bottle through the fixture intake and check withdrawal and release.
- Validate environmental clearance, reach alignment, actual payout and purchase behavior in the live build after Dev wiring. This is the remaining Gate 2 gameplay acceptance item for the art kit.

## Export measurements

| GLB | Meshes | Materials | Triangles | Clips |
| --- | ---: | ---: | ---: | ---: |
| Work gloves | 2 | 8 | 125,176 | 21 |
| Carry Harness | 2 | 7 | 7,620 | 4 |
| Long-Reach Grabber | 4 | 7 | 6,632 | 3 |

Counts describe the exported GLBs. The gloves retain the detailed skinned silhouette at first-person distance. The scene groups opaque components by hand to limit mesh submissions. An integrated graphics-preset sweep and any distance variants remain dependent on the live binding.
