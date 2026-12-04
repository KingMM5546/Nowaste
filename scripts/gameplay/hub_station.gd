extends Area3D
## A ray-only target attached to an existing hub station marker.

signal used

const INTERACTION_LAYER := 8
var caption: String


func _ready() -> void:
    collision_layer = INTERACTION_LAYER
    collision_mask = 0
    monitoring = false
    var hit := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(0.64, 0.40, 0.20)
    hit.shape = box
    hit.position = Vector3(0.0, 0.08, 0.08)
    add_child(hit)
