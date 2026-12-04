extends SceneTree
## Deterministic Windows review. Drives the normal mouse, E/Q, N and WASD input paths.

const Demo := preload("res://scenes/gameplay/collection_playtest.tscn")
const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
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
    var demo := Demo.instantiate()
    root.add_child(demo)
    current_scene = demo
    _loop = demo.get_node("CollectionLoop")
    _player = demo.get_node("Street/FirstStreet/Player")
    _eye = _player.eye
    root.get_node("GraphicsSettings").select_preset("High", false)
    print("RECYCLING_NATIVE ", Engine.get_version_info().string, " ", root.size, " ", RenderingServer.get_video_adapter_name())
    await _wait(50)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if _loop.spawned.size() != 6:
        push_error("Native fixture did not spawn all six items.")
        quit(1)
        return
    _intake = _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    var wrapper := _loop.spawned[0]
    var bottle := _loop.spawned[1]
    var cardboard := _loop.spawned[2]

    await _pickup(wrapper)
    await _look(PI, -0.42)
    await _wait(35)
    _tap(KEY_Q)
    await _wait(55)
    _check(_loop.held == null and not wrapper.freeze, "Q dropped the wrapper into normal physics")
    await _pickup(wrapper)
    await _walk_to(_intake.z)
    await _deposit(wrapper, 1)

    _tap(KEY_N)
    await _wait(70)
    _check(bool(demo.get_node("Street/FirstStreet").get("night_mode")), "N switched to the real street night rig")
    await _walk_to(bottle.global_position.z)
    await _pickup(bottle)
    await _walk_to(_intake.z)
    await _deposit(bottle, 3)

    await _walk_to(cardboard.global_position.z)
    await _pickup(cardboard)
    await _walk_to(_intake.z)
    await _deposit(cardboard, 5)
    _tap(KEY_E)
    await _wait(55)
    _check(_loop.credits == 5 and _loop.held == null and not _loop.processor.is_busy(),
        "empty intake attempt leaves wallet at 5")
    print("RECYCLING_NATIVE_RESULT ", "FAIL" if _failed else "PASS")
    quit(1 if _failed else 0)


func _walk_to(z: float) -> void:
    await _look(0.0, -0.06)
    var key := KEY_W if _player.global_position.z > z else KEY_S
    _key(key, true)
    for tick in 150:
        var current := _player.global_position.z
        if (key == KEY_W and current <= z) or (key == KEY_S and current >= z):
            break
        if not Input.is_physical_key_pressed(key):
            _key(key, true)
        await _wait(1)
    _key(key, false)
    var position := _player.global_position
    _check(absf(position.z - z) <= 0.13 and absf(position.x + 6.2) <= 0.10, "WASD reached sidewalk z=%.2f" % z)
    await _wait(10)


func _pickup(item: Litter) -> void:
    var point := item.global_position
    for child in item.get_children():
        if child is CollisionShape3D:
            point = child.global_position
            break
    await _aim_at(point)
    await _wait(23)
    _tap(KEY_E)
    await _wait(45)
    _check(_loop.held == item, "E picked up " + item.display_name)


func _deposit(item: Litter, expected: int) -> void:
    var item_name := item.display_name
    await _aim_at(_intake)
    await _wait(22)
    _tap(KEY_E)
    await _wait(18)
    _check(_loop.held == null and _loop.processor.is_busy(), "E fed " + item_name)
    await _wait(135)
    _check(not is_instance_valid(item) and _loop.credits == expected, "%s processed, wallet=%d" % [item_name, expected])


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
