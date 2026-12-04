extends RefCounted
## Collision probes shared by grounded capsule controllers. The caller owns motion and input.

const MIN_RISE := 0.025
const SURFACE_INSET := 0.025

static func lift_for(body: CharacterBody3D, motion: Vector3, max_rise: float) -> float:
    if motion.is_zero_approx():
        return 0.0

    var face := KinematicCollision3D.new()
    var start := body.global_transform
    if not body.test_move(start, motion, face, body.safe_margin):
        return 0.0
    var normal := face.get_normal()
    var into_face := Vector3(-normal.x, 0.0, -normal.z).normalized()
    var floor_cos := cos(body.floor_max_angle)
    if absf(normal.y) >= floor_cos or into_face.dot(motion.normalized()) < 0.12:
        return 0.0
    if not face.get_collider() is StaticBody3D:
        return 0.0

    var ground := _floor_hit(body, start.origin, 0.08, 0.12)
    if ground.is_empty() or ground.normal.y < floor_cos:
        return 0.0
    var edge: Vector3 = face.get_position() + into_face * SURFACE_INSET
    edge.y = ground.position.y
    var top := _floor_hit(body, edge, max_rise + 0.015, 0.0)
    if top.is_empty() or top.rid != face.get_collider_rid() or top.normal.y < floor_cos:
        return 0.0
    var rise: float = top.position.y - ground.position.y
    if rise < MIN_RISE or rise > max_rise + body.safe_margin:
        return 0.0

    # Check the entire capsule upward and then along the requested horizontal motion.
    # The caller applies only the lift. The usual move-and-slide still limits forward travel.
    var lift := Vector3.UP * (rise + 2.0 * body.safe_margin)
    if body.test_move(start, lift, null, body.safe_margin):
        return 0.0
    if body.test_move(start.translated(lift), motion, null, body.safe_margin):
        return 0.0
    return lift.y


static func follow_support(body: CharacterBody3D) -> bool:
    body.apply_floor_snap()
    if body.is_on_floor():
        return true

    # A capsule can touch a rounded tread edge at a steeper angle than
    # the tread surface itself. Accept that support only when a ray just
    # inside the same solid confirms a walkable top at the contact.
    var edge := KinematicCollision3D.new()
    if not body.test_move(body.global_transform, Vector3.DOWN * body.floor_snap_length, edge, body.safe_margin):
        return false
    var normal := edge.get_normal()
    if normal.y <= 0.1 or not edge.get_collider() is StaticBody3D:
        return false
    var into_edge := Vector3(-normal.x, 0.0, -normal.z).normalized()
    var top := _floor_hit(body, edge.get_position() + into_edge * SURFACE_INSET, 0.035, 0.045)
    if top.is_empty() or top.rid != edge.get_collider_rid() or top.normal.y < cos(body.floor_max_angle):
        return false
    var travel := edge.get_travel()
    if travel.y > 0.0 or Vector2(travel.x, travel.z).length() > 2.0 * body.safe_margin:
        return false
    body.global_position += travel
    return true


static func _floor_hit(body: CharacterBody3D, point: Vector3, above: float, below: float) -> Dictionary:
    var query := PhysicsRayQueryParameters3D.create(
        point + Vector3.UP * above, point + Vector3.DOWN * below, body.collision_mask, [body.get_rid()]
    )
    return body.get_world_3d().direct_space_state.intersect_ray(query)
