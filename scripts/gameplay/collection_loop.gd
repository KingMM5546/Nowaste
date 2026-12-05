extends Node3D
## Binds collection gameplay to a player and an authored RECLAIM-01 intake marker.

enum PurchaseResult { EQUIPPED, INSUFFICIENT_CREDITS, ALREADY_EQUIPPED }

const Station := preload("res://scripts/gameplay/hub_station.gd")
const HARNESS_COST := 6
const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")
const Port := preload("res://scripts/gameplay/recycling_handoff_port.gd")
const ReturnSlot := preload("res://scripts/gameplay/recycling_return.gd")
const Recipe := preload("res://scripts/gameplay/press_recipe.gd")
const Sound := preload("res://scripts/gameplay/recycling_sound.gd")
const CarryView := preload("res://scripts/gameplay/physical_carry_view.gd")
const WORLD_LAYER := Litter.WORLD_LAYER
const INTERACTION_MASK := WORLD_LAYER | Litter.LITTER_LAYER | Port.INTERACTION_LAYER | Station.INTERACTION_LAYER
const HOLD_POSE := Vector3(0.24, -0.245, -0.51)
const HARNESS_POSE := Vector3(-0.30, -0.29, -0.55)
const GROUND_CLEARANCE := 0.002
const REACH_SECONDS := 0.27
const WITHDRAW_SECONDS := 0.18
const RELEASE_SECONDS := 0.22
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
@export var recycler_ports: PackedScene
@export var press_recipe: Recipe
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
var return_slot: ReturnSlot
var spawned: Array[Litter] = []
var _paid_ids := {}
var _items_by_id := {}
var _action_target: Node3D
var _action_socket: Node3D
var _carry_view: CarryView
var _releasing := false
var _action_support := false
var _sound: Sound
var _action_time := 0.0
var _withdrawing := false
var _action_left := false
var _action_start: Transform3D
var _socket: Node3D
var _spare_socket: Node3D
var _cradle: Node3D
var _queued_key := KEY_NONE
var _message_time := 0.0
var _payout_animation: Tween
var _order: PackedInt32Array
var _next_slot := 0


func _ready() -> void:
    _order = spawn_order(spawn_seed, spawn_points.size())
    _socket = _make_socket("CollectionGripSocket", HOLD_POSE)
    _spare_socket = _make_socket("HarnessGripSocket", HARNESS_POSE)
    _cradle = _make_socket("HarnessCradle", HARNESS_POSE)
    _carry_view = CarryView.new()
    _carry_view.name = "PhysicalCarryView"
    _eye.add_child.call_deferred(_carry_view)
    _sound = Sound.new()
    add_child(_sound)
    _install_stations.call_deferred()
    _update_wallet()
    _message("Look at litter and press E to collect", 6.0)


func _install_stations() -> void:
    if recycler_ports == null or press_recipe == null or press_recipe.output == null:
        push_error("CollectionLoop requires physical ports and a press recipe.")
        return
    var ports := recycler_ports.instantiate() as Node3D
    _intake.get_parent().add_child(ports)
    processor = Processor.new()
    processor.name = "ProcessingMouth"
    processor.ports = ports
    processor.recipe = press_recipe
    processor.state_changed.connect(_reclaim_state_changed)
    processor.machine_started.connect(_machine_started)
    processor.output_ready.connect(_output_ready)
    _intake.add_child(processor)

    return_slot = ReturnSlot.new()
    return_slot.name = "PaymentSlot"
    return_slot.seat = ports.get_node("ReturnSeat")
    return_slot.returned.connect(_credit_wallet)
    return_slot.chute_started.connect(_chute_started)
    ports.get_node("ReturnMouth").add_child(return_slot)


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
    _carry_view.equip()
    _play_cue("harness_equip")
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

    _advance_hand_action(delta)
    var hit := _aim(reach)
    if _queued_key == KEY_E:
        _use(hit)
    elif _queued_key == KEY_Q and _action_socket == null:
        _begin_release()
    _queued_key = KEY_NONE
    if held != null and _action_socket != _socket:
        _position_grip(_socket, HOLD_POSE)
    if carry_harness_equipped:
        _position_grip(_cradle, HARNESS_POSE)
    var show_right := held != null or _action_socket == _socket
    var show_left := _action_socket == _spare_socket
    if is_instance_valid(_carry_view.right) and _socket.is_inside_tree():
        _carry_view.align(_socket, _spare_socket, show_right, show_left,
            not show_left and spare == null and _action_support, _cradle)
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
    _items_by_id[slot] = item
    item.first_impact.connect(_item_impact)


