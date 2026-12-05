extends ColorRect
## The equipment bench and the physical notebook use different materials and one modal shell.

const Style := preload("res://scripts/ui/shift_style.gd")
const Glyph := preload("res://scripts/ui/shift_glyph.gd")

var buy: Button
var close: Button
var kit: Label
var status: Label
var wallet: Label
var _shell: PanelContainer
var _scroll: ScrollContainer
var _shop: VBoxContainer
var _book: PanelContainer
var _book_next: Label
var _book_detail: Label
var _kit_detail: Label
var _capacity: Label
var _capacity_caption: Label
var _comparison: PanelContainer
var _open_tween: Tween


func _ready() -> void:
    color = Color("#091210bd")
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme = Style.theme()
    _shell = PanelContainer.new()
    _shell.name = "ModalCard"
    add_child(_shell)

    var layout := Style.stack(14)
    _shell.add_child(layout)
    _scroll = ScrollContainer.new()
    _scroll.name = "PageScroll"
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(_scroll)
    var pages := Style.stack(0)
    pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _scroll.add_child(pages)
    _build_shop(pages)
    _build_notebook(pages)

    var footer := Style.row(10)
    layout.add_child(footer)
    buy = Button.new()
    buy.theme_type_variation = &"PurchaseButton"
    buy.custom_minimum_size.y = 44
    _named(footer, buy, "Buy")
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    footer.add_child(spacer)
    close = Button.new()
    close.text = "Close  [Esc]"
    close.custom_minimum_size.y = 42
    _named(footer, close, "Close")
    resized.connect(_fit)
    _fit()


func _build_shop(pages: Control) -> void:
    _shop = Style.stack(13)
    _shop.name = "EquipmentBench"
    pages.add_child(_shop)

    var top := Style.row(8)
    _shop.add_child(top)
    top.add_child(Glyph.new(&"tool", Style.AMBER))
    var section := Style.caption("ELI’S EQUIPMENT BENCH", Style.AMBER)
    section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(section)
    wallet = Style.label("", 15, Style.TEXT, true)
    wallet.add_theme_stylebox_override("normal", Style.surface(Style.INK, Style.EDGE))
    top.add_child(wallet)

    _shop.add_child(Style.label("Carry harness", 38, Style.TEXT, true))
    _shop.add_child(_paragraph("Carry two pieces of litter per trip. The recycler processes one at a time.", 16, Style.MUTED))

    var choices := Style.row(8)
    _shop.add_child(choices)
    var current := _spec(choices, false)
    _capacity_caption = _paragraph("CURRENT CAPACITY", 12, Style.MUTED, true)
    _capacity = Style.label("1 item", 23, Style.TEXT, true)
    current.add_child(_capacity_caption)
    current.add_child(_capacity)
    var comparison := _spec(choices, true)
    _comparison = comparison.get_parent()
    comparison.add_child(_paragraph("WITH CARRY HARNESS", 12, Style.MUTED, true))
    comparison.add_child(Style.label("2 items", 23, Style.MINT, true))

    status = _paragraph("", 15, Style.MINT, true)
    _named(_shop, status, "Status")


func _spec(parent: HBoxContainer, featured: bool) -> VBoxContainer:
    var plate := PanelContainer.new()
    plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    plate.add_theme_stylebox_override("panel", Style.surface(
        Color("#254039") if featured else Style.INK, Color("#628577") if featured else Style.EDGE,
        7, Vector2(12, 9)))
    parent.add_child(plate)
    var column := Style.stack(4)
    plate.add_child(column)
    return column


func _build_notebook(pages: Control) -> void:
    _book = PanelContainer.new()
    _book.name = "SkillsNotebook"
    _book.add_theme_stylebox_override("panel", Style.surface(Color("#2b4d43"), Color("#739483"), 12, Vector2(8, 8)))
    pages.add_child(_book)
    var spread := Style.row(0)
    _book.add_child(spread)

    var first := _paper(spread, true)
    var heading := Style.row(7)
    heading.add_child(Glyph.new(&"book", Style.PAPER_INK))
    heading.add_child(Style.caption("ELI’S FIELD NOTES", Style.PAPER_MUTED))
    first.add_child(heading)
    first.add_child(_paragraph("Skills notebook", 31, Style.PAPER_INK, true))
    _rule(first)
    first.add_child(Style.caption("CURRENT EQUIPMENT", Style.PAPER_MUTED))
    kit = _paragraph("", 20, Style.PAPER_INK, true)
    _named(first, kit, "Kit")
    _kit_detail = _paragraph("", 16, Style.PAPER_MUTED)
    first.add_child(_kit_detail)

    var second := _paper(spread, false)
    second.add_child(Style.caption("NEXT MILESTONE", Style.PAPER_MUTED))
    _book_next = _paragraph("", 27, Style.PAPER_INK, true)
    second.add_child(_book_next)
    _rule(second)
    _book_detail = _paragraph("", 16, Style.PAPER_INK)
    second.add_child(_book_detail)


