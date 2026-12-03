# Gate 1 Space jump regression

Use Godot 4.7.2 with a display. The test loads `scenes/main.tscn` and sends keyboard and mouse events through Godot to the production controller and graphics menu.

```powershell
godot --headless --path . --import
godot --path . --script res://tests/prototype_jump.gd
```

The test exits nonzero on a failure. A passing run emits `NOWASTE_JUMP_OK` plus the measured day/night arcs and named blocker contacts.

## Review in the live street

1. With the mouse captured, tap **Space** from rest, then try holding it through a landing and pressing it again in the air. Repeat while moving with **WASD** and **Shift**.
2. Press **Esc** to release the cursor and try Space. Open and close Graphics with **F10**, then click the street to recapture the cursor if needed. A fresh Space press should jump once play resumes.
3. Press **N** to switch lighting and **R** to reset. Use **F12** while airborne to save the actual viewport under `user://qa/`. The Windows automated capture sends F12 near the apex in both lighting modes and ends with a continuous 15-second walk.

```powershell
godot --path . --resolution 1920x1080 --write-movie C:/path/to/jump-review.avi --fixed-fps 30 --script res://tests/prototype_jump.gd -- --capture
```

The test sprint-jumps into the north sidewalk wing, south sidewalk wing, and east service alley wall introduced for #13. It requires airborne contact with each named collider, an in-bounds position throughout, and a grounded finish. The 20 cm test step is a temporary collider in the regression. The authored rear-curb walking route is tracked separately in #74.
