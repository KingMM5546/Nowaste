extends Node3D
## Keep detailed landmark geometry out of the street's directional shadow pass.

@onready var headquarters: Node3D = $NoTrashHeadquarters
@onready var close_hub: Node3D = $"../EliOperationsHub/Close"
@onready var distant_hub: Node3D = $"../EliOperationsHub/Distance"
@onready var hub_shadow: Node3D = $"../EliOperationsHub/ShadowProxy"

func _ready() -> void:
    for model in [headquarters, close_hub, distant_hub]:
        for node in model.find_children("*", "MeshInstance3D", true, false):
            var part := node as MeshInstance3D
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for node in hub_shadow.find_children("*", "MeshInstance3D", true, false):
        var part := node as MeshInstance3D
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    close_hub.visibility_changed.connect(_sync_hub_shadow)
    _sync_hub_shadow()

func _sync_hub_shadow() -> void:
    hub_shadow.visible = close_hub.visible
