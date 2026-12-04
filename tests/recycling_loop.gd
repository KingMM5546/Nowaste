extends RefCounted

const Harness := preload("res://scenes/gameplay/collection_playtest.tscn")
const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")

var failures := PackedStringArray()
var _tree: SceneTree
var _scene: Node3D
var _loop: Loop
var _player: CharacterBody3D
var _eye: Camera3D


func run(tree: SceneTree, main: Node3D) -> PackedStringArray:
    _tree = tree
    _bind(main, main)
    await _ticks(12)
    _verify_single_loop()
    var kinds := {}
    for item in _loop.spawned:
        kinds[item.kind] = true
        _expect(absf(item.global_position.x) > 4.5 and absf(item.global_position.x) < 9.1
            and absf(item.global_position.z) < 42.0 and absf(item.global_position.z) > 2.0,
            item.display_name + " starts on a playable sidewalk clear of the crossing")
    _expect(_loop.spawned.size() == 6 and kinds.size() == 6,
        "main scene has six unique original wrappers")
    if _loop.spawned.size() == 6:
        await _exercise()
    main.queue_free()
    await _tree.process_frame
    await _verify_harness()
    if failures.is_empty():
        print("NOWASTE_RECYCLING_OK: main and harness each have one loop, six reachable main placements, carry/drop, stable ready/processing/completed states, six unique payouts, and reset integrity")
    return failures


func _bind(scene: Node3D, main: Node3D) -> void:
    _scene = scene
    _loop = main.get_node("CollectionLoop")
    _player = main.get_node("FirstStreet/Player")
    _eye = _player.get_node("Camera3D")


func _verify_single_loop() -> void:
    var nodes := _scene.find_children("*", "", true, false)
    _expect(nodes.filter(func(node: Node) -> bool: return node.get_script() == Loop).size() == 1,
        "scene owns exactly one collection input handler")
    _expect(nodes.filter(func(node: Node) -> bool: return node.get_script() == Processor).size() == 1,
        "scene owns exactly one processor")
    _expect(_scene.find_children("Hud", "CanvasLayer", true, false).size() == 1,
        "scene has exactly one collection HUD")
    _expect(_eye.has_node("CollectionGripSocket") and _loop.get_node(_loop.intake_path) == _loop.processor.get_parent(),
        "grip and processor bind to the live camera and intake")


func _verify_harness() -> void:
    var fixture := Harness.instantiate()
    var positions: PackedVector3Array = fixture.fixture_points
    positions.append(positions[0]) # Occupied by the first asset.
    positions.append(positions[0] + Vector3.UP * 2.0) # No support within probe range.
    var obstructed := Vector3(-7.1, 0.0, -31.7)
    positions.append(obstructed)
    fixture.fixture_points = positions
    _bind(fixture, fixture.get_node("Street"))
    _wall(obstructed + Vector3.UP * 0.42, Vector3(0.6, 0.84, 0.6))
    _tree.root.add_child(fixture)
    await _ticks(12)
    _verify_single_loop()
    var sequence := Loop.spawn_order(93, positions.size())
    _expect(sequence == Loop.spawn_order(93, positions.size()), "seeded rotation is repeatable")
    _expect(sequence != Loop.spawn_order(94, positions.size()), "changing the seed changes rotation")
    var expected_slots := [0, 1, 2, 3, 4, 5]
    var placed := _loop.spawned.map(func(item: Litter) -> int: return item.item_id)
    _expect(placed == expected_slots, "harness rejects occupied, unsupported, and walled-in positions")
    _expect(absf(_player.global_position.z + 25.0) < 0.1, "harness preserves the near-recycler start")
    print("NOWASTE_RECYCLING_HARNESS: valid spawn IDs ", placed)
    fixture.queue_free()
    await _tree.process_frame


