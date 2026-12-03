extends Node3D
## The first blockout has explicit, review-only lighting states. No gameplay clock here.

var night_mode: bool = false

@onready var sky: WorldEnvironment = $Atmosphere/WorldEnvironment
@onready var sun: DirectionalLight3D = $Atmosphere/Sun

func _ready() -> void:
    _apply_lighting()

func toggle_review_lighting() -> void:
    night_mode = not night_mode
    _apply_lighting()

func _apply_lighting() -> void:
    var environment: Environment = sky.environment
    if night_mode:
        environment.background_color = Color("#203541")
        environment.ambient_light_color = Color("#496677")
        environment.ambient_light_energy = 0.48
        environment.fog_light_color = Color("#304653")
        sun.light_energy = 0.16
        sun.light_color = Color("#6D97AE")
    else:
        environment.background_color = Color("#648398")
        environment.ambient_light_color = Color("#B3CBD2")
        environment.ambient_light_energy = 0.85
        environment.fog_light_color = Color("#718A91")
        sun.light_energy = 1.15
        sun.light_color = Color("#FFE2B2")
    for fixture in get_tree().get_nodes_in_group("night_lights"):
        if fixture is OmniLight3D:
            fixture.visible = night_mode
