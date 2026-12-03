extends SceneTree
## Native Forward+ render checks and same-route evidence. Run without --headless.

const Settings := preload("res://scripts/settings/graphics_settings.gd")
const Preview := preload("res://scenes/qa/graphics_preview.tscn")
const Street := preload("res://scenes/main.tscn")
const SAMPLE_SECONDS := 2.0
const MIB := 1048576.0

class BufferProbe extends CompositorEffect:
    var _mutex := Mutex.new()
    var _sizes := Vector4i.ZERO

    func _init() -> void:
        effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT

    func _render_callback(_stage: int, data: RenderData) -> void:
        var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
        if buffers == null:
            return
        var internal := buffers.get_internal_size()
        var target := buffers.get_target_size()
        _mutex.lock()
        _sizes = Vector4i(internal.x, internal.y, target.x, target.y)
        _mutex.unlock()

    func sizes() -> Vector4i:
        _mutex.lock()
        var result := _sizes
        _mutex.unlock()
        return result


var _settings: Settings
var _folder: String
var _failures: PackedStringArray = []
var _viewport: RID


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("Graphics render evidence requires a real Forward+ device.")
        quit(1)
        return

    _settings = root.get_node("GraphicsSettings")
    _settings.config_path = "user://graphics_render_probe_%s.cfg" % OS.get_process_id()
    _folder = OS.get_environment("NOWASTE_GRAPHICS_CAPTURE_DIR")
    if _folder.is_empty():
        _folder = ProjectSettings.globalize_path("user://qa/graphics")
    if DirAccess.make_dir_recursive_absolute(_folder) != OK:
        push_error("Unable to create the capture directory.")
        quit(1)
        return

    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    _viewport = root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(_viewport, true)
    print("HARDWARE ", OS.get_name(), " | ", OS.get_processor_name(), " | ",
        RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_video_adapter_api_version())
    print("PROFILE_COLUMNS scene,preset,fps,wall_ms,cpu_render_ms,gpu_render_ms,",
        "visible_primitives,shadow_primitives,visible_draws,engine_static_mib,render_video_mib")

    var preview := Preview.instantiate()
    root.add_child(preview)
    var preview_camera: Camera3D = preview.get_node("Camera")
    var preview_start := preview_camera.position
    await _isolate_controls(preview, preview_camera)
    await _sweep_lod(preview, preview_camera)
    for preset: String in Settings.PRESET_NAMES:
        await _profile("preview", preset, preview_camera, preview_start, 0.0)
    preview.free()
    await process_frame

    var main := Street.instantiate()
    root.add_child(main)
    var street := main.get_node("FirstStreet")
    var player: CharacterBody3D = street.get_node("Player")
    player.set_physics_process(false)
    var eye: Camera3D = player.get_node("Camera3D")
    var start := eye.global_position
    await _exercise_menu(main.get_node("GraphicsSettingsMenu"))
    for lighting: String in ["day", "night"]:
        if lighting == "night":
            street.toggle_review_lighting()
        for preset: String in Settings.PRESET_NAMES:
            await _profile("street_" + lighting, preset, eye, start, 10.0)
        await _capture_recycler(lighting, eye)

    DirAccess.remove_absolute(_settings.config_path)
    if _failures.is_empty():
        print("NOWASTE_GRAPHICS_RENDER_OK: isolated controls, preview, street day/night, and native menu input")
    else:
        for failure: String in _failures:
            push_error("NOWASTE_GRAPHICS_RENDER_FAIL: " + failure)
    quit(0 if _failures.is_empty() else 1)