func _ray(from: Vector3, to: Vector3, mask: int, areas := false) -> Dictionary:
    var ray := PhysicsRayQueryParameters3D.create(from, to, mask, [_player.get_rid()])
    ray.collide_with_areas = areas
    return get_world_3d().direct_space_state.intersect_ray(ray)


func _aim(distance: float) -> Dictionary:
    return _ray(_eye.global_position, _eye.global_position - _eye.global_basis.z * distance, INTERACTION_MASK, true)


func _use(hit: Dictionary) -> void:
    if _action_socket != null:
        return
    var target: Object = hit.get("collider")
    if target is Station:
        target.used.emit()
        return
    if target is Port:
        _request_station(target)
        return
    if carry_count() == carry_capacity():
        _message("Carry kit full  ·  Feed, return or drop an item")
    elif target is Litter and target.state == Litter.State.WORLD:
        _begin_hand_action(target, held != null)
    else:
        var distant: Object = _aim(reach + 2.0).get("collider")
        if distant is Litter or distant is Port or distant is Station:
            _message("Move closer")
        else:
            _message("Aim at reachable litter or a station")


func _station_item(port: Port) -> Litter:
    if spare != null and not port.refusal(held).is_empty() and port.refusal(spare).is_empty():
        return spare
    return held


func _request_station(port: Port) -> void:
    if port == processor and processor.is_busy():
        return
    var item := _station_item(port)
    var reason := port.refusal(item)
    if not reason.is_empty():
        _message(reason)
    else:
        _begin_hand_action(port, item == spare)


func _begin_hand_action(target: Node3D, left: bool) -> void:
    _action_target = target
    _action_left = left
    _action_socket = _spare_socket if left else _socket
    var item := target as Litter
    if target is Port:
        item = spare if left else held
        if left:
            _action_socket.transform = _cradle.transform
            item.attach_to_grip(_action_socket)
    elif left:
        _action_socket.transform = _cradle.transform
    var kind := _grip_kind(item)
    if not left:
        _action_support = kind in ["refuse_bag", "scrap_metal"]
    _action_start = _action_socket.transform
    _action_time = 0.0
    _withdrawing = false
    _carry_view.action("Feed" if target is Port else "Pickup", kind, left, REACH_SECONDS)


func _begin_release() -> void:
    if held == null:
        _message("Your hands are empty")
        return
    _action_left = false
    _action_socket = _socket
    _action_time = 0.0
    _withdrawing = false
    _releasing = true
    _carry_view.action("Release", _grip_kind(held), false, RELEASE_SECONDS)


func _advance_hand_action(delta: float) -> void:
    if _action_socket == null:
        return
    _action_time += delta
    if _withdrawing:
        var progress := smoothstep(0.0, WITHDRAW_SECONDS, _action_time)
        var home := HARNESS_POSE if _action_left else HOLD_POSE
        _action_socket.transform = _action_start.interpolate_with(Transform3D(Basis.IDENTITY, home), progress)
        if progress >= 1.0:
            _end_hand_action()
        return
    if _releasing:
        if _action_time >= RELEASE_SECONDS:
            _releasing = false
            _drop()
            _withdraw_hand()
        return
    if not is_instance_valid(_action_target):
        _withdraw_hand()
        return
    var contact := _hand_contact()
    var toward := contact.origin - _eye.global_position
    var in_view := -_eye.global_basis.z.dot(toward.normalized()) >= 0.65
    var clear := _ray(_eye.global_position, contact.origin, WORLD_LAYER).is_empty()
    if toward.length() > reach + 0.06 or not in_view or not clear:
        _withdraw_hand()
        return

    var progress := smoothstep(0.0, REACH_SECONDS, _action_time)
    var local_pose := _eye.global_transform.affine_inverse() * contact
    _action_socket.transform = _action_start.interpolate_with(local_pose, progress)
    if progress >= 1.0:
        _hand_contact_reached()
        _withdraw_hand()


func _hand_contact() -> Transform3D:
    if _action_target is Litter:
        var item := _action_target as Litter
        return item.global_transform * item.grip
    return Transform3D(_eye.global_basis, (_action_target as Port).contact_point())


func _hand_contact_reached() -> void:
    if _action_target is Litter:
        var item := _action_target as Litter
        if not item.pick_up(_action_socket):
            return
        if _action_left:
            spare = item
        else:
            held = item
        _play_cue("pickup", item)
        _message("Picked up " + item.form_name())
        return

    var port := _action_target as Port
    var item := spare if _action_left else held
    if not port.accept(item):
        return
    if _action_left:
        spare = null
    else:
        held = null


