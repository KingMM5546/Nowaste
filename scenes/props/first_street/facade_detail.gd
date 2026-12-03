extends Node3D
## Whole-facade LOD keeps authored lettering and large openings intact at distance.

enum Detail { AUTO, CLOSE, DISTANCE }

@export var switch_distance: float = 17.0
@export var hysteresis: float = 1.0
@export var center_height: float = 2.60

@onready var close_meshes: Node3D = $Close
@onready var distance_meshes: Node3D = $Distance

var detail_override: Detail = Detail.AUTO


func _process(_delta: float) -> void:
    if detail_override != Detail.AUTO:
        return
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return
    var center := to_global(Vector3(0, center_height, 0))
    var transition := switch_distance - hysteresis if distance_meshes.visible else switch_distance + hysteresis
    _set_distance_mesh(camera.global_position.distance_to(center) > transition)


func set_review_detail(detail: Detail) -> void:
    detail_override = detail
    if detail_override != Detail.AUTO:
        _set_distance_mesh(detail_override == Detail.DISTANCE)


func _set_distance_mesh(enabled: bool) -> void:
    close_meshes.visible = not enabled
    distance_meshes.visible = enabled