func _paper(parent: HBoxContainer, left: bool) -> VBoxContainer:
    var plate := PanelContainer.new()
    var page := Style.surface(Style.PAPER if left else Color("#e7dbb9"), Color("#c1b184"), 8, Vector2(19, 19))
    if left:
        page.corner_radius_top_right = 0
        page.corner_radius_bottom_right = 0
    else:
        page.corner_radius_top_left = 0
        page.corner_radius_bottom_left = 0
    plate.add_theme_stylebox_override("panel", page)
    plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(plate)
    var content := Style.stack(11)
    plate.add_child(content)
    return content


func _rule(parent: Control) -> void:
    var rule := ColorRect.new()
    rule.color = Color("#a99d79")
    rule.custom_minimum_size.y = 1
    rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(rule)


func _paragraph(value: String, font_size: int, color_value: Color, strong := false) -> Label:
    var control := Style.label(value, font_size, color_value, strong)
    control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return control


func _named(parent: Node, control: Control, node_name: String) -> void:
    control.name = node_name
    parent.add_child(control)
    control.owner = get_parent()
    control.unique_name_in_owner = true


func present(bench: bool) -> void:
    _shop.visible = bench
    _book.visible = not bench
    _fit()
    _scroll.scroll_vertical = 0
    if _open_tween != null:
        _open_tween.kill()
    _shell.modulate.a = 0.0
    _open_tween = create_tween()
    _open_tween.tween_property(_shell, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC)


func show_inventory(credits: int, cost: int, capacity: int, equipped: bool, cost_text: String) -> void:
    wallet.text = "%d %s" % [credits, "credit" if credits == 1 else "credits"]
    wallet.accessibility_name = "Wallet, " + wallet.text
    _capacity.text = "%d %s" % [capacity, "item" if capacity == 1 else "items"]
    _capacity_caption.text = "CARRY CAPACITY" if equipped else "CURRENT CAPACITY"
    _comparison.visible = not equipped
    buy.text = "Buy & equip  ·  " + cost_text
    buy.visible = _shop.visible and not equipped
    buy.disabled = equipped or credits < cost
    if equipped:
        status.text = "Equipped"
    elif buy.disabled:
        status.text = "Earn %d more to equip" % (cost - credits)
    else:
        status.text = "Ready to equip"
    status.add_theme_color_override("font_color", Style.AMBER if buy.disabled and not equipped else Style.MINT)

    kit.text = "Carry harness equipped" if equipped else "Starter gloves"
    _kit_detail.text = "Carry up to %d %s at a time." % [capacity, "item" if capacity == 1 else "items"]
    if equipped:
        _book_next.text = "Make a two-item trip"
        _book_detail.text = "Carry two pieces of litter to RECLAIM-01 and feed them into the intake one at a time."
    else:
        _book_next.text = "Equip the carry harness"
        if credits >= cost:
            _book_detail.text = "You have enough credits. Visit Eli’s equipment bench to buy and equip the harness."
        else:
            _book_detail.text = "%d / %d credits available for the harness. Recycle litter to cover the rest." % [credits, cost]


func _fit() -> void:
    if _shell == null or _book == null:
        return
    var area := get_viewport_rect().size
    var desired := Vector2(830, 330) if _book.visible else Vector2(730, 396)
    _shell.size = desired.min(area - Vector2(36, 32))
    _shell.position = (area - _shell.size) * 0.5
    var panel := Style.surface(Style.PANEL, Style.EDGE, 13, Vector2(20, 15))
    panel.shadow_color = Color("#030908b8")
    panel.shadow_size = 18
    panel.shadow_offset.y = 7
    _shell.add_theme_stylebox_override("panel", panel)
