extends Node3D
## Run this scene with -- --verify for headless asset checks, or -- --capture-dir PATH
## on a graphical runner for the six 1080p frames and paired performance measurements.

const FacadeDetail = preload("res://scenes/props/first_street/facade_detail.gd")
const RESOLUTION := Vector2i(1920, 1080)
const WARMUP_FRAMES := 16
const SAMPLE_FRAMES := 36

@onready var bay: Node3D = $Bay
@onready var facades: Array[FacadeDetail] = [$Bay/SecondShift, $Bay/NoTrashIntake]

var render_view: SubViewport
var camera: Camera3D
var sky: ProceduralSkyMaterial
var environment: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var practicals: Array[OmniLight3D] = []


func _ready() -> void:
    var args := OS.get_cmdline_user_args()
    var index := args.find("--capture-dir")
    if index >= 0 and (index + 1 >= args.size() or DisplayServer.get_name() == "headless"):
        _fail("Capture requires a directory and a graphical renderer.")
        return
    var review_only := args.has("--verify")
    if not review_only:
        _setup_render_view()
    await get_tree().physics_frame
    await get_tree().physics_frame
    if not _verify_assets():
        return
    if review_only:
        get_tree().quit()
    elif index >= 0:
        await _record(args[index + 1])


func _fail(reason: String) -> void:
    printerr("DETAIL_PACK_FAIL ", reason)
    get_tree().quit(1)


func _mesh_snapshot(group: Node3D, facade: Node3D) -> Dictionary:
    var bounds := AABB()
    var initialized := false
    var triangles := 0
    var material_names := PackedStringArray()
    var surfaces := 0
    var textured := 0
    var lit := 0
    var meshes := group.find_children("*", "MeshInstance3D", true, false)
    for node in meshes:
        var instance := node as MeshInstance3D
        var local_transform := facade.global_transform.affine_inverse() * instance.global_transform
        var mesh_bounds: AABB = local_transform * instance.get_aabb()
        bounds = bounds.merge(mesh_bounds) if initialized else mesh_bounds
        initialized = true
        triangles += int(instance.mesh.get_faces().size() / 3.0)
        for surface in range(instance.mesh.get_surface_count()):
            surfaces += 1
            var material := instance.get_active_material(surface) as StandardMaterial3D
            if material == null:
                continue
            material_names.append(material.resource_name)
            if material.albedo_texture != null:
                textured += 1
            if material.emission_enabled:
                lit += 1
    return {
        "bounds": bounds, "triangles": triangles, "surfaces": surfaces,
        "textured": textured, "emissive": lit, "materials": material_names, "meshes": meshes.size(),
    }


func _verify_assets() -> bool:
    for i in range(facades.size()):
        var facade := facades[i]
        var close := _mesh_snapshot(facade.get_node("Close"), facade)
        var distance := _mesh_snapshot(facade.get_node("Distance"), facade)
        var expected := Vector3(7.68, 5.05, 1.134) if i == 0 else Vector3(8.24, 5.44, 0.984)
        var bounds: AABB = close.bounds
        var proxy: AABB = distance.bounds
        if (bounds.size - expected).length() > 0.12 or absf(bounds.position.y) > 0.002:
            _fail("Unexpected scale or origin of %s %s" % [facade.name, bounds])
            return false
        if (bounds.position - proxy.position).length() > 0.08 or (bounds.end - proxy.end).length() > 0.08:
            _fail("LOD envelope changed for %s %s / %s" % [facade.name, bounds, proxy])
            return false
        for variant: Dictionary in [close, distance]:
            if variant.materials.size() != variant.surfaces or variant.textured == 0 or variant.emissive == 0:
                _fail("Missing PBR materials, weathering or emissive data for " + str(facade.name))
                return false
        if distance.triangles <= 0 or distance.triangles >= close.triangles:
            _fail("Distance geometry does not simplify " + str(facade.name))
            return false
        var origin := facade.global_position + Vector3(0, 1.5, 0)
        var query := PhysicsRayQueryParameters3D.create(origin + Vector3(0,0,2), origin - Vector3(0,0,2))
        var hit := facade.get_world_3d().direct_space_state.intersect_ray(query)
        if hit.get("collider") != facade.get_node("Wall"):
            _fail("Facade wall collision missing for " + str(facade.name))
            return false
        print("DETAIL_PACK_ASSET ", JSON.stringify({
            "asset": facade.name, "front": "+Z", "width_height_depth": str(bounds.size),
            "min_xyz": str(bounds.position), "max_xyz": str(bounds.end),
            "close": close, "distance": distance, "collider_front_hit": str(hit.position),
        }))
    return true


