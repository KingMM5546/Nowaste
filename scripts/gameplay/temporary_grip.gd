extends Node3D
## Review glove with an authored grip origin. The final hand rig can supply the same socket.

var cuff_color := Color("#d18646")


func _ready() -> void:
    var rubber := _material(Color("#303b43"))
    var palm := _material(Color("#4d5960"))
    var cuff := _material(cuff_color)
    _capsule(Vector3(0.31, -0.35, 0.22), Vector3(0.066, -0.074, 0.08), 0.054, rubber)
    _capsule(Vector3(0.14, -0.16, 0.128), Vector3(0.102, -0.113, 0.106), 0.055, cuff)
    _capsule(Vector3(0.074, -0.087, 0.071), Vector3(0.013, -0.020, 0.022), 0.047, palm)
    _capsule(Vector3(0.043, 0.005, 0.033), Vector3(0.002, 0.012, -0.012), 0.013, rubber)
    for index in 3:
        var x := -0.028 + index * 0.019
        _capsule(Vector3(x, -0.044, 0.024), Vector3(x, -0.019, -0.026), 0.011, rubber)


func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.82
    return material


func _capsule(a: Vector3, b: Vector3, radius: float, material: StandardMaterial3D) -> void:
    var capsule := CapsuleMesh.new()
    capsule.radius = radius
    capsule.height = a.distance_to(b) + radius * 2.0
    capsule.radial_segments = 12
    capsule.rings = 4
    capsule.material = material
    var part := MeshInstance3D.new()
    part.mesh = capsule
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    part.position = (a + b) * 0.5
    part.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
    add_child(part)
