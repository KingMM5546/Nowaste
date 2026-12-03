extends SceneTree
## Verify the standalone terminal and capture four unedited frames with Godot.
## godot --path . --script res://tools/godot/reclaim_01_review.gd -- --capture-dir ABSOLUTE_PATH
## Use --headless and omit --capture-dir to run the import and collider checks only.

const TERMINAL = preload("res://scenes/props/reclaim_01_terminal.tscn")
const TRIANGLE_BUDGET = 12000
const FRAME_SIZE = Vector2i(1920, 1080)

var viewport: SubViewport
var bay: Node3D
var terminal: Node3D
var environment: Environment
var key: DirectionalLight3D
var fill: DirectionalLight3D
var task_light: OmniLight3D
var camera: Camera3D


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var capture_arg := args.find("--capture-dir")
    var output := ""
    if capture_arg >= 0:
        if capture_arg + 1 >= args.size() or DisplayServer.get_name() == "headless":
            _fail("Pass a capture path and use a graphical Godot renderer.")
            return
        output = args[capture_arg + 1]
        if DirAccess.make_dir_recursive_absolute(output) != OK:
            _fail("Cannot create the capture directory.")
            return

    viewport = SubViewport.new()
    viewport.size = FRAME_SIZE
    viewport.own_world_3d = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    bay = Node3D.new()
    viewport.add_child(bay)
    terminal = TERMINAL.instantiate()
    bay.add_child(terminal)

    await physics_frame
    await physics_frame
    if not _verify():
        return
    if output.is_empty():
        quit()
        return

    _light_bay()
    _stage_bay()
    _day()
    var views := [
        ["front-2m", Vector3(0.52, 1.68, 0.925 + sqrt(4.0 - 0.52 * 0.52)), Vector3(0, 1.27, 0), 69.0],
        ["front-6m", Vector3(1.56, 1.68, 0.925 + sqrt(36.0 - 1.56 * 1.56)), Vector3(0, 1.25, 0), 55.0],
        ["night", Vector3(-0.91, 1.68, 0.925 + sqrt(5.76 - 0.91 * 0.91)), Vector3(0, 1.27, 0), 64.0],
        ["rear", Vector3(1.62, 1.68, -0.925 - sqrt(7.84 - 1.62 * 1.62)), Vector3(0, 1.25, 0), 61.0],
    ]
    for view: Array in views:
        var name: String = view[0]
        if name == "night":
            _night()
        elif name == "rear":
            _day()
            key.rotation_degrees.y = 148
            fill.rotation_degrees.y = -75
        camera.position = view[1]
        camera.look_at(view[2])
        camera.fov = view[3]
        # Let the renderer finish lighting the new camera view before readback.
        for frame in range(16):
            await RenderingServer.frame_post_draw
        var path := output.path_join("reclaim-01-" + name + ".png")
        var image := viewport.get_texture().get_image()
        if image == null or image.get_size() != FRAME_SIZE or image.save_png(path) != OK:
            _fail("Could not save viewport frame " + path)
            return
        print("RECLAIM_CAPTURE ", name, " ", image.get_size(), " camera=", camera.position,
                " look_at=", view[2], " fov=", camera.fov, " fps_sample=", Engine.get_frames_per_second())
    print("RECLAIM_RENDERER ", RenderingServer.get_current_rendering_method(), "/",
            RenderingServer.get_current_rendering_driver_name(), " ", RenderingServer.get_video_adapter_name())
    quit()


func _fail(message: String) -> void:
    printerr("RECLAIM_REVIEW_FAIL ", message)
    quit(1)


