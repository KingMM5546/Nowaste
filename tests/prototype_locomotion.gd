extends RefCounted
## Temporary solid fixtures for the real player capsule. Called by blockout_routes.gd in CI.

const LANE_Z := 72.0
const Walker := preload("res://scripts/player/prototype_walker.gd")
const SETTLE_TICKS := 12
var _tree: SceneTree
var _player: Walker
var _fixtures: Node3D
var _failures := PackedStringArray()


func run(tree: SceneTree, stage: Node3D, player: CharacterBody3D) -> PackedStringArray:
    _tree = tree
    _player = player as Walker
    _fixtures = Node3D.new()
    _fixtures.name = "LocomotionTestFixtures"
    stage.add_child(_fixtures)
    var input_mode := Input.mouse_mode
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _box("Runway", Vector3(0, -0.25, LANE_Z), Vector3(16, 0.5, 20), Color("#405469"))

    for height in [0.10, 0.20, 0.25]:
        await _curb(height, 0.0)
    await _curb(0.25, -0.9)
    stage.call("toggle_review_lighting")
    await _curb(0.25, 0.0, true)
    stage.call("toggle_review_lighting")
    await _uneven()
    await _blocked("oversized curb", 0.28)
    await _blocked("tall riser", 0.42)
    await _blocked("overhead clearance", 0.20, true)
    await _larger_drop()
    await _landing_camera()

    Input.mouse_mode = input_mode
    _fixtures.queue_free()
    if _failures.is_empty():
        print("NOWASTE_LOCOMOTION_OK: curbs, shallow approach, solid obstacles, floor support and camera")
    return _failures


func _curb(height: float, yaw: float, sprint := false) -> void:
    var curb := _box("Curb", Vector3(0.9, height / 2.0, LANE_Z), Vector3(1.8, height, 10), Color("#e5a549"))
    await _place(Vector3(-1.2, 0.03, LANE_Z - 2.0), yaw)
    var start := _player.global_position
    if sprint:
        _key(KEY_SHIFT, true)
    var out := await _drive(KEY_D, 2.45, 100)
    var back := await _drive(KEY_A, start.x, 100)
    if sprint:
        _key(KEY_SHIFT, false)
    var allowed_speed := (7.2 if sprint else 5.0) + 0.10
    var matched: bool = (
        out.reached and back.reached and out.peak >= height - 0.045 and back.peak >= height - 0.045
        and out.low >= -0.07 and back.low >= -0.07
        and out.air_ticks == 0 and back.air_ticks == 0
        and absf(_player.global_position.y - start.y) <= 0.03
        and absf(_player.global_position.z - start.z) <= 0.24
        and out.max_speed <= allowed_speed and back.max_speed <= allowed_speed
        and _player.is_on_floor()
    )
    _expect(matched, "curb %.2f m at approach %.0f degrees" % [height, rad_to_deg(-yaw)])
    print("NOWASTE_STEP curb=%.2f angle=%.0f sprint=%s pass=%s outbound=%s inbound=%s" % [
        height, rad_to_deg(-yaw), sprint, matched, out, back
    ])
    curb.queue_free()
    await _tick(2)


func _uneven() -> void:
    var treads: Array[StaticBody3D] = []
    for index in 3:
        var height: float = [0.10, 0.22, 0.14][index]
        treads.append(_box("UnevenTread", Vector3(index + 0.5, height / 2.0, LANE_Z),
            Vector3(1.0, height, 4.0), Color("#d19f53")))
    await _place(Vector3(-1.3, 0.03, LANE_Z))
    var out := await _drive(KEY_D, 3.70, 100)
    var back := await _drive(KEY_A, -1.30, 100)
    var passed: bool = out.reached and back.reached and out.peak >= 0.18 and back.peak >= 0.18 \
        and out.air_ticks == 0 and back.air_ticks == 0 and _player.is_on_floor()
    _expect(passed, "three uneven treads in both directions")
    print("NOWASTE_STEP uneven treads pass=%s outbound=%s inbound=%s" % [passed, out, back])
    for tread in treads:
        tread.queue_free()
    await _tick(2)


func _blocked(label: String, height: float, add_ceiling := false) -> void:
    var obstacle := _box("Riser", Vector3(0.9, height / 2.0, LANE_Z), Vector3(1.8, height, 4), Color("#b96555"))
    var ceiling: StaticBody3D
    if add_ceiling:
        ceiling = _box("HeadClearance", Vector3(0.0, 1.96, LANE_Z), Vector3(2.0, 0.22, 4), Color("#814850"))
    await _place(Vector3(-1.2, 0.03, LANE_Z))
    var motion := await _drive(KEY_D, 0.5, 45)
    var blocked: bool = not motion.reached and _player.global_position.x < -0.08 and motion.peak < 0.04 and _player.is_on_floor()
    _expect(blocked, label)
    print("NOWASTE_STEP %s pass=%s %s" % [label, blocked, motion])
    obstacle.queue_free()
    if ceiling != null:
        ceiling.queue_free()
    await _tick(2)


