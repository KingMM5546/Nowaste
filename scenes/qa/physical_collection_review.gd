extends Node3D
## Isolated art review using the authored litter anchors and recycler intake.

const LITTER := {
    "Pinch": preload("res://scenes/props/litter/litter_food_wrapper.tscn"),
    "Wrap": preload("res://scenes/props/litter/litter_plastic_bottle.tscn"),
    "Support": preload("res://scenes/props/litter/litter_refuse_bag.tscn"),
    "Grabber": preload("res://scenes/props/litter/litter_crushed_can.tscn"),
}
const FPS := 30.0
const SHOTS := [
    ["01-pinch-contact", "Pinch", "PickupPinch", 10],
    ["02-wrap-carry", "Wrap", "CarryWrap", 9],
    ["03-heavy-support", "Support", "CarrySupport", 12],
    ["04-harness-cradle", "Harness", "HarnessStow", 12],
    ["05-grabber-contact", "Grabber", "ToolGrab", 15],
    ["06-intake-offer", "Feed", "FeedWrap", 13],
    ["07-intake-release", "Feed", "FeedWrap", 18],
]

@onready var _eye: Camera3D = $Eye
@onready var _kit: Node3D = $Eye/Kit
@onready var _recycler: Node3D = $Recycler
@onready var _intake: Marker3D = $Recycler/IntakeThreshold

var _item: Node3D
var _grip_offset: Transform3D
var _busy := false
var _home: Transform3D
var _default_recycler: Transform3D


func _ready() -> void:
    _home = _eye.transform
    _default_recycler = _recycler.transform
    _kit.hands_player.play(&"Idle")
    var args := OS.get_cmdline_user_args()
    if "--check-collection-art" in args:
        _check_art.call_deferred()
    if "--collection-motion" in args:
        _record_motion.call_deferred()
    if "--collection-profile" in args:
        _profile.call_deferred()
    for arg in args:
        if arg.begins_with("--collection-shots="):
            _capture.call_deferred(arg.trim_prefix("--collection-shots="))


func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo or _busy:
        return
    match event.keycode:
        KEY_1: _pickup_cycle("Pinch", 10, 8)
        KEY_2: _pickup_cycle("Wrap", 12, 8)
        KEY_3: _pickup_cycle("Support", 15, 12)
        KEY_4: _harness_cycle()
        KEY_5: _tool_cycle()
        KEY_6: _feed_cycle()
        KEY_SPACE: _jump_cycle()
        KEY_L:
            $DayKey.visible = not $DayKey.visible
            $Environment.environment.ambient_light_energy = 0.67 if $DayKey.visible else 0.30


func _reset(mode: String) -> void:
    if is_instance_valid(_item):
        _item.free()
    _item = null
    _eye.transform = _home
    _recycler.transform = _default_recycler
    _kit.transform = Transform3D.IDENTITY
    _kit.harness.visible = mode == "Harness"
    _kit.grabber.visible = mode == "Grabber"
    _kit.harness_player.play(&"HarnessReady")
    _kit.grabber_player.play(&"GrabberReady")


func _new_item(kind: String) -> void:
    _item = LITTER[kind].instantiate()
    add_child(_item)
    _grip_offset = (_item.get_node("GripAnchor") as Marker3D).transform.affine_inverse()
    _item.get_node("PickupCollider").free()


func _attach(socket: Node3D) -> void:
    _item.reparent(socket, false)
    _item.transform = _grip_offset


func _clip(player: AnimationPlayer, name: String, at: float = 0.0) -> void:
    player.play(name)
    player.seek(at / FPS, true)


func _clip_clock(player: AnimationPlayer, frame: float) -> void:
    while is_instance_valid(player) and player.is_playing() and player.current_animation_position < frame / FPS:
        await get_tree().process_frame


func _sample(player: AnimationPlayer, name: String, frame: float) -> void:
    _clip(player, name, frame)
    player.pause()
    await get_tree().process_frame


func _prepare_pickup(style: String, contact: int) -> void:
    _new_item(style)
    await _sample(_kit.hands_player, "Pickup" + style, contact)
    var socket: Marker3D = _kit.socket("Socket" + style + "_R")
    _item.global_transform = socket.global_transform * _grip_offset


