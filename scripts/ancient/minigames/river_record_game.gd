
extends RefCounted

const WorldControls = preload("res://scripts/ancient/minigames/world_controls.gd")
const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const ASSET := "mg_06_sound_wave"
const SOURCE_IDS := ["oil_pan", "river_lap", "ferry_engine", "lantern_paper"]
const SOURCE_NAMES := ["摊口油锅", "拍岸水声", "渡船引擎", "刷灯纸"]
const SOURCE_X := [1050.0, 1450.0, 1810.0, 2270.0]
const MIC_AREA := Rect2(88, 241, 190, 114)
const WALK_LEFT := Rect2(90, 367, 62, 29)
const WALK_RIGHT := Rect2(159, 367, 62, 29)
const CAPTURE_TIME:=1.27
const RECORD_BOX := Rect2(565, 367, 116, 29)
const EDIT_BOX := Rect2(431, 367, 124, 29)
const PLAY_BOX := Rect2(438, 322, 116, 30)
const SAVE_BOX := Rect2(561, 322, 140, 30)
const GRID := Rect2(179, 153, 479, 124)

var game
var stage: Stage
var guide
var clips: Array[Dictionary] = []
var order: Array[int] = []
var pair: Array[int] = []
var source := -1
var distance := 0.53
var aim := 0.0
var clarity := 0.0
var ambient := 1.0
var clipped := false
var recording := 0.0
var captured_flash:=0.0
var recorded_source:=-1
var capture_key := false
var capture_mouse := false
var dragging_mic := false
var keys: Dictionary = {}
var selected := 0
var dragged_clip := -1
var drag_point := Vector2.ZERO
var edit := false
var listening := false
var outcome: Dictionary = {}
var age := 0.0

func _init(chapter) -> void:
	game = chapter
	game.player.activity_arrows_only = true
	guide = WorldControls.new(chapter)
	stage = Stage.open(chapter, self, "举麦录河声", "沿岸收音", "modern")
	stage.compact = true

func input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if edit:
			if event.pressed:
				match key:
					KEY_P: _toggle_preview()
					KEY_ENTER, KEY_KP_ENTER: _save()
					KEY_1, KEY_2, KEY_3: selected = mini(clips.size() - 1, key - KEY_1)
					KEY_TAB, KEY_W, KEY_S: _toggle_layer()
					KEY_A, KEY_LEFT: _shift(-1)
					KEY_D, KEY_RIGHT: _shift(1)
		else:
			if key == KEY_E:
				capture_key = event.pressed
			elif key in [KEY_A,KEY_D,KEY_W,KEY_S]:
				keys[key] = event.pressed
			elif key in [KEY_ENTER,KEY_KP_ENTER] and event.pressed:
				_open_editor()
		return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton):
		return
	var point := stage.local_point(event)
	if edit:
		_edit_mouse(event, point)
	else:
		_capture_mouse(event, point)

func _capture_mouse(event: InputEvent, point: Vector2) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		capture_mouse = event.pressed and RECORD_BOX.has_point(point)
		game.player.activity_walk_axis = (-1.0 if WALK_LEFT.has_point(point) else float(WALK_RIGHT.has_point(point))) if event.pressed else 0.0
		dragging_mic = event.pressed and MIC_AREA.has_point(point)
		if event.pressed and EDIT_BOX.has_point(point):
			_open_editor()
	if dragging_mic:
		var local := (point - MIC_AREA.position) / MIC_AREA.size
		distance = clampf(local.y, 0.0, 1.0)
		aim = clampf(local.x * 2.0 - 1.0, -1.0, 1.0)

