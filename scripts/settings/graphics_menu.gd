extends CanvasLayer
## A native-resolution, keyboard-friendly overlay shared by gameplay and the preview.

const Settings := preload("res://scripts/settings/graphics_settings.gd")
const ShiftStyle := preload("res://scripts/ui/shift_style.gd")

@export var mesh_detail_hint := "Adjusts distance-based detail on models with mesh LODs."

@onready var _settings: Settings = get_node("/root/GraphicsSettings")
@onready var launcher: Button = %SettingsButton
@onready var panel: PanelContainer = %GraphicsPanel
@onready var scroll: ScrollContainer = %OptionsScroll
@onready var preset_picker: OptionButton = %Preset
@onready var defaults: Button = %RestoreDefaults
@onready var close_button: Button = %Close
@onready var status: Label = %Status

var _pickers: Dictionary = {}
var _was_paused := false
var _previous_mouse_mode := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
    $Overlay.theme = ShiftStyle.theme()
    for label: String in Settings.PRESET_NAMES:
        preset_picker.add_item(label)
    preset_picker.item_selected.connect(_select_preset)
    _setup_picker("mesh_detail", %MeshDetail, ["Ultra", "High", "Balanced", "Performance"])
    %MeshDetail.tooltip_text = mesh_detail_hint
    %MeshDetail.accessibility_description = mesh_detail_hint
    %MeshHint.text = mesh_detail_hint
    _setup_picker("render_scale", %RenderScale, ["100%", "85%", "75%", "67%", "50%"])
    _setup_picker("sun_shadows", %SunShadows, ["Ultra", "High", "Medium", "Low"])
    _setup_picker("antialiasing", %Antialiasing, ["4× MSAA", "2× MSAA", "Off"])

    var focus_order: Array[Control] = [preset_picker]
    for picker: OptionButton in _pickers.values():
        if picker.is_visible():
            focus_order.append(picker)
    focus_order.append(defaults)
    focus_order.append(close_button)
    for index in focus_order.size():
        var control := focus_order[index]
        control.focus_next = control.get_path_to(focus_order[(index + 1) % focus_order.size()])
        control.focus_previous = control.get_path_to(focus_order[index - 1])

    launcher.pressed.connect(_open)
    close_button.pressed.connect(_close)
    defaults.pressed.connect(_restore_defaults)
    _settings.changed.connect(_refresh)
    get_viewport().size_changed.connect(_fit_panel)
    _refresh()
    _fit_panel()


func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.keycode == KEY_F10:
        if panel.visible:
            _close()
        else:
            _open()
        get_viewport().set_input_as_handled()
    elif event.keycode == KEY_ESCAPE and panel.visible:
        _close()
        get_viewport().set_input_as_handled()


func _setup_picker(option: String, picker: OptionButton, labels: Array[String]) -> void:
    _pickers[option] = picker
    picker.get_parent().visible = _settings.supports_option(option)
    for label: String in labels:
        picker.add_item(label)
    picker.item_selected.connect(_select_option.bind(option))


func _select_preset(index: int) -> void:
    _report_save(_settings.select_preset(Settings.PRESET_NAMES[index]))


func _select_option(index: int, option: String) -> void:
    _report_save(_settings.set_override(option, Settings.OPTIONS[option][index]))


func _restore_defaults() -> void:
    var result := _settings.restore_defaults()
    _report_save(result, "Defaults restored.")


func _report_save(result: Error, message := "Saved.") -> void:
    status.text = message if result == OK else "Applied for this session. Save failed."


func _refresh() -> void:
    preset_picker.select(Settings.PRESET_NAMES.find(_settings.preset))
    for option: String in _pickers:
        var picker: OptionButton = _pickers[option]
        var choices: Array = Settings.OPTIONS[option]
        picker.select(choices.find(_settings.get_value(option)))


func _fit_panel() -> void:
    var area := get_viewport().get_visible_rect().size
    var width := minf(390.0, maxf(0.0, area.x - 32.0))
    panel.offset_left = -16.0 - width
    scroll.custom_minimum_size.y = minf(274.0, maxf(40.0, area.y - 218.0))


func _open() -> void:
    _was_paused = get_tree().paused
    _previous_mouse_mode = Input.mouse_mode
    get_tree().paused = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    launcher.hide()
    status.text = ""
    panel.show()
    preset_picker.grab_focus()


func _close() -> void:
    panel.hide()
    launcher.show()
    _restore_game_input()
    if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
        launcher.grab_focus()


func _exit_tree() -> void:
    if is_instance_valid(panel) and panel.visible:
        _restore_game_input()


func _restore_game_input() -> void:
    get_tree().paused = _was_paused
    Input.mouse_mode = _previous_mouse_mode
