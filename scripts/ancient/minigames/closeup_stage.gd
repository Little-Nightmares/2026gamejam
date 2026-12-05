
extends Control

const SIZE := Vector2(768, 430)
const ART := Rect2(24, 59, 720, 310)
const IVORY := Color("f5e9d0")
const ANCIENT := Color("e7b775")
const MODERN := Color("a2cbb8")
const FUTURE := Color("b9cbea")
const ASSET_ROOT := "res://art/cosart/"
static var sprites: Dictionary = {}
static var soft_light: ImageTexture
var game
var actor
var heading := ""
var era := "ancient"
var hint := ""
var tagline := ""
var compact := false
var font: Font

static func open(chapter, controller, title: String, phase: String, style := "ancient"):
	var view := new()
	view.game = chapter
	view.actor = controller
	view.heading = title
	view.tagline = phase
	view.era = style
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chapter.hud.add_child(view)
	view.font = chapter.hud.get_theme_default_font()
	view._process(0.0)
	return view

func _process(_delta: float) -> void:
	var bounds := get_viewport_rect().size
	var ratio := minf(1.0, minf((bounds.x - 36.0) / SIZE.x, (bounds.y - 24.0) / SIZE.y))
	scale = Vector2.ONE * ratio
	size = SIZE
	position = (bounds - SIZE * ratio) * 0.5
	queue_redraw()

func close() -> void:
	actor = null
	hide()
	queue_free()

func local_point(event: InputEvent) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * event.position

func _draw() -> void:
	if actor == null:
		return
	var accent := _accent()
	var dark := _backdrop()
	var area := Rect2(Vector2.ZERO, SIZE)
	if compact:
		actor.draw_stage(self)
		return
	draw_rect(Rect2(-position / scale, get_viewport_rect().size / scale), Color(0.04, 0.054, 0.059, 0.66))
	draw_rect(area.grow(5), Color(0.02, 0.025, 0.026, 0.72))
	draw_rect(area, dark)
	draw_rect(area, accent.darkened(0.42), false, 1)
	draw_rect(area.grow(-6), accent.darkened(0.68), false, 1)
	draw_line(Vector2(24, 48), Vector2(744, 48), accent.darkened(0.51))
	draw_rect(ART.grow(2), Color("101615"))
	text(heading, Vector2(24, 34), 23, IVORY)
	text(tagline, Vector2(744 - width(tagline, 13), 33), 13, accent)
	actor.draw_stage(self)
	draw_rect(ART.grow(1), accent.darkened(0.46), false, 1)
	draw_line(Vector2(24, 389), Vector2(744, 389), accent.darkened(0.51))
	var hint_size:=13
	while hint_size>10 and width(hint,hint_size)>720.0:hint_size-=1
	center(hint, Vector2(384, 410), hint_size, IVORY)

func tex(folder: String, stem: String, rect: Rect2, tint := Color.WHITE) -> void:
	var texture := asset(folder, stem)
	draw_texture_rect(texture, rect, false, tint)

func part(folder: String, stem: String, rect: Rect2, degrees := 0.0, tint := Color.WHITE, flip_x := false) -> void:
	draw_set_transform(rect.get_center(), deg_to_rad(degrees), Vector2(-1 if flip_x else 1, 1))
	tex(folder, stem, Rect2(-rect.size * 0.5, rect.size), tint)
	draw_set_transform(Vector2.ZERO)

func icon(folder: String, stem: String, index: int, rect: Rect2) -> void:
	var texture := asset(folder, stem)
	draw_texture_rect_region(texture, rect, Rect2(index * 32, 0, 32, 28))

static func asset(folder: String, stem: String) -> Texture2D:
	var path := ASSET_ROOT.path_join(folder).path_join(stem + ".png")
	if not sprites.has(path):
		sprites[path] = load(path) as Texture2D
	return sprites[path]

func width(value: String, font_size: int) -> float:
	return font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

func text(value: String, at: Vector2, font_size := 16, color := IVORY) -> void:
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func center(value: String, at: Vector2, font_size := 16, color := IVORY) -> void:
	text(value, at - Vector2(width(value, font_size) * 0.5, 0), font_size, color)

func button(box: Rect2, label: String, selected := false, enabled := true) -> void:
	var accent := _accent()
	draw_rect(Rect2(box.position + Vector2(0, 2), box.size), Color(0.04, 0.04, 0.04, 0.60))
	var resting := Color("242e39") if era == "future" else Color("202c2a").lerp(Color("322823"), float(era == "ancient"))
	draw_rect(box, Color("443629") if selected else resting)
	draw_rect(box, accent if selected else accent.darkened(0.48), false, 1)
	center(label, box.get_center() + Vector2(0, 5), 15, IVORY if enabled else Color("99998b"))

func bubble(label: String, at: Vector2, selected := false) -> void:
	var w := width(label, 15) + 24.0
	button(Rect2(at - Vector2(w * 0.5, 14), Vector2(w, 28)), label, selected)

func _accent() -> Color:
	match era:
		"modern": return MODERN
		"future": return FUTURE
		_: return ANCIENT

func _backdrop() -> Color:
	match era:
		"modern": return Color("172322")
		"future": return Color("1a2131")
		_: return Color("201b19")

func glow(at: Vector2, radius: float, color: Color) -> void:
	if not soft_light:
		const DIM := 48
		var image := Image.create_empty(DIM, DIM, false, Image.FORMAT_RGBA8)
		for y in range(DIM):
			for x in range(DIM):
				var reach := (Vector2(x, y) / (DIM - 1) * 2 - Vector2.ONE).length()
				image.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.0, 0.97, reach)))
		soft_light = ImageTexture.create_from_image(image)
	var size := Vector2.ONE * radius
	draw_texture_rect(soft_light, Rect2(at - size, size * 2), false, color)