func _setup_render_view() -> void:
    var presentation := SubViewportContainer.new()
    add_child(presentation)
    presentation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    render_view = SubViewport.new()
    render_view.size = RESOLUTION
    render_view.own_world_3d = true
    render_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    render_view.msaa_3d = Viewport.MSAA_2X
    presentation.add_child(render_view)
    bay.reparent(render_view)
    # Present the review render at the window size while retaining genuine 1080p readback.
    var screen := get_viewport().get_visible_rect().size
    presentation.scale = screen / Vector2(RESOLUTION)
    camera = Camera3D.new()
    camera.fov = 45.0
    camera.near = 0.08
    camera.far = 115.0
    bay.add_child(camera)
    camera.make_current()

    environment = Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.tonemap_mode = Environment.TONE_MAPPER_ACES
    sky = ProceduralSkyMaterial.new()
    sky.sun_angle_max = 0
    environment.sky = Sky.new()
    environment.sky.sky_material = sky
    var world := WorldEnvironment.new()
    world.environment = environment
    bay.add_child(world)
    sun = DirectionalLight3D.new()
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 45
    sun.light_angular_distance = 0.5
    bay.add_child(sun)
    fill = DirectionalLight3D.new()
    bay.add_child(fill)
    for point: Vector3 in [Vector3(-5.12, 2.83, 1.08), Vector3(-2.10, 2.74, 1.02),
            Vector3(2.60, 3.63, 1.18), Vector3(6.87, 2.56, 1.02)]:
        var lamp := OmniLight3D.new()
        lamp.position = point
        lamp.light_color = Color("#ffbb7f")
        lamp.omni_range = 7.20
        lamp.omni_attenuation = 1.40
        bay.add_child(lamp)
        practicals.append(lamp)

    _stage_box(Vector3(0,-.168,0),Vector3(84,.32,74),"#424d54")
    _stage_box(Vector3(0,-.065,.48),Vector3(18.80,.13,4.55),"#718181")
    for x: float in [-8.0,-6.0,-4.0,-2.0,0.0,2.0,4.0,6.0,8.0]:
        _stage_box(Vector3(x,.001,1.566),Vector3(.015,.002,2.37),"#4c585b")
    _stage_box(Vector3(0,-.053,2.80),Vector3(18.84,.111,.15),"#9f9580")
    _stage_box(Vector3(0,-.002,4.56),Vector3(18.40,.005,.045),"#70664e")
    _day()
    _look(Vector3(1.5,1.68,15.5),Vector3(0,2.52,0),46)


func _stage_box(center: Vector3, size: Vector3, color: String) -> void:
    var box := BoxMesh.new()
    box.size = size
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(color)
    mat.roughness = 0.94
    box.material = mat
    var instance := MeshInstance3D.new()
    instance.mesh = box
    instance.position = center
    bay.add_child(instance)


func _day() -> void:
    sky.sky_top_color = Color("#455e72")
    sky.sky_horizon_color = Color("#97a6a8")
    sky.ground_horizon_color = Color("#97a6a8")
    sky.ground_bottom_color = Color("#4a5457")
    environment.ambient_light_color = Color("#cad8dc")
    environment.ambient_light_energy = 0.67
    environment.glow_enabled = false
    sun.rotation_degrees = Vector3(-32, -29, 0)
    sun.light_color = Color("#ffe0b7")
    sun.light_energy = 1.53
    fill.rotation_degrees = Vector3(-44, 58, 0)
    fill.light_color = Color("#abd7ea")
    fill.light_energy = 0.43
    for lamp in practicals:
        lamp.light_energy = 0.0


func _night() -> void:
    sky.sky_top_color = Color("#121e32")
    sky.sky_horizon_color = Color("#435668")
    sky.ground_horizon_color = Color("#435668")
    sky.ground_bottom_color = Color("#202c33")
    environment.ambient_light_color = Color("#6d8ca8")
    environment.ambient_light_energy = .48
    environment.glow_enabled = true
    environment.glow_intensity = .17
    sun.rotation_degrees = Vector3(-40, 41, 0)
    sun.light_color = Color("#94bafb")
    sun.light_energy = .56
    fill.rotation_degrees = Vector3(-30, -62, 0)
    fill.light_color = Color("#8ca9d6")
    fill.light_energy = .31
    for lamp in practicals:
        lamp.light_energy = 4.0


func _look(from: Vector3, at: Vector3, fov: float) -> void:
    camera.position = from
    camera.look_at(at)
    camera.fov = fov


func _render_frames(count: int) -> void:
    for _frame in range(count):
        await RenderingServer.frame_post_draw


