extends SceneTree
## Native collision and walking checks for the placed workshop and closed expansion.

const MAIN := preload("res://scenes/main.tscn")
const STATIONS := {
    "UpgradeBench": Vector2(-4.98, -2.61),
    "SkillsNotebook": Vector2(-0.89, -2.57),
    "ToolStorage": Vector2(4.87, -2.48),
    "RestArea": Vector2(3.95, 1.24),
}
const SPAWN := Vector3(-6.2, 0.03, 36.0)
const APPROACH := Vector3(-6.2, 0.0, 24.75)
const RECYCLER := Vector3(-6.2, 0.0, -29.0)

var street: Node3D
var hub: Node3D
var headquarters: Node3D
var player: CharacterBody3D
var failures := PackedStringArray()

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var main := MAIN.instantiate()
    root.add_child(main)
    street = main.get_node("FirstStreet")
    hub = street.get_node("Architecture/EliOperationsHub")
    headquarters = street.get_node("Architecture/CityEdge/NoTrashHeadquarters")
    player = street.get_node("Player")
    await physics_frame
    await physics_frame

    var entrance := hub.get_node("Markers/Entrance") as Marker3D
    _check(entrance.global_position.distance_to(Vector3(-11.13, 0.054, 24.75)) < 0.02, "crew entry alignment")
    _check(entrance.global_basis.z.dot(Vector3.RIGHT) > 0.99, "crew door faces the sidewalk")
    _check(headquarters.scale.is_equal_approx(Vector3.ONE) and hub.scale.is_equal_approx(Vector3.ONE), "unit scale for both landmark wrappers")
    var space := street.get_world_3d().direct_space_state
    _check_perimeter(space)
    _check_city_ground(space)
    _check_crown(space)
    for model in [headquarters, hub.get_node("Close"), hub.get_node("Distance")]:
        for node in model.find_children("*", "MeshInstance3D", true, false):
            var mesh := node as MeshInstance3D
            _check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, str(mesh.name) + " visible mesh shadow disabled")

    var proxy := hub.get_node("ShadowProxy") as Node3D
    var shadow_parts := proxy.find_children("*", "MeshInstance3D", true, false)
    _check(not shadow_parts.is_empty(), "workshop has an authored shadow proxy")
    for node in shadow_parts:
        var mesh := node as MeshInstance3D
        _check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
                str(mesh.name) + " proxy casts shadows only")

    var eye := player.get_node("Camera3D") as Camera3D
    player.set_physics_process(false)
    await _lod(eye, hub)
    await _lod(eye, headquarters)
    eye.position = Vector3(0.0, 1.68, 0.0)
    player.set_physics_process(true)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

    await _follow_street(false)
    street.call("toggle_review_lighting")
    await _follow_street(true)
    street.call("toggle_review_lighting")

    for failure in failures:
        printerr("CITY_ROUTE_FAIL ", failure)
    if failures.is_empty():
        print("CITY_ROUTE_OK: grounded hub routes and four stations in both phases; closed city perimeter; HQ ground, crown and collision; both native LOD transitions")
    quit(0 if failures.is_empty() else 1)

func _check_perimeter(space: PhysicsDirectSpaceState3D) -> void:
    # At standing height the old gate, sidewalk wings and yards form a continuous loop.
    for x in range(-21, 22):
        for sign_value in [-1.0, 1.0]:
            var collider := _hit(space, Vector3(x, 0.80, 40.0 * sign_value), Vector3(x, 0.80, 47.5 * sign_value))
            _check(not collider.is_empty(), "north/south boundary at x=%s dir=%s" % [x, sign_value])
    for z in range(-42, 43):
        for sign_value in [-1.0, 1.0]:
            var ray_start := Vector3(21.25 * sign_value, 0.80, z)
            var ray_end := Vector3(22.35 * sign_value, 0.80, z)
            var hit := _hit(space, ray_start, ray_end)
            _check(not hit.is_empty(), "yard boundary at z=%s dir=%s" % [z, sign_value])

func _check_city_ground(space: PhysicsDirectSpaceState3D) -> void:
    var portal := headquarters.get_node("Markers/Entrance") as Marker3D
    var from := portal.global_position + Vector3.UP + headquarters.global_basis.z * 1.1
    var into := headquarters.to_global(Vector3(0.0, 1.05, 6.2))
    var hit := _hit(space, from, into)
    _check(hit.get("collider") == headquarters.get_node("Collision"), "closed NoTrash lobby portal")

    for point in [Vector2(-16.1, 28.0), Vector2(25.0, -65.0), Vector2(0.0, -44.3),
            Vector2(0.0, -75.0), Vector2(0.0, -94.0), Vector2(48.0, -91.0),
            Vector2(48.0, 13.5), Vector2(-28.0, -89.0), Vector2(23.0, 13.5), Vector2(-8.0, 55.0)]:
        var top := Vector3(point.x, 0.3, point.y)
        var floor := _hit(space, top, top + Vector3.DOWN * 0.5)
        _check(not floor.is_empty(), "support at " + str(point))

