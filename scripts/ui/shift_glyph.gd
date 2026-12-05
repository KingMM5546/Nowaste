extends Control
## Original UI line symbols, drawn at logical UI scale.

var symbol: StringName
var tint: Color
var pixels: int


func _init(kind: StringName = &"", color := Color.WHITE, size_px := 20) -> void:
    symbol = kind
    tint = color
    pixels = size_px
    custom_minimum_size = Vector2(pixels, pixels)
    size_flags_horizontal = SIZE_SHRINK_CENTER
    size_flags_vertical = SIZE_SHRINK_CENTER
    mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
    var scale_factor := float(pixels) / 24.0
    draw_set_transform((size - Vector2.ONE * pixels) * 0.5, 0.0, Vector2.ONE * scale_factor)
    match symbol:
        &"credit":
            draw_arc(Vector2(12, 12), 8, 0, TAU, 32, tint, 1.6, true)
            _line([Vector2(14.5, 8.5), Vector2(10.5, 8.5), Vector2(8.8, 10.2), Vector2(8.8, 13.8), Vector2(10.5, 15.5), Vector2(14.5, 15.5)])
        &"carry":
            draw_rect(Rect2(5, 9, 14, 11), tint, false, 1.6, true)
            _line([Vector2(9, 9), Vector2(9, 6), Vector2(11, 4), Vector2(13, 4), Vector2(15, 6), Vector2(15, 9)])
            draw_line(Vector2(5, 13), Vector2(19, 13), tint, 1.6, true)
        &"tool":
            _line([Vector2(17, 4), Vector2(13, 5), Vector2(10, 9), Vector2(11, 12),
                Vector2(5, 18), Vector2(6, 20), Vector2(8, 20), Vector2(14, 14), Vector2(17, 14),
                Vector2(20, 11), Vector2(20, 7), Vector2(17, 10), Vector2(14, 7), Vector2(17, 4)])
        &"book":
            _line([Vector2(12, 20), Vector2(8, 18), Vector2(4, 18), Vector2(4, 5),
                Vector2(8, 5), Vector2(12, 7), Vector2(16, 5), Vector2(20, 5), Vector2(20, 18),
                Vector2(16, 18), Vector2(12, 20), Vector2(12, 7)])


func _line(points: PackedVector2Array) -> void:
    draw_polyline(points, tint, 1.6, true)
