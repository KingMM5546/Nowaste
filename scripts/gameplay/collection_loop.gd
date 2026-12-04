extends Node3D
## Binds collection gameplay to a player and an authored RECLAIM-01 intake marker.

enum PurchaseResult { EQUIPPED, INSUFFICIENT_CREDITS, ALREADY_EQUIPPED }

const Station := preload("res://scripts/gameplay/hub_station.gd")
const HARNESS_COST := 6
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")
const Grip := preload("res://scripts/gameplay/temporary_grip.gd")
const WORLD_LAYER := Litter.WORLD_LAYER
const INTERACTION_MASK := WORLD_LAYER | Litter.LITTER_LAYER | Processor.INTAKE_LAYER | Station.INTERACTION_LAYER
const HOLD_POSE := Vector3(0.24, -0.245, -0.51)
const HARNESS_POSE := Vector3(-0.30, -0.29, -0.55)
const GROUND_CLEARANCE := 0.002
# IDs, names, provisional credits, provisional kg, original Art wrappers.
const CATALOG := [
    ["crushed_can", "Crushed can", 3, 0.035, preload("res://scenes/props/litter/litter_crushed_can.tscn")],
    ["plastic_bottle", "Plastic bottle", 2, 0.075, preload("res://scenes/props/litter/litter_plastic_bottle.tscn")],
    ["cardboard", "Cardboard", 2, 0.16, preload("res://scenes/props/litter/litter_cardboard.tscn")],
    ["food_wrapper", "Food wrapper", 1, 0.015, preload("res://scenes/props/litter/litter_food_wrapper.tscn")],
    ["scrap_metal", "Scrap bracket", 5, 0.52, preload("res://scenes/props/litter/litter_scrap_metal.tscn")],
    ["refuse_bag", "Refuse bag", 4, 0.85, preload("res://scenes/props/litter/litter_refuse_bag.tscn")],
]

@export var player_path: NodePath
@export var intake_path: NodePath
@export var spawn_points: PackedVector3Array
@export var spawn_seed := 93
@export_range(1.5, 4.0, 0.05) var reach := 2.65

@onready var _player := get_node(player_path) as CharacterBody3D
@onready var _intake := get_node(intake_path) as Marker3D
@onready var _eye := _player.get_node("Camera3D") as Camera3D
@onready var _hint: Label = $Hud/Hint
@onready var _feedback: Label = $Hud/Feedback
@onready var _held_label: Label = $Hud/Held
@onready var _wallet_label: Label = $Hud/Wallet
@onready var _reclaim_status: Label = $Hud/ReclaimStatus
@onready var _payout: Label = $Hud/Payout
@onready var _reticle: ColorRect = $Hud/Reticle

var credits := 0
var held: Litter
var spare: Litter
var carry_harness_equipped := false
var processor: Processor
var spawned: Array[Litter] = []
var _paid_ids := {}
var _socket: Node3D
var _grip: Node3D
var _spare_socket: Node3D
var _spare_grip: Node3D
var _queued_key := KEY_NONE
var _message_time := 0.0
var _payout_animation: Tween
var _order: PackedInt32Array
var _next_slot := 0


func _ready() -> void:
    _order = spawn_order(spawn_seed, spawn_points.size())
    processor = Processor.new()
    processor.name = "ProcessingMouth"
    _intake.add_child.call_deferred(processor)
    processor.state_changed.connect(_reclaim_state_changed)
    processor.paid.connect(_credit_wallet)
    _socket = _make_socket("CollectionGripSocket", HOLD_POSE)
    _grip = Grip.new()
    _socket.add_child(_grip)
    _grip.hide()
    _spare_socket = _make_socket("HarnessGripSocket", HARNESS_POSE)
    _spare_grip = Grip.new()
    _spare_grip.cuff_color = Color("#61a5a0")
    _spare_grip.scale.x = -1.0
    _spare_socket.add_child(_spare_grip)
    _spare_grip.hide()
    _update_wallet()
    _message("Look at litter and press E to collect", 6.0)


func _make_socket(socket_name: String, at: Vector3) -> Node3D:
    var socket := Node3D.new()
    socket.name = socket_name
    socket.position = at
    _eye.add_child.call_deferred(socket)
    return socket


func carry_capacity() -> int:
    return 2 if carry_harness_equipped else 1


func carry_count() -> int:
    return int(held != null) + int(spare != null)


