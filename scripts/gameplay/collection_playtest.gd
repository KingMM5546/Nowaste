extends Node3D
## Start near the sample litter and real recycler in this opt-in review scene.

func _ready() -> void:
    var player := $Street/FirstStreet/Player as CharacterBody3D
    player.global_position = Vector3(-6.2, 0.03, -25.0)
    player.velocity = Vector3.ZERO