func _isolate_controls(preview: Node3D, camera: Camera3D) -> void:
    _settings.select_preset("Ultra", false)
    var buffers := BufferProbe.new()
    var compositor := Compositor.new()
    compositor.compositor_effects = [buffers]
    camera.compositor = compositor

    await _warm_up()
    var full_size := buffers.sizes()
    var detailed := _primitives(Viewport.RENDER_INFO_TYPE_VISIBLE)
    _settings.set_override("mesh_detail", 4.0, false)
    await _warm_up()
    var simplified := _primitives(Viewport.RENDER_INFO_TYPE_VISIBLE)
    print("CONTROL mesh_lod visible_primitives=", detailed, " -> ", simplified)
    _check(simplified > 0 and detailed > simplified, "LOD alone reduces drawn geometry")

    var instances: Array[MeshInstance3D] = preview.get("lod_instances")
    for instance in instances:
        instance.hide()
    await _warm_up()
    var reference_low := _primitives(Viewport.RENDER_INFO_TYPE_VISIBLE)
    _settings.set_override("mesh_detail", 0.25, false)
    await _warm_up()
    var reference_high := _primitives(Viewport.RENDER_INFO_TYPE_VISIBLE)
    print("CONTROL no_lod visible_primitives=", reference_low, " -> ", reference_high)
    _check(reference_low > 0 and reference_low == reference_high, "no-LOD reference has stable geometry")
    for instance in instances:
        instance.show()

    _settings.set_override("render_scale", 0.67, false)
    await _warm_up()
    var low_size := buffers.sizes()
    print("CONTROL render_scale internal_xy,target_zw=", full_size, " -> ", low_size)
    _check(full_size.x > 0 and full_size.x == full_size.z and full_size.y == full_size.w,
        "100% renders at the full target size")
    _check(absf(low_size.x - full_size.x * 0.67) < 2.0 and absf(low_size.y - full_size.y * 0.67) < 2.0
        and low_size.z == full_size.z and low_size.w == full_size.w, "67% lowers only the 3D buffer size")
    camera.compositor = null

    _settings.select_preset("High", false)
    await _warm_up()
    var base := await _capture("control-baseline")
    _settings.set_override("sun_shadows", 1024, false)
    await _warm_up()
    var low_shadows := await _capture("control-shadows-low")
    _check_pixels("sun_shadows", base, low_shadows)

    _settings.select_preset("High", false)
    _settings.set_override("antialiasing", Viewport.MSAA_DISABLED, false)
    await _warm_up()
    var no_aa := await _capture("control-msaa-off")
    _check_pixels("3D_MSAA", base, no_aa)


func _sweep_lod(preview: Node3D, camera: Camera3D) -> void:
    _settings.select_preset("Performance", false)
    var instances: Array[MeshInstance3D] = preview.get("lod_instances")
    for index in range(1, instances.size()):
        instances[index].hide()
    var reference: MeshInstance3D = preview.get_node("ReferenceNoLOD")
    reference.hide()
    var start := camera.position
    camera.position.x = instances[0].position.x
    camera.position.y = 1.6
    var outward: Array[int] = []
    var inward: Array[int] = []
    for step in 31:
        outward.append(await _sample_lod(camera, float(step)))
    for step in range(30, -1, -1):
        inward.append(await _sample_lod(camera, float(step)))
    inward.reverse()
    var transitions := 0
    for index in range(1, outward.size()):
        _check(outward[index] <= outward[index - 1] and outward[index] > 2,
            "a receding rotor only simplifies and stays drawn at step %d" % index)
        if outward[index] < outward[index - 1]:
            transitions += 1
    print("CONTROL lod_sweep visible_primitives=", outward, " | transitions=", transitions)
    _check(transitions > 0 and inward == outward, "LOD transitions are reproducible in both directions")
    camera.position = start
    reference.show()
    for instance in instances:
        instance.show()


func _sample_lod(camera: Camera3D, distance: float) -> int:
    camera.position.z = -3.0 + distance
    for frame in 3:
        await RenderingServer.frame_post_draw
    var count := _primitives(Viewport.RENDER_INFO_TYPE_VISIBLE)
    await RenderingServer.frame_post_draw
    _check(count == _primitives(Viewport.RENDER_INFO_TYPE_VISIBLE),
        "drawn geometry is stable at a fixed LOD distance")
    return count


func _exercise_menu(menu: CanvasLayer) -> void:
    var launcher: Button = menu.get_node("%SettingsButton")
    var panel: PanelContainer = menu.get_node("%GraphicsPanel")
    var preset: OptionButton = menu.get_node("%Preset")
    var next: OptionButton = menu.get_node("%MeshDetail")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _tap_key(KEY_F10)
    await process_frame
    _check(panel.visible and preset.has_focus() and paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
        "F10 opens and focuses the menu, releases mouse, and pauses the street")
    _tap_key(KEY_TAB)
    await process_frame
    _check(next.has_focus(), "Tab advances to the mesh detail picker")
    await _capture("street-graphics-menu")
    _tap_key(KEY_ESCAPE)
    await process_frame
    _check(not panel.visible and not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,
        "Escape closes and returns captured input to the street")

    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    await process_frame
    _click(launcher)
    await _warm_up()
    _check(panel.visible and preset.has_focus(), "mouse opens the menu")
    _tap_key(KEY_ESCAPE)
    await process_frame
    _check(not panel.visible and launcher.has_focus() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
        "closing from mouse mode restores the launcher focus and visible pointer")