func _withdraw_hand() -> void:
    _action_start = _action_socket.transform
    _action_time = 0.0
    _withdrawing = true


func _end_hand_action() -> void:
    _action_target = null
    _action_socket = null
    if held == null and spare != null:
        _promote_spare()
    if spare != null and spare.get_parent() != _cradle:
        spare.attach_to_grip(_cradle)
        _carry_view.stow()
    _rest_carry_view()


func _rest_carry_view() -> void:
    var kind := _grip_kind(held)
    _action_support = kind in ["refuse_bag", "scrap_metal"]
    _carry_view.rest(kind)


func _grip_kind(item: Litter) -> String:
    if item == null:
        return ""
    return "pressed_brick" if item.processed else item.kind


func _promote_spare() -> void:
    held = spare
    spare = null
    if held != null:
        held.attach_to_grip(_socket)
    _rest_carry_view()


func _drop() -> void:
    if held == null:
        _message("Your hands are empty")
        return
    var release_pose := held.global_transform
    var ahead := Vector3(release_pose.origin.x, _player.global_position.y, release_pose.origin.z)
    var floor_hit := _ray(ahead + Vector3.UP * 0.48, ahead + Vector3.DOWN * 0.55, WORLD_LAYER)
    if not floor_hit.is_empty() and floor_hit.normal.y >= 0.85:
        var blocked := not _ray(_eye.global_position, release_pose.origin, WORLD_LAYER).is_empty()
        var space := get_world_3d().direct_space_state
        var resting_pose := Transform3D(Basis.IDENTITY, floor_hit.position + Vector3.UP * GROUND_CLEARANCE)
        var landing_clear := held.fits(resting_pose, space, _player.get_rid())
        if not blocked and landing_clear and held.fits(release_pose, space, _player.get_rid()) and held.drop_at(self, release_pose):
            _message("Dropped " + held.form_name())
            held = null
            if _action_socket == null:
                _promote_spare()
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
    _reticle.color = Color("#ffc377") if (target is Litter or target is Port or target is Station) else Color("#dde9ed")
    if target is Station:
        _hint.text = "E  " + target.caption
    elif target is Port:
        _hint.text = target.prompt(_station_item(target))
    elif target is Litter and carry_count() < carry_capacity():
        _hint.text = "E  Pick up " + target.form_name()
    else:
        _hint.text = ""
    if carry_harness_equipped:
        _held_label.text = "Carry harness  ·  %d/%d" % [carry_count(), carry_capacity()]
        if held != null:
            _held_label.text += "  ·  Q Drop " + held.form_name()
    else:
        _held_label.text = ("Holding " + held.form_name() + "  ·  Q Drop") if held != null else ""


func _reclaim_state_changed(state: Processor.State, item_name: String) -> void:
    _reclaim_status.add_theme_color_override("font_color", Processor.STATUS_COLOR[state])
    match state:
        Processor.State.READY:
            _reclaim_status.text = ""
        Processor.State.PROCESSING:
            _feedback.text = ""
            _reclaim_status.text = "RECLAIM-01 pressing " + item_name
        Processor.State.COMPLETED:
            _reclaim_status.text = "Pressed brick ready  ·  Collect it from the tray"


func _credit_wallet(item: Litter) -> void:
    if item == null or item.state != Litter.State.RECYCLED or not item.processed:
        return
    if _paid_ids.has(item.item_id) or _items_by_id.get(item.item_id) != item:
        return
    _items_by_id.erase(item.item_id)
    _paid_ids[item.item_id] = true
    credits += item.credits
    _update_wallet()
    _show_payout(item.credits, item.display_name)
    _play_cue("wallet_credit")


func _machine_started() -> void:
    _play_cue("intake_latch")
    _play_cue("roller_press_cycle")


func _output_ready(_item: Litter) -> void:
    _play_cue("processed_output", _item)


func _chute_started() -> void:
    _play_cue("return_slot")


func _item_impact(body: RigidBody3D) -> void:
    _play_cue("drop", body as Litter)


func _play_cue(cue: StringName, item: Litter = null) -> void:
    var origin := _intake.global_position
    if cue == "harness_equip":
        origin = _cradle.global_position
    var kind := ""
    if item != null:
        origin = item.global_position
        kind = "scrap_metal" if item.processed else item.kind
    elif cue == "return_slot":
        origin = return_slot.global_position
    _sound.play_cue(cue, origin, kind)


func _show_payout(amount: int, item_name: String) -> void:
    if _payout_animation != null:
        _payout_animation.kill()
    _payout.text = "+%s  ·  %s returned" % [format_credits(amount), item_name]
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
