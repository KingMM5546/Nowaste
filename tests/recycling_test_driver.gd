extends RefCounted
## Engine-backed controls for deterministic main-scene gameplay checks.
const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Item := preload("res://scripts/gameplay/recyclable_litter.gd")
const Processor := preload("res://scripts/gameplay/reclaim_processor.gd")

var tree: SceneTree
var main: Node3D
var loop: Loop
var player: CharacterBody3D
var eye: Camera3D
var failures := PackedStringArray()


func bind(owner: SceneTree, scene: Node3D) -> void:
    tree = owner
    main = scene
    loop = main.get_node("CollectionLoop")
    player = main.get_node("FirstStreet/Player")
    eye = player.get_node("Camera3D")


func ticks(count: int) -> void:
    for frame in count:
        await tree.physics_frame


func stand(point: Vector3) -> void:
    player.global_position = point
    player.velocity = Vector3.ZERO
    await ticks(4)


func near(node: Node3D) -> void:
    await stand(Vector3(signf(node.global_position.x) * 6.2, 0.04, node.global_position.z))


func point_at(item: Item) -> Vector3:
    for child in item.get_children():
        if child is CollisionShape3D:
            return child.global_position
    return item.global_position


func press_point() -> Vector3:
    return loop.processor.to_global(Vector3(0.0, 0.21, -0.064))


func return_point() -> Vector3:
    return loop.return_slot.to_global(Vector3(0.0, 0.0, 0.027))


func use(point: Vector3) -> void:
    eye.look_at(point)
    loop._use(loop._aim(loop.reach))


func take(item: Item) -> void:
    await near(item)
    use(point_at(item))
    await ticks(33)


func form(item: Item) -> void:
    await near(loop.processor)
    use(press_point())
    await ticks(ceili((loop.processor.recipe.cycle_seconds + Loop.REACH_SECONDS) * 60.0) + 4)
    expect(loop.processor.output_item() == item, "press returns the original item as output")


func return_output(item: Item) -> void:
    await take(item)
    await near(loop.return_slot)
    use(return_point())
    await ticks(40)


func label_text(path: String) -> String:
    return (loop.get_node("Hud/" + path) as Label).text


func tap(key: Key) -> void:
    for pressed in [true, false]:
        var event := InputEventKey.new()
        event.keycode = key
        event.physical_keycode = key
        event.pressed = pressed
        Input.parse_input_event(event)
        Input.flush_buffered_events()


func make_wall(point: Vector3, size: Vector3) -> StaticBody3D:
    var wall := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    wall.add_child(shape)
    wall.position = point
    main.add_child(wall)
    return wall


func expect(test: bool, purpose: String) -> void:
    if not test:
        failures.append(purpose)
