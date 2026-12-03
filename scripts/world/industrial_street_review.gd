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

## Live, unedited renderer evidence; F12 is deliberately unavailable in headless CI.
func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
        call_deferred("_capture_live_frame")

func _capture_live_frame() -> void:
    if DisplayServer.get_name() == "headless":
        push_warning("NOWASTE_CAPTURE_UNAVAILABLE: headless rendering cannot create valid screenshots")
        return
    await RenderingServer.frame_post_draw
    var viewport_image: Image = get_viewport().get_texture().get_image()
    if viewport_image == null or viewport_image.is_empty():
        push_error("NOWASTE_CAPTURE_FAIL: viewport image unavailable")
        return
    var folder: String = ProjectSettings.globalize_path("user://qa")
    var dir_error: Error = DirAccess.make_dir_recursive_absolute(folder)
    if dir_error != OK:
        push_error("NOWASTE_CAPTURE_FAIL: cannot create QA directory")
        return
    var lighting: String = "night" if night_mode else "day"
    var filename: String = "nowaste_" + lighting + "_" + str(Time.get_ticks_msec()) + ".png"
    var target: String = folder.path_join(filename)
    var save_error: Error = viewport_image.save_png(target)
    if save_error != OK:
        push_error("NOWASTE_CAPTURE_FAIL: could not save image")
        return
    print("NOWASTE_CAPTURE_SAVED: ", target)

