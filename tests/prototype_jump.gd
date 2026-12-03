extends SceneTree
## godot --path . --script res://tests/prototype_jump.gd
## Run with a display so real mouse capture and graphics menu focus are available.
## Append -- --capture to exercise F12 at the jump apex in both lighting modes.

const STREET := preload("res://scenes/main.tscn")
const WALKER := preload("res://scripts/player/prototype_walker.gd")
const SETTLE_TICKS := 12
const PERIMETER_PROBES := [
    ["NorthWestGateWing", Vector3(-6.2, 0.03, -41.4), Vector3.FORWARD, KEY_W, 2.0],
    ["SouthEastGateWing", Vector3(6.2, 0.03, 41.4), Vector3.BACK, KEY_S, 2.0],
    ["EastYardWall", Vector3(19.4, 0.03, 13.5), Vector3.RIGHT, KEY_D, 2.1],
]

var _street: Node3D
var _player: CharacterBody3D
var _menu: CanvasLayer
var _failures := 0
var _capture := false


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    if DisplayServer.get_name() == "headless":
        _expect(false, "The jump regression needs a window for mouse capture and GUI input")
        quit(1)
        return
    _capture = "--capture" in OS.get_cmdline_user_args()
    var main := STREET.instantiate()
    root.add_child(main)
    _street = main.get_node("FirstStreet")
    _player = _street.get_node("Player")
    _menu = main.get_node("GraphicsSettingsMenu")
    await _tick(SETTLE_TICKS)
    _expect(_player.is_on_floor(), "Spawn settles onto the sidewalk")
    _expect(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Play begins with captured mouse")
    var help := _street.get_node("ReviewHUD/BottomLeft") as Label
    _expect("SPACE  JUMP" in help.text, "Review and capture HUD advertises Space")

    var day_apex := await _verify_jump("day")
    await _verify_movement()
    _tap(KEY_N)
    _expect(bool(_street.get("night_mode")), "N switches to night through the normal input path")
    var night_apex := await _verify_jump("night")
    _expect(absf(day_apex - night_apex) < 0.01, "Day and night jumps agree within 1 cm")
    await _verify_menus()
    await _verify_small_step()

    for probe in PERIMETER_PROBES:
        await _verify_perimeter(probe[0], probe[1], probe[2], probe[3], probe[4])

    if _capture:
        _tap(KEY_R)
        _tap(KEY_N)
        await _tick(SETTLE_TICKS)
        _send_key(KEY_W, true)
        _tap(KEY_SPACE)
        await _tick(900)
        _send_key(KEY_W, false)

    main.queue_free()
    if _failures == 0:
        print("NOWASTE_JUMP_OK: day/night jump, controls, graphics menu, small step and all three blockers")
    quit(1 if _failures else 0)


func _verify_jump(lighting: String) -> float:
    var ground := _player.global_position.y
    _send_key(KEY_SPACE, true)
    await _tick(1)
    _expect(not _player.is_on_floor() and _player.velocity.y > 0.0, lighting + " Space lifts off on the next physics tick")
    var apex := _player.global_position.y
    var land_tick := 0
    for tick in range(2, 51):
        if tick in [7, 23]:
            _send_key(KEY_SPACE, false)
            _send_key(KEY_SPACE, true)
        if tick == 14 and _capture:
            _tap(KEY_F12)
        if tick in [18, 35, 44]:
            _send_key(KEY_SPACE, true, true)
        await _tick(1)
        apex = maxf(apex, _player.global_position.y)
        if _player.is_on_floor() and land_tick == 0:
            land_tick = tick
        if land_tick > 0:
            _expect(_player.is_on_floor(), lighting + " held Space and key repeats stay grounded after landing")
    _send_key(KEY_SPACE, false)
    var rise := apex - ground
    _expect(rise >= 0.55 and rise <= 0.70, lighting + " jump is within the intended height")
    _expect(land_tick >= 27 and land_tick <= 33, lighting + " airborne presses do not restart the jump")
    _expect(absf(_player.global_position.y - ground) < 0.02, lighting + " lands at the original floor height")
    print("NOWASTE_JUMP_ARC %s: rise=%.3f m landing_tick=%d" % [lighting, rise, land_tick])
    return rise


func _verify_movement() -> void:
    _send_key(KEY_W, true)
    await _tick(8)
    _expect(is_equal_approx(_player.velocity.z, -WALKER.WALK_SPEED), "W moves forward at walk speed")
    _send_key(KEY_SHIFT, true)
    await _tick(8)
    _expect(is_equal_approx(_player.velocity.z, -WALKER.FAST_SPEED), "Shift increases forward speed")
    _send_key(KEY_SHIFT, false)
    _send_key(KEY_W, false)
    var start_x := _player.global_position.x
    _send_key(KEY_A, true)
    await _tick(8)
    _send_key(KEY_A, false)
    _expect(_player.global_position.x < start_x - 0.5, "A strafes left")
    _tap(KEY_R)
    await _tick(SETTLE_TICKS)
    _expect(_player.global_position.distance_to(WALKER.SPAWN) < 0.05, "R returns to the grounded spawn")


func _verify_menus() -> void:
    var ground := _player.global_position.y
    _tap(KEY_ESCAPE)
    _tap(KEY_SPACE)
    await _tick(3)
    _expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and _player.is_on_floor(), "Space with visible cursor never jumps")

    _tap(KEY_F10)
    _expect(paused and _menu.panel.visible, "F10 opens and pauses the graphics menu")
    # Exercise text-entry propagation even though today's graphics menu uses pickers.
    var field := LineEdit.new()
    _menu.panel.add_child(field)
    field.grab_focus()
    _tap(KEY_SPACE)
    _expect(field.text == " ", "A focused settings field receives Space")
    _menu.panel.remove_child(field)
    field.queue_free()
    _tap(KEY_F10)
    _expect(not paused and not _menu.panel.visible, "F10 closes the graphics menu")
    _expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Menu restores the visible cursor")
    _expect(root.gui_get_focus_owner() == _menu.launcher, "Visible settings launcher holds GUI focus")

    var click := InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.position = root.get_visible_rect().get_center()
    click.pressed = true
    Input.parse_input_event(click)
    var release := click.duplicate() as InputEventMouseButton
    release.pressed = false
    Input.parse_input_event(release)
    Input.flush_buffered_events()
    _expect(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Clicking the street recaptures the mouse")
    _expect(root.gui_get_focus_owner() == null, "Recapturing gives Space back to the street")

    _tap(KEY_SPACE)
    _tap(KEY_F10)
    root.gui_release_focus()
    _send_key(KEY_SPACE, true)
    _tap(KEY_F10)
    await _tick(4)
    _expect(not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
        and _player.is_on_floor() and absf(_player.global_position.y - ground) < 0.02,
        "Opening the menu clears a queued jump and closing with Space held does not launch")
    _send_key(KEY_SPACE, false)
    _tap(KEY_SPACE)
    await _tick(4)
    _expect(not _player.is_on_floor(), "A fresh press after F10 closes jumps normally")
    _tap(KEY_F10)
    var paused_y := _player.global_position.y
    await _tick(8)
    _expect(is_equal_approx(_player.global_position.y, paused_y), "The menu pauses an in-flight jump")
    _tap(KEY_F10)
    await _tick(40)
    _expect(not paused and _player.is_on_floor(), "An in-flight jump finishes after closing the menu")
    print("NOWASTE_JUMP_MENU: cursor release, GUI Space, recapture, queued jump and paused landing checked")


func _verify_small_step() -> void:
    # Test a small ledge with the live capsule, independent of the authored curb repair.
    var step := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.2, 0.20, 1.6)
    collider.shape = shape
    step.add_child(collider)
    step.position = Vector3(-6.2, 0.10, 33.8)
    _street.add_child(step)
    _tap(KEY_R)
    await _tick(SETTLE_TICKS)
    _send_key(KEY_W, true)
    _tap(KEY_SPACE)
    await _tick(28)
    _send_key(KEY_W, false)
    await _tick(SETTLE_TICKS)
    _expect(_player.is_on_floor() and _player.global_position.z < 34.4
        and _player.global_position.y > 0.18, "Space clears and lands on a 20 cm test step")
    step.queue_free()


