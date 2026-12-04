extends Node3D
## Distant skyline geometry receives the street lighting without entering its cascades.

func _ready() -> void:
    for node in $NoTrashHeadquarters.find_children("*", "MeshInstance3D", true, false):
        var part := node as MeshInstance3D
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