func _profile(scene: String, preset: String, camera: Camera3D, start: Vector3, distance: float) -> void:
    _settings.select_preset(preset, false)
    if preset == Settings.CUSTOM:
        _settings.set_override("mesh_detail", 1.0, false)
        _settings.set_override("render_scale", 0.75, false)
        _settings.set_override("sun_shadows", 2048, false)
        _settings.set_override("antialiasing", Viewport.MSAA_2X, false)

    camera.global_position = start
    await _warm_up()
    var screenshot := await _capture(scene + "-" + preset.to_lower())
    _check(not screenshot.is_empty() and screenshot.get_size() == root.size,
        "native capture matches the window for " + scene + " " + preset)

    var frames := 0
    var cpu := 0.0
    var gpu := 0.0
    var primitives := 0
    var shadow_primitives := 0
    var draws := 0
    var began := Time.get_ticks_usec()
    var elapsed := 0.0
    while elapsed < SAMPLE_SECONDS:
        camera.global_position = start + Vector3.FORWARD * distance * (elapsed / SAMPLE_SECONDS)
        await RenderingServer.frame_post_draw
        frames += 1
        cpu += RenderingServer.viewport_get_measured_render_time_cpu(_viewport)
        gpu += RenderingServer.viewport_get_measured_render_time_gpu(_viewport)
        primitives += _primitives(Viewport.RENDER_INFO_TYPE_VISIBLE)
        shadow_primitives += _primitives(Viewport.RENDER_INFO_TYPE_SHADOW)
        draws += root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        elapsed = (Time.get_ticks_usec() - began) / 1000000.0
    var static_mib := OS.get_static_memory_usage() / MIB
    var video_mib := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / MIB
    print("PROFILE %s,%s,%.2f,%.2f,%.2f,%.2f,%.0f,%.0f,%.0f,%.2f,%.2f" % [
        scene, preset, frames / elapsed, elapsed * 1000.0 / frames, cpu / frames, gpu / frames,
        float(primitives) / frames, float(shadow_primitives) / frames, float(draws) / frames,
        static_mib, video_mib,
    ])


func _capture_recycler(lighting: String, camera: Camera3D) -> void:
    camera.global_position = Vector3(-5.8, 1.68, -26.9)
    var rotation_before := camera.rotation
    camera.look_at(Vector3(-8.0, 1.8, -29.0))
    for preset: String in ["Ultra", "Performance"]:
        _settings.select_preset(preset, false)
        await _warm_up()
        await _capture("recycler-" + lighting + "-" + preset.to_lower())
    camera.rotation = rotation_before


func _primitives(kind: Viewport.RenderInfoType) -> int:
    return root.get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)


func _warm_up() -> void:
    for frame in 12:
        await RenderingServer.frame_post_draw


func _capture(name: String) -> Image:
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    _check(image.save_png(_folder.path_join(name + ".png")) == OK, "save " + name)
    return image


func _check_pixels(label: String, original: Image, changed: Image) -> void:
    var pixels_changed := original.get_data() != changed.get_data()
    print("CONTROL ", label, " different_rendered_pixels=", pixels_changed)
    _check(pixels_changed, label + " changes rendered pixels in isolation")


func _tap_key(key: Key) -> void:
    for pressed: bool in [true, false]:
        var event := InputEventKey.new()
        event.keycode = key
        event.physical_keycode = key
        event.pressed = pressed
        Input.parse_input_event(event)
    Input.flush_buffered_events()


func _click(button: Button) -> void:
    var center := button.get_global_transform_with_canvas() * (button.size * 0.5)
    for pressed: bool in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.position = center
        event.global_position = event.position
        event.pressed = pressed
        root.push_input(event, true)


func _check(condition: bool, failure: String) -> void:
    if not condition:
        _failures.append(failure)
