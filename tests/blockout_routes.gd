extends SceneTree
## Engine-backed checks for the walkable routes, perimeter and lighting.
## godot --headless --path . --script res://tests/blockout_routes.gd

const PERIMETER_HOLD_TICKS: int = 300
const SETTLE_TICKS: int = 12
const Locomotion := preload("res://tests/prototype_locomotion.gd")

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

    var recycler_failure := _check_recycler(stage, player, physics)
    if not recycler_failure.is_empty():
        _fail(recycler_failure)
        return

    var curb_failure: String = await _verify_recycler_round_trip(player)
    if not curb_failure.is_empty():
        _fail(curb_failure)
        return

    var locomotion_failures := await Locomotion.new().run(self, stage, player)
    if not locomotion_failures.is_empty():
        _fail("Locomotion checks failed: " + ", ".join(locomotion_failures))
        return

    var energy_before: float = (stage.get_node("Atmosphere/Sun") as DirectionalLight3D).light_energy
    stage.call("toggle_review_lighting")
    if not bool(stage.get("night_mode")):
        _fail("Night lighting toggle did not switch")
        return
    if is_equal_approx(energy_before, (stage.get_node("Atmosphere/Sun") as DirectionalLight3D).light_energy):
        _fail("Night lighting unchanged")
        return

    curb_failure = await _verify_recycler_round_trip(player)
    if not curb_failure.is_empty():
        _fail("Night route: " + curb_failure)
        return

    var perimeter_failures: PackedStringArray = await _verify_perimeter(player)
    if not perimeter_failures.is_empty():
        _fail("Perimeter movement checks failed: " + ", ".join(perimeter_failures))
        return

    print("NOWASTE_BLOCKOUT_OK: routes clear; ground and furniture collidable; lighting toggles; three escape routes contained")
    main.queue_free()
    quit(0)

func _check_recycler(stage: Node3D, player: CharacterBody3D, physics: PhysicsDirectSpaceState3D) -> String:
    var cabinet := stage.get_node("Recycler/IntakeCabinet") as StaticBody3D
    var collider := cabinet.get_node("Collider") as CollisionShape3D
    var shape := collider.shape as BoxShape3D
    var original_center := Vector3(-8.35, 1.35, -29.0)
    var original_size := Vector3(1.35, 2.7, 2.45)
    if (shape == null or collider.disabled or not shape.size.is_equal_approx(original_size)
            or not collider.global_position.is_equal_approx(original_center)
            or not collider.global_basis.is_equal_approx(Basis.IDENTITY)):
        return "Recycler changed the street cabinet collision envelope"

    var model := stage.get_node_or_null("Recycler/Reclaim01Terminal/Model") as Node3D
    var prop_collider := stage.get_node_or_null("Recycler/Reclaim01Terminal/Chassis/Collider") as CollisionShape3D
    var intake := stage.get_node_or_null("Recycler/Reclaim01Terminal/IntakeThreshold") as Marker3D
    if model == null or intake == null or prop_collider == null or not prop_collider.disabled:
        return "Street recycler requires the art instance and only the existing cabinet collider"
    var front_x: float = original_center.x + original_size.x * 0.5
    if (-intake.global_basis.z).dot(Vector3.RIGHT) < 0.99 or absf(intake.global_position.x - front_x) > 0.05:
        return "Recycler intake no longer faces the west sidewalk from the cabinet front"

    var envelope := AABB(original_center - original_size * 0.5, original_size).grow(0.01)
    var mesh_count: int = 0
    for child in model.find_children("*", "MeshInstance3D", true, false):
        var mesh := child as MeshInstance3D
        if mesh.mesh == null or not mesh.is_visible_in_tree():
            continue
        mesh_count += 1
        if not envelope.encloses(mesh.global_transform * mesh.get_aabb()):
            return "Recycler mesh exceeds the walking-safe cabinet envelope: " + String(mesh.name)
    if mesh_count == 0:
        return "Recycler art has no visible meshes"

    var ray := PhysicsRayQueryParameters3D.create(Vector3(-6.2, 1.25, -29.0), Vector3(-8.35, 1.25, -29.0))
    ray.exclude = [player.get_rid()]
    var hit := physics.intersect_ray(ray)
    if hit.is_empty() or hit["collider"] != cabinet:
        return "Recycler front approach no longer makes first contact with the street cabinet"

    print("NOWASTE_RECLAIM_OK: ", mesh_count, " visible meshes fit the street envelope; intake faces +X; approach hits at ", hit["position"])
    return ""

