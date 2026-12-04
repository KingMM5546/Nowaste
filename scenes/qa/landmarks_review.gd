extends Node3D
## Standalone asset review with 1080p readback and collision checks on the real wrappers.

const LOD = preload("res://scenes/props/first_street/facade_detail.gd")
const RESOLUTION := Vector2i(1920, 1080)
const HUB_STATIONS := {
    "UpgradeBench": Vector3(-4.98, 0, -2.61),
    "SkillsNotebook": Vector3(-0.89, 0, -2.57),
    "ToolStorage": Vector3(4.87, 0, -2.48),
    "RestArea": Vector3(3.95, 0, 1.24),
}

@onready var site: Node3D = $Site
@onready var hub: LOD = $Site/Hub
@onready var hq: LOD = $Site/HQ

var render_view: SubViewport
var camera: Camera3D
var sky: ProceduralSkyMaterial
var environment: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var lamps: Array[OmniLight3D] = []
var view_index := 0
var night := false


func _ready() -> void:
    var arguments := OS.get_cmdline_user_args()
    var capture_index := arguments.find("--capture-dir")
    var graphical := DisplayServer.get_name() != "headless"
    if capture_index >= 0 and (capture_index + 1 >= arguments.size() or not graphical):
        _fail("--capture-dir requires a path and a graphical renderer")
        return
    _ground(Vector3(0, -0.18, 0), Vector3(214, 0.36, 214), Color("#47575e"), true)
    if graphical:
        _setup_renderer()
    await get_tree().physics_frame
    await get_tree().physics_frame
    if not _verify():
        return
    if capture_index >= 0:
        await _capture(arguments[capture_index + 1])
    elif arguments.has("--verify") or not graphical:
        get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
    if camera == null or not event.is_pressed() or event.is_echo():
        return
    match event.keycode:
        KEY_1, KEY_2, KEY_3, KEY_4:
            view_index = event.keycode - KEY_1
            _look(view_index)
        KEY_N:
            night = not night
            _lighting(night)


func _fail(message: String) -> void:
    printerr("LANDMARK_FAIL: ", message)
    get_tree().quit(1)


func _mesh_stats(group: Node3D, landmark: Node3D) -> Dictionary:
    var bounds := AABB()
    var triangles := 0
    var emissive := 0
    var surfaces := 0
    for node in group.find_children("*", "MeshInstance3D", true, false):
        var mesh := node as MeshInstance3D
        var local := landmark.global_transform.affine_inverse() * mesh.global_transform
        var mesh_bounds: AABB = local * mesh.get_aabb()
        bounds = mesh_bounds if triangles == 0 else bounds.merge(mesh_bounds)
        triangles += int(mesh.mesh.get_faces().size() / 3.0)
        for surface in mesh.mesh.get_surface_count():
            surfaces += 1
            var material := mesh.get_active_material(surface) as StandardMaterial3D
            if material != null and material.emission_enabled:
                emissive += 1
    return {"bounds": bounds, "triangles": triangles, "emissive": emissive, "surfaces": surfaces}


