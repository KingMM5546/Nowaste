extends RefCounted
## Shared presentation tokens and native-control styling for first-shift interfaces.

const INK := Color("#101a19")
const PANEL := Color("#152321")
const EDGE := Color("#3d5149")
const TEXT := Color("#f5f2e5")
const MUTED := Color("#bac8bd")
const AMBER := Color("#ffbf74")
const MINT := Color("#a9e0a9")
const PAPER := Color("#eee6cc")
const PAPER_INK := Color("#253b33")
const PAPER_MUTED := Color("#475a4f")

static func surface(fill: Color, border: Color, radius := 8, inset := Vector2(14, 9)) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(1 if border.a > 0.0 else 0)
    style.set_corner_radius_all(radius)
    style.content_margin_left = inset.x
    style.content_margin_right = inset.x
    style.content_margin_top = inset.y
    style.content_margin_bottom = inset.y
    return style


static func heading_font() -> FontVariation:
    var font := FontVariation.new()
    font.base_font = ThemeDB.fallback_font
    font.variation_embolden = 0.65
    return font


static func theme() -> Theme:
    var result := Theme.new()
    result.default_font_size = 16
    result.set_color("font_color", "Label", TEXT)
    result.set_stylebox("panel", "PanelContainer", surface(PANEL, EDGE))
    for kind: String in ["Button", "OptionButton"]:
        result.set_stylebox("normal", kind, surface(Color("#20342e"), EDGE))
        result.set_stylebox("hover", kind, surface(Color("#304b3d"), Color("#749383")))
        result.set_stylebox("pressed", kind, surface(Color("#192923"), AMBER))
        result.set_stylebox("disabled", kind, surface(Color("#24302b"), EDGE))
        var focus := surface(Color.TRANSPARENT, AMBER, 8)
        focus.set_border_width_all(2)
        focus.draw_center = false
        result.set_stylebox("focus", kind, focus)
        for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
            result.set_color(state, kind, TEXT)
        result.set_color("font_disabled_color", kind, MUTED)
    result.set_type_variation("PurchaseButton", "Button")
    result.set_stylebox("normal", "PurchaseButton", surface(AMBER, Color.TRANSPARENT))
    result.set_stylebox("hover", "PurchaseButton", surface(Color("#ffd6a0"), Color.TRANSPARENT))
    result.set_stylebox("pressed", "PurchaseButton", surface(Color("#d69a5c"), Color.TRANSPARENT))
    var purchase_focus := surface(Color.TRANSPARENT, TEXT, 8)
    purchase_focus.set_border_width_all(2)
    purchase_focus.set_expand_margin_all(3.0)
    purchase_focus.draw_center = false
    result.set_stylebox("focus", "PurchaseButton", purchase_focus)
    for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        result.set_color(state, "PurchaseButton", INK)
    result.set_font("font", "PurchaseButton", heading_font())
    return result


static func label(value: String, size_px: int, color := TEXT, strong := false) -> Label:
    var control := Label.new()
    control.text = value
    control.add_theme_font_size_override("font_size", size_px)
    control.add_theme_color_override("font_color", color)
    if strong:
        control.add_theme_font_override("font", heading_font())
    control.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return control


static func caption(value: String, color := MUTED) -> Label:
    var control := label(value, 12, color, true)
    var font := control.get_theme_font("font") as FontVariation
    font.spacing_glyph = 1
    return control


static func stack(gap: int) -> VBoxContainer:
    var control := VBoxContainer.new()
    control.add_theme_constant_override("separation", gap)
    control.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return control


static func row(gap: int) -> HBoxContainer:
    var control := HBoxContainer.new()
    control.add_theme_constant_override("separation", gap)
    control.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return control
