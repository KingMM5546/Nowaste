# [Dev] Issue #94 first equipment upgrade

## Playing the upgrade

Launch the normal game with F5 or `godot --path .`. Earn credits by carrying litter to RECLAIM-01. From the west sidewalk near spawn, enter Eli's existing workshop through the amber canopy at Z +24.75. Aim at the upgrade bench and press **E**. Buy and equip the **Carry Harness for 6 credits**. The bench updates its wallet and shows the equipped state immediately. Escape returns to the shift and resumes mouse capture. The skills notebook is the adjacent desk station. Aim at it and press **E** to see your current equipment and the next suggested milestone.

The harness lets you keep two pieces of litter in view on separate grips. The first item fills the starter grip. The second fills the teal-cuffed harness grip and the bottom-right indicator shows **2/2**. **Q** drops the item in the primary grip and moves the remaining item to that grip. **E** feeds the primary item to RECLAIM-01. The intake processes one piece at a time and preserves the remaining item when it is busy.

Design proposed a two-piece harness at 6 credits for this prototype. The largest single payout is 5, so at least two payouts are required. The upgrade changes the number of trips. It preserves pickup reach and occlusion, individual litter values, movement speed, and the 1.65-second processing cycle.

## Matched collection route

| Equipment | Items paid | Recycler returns | Walk distance | Elapsed | Items/min |
| --- | ---: | ---: | ---: | ---: | ---: |
| Starter gloves | 2 | 2 | 191.92 m | 41.85 s | 2.867 |
| Carry Harness | 2 | 1 | 125.58 m | 28.55 s | 4.203 |

Both trials reproduced **46.58% more completed items per minute** at the existing 5 m/s walk speed. Each trial starts from the same point next to RECLAIM-01 and takes the west sidewalk to the wrapper at Z +33.70 and the refuse bag at Z +4.08, in that order. The basic kit requires an extra unload and return between pickup sites. Timing includes actual Jolt travel, safe pickup ray hits and both complete processing cycles, ending with the second credit grant. There are two repetitions per kit. Speed, lighting, items, reach, route corridor and endpoints match. The clock uses 60 Hz physics ticks. The isolated upgrade timing fixture seeds the 6 credits and buys before starting the clock; the main smoke and native walkthrough fund the purchase with real payouts.

## Check in a Dev build

- Open the bench with fewer than 6 credits. The buy action is unavailable and the wallet is unchanged. Tab and arrow keys stay within the panel, and F10 cannot open an overlapping menu.
- Earn 6 or more credits. Buy once using the focused button or a mouse click. Confirm the wallet decreases by 6, the bench reports Equipped and reopening preserves the balance.
- Read the notebook before and after buying. It should show starter gloves with one slot, then the equipped harness with two slots and the two-item trip milestone.
- Pick up two pieces, attempt a third, and use Q in a clear spot. Retrieve the same dropped body. Feed one piece, attempt the second while busy, then wait for each payout. Press R while carrying and after buying to verify the equipment and session wallet survive player reset.
- Verify the workshop door, station approaches, street crossing, recycler curb, jumping, F10 and all three perimeter stops.

~~~powershell
./tools/validate.ps1 -GodotExe godot
godot --headless --path . --fixed-fps 60 --script res://tests/carry_harness_route.gd
godot --path . --script res://tests/prototype_jump.gd
godot --headless --path . --script res://tests/city_landmark_routes.gd
godot --path . --resolution 1920x1080 --script res://tests/eli_upgrade_native.gd
~~~

## Native evidence

Captured functional revision `77089c1b9a1af7cbf2bd3190b75da9a73f647a36`. The video uses Windows Godot 4.7.2 Standard Forward+ / D3D12 on Intel Iris Xe, High preset. It runs the normal main scene from the existing spawn using actual mouse and keyboard inputs. Recording uses the Godot 1920 × 1080 viewport and Movie Maker at 30 FPS. The video preserves the full route and the stills are frames from the same native run. No balance is seeded in the native walkthrough.

- [Normal gameplay from earned credits to an upgraded trip](eli-upgrade-1080p.mp4)
- [Bench price and wallet](bench-price.png)
- [Equipped panel and exact deduction](bench-equipped.png)
- [Notebook equipment and next milestone](notebook.png)
- [Both visible grips and the 2/2 count](dual-carry.png)
- [Observed test and benchmark output](verification.txt)

## Limits

This is one provisional upgrade and one notebook milestone. The grips and cuff are review visuals. The RECLAIM-01 bezel remains static while the HUD reports processing. The wallet, purchased kit and consumed objects are session-only. Player reset retains them; a fresh scene starts over. The matched route measures a first-street logistics gain. It does not establish late-game balance or a performance guarantee. Gate 1 and Gate 2 acceptance remain separate.
