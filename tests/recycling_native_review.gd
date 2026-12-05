extends SceneTree
## Real-input recording driver for the ordinary main scene.
const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")
const Walker := preload("res://scripts/player/prototype_walker.gd")

var _loop: Loop
var _player: Walker
var _eye: Camera3D
var _intake: Vector3
var _return: Vector3
var _failed := false
var _ticks_elapsed := 0
var _recorded_labels := false


func _initialize() -> void:
    _run.call_deferred()


func _launch() -> Node:
    if DisplayServer.get_name() != "Windows" or RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("Expected the Windows Forward+ renderer.")
        quit(1)
        return null
    if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
        quit(1)
        return null
    await scene_changed
    var main := current_scene
    _loop = main.get_node("CollectionLoop")
    _player = main.get_node("FirstStreet/Player")
    _eye = _player.eye
    root.get_node("GraphicsSettings").select_preset("Balanced", false)
    await _wait(42)
    if _loop.spawned.size() != 6:
        push_error("Main scene needs all six stock pieces.")
        quit(1)
        return null
    _intake = _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    _return = _loop.return_slot.to_global(Vector3(0.0, 0.0, 0.027))
    print("PHYSICAL_REVIEW ", main.scene_file_path, " ", Engine.get_version_info().string, " ", root.size,
        " ", RenderingServer.get_current_rendering_driver_name(), " ", RenderingServer.get_video_adapter_name(), " Balanced")
    _check(_loop.credits == 0 and _loop.carry_capacity() == 1 and _player.global_position.z > 35.9,
        "ordinary spawn, starter kit and zero credits")
    return main


func _run() -> void:
    var main := await _launch()
    if main == null:
        return
    var wrapper := _loop.spawned[0]
    var bottle := _loop.spawned[1]
    await _walk_to(34.35)
    await _pickup(wrapper)
    _frame("carrying-raw")
    await _recycle(wrapper, 1, true)
    _tap(KEY_N)
    await _walk_to(bottle.global_position.z)
    await _pickup(bottle)
    await _recycle(bottle, 3, true)
    _tap(KEY_R)
    await _wait(30)
    _check(_loop.credits == 3 and _loop._paid_ids.size() == 2 and _player.global_position.z > 35.9,
        "reset preserves the wallet and the two paid identities")
    _finish("PHYSICAL_RECYCLING_NATIVE_")


func _recycle(item: Litter, expected: int, trace := false) -> void:
    await _press(item, trace)
    var output := _loop.processor.output_item()
    if output != item:
        _check(false, "expected the original body in the tray")
        quit(1)
        return
    await _walk_to(item.global_position.z)
    await _pickup(item)
    if trace:
        _frame("carrying-brick")
        await _wait(18)
    await _redeem(expected, trace)


func _press(item: Litter, trace := false) -> void:
    var name_text := item.display_name
    var balance := _loop.credits
    await _walk_to(_intake.z, true)
    await _aim_at(_intake)
    if trace:
        _frame("raw-intake")
        await _wait(12)
    _tap(KEY_E)
    await _wait(10)
    _check(item.state == Litter.State.HELD and _loop.credits == balance, "hand reaches the intake before surrendering " + name_text)
    await _wait(24)
    _check(item.state == Litter.State.PROCESSING and _loop.processor.is_busy(), "rollers accept " + name_text + " at hand contact")
    _tap(KEY_E)
    await _wait(17)
    _check(_loop.credits == balance and "pressing " in _status(), "repeat input preserves the active press and balance")
    if trace:
        _frame("rollers-pressing")
    await _wait(79)
    _check(_loop.processor.output_item() == item and item.processed and _loop.credits == balance,
        name_text + " remains the same identity as a physical brick with no payout")
    if trace:
        _frame("output-tray")
        await _wait(20)