func _edit_mouse(event: InputEvent, point: Vector2) -> void:
	if event is InputEventMouseMotion and dragged_clip >= 0:
		drag_point = point.clamp(GRID.position, GRID.end)
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		if PLAY_BOX.has_point(point):
			_toggle_preview()
		elif SAVE_BOX.has_point(point):
			_save()
		else:
			for index in _clip_boxes():
				var box: Rect2 = _clip_boxes()[index]
				if box.has_point(point):
					selected = index
					dragged_clip = index
					drag_point = point
					break
	elif dragged_clip >= 0:
		if GRID.has_point(point):
			_drop(dragged_clip, _slot(point), point.y >= GRID.get_center().y)
		dragged_clip = -1

func tick(delta: float) -> void:
	age += delta
	captured_flash=maxf(0.0,captured_flash-delta)
	if edit:
		return
	distance = clampf(distance + (float(keys.get(KEY_S, false)) - float(keys.get(KEY_W, false))) * delta * 0.45, 0, 1)
	aim = clampf(aim + (float(keys.get(KEY_D, false)) - float(keys.get(KEY_A, false))) * delta * 0.95, -1, 1)
	source = _nearest()
	if source!=recorded_source:
		recording=0.0
		recorded_source=source
	if source < 0:
		guide.hide_label("source")
		game.sound.play_collected([])
		recording = 0.0
		return
	guide.label("source", SOURCE_NAMES[source] + "  ·  可收音",
		Vector3(SOURCE_X[source] / 40.0, game.level.floor_height + 1.8, 0), true, true)
	var gap := absf(game.player.position.x - SOURCE_X[source])
	var reach := clampf(distance * 0.72 + gap / 495.0, 0, 1)
	clipped = reach < 0.19 and absf(aim) < 0.62
	clarity = clampf(1.12 - reach * 0.96 - absf(aim) * 0.32, 0.08, 1)
	ambient = clampf(0.09 + reach * 0.72 + absf(aim) * 0.18, 0.08, 0.96)
	game.sound.play_collected([source])
	if not game.sound.source_audio.is_empty():
		game.sound.source_audio[0].volume_db = lerpf(-25, -9, clarity)
	var held := capture_key or capture_mouse or Input.is_action_pressed("ancient_interact")
	if not held or _has_source(source):
		recording = 0.0
		return
	recording += delta
	if recording >= CAPTURE_TIME:
		var neighbor := clampi(source + (1 if aim >= 0 else -1), 0, SOURCE_X.size() - 1)
		clips.append({"source_id": SOURCE_IDS[source], "source": source, "offset": game.sound.capture_offset(source),
			"clarity": clarity, "ambient_mix": ambient, "clipped": clipped,
			"bleed_source": neighbor, "bleed_gain": absf(aim) * 0.31 if neighbor != source else 0.0})
		order.append(clips.size() - 1)
		recording = 0.0
		captured_flash=0.65
		game.sound.cue("future_chime")
		if clips.size() >= 3:
			_open_editor()

func _nearest() -> int:
	var best := -1
	var gap := 176.0
	for index in range(SOURCE_X.size()):
		var candidate := absf(game.player.position.x - SOURCE_X[index])
		if candidate < gap:
			gap = candidate
			best = index
	return best

func _has_source(index: int) -> bool:
	for clip in clips:
		if clip.source == index:
			return true
	return false

func _open_editor() -> void:
	if clips.size() < 2:
		return
	guide.clear()
	game.sound.play_collected([])
	game.player.activity_walk_axis = 0
	game.player.controllable = false
	edit = true
	stage.compact = false
	stage.tagline = "双轨声景台"

static func groups(timeline: Array, overlay: Array) -> Array:
	var slots := []
	for index in timeline:
		if overlay.size() == 2 and index == overlay[1]:
			continue
		slots.append([index, overlay[1]] if overlay.size() == 2 and index == overlay[0] else [index])
	return slots

func _clip_boxes() -> Dictionary:
	var result := {}
	var slots := groups(order, pair)
	for column in range(slots.size()):
		for row in range(slots[column].size()):
			var box := Rect2(GRID.position + Vector2(column * GRID.size.x / clips.size(), row * GRID.size.y / 2.0), Vector2(GRID.size.x / clips.size(), GRID.size.y / 2.0))
			result[slots[column][row]] = box.grow(-4)
	return result