func _verify() -> bool:
    var lower := Vector3(INF, INF, INF)
    var upper := -lower
    var triangles := 0
    var materials := {}
    var world_faces := {}
    var duplicate_faces := 0
    var degenerate_faces := 0
    var degenerate_meshes := {}
    var meshes := terminal.find_children("*", "MeshInstance3D", true, false)
    for node in meshes:
        var instance := node as MeshInstance3D
        for surface in range(instance.mesh.get_surface_count()):
            var material := instance.get_active_material(surface) as StandardMaterial3D
            if material == null:
                _fail("Missing imported PBR material on " + str(instance.name))
                return false
            materials[material.resource_name] = {
                "metallic": material.metallic,
                "roughness": material.roughness,
                "emission": material.emission_energy_multiplier if material.emission_enabled else 0.0,
            }
        var points := instance.mesh.get_faces()
        triangles += points.size() / 3
        for offset in range(0, points.size(), 3):
            var a := instance.to_global(points[offset])
            var b := instance.to_global(points[offset + 1])
            var c := instance.to_global(points[offset + 2])
            var face := PackedStringArray()
            for point: Vector3 in [a, b, c]:
                lower = lower.min(point)
                upper = upper.max(point)
                face.append("%.6f,%.6f,%.6f" % [point.x, point.y, point.z])
            face.sort()
            var fingerprint := "|".join(face)
            if world_faces.has(fingerprint):
                duplicate_faces += 1
            world_faces[fingerprint] = true
            if (b - a).cross(c - a).length_squared() <= 1e-18:
                degenerate_faces += 1
                degenerate_meshes[instance.name] = int(degenerate_meshes.get(instance.name, 0)) + 1

    var dimensions := upper - lower
    var threshold := terminal.get_node("IntakeThreshold") as Marker3D
    var front := -threshold.global_basis.z
    var sill := terminal.find_child("IntakeSill", true, false) as MeshInstance3D
    if sill == null or not is_equal_approx(sill.get_aabb().end.z, threshold.position.z):
        _fail("The front marker does not align with the imported intake sill.")
        return false
    var amber: Dictionary = materials.get("NW_Amber Signal", {})
    if triangles <= 0 or triangles > TRIANGLE_BUDGET or materials.size() != 10 or float(amber.get("emission", 0)) <= 1.0:
        _fail("Unexpected triangle count or material inventory.")
        return false
    if duplicate_faces > 0 or degenerate_faces > 0:
        _fail("Found %d duplicate and %d degenerate triangle faces. Meshes: %s" % [duplicate_faces, degenerate_faces, degenerate_meshes])
        return false
    if (dimensions - Vector3(2.55, 2.6, 1.85)).abs().length() > 0.03 or absf(lower.y) > 0.001:
        _fail("Unexpected dimensions or ground origin: " + str(dimensions) + " min " + str(lower))
        return false
    if (front - Vector3.BACK).length() > 0.001:
        _fail("Expected the intake marker to face Godot +Z.")
        return false

    var physics := terminal.get_world_3d().direct_space_state
    var approach := PhysicsRayQueryParameters3D.create(Vector3(0, 1.4, 2), Vector3(0, 1.4, 0))
    var clear := PhysicsRayQueryParameters3D.create(Vector3(1.4, 1.4, 2), Vector3(1.4, 1.4, -2))
    var impact := physics.intersect_ray(approach)
    if impact.get("collider") != terminal.get_node("Chassis") or not physics.intersect_ray(clear).is_empty():
        _fail("Chassis ray test failed.")
        return false
    print("RECLAIM_IMPORT_OK ", JSON.stringify({
        "bounds_order": "width, height, depth",
        "min": str(lower), "max": str(upper), "size": str(dimensions),
        "front": "+Z", "meshes": meshes.size(), "triangles": triangles,
        "duplicate_faces": duplicate_faces, "degenerate_faces": degenerate_faces,
        "materials": materials, "collider_front_ray_hit": str(impact["position"]),
        "collider_clear_ray_x_m": 1.4,
    }))
    return true


func _light_bay() -> void:
    environment = Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.tonemap_mode = Environment.TONE_MAPPER_ACES
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    bay.add_child(world_environment)
    key = DirectionalLight3D.new()
    key.shadow_enabled = true
    key.directional_shadow_max_distance = 13
    key.light_angular_distance = 0.7
    bay.add_child(key)
    fill = DirectionalLight3D.new()
    bay.add_child(fill)
    task_light = OmniLight3D.new()
    task_light.position = Vector3(0, 2.36, 1.55)
    task_light.light_color = Color("#ee994d")
    task_light.omni_range = 3.30
    task_light.omni_attenuation = 1.15
    task_light.shadow_enabled = true
    bay.add_child(task_light)
    camera = Camera3D.new()
    # Vertical FOV. Distances are measured from the near face, at player eye height.
    camera.near = 0.05
    camera.far = 90
    bay.add_child(camera)
    camera.make_current()


func _day() -> void:
    environment.background_color = Color("#536773")
    environment.ambient_light_color = Color("#b7cdda")
    environment.ambient_light_energy = 0.74
    environment.glow_enabled = false
    key.rotation_degrees = Vector3(-43, 28, 0)
    key.light_color = Color("#ffe0bc")
    key.light_energy = 1.43
    fill.rotation_degrees = Vector3(-33, -68, 0)
    fill.light_color = Color("#b3d9fa")
    fill.light_energy = 0.58
    task_light.light_energy = 0.0


func _night() -> void:
    environment.background_color = Color("#162837")
    environment.ambient_light_color = Color("#7396b0")
    environment.ambient_light_energy = 0.47
    environment.glow_enabled = true
    environment.glow_intensity = 0.16
    key.rotation_degrees = Vector3(-38, -55, 0)
    key.light_color = Color("#8bbaf3")
    key.light_energy = 0.49
    fill.rotation_degrees = Vector3(-23, 126, 0)
    fill.light_color = Color("#8bbaf3")
    fill.light_energy = 0.64
    task_light.light_energy = 2.1


func _stage_bay() -> void:
    _stage_box(Vector3(0, -0.155, 0), Vector3(38, 0.30, 38), "#4c5b64")
    _stage_box(Vector3(0, -0.033, 0), Vector3(3.84, 0.066, 3.35), "#637179")
    for side: float in [-1, 1]:
        _stage_box(Vector3(side * 1.77, 0.002, 0), Vector3(0.038, 0.004, 3.06), "#9b7648")
    for line: float in [-7.6, -3.8, 3.8, 7.6]:
        _stage_box(Vector3(line, -0.004, 0), Vector3(0.024, 0.004, 32), "#4c585e")
        _stage_box(Vector3(0, -0.0035, line), Vector3(32, 0.004, 0.024), "#4c585e")


func _stage_box(center: Vector3, size: Vector3, swatch: String) -> void:
    var box := BoxMesh.new()
    box.size = size
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(swatch)
    material.roughness = 0.93
    box.material = material
    var instance := MeshInstance3D.new()
    instance.mesh = box
    instance.position = center
    bay.add_child(instance)
