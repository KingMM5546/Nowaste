extends Node3D
## Standalone model and motion review. Main never instantiates this scene.

const WALK_SPEEDS := [1.80, 1.54, 1.85]
const LOOP_LENGTH := 2.9

@onready var residents := $Residents.get_children()
var walking := false
var elapsed := 0.0
var animations: Array[AnimationPlayer] = []
var valid := true

func _ready() -> void:
    for resident in residents:
        var player := resident.find_child("AnimationPlayer", true, false) as AnimationPlayer
        var skeleton := resident.find_child("Skeleton3D", true, false) as Skeleton3D
        if player == null or skeleton == null or not player.has_animation("Idle") or not player.has_animation("Walk"):
            push_error("RESIDENT_IMPORT_FAIL: %s" % resident.name)
            valid = false
            return
        for name: String in ["Idle", "Walk"]:
            var animation := player.get_animation(name)
            animation.loop_mode = Animation.LOOP_LINEAR
            if animation.track_get_key_count(0) < 2:
                push_error("RESIDENT_EMPTY_MOTION: %s %s" % [resident.name, name])
                valid = false
                return
        animations.append(player)
        print("RESIDENT_RIG ", resident.name, " bones=", skeleton.get_bone_count(),
            " idle_s=", player.get_animation("Idle").length, " walk_s=", player.get_animation("Walk").length)
    set_walk(false)

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo:
        set_walk(not walking)

func set_walk(enabled: bool) -> void:
    walking = enabled
    elapsed = 0.0
    for index in animations.size():
        var resident := residents[index] as Node3D
        resident.position.z = 0.0
        var clip := "Walk" if walking else "Idle"
        animations[index].play(clip, 0.12)
        animations[index].seek(0.09 * index, true)
    $Instructions.text = "SPACE  /  IDLE" if walking else "SPACE  /  WALK"

func _process(delta: float) -> void:
    if not walking:
        return
    elapsed += delta
    for index in animations.size():
        var resident := residents[index] as Node3D
        resident.position.z = fposmod(elapsed * WALK_SPEEDS[index] + 0.30 * index, LOOP_LENGTH) - 1.39
