extends Node
## Player preferences and renderer application, independent of scenes and UI.

signal changed

const CONFIG_PATH := "user://graphics.cfg"
const CONFIG_VERSION := 1
const SECTION := "graphics"
const DEFAULT_PRESET := "High"
const CUSTOM := "Custom"
const PRESET_NAMES := ["Ultra", "High", "Balanced", "Performance", CUSTOM]
const OPTIONS := {
    "mesh_detail": [0.25, 1.0, 2.0, 4.0],
    "render_scale": [1.0, 0.85, 0.75, 0.67, 0.50],
    "sun_shadows": [8192, 4096, 2048, 1024],
    "antialiasing": [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED],
}
const PRESETS := {
    "Ultra": {
        "mesh_detail": 0.25, "render_scale": 1.0, "sun_shadows": 8192,
        "antialiasing": Viewport.MSAA_4X,
    },
    "High": {
        "mesh_detail": 1.0, "render_scale": 1.0, "sun_shadows": 4096,
        "antialiasing": Viewport.MSAA_2X,
    },
    "Balanced": {
        "mesh_detail": 2.0, "render_scale": 0.85, "sun_shadows": 2048,
        "antialiasing": Viewport.MSAA_DISABLED,
    },
    "Performance": {
        "mesh_detail": 4.0, "render_scale": 0.67, "sun_shadows": 1024,
        "antialiasing": Viewport.MSAA_DISABLED,
    },
}

var config_path: String = CONFIG_PATH
var preset: String:
    get:
        return _preset

var _preset := DEFAULT_PRESET
var _values: Dictionary = PRESETS[DEFAULT_PRESET].duplicate()
var _shadow_size := 0


func _ready() -> void:
    load_settings()


func get_value(option: String) -> Variant:
    return _values.get(option)


func supports_option(option: String) -> bool:
    return option in OPTIONS and (
        option in ["mesh_detail", "render_scale"]
        or RenderingServer.get_current_rendering_method() == "forward_plus"
    )


func select_preset(name: String, persist := true) -> Error:
    if name not in PRESET_NAMES:
        return ERR_INVALID_PARAMETER
    _preset = name
    if name != CUSTOM:
        _values = PRESETS[name].duplicate()
    return _commit(persist)


func set_override(option: String, value: Variant, persist := true) -> Error:
    if not supports_option(option) or not _is_valid_option(option, value):
        return ERR_INVALID_PARAMETER
    _preset = CUSTOM
    _values[option] = value
    return _commit(persist)


func restore_defaults() -> Error:
    return select_preset(DEFAULT_PRESET)


func load_settings() -> void:
    _preset = DEFAULT_PRESET
    _values = PRESETS[DEFAULT_PRESET].duplicate()
    var config := ConfigFile.new()
    var status := config.load(config_path)
    if status == OK and config.get_value(SECTION, "version", 0) == CONFIG_VERSION:
        var saved: Variant = config.get_value(SECTION, "preset", DEFAULT_PRESET)
        if saved is String and saved in PRESET_NAMES:
            _preset = saved
            if saved == CUSTOM:
                for option: String in OPTIONS:
                    var value: Variant = config.get_value(SECTION, option, _values[option])
                    if _is_valid_option(option, value):
                        _values[option] = value
            else:
                _values = PRESETS[saved].duplicate()
    _commit(false)


func _is_valid_option(option: String, value: Variant) -> bool:
    var choices: Array = OPTIONS[option]
    return typeof(value) == typeof(choices[0]) and value in choices


func _commit(persist: bool) -> Error:
    var root := get_tree().root
    root.mesh_lod_threshold = _values["mesh_detail"]
    root.scaling_3d_scale = _values["render_scale"]
    if supports_option("antialiasing"):
        root.msaa_3d = _values["antialiasing"]
    if supports_option("sun_shadows") and _shadow_size != _values["sun_shadows"]:
        _shadow_size = _values["sun_shadows"]
        RenderingServer.directional_shadow_atlas_set_size(_shadow_size, true)

    var status := _save() if persist else OK
    changed.emit()
    return status


func _save() -> Error:
    var config := ConfigFile.new()
    config.set_value(SECTION, "version", CONFIG_VERSION)
    config.set_value(SECTION, "preset", _preset)
    if _preset == CUSTOM:
        for option: String in OPTIONS:
            config.set_value(SECTION, option, _values[option])

    # Replace the saved preferences only after a complete write.
    var temporary := config_path + ".tmp"
    var status := config.save(temporary)
    if status == OK:
        status = DirAccess.rename_absolute(temporary, config_path)
    return status
