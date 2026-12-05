extends Resource
## A one-input, one-output press recipe. The physical item keeps its ledger identity.

@export var output: PackedScene
@export var output_size := Vector3(0.18, 0.08, 0.13)
@export var pressed_name := "Pressed brick"
@export_range(0.9, 12.0, 0.05) var cycle_seconds := 1.65
