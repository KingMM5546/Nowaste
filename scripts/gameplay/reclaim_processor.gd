extends Area3D
## Attaches to the authored intake marker. Layer 4 is the ray-accessible mouth.

enum State { READY, PROCESSING, COMPLETED }

signal state_changed(state: State, item_name: String)
signal paid(item_id: int, item_name: String, credits: int)

const Litter := preload("res://scripts/gameplay/recyclable_litter.gd")
const INTAKE_LAYER := 4
const PROCESS_SECONDS := 1.65
const COMPLETED_SECONDS := 2.20
const STATUS_TEXT := ["READY", "PROCESSING", "COMPLETED"]
const STATUS_COLOR := [Color("#ffe69a"), Color("#ffb56a"), Color("#9dffc9")]
const TRAY_POSE := Vector3(0.0, 0.18, -0.16)
var state := State.READY
var _completion_remaining := 0.0
var _readout: Label3D
var _current: Litter
var _pieces: Array[MeshInstance3D] = []
var _elapsed := 0.0
var _arrival: Transform3D


func _ready() -> void:
    collision_layer = INTAKE_LAYER
    collision_mask = 0
    monitoring = false
    _bind_readout()
    var hit := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(1.12, 0.76, 0.055)
    hit.shape = box
    hit.position = Vector3(0.0, 0.21, -0.064)
    add_child(hit)

    var fragment := BoxMesh.new()
    fragment.size = Vector3(0.031, 0.019, 0.014)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#f4b956")
    material.emission_enabled = true
    material.emission = Color("#db6f28")
    material.emission_energy_multiplier = 1.65
    fragment.material = material
    for index in 14:
        var chip := MeshInstance3D.new()
        chip.mesh = fragment
        chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        chip.hide()
        add_child(chip)
        _pieces.append(chip)


func _bind_readout() -> void:
    var terminal := get_parent().get_parent()
    var model := terminal.get_node("Model")
    var screen := model.find_child("ConsoleReadout", true, false) as MeshInstance3D
    var static_legend := model.find_child("ReadyLegend", true, false) as MeshInstance3D
    if screen == null or static_legend == null:
        push_error("RECLAIM-01 needs the authored console glass and READY legend")
        return
    _readout = Label3D.new()
    _readout.name = "LiveStatus"
    _readout.position = Vector3(0.0, 0.0, 0.015)
    _readout.font_size = 64
    _readout.pixel_size = 0.00090
    _readout.outline_size = 0
    _readout.double_sided = false
    # The live label occupies the original glass. The source asset remains intact.
    screen.add_child(_readout)
    static_legend.hide()
    _show_state(State.READY)


func _show_state(next: State, item_name := "") -> void:
    state = next
    if _readout != null:
        _readout.text = STATUS_TEXT[state]
        _readout.modulate = STATUS_COLOR[state]
    state_changed.emit(state, item_name)


func is_busy() -> bool:
    return state == State.PROCESSING


func accept(item: Litter) -> bool:
    if is_busy() or item == null or not item.begin_processing(self):
        return false
    _current = item
    _arrival = item.transform
    _elapsed = 0.0
    _show_state(State.PROCESSING, item.display_name)
    return true


func _physics_process(delta: float) -> void:
    if not is_busy():
        if state == State.COMPLETED:
            _completion_remaining -= delta
            if _completion_remaining <= 0.0:
                _show_state(State.READY)
        return
    _elapsed += delta
    var feed := clampf(_elapsed / 0.40, 0.0, 1.0)
    var shred := clampf((_elapsed - 0.43) / 0.69, 0.0, 1.0)
    _current.transform = _arrival.interpolate_with(Transform3D(Basis.IDENTITY, TRAY_POSE), feed)
    _current.position.z += shred * 0.3
    _current.position.y -= shred * 0.09
    _current.rotate_object_local(Vector3.RIGHT, sin(_elapsed * 56.0) * shred * 0.13)
    _current.scale = Vector3.ONE * lerpf(1.0, 0.04, shred)
    _current.visible = shred < 1.0

    for index in _pieces.size():
        var chip := _pieces[index]
        var t := (_elapsed - 0.55 - index * 0.031) / 0.54
        chip.visible = t >= 0.0 and t < 1.0
        if chip.visible:
            var side := sin(index * 2.4)
            chip.position = TRAY_POSE + Vector3(side * t * 0.43, sin(t * PI) * 0.32 - t * 0.12, -0.06 - t * 0.21)
            chip.rotation = Vector3(t * 14.0, index * 0.9, side * t * 7.0)
            chip.scale = Vector3.ONE * (1.0 - t * 0.68)

    if _elapsed >= PROCESS_SECONDS:
        var item := _current
        _current = null
        if item.finish_processing():
            _completion_remaining = COMPLETED_SECONDS
            _show_state(State.COMPLETED)
            paid.emit(item.item_id, item.display_name, item.credits)
        else:
            _show_state(State.READY)
