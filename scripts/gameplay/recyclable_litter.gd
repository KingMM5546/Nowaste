extends RigidBody3D
## Owns one physical item through pickup, drop, and recycling.

enum State { WORLD, HELD, PROCESSING, RECYCLED }

const LITTER_LAYER := 2
const WORLD_LAYER := 1

var item_id: int
var kind: String
var display_name: String
var credits: int
var state := State.WORLD
var grip: Transform3D
var _shapes: Array[CollisionShape3D] = []


func configure(id: int, info: Array, wrapper: PackedScene) -> void:
    item_id = id
    kind = info[0]
    display_name = info[1]
    credits = info[2]
    mass = info[3]
    freeze = true
    continuous_cd = true
    collision_layer = LITTER_LAYER
    collision_mask = WORLD_LAYER
    var model := wrapper.instantiate() as Node3D
    add_child(model)
    grip = (model.get_node("GripAnchor") as Marker3D).transform
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = model.get_meta("center_of_mass_m")
    var proxy := model.get_node("PickupCollider") as StaticBody3D
    for child in proxy.get_children():
        var source := child as CollisionShape3D
        var footprint := CollisionShape3D.new()
        footprint.shape = source.shape
        footprint.transform = proxy.transform * source.transform
        add_child(footprint)
        _shapes.append(footprint)
    proxy.free()


func fits(at: Transform3D, space: PhysicsDirectSpaceState3D, player: RID) -> bool:
    for footprint in _shapes:
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = footprint.shape
        query.transform = at * footprint.transform
        query.collision_mask = WORLD_LAYER | LITTER_LAYER
        query.exclude = [player, get_rid()]
        if not space.intersect_shape(query, 1).is_empty():
            return false
    return true


func pick_up(socket: Node3D) -> bool:
    if state != State.WORLD:
        return false
    state = State.HELD
    freeze = true
    collision_layer = 0
    collision_mask = 0
    linear_velocity = Vector3.ZERO
    angular_velocity = Vector3.ZERO
    attach_to_grip(socket)
    return true


func attach_to_grip(socket: Node3D) -> void:
    reparent(socket, false)
    transform = grip.affine_inverse()


func drop_at(container: Node3D, at: Transform3D) -> bool:
    if state != State.HELD:
        return false
    state = State.WORLD
    reparent(container)
    global_transform = at
    collision_layer = LITTER_LAYER
    collision_mask = WORLD_LAYER
    freeze = false
    sleeping = false
    linear_velocity = Vector3(0.0, -0.35, 0.0)
    return true


func begin_processing(container: Node3D) -> bool:
    if state != State.HELD:
        return false
    state = State.PROCESSING
    reparent(container)
    return true


func finish_processing() -> bool:
    if state != State.PROCESSING:
        return false
    state = State.RECYCLED
    queue_free()
    return true
