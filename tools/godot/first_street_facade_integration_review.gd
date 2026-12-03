extends SceneTree
## Run the same driver against the pinned Dev baseline and the facade candidate.

const STREET = preload("res://scenes/main.tscn")
const VIEWS := {
    "spawn": [Vector3(-6.2, 1.71, 36), Vector3(-6.2, 1.71, 0)],
    "west-sidewalk": [Vector3(-6.2, 1.68, 9.0), Vector3(-8.8, 1.93, -1.8)],
    "east-sidewalk": [Vector3(6.2, 1.68, -9.0), Vector3(8.8, 1.93, 1.8)],
    "crossing": [Vector3(0, 1.68, -0.8), Vector3(9.5, 1.93, 0.35)],
    "second-shift": [Vector3(-3.0, 1.68, 1.25), Vector3(-9.5, 2.5, 0)],
    "intake-annex": [Vector3(3.0, 1.68, -1.25), Vector3(9.5, 2.65, 0)],
    "west-distance": [Vector3(-6.2, 1.68, 21.4), Vector3(-9.5, 2.4, 0)],
    "east-distance": [Vector3(6.2, 1.68, -21.4), Vector3(9.5, 2.4, 0)],
    "recycler": [Vector3(-5.675, 1.68, -29), Vector3(-7.675, 1.30, -29)],
}
const FACADES := ["SecondShiftStorefront", "NoTrashIntakeAnnex"]
const SAMPLED := ["second-shift", "intake-annex", "west-distance", "recycler"]
const REPETITIONS := 3
const WARM_FRAMES := 26
const SAMPLE_US := 1250000

var street: Node3D
var player: CharacterBody3D
var eye: Camera3D
var graphics: Node
var output: String
var subject: String
var variant_nodes: Array[Node3D] = []
var fails: PackedStringArray = []


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 4 or args[0] not in ["before", "after"] or args[2] not in ["review", "overlay", "verify", "metrics", "performance-night", "geometry-control"]:
        push_error("Use -- before|after ABSOLUTE_OUTPUT review|overlay|verify|metrics|performance-night|geometry-control EXACT_SHA")
        quit(2)
        return
    subject = args[0]
    output = args[1]
    var mode: String = args[2]
    if mode != "verify" and (DisplayServer.get_name() != "Windows" or root.size != Vector2i(1920,1080) or RenderingServer.get_current_rendering_method() != "forward_plus"):
        push_error("Need Windows Forward+ at 1920 × 1080. Window is %s." % str(root.size))
        quit(2)
        return
    if mode != "verify" and DirAccess.make_dir_recursive_absolute(output) != OK:
        push_error("Could not create output directory.")
        quit(2)
        return
    # The engine draws the actual physics shapes when this is enabled before instancing.
    debug_collisions_hint = mode == "overlay"
    var main := STREET.instantiate()
    root.add_child(main)
    current_scene = main
    street = main.get_node("FirstStreet")
    player = street.get_node("Player")
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    eye = player.get_node("Camera3D")
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    for name: String in FACADES:
        var facade := street.get_node_or_null("Architecture/" + name) as Node3D
        if facade != null:
            variant_nodes.append(facade)
    _check(variant_nodes.size() == (2 if subject == "after" else 0), "expected facade instances")
    await physics_frame
    await physics_frame
    _check_collision()
    print("FACADE_RUN ", JSON.stringify({
        "sha": args[3], "subject": subject, "mode": mode,
        "device": RenderingServer.get_video_adapter_name(),
        "driver": RenderingServer.get_current_rendering_driver_name(),
        "cpu": OS.get_processor_name(), "viewport": str(root.size),
    }))
    if mode == "verify":
        _finish()
        return

    graphics = root.get_node("GraphicsSettings")
    graphics.call("select_preset", "Performance" if mode in ["performance-night", "geometry-control"] else "High", false)
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
    if mode == "overlay":
        for view: String in ["second-shift", "intake-annex", "recycler"]:
            _pose(view)
            await _warm()
            await _shot("collision-" + view)
    elif mode == "review":
        await _capture_views()
        await _check_lod()
        await _measure()
    elif mode == "performance-night":
        await _measure(["Performance"], [true])
    elif mode == "geometry-control":
        await _measure_visibility()
    else:
        await _measure()
    _finish()