func buy_carry_harness() -> PurchaseResult:
    if carry_harness_equipped:
        return PurchaseResult.ALREADY_EQUIPPED
    if credits < HARNESS_COST:
        return PurchaseResult.INSUFFICIENT_CREDITS
    credits -= HARNESS_COST
    carry_harness_equipped = true
    _update_wallet()
    _message("Carry harness equipped  ·  2 items per trip", 4.0)
    return PurchaseResult.EQUIPPED


func _notification(what: int) -> void:
    if what == NOTIFICATION_PAUSED:
        _queued_key = KEY_NONE


func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        if event.physical_keycode in [KEY_E, KEY_Q]:
            _queued_key = event.physical_keycode
            get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
    # Let Jolt register each new body before querying the next spawn position.
    if _next_slot < _order.size():
        _spawn_item(_next_slot, _order[_next_slot])
        _next_slot += 1

    var hit := _aim(reach)
    if _queued_key == KEY_E:
        _use(hit)
    elif _queued_key == KEY_Q:
        _drop()
    _queued_key = KEY_NONE
    if held != null:
        _position_grip(_socket, HOLD_POSE)
    if spare != null:
        _position_grip(_spare_socket, HARNESS_POSE)
    _update_hint(hit)
    if _message_time > 0.0:
        _message_time -= delta
        if _message_time <= 0.0:
            _feedback.text = ""


static func spawn_order(seed_value: int, count: int) -> PackedInt32Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var order := PackedInt32Array()
    while order.size() < count:
        var remaining := range(CATALOG.size())
        while not remaining.is_empty() and order.size() < count:
            var choice := rng.randi_range(0, remaining.size() - 1)
            order.append(remaining[choice])
            remaining.remove_at(choice)
    return order


func _spawn_item(slot: int, catalog_index: int) -> void:
    var entry: Array = CATALOG[catalog_index]
    var item := Litter.new()
    item.name = String(entry[0]) + "_" + str(slot)
    item.configure(slot, entry, entry[4])
    var point := to_global(spawn_points[slot])
    var support := _ray(point + Vector3.UP * 0.38, point + Vector3.DOWN * 0.45, WORLD_LAYER)
    if support.is_empty() or support.normal.y < 0.85:
        item.free()
        return
    var placement := Transform3D(Basis.IDENTITY, support.position + Vector3.UP * GROUND_CLEARANCE)
    if not item.fits(placement, get_world_3d().direct_space_state, _player.get_rid()):
        item.free()
        return
    add_child(item)
    item.global_transform = placement
    item.add_collision_exception_with(_player)
    spawned.append(item)


func _ray(from: Vector3, to: Vector3, mask: int, areas := false) -> Dictionary:
    var ray := PhysicsRayQueryParameters3D.create(from, to, mask, [_player.get_rid()])
    ray.collide_with_areas = areas
    return get_world_3d().direct_space_state.intersect_ray(ray)


func _aim(distance: float) -> Dictionary:
    return _ray(_eye.global_position, _eye.global_position - _eye.global_basis.z * distance, INTERACTION_MASK, true)


func _use(hit: Dictionary) -> void:
    var target: Object = hit.get("collider")
    if target is Station:
        target.used.emit()
        return
    if target == processor:
        if processor.is_busy():
            return
        if held == null:
            if processor.state == Processor.State.READY:
                _message("Hold a piece of litter to feed the intake")
        elif processor.accept(held):
            _release_primary()
        return
    if carry_count() == carry_capacity():
        _message("Hands full. Aim at the intake or press Q to drop")
    elif target is Litter:
        _pick_up(target)
    else:
        var distant: Object = _aim(reach + 2.0).get("collider")
        if distant is Litter or distant == processor or distant is Station:
            _message("Move closer")
        else:
            _message("Aim at reachable litter")


func _pick_up(item: Litter) -> void:
    if held == null and item.pick_up(_socket):
        held = item
        _grip.show()
        _message("Picked up " + item.display_name)
    elif held != null and item.pick_up(_spare_socket):
        spare = item
        _spare_grip.show()
        _message("Picked up " + item.display_name)


func _release_primary() -> void:
    held = spare
    spare = null
    _spare_grip.hide()
    if held == null:
        _grip.hide()
    else:
        held.attach_to_grip(_socket)


