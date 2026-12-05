extends Area3D
## A physical handoff endpoint. A station may take custody only at hand contact.

const INTERACTION_LAYER := 4
const Item := preload("res://scripts/gameplay/recyclable_litter.gd")


func install_target(size: Vector3, offset: Vector3) -> void:
    collision_layer = INTERACTION_LAYER
    collision_mask = 0
    monitoring = false
    var box := BoxShape3D.new()
    box.size = size
    var shape := CollisionShape3D.new()
    shape.shape = box
    shape.position = offset
    add_child(shape)


func contact_point() -> Vector3:
    return global_position


func prompt(_item: Item) -> String:
    return ""


func refusal(_item: Item) -> String:
    return "The station cannot accept this item"


func accept(_item: Item) -> bool:
    return false
