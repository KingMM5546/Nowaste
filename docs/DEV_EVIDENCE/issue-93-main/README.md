# [Dev] Issue #93 main-game recycling

The normal game has one collection loop, one recycling wallet, and one RECLAIM-01 intake. From a Dev checkout, press F5 in Godot 4.7.2 Standard or run `godot --path .`. The player starts at the existing south-side spawn. Step north from spawn and check the curbside wrapper. Aim at litter and press **E** to pick it up, **Q** to drop it on clear ground, and **E** at the recycler mouth to feed it. The held item, processing state, and payout are shown at the edges of the view.

The opt-in `res://scenes/gameplay/collection_playtest.tscn` retains the close-to-recycler start and nearby samples for quick review. It loads the same main scene and changes the starting position and litter placement before either enters play.

## Starter placements

| Item | X, Z in metres | Location |
| --- | --- | --- |
| Food wrapper | −4.99, +33.70 | West curb ahead of south spawn |
| Refuse bag | −7.56, +4.08 | West furniture edge south of the crossing |
| Plastic bottle | −7.39, −27.90 | West verge south of the recycler |
| Cardboard | −7.42, −30.30 | West verge north of the recycler |
| Crushed can | +7.30, +13.40 | East furniture edge north of the south bench |
| Scrap bracket | +7.37, −20.60 | East furniture edge south of the north bench |

The six authored points use the fixed seed to choose all six originals. Spawn queries reject a position with unsuitable support or an occupied footprint. The route tests physically sweep the complete 2.04 m lane in both lighting phases. Litter has world collision when dropped and is outside the player's collision mask.

## Acceptance checklist

- Walk from normal spawn, pick up the wrapper, drop it, and retrieve it. F10 must pause the game and block E and Q until it closes. Jump with Space while carrying.
- Follow the west sidewalk past the crossing to RECLAIM-01. Deposit the wrapper. While it is processing, pick up the adjacent bottle, aim at the mouth, and attempt another deposit. It should remain in hand and show the busy message.
- Switch the light with **N**. Feed the bottle and then the cardboard. Watch the machine shred the items. Confirm the wallet settles at 1, 3, and 5, and an empty intake attempt preserves 5 credits.
- Press **R**. The player returns to the regular spawn with the same balance and remaining litter. Check the crossing, recycler curb return, north and south sidewalk stops, and east alley blocker.

## Reproduction and evidence

~~~powershell
godot --path . --resolution 1920x1080
./tools/validate.ps1 -GodotExe godot
godot --path . --script res://tests/prototype_jump.gd
godot --headless --path . --script res://tests/first_street_daylight.gd
godot --headless --path . --script res://tests/city_landmark_routes.gd
godot --path . --resolution 1920x1080 --script res://tests/recycling_native_review.gd
~~~

The input driver launches the configured main scene with its ordinary player spawn. It sends the same mouse, keyboard, and F12 inputs used by a player. The recording uses Windows Godot 4.7.2 Standard, Forward+ / D3D12, Intel Iris Xe, and the High preset. Movie Maker uses a temporary local 1920 × 1080 viewport override and `--write-movie main.avi --fixed-fps 30`. Its fixed cadence is separate from real-time performance.

- [Continuous main-game recording](main-gameplay-1080p.mp4)
- [Daytime pickup](day-wrapper.png)
- [Nighttime shredding](night-processing.png)
- [Nighttime payout](night-payout.png)
- [Verification commands and output](verification.txt)

## Limits

Credits, consumed items and physical drops persist for the current game session, including player reset. Reloading the scene starts a new session. The default layout has six pieces of starter litter and provisional values. The hand, processing fragments, and wallet are prototype assets. The cabinet's molded READY display is static. Final hand animation, machine audio, save data, purchases, and citywide spawning remain outside this pass. This is Dev functional acceptance. Gate 1 and Gate 2 remain pending.
