extends "res://tests/recycling_test_driver.gd"

const Hub := preload("res://scripts/gameplay/eli_hub_upgrade.gd")
const BENCH_PAD := Vector3(-18.71, 0.08, 32.98)
const NOTEBOOK_PAD := Vector3(-18.67, 0.08, 28.89)
var _hub: Hub


func run(owner: SceneTree, scene: PackedScene) -> PackedStringArray:
    var game := scene.instantiate()
    owner.root.add_child(game)
    bind(owner, game)
    _hub = game.get_node("EliHubUpgrade")
    await ticks(20)
    if loop.spawned.size() != 6:
        failures.append("upgrade test requires all six stock pieces")
    else:
        await _exercise()
        if failures.is_empty():
            await _check_audio_teardown()
    game.queue_free()
    await tree.process_frame
    if failures.is_empty():
        print("NOWASTE_ELI_UPGRADE_OK: earned bench purchase, notebook, two physical contacts, selective return and exact wallet")
    return failures


func _exercise() -> void:
    var buy := _hub.get_node("%Buy") as Button
    var close := _hub.get_node("%Close") as Button
    var status := _hub.get_node("%Status") as Label
    var kit := _hub.get_node("%Kit") as Label
    var graphics := main.get_node("GraphicsSettingsMenu/Overlay/GraphicsPanel") as Control
    await stand(BENCH_PAD)
    use(_station(_hub.bench_path))
    expect(tree.paused and buy.visible and buy.disabled and "6 more" in status.text, "bench shows insufficient funds")
    expect(loop.buy_carry_harness() == Loop.PurchaseResult.INSUFFICIENT_CREDITS and loop.credits == 0, "insufficient purchase changes nothing")
    tap(KEY_TAB)
    tap(KEY_RIGHT)
    expect(close.has_focus(), "disabled buy stays outside keyboard focus")
    tap(KEY_F10)
    expect(tree.paused and not graphics.visible, "bench owns modal focus")
    tap(KEY_ESCAPE)
    expect(not tree.paused, "Escape returns to gameplay")
    if tree.paused:
        return
    await stand(NOTEBOOK_PAD)
    use(_station(_hub.notebook_path))
    expect(tree.paused and "Starter gloves" in kit.text and not buy.visible, "notebook starts with starter kit")
    tap(KEY_ESCAPE)
    if tree.paused:
        return

    for slot in [0, 4]:
        var item := loop.spawned[slot]
        await take(item)
        await form(item)
        await return_output(item)
    expect(loop.credits == Loop.HARNESS_COST, "two authentic physical returns earn exactly six")
    await stand(BENCH_PAD)
    use(_station(_hub.bench_path))
    expect(tree.paused and not buy.disabled and buy.has_focus(), "earned funds unlock the bench")
    tap(KEY_TAB)
    expect(close.has_focus(), "Tab selects return button")
    tap(KEY_TAB)
    expect(buy.has_focus(), "Tab cycles to buy")
    buy.pressed.emit()
    expect(loop.carry_capacity() == 2 and loop.credits == 0 and not buy.visible and "Equipped" in status.text, "purchase equips and takes six once")
    expect(loop.buy_carry_harness() == Loop.PurchaseResult.ALREADY_EQUIPPED and loop.credits == 0, "duplicate purchase has no deduction")
    tap(KEY_ESCAPE)
    await stand(NOTEBOOK_PAD)
    use(_station(_hub.notebook_path))
    expect(tree.paused and "Carry harness equipped" in kit.text, "notebook reflects the real kit")
    tap(KEY_TAB)
    expect(close.has_focus(), "notebook retains focus at return button")
    tap(KEY_ESCAPE)
    if tree.paused:
        return

    var bottle := loop.spawned[1]
    var cardboard := loop.spawned[2]
    var can := loop.spawned[3]
    await take(bottle)
    await take(cardboard)
    expect(loop.held == bottle and loop.spare == cardboard and bottle.get_parent() != cardboard.get_parent(),
        "harness supports two distinct physical bodies")
    await take(can)
    expect(can.state == Item.State.WORLD and loop.carry_count() == 2, "a full harness rejects a third")
    tap(KEY_R)
    await ticks(3)
    expect(loop.held == bottle and loop.spare == cardboard and loop.credits == 0, "reset preserves purchase and both held items")
    await form(bottle)
    expect(loop.held == cardboard and loop.credits == 0, "raw spare remains after the first press")
    await take(bottle)
    expect(loop.held == cardboard and loop.spare == bottle and bottle.processed, "harness holds raw and formed items at once")
    await near(loop.return_slot)
    use(return_point())
    await ticks(40)
    expect(loop.held == cardboard and loop.spare == null and loop.credits == 2,
        "return chooses the brick and keeps raw litter")
    await form(cardboard)
    await return_output(cardboard)
    expect(loop.credits == 4 and loop._paid_ids.size() == 4 and loop.carry_count() == 0, "two additional physical returns pay once each")


func _check_audio_teardown() -> void:
    var sound := loop._sound
    sound.play_cue("roller_press_cycle", loop.processor.global_position)
    sound.play_cue("wallet_credit", player.global_position)
    await ticks(3)
    var playing: Array[WeakRef] = []
    for emitter in sound.get_children():
        if emitter.has_stream_playback():
            playing.append(weakref(emitter.get_stream_playback()))
    expect(playing.size() >= 2, "teardown starts with both positional and wallet audio active")

    sound.get_parent().remove_child(sound)
    var emitter_released := func(emitter: Node) -> bool: return emitter.stream == null and not emitter.playing
    expect(sound.get_children().all(emitter_released), "exiting scene stops and releases each recycling cue")
    sound.free()

    # AudioServer retires stopped streams when the mixer processes them.
    var playback_alive := func(stream: WeakRef) -> bool: return stream.get_ref() != null
    var deadline := Time.get_ticks_msec() + 1000
    while playing.any(playback_alive) and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    expect(not playing.any(playback_alive), "audio mixer releases the retired playbacks before exit")
    if failures.is_empty():
        print("NOWASTE_RECYCLING_AUDIO_TEARDOWN_OK: positional and wallet streams stopped and retired")


func _station(path: NodePath) -> Vector3:
    var target := _hub.get_node(path) as Marker3D
    return target.to_global(Vector3(0.0, 0.08, 0.08))
