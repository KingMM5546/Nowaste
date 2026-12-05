extends "res://scripts/gameplay/recycling_handoff_port.gd"
## Drives the original press and hands the same physical item to a one-place output tray.

enum State { READY, PROCESSING, COMPLETED }

signal state_changed(state: State, item_name: String)
signal machine_started
signal output_ready(item: Item)

const Recipe := preload("res://scripts/gameplay/press_recipe.gd")
const STATUS_TEXT := ["READY", "PROCESSING", "COLLECT OUTPUT"]
const STATUS_COLOR := [Color("#ffe69a"), Color("#ffb56a"), Color("#9dffc9")]
const BITE := Vector3(0.0, 0.27, 0.30)

var state := State.READY
var recipe: Recipe
var ports: Node3D
var _current: Item
var _output: Item
var _elapsed := 0.0
var _entry: Transform3D
var _readout: Label3D
var _output_mouth: Marker3D
var _output_rest: Marker3D
var _gate: Node3D
var _gate_angle := 0.0
var _rollers: Dictionary[Node3D, Vector3] = {}


func _ready() -> void:
    install_target(Vector3(1.12, 0.76, 0.055), Vector3(0.0, 0.21, -0.064))
    _output_mouth = ports.get_node("OutputMouth")
    _output_rest = ports.get_node("OutputRest")
    _gate = ports.get_node_or_null("OutputGate")
    if _gate != null:
        _gate_angle = _gate.rotation.x

    var model := get_parent().get_parent().get_node("Model")
    _bind_readout(model)
    for node in model.find_children("*", "MeshInstance3D", true, false):
        var name_text := String(node.name)
        if name_text.begins_with("FeedRoller") or name_text.begins_with("RollerTractionRing"):
            var roller := node as MeshInstance3D
            _rollers[roller] = roller.position
    _show_state(State.READY)


func contact_point() -> Vector3:
    return to_global(Vector3(0.0, 0.23, -0.19))


func _bind_readout(model: Node) -> void:
    var screen := model.find_child("ConsoleReadout", true, false) as MeshInstance3D
    var static_legend := model.find_child("ReadyLegend", true, false) as MeshInstance3D
    if screen == null or static_legend == null:
        push_error("RECLAIM-01 needs its authored console glass and legend.")
        return
    _readout = Label3D.new()
    _readout.name = "LiveStatus"
    _readout.position = Vector3(0.0, 0.0, 0.015)
    _readout.font_size = 64
    _readout.pixel_size = 0.00066
    _readout.outline_size = 0
    _readout.double_sided = false
    screen.add_child(_readout)
    static_legend.hide()


func _show_state(next: State, item_name := "") -> void:
    state = next
    if _readout != null:
        _readout.text = STATUS_TEXT[state]
        _readout.modulate = STATUS_COLOR[state]
    state_changed.emit(state, item_name)


func is_busy() -> bool:
    return state == State.PROCESSING


func output_item() -> Item:
    return _output if is_instance_valid(_output) and _output.state == Item.State.WORLD else null


func prompt(item: Item) -> String:
    if is_busy():
        return ""
    if output_item() != null:
        return "Pick up the brick from the output tray"
    if item == null:
        return "RECLAIM-01  ·  Bring raw litter"
    return "Return pressed bricks to the separate slot" if item.processed else "E  Feed litter into the press"


func refusal(item: Item) -> String:
    if is_busy():
        return "The press is already working"
    if output_item() != null:
        return "Collect the brick from the output tray first"
    if item == null:
        return "Hold raw litter at the intake"
    if item.processed:
        return "Take the pressed brick to the return slot"
    if recipe == null or recipe.output == null:
        return "Press recipe unavailable"
    return ""


func accept(item: Item) -> bool:
    if not refusal(item).is_empty() or not item.begin_processing(self):
        return false
    _current = item
    _entry = item.transform
    _elapsed = 0.0
    _show_state(State.PROCESSING, item.display_name)
    machine_started.emit()
    return true


func _physics_process(delta: float) -> void:
    if state == State.COMPLETED and output_item() == null:
        _output = null
        _show_state(State.READY)
    if not is_busy():
        return
    _elapsed += delta
    var phase := clampf(_elapsed / recipe.cycle_seconds, 0.0, 1.0)
    var load_amount := smoothstep(0.0, 0.31, phase)
    var press_amount := smoothstep(0.27, 0.65, phase)
    var release_amount := smoothstep(0.70, 1.0, phase)
    _animate_press(phase, press_amount, release_amount, delta)

    if phase < 0.72:
        var travel := BITE + Vector3(0.0, -press_amount * 0.055, press_amount * 0.34)
        _current.transform = _entry.interpolate_with(Transform3D(Basis.IDENTITY, travel), load_amount)
        _current.deform_input(Vector3(1.0 - 0.38 * press_amount, 1.0 - 0.89 * press_amount, 1.0 - 0.25 * press_amount))
    else:
        if not _current.processed and not _current.reshape_output(recipe.output, recipe.output_size, recipe.pressed_name):
            push_error("RECLAIM-01 could not form the configured output.")
            set_physics_process(false)
            return
        _current.global_transform = _output_mouth.global_transform.interpolate_with(_output_rest.global_transform, release_amount)

    if phase >= 1.0:
        _output = _current
        _current = null
        _output.seat_output(_output_rest, _output_rest.global_transform)
        _show_state(State.COMPLETED, _output.display_name)
        output_ready.emit(_output)


func _animate_press(phase: float, pressure: float, release: float, delta: float) -> void:
    var speed := 13.0 * smoothstep(0.0, 0.23, phase) * (1.0 - smoothstep(0.65, 0.93, phase))
    for roller in _rollers:
        var rest: Vector3 = _rollers[roller]
        var top := rest.y > 1.49
        roller.rotate(Vector3.RIGHT, speed * delta * (-1.0 if top else 1.0))
        roller.position.y = rest.y - (0.095 * pressure * (1.0 - release) if top else 0.0)
    if _gate != null:
        var open_amount := smoothstep(0.56, 0.76, phase) * (1.0 - smoothstep(0.91, 1.0, phase))
        _gate.rotation.x = _gate_angle + 0.74 * open_amount
