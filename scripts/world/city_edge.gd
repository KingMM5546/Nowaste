extends Node3D
## Remote models receive daylight without entering the playable street's shadow cascades.

@onready var headquarters: Node3D = $NoTrashHeadquarters
@onready var distant_hub: Node3D = $"../EliOperationsHub/Distance"

func _ready() -> void:
    for model in [headquarters, distant_hub]:
        for node in model.find_children("*", "MeshInstance3D", true, false):
            var part := node as MeshInstance3D
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
