extends CanvasLayer
## Binds the existing Eli hub markers to the bench and skills notebook.

enum Page { BENCH, NOTEBOOK }

const Loop := preload("res://scripts/gameplay/collection_loop.gd")
const Station := preload("res://scripts/gameplay/hub_station.gd")

@export var collection_path: NodePath
@export var bench_path: NodePath
@export var notebook_path: NodePath

@onready var _loop := get_node(collection_path) as Loop
@onready var _overlay: Control = $Overlay
@onready var _title: Label = %Title
@onready var _kit: Label = %Kit
@onready var _description: Label = %Description
@onready var _wallet: Label = %Wallet
@onready var _status: Label = %Status
@onready var _buy: Button = %Buy
@onready var _close: Button = %Close

var _page := Page.BENCH
var _prior_pause := false
var _prior_mouse := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
    _make_station(get_node(bench_path), "Upgrade bench", Page.BENCH)
    _make_station(get_node(notebook_path), "Read skills notebook", Page.NOTEBOOK)
    _buy.pressed.connect(_purchase)
    _close.pressed.connect(_dismiss)


func _make_station(marker: Marker3D, caption: String, page: Page) -> void:
    var target := Station.new()
    target.name = "Interaction"
    target.caption = caption
    target.used.connect(_present.bind(page))
    marker.add_child.call_deferred(target)


func _input(event: InputEvent) -> void:
    if not _overlay.visible or not event is InputEventKey or not event.pressed:
        return
    match event.keycode:
        KEY_ESCAPE, KEY_F10:
            get_viewport().set_input_as_handled()
            if event.keycode == KEY_ESCAPE and not event.echo:
                _dismiss()
        KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
            get_viewport().set_input_as_handled()
            if event.echo:
                return
            if _buy.visible and not _buy.disabled and not _buy.has_focus():
                _buy.grab_focus()
            else:
                _close.grab_focus()


func _present(page: Page) -> void:
    if _overlay.visible:
        return
    _page = page
    _prior_pause = get_tree().paused
    _prior_mouse = Input.mouse_mode
    get_tree().paused = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _refresh()
    _overlay.show()
    if _buy.visible and not _buy.disabled:
        _buy.grab_focus()
    else:
        _close.grab_focus()


func _refresh() -> void:
    var equipped := _loop.carry_harness_equipped
    var cost := Loop.HARNESS_COST
    _wallet.text = "Wallet  ·  %s" % Loop.format_credits(_loop.credits)
    if _page == Page.BENCH:
        _title.text = "Eli’s upgrade bench"
        _kit.text = "Carry harness"
        _description.text = "Carry 2 pieces per trip. RECLAIM-01 still processes one piece at a time."
        _buy.text = "Buy & equip  ·  %d credits" % cost
        _buy.visible = not equipped
        _buy.disabled = _loop.credits < cost or equipped
        if equipped:
            _status.text = "Equipped  ·  Carry capacity 2"
        elif _buy.disabled:
            _status.text = "Earn %d more to equip" % (cost - _loop.credits)
        else:
            _status.text = "Carry capacity  ·  1 → 2"
    else:
        _title.text = "Skills notebook"
        _kit.text = "Carry harness equipped  ·  2 items" if equipped else "Starter gloves  ·  1 item"
        _description.text = "Next milestone\nBring two pieces to RECLAIM-01 in one trip." if equipped else (
            "Next milestone\nEarn %d recycling credits and equip the carry harness at the bench." % cost)
        _status.text = ""
        _buy.hide()


func _purchase() -> void:
    if not _overlay.visible or _page != Page.BENCH:
        return
    var result := _loop.buy_carry_harness()
    _refresh()
    if result == Loop.PurchaseResult.EQUIPPED:
        _close.grab_focus()


func _dismiss() -> void:
    _overlay.hide()
    get_viewport().gui_release_focus()
    _restore_input()


func _exit_tree() -> void:
    if is_instance_valid(_overlay) and _overlay.visible:
        _restore_input()


func _restore_input() -> void:
    get_tree().paused = _prior_pause
    Input.mouse_mode = _prior_mouse