func _pickup_cycle(style: String, contact: int, release: int) -> void:
    _busy = true
    _reset(style)
    await _prepare_pickup(style, contact)
    _clip(_kit.hands_player, "Pickup" + style)
    await _clip_clock(_kit.hands_player, contact)
    _attach(_kit.socket("Socket" + style + "_R"))
    await _kit.hands_player.animation_finished
    var legs := create_tween()
    legs.tween_property(_kit, "position", Vector3(0.007, 0.017, -0.008), 0.16)
    legs.tween_property(_kit, "position", Vector3(-0.008, -0.012, 0.006), 0.22)
    legs.tween_property(_kit, "position", Vector3.ZERO, 0.16)
    _clip(_kit.hands_player, "Carry" + style)
    await get_tree().create_timer(0.88).timeout
    _clip(_kit.hands_player, "Release" + style)
    await _clip_clock(_kit.hands_player, release)
    _item.reparent(self)
    var drop := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    drop.tween_property(_item, "position:y", 0.013, 0.42)
    await _kit.hands_player.animation_finished
    _clip(_kit.hands_player, "Idle")
    _busy = false


func _harness_cycle() -> void:
    _busy = true
    _reset("Harness")
    _new_item("Wrap")
    _attach(_kit.socket(&"SocketWrap_R"))
    await _sample(_kit.hands_player, "HarnessStow", 12)
    await _sample(_kit.harness_player, "HarnessLatch", 12)
    var cradle: Marker3D = _kit.socket(&"SocketHarness")
    var palm: Marker3D = _kit.socket(&"SocketWrap_R")
    _kit.harness.global_position += palm.global_position - cradle.global_position
    _clip(_kit.hands_player, "HarnessStow")
    _clip(_kit.harness_player, "HarnessLatch")
    await _clip_clock(_kit.hands_player, 12)
    _item.reparent(cradle)
    var settle := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    settle.tween_property(_item, "transform", _grip_offset, 0.12)
    await _kit.hands_player.animation_finished
    _clip(_kit.hands_player, "Walk")
    _clip(_kit.harness_player, "HarnessWalk")
    _busy = false


func _tool_cycle() -> void:
    _busy = true
    _reset("Grabber")
    _new_item("Grabber")
    await _sample(_kit.hands_player, "ToolGrab", 12)
    var socket: Marker3D = _kit.socket(&"SocketJaw")
    _item.global_transform = socket.global_transform * _grip_offset
    _clip(_kit.grabber_player, "GrabberClose")
    _clip(_kit.hands_player, "ToolGrab")
    await _clip_clock(_kit.hands_player, 12)
    _attach(socket)
    await _kit.hands_player.animation_finished
    await get_tree().create_timer(0.38).timeout
    _clip(_kit.grabber_player, "GrabberOpen")
    _clip(_kit.hands_player, "ToolRelease")
    await _clip_clock(_kit.hands_player, 11)
    _item.reparent(self)
    var drop := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    drop.tween_property(_item, "position:y", 0.012, 0.49)
    await _kit.hands_player.animation_finished
    _clip(_kit.hands_player, "ToolReady")
    _busy = false


func _align_feed() -> void:
    _eye.rotation_degrees.x = -24.0
    await _sample(_kit.hands_player, "FeedWrap", 15)
    var palm: Marker3D = _kit.socket(&"SocketWrap_R")
    # Move the review equipment to the authored reach. Live integration aligns the reach to the station.
    var tray := Vector3(0.0, 0.23, -0.075)
    _recycler.global_position += palm.global_position - _intake.to_global(tray)


func _feed_cycle() -> void:
    _busy = true
    _reset("Feed")
    _new_item("Wrap")
    _attach(_kit.socket(&"SocketWrap_R"))
    await _align_feed()
    _clip(_kit.hands_player, "FeedWrap")
    await _clip_clock(_kit.hands_player, 15)
    _item.reparent(_intake)
    var feed := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
    feed.tween_property(_item, "position", Vector3(0.0, 0.12, 0.31), 0.58)
    feed.tween_callback(_item.hide)
    await _kit.hands_player.animation_finished
    _clip(_kit.hands_player, "Idle")
    _busy = false


func _jump_cycle() -> void:
    _busy = true
    _clip(_kit.hands_player, "ToolJumpLand" if _kit.grabber.visible else "JumpLand")
    if _kit.harness.visible:
        _clip(_kit.harness_player, "HarnessJumpLand")
    await _kit.hands_player.animation_finished
    _clip(_kit.hands_player, "ToolReady" if _kit.grabber.visible else "Idle")
    _busy = false


func _record_motion() -> void:
    $Instructions.hide()
    await _pickup_cycle("Pinch", 10, 8)
    await _pickup_cycle("Support", 15, 12)
    await _harness_cycle()
    await get_tree().create_timer(0.72).timeout
    await _jump_cycle()
    await _tool_cycle()
    _clip(_kit.hands_player, "ToolWalk")
    await get_tree().create_timer(0.70).timeout
    await _feed_cycle()
    await get_tree().create_timer(0.25).timeout
    print("COLLECTION_MOTION_OK")
    get_tree().quit()