func _finish() -> void:
    for failure: String in fails:
        printerr("FACADE_REVIEW_FAIL ", failure)
    if fails.is_empty():
        print("FACADE_REVIEW_OK")
    quit(0 if fails.is_empty() else 1)


func _check(ok: bool, name: String) -> void:
    if not ok:
        fails.append(name)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [player.get_rid()]
    return street.get_world_3d().direct_space_state.intersect_ray(query)


func _check_collision() -> void:
    var label: String
    for x: float in [-6.2, 6.2]:
        label = "west" if x < 0 else "east"
        var sweep := Transform3D(Basis.IDENTITY, Vector3(x, 0.035, 10.0))
        _check(not player.test_move(sweep, Vector3(0,0,-20), null, 0.001), label + " central sidewalk capsule sweep")
        for z: float in [-10, -4, 0, 4, 10]:
            var floor_hit := _ray(Vector3(x,1,z),Vector3(x,-.25,z))
            _check(not floor_hit.is_empty() and absf(floor_hit.get("position", Vector3.DOWN).y) < .016, label + " sidewalk floor")
    var crossing := Transform3D(Basis.IDENTITY, Vector3(-6.2, 0.035, 0.0))
    _check(not player.test_move(crossing, Vector3(12.4,0,0), null, 0.001), "crosswalk capsule sweep")
    var recycler := _ray(Vector3(-6.2,1.15,-29),Vector3(-9.0,1.15,-29))
    var cabinet: Node = street.get_node("Recycler/IntakeCabinet")
    _check(recycler.get("collider") == cabinet, "original RECLAIM-01 cabinet")
    for facade: Node3D in variant_nodes:
        var side := signf(facade.global_position.x)
        var face_hit := _ray(Vector3(side*8.8,1.28,-1.0),Vector3(side*10.25,1.28,-1.0))
        _check(face_hit.get("collider") == facade.get_node("Wall"), str(facade.name) + " frontage collider")
        var apron_hit := _ray(Vector3(side*9.19,1.04,-1.0),Vector3(side*9.19,-.22,-1.0))
        _check(not apron_hit.is_empty() and absf(apron_hit.get("position", Vector3.DOWN).y) < .016, str(facade.name) + " flush apron")
        print("FACADE_COLLIDER ", facade.name, " face=", face_hit.get("position"), " apron=", apron_hit.get("position"))
    print("FACADE_ROUTE ", "PASS" if fails.is_empty() else "FAIL", " two 20 m sidewalk sweeps, 12.4 m crossing, RECLAIM-01 ray")


func _capture_views() -> void:
    for night: bool in [false, true]:
        _night(night)
        for view: String in VIEWS:
            if subject == "before" and view in ["west-distance","east-distance","recycler"]:
                continue
            _pose(view)
            await _warm()
            await _shot(("night-" if night else "day-") + view)


func _shot(label: String) -> void:
    await RenderingServer.frame_post_draw
    var pixels := root.get_texture().get_image()
    if pixels == null or pixels.get_size() != Vector2i(1920,1080) or pixels.save_png(output.path_join(subject + "-" + label + ".png")) != OK:
        _check(false, "Unable to save frame " + label)
    print("FACADE_CAPTURE ", subject, " ", label, " eye=", eye.global_position, " lod=", _states())


func _pose(view: String) -> void:
    var positions: Array = VIEWS[view]
    eye.global_position = positions[0]
    eye.look_at(positions[1])


func _night(night: bool) -> void:
    if bool(street.get("night_mode")) != night:
        street.call("toggle_review_lighting")


func _warm() -> void:
    for _frame in range(WARM_FRAMES):
        await RenderingServer.frame_post_draw


