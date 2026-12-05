extends SceneTree
## Compare the same two stock pickup sites on fresh copies of the configured street.
## Faster deterministic run: godot --headless --path . --fixed-fps 60 --script res://tests/carry_harness_route.gd

const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Depot := Vector3(-6.2, 0.04, -29.0)

var _loop: Loop
var _player: CharacterBody3D
var _eye: Camera3D
var _intake: Vector3
var _ticks := 0
var _distance := 0.0
var _failed := false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var scene := load(str(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
    for repetition in range(1, 3):
        var basic := await _trial(scene, false, repetition)
        var upgraded := await _trial(scene, true, repetition)
        var improvement := 100.0 * (basic / upgraded - 1.0)
        print("HARNESS_COMPARISON trial=%d gain=%.2f%%" % [repetition, improvement])
        _check(improvement >= 30.0, "same-route throughput improves at least 30%")
    print("NOWASTE_HARNESS_BENCHMARK_", "FAIL" if _failed else "OK")
    quit(1 if _failed else 0)


func _trial(scene: PackedScene, equipped: bool, repetition: int) -> float:
    var main := scene.instantiate()
    root.add_child(main)
    _loop = main.get_node("CollectionLoop")
    _player = main.get_node("FirstStreet/Player")
    _eye = _player.get_node("Camera3D")
    _player.global_position = Depot
    await _wait(12)
    if equipped:
        # Only the timing fixture seeds funds. The smoke and native purchase earn them in play.
        _loop.credits = Loop.HARNESS_COST
        _check(_loop.buy_carry_harness() == Loop.PurchaseResult.EQUIPPED, "timing fixture equips the actual upgrade")
    if _loop.spawned.size() != 6 or _loop.processor == null:
        _check(false, "benchmark requires the six stock items and the real recycler")
        main.queue_free()
        await process_frame
        return 1.0

    _intake = _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    var wrapper := _loop.spawned[0]
    var bag := _loop.spawned[5]
    _check(wrapper.kind == "food_wrapper" and bag.kind == "refuse_bag", "both trials use the same named stock items")
    _ticks = 0
    _distance = 0.0
    await _pickup(wrapper)
    if not equipped:
        await _walk(Depot.z)
        await _feed(1)
    await _pickup(bag)
    await _walk(Depot.z)
    if equipped:
        await _feed(1)
    await _feed(5)
    var seconds := float(_ticks) / float(Engine.physics_ticks_per_second)
    print("HARNESS_ROUTE trial=%d kit=%s metres=%.2f ticks=%d seconds=%.2f items_min=%.3f payouts=%d wallet=%d returns=%d" % [
        repetition, "harness" if equipped else "starter", _distance, _ticks, seconds, 120.0 / seconds,
        _loop._paid_ids.size(), _loop.credits, 1 if equipped else 2])
    _check(_loop._paid_ids.size() == 2 and _loop.credits == 5 and _loop.carry_count() == 0,
        "both original objects recycled exactly once")
    main.queue_free()
    await process_frame
    return seconds


func _pickup(item: Litter) -> void:
    await _walk(item.global_position.z)
    var point := item.global_position
    for child in item.get_children():
        if child is CollisionShape3D:
            point = child.global_position
            break
    _use(point)
    await _wait(30)
    _check(_loop.held == item or _loop.spare == item, "picked up " + item.display_name)


func _feed(expected_balance: int) -> void:
    _use(_intake)
    await _wait(22)
    _check(_loop.processor.is_busy(), "real intake accepted the held item")
    for tick in 125:
        if _loop.processor.output_item() != null:
            break
        await _wait(1)
    var output := _loop.processor.output_item()
    if output == null:
        _check(false, "press produced no output")
        return
    await _pickup(output)
    await _walk(_loop.return_slot.global_position.z)
    _use(_loop.return_slot.to_global(Vector3(0.0, 0.0, 0.027)))
    await _wait(39)
    _check(_loop.credits == expected_balance, "ledger reached %d credits only after return" % expected_balance)
    await _walk(Depot.z)


func _use(point: Vector3) -> void:
    _eye.look_at(point)
    _loop._use(_loop._aim(_loop.reach))


func _walk(z: float) -> void:
    _player.rotation.y = 0.0
    _eye.rotation.x = 0.0
    var key := KEY_W if _player.global_position.z > z else KEY_S
    _key(key, true)
    for tick in 900:
        var start := _player.global_position
        if (key == KEY_W and start.z <= z) or (key == KEY_S and start.z >= z):
            break
        await _wait(1)
        var delta := _player.global_position - start
        _distance += Vector2(delta.x, delta.z).length()
    _key(key, false)
    _check(absf(_player.global_position.z - z) < 0.13
        and absf(_player.global_position.x - Depot.x) < 0.10, "unobstructed stock route")
    await _wait(2)


func _key(key: Key, pressed: bool) -> void:
    var input := InputEventKey.new()
    input.keycode = key
    input.physical_keycode = key
    input.pressed = pressed
    Input.parse_input_event(input)
    Input.flush_buffered_events()


func _wait(count: int) -> void:
    for tick in count:
        await physics_frame
        _ticks += 1


func _check(passed: bool, purpose: String) -> void:
    if not passed:
        push_error(purpose)
        _failed = true