func _verify() -> bool:
    for landmark: LOD in [hub, hq]:
        var close := _mesh_stats(landmark.close_meshes, landmark)
        var distance := _mesh_stats(landmark.distance_meshes, landmark)
        var a: AABB = close.bounds
        var b: AABB = distance.bounds
        var expected := Vector3(14.40, 6.52, 11.52) if landmark == hub else Vector3(21.60, 39.50, 15.87)
        if absf(a.position.y) > 0.01 or (a.size - expected).length() > 0.20 \
                or a.position.distance_to(b.position) > 0.12 or a.end.distance_to(b.end) > 0.12 \
                or distance.triangles <= 0 or distance.triangles >= close.triangles \
                or close.emissive == 0 or distance.emissive == 0:
            _fail("Unexpected imported bounds, LOD or materials %s %s / %s" % [landmark.name, close, distance])
            return false
        print("LANDMARK_MESH ", landmark.name, " close=", close, " distance=", distance)

    var entry := Vector3(3.25, 0, 6.75)
    var junction := Vector3(3.25, 0, -0.4)
    if not _clear(hub, entry, junction, 1.0) or not _clear(hub, junction, entry, 1.0):
        _fail("A two-metre wide clearance envelope must fit the hub entrance in both directions")
        return false
    for marker_name: String in HUB_STATIONS:
        var endpoint: Vector3 = HUB_STATIONS[marker_name]
        var corner := Vector3(endpoint.x, 0, minf(-0.4, endpoint.z))
        var marker := hub.get_node_or_null("Markers/" + marker_name) as Marker3D
        if marker == null or not _clear(hub, junction, Vector3(3.25, 0, corner.z)) \
                or not _clear(hub, Vector3(3.25, 0, corner.z), corner) \
                or not _clear(hub, corner, endpoint) or not _supported(hub, endpoint) \
                or marker.position.distance_to(endpoint + Vector3(0, 1.1, 0)) > 1.1:
            _fail("Workshop station is missing, blocked or outside approach reach: " + marker_name)
            return false
        print("LANDMARK_STATION_OK ", marker_name, " approach=", endpoint, " marker=", marker.position)

    if not _supported(hub, Vector3(3.25, 0, 5.18)) or not _supported(hub, Vector3(3.25, 0, 4.94)) \
            or not _supported(hq, Vector3(0, 0, 7.72)) \
            or not _clear(hq, Vector3(0, 0, 14), Vector3(0, 0, 8.1), 1.0) \
            or not _clear(hq, Vector3(0, 0, 8.1), Vector3(0, 0, 7.34)):
        _fail("A threshold or the HQ pedestrian approach is blocked or unsupported")
        return false
    if not _blocks(hub, Vector3(-4, 1.1, 6), Vector3(-4, 1.1, 4)) \
            or not _blocks(hub, Vector3(0, 1.1, -4), Vector3(0, 1.1, -6)) \
            or not _blocks(hq, Vector3(0, 1.68, 7.7), Vector3(0, 1.68, 6)) \
            or not _blocks(hq, hq.to_local(Vector3(-7, 1.68, 66)), Vector3(0, 34.7, 0)):
        _fail("A wall, closed HQ portal or review skyline sightline did not meet its collision target")
        return false
    print("LANDMARK_OK hub route, station reach, floor support, solid facades and HQ skyline sightline")
    return true


func _clear(landmark: Node3D, start: Vector3, finish: Vector3, radius: float = 0.32) -> bool:
    var capsule := CapsuleShape3D.new()
    capsule.height = maxf(1.76, radius * 2)
    capsule.radius = radius
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.transform.origin = landmark.to_global(start + Vector3.UP * (capsule.height * 0.5 + 0.12))
    # A sweep ignores existing overlaps, so verify the starting volume explicitly.
    var space := site.get_world_3d().direct_space_state
    if not space.intersect_shape(query, 1).is_empty():
        return false
    query.motion = landmark.to_global(finish) - landmark.to_global(start)
    if query.motion.is_zero_approx():
        return true
    return space.cast_motion(query)[0] >= 0.999


func _ray(landmark: Node3D, from: Vector3, to: Vector3) -> Dictionary:
    var query := PhysicsRayQueryParameters3D.create(landmark.to_global(from), landmark.to_global(to))
    return site.get_world_3d().direct_space_state.intersect_ray(query)


func _supported(landmark: Node3D, point: Vector3) -> bool:
    var hit := _ray(landmark, point + Vector3.UP * 0.13, point + Vector3.DOWN * 0.03)
    return hit.get("collider") == landmark.get_node("Collision")


func _blocks(landmark: Node3D, from: Vector3, to: Vector3) -> bool:
    return _ray(landmark, from, to).get("collider") == landmark.get_node("Collision")


