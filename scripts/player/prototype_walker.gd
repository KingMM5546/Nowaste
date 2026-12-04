extends CharacterBody3D
## A review-only first-person camera controller; not the future player/gameplay controller.

const WALK_SPEED: float = 5.0
const FAST_SPEED: float = 7.2
const MOUSE_SENSITIVITY: float = 0.0018
const GRAVITY: float = 19.6
const JUMP_SPEED: float = 4.8
const STEP_HEIGHT := 0.25
const LANDING_MIN_SPEED := 2.6
const LANDING_DAMPING := 17.0
const LANDING_MAX_DIP := 0.024
const GroundSteps := preload("res://scripts/player/ground_steps.gd")
const SPAWN: Vector3 = Vector3(-6.2, 0.03, 36.0)

@export_range(0.0, 1.0) var landing_motion_scale := 1.0

@onready var eye: Camera3D = $Camera3D
@onready var _eye_height := eye.position.y
var pitch: float = 0.0
var _jump_requested := false
var _step_supported := false
var _step_offset := 0.0
var _landing_offset := 0.0
var _landing_velocity := 0.0

func _ready() -> void:
    floor_snap_length = STEP_HEIGHT + safe_margin
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var controls_help := get_node_or_null("../ReviewHUD/BottomLeft") as Label
    if controls_help != null:
        controls_help.text = "WASD  WALK    SHIFT  FAST    SPACE  JUMP    N  NIGHT    R  RESET    ESC  CURSOR"

func _exit_tree() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
    if what == NOTIFICATION_PAUSED:
        if is_node_ready():
            _clear_camera_motion()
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
            _jump_requested = is_walk_grounded()
            get_viewport().set_input_as_handled()
        elif event.keycode == KEY_N and get_parent().has_method("toggle_review_lighting"):
            get_parent().call("toggle_review_lighting")
        elif event.keycode == KEY_R:
            _clear_camera_motion()
            _jump_requested = false
            _step_supported = false
            global_position = SPAWN
            velocity = Vector3.ZERO
            rotation.y = 0.0
            pitch = 0.0
            eye.rotation.x = 0.0

func is_walk_grounded() -> bool:
    return is_on_floor() or _step_supported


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
    var was_grounded := is_walk_grounded()
    var previous_height := global_position.y
    _step_supported = false
    var jumping := was_grounded and _jump_requested and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    if was_grounded:
        velocity.y = JUMP_SPEED if jumping else -0.25
        if not jumping:
            var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
            var lift := GroundSteps.lift_for(self, motion, STEP_HEIGHT)
            if lift > 0.0:
                global_position.y += lift
    else:
        velocity.y -= GRAVITY * delta
    _jump_requested = false
    var downward_speed := -velocity.y
    move_and_slide()
    if was_grounded and not jumping:
        if not is_on_floor():
            _step_supported = GroundSteps.follow_support(self)
            if _step_supported:
                velocity.y = 0.0
        var height_change := global_position.y - previous_height
        if is_walk_grounded() and absf(height_change) > 0.035:
            _step_offset = clampf(_step_offset - height_change, -STEP_HEIGHT, STEP_HEIGHT)
    elif not was_grounded and is_on_floor() and downward_speed > LANDING_MIN_SPEED:
        var impulse := minf(downward_speed * 0.17, 0.95) * landing_motion_scale
        _landing_velocity = maxf(_landing_velocity - impulse, -0.95)


func _process(delta: float) -> void:
    if _step_offset == 0.0 and _landing_offset == 0.0 and _landing_velocity == 0.0:
        return
    _step_offset *= exp(-16.0 * delta)
    if absf(_step_offset) < 0.0002:
        _step_offset = 0.0

    # Exact critically damped spring toward the authored camera height.
    var term := _landing_velocity + LANDING_DAMPING * _landing_offset
    var decay := exp(-LANDING_DAMPING * delta)
    _landing_offset = clampf((_landing_offset + term * delta) * decay, -LANDING_MAX_DIP, 0.0)
    _landing_velocity = (_landing_velocity - LANDING_DAMPING * term * delta) * decay
    if (absf(_landing_offset) < 0.0001 and absf(_landing_velocity) < 0.002) or landing_motion_scale == 0.0:
        _landing_offset = 0.0
        _landing_velocity = 0.0
    eye.position.y = _eye_height + _step_offset + _landing_offset


func _clear_camera_motion() -> void:
    _step_offset = 0.0
    _landing_offset = 0.0
    _landing_velocity = 0.0
    eye.position.y = _eye_height
