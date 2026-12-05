extends Node3D
## Camera-local visual kit. Game code owns interaction state and item transfers.

@onready var hands: Node3D = $Hands
@onready var harness: Node3D = $Harness
@onready var grabber: Node3D = $Grabber
@onready var hands_player := _player(hands)
@onready var harness_player := _player(harness)
@onready var grabber_player := _player(grabber)

var _sockets: Dictionary[StringName, Marker3D] = {}


func _ready() -> void:
    for assembly in [hands, harness, grabber]:
        var skeleton := assembly.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
        for bone in skeleton.get_bone_count():
            var bone_name := skeleton.get_bone_name(bone)
            if not bone_name.begins_with("Socket"):
                continue
            var attachment := BoneAttachment3D.new()
            attachment.name = bone_name + "BoneAttachment"
            skeleton.add_child(attachment)
            attachment.bone_name = bone_name
            var marker := Marker3D.new()
            marker.name = bone_name
            # Convert the Blender bone's +Y along its length to view-space -Z.
            marker.rotation.x = PI / 2.0
            attachment.add_child(marker)
            _sockets[bone_name] = marker
        # View models use scene lighting but avoid throwing oversized camera-local world shadows.
        for mesh in assembly.find_children("*", "MeshInstance3D", true, false):
            (mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Reparent after children finish entering the tree.
    _mount_grabber.call_deferred()
    for clip in [&"Idle", &"Walk", &"CarryPinch", &"CarryWrap", &"CarrySupport", &"ToolReady", &"ToolWalk"]:
        hands_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
    for clip in [&"HarnessReady", &"HarnessWalk"]:
        harness_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
    hands_player.play(&"Idle")
    harness_player.play(&"HarnessReady")
    grabber_player.play(&"GrabberReady")


func socket(socket_name: StringName) -> Marker3D:
    return _sockets[socket_name]


func _mount_grabber() -> void:
    grabber.reparent(socket(&"SocketTool_R"), false)
    grabber.transform = Transform3D.IDENTITY


func _player(assembly: Node3D) -> AnimationPlayer:
    return assembly.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