func _ground(center: Vector3, size: Vector3, color: Color, solid: bool = false) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.94
    mesh.material = material
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = center
    site.add_child(instance)
    if solid:
        var body := StaticBody3D.new()
        var collision := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = size
        collision.shape = box
        instance.add_child(body)
        body.add_child(collision)


func _setup_renderer() -> void:
    var presentation := SubViewportContainer.new()
    add_child(presentation)
    presentation.scale = get_viewport().get_visible_rect().size / Vector2(RESOLUTION)
    render_view = SubViewport.new()
    render_view.size = RESOLUTION
    render_view.own_world_3d = true
    render_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    render_view.msaa_3d = Viewport.MSAA_2X
    presentation.add_child(render_view)
    site.reparent(render_view)

    camera = Camera3D.new()
    camera.near = 0.08
    camera.far = 180
    site.add_child(camera)
    camera.make_current()
    sky = ProceduralSkyMaterial.new()
    sky.sun_angle_max = 0
    environment = Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.tonemap_mode = Environment.TONE_MAPPER_ACES
    environment.sky = Sky.new()
    environment.sky.sky_material = sky
    var world := WorldEnvironment.new()
    world.environment = environment
    site.add_child(world)
    sun = DirectionalLight3D.new()
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 112.0
    sun.light_angular_distance = 0.45
    site.add_child(sun)
    fill = DirectionalLight3D.new()
    site.add_child(fill)

    _lamp(hub, Vector3(3.25, 2.62, 5.71), Color("#ffc080"), 7)
    _lamp(hub, Vector3(-4.1, 3.49, -1.6), Color("#ffc080"), 8)
    _lamp(hub, Vector3(2.72, 3.43, 0.2), Color("#ffd297"), 8)
    _lamp(hq, Vector3(0, 3.86, 8.64), Color("#ade3ee"), 12)
    _ground(Vector3(-13, -0.019, 0.85), Vector3(19.5, 0.04, 15.0), Color("#757e79"))
    _ground(Vector3(17, -0.019, -21), Vector3(25.0, 0.04, 20.7), Color("#879193"))
    for x in range(-21, -4, 2):
        _ground(Vector3(x, 0.003, 7.28), Vector3(0.016, 0.001, 2.1), Color("#465454"))
    for x in range(6, 30, 3):
        _ground(Vector3(x, 0.003, -12), Vector3(0.018, 0.001, 2.5), Color("#526369"))
    _ground(Vector3(5, -0.002, 12), Vector3(53.0, 0.009, 0.09), Color("#9c9072"))
    _lighting(false)
    _look(0)


func _lamp(landmark: Node3D, point: Vector3, color: Color, extent: float) -> void:
    var lamp := OmniLight3D.new()
    lamp.position = point
    lamp.light_color = color
    lamp.omni_range = extent
    lamp.omni_attenuation = 1.3
    lamp.shadow_enabled = true
    landmark.add_child(lamp)
    lamps.append(lamp)


func _lighting(dark: bool) -> void:
    sky.sky_top_color = Color("#182843" if dark else "#537489")
    sky.sky_horizon_color = Color("#465a70" if dark else "#a1adb0")
    sky.ground_horizon_color = sky.sky_horizon_color
    sky.ground_bottom_color = Color("#293746" if dark else "#62737b")
    environment.ambient_light_color = Color("#86a0be" if dark else "#ccdde0")
    environment.ambient_light_energy = 0.40 if dark else 0.67
    environment.glow_enabled = dark
    environment.glow_intensity = 0.16
    sun.rotation_degrees = Vector3(-37, 38, 0) if dark else Vector3(-35, -31, 0)
    sun.light_color = Color("#94bafa" if dark else "#ffdfb4")
    sun.light_energy = 0.46 if dark else 1.55
    fill.rotation_degrees = Vector3(-38, 44, 0)
    fill.light_color = Color("#a7c8e5")
    fill.light_energy = 0.23 if dark else 0.33
    for lamp in lamps:
        lamp.light_energy = 3.2 if dark else 1.0