func _exercise() -> void:
    _expect(_state_matches(Processor.State.READY), "main cabinet starts ready with only the live legend")
    for item in _loop.spawned:
        await _near(item)
        _eye.look_at(_item_point(item))
        _expect(_loop._aim(_loop.reach).get("collider") == item,
            item.display_name + " is reachable from its sidewalk")
        _expect((_player.collision_mask & item.collision_layer) == 0,
            item.display_name + " does not block the player's walking lane")

    var first := _loop.spawned[0]
    var second := _loop.spawned[1]
    var third := _loop.spawned[2]
    var amounts := [first.credits, second.credits, third.credits]
    var names := [first.display_name, second.display_name, third.display_name]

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
    for repeat in 3:
        _use(intake_point)
        await _ticks(2)
    _expect(_processing(names[0]) and _loop.credits == 0,
        "repeat E with empty hands leaves cabinet and HUD processing feedback intact")
    await _near(second)
    _use(_item_point(second))
    await _stand(Vector3(-6.2, 0.04, intake_point.z))
    _use(intake_point)
    _expect(_loop.held == second and _processing(names[0]),
        "busy intake retains the next held item")
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 5)
    _expect(not is_instance_valid(first) and _loop.credits == amounts[0], "one completion pays once and removes item")
    _expect(_payout_matches(names[0], amounts[0]), "first completion updates cabinet, HUD and payout")

    _use(intake_point)
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 5)
    _expect(not is_instance_valid(second) and _loop.credits == amounts[0] + amounts[1], "next item can start during the completed display")
    _use(intake_point)
    _expect(_payout_matches(names[1], amounts[1]), "empty repeat preserves the completed readout and payout")
    await _ticks(ceili(Processor.COMPLETED_SECONDS * 60.0))
    _expect(_state_matches(Processor.State.READY), "completion times out to ready")
    _use(intake_point)
    _expect(_loop.held == null and _feedback() == "Hold a piece of litter to feed the intake", "empty intake has feedback")
    await _near(third)
    _use(_item_point(third))
    await _stand(Vector3(-6.2, 0.04, intake_point.z))
    _use(intake_point)
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 5)
    var total: int = amounts[0] + amounts[1] + amounts[2]
    _expect(not is_instance_valid(third) and _loop.credits == total, "third original asset completes the loop")
    _expect(_payout_matches(names[2], amounts[2]), "third completion shows its own payout")
    for attempt in 3:
        _use(intake_point)
    var fourth := _loop.spawned[3]
    await _near(fourth)
    _use(_item_point(fourth))
    var reset := InputEventKey.new()
    reset.keycode = KEY_R
    reset.pressed = true
    Input.parse_input_event(reset)
    Input.flush_buffered_events()
    await _ticks(2)
    _expect(_player.global_position.z > 35.0 and _loop.credits == total and _loop._paid_ids.size() == 3,
        "repeat inputs and player reset neither duplicate credits nor restore consumed items")
    _expect(_loop.held == fourth and _loop.spawned.filter(func(item: Variant) -> bool: return is_instance_valid(item)).size() == 3,
        "reset keeps the held item and the original number of remaining items")

    for slot in range(3, 6):
        var item := _loop.spawned[slot]
        var item_id := item.item_id
        var item_name := item.display_name
        var amount := item.credits
        if _loop.held != item:
            await _near(item)
            _use(_item_point(item))
        await _stand(Vector3(-6.2, 0.04, intake_point.z))
        _use(intake_point)
        _use(intake_point)
        _expect(_processing(item_name) and _loop.credits == total, item_name + " shows stable processing before payout")
        await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 5)
        total += amount
        _expect(_payout_matches(item_name, amount), item_name + " receives its labeled payout")
        _loop._credit_wallet(item_id, "duplicate", amount)
        _expect(_loop.credits == total and _payout_matches(item_name, amount),
            item_name + " pays once and ignores a repeated ledger event")
    _expect(total == 17 and _loop._paid_ids.size() == 6 and _loop.spawned.filter(func(item: Variant) -> bool: return is_instance_valid(item)).is_empty(),
        "all six originals consumed exactly once for 17 credits")


func _state_matches(expected: Processor.State) -> bool:
    var model := _loop.processor.get_parent().get_parent().get_node("Model")
    var readout := model.find_child("LiveStatus", true, false) as Label3D
    var old_legend := model.find_child("ReadyLegend", true, false) as MeshInstance3D
    return _loop.processor.state == expected and readout != null and readout.text == Processor.STATUS_TEXT[expected] \
        and readout.modulate == Processor.STATUS_COLOR[expected] and not old_legend.visible


func _processing(item_name: String) -> bool:
    return _state_matches(Processor.State.PROCESSING) \
        and (_loop.get_node("Hud/ReclaimStatus") as Label).text == "RECLAIM-01 shredding " + item_name


func _payout_matches(item_name: String, amount: int) -> bool:
    var payout := _loop.get_node("Hud/Payout") as Label
    return _state_matches(Processor.State.COMPLETED) and payout.visible \
        and (_loop.get_node("Hud/ReclaimStatus") as Label).text == "RECLAIM-01  ·  Completed" \
        and payout.text == "+%s  ·  %s recycled" % [Loop.format_credits(amount), item_name]


func _near(item: Node3D) -> void:
    await _stand(Vector3(signf(item.global_position.x) * 6.2, 0.04, item.global_position.z))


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
    _scene.add_child(wall)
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