func _slot(at: Vector2) -> int:
	return clampi(int((at.x - GRID.position.x) / (GRID.size.x / clips.size())), 0, clips.size() - 1)

func _drop(clip: int, column: int, lower: bool) -> void:
	var slots := groups(order, pair)
	var base: int = slots[column][0] if column < slots.size() else -1
	if clip in pair or lower:
		pair.clear()
	if base == clip:
		_refresh_preview()
		return
	var going_right := order.find(clip) < order.find(base)
	order.erase(clip)
	var index := order.find(base)
	if index < 0:
		order.append(clip)
	elif lower:
		pair.assign([base, clip])
		order.insert(index + 1, clip)
	else:
		order.insert(index + int(going_right), clip)
	_refresh_preview()

func _shift(offset: int) -> void:
	pair.clear()
	var from := order.find(selected)
	var target := clampi(from + offset, 0, order.size() - 1)
	order.remove_at(from)
	order.insert(target, selected)
	_refresh_preview()

func _toggle_layer() -> void:
	if not pair.is_empty():
		pair.clear()
	else:
		var at := order.find(selected)
		var base := order[maxi(0, at - 1)] if at > 0 else order[1]
		order.erase(selected)
		order.insert(order.find(base) + 1, selected)
		pair.assign([base, selected])
	_refresh_preview()

func _trace() -> Dictionary:
	return {"clips": clips.duplicate(true), "timeline_order": order.duplicate(),
		"layered_pairs": [pair.duplicate()] if not pair.is_empty() else []}

func _toggle_preview() -> void:
	listening = not listening
	if listening:
		_refresh_preview()
	else:
		game.sound.play_collected([])

func _refresh_preview() -> void:
	if listening:
		game.sound.play_soundscape(_trace())

func _save() -> void:
	outcome = _trace()

func draw_stage(view: Stage) -> void:
	if not edit:
		_draw_capture(view)
		return
	view.hint = "拖动片段可排序或上下叠放　 1/2/3 选段　 A/D 移位　 Tab 叠轨　 P 试听　 Enter 保存　 Esc 离开"
	view.tex(ASSET, "cassette_mixer_bg", view.ART)
	view.center("永昌河岸 · 双轨录音", Vector2(392, 112), 19, view.IVORY)
	view.text("轨 01", Vector2(103, 185), 15, view.MODERN)
	view.text("轨 02", Vector2(103, 247), 15, view.MODERN)
	for row in range(2):
		view.draw_rect(Rect2(GRID.position + Vector2(0, row * GRID.size.y / 2.0), Vector2(GRID.size.x, GRID.size.y / 2.0)), Color(0.055, 0.10, 0.10, 0.78))
		for col in range(clips.size() + 1):
			var x := GRID.position.x + col * GRID.size.x / clips.size()
			view.draw_line(Vector2(x, 153 + row * 62), Vector2(x, 213 + row * 62), Color("567163"), 1)
	for index in _clip_boxes():
		var box: Rect2 = _clip_boxes()[index]
		_draw_clip(view, index, box)
	if dragged_clip >= 0:
		_draw_clip(view, dragged_clip, Rect2(drag_point - Vector2(56, 23), Vector2(112, 46)))
	var play := "停止试听 · P" if listening else "循环试听 · P"
	view.button(PLAY_BOX, play, listening)
	view.button(SAVE_BOX, "保存声景 · Enter", true)
	view.text("下轨与同列片段叠加", Vector2(101, 342), 13, view.IVORY)

