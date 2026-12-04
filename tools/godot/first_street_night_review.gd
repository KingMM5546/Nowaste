extends SceneTree
## Matched player-height review of the actual first street on a Windows renderer.

const MAIN := preload("res://scenes/main.tscn")
const SIZE := Vector2i(1920, 1080)
const POSES := {
    "spawn": [Vector3(-6.2, 1.71, 36), Vector3(-6.2, 1.71, 0)],
    "west-sidewalk": [Vector3(-6.2, 1.68, 9), Vector3(-8.8, 1.93, -1.8)],
    "east-sidewalk": [Vector3(6.2, 1.68, -9), Vector3(8.8, 1.93, 1.8)],
    "crossing": [Vector3(-4.05, 1.68, 2.3), Vector3(7.4, 1.45, -.1)],
    "east-alley": [Vector3(14.2, 1.56, 13.5), Vector3(21.35, .95, 13.6)],
    "second-shift": [Vector3(-3.5, 1.68, -4.8), Vector3(-9.5, 2.38, .0)],
    "intake-annex": [Vector3(3.5, 1.68, -4.8), Vector3(9.5, 2.48, .0)],
    "recycler-2m": [Vector3(-5.675, 1.68, -29), Vector3(-7.675, 1.30, -29)],
    "recycler-6m": [Vector3(-1.675, 1.68, -29), Vector3(-7.675, 1.30, -29)],
}
const PROFILE_VIEWS := ["spawn", "crossing", "east-alley", "second-shift", "intake-annex", "recycler-2m", "recycler-6m"]
const WARM_FRAMES := 26
const REPETITIONS := 3

var street: Node3D
var eye: Camera3D
var graphics: Node
var subject: String
var output_dir: String
var viewport_rid: RID
var failed := false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 4 or args[0] not in ["before", "after"] or args[2] not in ["review", "capture", "night-repeat", "recycler-repeat", "verify"]:
        push_error("Use -- before|after ABSOLUTE_OUTPUT review|capture|night-repeat|recycler-repeat|verify EXACT_SHA")
        quit(2)
        return
    subject = args[0]
    output_dir = args[1]
    var mode: String = args[2]
    if mode != "verify":
        if DisplayServer.get_name() != "Windows" or root.size != SIZE or RenderingServer.get_current_rendering_method() != "forward_plus":
            push_error("This review requires Windows Forward+ and a 1920 × 1080 viewport. Got %s." % str(root.size))
            quit(2)
            return
        if DirAccess.make_dir_recursive_absolute(output_dir) != OK:
            push_error("Cannot create capture output directory.")
            quit(2)
            return
    var main := MAIN.instantiate()
    root.add_child(main)
    current_scene = main
    street = main.get_node("FirstStreet")
    var player := street.get_node("Player") as CharacterBody3D
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    eye = player.get_node("Camera3D")
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    print("LIGHTING_RUN ", JSON.stringify({
        "subject": subject, "mode": mode, "sha": args[3], "viewport": str(root.size),
        "driver": RenderingServer.get_current_rendering_driver_name(),
        "adapter": RenderingServer.get_video_adapter_name(), "processor": OS.get_processor_name(),
    }))
    _verify_rig()
    if mode == "verify":
        _finish()
        return
    graphics = root.get_node("GraphicsSettings")
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    viewport_rid = root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
    if mode in ["review", "capture"]:
        await _capture()
    if mode == "review":
        await _measure(["High", "Performance"], [false, true], PROFILE_VIEWS, 1250000)
    elif mode == "night-repeat":
        await _measure(["Performance"], [true], ["east-alley", "recycler-2m", "recycler-6m"], 2500000)
    elif mode == "recycler-repeat":
        await _measure(["High", "Performance"], [false, true], ["recycler-2m", "recycler-6m"], 2500000)
    _finish()