func _record(out: String) -> void:
    if DirAccess.make_dir_recursive_absolute(out) != OK:
        _fail("Could not create the capture directory.")
        return
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    var shots := [
        ["second-shift-close-day", Vector3(-5.82,1.68,8.18),Vector3(-4.34,2.54,.10),45.0,false,false],
        ["intake-annex-close-day", Vector3(5.97,1.68,8.67),Vector3(4.15,2.69,0),45.0,false,false],
        ["facades-distant-day", Vector3(-1.43,1.68,24.60),Vector3(0,2.68,0),38.0,false,true],
        ["second-shift-close-night", Vector3(-5.82,1.68,8.18),Vector3(-4.34,2.54,.10),45.0,true,false],
        ["intake-annex-close-night", Vector3(5.97,1.68,8.67),Vector3(4.15,2.69,0),45.0,true,false],
        ["facades-distant-night", Vector3(-1.43,1.68,24.60),Vector3(0,2.68,0),38.0,true,true],
    ]
    for shot: Array in shots:
        if shot[4]:
            _night()
        else:
            _day()
        _look(shot[1], shot[2], shot[3])
        await _render_frames(WARMUP_FRAMES)
        for facade in facades:
            if facade.distance_meshes.visible != shot[5] or facade.close_meshes.visible == shot[5]:
                _fail("Automatic LOD selection did not match shot " + shot[0])
                return
        var frame := render_view.get_texture().get_image()
        if frame == null or frame.get_size() != RESOLUTION or frame.save_png(out.path_join(shot[0] + ".png")) != OK:
            _fail("Unable to save native viewport capture " + shot[0])
            return
        print("DETAIL_PACK_CAPTURE ", shot[0], " ", str(frame.get_size()), " distance_lod=", shot[5])

    _day()
    _look(Vector3(-4.35,1.68,16.8),Vector3(-4.35,2.52,.15),42.0)
    await _render_frames(4)
    if not facades[0].distance_meshes.visible:
        _fail("Distance LOD should hold above the 16 m enter-near threshold after the distant view.")
        return
    _look(Vector3(-4.35,1.68,15.0),Vector3(-4.35,2.52,.15),42.0)
    await _render_frames(4)
    if not facades[0].close_meshes.visible:
        _fail("Close LOD did not return inside the 16 m threshold.")
        return
    _look(Vector3(-4.35,1.68,17.2),Vector3(-4.35,2.52,.15),42.0)
    await _render_frames(4)
    if not facades[0].close_meshes.visible:
        _fail("Close LOD should hold below the 18 m enter-distance threshold.")
        return
    _look(Vector3(-4.35,1.68,18.9),Vector3(-4.35,2.52,.15),42.0)
    await _render_frames(4)
    if not facades[0].distance_meshes.visible:
        _fail("Distance LOD did not return beyond the 18 m threshold.")
        return
    print("DETAIL_PACK_HYSTERESIS_OK near<16m far>18m")

    _look(Vector3(-1.43,1.68,24.60),Vector3(0,2.68,0),38.0)
    for preset: Array in [["Ultra",1.00,0.25,Viewport.MSAA_4X,8192],
            ["High",1.00,1.00,Viewport.MSAA_2X,4096],
            ["Balanced",0.85,2.00,Viewport.MSAA_DISABLED,2048],
            ["Performance",0.67,4.00,Viewport.MSAA_DISABLED,1024]]:
        render_view.scaling_3d_scale = preset[1]
        render_view.mesh_lod_threshold = preset[2]
        render_view.msaa_3d = preset[3]
        RenderingServer.directional_shadow_atlas_set_size(preset[4], true)
        var full := await _sample(preset[0], FacadeDetail.Detail.CLOSE)
        var lod := await _sample(preset[0], FacadeDetail.Detail.DISTANCE)
        if (full <= 0 or lod <= 0 or lod >= full) and preset[0] == "High":
            _fail("High preset should show fewer actual rendered primitives with distance LOD.")
            return
    print("DETAIL_PACK_RENDERER ", RenderingServer.get_current_rendering_method(), "/",
            RenderingServer.get_current_rendering_driver_name(), " ", RenderingServer.get_video_adapter_name())
    get_tree().quit()


func _sample(preset: String, detail: FacadeDetail.Detail) -> int:
    for facade in facades:
        facade.set_review_detail(detail)
    await _render_frames(WARMUP_FRAMES)
    var times := PackedFloat64Array()
    var total_draws := 0
    var total_primitives := 0
    for _i in range(SAMPLE_FRAMES):
        var start := Time.get_ticks_usec()
        await RenderingServer.frame_post_draw
        times.append((Time.get_ticks_usec() - start) / 1000.0)
        total_draws += render_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        total_primitives += render_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
    var average := 0.0
    for time_ms in times:
        average += time_ms / SAMPLE_FRAMES
    times.sort()
    var primitives := roundi(float(total_primitives) / SAMPLE_FRAMES)
    print("DETAIL_PACK_MEASURE ", JSON.stringify({
        "preset": preset, "distance_variant": detail == FacadeDetail.Detail.DISTANCE,
        "samples": SAMPLE_FRAMES, "mean_frame_ms": snappedf(average,.01),
        "p95_frame_ms": snappedf(times[ceili(SAMPLE_FRAMES*.95)-1],.01),
        "mean_fps": snappedf(1000.0/average,.1),
        "visible_draws": roundi(float(total_draws)/SAMPLE_FRAMES), "visible_primitives": primitives,
        "renderer_memory_mib": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.0,.1),
    }))
    return primitives
