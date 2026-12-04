extends RefCounted

const Demo := preload("res://scenes/gameplay/collection_playtest.tscn")
const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")

var failures := PackedStringArray()
var _tree: SceneTree
var _demo: Node3D
var _loop: Loop
var _player: CharacterBody3D
var _eye: Camera3D


func run(tree: SceneTree) -> PackedStringArray:
    _tree = tree
    _demo = Demo.instantiate()
    _loop = _demo.get_node("CollectionLoop")
    var positions := _loop.spawn_points
    positions.append(positions[0]) # Occupied by the first asset.
    positions.append(positions[0] + Vector3.UP * 2.0) # No floor within the placement probe's range.
    var obstructed := Vector3(-7.1, 0.0, -31.7)
    positions.append(obstructed)
    var obstacle := _wall(obstructed + Vector3.UP * 0.42, Vector3(0.6, 0.84, 0.6))
    _loop.spawn_points = positions
    _tree.root.add_child(_demo)
    _player = _demo.get_node("Street/FirstStreet/Player")
    _eye = _player.get_node("Camera3D")
    await _ticks(12)
    obstacle.queue_free()
    var sequence := Loop.spawn_order(93, positions.size())
    _expect(sequence == Loop.spawn_order(93, positions.size()), "seeded rotation is repeatable")
    _expect(sequence != Loop.spawn_order(94, positions.size()), "changing the seed changes rotation")
    var kinds := {}
    for item in _loop.spawned:
        kinds[item.kind] = true
    print("Recycling fixture placed ", _loop.spawned.map(func(item: Litter) -> int: return item.item_id))
    _expect(_loop.spawned.size() == 6 and kinds.size() == 6,
        "all six assets exist and occupied, unsupported, and walled-in positions were rejected")
    if _loop.spawned.size() == 6:
        await _exercise()
    _demo.queue_free()
    await _tree.process_frame
    if failures.is_empty():
        print("NOWASTE_RECYCLING_OK: six seeded assets reachable from the sidewalk, reach, occlusion, anchored carry, blocked/physical drop, empty/busy intake, three payouts, reset, no duplicate credits")
    return failures


func _exercise() -> void:
    for item in _loop.spawned:
        await _near(item)
        _eye.look_at(_item_point(item))
        _expect(_loop._aim(_loop.reach).get("collider") == item,
            item.display_name + " is reachable from the west sidewalk")
        _expect((_player.collision_mask & item.collision_layer) == 0,
            item.display_name + " does not block the player's walking lane")

    var first := _loop.spawned[0]
    var second := _loop.spawned[1]
    var third := _loop.spawned[2]
    var amounts := [first.credits, second.credits, third.credits]

    await _stand(Vector3(-6.2, 0.04, first.global_position.z + 2.95))
    var first_center := _item_point(first)
    _use(first_center)
    _expect(_loop.held == null and _feedback() == "Move closer", "out-of-range ray rejects pickup")
    await _near(first)
    var occluder := _wall(_eye.global_position.lerp(_item_point(first), 0.53), Vector3(0.38, 0.59, 0.38))
    await _ticks(2)
    _use(_item_point(first))
    _expect(_loop.held == null and _feedback() == "Aim at reachable litter", "solid geometry occludes litter")
    occluder.queue_free()
    await _ticks(2)

    _use(_item_point(first))
    _expect(_loop.held == first and first.state == Litter.State.HELD, "near unobstructed pickup works")
    if _loop.held != first:
        return
    _expect((first.global_transform * first.grip).is_equal_approx((first.get_parent() as Node3D).global_transform),
        "wrapper anchor is flush with the grip socket")
    _use(_item_point(second))
    _expect(_loop.held == first and _feedback().begins_with("Hands full"), "one slot protects the carried item")

    _player.rotation.y = PI
    var barrier := _wall(_player.global_position + Vector3(0.0, 0.5, 0.53), Vector3(0.6, 1.0, 0.13))
    await _ticks(2)
    _loop._drop()
    _expect(_loop.held == first and _feedback() == "No clear ground to drop here", "drop cannot pass through a barrier")
    barrier.queue_free()
    await _ticks(2)
    _loop._drop()
    _expect(_loop.held == null and not first.freeze and first.state == Litter.State.WORLD, "drop restores a physical item")
    if _loop.held != null:
        return
    await _ticks(30)
    _loop._drop()
    _expect(_feedback() == "Your hands are empty", "empty drop has feedback")
    _use(_item_point(first))
    _expect(_loop.held == first, "same dropped item can be retrieved")
    if _loop.held != first:
        return

    var intake_point := _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    await _stand(Vector3(-6.2, 0.04, intake_point.z))
    _use(intake_point)
    _expect(_loop.held == null and _loop.processor.is_busy() and _loop.credits == 0,
        "deposited item processes before payout")
    if _loop.held != null or not _loop.processor.is_busy():
        return
    await _near(second)
    _use(_item_point(second))
    await _stand(Vector3(-6.2, 0.04, intake_point.z))
    _use(intake_point)
    _expect(_loop.held == second and _feedback().begins_with("RECLAIM-01 is busy"),
        "busy intake retains the next held item")
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 5)
    _expect(not is_instance_valid(first) and _loop.credits == amounts[0], "one completion pays once and removes item")

    _use(intake_point)
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 5)
    _expect(not is_instance_valid(second) and _loop.credits == amounts[0] + amounts[1], "second item can process independently")
    _use(intake_point)
    _expect(_loop.held == null and _feedback() == "Hold a piece of litter to feed the intake", "empty intake has feedback")
    await _near(third)
    _use(_item_point(third))
    await _stand(Vector3(-6.2, 0.04, intake_point.z))
    _use(intake_point)
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 5)
    var total: int = amounts[0] + amounts[1] + amounts[2]
    _expect(not is_instance_valid(third) and _loop.credits == total, "third original asset completes the loop")
    for attempt in 3:
        _use(intake_point)
    var reset := InputEventKey.new()
    reset.keycode = KEY_R
    reset.pressed = true
    Input.parse_input_event(reset)
    Input.flush_buffered_events()
    await _ticks(2)
    _expect(_player.global_position.z > 35.0 and _loop.credits == total and _loop._paid_ids.size() == 3,
        "repeat inputs and player reset neither duplicate credits nor restore consumed items")


func _near(item: Node3D) -> void:
    await _stand(Vector3(-6.2, 0.04, item.global_position.z))


func _stand(location: Vector3) -> void:
    _player.global_position = location
    _player.velocity = Vector3.ZERO
    await _ticks(3)


func _ticks(count: int) -> void:
    for tick in count:
        await _tree.physics_frame


func _wall(location: Vector3, size: Vector3) -> StaticBody3D:
    var wall := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    wall.add_child(shape)
    wall.position = location
    _demo.add_child(wall)
    return wall


func _item_point(item: Node3D) -> Vector3:
    for child in item.get_children():
        if child is CollisionShape3D:
            return child.global_position
    return item.global_position


func _use(point: Vector3) -> void:
    _eye.look_at(point)
    _loop._use(_loop._aim(_loop.reach))


func _feedback() -> String:
    return (_loop.get_node("Hud/Feedback") as Label).text


func _expect(condition: bool, description: String) -> void:
    if not condition:
        failures.append(description)
