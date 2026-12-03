extends Node3D
## Procedural renderer fixture. The same vertices are shared by all index-only LODs.

const RING_STEPS := 96
const TUBE_STEPS := 24

@onready var camera: Camera3D = $Camera
@onready var reference: MeshInstance3D = $ReferenceNoLOD

var lod_instances: Array[MeshInstance3D] = []


func _ready() -> void:
    var amber := StandardMaterial3D.new()
    amber.albedo_color = Color("#eca04b")
    amber.metallic = 0.25
    amber.roughness = 0.45
    var rotor := _make_rotor()
    rotor.surface_set_material(0, amber)

    _add_rotor(rotor, Vector3(-2.2, 1.27, -5.7))
    _add_rotor(rotor, Vector3(0.4, 1.27, -13.8))
    for row in range(4):
        for column in range(5):
            _add_rotor(rotor, Vector3((column - 2) * 3.6, 1.27, -24.0 - row * 5.0))


func _add_rotor(mesh: ArrayMesh, location: Vector3) -> void:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = location
    add_child(instance)
    lod_instances.append(instance)


func _make_rotor() -> ArrayMesh:
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    for ring in range(RING_STEPS):
        var theta := TAU * ring / RING_STEPS
        var radial := Vector3(cos(theta), sin(theta), 0.0)
        var cog_radius := 0.95 + 0.105 * cos(theta * 6.0)
        for tube in range(TUBE_STEPS):
            var phi := TAU * tube / TUBE_STEPS
            var normal := radial * cos(phi) + Vector3.BACK * sin(phi)
            vertices.append(radial * cog_radius + normal * 0.245)
            normals.append(normal)

    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_INDEX] = _indices(1, 1)
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {
        0.023: _indices(2, 2),
        0.058: _indices(4, 4),
        0.115: _indices(8, 6),
    })
    return mesh


func _indices(ring_step: int, tube_step: int) -> PackedInt32Array:
    var indices := PackedInt32Array()
    for ring in range(0, RING_STEPS, ring_step):
        var next_ring := (ring + ring_step) % RING_STEPS
        for tube in range(0, TUBE_STEPS, tube_step):
            var next_tube := (tube + tube_step) % TUBE_STEPS
            var a := ring * TUBE_STEPS + tube
            var b := next_ring * TUBE_STEPS + tube
            var c := next_ring * TUBE_STEPS + next_tube
            var d := ring * TUBE_STEPS + next_tube
            indices.append_array(PackedInt32Array([a, d, c, a, c, b]))
    return indices