func _verify_rig() -> void:
    var sun := street.get_node("Atmosphere/Sun") as DirectionalLight3D
    var lamps := get_nodes_in_group("night_lights")
    var day_shadows := sun.shadow_enabled
    var sky := street.get_node("Atmosphere/WorldEnvironment") as WorldEnvironment
    var day := sky.environment
    var day_fog := day.fog_density
    _night(false)
    _check(lamps.size() >= 7 and day_shadows, "day rig")
    for lamp in lamps:
        _check(lamp is Light3D and not lamp.visible, str(lamp.name) + " off by day")
    _night(true)
    for lamp in lamps:
        _check(lamp.visible and not lamp.shadow_enabled, str(lamp.name) + " visible and shadowless at night")
    if subject == "after":
        var alley := street.get_node_or_null("Atmosphere/EastServiceAlleyLight") as SpotLight3D
        _check(alley != null and alley.visible, "alley spotlight switched on")
        _check(not sun.shadow_enabled, "night directional shadow pass disabled")
    var night := sky.environment
    print("LIGHTING_RIG ", JSON.stringify({
        "practicals": lamps.size(), "night_directional_shadows": sun.shadow_enabled,
        "night_fog_density": night.fog_density, "night_ambient": night.ambient_light_energy,
    }))
    _night(false)
    _check(sun.shadow_enabled == day_shadows and sky.environment == day
            and is_equal_approx(sky.environment.fog_density, day_fog), "day settings restored")
    for lamp in lamps:
        _check(not lamp.visible, str(lamp.name) + " off after day restore")


func _check(condition: bool, name: String) -> void:
    if not condition:
        failed = true
        printerr("LIGHTING_REVIEW_FAIL ", name)


func _finish() -> void:
    if not failed:
        print("LIGHTING_REVIEW_OK")
    quit(1 if failed else 0)


func _night(enabled: bool) -> void:
    if bool(street.get("night_mode")) != enabled:
        street.call("toggle_review_lighting")


func _pose(view: String) -> void:
    var pair: Array = POSES[view]
    eye.global_position = pair[0]
    eye.look_at(pair[1])


func _warm() -> void:
    for _frame in range(WARM_FRAMES):
        await RenderingServer.frame_post_draw


func _capture() -> void:
    graphics.call("select_preset", "High", false)
    for night: bool in [false, true]:
        _night(night)
        for view: String in POSES:
            _pose(view)
            await _warm()
            var filename := "%s-%s-%s.png" % [subject, "night" if night else "day", view]
            var frame := root.get_texture().get_image()
            _check(frame != null and frame.get_size() == SIZE and frame.save_png(output_dir.path_join(filename)) == OK, filename)
            print("LIGHTING_CAPTURE ", filename, " eye=", eye.global_position)


func _measure(presets: Array, lights: Array, views: Array, sample_us: int) -> void:
    for preset: String in presets:
        graphics.call("select_preset", preset, false)
        for night: bool in lights:
            _night(night)
            for view: String in views:
                _pose(view)
                await _warm()
                var windows: Array[Dictionary] = []
                for _window in range(REPETITIONS):
                    windows.append(await _sample(sample_us))
                windows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fps < b.fps)
                print("LIGHTING_METRIC ", JSON.stringify({
                    "subject": subject, "preset": preset, "lighting": "night" if night else "day",
                    "view": view, "scale": root.scaling_3d_scale, "lod": root.mesh_lod_threshold,
                    "sample_s": sample_us / 1000000.0, "median": windows[1], "windows": windows,
                }))


func _sample(duration_us: int) -> Dictionary:
    var begin := Time.get_ticks_usec()
    var frames := 0
    var draws := 0
    var shadow_draws := 0
    var primitives := 0
    var cpu := 0.0
    var gpu := 0.0
    while Time.get_ticks_usec() - begin < duration_us:
        await RenderingServer.frame_post_draw
        frames += 1
        draws += root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        primitives += root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        shadow_draws += root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
        gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
    var elapsed := (Time.get_ticks_usec() - begin) / 1000000.0
    return {
        "fps": snappedf(frames / elapsed, .01),
        "cpu_ms": snappedf(cpu / frames, .01), "gpu_ms": snappedf(gpu / frames, .01),
        "draws": roundi(float(draws) / frames), "shadow_draws": roundi(float(shadow_draws) / frames),
        "primitives": roundi(float(primitives) / frames),
    }
