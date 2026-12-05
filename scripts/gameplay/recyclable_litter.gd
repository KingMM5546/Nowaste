extends RigidBody3D
## A physical item keeps its identity while changing form, carriers and stations.

enum State { WORLD, HELD, PROCESSING, RETURNING, RECYCLED }

signal first_impact(item: RigidBody3D)

const LITTER_LAYER := 2
const WORLD_LAYER := 1

var item_id: int
var kind: String
var display_name: String
var credits: int
var state := State.WORLD
var processed := false
var grip: Transform3D
var _form_name: String
var _visual: Node3D
var _awaiting_impact := false
var _shapes: Array[CollisionShape3D] = []


func configure(id: int, info: Array, wrapper: PackedScene) -> void:
    item_id = id
    kind = info[0]
    display_name = info[1]
    _form_name = display_name
    credits = info[2]
    mass = info[3]
    freeze = true
    continuous_cd = true
    contact_monitor = true
    max_contacts_reported = 2
    body_entered.connect(_on_contact)
    collision_layer = LITTER_LAYER
    collision_mask = WORLD_LAYER
    _visual = wrapper.instantiate() as Node3D
    add_child(_visual)
    grip = (_visual.get_node("GripAnchor") as Marker3D).transform
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = _visual.get_meta("center_of_mass_m")
    var proxy := _visual.get_node("PickupCollider") as StaticBody3D
    for child in proxy.get_children():
        var source := child as CollisionShape3D
        _add_shape(source.shape, proxy.transform * source.transform)
    proxy.free()


func form_name() -> String:
    return _form_name


func _add_shape(shape: Shape3D, pose: Transform3D) -> void:
    var footprint := CollisionShape3D.new()
    footprint.shape = shape
    footprint.transform = pose
    add_child(footprint)
    _shapes.append(footprint)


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
    _awaiting_impact = false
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
    _place(container, at)
    _awaiting_impact = true
    freeze = false
    sleeping = false
    linear_velocity = Vector3(0.0, -0.35, 0.0)
    return true


func _on_contact(body: Node) -> void:
    if _awaiting_impact and body is PhysicsBody3D and (body.collision_layer & WORLD_LAYER) != 0:
        _awaiting_impact = false
        first_impact.emit(self)


func begin_processing(container: Node3D) -> bool:
    if state != State.HELD or processed:
        return false
    state = State.PROCESSING
    reparent(container)
    return true


func deform_input(factors: Vector3) -> void:
    _visual.scale = factors


func reshape_output(scene: PackedScene, size: Vector3, title: String) -> bool:
    if state != State.PROCESSING or processed or scene == null:
        return false
    var output := scene.instantiate() as Node3D
    var anchor := output.get_node_or_null("GripAnchor") as Marker3D
    if anchor == null:
        output.free()
        push_error("Press output must provide a GripAnchor.")
        return false
    _visual.free()
    for footprint in _shapes:
        footprint.free()
    _shapes.clear()
    _visual = output
    add_child(_visual)
    grip = anchor.transform
    var box := BoxShape3D.new()
    box.size = size
    _add_shape(box, Transform3D(Basis.IDENTITY, Vector3.UP * size.y * 0.5))
    center_of_mass = Vector3.UP * size.y * 0.5
    _form_name = title
    processed = true
    return true


func seat_output(container: Node3D, at: Transform3D) -> void:
    _place(container, at)
    freeze = true


func _place(container: Node3D, at: Transform3D) -> void:
    state = State.WORLD
    if get_parent() != container:
        reparent(container)
    global_transform = at
    collision_layer = LITTER_LAYER
    collision_mask = WORLD_LAYER


func begin_return(container: Node3D) -> bool:
    if state != State.HELD or not processed:
        return false
    state = State.RETURNING
    reparent(container)
    return true


func settle_return() -> bool:
    if state != State.RETURNING:
        return false
    state = State.RECYCLED
    queue_free()
    return true
