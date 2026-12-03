extends SceneTree

# Run after a fresh import:
# godot --headless --path . --script res://tests/smoke.gd
# Intentionally minimal: confirms the configured main scene can load and enter the tree.

func _initialize() -> void:
    call_deferred("_run_smoke")


func _run_smoke() -> void:
    var main_scene_path: String = str(ProjectSettings.get_setting("application/run/main_scene", ""))
    if main_scene_path.is_empty():
        _fail("application/run/main_scene is not configured")
        return

    var resource: Resource = load(main_scene_path)
    if not (resource is PackedScene):
        _fail("Main scene cannot be loaded: " + main_scene_path)
        return

    var instance: Node = (resource as PackedScene).instantiate()
    if instance == null:
        _fail("Main scene cannot be instantiated")
        return

    root.add_child(instance)
    await process_frame
    await process_frame

    if not is_instance_valid(instance) or not instance.is_inside_tree():
        _fail("Main scene did not remain in the scene tree")
        return

    print("NOWASTE_SMOKE_OK: main scene loaded and entered the tree")
    instance.queue_free()
    quit(0)


func _fail(message: String) -> void:
    push_error("NOWASTE_SMOKE_FAIL: " + message)
    quit(1)
