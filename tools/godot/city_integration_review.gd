extends "res://tools/godot/first_street_night_review.gd"
## Capture real scenes and a fixed WASD route without changing the street runtime.

const CITY_POSES := {
    "spawn": [Vector3(-6.2, 1.71, 36.0), Vector3(-6.2, 1.71, -5.0)],
    "crew-approach": [Vector3(-6.15, 1.68, 26.9), Vector3(-11.10, 1.80, 25.9)],
    "crew-interior": [Vector3(-13.60, 1.734, 24.80), Vector3(-19.55, 1.46, 28.75)],
    "crew-workbench": [Vector3(-15.4, 1.734, 31.80), Vector3(-19.9, 1.35, 32.25)],
    "crossing-skyline": [Vector3(-2.45, 1.68, 0.0), Vector3(24.0, 14.1, -67.0)],
    "north-gate": [Vector3(-2.5, 1.68, -40.0), Vector3(23.0, 12.6, -68.0)],
    "east-service": [Vector3(15.95, 1.57, 13.5), Vector3(44.0, 3.5, 15.0)],
    "hq-plot-inspection": [Vector3(20.8, 1.68, -50.8), Vector3(25.0, 14.4, -65.0)],
    "city-overview": [Vector3(-22.0, 29.0, 32.0), Vector3(8.0, 1.8, -40.0)],
}
const WALK_START := Vector3(-6.2, 0.03, 36.0)
const MATCHED_WALK := [
    Vector3(-6.2, 0.0, 0.0), Vector3(6.2, 0.0, 0.0), Vector3(6.2, 0.0, -22.5),
]
const CREW_WALK := [
    Vector3(-6.2, 0.0, 24.75), Vector3(-14.1, 0.054, 24.75),
    Vector3(-17.8, 0.054, 24.75), Vector3(-17.8, 0.054, 31.6),
    Vector3(-17.8, 0.054, 24.75), Vector3(-13.1, 0.054, 24.75),
    Vector3(-6.2, 0.0, 24.75), Vector3(-6.2, 0.0, -12.0),
]

var player: CharacterBody3D
var profiling_walk := false
var samples: Array[Vector2] = []

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 4 or args[0] not in ["before", "after"] or args[2] not in ["city", "motion", "walk-day", "walk-night"]:
        push_error("Use -- before|after ABSOLUTE_OUTPUT city|motion|walk-day|walk-night EXACT_SHA")
        quit(2)
        return
    if DisplayServer.get_name() != "Windows" or root.size != SIZE or RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("City evidence requires native Windows Forward+ at 1920 × 1080")
        quit(2)
        return
    subject = args[0]
    output_dir = args[1]
    if DirAccess.make_dir_recursive_absolute(output_dir) != OK:
        push_error("Unable to create city evidence directory")
        quit(2)
        return

    var main := MAIN.instantiate()
    root.add_child(main)
    current_scene = main
    street = main.get_node("FirstStreet")
    player = street.get_node("Player")
    eye = player.get_node("Camera3D")
    graphics = root.get_node("GraphicsSettings")
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    viewport_rid = root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
    print("CITY_REVIEW_RUN ", JSON.stringify({"subject": subject, "sha": args[3], "mode": args[2],
        "adapter": RenderingServer.get_video_adapter_name(), "driver": RenderingServer.get_current_rendering_driver_name(),
        "viewport": str(root.size)}))

    if args[2] == "city":
        player.set_physics_process(false)
        graphics.call("select_preset", "High", false)
        for night: bool in [false, true]:
            _night(night)
            for view: String in CITY_POSES:
                await _capture_city_pose(view, night)
    elif args[2] == "motion":
        RenderingServer.frame_post_draw.connect(_record_frame)
        for preset in ["High", "Performance"]:
            graphics.call("select_preset", preset, false)
            for phase: bool in [false, true]:
                _night(phase)
                await _motion(MATCHED_WALK, preset, phase, true)
    else:
        graphics.call("select_preset", "High", false)
        var night: bool = args[2] == "walk-night"
        _night(night)
        await _motion(CREW_WALK, "High", night, false)

    _finish()

func _capture_city_pose(view: String, night: bool) -> void:
    var pose: Array = CITY_POSES[view]
    eye.global_position = pose[0]
    eye.look_at(pose[1])
    await _warm()
    var filename := "%s-%s-%s.png" % [subject, "night" if night else "day", view]
    var frame := root.get_texture().get_image()
    _check(frame != null and frame.get_size() == SIZE and frame.save_png(output_dir.path_join(filename)) == OK, filename)
    var hub := street.get_node_or_null("Architecture/EliOperationsHub/Distance") as Node3D
    var hq := street.get_node_or_null("Architecture/CityEdge/NoTrashHeadquarters/Distance") as Node3D
    print("CITY_CAPTURE ", JSON.stringify({"file": filename, "eye": str(pose[0]),
        "eli_lod": "absent" if hub == null else ("distance" if hub.visible else "close"),
        "hq_lod": "absent" if hq == null else ("distance" if hq.visible else "close"),
        "draws": root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
        "shadow_draws": root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)}))

func _motion(points: Array, preset: String, night: bool, collect: bool) -> void:
    player.global_position = WALK_START
    player.velocity = Vector3.ZERO
    player.rotation.y = 0.0
    await _warm()
    var start := Time.get_ticks_usec()
    samples.clear()
    profiling_walk = collect
    for point: Vector3 in points:
        await _stride(point)
    profiling_walk = false
    if collect:
        var elapsed := (Time.get_ticks_usec() - start) / 1000000.0
        var totals := Vector2.ZERO
        for sample in samples:
            totals += sample
        _check(not samples.is_empty(), "walk samples")
        if not samples.is_empty():
            print("CITY_WALK_METRIC ", JSON.stringify({"subject": subject, "preset": preset,
                "phase": "night" if night else "day", "frames": samples.size(), "elapsed_s": elapsed,
                "fps": samples.size() / elapsed, "cpu_ms": totals.x / samples.size(), "gpu_ms": totals.y / samples.size()}))

func _stride(target: Vector3) -> void:
    var delta := target - player.global_position
    delta.y = 0.0
    var forward := delta.normalized()
    player.rotation.y = atan2(-forward.x, -forward.z)
    var move := InputEventKey.new()
    move.physical_keycode = KEY_W
    move.keycode = KEY_W
    move.pressed = true
    Input.parse_input_event(move)
    Input.flush_buffered_events()
    var steps := ceili(delta.length() / 5.0 * Engine.physics_ticks_per_second) + 16
    for tick in steps:
        await physics_frame
        if (target - player.global_position).dot(forward) <= 0.03:
            break
    move = InputEventKey.new()
    move.physical_keycode = KEY_W
    move.keycode = KEY_W
    move.pressed = false
    Input.parse_input_event(move)
    Input.flush_buffered_events()
    for tick in 5:
        await physics_frame
    var finish := player.global_position
    _check(Vector2(finish.x - target.x, finish.z - target.z).length() <= 0.16 and absf(finish.y - target.y) <= 0.13,
            "walking waypoint %s reached at %s" % [target, finish])

func _record_frame() -> void:
    if profiling_walk:
        samples.push_back(Vector2(RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid),
            RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)))