func _redeem(expected: int, trace := false) -> void:
    var balance := _loop.credits
    await _walk_to(_return.z)
    await _aim_at(_return)
    if trace:
        _frame("return-slot")
        await _wait(16)
    _tap(KEY_E)
    await _wait(20)
    _check(_loop.credits == balance, "no wallet change before the output clears the return slot")
    _tap(KEY_E)
    await _wait(24)
    _check(_loop.credits == expected, "physical return leads to wallet " + str(expected))
    if trace:
        _frame("wallet-payout")
        await _wait(22)


func _pickup(item: Litter) -> void:
    var point := item.global_position
    for child in item.get_children():
        if child is CollisionShape3D:
            point = child.global_position
            break
    await _aim_at(point)
    await _wait(9)
    _tap(KEY_E)
    await _wait(32)
    _check(_loop.held == item or _loop.spare == item, "picked up " + item.form_name())


func _status() -> String:
    return (_loop.get_node("Hud/ReclaimStatus") as Label).text


func _frame(label: String) -> void:
    print("PHYSICAL_FRAME ", label, " ", float(_ticks_elapsed) / 60.0)


func _aim_at(point: Vector3) -> void:
    var direction := point - _eye.global_position
    await _look(atan2(-direction.x, -direction.z), atan2(direction.y, Vector2(direction.x, direction.z).length()))


func _look(yaw: float, pitch: float) -> void:
    var starting_yaw := _player.rotation.y
    var starting_pitch := _player.pitch
    for tick in range(1, 21):
        var weight := smoothstep(0.0, 1.0, float(tick) / 20.0)
        var event := InputEventMouseMotion.new()
        var next_yaw := lerp_angle(starting_yaw, yaw, weight)
        var next_pitch := lerpf(starting_pitch, pitch, weight)
        event.relative = Vector2(angle_difference(next_yaw, _player.rotation.y), _player.pitch - next_pitch) / Walker.MOUSE_SENSITIVITY
        Input.parse_input_event(event)
        Input.flush_buffered_events()
        await _wait(1)


func _wait(ticks: int) -> void:
    for tick in ticks:
        await physics_frame
        _ticks_elapsed += 1


func _tap(code: Key) -> void:
    _key(code, true)
    _key(code, false)


func _key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func _check(condition: bool, description: String) -> void:
    print("PHYSICAL_INPUT t=%.2fs %s %s" % [float(_ticks_elapsed) / 60.0, "PASS" if condition else "FAIL", description])
    _failed = _failed or not condition


func _finish(prefix: String) -> void:
    print(prefix, "FAIL" if _failed else "PASS")
    quit(1 if _failed else 0)


func _walk_to(z: float, sprint := false) -> void:
    await _walk_point(Vector3(-6.2, 0.0, z), sprint)


func _walk_point(target: Vector3, sprint := false) -> void:
    var delta := target - _player.global_position
    var direction := Vector2(delta.x, delta.z)
    if direction.length() <= 0.12:
        return
    await _look(atan2(-direction.x, -direction.y), -0.04)
    if sprint:
        _key(KEY_SHIFT, true)
    _key(KEY_W, true)
    for tick in 850:
        delta = target - _player.global_position
        direction = Vector2(delta.x, delta.z)
        if direction.length() <= 0.12:
            break
        if not Input.is_physical_key_pressed(KEY_W):
            _key(KEY_W, true)
        if sprint and not Input.is_physical_key_pressed(KEY_SHIFT):
            _key(KEY_SHIFT, true)
        var yaw := atan2(-direction.x, -direction.y)
        var motion := InputEventMouseMotion.new()
        motion.relative.x = angle_difference(yaw, _player.rotation.y) / Walker.MOUSE_SENSITIVITY
        Input.parse_input_event(motion)
        Input.flush_buffered_events()
        await _wait(1)
    _key(KEY_W, false)
    if sprint:
        _key(KEY_SHIFT, false)
    var offset := target - _player.global_position
    var reached := Vector2(offset.x, offset.z).length() < 0.18
    _check(reached and _player.is_walk_grounded(), "walk to %s ended at %s" % [target, _player.global_position])
    if not reached:
        quit(1)
    await _wait(5)
