extends CharacterBody3D
## A review-only first-person camera controller; not the future player/gameplay controller.

const WALK_SPEED: float = 5.0
const FAST_SPEED: float = 7.2
const MOUSE_SENSITIVITY: float = 0.0018
const GRAVITY: float = 19.6
const JUMP_SPEED: float = 4.8
const SPAWN: Vector3 = Vector3(-6.2, 0.03, 36.0)

@onready var eye: Camera3D = $Camera3D
var pitch: float = 0.0
var _jump_requested := false

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var controls_help := get_node_or_null("../ReviewHUD/BottomLeft") as Label
    if controls_help != null:
        controls_help.text = "WASD  WALK    SHIFT  FAST    SPACE  JUMP    N  NIGHT    R  RESET    ESC  CURSOR"

func _exit_tree() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
    if what == NOTIFICATION_PAUSED:
        _jump_requested = false

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
        pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-82.0), deg_to_rad(82.0))
        eye.rotation.x = pitch
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            get_viewport().gui_release_focus()
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE:
            _jump_requested = false
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.physical_keycode == KEY_SPACE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            _jump_requested = is_on_floor()
            get_viewport().set_input_as_handled()
        elif event.keycode == KEY_N and get_parent().has_method("toggle_review_lighting"):
            get_parent().call("toggle_review_lighting")
        elif event.keycode == KEY_R:
            _jump_requested = false
            global_position = SPAWN
            velocity = Vector3.ZERO
            rotation.y = 0.0
            pitch = 0.0
            eye.rotation.x = 0.0

func _physics_process(delta: float) -> void:
    var axis: Vector3 = Vector3.ZERO
    if Input.is_physical_key_pressed(KEY_W):
        axis.z -= 1.0
    if Input.is_physical_key_pressed(KEY_S):
        axis.z += 1.0
    if Input.is_physical_key_pressed(KEY_A):
        axis.x -= 1.0
    if Input.is_physical_key_pressed(KEY_D):
        axis.x += 1.0

    var direction: Vector3 = (global_transform.basis * axis).normalized()
    var current_speed: float = FAST_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
    velocity.x = direction.x * current_speed
    velocity.z = direction.z * current_speed
    if is_on_floor():
        velocity.y = JUMP_SPEED if _jump_requested and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else -0.25
    else:
        velocity.y -= GRAVITY * delta
    _jump_requested = false
    move_and_slide()