func _states() -> Dictionary:
    var state := {}
    for facade: Node3D in variant_nodes:
        state[facade.name] = {
            "distance": facade.get_node("Distance").visible,
            "close": facade.get_node("Close").visible,
        }
    return state


func _check_lod() -> void:
    _night(false)
    for i in range(variant_nodes.size()):
        var facade := variant_nodes[i]
        var near_view := "second-shift" if i == 0 else "intake-annex"
        var distant_view := "west-distance" if i == 0 else "east-distance"
        _pose(near_view)
        await _warm()
        _check(facade.get_node("Close").visible and not facade.get_node("Distance").visible, str(facade.name) + " near tier")
        _pose(distant_view)
        await _warm()
        _check(facade.get_node("Distance").visible and not facade.get_node("Close").visible, str(facade.name) + " distance tier")
        var auto := _visible(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        # Overrides are evidence-only and compare the same view and renderer settings.
        facade.call("set_review_detail", 1)
        await _warm()
        var force_close := _visible(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        facade.call("set_review_detail", 0)
        _pose(near_view)
        await _warm()
        _check(facade.get_node("Close").visible, str(facade.name) + " return to near tier")
        _check(auto > 0 and force_close > auto, str(facade.name) + " measured LOD primitive reduction")
        print("FACADE_LOD ", JSON.stringify({
            "asset": facade.name, "view": distant_view, "high_primitives_forced_near": force_close,
            "high_primitives_auto_distance": auto,
        }))


func _measure(presets: Array = ["High", "Performance"], night_modes: Array = [false, true]) -> void:
    for preset: String in presets:
        graphics.call("select_preset", preset, false)
        for night: bool in night_modes:
            _night(night)
            for view: String in SAMPLED:
                _pose(view)
                await _warm()
                var runs: Array[Dictionary] = []
                for _rep in range(REPETITIONS):
                    runs.append(await _sample())
                runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fps < b.fps)
                print("FACADE_METRIC ",JSON.stringify({
                    "subject": subject, "preset": preset, "lighting": "night" if night else "day",
                    "view": view, "render_scale": root.scaling_3d_scale, "mesh_lod": root.mesh_lod_threshold,
                    "sample_s": SAMPLE_US/1000000.0, "runs": runs, "median": runs[1], "lod": _states(),
                }))


func _measure_visibility() -> void:
    _check(variant_nodes.size() == 2, "the geometry control requires both facade instances")
    _night(true)
    for view: String in ["second-shift", "intake-annex", "recycler"]:
        _pose(view)
        # Retain the installed aprons, colliders, camera and render resources in both states.
        for enabled: bool in [true, false, false, true]:
            for facade: Node3D in variant_nodes:
                facade.visible = enabled
            await _warm()
            print("FACADE_GEOMETRY_CONTROL ", JSON.stringify({
                "view": view, "facades_visible": enabled, "sample": await _sample(),
            }))
    for facade: Node3D in variant_nodes:
        facade.show()


func _sample() -> Dictionary:
    var begin := Time.get_ticks_usec()
    var rid := root.get_viewport_rid()
    var frames := 0
    var draws := 0
    var primitives := 0
    var shadow_draws := 0
    var cpu := 0.0
    var gpu := 0.0
    while Time.get_ticks_usec() - begin < SAMPLE_US:
        await RenderingServer.frame_post_draw
        frames += 1
        draws += _visible(Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        primitives += _visible(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        shadow_draws += root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
        gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
    var wall := (Time.get_ticks_usec() - begin)/1000000.0
    return {
        "fps": snappedf(frames/wall,.01), "wall_ms": snappedf(1000.0*wall/frames,.01),
        "draws": roundi(float(draws)/frames), "primitives": roundi(float(primitives)/frames),
        "shadow_draws": roundi(float(shadow_draws)/frames),
        "cpu_render_ms": snappedf(cpu/frames,.01), "gpu_render_ms": snappedf(gpu/frames,.01),
    }


func _visible(metric: Viewport.RenderInfo) -> int:
    return root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, metric)
