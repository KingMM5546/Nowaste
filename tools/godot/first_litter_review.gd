extends SceneTree
## Standalone validation and viewport capture. The shared street stays read-only.

const STREET := preload("res://scenes/blocks/industrial_street.tscn")
const SIZE := Vector2i(1920, 1080)
const PROPS := [
    preload("res://scenes/props/litter/litter_crushed_can.tscn"),
    preload("res://scenes/props/litter/litter_plastic_bottle.tscn"),
    preload("res://scenes/props/litter/litter_cardboard.tscn"),
    preload("res://scenes/props/litter/litter_food_wrapper.tscn"),
    preload("res://scenes/props/litter/litter_scrap_metal.tscn"),
    preload("res://scenes/props/litter/litter_refuse_bag.tscn"),
]
const WIDTH_DEPTH_HEIGHT := [
    Vector3(.131, .074, .064), Vector3(.231, .078, .066), Vector3(.277, .186, .033),
    Vector3(.178, .116, .030), Vector3(.207, .121, .069), Vector3(.377, .298, .340),
]
const POSITIONS := [
    Vector2(5.35, 1.26), Vector2(5.72, 1.04), Vector2(6.13, 1.20),
    Vector2(6.52, 1.28), Vector2(6.93, 1.12), Vector2(7.44, 1.19),
]
const YAWS := [-29.0, -22.0, 21.0, -36.0, 15.0, -12.0]
const REVIEW_RANGE := 2.4

var _failed := false
var _street: Node3D
var _eye: Camera3D
var _props: Array[Node3D] = []
var _folder: String


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var capture := not args.is_empty() and args[0] == "capture"
    if capture:
        if args.size() != 2 or DisplayServer.get_name() == "headless" or root.size != SIZE \
                or RenderingServer.get_current_rendering_method() != "forward_plus":
            push_error("Use a Windows 1920x1080 Forward+ window with -- capture ABSOLUTE_OUTPUT")
            quit(2)
            return
        _folder = args[1]
        if DirAccess.make_dir_recursive_absolute(_folder) != OK:
            push_error("Unable to create the capture directory")
            quit(2)
            return
    _street = STREET.instantiate()
    root.add_child(_street)
    var player: CharacterBody3D = _street.get_node("Player")
    player.process_mode = Node.PROCESS_MODE_DISABLED
    _eye = player.get_node("Camera3D")
    _street.get_node("ReviewHUD").hide()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    await physics_frame
    await physics_frame
    for index in PROPS.size():
        var prop: Node3D = PROPS[index].instantiate()
        root.add_child(prop)
        var point: Vector2 = POSITIONS[index]
        var floor_hit := _ray(Vector3(point.x, 1, point.y), Vector3(point.x, -.5, point.y), 1)
        _check(floor_hit.get("collider") == _street.get_node("Ground/EastSidewalk"), "review pad hits sidewalk")
        prop.position = Vector3(point.x, (floor_hit.get("position", Vector3.ZERO) as Vector3).y, point.y)
        prop.rotation_degrees.y = YAWS[index]
        _props.append(prop)
    await physics_frame
    await physics_frame
    for index in _props.size():
        _verify_prop(index)
    await _verify_world_occlusion()
    if capture and not _failed:
        await _render_review()
    if not _failed:
        print("NOWASTE_LITTER_OK: scale, floor contact, materials, eye-height rays, and world occlusion")
    quit(1 if _failed else 0)


func _verify_prop(index: int) -> void:
    var prop := _props[index]
    var visual := prop.find_children("*", "MeshInstance3D", true, false)
    _check(visual.size() == 1, str(prop.name) + " exports one batched mesh")
    if visual.size() != 1:
        return
    var instance := visual[0] as MeshInstance3D
    var mesh := instance.mesh as ArrayMesh
    var bounds := (prop.global_transform.affine_inverse() * instance.global_transform) * mesh.get_aabb()
    var size := Vector3(bounds.size.x, bounds.size.z, bounds.size.y)
    var expected: Vector3 = WIDTH_DEPTH_HEIGHT[index]
    _check((size - expected).abs().length() < .003, str(prop.name) + " measured scale")
    _check(absf(bounds.position.y) < .002, str(prop.name) + " visual bottom touches floor")
    _check(mesh.get_surface_count() >= 2, str(prop.name) + " has contrasting material surfaces")

    var pickup: Marker3D = prop.get_node("PickupAnchor")
    var grip: Marker3D = prop.get_node("GripAnchor")
    _check(bounds.grow(.001).has_point(pickup.position), str(prop.name) + " pickup is in visual bounds")
    _check(pickup.transform.is_equal_approx(grip.transform), str(prop.name) + " matching grip frame")
    _check(pickup.basis.z.is_equal_approx(Vector3.BACK), str(prop.name) + " +Z front")
    _check(bounds.has_point(prop.get_meta("center_of_mass_m")), str(prop.name) + " assumed center inside bounds")
    var eye_offset := Vector3(0, 1.68, 1.22)
    var approach := prop.position + eye_offset
    var direction := (pickup.global_position - approach).normalized()
    var target := pickup.global_position + direction * .045
    var hit := _ray(approach, target, 3)
    var collider := prop.get_node("PickupCollider")
    _check(hit.get("collider") == collider, str(prop.name) + " player-eye ray hits its collider before world")
    _check(_ray(approach, prop.position + Vector3(0, -.04, 0), 1).get("collider") == \
            _street.get_node("Ground/EastSidewalk"), str(prop.name) + " stays clear on world-only mask")
    _check(approach.distance_to(pickup.global_position) < REVIEW_RANGE, str(prop.name) + " inside review reach")
    var down := _ray(prop.position + Vector3.UP * .8, prop.position - Vector3.UP * .03, 2)
    _check(down.get("collider") == collider, str(prop.name) + " collider intercepts down ray")
    var hit_gap: float = (hit.get("position", Vector3.ZERO) as Vector3).distance_to(pickup.global_position)
    _check(hit_gap < .055, str(prop.name) + " ray contact is near visible grasp")
    var render_gap := _visual_grasp_gap(instance, pickup.global_position, approach, target)
    _check(render_gap < .03, str(prop.name) + " aim ray hits rendered geometry near the grasp")

    var source_triangles := 0
    for surface in mesh.get_surface_count():
        source_triangles += mesh.surface_get_array_index_len(surface) / 3
    print("LITTER_GEOMETRY ", prop.name, " wdh_m=", size, " surfaces=", mesh.get_surface_count(),
        " triangles=", source_triangles, " eye_reach_m=", snappedf(approach.distance_to(pickup.global_position), .001),
        " collider_to_anchor_m=", snappedf(hit_gap, .001),
        " mesh_to_anchor_m=", snappedf(render_gap, .001))


