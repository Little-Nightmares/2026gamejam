extends RefCounted

const INK_SHADER := preload("res://shaders/ui/ink_wash_panel.gdshader")

const COLOR_IVORY := Color(0.93, 0.89, 0.82, 1.0)
const COLOR_GOLD := Color(0.86, 0.72, 0.48, 1.0)
const COLOR_MUTED := Color(0.68, 0.73, 0.76, 0.88)
const COLOR_DISABLED := Color(0.46, 0.50, 0.54, 0.62)
const COLOR_SHADOW := Color(0.02, 0.03, 0.04, 0.82)
const COLOR_INK := Color(0.032, 0.046, 0.058, 0.88)

static func create_serif_font(weight: int = 400) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray([
		"Noto Serif SC",
		"Source Han Serif SC",
		"STSong",
		"SimSun",
		"Songti SC",
		"Serif"
	])
	font.font_weight = weight
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return font

static func create_ink_material(aspect: Vector2 = Vector2(3.5, 1.0), ink_alpha: float = 0.88, seed_val: float = 1.0, origin_pos: Vector2 = Vector2(0.5, 0.5)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = INK_SHADER
	mat.set_shader_parameter("reveal", 1.0)
	mat.set_shader_parameter("ink_color", Color(COLOR_INK.r, COLOR_INK.g, COLOR_INK.b, ink_alpha))
	mat.set_shader_parameter("rim_color", Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.34))
	mat.set_shader_parameter("box_aspect", aspect)
	mat.set_shader_parameter("seed", seed_val)
	mat.set_shader_parameter("origin", origin_pos)
	return mat

static func play_ink_reveal(host: Node, mat: ShaderMaterial, duration: float = 0.42, seed_val: float = -1.0) -> Tween:
	if mat == null or host == null or not host.is_inside_tree():
		return null
	if seed_val >= 0.0:
		mat.set_shader_parameter("seed", seed_val)
	mat.set_shader_parameter("reveal", 0.04)
	var tween := host.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float): mat.set_shader_parameter("reveal", v), 0.04, 1.0, duration)
	return tween

static func style_label(label: Label, color: Color = COLOR_IVORY, size: int = 16, shadow_offset: Vector2i = Vector2i(1, 2)) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", shadow_offset.x)
	label.add_theme_constant_override("shadow_offset_y", shadow_offset.y)
	label.add_theme_constant_override("shadow_outline_size", 3)
	label.add_theme_font_size_override("font_size", size)

static func create_theme() -> Theme:
	var theme := Theme.new()
	var body_font := create_serif_font(400)
	theme.default_font = body_font
	theme.default_font_size = 17

	theme.set_color("font_color", "Label", COLOR_IVORY)
	theme.set_color("font_shadow_color", "Label", COLOR_SHADOW)
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_constant("shadow_outline_size", "Label", 2)

	# Editorial ink-wash buttons: subtle bottom/left warm-gold accent on focus/hover
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.04, 0.06, 0.075, 0.42)
	btn_normal.border_width_left = 2
	btn_normal.border_color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.22)
	btn_normal.content_margin_left = 18.0
	btn_normal.content_margin_right = 18.0
	btn_normal.content_margin_top = 8.0
	btn_normal.content_margin_bottom = 8.0
	btn_normal.corner_radius_top_right = 2
	btn_normal.corner_radius_bottom_right = 2

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.08, 0.11, 0.135, 0.72)
	btn_hover.border_width_left = 3
	btn_hover.border_color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.85)

	var btn_pressed := btn_hover.duplicate()
	btn_pressed.bg_color = Color(0.12, 0.14, 0.15, 0.85)

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(0.03, 0.04, 0.05, 0.25)
	btn_disabled.border_color = Color(0.4, 0.44, 0.46, 0.15)

	var btn_focus := StyleBoxFlat.new()
	btn_focus.bg_color = Color(0.09, 0.12, 0.14, 0.65)
	btn_focus.border_width_left = 3
	btn_focus.border_width_bottom = 1
	btn_focus.border_color = COLOR_GOLD
	btn_focus.content_margin_left = 18.0
	btn_focus.content_margin_right = 18.0
	btn_focus.content_margin_top = 8.0
	btn_focus.content_margin_bottom = 8.0

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_color("font_color", "Button", COLOR_IVORY)
	theme.set_color("font_hover_color", "Button", Color(0.98, 0.94, 0.84, 1.0))
	theme.set_color("font_focus_color", "Button", COLOR_GOLD)
	theme.set_color("font_pressed_color", "Button", COLOR_GOLD)
	theme.set_color("font_disabled_color", "Button", COLOR_DISABLED)

	# Sleek HSlider styling for settings
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.18, 0.23, 0.26, 0.65)
	slider_bg.content_margin_top = 2.0
	slider_bg.content_margin_bottom = 2.0
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = COLOR_GOLD
	slider_fill.content_margin_top = 2.0
	slider_fill.content_margin_bottom = 2.0
	theme.set_stylebox("slider", "HSlider", slider_bg)
	theme.set_stylebox("grabber_area", "HSlider", slider_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)

	# Sleek hairline ProgressBar for stamina
	var prog_bg := StyleBoxFlat.new()
	prog_bg.bg_color = Color(0.04, 0.06, 0.08, 0.55)
	var prog_fill := StyleBoxFlat.new()
	prog_fill.bg_color = Color(0.82, 0.72, 0.52, 0.9)
	theme.set_stylebox("background", "ProgressBar", prog_bg)
	theme.set_stylebox("fill", "ProgressBar", prog_fill)

	return theme
