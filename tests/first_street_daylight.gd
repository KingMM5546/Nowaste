extends SceneTree
## Phase isolation and 2.04 m of usable width along both sidewalk routes.

const MAIN := preload("res://scenes/main.tscn")
const HALF_WIDTH := 1.02
const PLAYER_RADIUS := 0.32

var failures := PackedStringArray()

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var main := MAIN.instantiate()
    root.add_child(main)
    var street := main.get_node("FirstStreet") as Node3D
    var dressing := street.get_node("DaylightDressing") as Node3D
    var sky := street.get_node("Atmosphere/WorldEnvironment") as WorldEnvironment
    var sun := street.get_node("Atmosphere/Sun") as DirectionalLight3D
    var player := street.get_node("Player") as CharacterBody3D
    var walkway := street.get_node("Ground/WestSidewalk/Mesh") as MeshInstance3D
    var day_environment := sky.environment
    var day_material := walkway.material_override
    var day_rotation := sun.rotation
    _expect(dressing.is_visible_in_tree() and day_material is ShaderMaterial, "day materials and civic details present")
    _expect(dressing.find_children("*", "CollisionObject3D", true, false).is_empty(),
            "dressing is attached facade trim or flush surfacing and introduces no body")

    await physics_frame
    _sweep_sidewalks(street.get_world_3d().direct_space_state, player.get_rid(), "day")
    _inspect_new_solids(street.get_world_3d().direct_space_state, player.get_rid(), "day")
    street.call("toggle_review_lighting")
    _expect(not dressing.is_visible_in_tree() and walkway.material_override is ShaderMaterial and walkway.material_override != day_material,
            "dedicated night finish replaces the day material")
    _expect(sky.environment != day_environment and sky.environment.background_mode == Environment.BG_SKY,
            "night uses its own cloud environment")
    _expect(is_equal_approx(sky.environment.fog_density, 0.0076) and not sun.shadow_enabled,
            "gentle night fog and no directional shadows")
    _expect(sun.rotation.is_equal_approx(Vector3(-0.68, -0.82, -0.06)), "approved blue fill direction")

    await physics_frame
    _sweep_sidewalks(street.get_world_3d().direct_space_state, player.get_rid(), "night")
    _inspect_new_solids(street.get_world_3d().direct_space_state, player.get_rid(), "night")
    street.call("toggle_review_lighting")
    _expect(dressing.is_visible_in_tree() and walkway.material_override == day_material
            and sky.environment == day_environment and sun.rotation.is_equal_approx(day_rotation),
            "return to day restores dressing, material, sky and sun direction")

    for message in failures:
        printerr("DAYLIGHT_ART_FAIL: ", message)
    if failures.is_empty():
        print("DAYLIGHT_ART_OK: 2.04 m swept sidewalk width per side in both phases; lighting and new solid contacts passed")
    quit(0 if failures.is_empty() else 1)

func _sweep_sidewalks(space: PhysicsDirectSpaceState3D, player_rid: RID, phase: String) -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = PLAYER_RADIUS
    capsule.height = 1.76
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.exclude = [player_rid]
    # Space the three sweeps so the capsule volumes overlap across the lane.
    # The endpoints are outside the repaired fences' collision sweep.
    var center_offset := (HALF_WIDTH - PLAYER_RADIUS) * 0.5
    for center in [-6.13, 6.13]:
        for offset in [-2.0, -1.0, 0.0, 1.0, 2.0]:
            var x: float = center + offset * center_offset
            query.transform = Transform3D(Basis.IDENTITY, Vector3(x, 0.94, 39.0))
            query.motion = Vector3.ZERO
            _expect(space.intersect_shape(query).is_empty(), "%s: starting capsule at x=%.2f" % [phase, x])
            query.motion = Vector3(0.0, 0.0, -78.0)
            var fractions := space.cast_motion(query)
            _expect(fractions.size() == 2 and is_equal_approx(fractions[0], 1.0),
                    "%s: clear sidewalk sweep at x=%.2f, got %s" % [phase, x, fractions])

func _inspect_new_solids(space: PhysicsDirectSpaceState3D, player_rid: RID, phase: String) -> void:
    var probes := {
        "MaterialsStockCollision": [Vector3(-7.9, 0.57, -34.9), Vector3(-10.2, 0.57, -34.9)],
        "WorkshopStockCollision": [Vector3(-18.6, 1.20, 25.36), Vector3(-20.7, 1.20, 25.36)],
        "LoadingCanopyCollision": [Vector3(-8.7, 2.61, -30.55), Vector3(-8.7, 3.81, -30.55)],
    }
    for name: String in probes:
        var points: Array = probes[name]
        var ray := PhysicsRayQueryParameters3D.create(points[0], points[1], 0xFFFFFFFF, [player_rid])
        var hit := space.intersect_ray(ray)
        var body := hit.get("collider") as StaticBody3D
        _expect(body != null and body.name == name, "%s: %s is physically supported and blocks contact" % [phase, name])


func _expect(condition: bool, message: String) -> void:
    if not condition:
        failures.push_back(message)
