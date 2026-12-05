# [Dev] Physical recycling playthrough

The configured main scene runs the complete first-shift loop. Aim and press E to grip litter. Feed it into the orange RECLAIM-01 intake, watch the rollers close, then take the pressed brick from the right-hand tray. Bring the brick to the separate CREDIT RETURN slot to the left of the press. The wallet changes only after the brick clears that slot. Q releases the item from the hand to the floor. Eli sells the H-02 Carry Harness for six earned credits. Its visible cradle holds a second piece for the same trip.

## Windows evidence

[Continuous first-person recording](physical-recycling-windows.mp4) runs for 108.47 seconds with stereo gameplay audio. Godot 4.7.2 Standard ran the configured `res://scenes/main.tscn` on Intel Iris Xe with Vulkan Forward+, Balanced graphics and a 1920×1080 Movie Maker capture at 30 frames per second. The input driver walks from the authored spawn and uses the game’s normal keyboard and mouse input path. It uses no route teleports. The MP4 is a continuous transcode of that capture. The mix peaks at −7.4 dBFS. Movie Maker’s fixed frame rate is a capture setting.

| Time | Observed action |
| --- | --- |
| 00:02 | Wrapper pickup and carry |
| 00:12–00:15 | Physical feed, working rollers and the brick seated in the output tray while the wallet stays at zero |
| 00:16–00:19 | Brick pickup, separate return and the first credit |
| 00:45 | Three physical returns have earned seven credits |
| 00:59–01:04 | Bench purchase spends six, then the notebook reflects the new kit |
| 01:31 | Two raw pieces carried together with the H-02 cradle visible |
| 01:39–01:48 | The second item survives the first brick’s return, then both items settle once and the wallet ends at eight |

[Rollers](01-rollers.png) · [Brick in tray](02-brick-in-tray.png) · [Credit return](03-credit-return.png) · [Loaded Harness](04-harness-two-items.png) · [Native run log](windows-playthrough.txt) · [Night output](05-night-output.png) · [Day/night and reset log](windows-day-night-reset.txt)

## Verification and scope

Run `tools/validate.ps1` with the Godot 4.7.2 Windows console executable. The `res://tests/smoke.gd` entry point runs the recycling and Eli regressions. Run `res://tests/carry_harness_route.gd` separately with `--headless --fixed-fps 60 --script` for the matched collection routes. The tests cover all six original litter types, approach and occlusion, feed and return timing, output capacity, hand release, forged and repeated returns, the earned purchase, selective use of the second carry slot and reset.

For the full real-input route on Windows, run Godot with `--rendering-driver vulkan --fixed-fps 30 --script res://tests/eli_upgrade_native.gd`. For the focused day/night and reset route, use `res://tests/recycling_native_review.gd`. A 1920×1080 viewport and `--write-movie` reproduce the displayed recording size.

The paired route ran twice at 48.65 seconds, 205.58 m and 2.467 items/min with the starter kit. The H-02 runs took 35.35 seconds, 139.25 m and 3.395 items/min. Each route settled two items for five credits, a 37.62% throughput gain under the matched test inputs.

Collection handles reservations and custody. A reusable handoff port defines the contact and refusal protocol. The press recipe defines the pressed form, dimensions and cycle time. The output and return receptacle are separate from the press controller. Each item retains its original identity through the process and the collection ledger verifies that identity before settling the wallet.

Art supplied the H-02 kit, glove animations and contact sockets in PR #114. Original first-shift Foley came from Audio source `f22b8d125590c71e8cbdbfcdb3836c65c7353e28`. The integration uses pickup, qualified drop impact, latch, press, output, return, payout and kit equip cues. The main scene was wired after the station clearance test and synchronized with PR #111’s first-shift HUD.

The prototype uses one pressed-brick form and the existing session wallet. The full Windows take preceded a receipt wording change. The focused day/night and reset run used e53d4b6743d51be1b9d137bc6793d59957b8b077, the same gameplay revision as this evidence submission. The recorded run used Vulkan after Direct3D 12 reported a pipeline allocation and device error on this host. Visual and feel acceptance remains with the Creative Director.
