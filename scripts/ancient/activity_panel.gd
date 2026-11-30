extends Control
class_name ActivityPanel

# Era-styled theatrical card UI for all 16 minigames, with custom-drawn
# sweet-spot timing gauges, step badges, and crisp pixel-art sprite staging.

class GaugeBar extends Control:
	var value: float = 0.0
	var sweet_min: float = 0.0
	var sweet_max: float = 0.0
	var mode: String = "bar" # "bar", "needle", "balance"
	var fill_color: Color = Color("e2b86c")
	var sweet_color: Color = Color("6ec992")
	var accent_color: Color = Color("f4dfad")
	var alert: bool = false

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.05, 0.07, 0.09, 0.92), true)
		draw_rect(r, Color(accent_color.r, accent_color.g, accent_color.b, 0.35), false, 1.0)
		var pad := 3.0
		var inner := Rect2(pad, pad, maxf(1.0, size.x - pad * 2.0), maxf(1.0, size.y - pad * 2.0))
		if sweet_max > sweet_min:
			var sx := inner.position.x + inner.size.x * clampf(sweet_min, 0.0, 1.0)
			var sw := inner.size.x * clampf(sweet_max - sweet_min, 0.0, 1.0)
			draw_rect(Rect2(sx, inner.position.y, sw, inner.size.y), Color(sweet_color.r, sweet_color.g, sweet_color.b, 0.34), true)
			draw_line(Vector2(sx, inner.position.y), Vector2(sx, inner.end.y), sweet_color, 1.5)
			draw_line(Vector2(sx + sw, inner.position.y), Vector2(sx + sw, inner.end.y), sweet_color, 1.5)
		if mode == "bar":
			var fc := Color("e45e4e") if alert else fill_color
			var fw := inner.size.x * clampf(value, 0.0, 1.0)
			if fw > 0.5:
				draw_rect(Rect2(inner.position.x, inner.position.y + 1.0, fw, inner.size.y - 2.0), fc, true)
		elif mode == "needle":
			var nx := inner.position.x + inner.size.x * clampf(value, 0.0, 1.0)
			var nc := Color("ff7666") if alert else Color("fff6dc")
			draw_rect(Rect2(nx - 2.5, inner.position.y - 1.0, 5.0, inner.size.y + 2.0), nc, true)
		elif mode == "balance":
			var cx := inner.position.x + inner.size.x * 0.5
			draw_line(Vector2(cx, inner.position.y), Vector2(cx, inner.end.y), Color(1, 1, 1, 0.45), 1.0)
			var bx := inner.position.x + inner.size.x * clampf(0.5 + value * 0.45, 0.05, 0.95)
			var bc := sweet_color if absf(value) <= 0.15 else Color("e49a52")
			draw_circle(Vector2(bx, inner.position.y + inner.size.y * 0.5), inner.size.y * 0.42, bc)

var scrim: ColorRect
var card: PanelContainer
var card_style: StyleBoxFlat
var accent_bar: ColorRect
var title_lbl: Label
var badge_lbl: Label
var stage: Control
var gauge: GaugeBar
var status_lbl: Label
var hint_lbl: Label
var sprite_pool: Array[TextureRect] = []
var draw_overlay: Control
var flash_timer: float = 0.0
var flash_color: Color = Color.TRANSPARENT

static func _serif(weight: int = 600) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Noto Serif SC", "Source Han Serif SC", "STSong", "SimSun", "Serif"])
	f.font_weight = weight
	return f

static func _sans(weight: int = 500) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Noto Sans SC", "Microsoft YaHei", "PingFang SC", "Sans-Serif"])
	f.font_weight = weight
	return f

func _init() -> void:
	name = "ActivityPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	scrim = ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.04, 0.06, 0.56)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_style = StyleBoxFlat.new()
	card_style.bg_color = Color(0.08, 0.07, 0.06, 0.94)
	card_style.border_color = Color(0.80, 0.66, 0.42, 0.72)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(4)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	card_style.shadow_size = 14
	card_style.content_margin_left = 18
	card_style.content_margin_right = 18
	card_style.content_margin_top = 12
	card_style.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", card_style)
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vbox)

	accent_bar = ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(0, 2)
	accent_bar.color = Color("d8b26e")
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(accent_bar)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	title_lbl = Label.new()
	title_lbl.add_theme_font_override("font", _serif(700))
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", Color("f4e7c8"))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_lbl)

	badge_lbl = Label.new()
	badge_lbl.add_theme_font_override("font", _sans(600))
	badge_lbl.add_theme_font_size_override("font_size", 13)
	badge_lbl.add_theme_color_override("font_color", Color("e4c482"))
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(badge_lbl)

	stage = Control.new()
	stage.custom_minimum_size = Vector2(440, 178)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(stage)

	var stage_bg := ColorRect.new()
	stage_bg.name = "StageBg"
	stage_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_bg.color = Color(0.04, 0.05, 0.06, 0.62)
	stage_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(stage_bg)

	gauge = GaugeBar.new()
	gauge.custom_minimum_size = Vector2(440, 14)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(gauge)

	status_lbl = Label.new()
	status_lbl.add_theme_font_override("font", _sans(500))
	status_lbl.add_theme_font_size_override("font_size", 13)
	status_lbl.add_theme_color_override("font_color", Color("e8e2d4"))
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(status_lbl)

	hint_lbl = Label.new()
	hint_lbl.add_theme_font_override("font", _sans(400))
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color("a8b4bc"))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint_lbl)