func _drop() -> void:
    if held == null:
        _message("Your hands are empty")
        return
    var forward := -_player.global_basis.z.normalized()
    var ahead := _player.global_position + forward * 0.93
    var floor_hit := _ray(ahead + Vector3.UP * 0.48, ahead + Vector3.DOWN * 0.55, WORLD_LAYER)
    if not floor_hit.is_empty() and floor_hit.normal.y >= 0.85:
        var start: Vector3 = floor_hit.position + Vector3.UP * 0.12
        var blocked := not _ray(_eye.global_position, start, WORLD_LAYER).is_empty()
        var pose := Transform3D(Basis.IDENTITY, start)
        var space := get_world_3d().direct_space_state
        var resting_pose := Transform3D(Basis.IDENTITY, floor_hit.position + Vector3.UP * GROUND_CLEARANCE)
        var landing_clear := held.fits(resting_pose, space, _player.get_rid())
        if not blocked and landing_clear and held.fits(pose, space, _player.get_rid()) and held.drop_at(self, pose):
            _message("Dropped " + held.display_name)
            _release_primary()
            return
    _message("No clear ground to drop here")


func _position_grip(socket: Node3D, pose: Vector3) -> void:
    var wall := _ray(_eye.global_position, _eye.to_global(pose), WORLD_LAYER)
    var factor := 1.0
    if not wall.is_empty():
        factor = clampf((_eye.global_position.distance_to(wall.position) - 0.12) / pose.length(), 0.42, 1.0)
    socket.position = pose * factor


func _update_hint(hit: Dictionary) -> void:
    var target: Object = hit.get("collider")
    _reticle.color = Color("#ffc377") if (target is Litter or target == processor or target is Station) else Color("#dde9ed")
    if target is Station:
        _hint.text = "E  " + target.caption
    elif target == processor:
        match processor.state:
            Processor.State.READY:
                _hint.text = "RECLAIM-01 ready  ·  E Feed" if held != null else "RECLAIM-01 ready  ·  Hold litter to feed"
            Processor.State.PROCESSING:
                _hint.text = ""
            Processor.State.COMPLETED:
                _hint.text = "E  Feed next item" if held != null else ""
    elif target is Litter and carry_count() < carry_capacity():
        _hint.text = "E  Pick up " + target.display_name
    else:
        _hint.text = ""
    if carry_harness_equipped:
        _held_label.text = "Carry harness  ·  %d/%d" % [carry_count(), carry_capacity()]
        if held != null:
            _held_label.text += "  ·  Q Drop " + held.display_name
    else:
        _held_label.text = ("Holding " + held.display_name + "  ·  Q Drop") if held != null else ""


func _reclaim_state_changed(state: Processor.State, item_name: String) -> void:
    _reclaim_status.add_theme_color_override("font_color", Processor.STATUS_COLOR[state])
    match state:
        Processor.State.READY:
            _reclaim_status.text = ""
        Processor.State.PROCESSING:
            _feedback.text = ""
            _reclaim_status.text = "RECLAIM-01 shredding " + item_name
        Processor.State.COMPLETED:
            _reclaim_status.text = "RECLAIM-01  ·  Completed"


func _credit_wallet(id: int, item_name: String, amount: int) -> void:
    if _paid_ids.has(id):
        return
    _paid_ids[id] = true
    credits += amount
    _update_wallet()
    _show_payout(amount, item_name)


func _show_payout(amount: int, item_name: String) -> void:
    if _payout_animation != null:
        _payout_animation.kill()
    _payout.text = "+%s  ·  %s recycled" % [format_credits(amount), item_name]
    _payout.pivot_offset = Vector2(_payout.size.x, _payout.size.y * 0.5)
    _payout.scale = Vector2(0.92, 0.92)
    _payout.modulate.a = 1.0
    _payout.show()
    _payout_animation = create_tween()
    _payout_animation.tween_property(_payout, "scale", Vector2.ONE, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    _payout_animation.tween_interval(2.2)
    _payout_animation.tween_property(_payout, "modulate:a", 0.0, 0.32)
    _payout_animation.tween_callback(_payout.hide)


func _update_wallet() -> void:
    _wallet_label.text = format_credits(credits)


static func format_credits(amount: int) -> String:
    return "%d %s" % [amount, "credit" if amount == 1 else "credits"]

func _message(message: String, duration := 2.1) -> void:
    _feedback.text = message
    _message_time = duration