func _verify_perimeter(wall: String, start: Vector3, direction: Vector3, key: Key, limit: float) -> void:
    _player.global_position = start
    _player.rotation.y = 0.0
    var camera := _player.get_node("Camera3D") as Camera3D
    camera.rotation.y = atan2(-direction.x, -direction.z)
    _player.velocity = Vector3.ZERO
    await _tick(SETTLE_TICKS)
    var farthest := 0.0
    var lowest := _player.global_position.y
    var airborne_contact := false
    _send_key(KEY_SHIFT, true)
    _send_key(key, true)
    for tick in range(115):
        if tick in [0, 38, 76]:
            _tap(KEY_SPACE)
        await _tick(1)
        farthest = maxf(farthest, (_player.global_position - start).dot(direction))
        lowest = minf(lowest, _player.global_position.y)
        if not _player.is_on_floor():
            for index in _player.get_slide_collision_count():
                var hit := _player.get_slide_collision(index)
                if hit.get_collider().name == wall and hit.get_normal().dot(-direction) > 0.8:
                    airborne_contact = true
    _send_key(key, false)
    _send_key(KEY_SHIFT, false)
    await _tick(SETTLE_TICKS)
    var contained := airborne_contact and farthest <= limit and lowest > -0.25 and _player.is_on_floor()
    _expect(contained, "Sprint-jumps stay inside " + wall)
    print("NOWASTE_JUMP_PERIMETER %s: %s advance=%.3f m lowest=%.3f m airborne_contact=%s grounded=%s" % [
        wall, "PASS" if contained else "FAIL", farthest, lowest, airborne_contact, _player.is_on_floor()
    ])
    camera.rotation.y = 0.0


func _tick(count: int) -> void:
    for frame in range(count):
        await physics_frame


func _tap(code: Key) -> void:
    _send_key(code, true)
    _send_key(code, false)


func _send_key(code: Key, pressed: bool, echo := false) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.unicode = 32 if code == KEY_SPACE else 0
    event.pressed = pressed
    event.echo = echo
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("NOWASTE_JUMP_FAIL: " + message)
