extends "res://tests/recycling_native_review.gd"
## Earn the established upgrade through physical returns, then carry and return two pieces.

const Hub := preload("res://scripts/gameplay/eli_hub_upgrade.gd")
var _hall: Node3D
var _hub: Hub


func _run() -> void:
    var main := await _launch()
    if main == null:
        return
    _hub = main.get_node("EliHubUpgrade")
    _hall = main.get_node("FirstStreet/Architecture/EliOperationsHub")
    var wrapper := _loop.spawned[0]
    var bottle := _loop.spawned[1]
    var cardboard := _loop.spawned[2]
    var scrap := _loop.spawned[4]
    var bag := _loop.spawned[5]

    await _walk_to(34.35)
    await _pickup(wrapper)
    _frame("carrying-raw")
    await _recycle(wrapper, 1, true)
    await _walk_to(bottle.global_position.z)
    await _pickup(bottle)
    await _recycle(bottle, 3)
    await _walk_to(bag.global_position.z, true)
    await _pickup(bag)
    await _recycle(bag, 7)
    if _loop.credits != 7:
        _finish("PHYSICAL_UPGRADE_NATIVE_")
        return

    await _walk_to(24.75, true)
    await _walk_point(_hall_point(3.25, 2.0))
    await _walk_point(_hall_point(3.25, -1.70))
    await _walk_point(_hall_point(-4.98, -1.70))
    await _walk_point(_hall_point(-4.98, -2.61))
    await _open_station(_hub.bench_path)
    var buy := _hub.get_node("%Buy") as Button
    _check(buy.has_focus() and not buy.disabled, "bench offers the six-credit equipment after actual returns")
    _frame("bench-price")
    await _wait(28)
    _tap(KEY_ENTER)
    await _wait(30)
    _check(_loop.credits == 1 and _loop.carry_capacity() == 2, "real purchase spends six and equips the two-slot harness")
    _frame("harness-equipped")
    _tap(KEY_F10)
    await _wait(8)
    _check(paused and not (main.get_node("GraphicsSettingsMenu/Overlay/GraphicsPanel") as Control).visible, "bench keeps the modal focus")
    _tap(KEY_ESCAPE)
    await _wait(10)
    _check(not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Esc restores gameplay")
    if paused:
        quit(1)
        return

    await _walk_point(_hall_point(-4.98, -1.70))
    await _walk_point(_hall_point(-0.89, -1.70))
    await _walk_point(_hall_point(-0.89, -2.57))
    await _open_station(_hub.notebook_path)
    _check("Carry harness equipped" in (_hub.get_node("%Kit") as Label).text, "skills notebook shows the equipped kit")
    _frame("skills-notebook")
    await _wait(22)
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
    await _pickup(cardboard)
    _check(_loop.held == scrap and _loop.spare == cardboard, "both raw items travel together on the harness")
    await _look(0.0, -0.08)
    _frame("dual-carry")
    await _wait(30)
    _tap(KEY_N)
    await _recycle(scrap, 6, true)
    _check(_loop.held == cardboard, "return accepts the brick and preserves the other raw item")
    await _recycle(cardboard, 8, true)
    _check(_loop.carry_count() == 0 and _loop._paid_ids.size() == 5, "paired trip settled two actual outputs once")

    if "--all-litter" in OS.get_cmdline_user_args():
        var can := _loop.spawned[3]
        await _walk_to(0.0, true)
        await _walk_point(Vector3(6.2, 0.0, 0.0), true)
        await _walk_point(Vector3(6.2, 0.0, can.global_position.z), true)
        await _pickup(can)
        await _walk_point(Vector3(6.2, 0.0, 0.0), true)
        await _walk_point(Vector3(-6.2, 0.0, 0.0), true)
        await _recycle(can, 11)
        _check(_loop._paid_ids.size() == 6, "all six original pieces returned once for 17 earned credits and six spent")
    _finish("PHYSICAL_UPGRADE_NATIVE_")


func _open_station(path: NodePath) -> void:
    var marker := _hub.get_node(path) as Marker3D
    await _aim_at(marker.to_global(Vector3(0.0, 0.08, 0.08)))
    await _wait(10)
    _tap(KEY_E)
    await _wait(28)
    _check(paused and (_hub.get_node("Overlay") as Control).visible, "the existing hub station opens with E")


func _hall_point(x: float, z: float) -> Vector3:
    return _hall.to_global(Vector3(x, 0.054, z))
