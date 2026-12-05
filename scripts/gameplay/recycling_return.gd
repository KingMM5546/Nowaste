extends "res://scripts/gameplay/recycling_handoff_port.gd"
## Claims only formed material. Wallet credit is emitted after the piece clears the slot.

signal returned(item: Item)
signal chute_started

const SLIDE_SECONDS := 0.31

var seat: Marker3D
var _item: Item
var _entry: Transform3D
var _elapsed := 0.0


func _ready() -> void:
    install_target(Vector3(0.43, 0.22, 0.06), Vector3(0.0, 0.0, 0.027))


func contact_point() -> Vector3:
    return to_global(Vector3(0.0, 0.0, 0.16))


func prompt(item: Item) -> String:
    if _item != null:
        return "Material return  ·  Receiving"
    if item != null and item.processed:
        return "E  Return brick for credits"
    return "Material return  ·  Press litter first"


func refusal(item: Item) -> String:
    if _item != null:
        return "Wait for the return slot to clear"
    if item == null:
        return "Collect a brick from the press tray"
    if not item.processed:
        return "Feed raw litter into RECLAIM-01 first"
    return ""


func accept(item: Item) -> bool:
    if not refusal(item).is_empty() or seat == null or not item.begin_return(self):
        return false
    _item = item
    _entry = item.global_transform
    _elapsed = 0.0
    chute_started.emit()
    return true


func _physics_process(delta: float) -> void:
    if _item == null:
        return
    _elapsed += delta
    var progress := clampf(_elapsed / SLIDE_SECONDS, 0.0, 1.0)
    _item.global_transform = _entry.interpolate_with(seat.global_transform, progress * progress)
    if progress >= 1.0:
        var item := _item
        _item = null
        if item.settle_return():
            returned.emit(item)
