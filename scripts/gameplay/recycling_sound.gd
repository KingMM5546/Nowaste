extends Node3D
## Maps custody and machine contact events to original first-shift Foley.

const ROOT := "res://assets/audio/first_shift/"
const MACHINE := {
    "intake_latch": -1.0,
    "roller_press_cycle": -2.0,
    "processed_output": 0.0,
    "return_slot": -2.0,
}

var _streams := {}
var _takes := {}


func _exit_tree() -> void:
    for emitter in get_children():
        emitter.stop()
        emitter.stream = null
    _streams.clear()


func play_cue(cue: StringName, position: Vector3, kind := "") -> void:
    if cue == "pickup" or cue == "drop":
        var key := kind + "/" + String(cue)
        var take: int = _takes.get(key, 0)
        _takes[key] = take + 1
        var variant := "a" if take % 2 == 0 else "b"
        var path := "litter/%s_%s_%s.wav" % [kind, cue, variant]
        _play(path, -3.0 if cue == "pickup" else -2.0, position, cue == "drop")
    elif MACHINE.has(cue):
        _play("machine/%s.wav" % cue, MACHINE[cue], position, true)
    elif cue == "wallet_credit":
        _play("transactions/wallet_credit.wav", -1.0, position, false)
    elif cue == "harness_equip":
        _play("equipment/harness_equip.wav", -2.0, position, true)


func _play(path: String, level: float, position: Vector3, spatial: bool) -> void:
    if not _streams.has(path):
        _streams[path] = load(ROOT + path)
    var stream := _streams[path] as AudioStream
    if stream == null:
        push_error("Missing recycling cue: " + path)
        return
    if spatial:
        var source := AudioStreamPlayer3D.new()
        source.stream = stream
        source.volume_db = level
        source.max_distance = 16.0
        add_child(source)
        source.global_position = position
        source.finished.connect(source.queue_free)
        source.play()
    else:
        var source := AudioStreamPlayer.new()
        source.stream = stream
        source.volume_db = level
        add_child(source)
        source.finished.connect(source.queue_free)
        source.play()