func _larger_drop() -> void:
    var tall := _box("HighLanding", Vector3(0.9, 0.325, LANE_Z), Vector3(1.8, 0.65, 4), Color("#b96555"))
    await _place(Vector3(0.9, 0.68, LANE_Z))
    var motion := await _drive(KEY_D, 3.4, 60)
    var fell: bool = motion.reached and motion.air_ticks >= 5 and _player.is_on_floor()
    _expect(fell, "65 cm drop falls normally and lands on the lower floor")
    print("NOWASTE_STEP large drop pass=%s %s" % [fell, motion])
    tall.queue_free()
    await _tick(2)


func _landing_camera() -> void:
    var eye := _player.get_node("Camera3D") as Camera3D
    await _place(Vector3(-2, 0.03, LANE_Z))
    await _tick(45)
    var rest_y := eye.position.y
    for trial in 3:
        _drop()
        var dip := 0.0
        var overshoot := 0.0
        for tick in range(65):
            await _tree.physics_frame
            dip = maxf(dip, rest_y - eye.position.y)
            overshoot = maxf(overshoot, eye.position.y - rest_y)
        var recovered := absf(rest_y - eye.position.y) < 0.0002
        _expect(dip >= 0.007 and dip <= 0.025 and overshoot < 0.0002 and recovered, "bounded landing dip and recovery")
        print("NOWASTE_LANDING trial=%d dip=%.4f overshoot=%.4f residual=%.5f" % [
            trial + 1, dip, overshoot, eye.position.y - rest_y
        ])


    # Start the next drop as soon as the dip appears, before the spring can settle.
    for repeat in 3:
        _drop()
        _expect(await _wait_for_dip(eye, rest_y), "rapid landing registered")
        await _tick(6)
        _expect(rest_y - eye.position.y <= 0.0241, "rapid dip stays capped")
    await _tick(46)
    _expect(absf(rest_y - eye.position.y) < 0.0001, "rapid landings leave no drift")

    _drop()
    _expect(await _wait_for_dip(eye, rest_y), "landing impulse before menu pause")
    _tree.paused = true
    _expect(absf(rest_y - eye.position.y) < 0.0001, "pause clears camera spring")
    _tree.paused = false
    await _tick(14)
    _drop()
    _expect(await _wait_for_dip(eye, rest_y), "landing impulse before reset")
    _key(KEY_R, true)
    _key(KEY_R, false)
    _expect(absf(rest_y - eye.position.y) < 0.0001, "R restores authored eye height")

    await _place(Vector3(-2, 0.03, LANE_Z))
    _player.landing_motion_scale = 0.0
    _drop()
    await _tick(27)
    _expect(_player.is_on_floor() and absf(rest_y - eye.position.y) < 0.0001, "zero landing motion leaves physics unchanged")
    _player.landing_motion_scale = 1.0
    print("NOWASTE_LANDING rapid repeats, pause, reset and zero-motion behavior checked")


func _drop() -> void:
    _player.global_position.y = 0.52
    _player.velocity = Vector3.ZERO


func _wait_for_dip(eye: Camera3D, base_height: float) -> bool:
    for frame in 40:
        await _tree.physics_frame
        if base_height - eye.position.y > 0.004:
            return true
    return false


func _place(point: Vector3, yaw := 0.0) -> void:
    _player.global_position = point
    _player.rotation.y = yaw
    _player.velocity = Vector3.ZERO
    await _tick(SETTLE_TICKS)


func _drive(key: Key, goal_x: float, ticks: int) -> Dictionary:
    var start := _player.global_position
    var high := start.y
    var low := start.y
    var air_ticks := 0
    var max_speed := 0.0
    var previous := start
    _key(key, true)
    for tick in range(ticks):
        await _tree.physics_frame
        var current := _player.global_position
        high = maxf(high, current.y)
        low = minf(low, current.y)
        air_ticks += int(not _player.is_walk_grounded())
        max_speed = maxf(max_speed, Vector2(current.x - previous.x, current.z - previous.z).length() * Engine.physics_ticks_per_second)
        if (key == KEY_D and current.x >= goal_x) or (key == KEY_A and current.x <= goal_x):
            break
        previous = current
    _key(key, false)
    var reached := absf(_player.global_position.x - goal_x) <= 0.12
    await _tick(SETTLE_TICKS)
    return {
        "reached": reached, "stop": _player.global_position, "peak": snappedf(high, 0.001),
        "low": snappedf(low, 0.001), "air_ticks": air_ticks, "max_speed": snappedf(max_speed, 0.01)
    }


func _box(body_name: String, center: Vector3, extent: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = body_name
    body.position = center
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = extent
    collider.shape = shape
    body.add_child(collider)
    var mesh := MeshInstance3D.new()
    var block := BoxMesh.new()
    block.size = extent
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    block.material = material
    mesh.mesh = block
    body.add_child(mesh)
    _fixtures.add_child(body)
    return body


func _tick(count: int) -> void:
    for frame in range(count):
        await _tree.physics_frame


func _key(code: Key, held: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = held
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures.append(label)