func configure_era(era: String, compact: bool = false, tall_stage: bool = false, scene_view: bool = false) -> void:
	match era:
		"ancient", "workshop":
			card_style.bg_color = Color(0.085, 0.072, 0.060, 0.94)
			card_style.border_color = Color(0.78, 0.63, 0.38, 0.78)
			accent_bar.color = Color("d8ae62")
			badge_lbl.add_theme_color_override("font_color", Color("e8c47a"))
			gauge.accent_color = Color("d8ae62")
		"modern":
			card_style.bg_color = Color(0.095, 0.115, 0.135, 0.94)
			card_style.border_color = Color(0.76, 0.69, 0.54, 0.72)
			accent_bar.color = Color("e0b25c")
			badge_lbl.add_theme_color_override("font_color", Color("f2cb7a"))
			gauge.accent_color = Color("e0b25c")
		_:
			card_style.bg_color = Color(0.055, 0.105, 0.145, 0.94)
			card_style.border_color = Color(0.50, 0.85, 0.94, 0.75)
			accent_bar.color = Color("7adcf0")
			badge_lbl.add_theme_color_override("font_color", Color("8ce8f8"))
			gauge.accent_color = Color("7adcf0")

	scrim.visible = not compact
	accent_bar.visible = not scene_view
	title_lbl.add_theme_font_size_override("font_size", 14 if scene_view else 17)
	gauge.custom_minimum_size = Vector2(366, 9) if scene_view else Vector2(440, 14)
	card_style.content_margin_top = 7 if scene_view else 12
	card_style.content_margin_bottom = 7 if scene_view else 12
	if compact:
		stage.visible = false
		stage.custom_minimum_size = Vector2(440, 0)
		card.set_anchors_preset(Control.PRESET_CENTER_TOP)
		card.offset_left = -203 if scene_view else -245
		card.offset_right = 203 if scene_view else 245
		card.offset_top = 12 if scene_view else 18
		card.offset_bottom = 93 if scene_view else 122
	else:
		stage.visible = true
		var sh := 234.0 if tall_stage else 178.0
		stage.custom_minimum_size = Vector2(440, sh)
		var total_h := sh + 124.0
		card.set_anchors_preset(Control.PRESET_CENTER)
		card.offset_left = -245
		card.offset_right = 245
		card.offset_top = -total_h * 0.5
		card.offset_bottom = total_h * 0.5

func clear_stage() -> void:
	for sp in sprite_pool:
		sp.visible = false
		sp.modulate = Color.WHITE
		sp.rotation = 0.0
		sp.flip_h = false

func put_sprite(slot: int, tex: Texture2D, pos: Vector2, sz: Vector2, mod: Color = Color.WHITE, rot_deg: float = 0.0, flip_x: bool = false) -> TextureRect:
	if not stage.visible:
		return null
	while sprite_pool.size() <= slot:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(tr)
		sprite_pool.append(tr)
	var sp := sprite_pool[slot]
	sp.texture = tex
	sp.position = pos
	sp.size = sz
	sp.pivot_offset = sz * 0.5
	sp.rotation_degrees = rot_deg
	sp.modulate = mod
	sp.flip_h = flip_x
	sp.visible = tex != null
	return sp

func set_gauge(show_it: bool, val: float = 0.0, s_min: float = 0.0, s_max: float = 0.0, mode: String = "bar", is_alert: bool = false, fill_col: Color = Color("e2b86c")) -> void:
	gauge.visible = show_it
	if not show_it:
		return
	gauge.value = val
	gauge.sweet_min = s_min
	gauge.sweet_max = s_max
	gauge.mode = mode
	gauge.alert = is_alert
	gauge.fill_color = fill_col
	gauge.queue_redraw()

func flash(col: Color) -> void:
	flash_color = col
	flash_timer = 0.22

func tick_fx(delta: float) -> void:
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
		var w := flash_timer / 0.22
		card.modulate = Color.WHITE.lerp(flash_color, w * 0.35)
	else:
		card.modulate = Color.WHITE
