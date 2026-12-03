extends SceneTree
## Automated preferences and menu regression checks. Runs without a graphics device.

const Settings := preload("res://scripts/settings/graphics_settings.gd")
const Preview := preload("res://scenes/qa/graphics_preview.tscn")

var _failures: PackedStringArray = []


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var settings: Settings = root.get_node("GraphicsSettings")
    var args := OS.get_cmdline_user_args()
    if not args.is_empty():
        _restart_step(settings, args[0])
        _finish()
        return

    var test_path := "user://graphics_test_%s.cfg" % OS.get_process_id()
    settings.config_path = test_path
    settings.load_settings()
    _check(settings.preset == "High", "missing file defaults to High")

    var expected_lod := [0.25, 1.0, 2.0, 4.0]
    var expected_scale := [1.0, 1.0, 0.85, 0.67]
    for index in expected_lod.size():
        var name: String = Settings.PRESET_NAMES[index]
        _check(settings.select_preset(name) == OK, "save " + name)
        _check(is_equal_approx(root.mesh_lod_threshold, expected_lod[index]), name + " LOD")
        _check(is_equal_approx(root.scaling_3d_scale, expected_scale[index]), name + " scale")

    _check(settings.select_preset("Custom") == OK, "select Custom")
    _check(is_equal_approx(root.mesh_lod_threshold, 4.0), "Custom retains current preset values")
    _check(settings.set_override("render_scale", 0.75) == OK, "save custom override")
    _check(settings.set_override("mesh_detail", 0.25) == OK, "save a second override")
    _check(settings.set_override("render_scale", 9.0) == ERR_INVALID_PARAMETER, "reject invalid scale")
    _check(settings.set_override("unknown", 1) == ERR_INVALID_PARAMETER, "reject unknown option")
    _check(settings.select_preset("unknown") == ERR_INVALID_PARAMETER, "reject unknown preset")
    settings.select_preset("Ultra", false)
    settings.load_settings()
    _check(settings.preset == "Custom", "reload the last saved preset")
    _check(is_equal_approx(root.scaling_3d_scale, 0.75), "reload Custom scale")
    _check(is_equal_approx(root.mesh_lod_threshold, 0.25), "reload Custom LOD")
    _check(settings.get_value("sun_shadows") == 1024, "reload another Custom value")

    var config := ConfigFile.new()
    config.set_value(Settings.SECTION, "version", Settings.CONFIG_VERSION)
    config.set_value(Settings.SECTION, "preset", "Custom")
    config.set_value(Settings.SECTION, "render_scale", "0.67")
    config.set_value(Settings.SECTION, "mesh_detail", 4.0)
    _check(config.save(test_path) == OK, "write mixed valid and stale config")
    settings.load_settings()
    _check(settings.preset == "Custom", "recover a partially invalid Custom config")
    _check(is_equal_approx(root.scaling_3d_scale, 1.0), "replace wrong type with default")
    _check(is_equal_approx(root.mesh_lod_threshold, 4.0), "preserve a valid field")
    config.set_value(Settings.SECTION, "preset", "Legacy Ultra")
    _check(config.save(test_path) == OK, "write stale preset")
    settings.load_settings()
    _check(settings.preset == "High", "recover a stale preset")
    config.set_value(Settings.SECTION, "version", 0)
    config.set_value(Settings.SECTION, "preset", "Performance")
    _check(config.save(test_path) == OK, "write stale config version")
    settings.load_settings()
    _check(settings.preset == "High", "recover stale config version")

    var preview := Preview.instantiate()
    root.add_child(preview)
    await process_frame
    var reference := preview.get_node("ReferenceNoLOD") as MeshInstance3D
    var original_mesh := reference.mesh
    var menu := preview.get_node("GraphicsSettingsMenu")
    var launcher: Button = menu.get_node("%SettingsButton")
    var preset: OptionButton = menu.get_node("%Preset")
    var render_scale: OptionButton = menu.get_node("%RenderScale")
    var restore: Button = menu.get_node("%RestoreDefaults")
    var close: Button = menu.get_node("%Close")

    launcher.pressed.emit()
    _check(paused and preset.has_focus(), "open Settings, pause gameplay and focus the preset")
    preset.item_selected.emit(3)
    _check(settings.preset == "Performance", "menu applies Performance")
    render_scale.item_selected.emit(2)
    _check(settings.preset == "Custom" and preset.selected == 4, "editing enters Custom")
    _check(reference.mesh == original_mesh, "presets retain the mesh without LOD data")
    restore.pressed.emit()
    _check(settings.preset == "High" and preset.selected == 1, "restore resets the controls")
    close.pressed.emit()
    _check(not paused and launcher.visible, "close restores gameplay")
    settings.select_preset("Ultra", false)
    settings.load_settings()
    _check(settings.preset == "High", "restored defaults persist after reload")
    _check(is_equal_approx(root.scaling_3d_scale, 1.0), "restored native 3D scale")
    _check(not FileAccess.file_exists(test_path + ".tmp"), "no pending save remains")
    DirAccess.remove_absolute(test_path)
    _finish()


## Run each step in a separate process with an isolated Godot user data directory.
func _restart_step(settings: Settings, step: String) -> void:
    match step:
        "restart-seed":
            _check(settings.select_preset("Performance") == OK, "save Performance")
            _check(settings.set_override("render_scale", 0.75) == OK, "save Custom")
        "restart-verify":
            _check(settings.preset == "Custom", "autoload restores Custom")
            _check(is_equal_approx(root.scaling_3d_scale, 0.75), "autoload restores scale")
            _check(is_equal_approx(root.mesh_lod_threshold, 4.0), "autoload restores LOD")
            _check(settings.restore_defaults() == OK, "save restored defaults")
        "restart-defaults", "restart-corrupt":
            _check(settings.preset == "High", "autoload restores High")
            _check(is_equal_approx(root.scaling_3d_scale, 1.0), "autoload restores native scale")
            _check(is_equal_approx(root.mesh_lod_threshold, 1.0), "autoload restores default LOD")
        _:
            _check(false, "unknown restart argument")


func _finish() -> void:
    if _failures.is_empty():
        print("NOWASTE_GRAPHICS_OK: presets, config recovery, Custom, missing LOD, and menu")
    else:
        for failure: String in _failures:
            push_error("NOWASTE_GRAPHICS_FAIL: " + failure)
    quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures.append(message)
