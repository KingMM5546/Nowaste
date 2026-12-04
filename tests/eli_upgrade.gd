extends RefCounted

const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Hub := preload("res://scripts/gameplay/eli_hub_upgrade.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")
const BENCH_PAD := Vector3(-18.71, 0.08, 32.98)
const NOTEBOOK_PAD := Vector3(-18.67, 0.08, 28.89)

var failures := PackedStringArray()
var _tree: SceneTree
var _loop: Loop
var _hub: Hub
var _player: CharacterBody3D
var _eye: Camera3D


func run(tree: SceneTree, scene: PackedScene) -> PackedStringArray:
    _tree = tree
    var main := scene.instantiate()
    _tree.root.add_child(main)
    _loop = main.get_node("CollectionLoop")
    _hub = main.get_node("EliHubUpgrade")
    _player = main.get_node("FirstStreet/Player")
    _eye = _player.get_node("Camera3D")
    await _ticks(12)
    if _loop.spawned.size() != 6:
        failures.append("upgrade test requires six stock litter items")
    else:
        await _exercise()
    main.queue_free()
    await _tree.process_frame
    if failures.is_empty():
        print("NOWASTE_ELI_UPGRADE_OK: real station rays, exact funds, duplicate guard, menu focus, notebook, dual grips, full/drop/busy/reset, four unique payouts")
    return failures


