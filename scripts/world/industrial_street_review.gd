extends Node3D
## The first blockout has explicit, review-only lighting states. No gameplay clock here.

const DAY_SUN_ROTATION := Vector3(-0.50, 0.78, 0.0)

@export var daylight_environment: Environment
@export var daylight_materials: Dictionary[StringName, Material]

var night_mode: bool = false
var _day_surfaces: Dictionary[MeshInstance3D, Material]
var _original_surfaces: Dictionary[MeshInstance3D, Material]

@onready var sky: WorldEnvironment = $Atmosphere/WorldEnvironment
@onready var sun: DirectionalLight3D = $Atmosphere/Sun
@onready var night_environment: Environment = sky.environment
@onready var night_sun_rotation: Vector3 = sun.rotation
@onready var day_directional_shadows: bool = sun.shadow_enabled
@onready var daylight_dressing: Node3D = $DaylightDressing

func _ready() -> void:
    for group in daylight_materials:
        for node in get_tree().get_nodes_in_group(group):
            var mesh := node as MeshInstance3D
            if mesh != null and is_ancestor_of(mesh):
                _original_surfaces[mesh] = mesh.material_override
                _day_surfaces[mesh] = daylight_materials[group]
    _apply_lighting()

func toggle_review_lighting() -> void:
    night_mode = not night_mode
    _apply_lighting()

func _apply_lighting() -> void:
    daylight_dressing.visible = not night_mode
    var surfaces := _original_surfaces if night_mode else _day_surfaces
    for mesh in surfaces:
        mesh.material_override = surfaces[mesh]

    if night_mode:
        sky.environment = night_environment
        night_environment.background_color = Color("#263E54")
        night_environment.ambient_light_color = Color("#6686A1")
        night_environment.ambient_light_energy = 0.53
        night_environment.fog_light_color = Color("#364F62")
        night_environment.fog_density = 0.009
        sun.rotation = night_sun_rotation
        sun.light_energy = 0.12
        sun.light_color = Color("#7299BD")
    else:
        sky.environment = daylight_environment
        sun.rotation = DAY_SUN_ROTATION
        sun.light_energy = 1.29
        sun.light_color = Color("#FFE0B7")
    # Ground-level cues come from bounded practicals at night. Keep the original
    # daylight shadows, and skip the large directional shadow pass for the blue fill.
    sun.shadow_enabled = day_directional_shadows and not night_mode
    for fixture in get_tree().get_nodes_in_group("night_lights"):
        if fixture is Light3D and is_ancestor_of(fixture):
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
