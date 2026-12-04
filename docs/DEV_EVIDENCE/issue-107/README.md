# [Dev] Issue #107 RECLAIM-01 feedback

The authored console glass now shows the same live state as the collection HUD in the normal game. The runtime label covers the console's existing display area and hides the single static READY legend. The original GLB, bezel, intake animation, street, collision and hub art are preserved.

| State | Console and HUD |
| --- | --- |
| Ready | The live cabinet says READY. The context line prompts for a held item or offers E to feed. |
| Processing | The cabinet switches to amber PROCESSING. The HUD names the item being shredded. Repeat E, with either empty hands or a second item, keeps the active cue and leaves the wallet unchanged. |
| Completed | The cabinet switches to mint COMPLETED. The HUD confirms completion and animates a mint payout beside the exact running wallet. The display returns to READY after 2.2 seconds if idle. A new held item can be fed immediately. |

The session ledger grants one payout per consumed item. The six stock items total 17 credits. The Windows harness route earns 17, spends 6 through the existing bench, and finishes at 11 with six paid identities.

## Reproduce

~~~powershell
godot --path .
godot --headless --path . --import
godot --headless --path . --script res://tests/smoke.gd
godot --path . --resolution 1920x1080 --script res://tests/recycling_native_review.gd
godot --path . --resolution 1920x1080 --script res://tests/eli_upgrade_native.gd -- --all-litter
~~~

- Collect the wrapper from the south spawn. At RECLAIM-01 verify READY and feed it with E.
- Press E again while empty and while holding another item. Check PROCESSING, the name of the shredding item, no early credits, and the second item still in hand.
- Watch COMPLETED and the separately animated payout. Tap E again with empty hands. Wait for READY, then confirm the empty-intake recovery hint. Feed a held item during a later completion to verify there is no cooldown.
- Repeat at night. At Eli's bench buy the harness with earned credits, open the notebook, carry two pieces and feed them one at a time. Reset preserves the session wallet and kit.

## Windows evidence

Recorded gameplay revision `f668e908d0312dbc00486e297f7b76effd0a4497`. Godot 4.7.2 Standard, Forward+ D3D12, Intel Iris Xe, 1920 × 1080. The continuous clip starts at the normal main-game spawn and uses the production input handlers. The stills come from the game's F12 viewport capture. The Movie Maker capture uses a temporary 1920 × 1080 viewport override with `--write-movie feedback.avi --fixed-fps 30`.

- [Continuous feedback and repeat-input recording](reclaim-feedback-1080p.mp4)
- [Day READY](day-ready.png)
- [Day PROCESSING after repeated E](day-processing-repeat.png)
- [Night PROCESSING and visible shredding](night-processing.png)
- [Night COMPLETED and separate payout](night-completed-payout.png)
- [Commands and observed results](verification.txt)

The payout animation is visual. The prototype keeps its existing temporary shredding effect, machine sound scope, and session-only wallet/equipment. Gate 1 and Gate 2 remain pending.