func _draw_clip(view: Stage, index: int, box: Rect2) -> void:
	var clip := clips[index]
	var ink := [Color("a47b55"), Color("4e8f89"), Color("887c59"), Color("987668")][int(clip.source)] as Color
	view.draw_rect(box, ink.darkened(0.47))
	view.draw_rect(box, Color("e5cf9a") if selected == index else ink, false, 1)
	view.text(SOURCE_NAMES[int(clip.source)], box.position + Vector2(8, 18), 14, view.IVORY)
	_wave(view, Rect2(box.position + Vector2(7, 25), box.size - Vector2(14, 28)), clip.source, 0, clip.clarity, clip.clipped)

func _draw_capture(view: Stage) -> void:
	view.draw_rect(Rect2(65, 225, 638, 178), Color(0.058, 0.10, 0.10, 0.91))
	view.draw_rect(Rect2(65, 225, 638, 178), Color("668679"), false, 1)
	view.text("举麦录河声", Vector2(92, 256), 17, view.IVORY)
	for i in range(4):
		var x := 319.0 + i * 92
		view.icon(ASSET, "icon_sources", i, Rect2(x, 236, 25, 24))
		view.text(SOURCE_NAMES[i], Vector2(x + 27, 252), 12, view.MODERN if i == source else Color("b8b7a9"))
		if _has_source(i):
			view.draw_line(Vector2(x + 25, 258), Vector2(x + 73, 258), view.MODERN, 2)
	var near: String = "沿河走近任一声源" if source < 0 else SOURCE_NAMES[source]
	if source >= 0:
		near += " · " + ("爆音" if clipped else ("风声偏多" if ambient > 0.64 else "清楚"))
	if recording > 0.0:
		near += " · 收音中"
	view.text(near, Vector2(323, 291), 16, Color("f08b78") if clipped else view.IVORY)
	_wave(view, Rect2(324, 304, 338, 44), source, age, clarity, clipped)
	var mic := Vector2(112 + (aim + 1.0) * 63.0, 275 + distance * 63.0)
	view.part(ASSET, "windguard_microphone", Rect2(mic - Vector2(24, 19), Vector2(48, 48)), aim * 35.0)
	var gauge:=Rect2(324,350,338,5)
	var fraction:=1.0 if captured_flash>0.0 else clampf(recording/CAPTURE_TIME,0,1)
	view.draw_rect(gauge,Color("243635"))
	view.draw_rect(Rect2(gauge.position,Vector2(gauge.size.x*fraction,gauge.size.y)),view.ANCIENT if captured_flash>0.0 else view.MODERN)
	view.text("%d%%"%roundi(fraction*100),Vector2(666,355),10,view.IVORY)
	view.text("←/→ 走动 · A/D 控麦 · W/S 远近 · 长按 E/左键录音 · Esc 离开",Vector2(91,416),13,view.IVORY)
	view.button(WALK_LEFT, "← 走")
	view.button(WALK_RIGHT, "走 →")
	view.button(RECORD_BOX, "E/左键收音", recording > 0)
	view.button(EDIT_BOX, "编排 · Enter", false, clips.size() >= 2)
	view.text("已收录 %d 段 · 收满两段后可编排" % clips.size(), Vector2(234, 385), 12, view.MODERN)

func _wave(view: Stage, box: Rect2, index: int, time: float, gain: float, over: bool) -> void:
	var ink := Color("ec7662") if over else Color("8ecab2")
	var wave: PackedFloat32Array = game.sound.record_wave(index) if index >= 0 else PackedFloat32Array()
	for i in range(56):
		var sample := (i + int(time * 15)) % maxi(1, wave.size())
		var strength := wave[sample] if not wave.is_empty() else 0.05
		var value := minf(1, strength * lerpf(0.28, 2.45, gain) + 0.07)
		if over:
			value = minf(1, value * 2.8)
		var at := Vector2(box.position.x + i * box.size.x / 56, box.get_center().y)
		var extent := Vector2(0, value * box.size.y * 0.46)
		view.draw_line(at - extent, at + extent, ink, 1.55)

func cancel() -> void:
	guide.clear()
	game.player.activity_arrows_only = false
	game.player.activity_walk_axis = 0
	game.sound.play_collected([])
	stage.close()
