# First-shift interface

The lower-left card shows spendable recycling credits and occupied carry slots. Recycler status and credit receipts appear above it. The reticle marks the target, with the action and target name just below it. While carrying an item, the lower-right prompt identifies which item **Q** will drop. The authored street can still be inspected on its own with the review overlay.

Eli’s bench reads the collection wallet and upgrade eligibility. It shows current capacity, the carry harness benefit, cost, and an equipped state. The notebook on the adjacent desk opens a paper spread with current equipment and the next useful milestone. Both views use the production station ray and existing buy-once transaction. Use **E** to open, **Tab** to switch actions, **Enter** to activate the focused action, and **Esc** to return.

## Space for upcoming systems

Reserve the upper-left for a compact group, within the first 300 logical pixels from the 24-pixel safe edge. Place remaining shift time first, then a pollution reading and a weekly obligation summary. Let the group stack vertically at narrow aspect ratios. Each row can appear when its corresponding gameplay system supplies a real value. Keep the central sightline, equipment menus, and wallet clear. The current build leaves the region empty.

## Native verification

Run the following with Godot 4.7.2 on Windows. Use additional resolutions for layout checks.

```powershell
godot --headless --path . --import
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/blockout_routes.gd
godot --headless --path . --script res://tests/graphics_settings.gd
godot --path . --resolution 1920x1080 --script res://tests/first_shift_ui_native.gd -- --output-dir=C:/path/to/ui-evidence
```

The UI test loads the configured main scene, uses normal input on its real targets, and earns the funds through the recycler. It relocates the player between authored pads to keep the review short. Omit `--output-dir` to run the assertions without capturing stills. To capture interaction footage, add `--write-movie C:/path/to/first-shift.avi --fixed-fps 30` before `--script`. The continuous-route `tests/eli_upgrade_native.gd` review exercises ordinary traversal from spawn through the purchase and the return trip.
