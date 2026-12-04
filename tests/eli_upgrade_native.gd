extends "res://tests/recycling_native_review.gd"
## Continuous normal-input review from spawn to earned purchase and a two-piece return.

const Hub := preload("res://scripts/gameplay/eli_hub_upgrade.gd")

var _hall: Node3D
var _hub: Hub


func _run() -> void:
    if DisplayServer.get_name() != "Windows" or RenderingServer.get_current_rendering_driver_name() != "d3d12":
        push_error("Expected Windows Forward+ / D3D12.")
        quit(1)
        return
    if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
        quit(1)
        return
    await scene_changed
    var main := current_scene
    _loop = main.get_node("CollectionLoop")
    _player = main.get_node("FirstStreet/Player")
    _eye = _player.eye
    _hub = main.get_node("EliHubUpgrade")
    _hall = main.get_node("FirstStreet/Architecture/EliOperationsHub")
    root.get_node("GraphicsSettings").select_preset("High", false)
    await _wait(42)
    if _loop.spawned.size() != 6:
        push_error("Main scene requires all six items.")
        quit(1)
        return
    print("ELI_NATIVE ", main.scene_file_path, " ", Engine.get_version_info().string, " ", root.size,
        " ", RenderingServer.get_video_adapter_name())
    _check(_loop.credits == 0 and _loop.carry_capacity() == 1 and _player.global_position.z > 35.9,
        "normal spawn with starter gloves and empty wallet")
    _intake = _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    var wrapper := _loop.spawned[0]
    var bottle := _loop.spawned[1]
    var cardboard := _loop.spawned[2]
    var scrap := _loop.spawned[4]
    var bag := _loop.spawned[5]

    await _walk_to(34.35)
    await _pickup(wrapper)
    await _walk_to(_intake.z, true)
    await _feed(wrapper)
    await _wait(102)
    _check(_loop.credits == 1, "earned 1 credit from the wrapper")
    await _pickup(bottle)
    await _feed(bottle)
    await _wait(102)
    _check(_loop.credits == 3, "earned 2 credits from the bottle")
    await _walk_to(bag.global_position.z, true)
    await _pickup(bag)
    await _walk_to(_intake.z, true)
    await _feed(bag)
    await _wait(102)
    _check(_loop.credits == 7, "earned 7 total credits in play")
    if _loop.credits != 7:
        quit(1)
        return

    await _walk_to(24.75, true)
    await _walk_point(_hall_point(3.25, 2.0))
    await _walk_point(_hall_point(3.25, -1.70))
    await _walk_point(_hall_point(-4.98, -1.70))
    await _walk_point(_hall_point(-4.98, -2.61))
    await _open_station(_hub.bench_path, "price")
    var buy := _hub.get_node("%Buy") as Button
    _check(buy.has_focus() and not buy.disabled and "6 credits" in buy.text, "bench shows the price and focuses Buy & equip")
    _tap(KEY_TAB)
    _check((_hub.get_node("%Close") as Button).has_focus(), "Tab moves to Return")
    _tap(KEY_TAB)
    _check(buy.has_focus(), "Tab wraps back to Buy & equip")
    _tap(KEY_F10)
    await _wait(12)
    _check(paused and not (main.get_node("GraphicsSettingsMenu/Overlay/GraphicsPanel") as Control).visible,
        "F10 cannot open a second modal over the bench")
    _tap(KEY_ENTER)
    await _wait(36)
    _check(_loop.credits == 1 and _loop.carry_capacity() == 2, "Enter spent exactly six credits and equipped the harness")
    print("ELI_FRAME equipped ", float(_ticks_elapsed) / 60.0)
    await _wait(24)
    _tap(KEY_ESCAPE)
    await _wait(11)
    _check(not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Esc restored mouse capture and movement")
    if paused:
        quit(1)
        return

    await _walk_point(_hall_point(-4.98, -1.70))
    await _walk_point(_hall_point(-0.89, -1.70))
    await _walk_point(_hall_point(-0.89, -2.57))
    await _open_station(_hub.notebook_path, "notebook")
    _check("Carry harness equipped" in (_hub.get_node("%Kit") as Label).text and not buy.visible,
        "notebook shows the equipped kit and next milestone")
    _tap(KEY_ESCAPE)
    await _wait(8)
    if paused:
        quit(1)
        return

    await _walk_point(_hall_point(-0.89, -1.70))
    await _walk_point(_hall_point(3.25, -1.70))
    await _walk_point(_hall_point(3.25, 2.0))
    await _walk_point(Vector3(-6.2, 0.0, 24.75))
    await _walk_to(0.0, true)
    await _walk_point(Vector3(6.2, 0.0, 0.0), true)
    await _walk_point(Vector3(6.2, 0.0, scrap.global_position.z), true)
    await _pickup(scrap)
    await _walk_point(Vector3(6.2, 0.0, 0.0), true)
    await _walk_point(Vector3(-6.2, 0.0, 0.0), true)
    await _walk_to(cardboard.global_position.z, true)
    var shape := cardboard.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
    await _aim_at(shape.global_position)
    await _wait(12)
    _tap(KEY_E)
    await _wait(24)
    _check(_loop.held == scrap and _loop.spare == cardboard and _loop.carry_count() == 2,
        "two original items now travel together on the equipped harness")
    await _look(0.0, -0.08)
    print("ELI_FRAME dual-carry ", float(_ticks_elapsed) / 60.0)
    await _wait(35)
    _tap(KEY_N)
    await _walk_to(_intake.z)
    await _aim_at(_intake)
    _tap(KEY_E)
    await _wait(9)
    _check(_loop.held == cardboard and _loop.processor.is_busy() and _loop.credits == 1,
        "first feed promotes the other item and has no early payout")
    _tap(KEY_E)
    await _wait(10)
    _check(_loop.held == cardboard and _processing("Scrap bracket"), "busy feed preserves the second item")
    await _wait(96)
    _check(_loop.credits == 6, "scrap settled at 6 credits")
    await _feed(cardboard)
    await _wait(109)
    _check(_loop.credits == 8 and _loop._paid_ids.size() == 5 and _loop.carry_count() == 0,
        "two distinct payouts finished the upgraded trip at 8 credits")
    print("ELI_FRAME final-wallet ", float(_ticks_elapsed) / 60.0)
    await _wait(26)
    if "--all-litter" in OS.get_cmdline_user_args():
        var can := _loop.spawned[3]
        await _walk_to(0.0, true)
        await _walk_point(Vector3(6.2, 0.0, 0.0), true)
        await _walk_point(Vector3(6.2, 0.0, can.global_position.z), true)
        await _pickup(can)
        await _walk_point(Vector3(6.2, 0.0, 0.0), true)
        await _walk_point(Vector3(-6.2, 0.0, 0.0), true)
        await _walk_to(_intake.z, true)
        await _feed(can)
        _tap(KEY_E)
        await _wait(7)
        _check(_processing("Crushed can") and _loop.credits == 8, "sixth item preserves the active processing cue")
        await _wait(104)
        _check(_completed("+3 credits") and _loop.credits == 11 and _loop._paid_ids.size() == 6,
            "all six original items paid once; 17 earned, 6 spent, 11 remaining")
    print("NOWASTE_ELI_NATIVE_", "FAIL" if _failed else "PASS")
    quit(1 if _failed else 0)


func _open_station(path: NodePath, label: String) -> void:
    var marker := _hub.get_node(path) as Marker3D
    await _aim_at(marker.to_global(Vector3(0.0, 0.08, 0.08)))
    await _wait(10)
    _tap(KEY_E)
    await _wait(30)
    _check(paused and (_hub.get_node("Overlay") as Control).visible, "E opens the " + label + " view")
    print("ELI_FRAME ", label, " ", float(_ticks_elapsed) / 60.0)
    await _wait(30)


func _hall_point(x: float, z: float) -> Vector3:
    return _hall.to_global(Vector3(x, 0.054, z))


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
