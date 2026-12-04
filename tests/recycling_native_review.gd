extends SceneTree
## Windows review of the configured main scene through normal gameplay inputs.

const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")
const Walker := preload("res://scripts/player/prototype_walker.gd")

var _loop: Loop
var _player: Walker
var _eye: Camera3D
var _intake: Vector3
var _failed := false
var _ticks_elapsed := 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    if DisplayServer.get_name() != "Windows" or RenderingServer.get_current_rendering_driver_name() != "d3d12":
        push_error("Expected the installed Windows D3D12 renderer.")
        quit(1)
        return
    var main_path := str(ProjectSettings.get_setting("application/run/main_scene"))
    if change_scene_to_file(main_path) != OK:
        push_error("Could not launch the configured main scene.")
        quit(1)
        return
    await scene_changed
    var main := current_scene
    _loop = main.get_node("CollectionLoop")
    _player = main.get_node("FirstStreet/Player")
    _eye = _player.eye
    root.get_node("GraphicsSettings").select_preset("High", false)
    print("RECYCLING_NATIVE ", main.scene_file_path, " ", Engine.get_version_info().string, " ", root.size,
        " ", RenderingServer.get_video_adapter_name())
    await _wait(48)
    _check(_player.global_position.z > 35.9 and _loop.credits == 0, "normal player spawn and empty wallet")
    if _loop.spawned.size() != 6:
        push_error("Main scene did not spawn six original litter items.")
        quit(1)
        return
    _intake = _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    var wrapper := _loop.spawned[0]
    var bottle := _loop.spawned[1]
    var cardboard := _loop.spawned[2]

    await _walk_to(34.35)
    await _pickup(wrapper)
    await _capture("day-grip")
    await _graphics_menu(main.get_node("GraphicsSettingsMenu/Overlay/GraphicsPanel") as Control, wrapper)
    await _look(0.0, -0.40)
    _tap(KEY_Q)
    await _wait(42)
    _check(_loop.held == null and not wrapper.freeze, "Q dropped the wrapper into normal physics")
    await _pickup(wrapper)
    await _jump()
    await _walk_to(_intake.z, true)
    await _aim_at(_intake)
    _check(_readout() == "READY", "cabinet initially reads READY")
    await _capture("day-ready")

    await _feed(wrapper)
    for repeat in 2:
        _tap(KEY_E)
        await _wait(3)
    _check(_loop.held == null and _loop.credits == 0 and _processing("Food wrapper"),
        "repeat E with empty hands preserves the cabinet and shredding cue")
    await _capture("day-processing-repeat")
    await _pickup(bottle, true)
    await _aim_at(_intake)
    _tap(KEY_E)
    await _wait(4)
    _check(_loop.held == bottle and _loop.credits == 0 and _processing("Food wrapper"),
        "repeat E with a second item keeps the shredding cue and bottle")
    await _wait(110)
    _check(not is_instance_valid(wrapper) and _loop.credits == 1 and _completed("+1 credit"),
        "wrapper completion shows its cabinet state and one-credit wallet flash")
    await _capture("day-completed")

    _tap(KEY_N)
    await _wait(48)
    _check(bool(main.get_node("FirstStreet").get("night_mode")), "N switched the main street to its night rig")
    await _feed(bottle)
    await _wait(22)
    _tap(KEY_E)
    await _wait(6)
    _check(_processing("Plastic bottle") and _loop.credits == 1, "night processing stays readable after repeat E")
    await _capture("night-shredding")
    await _wait(100)
    _check(not is_instance_valid(bottle) and _loop.credits == 3, "bottle completion raised the wallet to 3")

    await _walk_to(-29.70)
    await _pickup(cardboard)
    await _walk_to(_intake.z)
    await _feed(cardboard)
    await _wait(117)
    _check(not is_instance_valid(cardboard) and _loop.credits == 5, "cardboard completion raised the wallet to 5")
    _check(_completed("+2 credits"), "night payout is distinct and matches the deposited item")
    await _capture("night-payout")
    _tap(KEY_E)
    await _wait(6)
    _check(_completed("+2 credits"), "repeat input preserves completed feedback")
    await _wait(ceili(Processor.COMPLETED_SECONDS * 60.0))
    _check(_readout() == "READY", "cabinet returns to READY after completion")
    _tap(KEY_E)
    await _wait(45)
    _check(_loop.credits == 5 and _loop.held == null and not _loop.processor.is_busy()
        and _feedback() == "Hold a piece of litter to feed the intake", "empty intake leaves the wallet at 5")
    _tap(KEY_R)
    await _wait(45)
    _check(_loop.credits == 5 and _player.global_position.z > 35.9 and _loop._paid_ids.size() == 3,
        "R returned to the normal spawn and preserved exactly three payouts")
    print("RECYCLING_NATIVE_RESULT ", "FAIL" if _failed else "PASS")
    quit(1 if _failed else 0)