func _check_crown(space: PhysicsDirectSpaceState3D) -> void:
    var crown := headquarters.to_global(Vector3(0.0, 34.6, 0.0))
    for view in [Vector3(-6.2, 1.68, 36.0), Vector3(0.0, 1.68, 0.0), Vector3(-6.2, 1.68, -29.0)]:
        var hit := _hit(space, view, crown)
        _check(hit.get("collider") == headquarters.get_node("Collision"),
                "unobstructed corporate crown from %s (hit %s)" % [view, hit.get("collider")])

func _lod(eye: Camera3D, asset: Node3D) -> void:
    var switch_distance: float = asset.get("switch_distance")
    var margin: float = asset.get("hysteresis")
    var center: float = asset.get("center_height")
    var detail := asset.get_node("Close") as Node3D
    var distance := asset.get_node("Distance") as Node3D
    var collision := asset.get_node("Collision") as StaticBody3D
    var expected := [false, true, true, false]
    var steps := [switch_distance - margin - 1.0, switch_distance + margin + 1.0,
            switch_distance, switch_distance - margin - 1.0]
    for index in steps.size():
        eye.global_position = asset.to_global(Vector3(0.0, center, steps[index]))
        await process_frame
        await process_frame
        _check(distance.visible == expected[index] and detail.visible != expected[index],
                "%s switches at %.1f m" % [asset.name, steps[index]])
        if asset == hub:
            var shadow_proxy := asset.get_node("ShadowProxy") as Node3D
            _check(shadow_proxy.visible == detail.visible, "workshop proxy follows close LOD")
        _check(collision.collision_layer != 0 and asset.get_node("Markers/Entrance") != null,
                "%s collision and markers survive LOD" % asset.name)
    print("CITY_LOD ", asset.name, " close/distance hysteresis at ", switch_distance - margin, " / ", switch_distance + margin, " m")

func _follow_street(night: bool) -> void:
    var phase := "night" if night else "day"
    player.global_position = SPAWN
    player.velocity = Vector3.ZERO
    for frame in 12:
        await physics_frame
    await _walk(APPROACH, phase + " approach")
    await _walk(_crew_point(Vector2(3.25, 2.0)), phase + " doorway")
    await _walk(_crew_point(Vector2(3.25, -1.70)), phase + " central aisle")

    for label in STATIONS:
        _check(hub.get_node_or_null("Markers/" + label) is Marker3D, phase + " marker " + label)
        var standing: Vector2 = STATIONS[label]
        await _walk(_crew_point(Vector2(standing.x, -1.70)), phase + " aisle toward " + label)
        await _walk(_crew_point(standing), phase + " " + label)
        await _walk(_crew_point(Vector2(standing.x, -1.70)), phase + " retreat from " + label)

    await _walk(_crew_point(Vector2(3.25, -1.70)), phase + " return aisle")
    await _walk(_crew_point(Vector2(3.25, 2.0)), phase + " return to door")
    await _walk(APPROACH, phase + " exit to sidewalk")
    await _walk(RECYCLER, phase + " sidewalk to recycler")

func _crew_point(local: Vector2) -> Vector3:
    return hub.to_global(Vector3(local.x, 0.054, local.y))

func _walk(target: Vector3, label: String) -> void:
    var delta := target - player.global_position
    delta.y = 0.0
    if delta.length() > 0.10:
        var forward := delta.normalized()
        var lowest := player.global_position.y
        player.rotation.y = atan2(-forward.x, -forward.z)
        _key(true)
        var ticks := ceili(delta.length() / 5.0 * 60.0) + 16
        for tick in ticks:
            await physics_frame
            lowest = minf(lowest, player.global_position.y)
            if (target - player.global_position).dot(forward) <= 0.03:
                break
        _key(false)
        for tick in 4:
            await physics_frame
        var offset := player.global_position - target
        var passed := Vector2(offset.x, offset.z).length() <= 0.15 and absf(offset.y) < 0.07
        _check(passed and lowest > -0.145 and bool(player.call("is_walk_grounded")), label + " at " + str(player.global_position))
        print("CITY_WALK ", label, " -> ", player.global_position, " low=", snappedf(lowest, 0.001))

func _hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [player.get_rid()]
    return space.intersect_ray(query)

func _key(pressed: bool) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = KEY_W
    event.keycode = KEY_W
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func _check(condition: bool, label: String) -> void:
    if not condition:
        failures.append(label)