func _look(shot: int) -> void:
    var views := [
        [hub.to_global(Vector3(9.6, 1.68, 14.1)), hub.to_global(Vector3(0.2, 2.8, 1.9)), 45.0],
        [hub.to_global(Vector3(-3.6, 1.68, 4.25)), hub.to_global(Vector3(0.55, 1.38, -2.1)), 65.0],
        [hq.to_global(Vector3(16.0, 1.68, 38.0)), hq.to_global(Vector3(0, 17.3, 0)), 54.0],
        [Vector3(-7, 1.68, 66), Vector3(2.2, 11.9, -14), 38.0],
    ]
    camera.look_at_from_position(views[shot][0], views[shot][1])
    camera.fov = views[shot][2]


func _draw_frames(count: int) -> void:
    for index in count:
        await RenderingServer.frame_post_draw


func _capture(directory: String) -> void:
    if DirAccess.make_dir_recursive_absolute(directory) != OK:
        _fail("Could not create capture directory")
        return
    var names := ["eli-exterior", "eli-interior", "notrash-tower", "paired-skyline"]
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    for dark in [false, true]:
        _lighting(dark)
        for shot in names.size():
            _look(shot)
            await _draw_frames(14)
            var distance := shot == 3
            if (shot != 2 and hub.distance_meshes.visible != distance) \
                    or (shot >= 2 and hq.distance_meshes.visible != distance):
                _fail("Unexpected automatic LOD at " + names[shot])
                return
            var file: String = names[shot] + ("-night.png" if dark else "-day.png")
            var image := render_view.get_texture().get_image()
            if image.get_size() != RESOLUTION or image.save_png(directory.path_join(file)) != OK:
                _fail("Unable to save native frame " + file)
                return
            print("LANDMARK_CAPTURE ", file, " ", image.get_size())
    if not await _verify_hysteresis(hub) or not await _verify_hysteresis(hq):
        return
    print("LANDMARK_RENDERER ", RenderingServer.get_current_rendering_method(), "/",
        RenderingServer.get_current_rendering_driver_name(), " ", RenderingServer.get_video_adapter_name())
    _lighting(false)
    _look(3)
    for detail: LOD.Detail in [LOD.Detail.CLOSE, LOD.Detail.DISTANCE]:
        hub.set_review_detail(detail)
        hq.set_review_detail(detail)
        await _draw_frames(16)
        var start := Time.get_ticks_usec()
        await _draw_frames(40)
        var frame_ms := (Time.get_ticks_usec() - start) / 40000.0
        var draws := render_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        var primitives := render_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        print("LANDMARK_PERF ", LOD.Detail.keys()[detail], " samples=40 mean_ms=", snappedf(frame_ms, 0.01),
            " fps=", snappedf(1000.0 / frame_ms, 0.1), " visible_draws=", draws, " visible_primitives=", primitives,
            " renderer_mib=", snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1))
    get_tree().quit()


func _verify_hysteresis(landmark: LOD) -> bool:
    var center := landmark.to_global(Vector3.UP * landmark.center_height)
    var distance := landmark.switch_distance
    var margin := landmark.hysteresis
    for step: Array in [[distance + margin + 1.0, true], [distance, true],
            [distance - margin - 1.0, false], [distance, false]]:
        camera.look_at_from_position(center + Vector3.BACK * step[0], center)
        await _draw_frames(4)
        if landmark.distance_meshes.visible != step[1]:
            _fail("Hysteresis failed for %s at %s m" % [landmark.name, step[0]])
            return false
    print("LANDMARK_HYSTERESIS_OK ", landmark.name, " near<", distance - margin, " far>", distance + margin)
    return true
