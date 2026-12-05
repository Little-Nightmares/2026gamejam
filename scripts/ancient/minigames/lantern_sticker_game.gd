
extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const ASSET := "mg_10_lamp_stickers"
const STICKERS := ["sticker_cat", "sticker_fish", "sticker_river", "sticker_reeds", "sticker_moon", "sticker_star"]
const NAMES := ["小猫", "鱼灯", "河波", "芦苇", "弯月", "星光"]
const FACE := Rect2(80, 97, 236, 188)
const WALL := Rect2(393, 93, 311, 199)
const TRAY := Rect2(60, 319, 365, 40)
const ROTATE := Rect2(433, 294, 71, 28)
const SMALL := Rect2(509, 294, 48, 28)
const LARGE := Rect2(562, 294, 48, 28)
const LAYER := Rect2(615, 294, 97, 28)
const UNDO := Rect2(433, 329, 59, 31)
const CLEAR := Rect2(498, 329, 59, 31)
const SAVE := Rect2(567, 329, 145, 31)
const STAMP := 76.0
static var art_images: Dictionary = {}

var game
var stage: Stage
var layout: Array = []
var undo: Array[Array] = []
var brush := 0
var selected := -1
var dragging := false
var pending_new := false
var pointer := Vector2.ZERO
var offset := Vector2.ZERO
var projection: Texture2D
var dirty := true
var limit_note:=false
var outcome: Dictionary = {}

func _init(chapter) -> void:
	game = chapter
	layout = game.state.trace("future", "lantern_stickers", []).duplicate(true)
	stage = Stage.open(chapter, self, "给灯架贴纸", "灯面与墙面投影", "future")

func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		var key: int = event.physical_keycode
		if key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			_nudge(key, not event.echo)
		elif not event.echo:
			_key(key)
	elif event is InputEventMouseMotion and dragging:
		pointer = stage.local_point(event)
		if not pending_new:
			_move(pointer - offset)
	elif event is InputEventMouseButton:
		_mouse(event)

func _key(key: int) -> void:
	match key:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			brush = key - KEY_1
		KEY_SPACE:
			_add(FACE.get_center() + Vector2(layout.size() % 3 * 19, layout.size() / 3 * 13))
		KEY_TAB:
			if not layout.is_empty():
				selected = posmod(selected + 1, layout.size())
		KEY_Q: _transform(-15, 0)
		KEY_E: _transform(15, 0)
		KEY_Z: _transform(0, -0.12)
		KEY_X: _transform(0, 0.12)
		KEY_BRACKETLEFT: _layer(-1)
		KEY_BRACKETRIGHT: _layer(1)
		KEY_DELETE:
			if selected >= 0:
				_checkpoint()
				layout.remove_at(selected)
				selected = mini(selected, layout.size() - 1)
		KEY_BACKSPACE: _undo()
		KEY_U: _clear()
		KEY_ENTER, KEY_KP_ENTER: _save()

func _mouse(event: InputEventMouseButton) -> void:
	var point := stage.local_point(event)
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and FACE.has_point(point):
		var item := _hit(point)
		if item >= 0:
			selected = item
		_transform(15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -15, 0)
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and _hit(point) >= 0:
		selected = _hit(point)
		_layer(-1)
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if not event.pressed:
		if dragging and pending_new and FACE.has_point(point):
			_add(point)
		dragging = false
		pending_new = false
		return
	if TRAY.has_point(point):
		brush = clampi(int((point.x - TRAY.position.x) / 61.0), 0, 5)
		pointer = point
		dragging = true
		pending_new = true
	elif FACE.has_point(point):
		var item := _hit(point)
		if item >= 0:
			selected = item
			_checkpoint()
			offset = point - _point(layout[selected])
			dragging = true
		else:
			_add(point)
	elif ROTATE.has_point(point): _transform(15, 0)
	elif SMALL.has_point(point): _transform(0, -0.12)
	elif LARGE.has_point(point): _transform(0, 0.12)
	elif LAYER.has_point(point): _layer(1)
	elif UNDO.has_point(point): _undo()
	elif CLEAR.has_point(point): _clear()
	elif SAVE.has_point(point): _save()

func _checkpoint() -> void:
	undo.append(layout.duplicate(true))
	if undo.size() > 48:
		undo.pop_front()
	dirty = true

func _add(point: Vector2) -> void:
	if layout.size() >= 6:
		limit_note=true
		return
	limit_note=false
	_checkpoint()
	layout.append({"sticker_id":brush,"pos":[0.5,0.5],"rotation":0.0,"scale":1.0,"layer_order":layout.size()})
	selected = layout.size() - 1
	_move(point)
	game.sound.cue("sticker_place", 0.05)

func _point(item: Dictionary) -> Vector2:
	return FACE.position + Vector2(item.pos[0], item.pos[1]) * FACE.size

func _hit(point: Vector2) -> int:
	for i in range(layout.size() - 1, -1, -1):
		var item: Dictionary = layout[i]
		var local := (point - _point(item)).rotated(-deg_to_rad(item.rotation))
		if absf(local.x) < STAMP * item.scale * 0.5 and absf(local.y) < STAMP * item.scale * 0.5:
			return i
	return -1

func _move(point: Vector2) -> void:
	if selected < 0:
		return
	var margin := STAMP * float(layout[selected].scale) * 0.54
	var at := point.clamp(FACE.position + Vector2.ONE * margin, FACE.end - Vector2.ONE * margin)
	var uv := (at - FACE.position) / FACE.size
	layout[selected].pos = [uv.x, uv.y]
	dirty = true

