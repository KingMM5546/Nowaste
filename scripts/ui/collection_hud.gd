extends CanvasLayer
## Presents game-owned amounts and interactions. No game transactions occur here.

const Style := preload("res://scripts/ui/shift_style.gd")
const Glyph := preload("res://scripts/ui/shift_glyph.gd")
const CARD := Color("#111e1df2")

var feedback: Label
var reclaim_status: Label
var payout: Label
var balance_value: Label
var carry_value: Label
var prompt_action: Label
var prompt_target: Label
var _prompt: PanelContainer
var _prompt_key: Label
var _drop: Label
var _slots: Array[ColorRect] = []
var _reticle: ColorRect
var _feedback_tween: Tween
var _payout_tween: Tween
var _state := ""


func _ready() -> void:
    _build_status()
    _build_prompt()
    feedback = _notice("Feedback", 1.0, Vector4(26, -132, 26, -132), Style.AMBER)
    reclaim_status = _notice("ReclaimStatus", 1.0, Vector4(26, -168, 26, -168), Style.TEXT)
    payout = _notice("Payout", 1.0, Vector4(26, -205, 26, -205), Style.MINT)
    feedback.hide()
    reclaim_status.hide()
    payout.hide()


func _notification(what: int) -> void:
    if what == NOTIFICATION_PAUSED:
        hide()
    elif what == NOTIFICATION_UNPAUSED:
        show()


func _build_status() -> void:
    var card := PanelContainer.new()
    card.name = "PlayerStatus"
    card.add_theme_stylebox_override("panel", Style.surface(CARD, Style.EDGE, 9, Vector2(13, 10)))
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(card, Vector2(0, 1), Vector4(24, -110, 226, -24))
    var content := Style.stack(7)
    card.add_child(content)

    var wallet := Style.row(8)
    content.add_child(wallet)
    wallet.add_child(Glyph.new(&"credit", Style.AMBER))
    wallet.add_child(Style.caption("CREDITS"))
    balance_value = Style.label("0", 24, Style.TEXT, true)
    balance_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    balance_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    wallet.add_child(balance_value)

    var carry := Style.row(8)
    content.add_child(carry)
    carry.add_child(Glyph.new(&"carry", Style.MINT))
    carry.add_child(Style.caption("CARRY"))
    var meter := Style.row(3)
    meter.size_flags_horizontal = Control.SIZE_EXPAND
    carry.add_child(meter)
    for index in 2:
        var slot := ColorRect.new()
        slot.custom_minimum_size = Vector2(8, 10)
        slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        meter.add_child(slot)
        _slots.append(slot)
    carry_value = Style.label("0 / 1", 15, Style.TEXT, true)
    carry.add_child(carry_value)
    _drop = _notice("Drop", 1.0, Vector4(-24, -28, -24, -28), Style.TEXT, 1.0)
    _drop.hide()


func _build_prompt() -> void:
    var outline := ColorRect.new()
    outline.color = Color("#0a1012d9")
    outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(outline, Vector2(0.5, 0.5), Vector4(-3, -3, 3, 3))
    _reticle = ColorRect.new()
    _reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(_reticle, Vector2(0.5, 0.5), Vector4(-1, -1, 2, 2))

    _prompt = PanelContainer.new()
    _prompt.name = "InteractionPrompt"
    _prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
    _prompt.add_theme_stylebox_override("panel", Style.surface(CARD, Style.EDGE, 7, Vector2(11, 7)))
    _place(_prompt, Vector2(0.5, 0.61), Vector4(0, 0, 0, 0))
    var line := Style.row(10)
    _prompt.add_child(line)
    _prompt_key = Style.label("E", 15, Style.INK, true)
    _prompt_key.add_theme_stylebox_override("normal", Style.surface(Style.AMBER, Color.TRANSPARENT, 4, Vector2(8, 4)))
    _prompt_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    line.add_child(_prompt_key)
    var wording := Style.stack(1)
    line.add_child(wording)
    prompt_action = Style.label("", 17, Style.TEXT, true)
    prompt_target = Style.label("", 13, Style.MUTED)
    wording.add_child(prompt_action)
    wording.add_child(prompt_target)
    show_context("", "", "")