func _profile() -> void:
    _busy = true
    $Instructions.hide()
    for kit_visible in [false, true]:
        _kit.visible = kit_visible
        _kit.harness.visible = kit_visible
        _clip(_kit.hands_player, "CarrySupport")
        _clip(_kit.harness_player, "HarnessWalk")
        for frame in 30:
            await RenderingServer.frame_post_draw
        var total_draws := 0.0
        var total_primitives := 0.0
        var start := Time.get_ticks_usec()
        for frame in 90:
            await RenderingServer.frame_post_draw
            total_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
            total_primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
        var average_ms := (Time.get_ticks_usec() - start) / 90000.0
        print("COLLECTION_PROFILE visible=%s %.2f ms/frame %.1f fps %.0f draws %.0f primitives" %
                [kit_visible, average_ms, 1000.0 / average_ms, total_draws / 90.0, total_primitives / 90.0])
    get_tree().quit()


func _capture(directory: String) -> void:
    _busy = true
    $Instructions.hide()
    DirAccess.make_dir_recursive_absolute(directory)
    for shot: Array in SHOTS:
        var mode: String = shot[1]
        _reset(mode)
        var style := "Wrap" if mode == "Feed" or mode == "Harness" else mode
        _new_item(style)
        if mode == "Feed":
            await _align_feed()
        if mode == "Harness":
            _clip(_kit.harness_player, "HarnessLatch", 12)
            _kit.harness_player.pause()
        if mode == "Grabber":
            _clip(_kit.grabber_player, "GrabberClose", 15)
            _kit.grabber_player.pause()
        await _sample(_kit.hands_player, shot[2], shot[3])
        var target: Marker3D = _kit.socket(&"SocketWrap_R")
        if mode == "Pinch" or mode == "Support":
            target = _kit.socket("Socket" + style + "_R")
        if mode == "Harness":
            target = _kit.socket(&"SocketHarness")
        if mode == "Grabber":
            target = _kit.socket(&"SocketJaw")
        _attach(target)
        if shot[0] == "07-intake-release":
            _item.reparent(_intake)
            _item.position = Vector3(-0.012, 0.060, 0.10)
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        var err := image.save_png(directory.path_join(shot[0] + ".png"))
        if err != OK:
            push_error("Cannot save collection image: %s" % err)
            get_tree().quit(1)
            return
        print("COLLECTION_CAPTURE %s %s %s" % [shot[0], image.get_size(), RenderingServer.get_video_adapter_name()])
    get_tree().quit()


func _check_art() -> void:
    for family in ["Pinch", "Wrap", "Support"]:
        for prefix in ["Pickup", "Carry", "Release", "Feed"]:
            if not _kit.hands_player.has_animation(prefix + family):
                _fail("missing clip %s%s" % [prefix, family])
                return
    for check in [[_kit.hands_player, "JumpLand", 28], [_kit.harness_player, "HarnessLatch", 21],
            [_kit.grabber_player, "GrabberClose", 26], [_kit.grabber_player, "GrabberOpen", 20]]:
        if not check[0].has_animation(check[1]) or absf(check[0].get_animation(check[1]).length - check[2] / FPS) > 0.04:
            _fail("wrong clip or duration: %s" % check[1])
            return
    for socket_name in ["SocketPinch_R", "SocketWrap_R", "SocketSupport_R", "SocketSupport_L",
            "SocketTool_R", "SocketHarness", "SocketJaw"]:
        var socket: Marker3D = _kit.socket(socket_name)
        if socket == null or not is_equal_approx(socket.global_basis.determinant(), 1.0):
            _fail("missing/skewed socket %s" % socket_name)
            return
    await _prepare_pickup("Wrap", 12)
    var palm: Marker3D = _kit.socket(&"SocketWrap_R")
    _attach(palm)
    var contact := palm.global_position
    await _sample(_kit.hands_player, "PickupWrap", 26)
    var item_anchor: Marker3D = _item.get_node("GripAnchor")
    if contact.distance_to(palm.global_position) < 0.08 or not item_anchor.global_transform.is_equal_approx(palm.global_transform):
        _fail("held item failed to follow the animated socket")
        return
    _item.reparent(self)
    var released := item_anchor.global_transform
    await _sample(_kit.hands_player, "ReleaseWrap", 17)
    if not item_anchor.global_transform.is_equal_approx(released):
        _fail("released object moved with the hand")
        return
    print("COLLECTION_ART_OK: clip import, socket handedness, contact, follow, release")
    get_tree().quit()


func _fail(reason: String) -> void:
    push_error("COLLECTION_ART_FAIL: " + reason)
    get_tree().quit(1)