func _nudge(key: int, checkpoint: bool) -> void:
	if selected < 0:
		return
	if checkpoint:
		_checkpoint()
	var directions := {KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}
	_move(_point(layout[selected]) + directions[key] * 5)

func _transform(rotation: float, scale: float) -> void:
	if selected < 0:
		return
	_checkpoint()
	var item: Dictionary = layout[selected]
	item.rotation = wrapf(float(item.rotation) + rotation, -180.0, 180.0)
	item.scale = clampf(float(item.scale) + scale, 0.42, 1.45)
	_move(_point(item))

func _layer(step: int) -> void:
	if selected < 0:
		return
	var next := clampi(selected + step, 0, layout.size() - 1)
	if next == selected:
		return
	_checkpoint()
	var item: Dictionary = layout[selected]
	layout.remove_at(selected)
	layout.insert(next, item)
	selected = next

func _clear() -> void:
	if layout.is_empty():
		return
	_checkpoint()
	layout.clear()
	selected = -1

func _undo() -> void:
	if not undo.is_empty():
		layout = undo.pop_back()
		selected = mini(selected, layout.size() - 1)
		dirty = true

func _save() -> void:
	if layout.is_empty():
		return
	for i in range(layout.size()):
		layout[i].layer_order = i
	outcome = {"layout":layout.duplicate(true)}

func tick(_delta: float) -> void:
	pass

static func projection_mask(items: Array) -> Texture2D:
	const WIDTH := 172
	const HEIGHT := 113
	var shadow := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var reach := Vector2((x / float(WIDTH) - 0.5) * 1.90, (y / float(HEIGHT) - 0.5) * 1.98).length()
			var grain := float((x * 19 + y * 7) % 13) * 0.003
			shadow.set_pixel(x, y, Color(1, 0.68 + grain, 0.31 + grain, (1 - smoothstep(0.28, 1.0, reach)) * 0.67))
	for item in items:
		var id := int(item.sticker_id)
		var stamp := _source_image(id)
		var point := Vector2(item.pos[0] * WIDTH, item.pos[1] * HEIGHT)
		var scale := float(item.scale)
		var size := Vector2(57.0, 47.0) * scale
		var radians := deg_to_rad(float(item.rotation))
		var bound := int(ceil(size.length() * 0.5))
		for y in range(maxi(0, int(point.y) - bound), mini(HEIGHT, int(point.y) + bound + 1)):
			for x in range(maxi(0, int(point.x) - bound), mini(WIDTH, int(point.x) + bound + 1)):
				var uv := (Vector2(x + 0.5, y + 0.5) - point).rotated(-radians) / size + Vector2(0.5, 0.5)
				if uv.x < 0 or uv.x >= 1 or uv.y < 0 or uv.y >= 1:
					continue
				var sample := stamp.get_pixel(int(uv.x * stamp.get_width()), int(uv.y * stamp.get_height()))
				if sample.a > 0.04:
					var lit := shadow.get_pixel(x, y)
					var tone := Color(0.10 + sample.r * 0.08, 0.079, 0.07, maxf(lit.a, 0.61))
					shadow.set_pixel(x, y, lit.lerp(tone, sample.a * 0.91))
	return ImageTexture.create_from_image(shadow)

static func _source_image(id: int) -> Image:
	if not art_images.has(id):
		var image := Stage.asset(ASSET, STICKERS[id]).get_image()
		if image.is_compressed():
			image.decompress()
		art_images[id] = image
	return art_images[id]

func draw_stage(view: Stage) -> void:
	view.tex(ASSET, "lantern_canvas_bg", view.ART)
	view.tagline="已贴 %d / 6"%layout.size()
	view.hint = "拖拽/Space 贴 · 滚轮/Q·E 旋转 · Z/X 缩放 · Delete 删除 · Enter 保存 · Esc 离开"
	if limit_note and layout.size()>=6:view.bubble("已满 6 张，可先删除再贴或按 Enter 保存",Vector2(384,82),true)
	if dirty:
		projection = projection_mask(layout)
		dirty = false
	view.draw_texture_rect(projection, WALL, false)
	view.center("暖光灯面", Vector2(FACE.get_center().x, 84), 14)
	view.center("墙面投影", Vector2(WALL.get_center().x, 84), 14)
	for i in range(layout.size()):
		var item: Dictionary = layout[i]
		var center := _point(item)
		var size := Vector2.ONE * STAMP * float(item.scale)
		var box := Rect2(center - size * 0.5, size)
		view.part(ASSET, STICKERS[int(item.sticker_id)], box, item.rotation)
		if i == selected:
			view.draw_arc(center, size.x * 0.52, 0, TAU, 30, Color("fff1ad"), 1.0, true)
	for i in range(STICKERS.size()):
		var box := Rect2(TRAY.position + Vector2(i * 61, -10), Vector2(54, 53))
		view.button(box, "", brush == i)
		view.part(ASSET, STICKERS[i], Rect2(box.position + Vector2(10, 2), Vector2(34, 31)))
		view.center(NAMES[i], box.position + Vector2(27, 46), 12)
	view.button(ROTATE, "旋转")
	view.button(SMALL, "缩小")
	view.button(LARGE, "放大")
	view.button(LAYER, "上移图层")
	view.button(UNDO, "撤回")
	view.button(CLEAR, "清空")
	view.button(SAVE, "保存灯面 · Enter", true, not layout.is_empty())
	if dragging and pending_new:
		view.part(ASSET, STICKERS[brush], Rect2(pointer - Vector2(29, 29), Vector2(58, 58)))

func cancel() -> void:
	stage.close()