func _notice(node_name: String, vertical: float, rect: Vector4, color: Color, horizontal := 0.0) -> Label:
    var control := Style.label("", 15, color, true)
    control.name = node_name
    control.add_theme_stylebox_override("normal", Style.surface(CARD, Style.EDGE, 6, Vector2(10, 6)))
    control.grow_vertical = Control.GROW_DIRECTION_BEGIN
    if horizontal > 0.0:
        control.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _place(control, Vector2(horizontal, vertical), rect)
    return control


func _place(control: Control, anchor: Vector2, rect: Vector4) -> void:
    add_child(control)
    control.anchor_left = anchor.x
    control.anchor_right = anchor.x
    control.anchor_top = anchor.y
    control.anchor_bottom = anchor.y
    control.offset_left = rect.x
    control.offset_top = rect.y
    control.offset_right = rect.z
    control.offset_bottom = rect.w


func bind_player(player: Node3D) -> void:
    var review_layer := player.get_parent().get_node_or_null("ReviewHUD") as CanvasLayer
    if review_layer != null:
        review_layer.hide()


func set_inventory(credits: int, count: int, capacity: int, item: String) -> void:
    var state := "%d/%d/%d/%s" % [credits, count, capacity, item]
    if state == _state:
        return
    _state = state
    balance_value.text = str(credits)
    carry_value.text = "%d / %d" % [count, capacity]
    carry_value.accessibility_name = "%d of %d carry slots occupied" % [count, capacity]
    for index in _slots.size():
        _slots[index].visible = index < capacity
        _slots[index].color = Style.MINT if index < count else Style.EDGE
    _drop.text = "Q   Drop %s" % item
    _drop.visible = not item.is_empty()


func show_context(key: String, action: String, target: String) -> void:
    if _prompt.visible == (not action.is_empty()) and _prompt_key.text == key \
            and prompt_action.text == action and prompt_target.text == target:
        return
    _prompt_key.text = key
    _prompt_key.visible = not key.is_empty()
    prompt_action.text = action
    prompt_target.text = target
    prompt_target.visible = not target.is_empty()
    _prompt.visible = not action.is_empty()
    _reticle.color = Style.AMBER if not key.is_empty() else Style.TEXT
    if _prompt.visible:
        _prompt.reset_size()


func show_feedback(message: String, duration: float) -> void:
    if _feedback_tween != null:
        _feedback_tween.kill()
    feedback.text = message
    feedback.modulate.a = 1.0
    feedback.visible = not message.is_empty()
    if not feedback.visible:
        return
    feedback.reset_size()
    _feedback_tween = create_tween()
    _feedback_tween.tween_interval(duration)
    _feedback_tween.tween_property(feedback, "modulate:a", 0.0, 0.22)
    _feedback_tween.tween_callback(feedback.hide)


func set_reclaim_status(message: String, color: Color) -> void:
    reclaim_status.text = message
    reclaim_status.add_theme_color_override("font_color", color)
    reclaim_status.visible = not message.is_empty()
    reclaim_status.reset_size()
    # Completion and its receipt share a region. Only the receipt takes space.
    if payout.visible and "Completed" in message:
        reclaim_status.hide()


func show_payout(value: String, item: String) -> void:
    if _payout_tween != null:
        _payout_tween.kill()
    reclaim_status.hide()
    payout.text = "+%s  ·  %s recycled" % [value, item]
    payout.reset_size()
    payout.modulate.a = 0.0
    payout.show()
    _payout_tween = create_tween()
    _payout_tween.tween_property(payout, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC)
    _payout_tween.tween_interval(1.9)
    _payout_tween.tween_property(payout, "modulate:a", 0.0, 0.38)
    _payout_tween.tween_callback(payout.hide)