func _exercise() -> void:
    var buy := _hub.get_node("%Buy") as Button
    var close := _hub.get_node("%Close") as Button
    var status := _hub.get_node("%Status") as Label
    var kit := _hub.get_node("%Kit") as Label
    var graphics := _hub.get_node("../GraphicsSettingsMenu/Overlay/GraphicsPanel") as Control
    var wrapper := _loop.spawned[0]
    var scrap := _loop.spawned[4]
    var intake := _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    await _stand(BENCH_PAD)
    _use(_station(_hub.bench_path))
    _expect(_tree.paused and buy.visible and buy.disabled and "6 more" in status.text,
        "real bench ray opens the priced panel with insufficient funds")
    _expect(_loop.buy_carry_harness() == Loop.PurchaseResult.INSUFFICIENT_CREDITS and _loop.credits == 0
        and _loop.carry_capacity() == 1, "unaffordable purchase leaves balance and capacity unchanged")
    _tap(KEY_TAB)
    _tap(KEY_RIGHT)
    _expect(close.has_focus(), "unaffordable bench keeps keyboard focus inside the modal")
    _tap(KEY_F10)
    _expect(_tree.paused and not graphics.visible, "F10 cannot overlap the hub modal")
    _tap(KEY_ESCAPE)
    _expect(not _tree.paused, "Escape closes the bench and unpauses")
    if _tree.paused:
        return

    await _stand(NOTEBOOK_PAD)
    _use(_station(_hub.notebook_path))
    _expect(_tree.paused and "Starter gloves" in kit.text and not buy.visible,
        "notebook ray displays starter kit and has no purchase action")
    _tap(KEY_ESCAPE)
    if _tree.paused:
        return

    await _near(wrapper)
    _use(_item_point(wrapper))
    await _stand(Vector3(-6.2, 0.04, intake.z))
    _use(intake)
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 4)
    _expect(_loop.credits == 1, "wrapper earned one real credit")
    await _near(scrap)
    _use(_item_point(scrap))
    await _stand(Vector3(-6.2, 0.04, intake.z))
    _use(intake)
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 4)
    _expect(_loop.credits == Loop.HARNESS_COST, "two real payouts earned the exact price")

    await _stand(BENCH_PAD)
    _use(_station(_hub.bench_path))
    _expect(_tree.paused and not buy.disabled and buy.has_focus(), "affordable bench starts on the buy button")
    _tap(KEY_TAB)
    _expect(close.has_focus(), "Tab moves from buy to return")
    _tap(KEY_TAB)
    _expect(buy.has_focus(), "Tab wraps to buy without escaping")
    buy.pressed.emit()
    _expect(_loop.carry_capacity() == 2 and _loop.credits == 0 and not buy.visible and "Equipped" in status.text,
        "buy equips once, deducts exactly six, and immediately updates the panel")
    _expect(_loop.buy_carry_harness() == Loop.PurchaseResult.ALREADY_EQUIPPED and _loop.credits == 0,
        "repeat transaction cannot charge again")
    _tap(KEY_ESCAPE)
    await _stand(NOTEBOOK_PAD)
    _use(_station(_hub.notebook_path))
    _expect(_tree.paused and "Carry harness equipped" in kit.text, "notebook reflects the equipped kit")
    _tap(KEY_TAB)
    _expect(close.has_focus(), "notebook keeps keyboard focus on its only action")
    _tap(KEY_ESCAPE)
    if _tree.paused or _loop.carry_capacity() != 2:
        return

    var bottle := _loop.spawned[1]
    var cardboard := _loop.spawned[2]
    var can := _loop.spawned[3]
    var bottle_id := bottle.item_id
    await _near(bottle)
    _use(_item_point(bottle))
    await _near(cardboard)
    _use(_item_point(cardboard))
    _expect(_loop.held == bottle and _loop.spare == cardboard and _anchored(bottle) and _anchored(cardboard)
        and bottle.get_parent() != cardboard.get_parent(), "both items have distinct matched grip anchors")
    await _near(can)
    _use(_item_point(can))
    _expect(can.state == Litter.State.WORLD and _loop.carry_count() == 2, "a third item cannot enter a full harness")
    _player.rotation.y = 0.0
    _loop._drop()
    _expect(bottle.state == Litter.State.WORLD and not bottle.freeze and _loop.held == cardboard
        and _loop.spare == null and _anchored(cardboard), "drop releases only the first body and promotes the spare")
    await _ticks(30)
    _use(_item_point(bottle))
    _expect(_loop.spare == bottle, "the released body can be carried again")
    _tap(KEY_R)
    await _ticks(3)
    _expect(_loop.held == cardboard and _loop.spare == bottle and _loop.carry_capacity() == 2
        and _loop.credits == 0, "reset preserves the harness, both identities and the wallet")

    await _stand(Vector3(-6.2, 0.04, intake.z))
    _use(intake)
    _expect(_loop.held == bottle and _loop.spare == null and _loop.credits == 0,
        "feeding promotes the remaining item without an early payout")
    _use(intake)
    _expect(_loop.held == bottle and _loop.credits == 0, "busy intake cannot consume the next item")
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 4)
    _use(intake)
    await _ticks(ceili(Processor.PROCESS_SECONDS * 60.0) + 4)
    _loop._credit_wallet(bottle_id, "duplicate probe", 2)
    _expect(_loop.credits == 4 and _loop.carry_count() == 0 and _loop._paid_ids.size() == 4,
        "two sequential payouts are exact after purchase and repeated callbacks pay nothing")


func _station(path: NodePath) -> Vector3:
    var target := _hub.get_node(path) as Marker3D
    return target.to_global(Vector3(0.0, 0.08, 0.08))


func _anchored(item: Litter) -> bool:
    var socket := item.get_parent() as Node3D
    return (item.global_transform * item.grip).is_equal_approx(socket.global_transform)


func _near(item: Litter) -> void:
    await _stand(Vector3(signf(item.global_position.x) * 6.2, 0.04, item.global_position.z))


func _stand(at: Vector3) -> void:
    _player.global_position = at
    _player.velocity = Vector3.ZERO
    await _ticks(3)


func _item_point(item: Litter) -> Vector3:
    for child in item.get_children():
        if child is CollisionShape3D:
            return child.global_position
    return item.global_position


func _use(point: Vector3) -> void:
    _eye.look_at(point)
    _loop._use(_loop._aim(_loop.reach))


func _tap(code: Key) -> void:
    for pressed: bool in [true, false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.physical_keycode = code
        event.pressed = pressed
        Input.parse_input_event(event)
        Input.flush_buffered_events()


func _ticks(count: int) -> void:
    for tick in count:
        await _tree.physics_frame


func _expect(condition: bool, description: String) -> void:
    if not condition:
        failures.append(description)
