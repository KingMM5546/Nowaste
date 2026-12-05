extends "res://tests/recycling_test_driver.gd"

const Harness := preload("res://scenes/gameplay/collection_playtest.tscn")


func run(owner: SceneTree, normal: Node3D) -> PackedStringArray:
    bind(owner, normal)
    await ticks(20)
    _verify_station_counts()
    expect(loop.spawned.size() == 6, "all six authored placements spawn")
    if loop.spawned.size() == 6 and loop.processor != null and loop.return_slot != null:
        await _exercise()
    normal.queue_free()
    await tree.process_frame
    await _check_harness()
    if failures.is_empty():
        print("NOWASTE_RECYCLING_OK: physical grip/feed/press/output/pickup/return, six unique settlements, reset and harness wiring")
    return failures


func _verify_station_counts() -> void:
    expect(main.find_children("CollectionLoop", "", true, false).size() == 1, "one normal collection loop")
    expect(main.find_children("ProcessingMouth", "Area3D", true, false).size() == 1, "one press intake")
    expect(main.find_children("PaymentSlot", "Area3D", true, false).size() == 1, "one distinct return slot")


func _exercise() -> void:
    expect(loop.processor.state == Processor.State.READY, "press starts ready")
    var first := loop.spawned[0]
    await stand(Vector3(-6.2, 0.04, first.global_position.z + 3.10))
    use(point_at(first))
    expect(loop.held == null and label_text("Feedback") == "Move closer", "distant litter is rejected")
    await near(first)
    var obstruction := make_wall(eye.global_position.lerp(point_at(first), 0.45), Vector3(0.5, 0.5, 0.5))
    await ticks(3)
    use(point_at(first))
    await ticks(3)
    expect(loop.held == null and loop._action_socket == null, "solid wall occludes pickup")
    obstruction.queue_free()
    await ticks(3)
    use(point_at(first))
    await ticks(6)
    expect(first.state == Item.State.WORLD and loop.held == null, "pickup waits for hand contact")
    await ticks(28)
    expect(loop.held == first and _anchored(first), "pickup attaches the original body at its grip")

    await near(loop.return_slot)
    use(return_point())
    expect(loop.held == first and loop.credits == 0 and loop._action_socket == null,
        "raw litter cannot enter the payment slot")
    await near(loop.processor)
    use(press_point())
    await ticks(7)
    expect(loop.held == first and loop.processor.state == Processor.State.READY, "feed waits for hand contact")
    await ticks(14)
    expect(first.state == Item.State.PROCESSING and loop.processor.is_busy(), "accepted handoff enters the mechanical cycle")
    var rollers := loop.processor._rollers.keys()
    expect(not rollers.is_empty(), "the original rollers are bound to the mechanical drive")
    use(press_point())
    await ticks(13)
    use(press_point())
    expect("pressing Food wrapper" in label_text("ReclaimStatus") and loop.credits == 0,
        "repeat E preserves active feedback and grants nothing")
    await ticks(100)
    expect(loop.credits == 0 and loop.processor.output_item() == first and first.processed, "output is physical and earns nothing yet")
    expect(loop.processor.state == Processor.State.COMPLETED and first.freeze, "brick is seated before collection")
    expect(first.get_parent().name == "OutputRest" and first.form_name() == "Pressed brick", "formed piece sits in the real tray")
    if loop.processor.output_item() != first:
        return

    var second := loop.spawned[1]
    await take(second)
    await near(loop.processor)
    use(press_point())
    expect(loop.held == second and loop.processor.output_item() == first and loop.credits == 0,
        "a full output tray blocks another raw feed without taking it")
    loop._drop()
    await ticks(50)
    expect(loop.held == null and second.state == Item.State.WORLD, "raw item can be set down to clear the tray")
    if loop.held != null:
        return
    await take(first)
    expect(loop.held == first and _anchored(first), "brick requires a separate physical pickup")
    await near(loop.processor)
    use(press_point())
    expect(loop.held == first and loop.credits == 0 and not loop.processor.is_busy(), "pressed material cannot be fed again")
    await stand(Vector3(-6.2, 0.04, -33.0))
    eye.rotation = Vector3.ZERO
    await ticks(2)
    loop._queued_key = KEY_Q
    await ticks(5)
    expect(loop.held == first, "Q starts a release gesture and retains custody before contact")
    var hand_height := first.global_position.y
    for frame in range(25):
        if not first.freeze:
            break
        hand_height = first.global_position.y
        await ticks(1)
    expect(not first.freeze and absf(first.global_position.y - hand_height) < 0.04
        and first.global_position.y > player.global_position.y + 0.45,
        "Q releases the brick at hand height (last held %.3f, released %.3f, body frozen %s)"
        % [hand_height, first.global_position.y, first.freeze])
    await ticks(57)
    await take(first)
    expect(loop.held == first, "the dropped brick retains its identity when recovered")

    await near(loop.return_slot)
    use(return_point())
    await ticks(19)
    expect(loop.credits == 0 and first.state == Item.State.RETURNING, "return slides in before credit")
    use(return_point())
    await ticks(24)
    expect(loop.credits == 1 and loop._paid_ids.size() == 1, "one successful return pays exactly once")
    var forged := Item.new()
    forged.item_id = 0
    forged.processed = true
    forged.state = Item.State.RECYCLED
    forged.credits = 100
    loop.return_slot.returned.emit(forged)
    forged.free()
    expect(loop.credits == 1, "duplicate and foreign identities cannot change the wallet")

    var total := 1
    for index in range(1, 6):
        var item := loop.spawned[index]
        var amount := item.credits
        await take(item)
        expect(loop.held == item, item.display_name + " can be picked up")
        await form(item)
        expect(loop.credits == total and item.processed, "press never pays before return")
        await return_output(item)
        total += amount
        expect(loop.credits == total and not is_instance_valid(item), "return pays for the exact physical identity")
    tap(KEY_R)
    await ticks(3)
    expect(loop.credits == 17 and loop._paid_ids.size() == 6 and loop._items_by_id.is_empty(),
        "six original items pay once for 17 and reset cannot recreate them")


func _anchored(item: Item) -> bool:
    return (item.global_transform * item.grip).is_equal_approx((item.get_parent() as Node3D).global_transform)


func _check_harness() -> void:
    var fixture := Harness.instantiate()
    var points: PackedVector3Array = fixture.fixture_points
    points.append(points[0])
    points.append(points[0] + Vector3.UP * 2)
    fixture.fixture_points = points
    tree.root.add_child(fixture)
    bind(tree, fixture.get_node("Street"))
    await ticks(18)
    _verify_station_counts()
    expect(loop.spawned.size() == 6, "isolated review inherits the main stations and rejects bad spawn points")
    expect(absf(player.global_position.z + 25.0) < 0.12, "review retains its own start")
    fixture.queue_free()
    await tree.process_frame
