extends "res://tests/recycling_native_review.gd"
## Normal main scene, real gameplay messages, and real modal input on the Windows renderer.
## Relocate between authored pads to keep the evidence clip focused on UI.

const Hub := preload("res://scripts/gameplay/eli_hub_upgrade.gd")
const Hud := preload("res://scripts/ui/collection_hud.gd")
const BENCH_PAD := Vector3(-18.71, 0.08, 32.98)
const NOTEBOOK_PAD := Vector3(-18.67, 0.08, 28.89)

var _hub: Hub
var _hud: Hud
var _output_dir := ""


func _run() -> void:
    if DisplayServer.get_name() != "Windows" or RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("First-shift visual verification requires the Windows Forward+ renderer.")
        quit(1)
        return
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--output-dir="):
            _output_dir = argument.trim_prefix("--output-dir=")
    if not _output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(_output_dir) != OK:
        push_error("Could not create the UI evidence directory.")
        quit(1)
        return
    if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
        quit(1)
        return
    await scene_changed
    _loop = current_scene.get_node("CollectionLoop")
    _player = current_scene.get_node("FirstStreet/Player")
    _eye = _player.eye
    _hub = current_scene.get_node("EliHubUpgrade")
    _hud = _loop.get_node("Hud")
    root.get_node("GraphicsSettings").select_preset("Balanced", false)
    await _wait(32)
    if _loop.spawned.size() != 6:
        push_error("The main scene could not load the six stock litter items.")
        quit(1)
        return
    print("FIRST_SHIFT_UI ", Engine.get_version_info().string, " window=", root.size,
        " viewport=", root.get_visible_rect().size, " GPU=", RenderingServer.get_video_adapter_name())
    _intake = _loop.processor.to_global(Vector3(0.0, 0.21, -0.064))
    _return = _loop.return_slot.to_global(Vector3(0.0, 0.0, 0.027))
    _check(not (current_scene.get_node("FirstStreet/ReviewHUD") as CanvasLayer).visible,
        "normal play hides the review overlay")
    _check(_hud.balance_value.text == "0" and _hud.carry_value.text == "0 / 1",
        "the HUD starts with an empty wallet and one carry slot")
    var wrapper := _loop.spawned[0]
    var scrap := _loop.spawned[4]
    await _stand_near(wrapper)
    await _aim_at(_item_point(wrapper))
    await _wait(12)
    _check(_hud.prompt_action.text == "Pick up" and _hud.prompt_target.text == wrapper.display_name,
        "aiming at a live item reveals its contextual action")
    await _save("01-gameplay-prompt")
    _tap(KEY_E)
    await _wait(24)
    _check(_loop.held == wrapper and _hud.carry_value.text == "1 / 1", "pickup fills the starter slot")
    await _press_from_pad(wrapper)
    _check(_hud.reclaim_status.visible and "Collect it from the tray" in _hud.reclaim_status.text
        and _hud.balance_value.text == "0" and not _hud.payout.visible,
        "completed processing prompts collection and shows no payout")
    await _return_from_pad(wrapper, 1)
    _check(_hud.payout.visible and "+1 credit" in _hud.payout.text
        and _hud.balance_value.text == "1", "physical return updates the wallet and receipt")
    await _save("02-recycling-payout")
    await _wait(36)

    await _open_pad(BENCH_PAD, _hub.bench_path)
    var buy := _hub.get_node("%Buy") as Button
    var close := _hub.get_node("%Close") as Button
    var kit := _hub.get_node("%Kit") as Label
    _check(buy.visible and buy.disabled and close.has_focus(), "unaffordable bench shows price and disables purchase")
    await _save("03-equipment-unaffordable")
    await _wait(42)
    _tap(KEY_ESCAPE)
    await _wait(6)
    await _open_pad(NOTEBOOK_PAD, _hub.notebook_path)
    _check(kit.is_visible_in_tree() and "Starter gloves" in kit.text and not buy.is_visible_in_tree(),
        "the physical notebook opens to starter tools without a purchase control")
    await _save("04-notebook-starter")
    await _wait(42)
    _tap(KEY_ESCAPE)
    await _wait(6)

    await _stand_near(scrap)
    await _pickup(scrap)
    await _press_from_pad(scrap)
    await _return_from_pad(scrap, Loop.HARNESS_COST)
    _check(_loop.credits == Loop.HARNESS_COST, "the second genuine payout funds the original upgrade price")
    await _open_pad(BENCH_PAD, _hub.bench_path)
    _check(buy.has_focus() and not buy.disabled, "the funded bench focuses the primary action")
    var scroll := _hub.get_node("Overlay/ModalCard").find_child("PageScroll", true, false) as ScrollContainer
    _check(not buy.get_global_rect().intersects(scroll.get_global_rect()), "purchase stays in the fixed footer")
    _tap(KEY_TAB)
    _check(close.has_focus(), "Tab moves to the return action")
    _tap(KEY_TAB)
    _check(buy.has_focus(), "Tab returns to purchase")
    _tap(KEY_F10)
    _check(not (current_scene.get_node("GraphicsSettingsMenu/Overlay/GraphicsPanel") as Control).visible,
        "F10 cannot open the graphics panel on top of the bench")
    await _save("05-equipment-ready")
    await _wait(47)
    _tap(KEY_ENTER)
    await _wait(25)
    _check(_loop.credits == 0 and _loop.carry_capacity() == 2 and _hud.carry_value.text == "0 / 2"
        and close.has_focus() and not buy.visible, "Enter purchases once, refreshes both surfaces and restores safe focus")
    await _save("06-equipment-installed")
    await _wait(53)
    _tap(KEY_ESCAPE)
    await _wait(6)
    await _open_pad(NOTEBOOK_PAD, _hub.notebook_path)
    _check("Carry harness equipped" in kit.text, "the notebook reflects the installed harness")
    await _save("07-notebook-upgraded")
    await _wait(68)
    _tap(KEY_ESCAPE)
    await _wait(12)
    _check(not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "closing the notebook returns to captured gameplay")
    var bottle := _loop.spawned[1]
    var cardboard := _loop.spawned[2]
    await _stand_near(bottle)
    await _pickup(bottle)
    await _stand_near(cardboard)
    await _aim_at(_item_point(cardboard))
    _tap(KEY_E)
    await _wait(32)
    _check(_loop.carry_count() == 2 and _hud.carry_value.text == "2 / 2", "two actual items fill the upgraded indicator")
    await _look(0.0, -0.08)
    await _save("08-gameplay-harness")
    await _wait(60)
    print("NOWASTE_FIRST_SHIFT_UI_", "FAIL" if _failed else "PASS")
    quit(1 if _failed else 0)


