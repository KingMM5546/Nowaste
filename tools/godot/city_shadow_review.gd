extends "res://tools/godot/first_street_night_review.gd"
## Native timings and additional shadow counters at the four Issue #100 reference poses.

const VIEWS := ["spawn", "crossing", "recycler-2m", "recycler-6m"]

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 3 or args[0] not in ["before", "after"] or DisplayServer.get_name() != "Windows" or root.size != SIZE or RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("Expected native Windows Forward+ at 1920 × 1080 with -- before|after OUTPUT_FOLDER EXACT_SHA")
        quit(2)
        return

    subject = args[0]
    output_dir = args[1]
    var main := MAIN.instantiate()
    root.add_child(main)
    current_scene = main
    street = main.get_node("FirstStreet")
    var player := street.get_node("Player") as CharacterBody3D
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    eye = player.get_node("Camera3D")
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    graphics = root.get_node("GraphicsSettings")
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    viewport_rid = root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
    print("CITY_COUNTERS_RUN ", JSON.stringify({"subject": subject, "sha": args[2],
        "adapter": RenderingServer.get_video_adapter_name(), "driver": RenderingServer.get_current_rendering_driver_name()}))
    _check(DirAccess.make_dir_recursive_absolute(output_dir) == OK, "matrix evidence directory")
    await _capture()
    await _measure(["High", "Performance"], [false, true], VIEWS, 1500000)
    _finish()

func _capture() -> void:
    graphics.call("select_preset", "High", false)
    for night: bool in [false, true]:
        _night(night)
        for view: String in VIEWS:
            _pose(view)
            await _warm()
            var filename := "%s-%s-%s.png" % [subject, "night" if night else "day", view]
            var frame := root.get_texture().get_image()
            _check(frame != null and frame.get_size() == SIZE and frame.save_png(output_dir.path_join(filename)) == OK, filename)
            print("CITY_COUNTERS_CAPTURE ", filename, " eye=", eye.global_position)

func _sample(duration_us: int) -> Dictionary:
    var start := Time.get_ticks_usec()
    var previous := start
    var cpu_ms: float = 0.0
    var gpu_ms: float = 0.0
    var draws: int = 0
    var shadow_draws: int = 0
    var primitives: int = 0
    var shadow_primitives: int = 0
    var frame_intervals := PackedFloat32Array()
    while previous - start < duration_us:
        await RenderingServer.frame_post_draw
        var now := Time.get_ticks_usec()
        frame_intervals.push_back(float(now - previous) / 1000.0)
        previous = now
        cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
        gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
        draws += root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        shadow_draws += root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        primitives += root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        shadow_primitives += root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
    var frames := frame_intervals.size()
    frame_intervals.sort()
    return {"fps": snappedf(frames * 1000000.0 / (previous - start), 0.01),
        "cpu_ms": snappedf(cpu_ms / frames, 0.01), "gpu_ms": snappedf(gpu_ms / frames, 0.01),
        "p95_wall_ms": snappedf(frame_intervals[ceili(frames * 0.95) - 1], 0.01),
        "draws": roundi(float(draws) / frames), "shadow_draws": roundi(float(shadow_draws) / frames),
        "primitives": roundi(float(primitives) / frames), "shadow_primitives": roundi(float(shadow_primitives) / frames)}