func _walk_to(z: float, sprint := false) -> void:
    await _look(0.0, -0.06)
    var key := KEY_W if _player.global_position.z > z else KEY_S
    if sprint:
        _key(KEY_SHIFT, true)
    _key(key, true)
    for tick in 960:
        var current := _player.global_position.z
        if (key == KEY_W and current <= z) or (key == KEY_S and current >= z):
            break
        if not Input.is_physical_key_pressed(key):
            _key(key, true)
        if sprint and not Input.is_physical_key_pressed(KEY_SHIFT):
            _key(KEY_SHIFT, true)
        await _wait(1)
    _key(key, false)
    if sprint:
        _key(KEY_SHIFT, false)
    var position := _player.global_position
    _check(absf(position.z - z) <= 0.15 and absf(position.x + 6.2) <= 0.10, "WASD reached sidewalk z=%.2f" % z)
    await _wait(9)


func _pickup(item: Litter, hurried := false) -> void:
    var point := item.global_position
    for child in item.get_children():
        if child is CollisionShape3D:
            point = child.global_position
            break
    await _aim_at(point)
    await _wait(2 if hurried else 16)
    _tap(KEY_E)
    await _wait(3 if hurried else 29)
    _check(_loop.held == item, "E picked up " + item.display_name)


func _feed(item: Litter) -> void:
    await _aim_at(_intake)
    await _wait(15)
    _tap(KEY_E)
    await _wait(5)
    _check(_loop.held == null and _loop.processor.is_busy(), "E fed " + item.display_name)


func _graphics_menu(panel: Control, item: Litter) -> void:
    _tap(KEY_F10)
    await _wait(18)
    _check(panel.visible and paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
        "F10 opened the graphics panel and paused movement")
    _tap(KEY_E)
    _tap(KEY_Q)
    await _wait(10)
    _check(_loop.held == item and _loop.credits == 0, "E/Q did not interact through the graphics panel")
    _tap(KEY_F10)
    await _wait(10)
    _check(not panel.visible and not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,
        "F10 closed the panel and returned mouse control")


func _jump() -> void:
    var start := _player.global_position.y
    var peak := start
    _tap(KEY_SPACE)
    for tick in 62:
        await _wait(1)
        peak = maxf(peak, _player.global_position.y)
    _check(peak - start > 0.56 and _player.is_walk_grounded(), "Space jumped and landed while carrying litter")


func _capture(label: String) -> void:
    print("RECYCLING_SCREEN ", label)
    _tap(KEY_F12)
    await _wait(10)


func _readout() -> String:
    var model := _loop.processor.get_parent().get_parent().get_node("Model")
    return (model.find_child("LiveStatus", true, false) as Label3D).text


func _processing(item_name: String) -> bool:
    return _readout() == "PROCESSING" \
        and (_loop.get_node("Hud/ReclaimStatus") as Label).text == "RECLAIM-01 shredding " + item_name


func _completed(reward: String) -> bool:
    var payout := _loop.get_node("Hud/Payout") as Label
    return _readout() == "COMPLETED" and payout.visible and payout.text.begins_with(reward + "  ·  ")


func _feedback() -> String:
    return (_loop.get_node("Hud/Feedback") as Label).text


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
    print("RECYCLING_INPUT t=%.2fs %s %s" % [float(_ticks_elapsed) / 60.0, "PASS" if condition else "FAIL", description])
    _failed = _failed or not condition
