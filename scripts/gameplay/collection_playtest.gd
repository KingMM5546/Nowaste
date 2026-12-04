extends Node3D
## Reuse the main game's collection loop with closely spaced review placements.

const Loop := preload("res://scripts/gameplay/collection_loop.gd")

@export var fixture_points := PackedVector3Array([
    Vector3(-7.13, 0.0, -25.4),
    Vector3(-7.12, 0.0, -23.2),
    Vector3(-7.12, 0.0, -26.6),
    Vector3(-7.10, 0.0, -30.9),
    Vector3(-7.10, 0.0, -33.2),
    Vector3(-7.07, 0.0, -35.0),
])


func _enter_tree() -> void:
    var loop := get_node("Street/CollectionLoop") as Loop
    loop.spawn_points = fixture_points


func _ready() -> void:
    var player := $Street/FirstStreet/Player as CharacterBody3D
    player.global_position = Vector3(-6.2, 0.03, -25.0)
    player.velocity = Vector3.ZERO
