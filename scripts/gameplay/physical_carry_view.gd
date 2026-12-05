extends Node3D
## Aligns the authored first-person kit to the gameplay sockets.

const Kit := preload("res://scenes/props/collection/physical_collection_kit.tscn")
const FRAME_RATE := 30.0
const CONTACT_FRAMES := {
    "Pickup": {"Pinch": 10, "Wrap": 12, "Support": 15},
    "Feed": {"Pinch": 15, "Wrap": 15, "Support": 18},
    "Release": {"Pinch": 8, "Wrap": 8, "Support": 12},
}

var right: Node3D
var left: Node3D
var _right_style := "Wrap"
var _left_style := "Wrap"
var _meshes: Dictionary[Node3D, Array] = {}


func _ready() -> void:
    right = Kit.instantiate()
    left = Kit.instantiate()
    add_child(right)
    add_child(left)
    for rig in [right, left]:
        rig.hands.hide()
        _meshes[rig] = rig.hands.find_children("*", "MeshInstance3D", true, false)


func action(phase: String, kind: String, secondary: bool, to_contact: float) -> void:
    var rig := left if secondary else right
    var style := _style(kind)
    if secondary:
        _left_style = style
    else:
        _right_style = style
    var speed := float(CONTACT_FRAMES[phase][style]) / FRAME_RATE / to_contact
    rig.hands_player.play(phase + style, 0.0, speed)
    rig.hands_player.advance(0.0)


func equip() -> void:
    left.harness.show()
    left.harness_player.play("HarnessLatch")


func stow() -> void:
    left.harness_player.play("HarnessLatch")


func rest(primary_kind: String) -> void:
    if primary_kind.is_empty():
        right.hands_player.play("Idle")
        return
    _right_style = _style(primary_kind)
    var clip := "Carry" + _right_style
    if right.hands_player.current_animation != clip:
        right.hands_player.play(clip, 0.065)


func align(primary: Node3D, secondary: Node3D, primary_visible: bool, secondary_visible: bool,
        support: bool, cradle: Node3D) -> void:
    right.hands.visible = primary_visible
    left.hands.visible = secondary_visible
    if primary_visible:
        _align_hands(right, primary, _right_style, "R", support)
    if secondary_visible:
        _align_hands(left, secondary, _left_style, "L", false)
    if left.harness.visible:
        var buckle: Marker3D = left.socket(&"SocketHarness")
        left.harness.global_position += cradle.global_position - buckle.global_position


func _align_hands(rig: Node3D, grip: Node3D, style: String, side: String, support: bool) -> void:
    var marker: Marker3D = rig.socket("Socket%s_%s" % [style, side])
    rig.hands.global_position += grip.global_position - marker.global_position
    for mesh in _meshes[rig]:
        var name_text := String(mesh.name).to_lower()
        if name_text.contains("glove"):
            mesh.visible = support or name_text.ends_with(side.to_lower())


func _style(kind: String) -> String:
    if kind in ["food_wrapper", "cardboard"]:
        return "Pinch"
    if kind in ["refuse_bag", "scrap_metal"]:
        return "Support"
    return "Wrap"
