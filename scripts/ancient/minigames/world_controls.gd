extends RefCounted

var game
var labels: Dictionary = {}

func _init(chapter) -> void:
	game = chapter

func label(id: String, text: String, at: Vector3, selected := false, bubble := false) -> void:
	_place(id, text, game.project_to_hud(at), selected, bubble)

func hint(text: String) -> void:
	var bounds: Vector2 = game.hud.get_viewport_rect().size
	_place("controls", text, Vector2(bounds.x * 0.5, bounds.y - 28.0), false, true)

func _place(id: String, text: String, point: Vector2, selected: bool, bubble: bool) -> void:
	var tag: Label = labels.get(id)
	if not is_instance_valid(tag):
		tag = Label.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_outline_color", Color("241711"))
		tag.add_theme_constant_override("outline_size", 5)
		if bubble:
			var backdrop := StyleBoxFlat.new()
			backdrop.bg_color = Color(0.075, 0.049, 0.032, 0.89)
			backdrop.border_color = Color(0.55, 0.42, 0.26, 0.66)
			backdrop.set_border_width_all(1)
			backdrop.set_corner_radius_all(5)
			backdrop.content_margin_left = 10
			backdrop.content_margin_right = 10
			backdrop.content_margin_top = 4
			backdrop.content_margin_bottom = 4
			tag.add_theme_stylebox_override("normal", backdrop)
		game.hud.add_child(tag)
		labels[id] = tag
	tag.show()
	if tag.text != text:
		tag.text = text
		tag.reset_size()
	tag.add_theme_color_override("font_color", Color("ffda85") if selected else Color("fff2d6"))
	var bounds: Vector2 = game.hud.get_viewport_rect().size
	tag.position = (point - tag.size * 0.5).clamp(Vector2(10, 48), bounds - tag.size - Vector2(10, 12))

func hit(pointer: Vector2, points: Array[Vector3], radius: float) -> int:
	var closest := -1
	for i in range(points.size()):
		var target: Vector2 = game.project_to_hud(points[i])
		var distance := target.distance_to(pointer)
		if distance < radius:
			closest = i
			radius = distance
	return closest

func clear() -> void:
	for tag in labels.values():
		if is_instance_valid(tag):
			tag.hide()
			tag.queue_free()
	labels.clear()

func hide_label(id: String) -> void:
	var tag: Label = labels.get(id)
	if is_instance_valid(tag):
		tag.hide()


func hit_label(pointer: Vector2, id: String) -> bool:
	var tag: Label = labels.get(id)
	return is_instance_valid(tag) and tag.visible and Rect2(tag.position, tag.size).has_point(pointer)