func _visual_grasp_gap(instance: MeshInstance3D, anchor: Vector3, from: Vector3, to: Vector3) -> float:
    # Centimeters keep the tiny film triangles above the intersection epsilon.
    const CM_PER_M := 100.0
    var to_mesh := instance.global_transform.affine_inverse()
    var local_from := (to_mesh * from) * CM_PER_M
    var local_to := (to_mesh * to) * CM_PER_M
    var local_anchor := (to_mesh * anchor) * CM_PER_M
    var faces := instance.mesh.get_faces()
    var closest := INF
    for index in range(0, faces.size(), 3):
        var hit: Variant = Geometry3D.segment_intersects_triangle(
            local_from, local_to, faces[index] * CM_PER_M,
            faces[index + 1] * CM_PER_M, faces[index + 2] * CM_PER_M)
        if hit is Vector3:
            closest = minf(closest, local_anchor.distance_to(hit))
    return closest / CM_PER_M


func _verify_world_occlusion() -> void:
    var wall := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(3.0, 1.2, .10)
    collision.shape = box
    wall.add_child(collision)
    wall.position = Vector3(6.4, .80, 1.84)
    root.add_child(wall)
    await physics_frame
    await physics_frame
    for prop in _props:
        var pickup: Marker3D = prop.get_node("PickupAnchor")
        var approach := prop.position + Vector3(0, 1.68, 1.22)
        _check(_ray(approach, pickup.global_position, 3).get("collider") == wall,
            str(prop.name) + " world obstacle occludes pickup")
    wall.queue_free()
    await physics_frame


func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
    return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))


func _render_review() -> void:
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    root.msaa_3d = Viewport.MSAA_4X
    root.mesh_lod_threshold = 1.0
    RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
    print("LITTER_HARDWARE ", OS.get_name(), ", ", OS.get_processor_name(), ", ",
        RenderingServer.get_video_adapter_name(), ", ", RenderingServer.get_current_rendering_driver_name())
    for mode: String in ["day", "night"]:
        if mode == "night":
            _street.call("toggle_review_lighting")
        _pose(Vector3(6.40, 1.68, 2.85), Vector3(6.40, .055, 1.15), 77.0)
        await _capture(mode + "-eye")
        await _profile(mode)
        _pose(Vector3(6.46, .81, 2.59), Vector3(6.46, .085, 1.16), 53.0)
        await _capture(mode + "-detail")

    # Keep the same view and remove street draws to measure imported pack LODs alone.
    _eye.reparent(root)
    _street.hide()
    root.mesh_lod_threshold = .01
    await _settle()
    var full := _visible(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
    var draws := _visible(Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
    root.mesh_lod_threshold = 12.0
    await _settle()
    var reduced := _visible(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
    print("LITTER_PACK_LOD same-camera primitives=", full, " -> ", reduced, " visible_draws=", draws,
        " -> ", _visible(Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
    _check(reduced > 0 and reduced < full, "imported LOD lowers pack primitives at the same view")


func _profile(mode: String) -> void:
    const FRAMES := 30
    var viewport := root.get_viewport_rid()
    var cpu := 0.0
    var gpu := 0.0
    var start := Time.get_ticks_usec()
    for frame in FRAMES:
        await RenderingServer.frame_post_draw
        cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
        gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
    var seconds := (Time.get_ticks_usec() - start) / 1000000.0
    print("LITTER_PROFILE ", mode, " fps=", snappedf(FRAMES / seconds, .1),
        " cpu_render_ms=", snappedf(cpu / FRAMES, .01), " gpu_render_ms=", snappedf(gpu / FRAMES, .01),
        " visible_draws=", _visible(Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
        " visible_primitives=", _visible(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
        " renderer_mib=", snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, .1))


func _pose(position: Vector3, target: Vector3, fov: float) -> void:
    _eye.global_position = position
    _eye.look_at(target)
    _eye.fov = fov


func _settle() -> void:
    for frame in 10:
        await RenderingServer.frame_post_draw


func _capture(name: String) -> void:
    await _settle()
    var image := root.get_texture().get_image()
    _check(image.get_size() == SIZE, name + " target resolution")
    _check(image.save_png(_folder.path_join(name + ".png")) == OK, "save " + name)
    print("LITTER_CAPTURE ", name, " ", image.get_size())


func _visible(metric: Viewport.RenderInfo) -> int:
    return root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, metric)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failed = true
        push_error("NOWASTE_LITTER_FAIL: " + message)
