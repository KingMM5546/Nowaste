# [Art] Physical collection kit

The Eli work kit includes reinforced slate-canvas gloves with orange gauntlets, the H-02 Carry Harness with a metal cradle and high-visibility quick release, and an R-01 grabber candidate with a trigger, reach tube and opposing jaws. All three use original NoWaste geometry, materials and animation. The existing Dev purchase equips the H-02 Carry Harness.

| Asset | Editable master | Runtime export |
| --- | --- | --- |
| Gloves and sleeves | `assets/source/collection/eli_work_gloves.blend` | `assets/models/collection/eli_work_gloves.glb` |
| Carry Harness | `assets/source/collection/eli_carry_harness.blend` | `assets/models/collection/eli_carry_harness.glb` |
| Grabber candidate | `assets/source/collection/eli_long_reach_grabber.blend` | `assets/models/collection/eli_long_reach_grabber.glb` |

The glove armature has independent wrists and three joints per digit, including opposable thumbs. The harness retainer and both grabber jaws have separate driven bones. Blender Actions include pose markers and can be edited in the Action Editor. Select a clip in its master and scrub from frame 0. Rebuild the masters and GLBs with the header command in `tools/blender/build_physical_collection.py` using Blender 5.2 LTS. The generator replaces the three masters, so save hand-edited versions before regenerating.

## Dev handoff

Use `res://scenes/props/collection/physical_collection_kit.tscn` as a camera child. It exposes `hands_player`, `harness_player`, `grabber_player`, `harness`, `grabber` and `socket(StringName)`. The wrapper adds a `BoneAttachment3D` and axis-corrected `Marker3D` for each socket bone, then mounts the grabber root at `SocketTool_R`. All sockets use meters, positive scale, +X right, +Y up and −Z forward in the neutral camera frame. Socket orientation follows the animated bone. The marker axes at the frame of contact define the item mount orientation.

| Clip family | Style and attachment | Event frame at 30 fps |
| --- | --- | --- |
| `PickupPinch`, `CarryPinch`, `ReleasePinch`, `FeedPinch` | Thumb/index precision grip for the wrapper or a small item edge. `SocketPinch_R` | Pickup 10, drop 8, offer 11, feed release 15 |
| `PickupWrap`, `CarryWrap`, `ReleaseWrap`, `FeedWrap` | Fingers close around a bottle or small cylindrical load. `SocketWrap_R` | Pickup 12, drop 8, offer 11, feed release 15 |
| `PickupSupport`, `CarrySupport`, `ReleaseSupport`, `FeedSupport` | Slower lift with the second palm bracing wide or bulky litter. `SocketSupport_R` holds the item and `SocketSupport_L` gives the support pose reference | Pickup 15, drop 12, offer 14, feed release 18 |
| `HarnessStow` with `HarnessLatch` | Transfer to `SocketHarness` as the orange retainer closes | Transfer 12 |
| `ToolGrab` with `GrabberClose` | Trigger and jaws close around `SocketJaw` | Jaw contact 12 |
| `ToolRelease` with `GrabberOpen` | Trigger and jaws open | Jaw release 11 |
| `JumpLand` with `HarnessJumpLand`, or `ToolJumpLand` when holding the grabber | Equipment rebounds after compression | Compression 16 |

Divide frames by 30 for seconds. Blender pose markers document the contract. GLB animation tracks contain transforms and carry no gameplay callbacks. Run paired clips from the same clock. Godot should dispatch each transfer once when the animation crosses its event, including on a slow frame. Trigger handling Foley at pickup or jaw contact, and floor impact from the rigid body after release. The wrapper enables looping for carry poses, `Idle`, `Walk`, `HarnessReady`, `HarnessWalk`, `ToolReady`, and `ToolWalk`.

Game integration should bind the authored reach to the target or intake in world space, with collision-aware alignment and sufficient clearance for the opening fingers. Revalidate the original interaction at contact, then attach through the existing `RecyclableLitter.attach_to_grip` contract, aligning the item’s `GripAnchor` inverse to the animated socket. Before a drop or deposit, preserve the current global transform for the transfer. Dev owns reservations, busy/cancel behavior, item collision, the processor and wallet. A heavy prop attaches at one socket and uses the second hand for visible support. The world and machine supply placement and collision, and the first-person visuals use no physics shapes.

## Review

Run `res://scenes/qa/physical_collection_review.tscn` in Godot 4.7.2 Standard / Forward+. Use 1–3 for the different pickups, carrying and drops. Use 4 for harness stow and walk, 5 for the two-part grabber action, 6 for the recycler feed, Space for landing motion and L for the dim-light pass. The review includes existing NoWaste litter and the RECLAIM-01 prop. It exercises the visual handoffs with fixture targets. Live targeting, intake acceptance, first-shift playability and progression are verified after Dev wiring.

- Check that an item stays fixed at the selected grip throughout the carry pose, walk and landing.
- Check that bulky loads show a second supporting palm and a distinct, slower turn and lift.
- Check the H-02 rail silhouette, bright retainer and H-02 label at normal field of view.
- Check the R-01 trigger, jaw closure, item grip and release as one motion.
- Check that the feed carries the item to the tray and the hands pull back clear of the mouth.
- Inspect the full supported FOV range and profile the kit with the normal street graphics presets after live binding. Near-camera skinned meshes use the original detail at review. Tune any lower-detail variant from measured frame-time and silhouette evidence.
