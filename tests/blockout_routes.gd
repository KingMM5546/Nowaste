extends SceneTree
## Engine-backed regression test for the three required clear routes.
## godot --headless --path . --script res://tests/blockout_routes.gd

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
    if scene == null:
        _fail("Cannot load main.tscn")
        return
    var main: Node3D = scene.instantiate() as Node3D
    if main == null:
        _fail("Main scene is not a Node3D")
        return
    root.add_child(main)
    await physics_frame
    await physics_frame

    var stage: Node3D = main.get_node_or_null("FirstStreet") as Node3D
    if stage == null:
        _fail("FirstStreet node missing")
        return
    var player: CharacterBody3D = stage.get_node_or_null("Player") as CharacterBody3D
    if player == null:
        _fail("Player body missing")
        return
    var physics: PhysicsDirectSpaceState3D = stage.get_world_3d().direct_space_state

    var routes: Array[Dictionary] = [
        {"label": "west_sidewalk", "a": Vector3(-6.2, 1.25, 32.0), "b": Vector3(-6.2, 1.25, -39.0)},
        {"label": "east_sidewalk", "a": Vector3(6.2, 1.25, 39.0), "b": Vector3(6.2, 1.25, -39.0)},
        {"label": "central_crossing", "a": Vector3(-6.2, 1.25, 0.0), "b": Vector3(6.2, 1.25, 0.0)},
        {"label": "approach_recycler", "a": Vector3(-6.2, 1.25, -16.0), "b": Vector3(-6.2, 1.25, -30.0)}
    ]
    for route in routes:
        var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(route["a"], route["b"])
        query.exclude = [player.get_rid()]
        var hit: Dictionary = physics.intersect_ray(query)
        if not hit.is_empty():
            _fail("Blocked route " + str(route["label"]) + " by " + str(hit["collider"]))
            return

    var terrain: Array[Vector3] = [
        Vector3(-6.2, 1.5, 20.0), Vector3(6.2, 1.5, -20.0), Vector3(0.0, 1.5, 0.0)
    ]
    for point in terrain:
        var ground_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point, point + Vector3(0.0, -3.0, 0.0))
        ground_query.exclude = [player.get_rid()]
        if physics.intersect_ray(ground_query).is_empty():
            _fail("Missing ground collision below " + str(point))
            return

    for body_path in ["Recycler/IntakeCabinet", "Furniture/WestTree_1", "Furniture/EastBench_1", "Architecture/WestFactory_1", "Furniture/WestLamp_1"]:
        var body: StaticBody3D = stage.get_node_or_null(body_path) as StaticBody3D
        if body == null or body.get_node_or_null("Collider") == null:
            _fail("Missing solid collider: " + body_path)
            return

    var energy_before: float = (stage.get_node("Atmosphere/Sun") as DirectionalLight3D).light_energy
    stage.call("toggle_review_lighting")
    if not bool(stage.get("night_mode")):
        _fail("Night lighting toggle did not switch")
        return
    if is_equal_approx(energy_before, (stage.get_node("Atmosphere/Sun") as DirectionalLight3D).light_energy):
        _fail("Night lighting unchanged")
        return

    print("NOWASTE_BLOCKOUT_OK: routes clear; ground and furniture collidable; lighting toggles")
    main.queue_free()
    quit(0)

func _fail(reason: String) -> void:
    push_error("NOWASTE_BLOCKOUT_FAIL: " + reason)
    quit(1)
