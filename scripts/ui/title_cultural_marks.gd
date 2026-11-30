extends RefCounted

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

class WaterlineNotchRail extends Control:
	var active_era := 0:
		set(value):
			active_era = clampi(value, 0, 2)
			queue_redraw()
	var font: Font

	func _ready() -> void:
		custom_minimum_size = Vector2(22, 176)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = UiTheme.create_serif_font()
		resized.connect(queue_redraw)

	func _draw() -> void:
		var stone := Color(0.18, 0.22, 0.24, 0.30)
		var vermilion := Color("a82c24")
		draw_line(Vector2(11, 0), Vector2(11, size.y), stone, 1.2, true)
		var labels := ["明季 · 水门", "现代 · 旧渡", "未来 · 河湾"]
		for index in range(3):
			var y: float = size.y * [0.18, 0.50, 0.82][index]
			var color: Color = vermilion if index == active_era else Color("626764")
			draw_line(Vector2(7, y), Vector2(15, y), color, 2.0 if index == active_era else 1.1, true)
			if index == active_era:
				draw_circle(Vector2(11, y), 4.5, Color(vermilion, 0.14))
				draw_circle(Vector2(11, y), 2.1, vermilion)
			if font: draw_string(font, Vector2(20, y + 3), labels[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)

class YongchangSeal extends Control:
	var font: Font

	func _ready() -> void:
		custom_minimum_size = Vector2(28, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = UiTheme.create_serif_font(500)

	func _draw() -> void:
		var edge := minf(size.x, size.y)
		var ink := Color("9c3228")
		ink.a = 0.88
		var paper := Color("e9d9bc")
		draw_style_box(_seal_style(ink), Rect2(Vector2.ZERO, Vector2(edge, edge)))
		draw_rect(Rect2(Vector2(2, 2), Vector2(edge - 4, edge - 4)), Color(paper, 0.78), false, 1.0)
		if font:
			draw_string(font, Vector2((edge - 11) * 0.5, 12), "永", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, paper)
			draw_string(font, Vector2((edge - 11) * 0.5, 23), "昌", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, paper)

	func _seal_style(color: Color) -> StyleBoxFlat:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(1)
		return style