func _stand_near(item: Litter) -> void:
    await _stand(Vector3(signf(item.global_position.x) * 6.2, 0.04, item.global_position.z))


func _stand(at: Vector3) -> void:
    _player.global_position = at
    _player.velocity = Vector3.ZERO
    await _wait(12)


func _item_point(item: Litter) -> Vector3:
    for child in item.get_children():
        if child is CollisionShape3D:
            return child.global_position
    return item.global_position


func _press_from_pad(item: Litter) -> void:
    await _stand(Vector3(-6.2, 0.04, _intake.z))
    await _press(item)


func _return_from_pad(item: Litter, expected: int) -> void:
    await _stand_near(item)
    await _pickup(item)
    await _stand(Vector3(-6.2, 0.04, _return.z))
    await _redeem(expected)


func _open_pad(position: Vector3, path: NodePath) -> void:
    await _stand(position)
    var marker := _hub.get_node(path) as Marker3D
    await _aim_at(marker.to_global(Vector3(0.0, 0.08, 0.08)))
    await _wait(8)
    _tap(KEY_E)
    await _wait(20)
    var overlay := _hub.get_node("Overlay") as Control
    _check(overlay.visible and paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
        "E opens the authored hub station and switches to visible mouse")
    var panel := overlay.get_node("ModalCard") as Control
    _check(root.get_visible_rect().encloses(panel.get_global_rect()), "the modal fits the logical viewport")


func _save(name: String) -> void:
    if _output_dir.is_empty():
        return
    await RenderingServer.frame_post_draw
    var viewport_image := root.get_texture().get_image()
    _check(viewport_image != null and not viewport_image.is_empty(), "captured the Godot framebuffer")
    if viewport_image != null and not viewport_image.is_empty():
        var result := viewport_image.save_png(_output_dir.path_join(name + ".png"))
        _check(result == OK, "saved %s at %s" % [name, viewport_image.get_size()])