func _verify_recycler_round_trip(player: CharacterBody3D) -> String:
    var start := Vector3(-6.2, 0.03, -31.6)
    player.global_position = start
    player.rotation.y = 0.0
    player.velocity = Vector3.ZERO
    for tick in range(SETTLE_TICKS):
        await physics_frame

    # Walk down from the sidewalk at the north end. Return across the
    # same curb south of the cabinet, then cross that grade in reverse.
    var legs: Array[Dictionary] = [
        {"label": "north entry", "target": Vector3(-9.40, -0.12, -31.6), "key": KEY_A, "direction": Vector3.LEFT},
        {"label": "behind cabinet", "target": Vector3(-9.40, -0.095, -24.4), "key": KEY_S, "direction": Vector3.BACK},
        {"label": "south curb return", "target": Vector3(-6.2, -0.02, -24.4), "key": KEY_D, "direction": Vector3.RIGHT},
        {"label": "reverse down curb", "target": Vector3(-9.40, -0.08, -24.4), "key": KEY_A, "direction": Vector3.LEFT},
        {"label": "repeat curb return", "target": Vector3(-6.2, -0.02, -24.4), "key": KEY_D, "direction": Vector3.RIGHT},
        {"label": "sidewalk loop closed", "target": Vector3(-6.2, -0.02, -31.6), "key": KEY_W, "direction": Vector3.FORWARD},
    ]
    for leg in legs:
        var movement_key: Key = leg["key"]
        var target: Vector3 = leg["target"]
        var direction: Vector3 = leg["direction"]
        var lowest_y := player.global_position.y
        var wall_names := {}
        _send_key(movement_key, true)
        for tick in range(150):
            await physics_frame
            lowest_y = minf(lowest_y, player.global_position.y)
            for index in range(player.get_slide_collision_count()):
                var contact := player.get_slide_collision(index)
                var wall := contact.get_collider() as StaticBody3D
                if wall != null and contact.get_normal().dot(-direction) > 0.20:
                    wall_names[wall.name] = true
            if (target - player.global_position).dot(direction) <= 0.015:
                break
        _send_key(movement_key, false)
        for tick in range(SETTLE_TICKS):
            await physics_frame

        var stop := player.global_position
        var on_target := Vector2(stop.x, stop.z).distance_to(Vector2(target.x, target.z)) <= 0.17
        var passed := on_target and absf(stop.y - target.y) <= 0.05 and lowest_y >= -0.14 and player.is_on_floor()
        print("NOWASTE_CURB %s: %s stop=%s lowest_y=%.3f grounded=%s wall_contacts=%s" % [
            leg["label"], "PASS" if passed else "FAIL", stop, lowest_y, player.is_on_floor(), wall_names.keys()
        ])
        if not passed:
            return "Recycler round trip stalled or left the walking route at " + leg["label"]
    print("NOWASTE_CURB_OK: closed the recycler loop and crossed the curb in both directions using WASD")
    return ""

func _verify_perimeter(player: CharacterBody3D) -> PackedStringArray:
    # Start on the same walking lines as issue #13. Keep the production
    # controller and capsule active and hold the corresponding movement key.
    var probes: Array[Dictionary] = [
        {"label": "north sidewalk", "start": Vector3(-6.2, 0.03, -39.0),
            "direction": Vector3.FORWARD, "key": KEY_W, "advance": Vector2(3.5, 4.8)},
        {"label": "south sidewalk", "start": Vector3(6.2, 0.03, 39.5),
            "direction": Vector3.BACK, "key": KEY_S, "advance": Vector2(3.0, 4.3)},
        {"label": "east service alley", "start": Vector3(6.2, 0.03, 13.5),
            "direction": Vector3.RIGHT, "key": KEY_D, "advance": Vector2(14.0, 16.0)}
    ]
    var failures := PackedStringArray()
    for probe in probes:
        var start: Vector3 = probe["start"]
        var direction: Vector3 = probe["direction"]
        var advance_range: Vector2 = probe["advance"]
        var movement_key: Key = probe["key"]
        player.global_position = start
        player.rotation.y = 0.0
        player.velocity = Vector3.ZERO
        for tick in range(SETTLE_TICKS):
            await physics_frame

        var lowest_y: float = player.global_position.y
        var wall_name := ""
        _send_key(movement_key, true)
        for tick in range(PERIMETER_HOLD_TICKS):
            await physics_frame
            lowest_y = minf(lowest_y, player.global_position.y)
            for index in range(player.get_slide_collision_count()):
                var collision := player.get_slide_collision(index)
                var wall := collision.get_collider() as StaticBody3D
                if wall != null and collision.get_normal().dot(-direction) > 0.8:
                    wall_name = String(wall.name)
        _send_key(movement_key, false)
        for tick in range(SETTLE_TICKS):
            await physics_frame

        var advance: float = (player.global_position - start).dot(direction)
        var contained: bool = (
            not wall_name.is_empty()
            and advance >= advance_range.x and advance <= advance_range.y
            and lowest_y >= -0.25 and player.is_on_floor()
        )
        print("NOWASTE_PERIMETER %s: %s stop=%s advance=%.2f lowest_y=%.2f grounded=%s contact=%s" % [
            probe["label"], "PASS" if contained else "FAIL", player.global_position,
            advance, lowest_y, player.is_on_floor(), wall_name if not wall_name.is_empty() else "none"
        ])
        if not contained:
            failures.append(probe["label"])
    return failures

func _send_key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func _fail(reason: String) -> void:
    push_error("NOWASTE_BLOCKOUT_FAIL: " + reason)
    quit(1)
