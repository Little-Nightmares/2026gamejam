
extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const ASSET := "mg_07_paper_boat_folds"
const TITLES := ["第一折 · 船身", "第二折 · 船头", "第三折 · 折痕", "第四折 · 船篷"]
const OPTIONS := [["对称中折", "偏心斜折"], ["窄尖船头", "宽平船头"], ["紧压折痕", "轻折留弧"], ["高篷翘角", "歪角船篷"]]
const CARD_A := Rect2(89, 264, 269, 76)
const CARD_B := Rect2(410, 264, 269, 76)
const PALE := Color("e1c792")
const SHADE := Color("a18360")
static var keepsakes: Dictionary = {}
var game
var stage: Stage
var sequence: Array[String] = []
var selected := 0
var bend := 1.0
var completed := 0.0
var outcome: Dictionary = {}

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "折歪纸船", TITLES[0], "modern")

func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_A, KEY_LEFT, KEY_1: selected = 0
			KEY_D, KEY_RIGHT, KEY_2: selected = 1
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if not finish_on_exit():choose(selected)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := stage.local_point(event)
		if CARD_A.has_point(point):
			choose(0)
		elif CARD_B.has_point(point):
			choose(1)

func choose(which: int) -> void:
	if bend < 0.999 or sequence.size() >= 4:
		return
	selected = which
	sequence.append("A" if selected == 0 else "B")
	bend = 0.0
	game.sound.cue("paper_fold", 0.04)

func tick(delta: float) -> void:
	bend = minf(1.0, bend + delta * 2.95)
	if sequence.size() == 4 and bend >= 1.0:
		completed += delta
		if completed > 1.06:
			finish_on_exit()

func finish_on_exit() -> bool:
	if sequence.size()!=4:return false
	if outcome.is_empty():outcome=trace_for(sequence)
	return true

static func trace_for(steps: Array) -> Dictionary:
	var weighted := 0
	for i in range(4):
		if steps[i] == "B":
			weighted += 1 << (3 - i)
	return {"fold_sequence": steps.duplicate(), "crease_deviation": float(weighted) / 15.0,
		"skew_angle": -15.0 + weighted * 2.0}

static func apply_pose(node: Node3D, trace: Dictionary, legacy: float) -> void:
	node.rotation_degrees.z = float(trace.get("skew_angle", legacy))
	if not trace.is_empty():
		var sequence: Array = trace.fold_sequence
		if node is MeshInstance3D and node.material_override is ShaderMaterial:
			var key := "".join(sequence)
			if key != node.get_meta("paper_pose_key", ""):
				var material := (node.material_override as ShaderMaterial).duplicate() as ShaderMaterial
				material.set_shader_parameter("painting", _keepsake_texture(key, sequence))
				material.set_shader_parameter("normal_strength", 0.0)
				material.set_shader_parameter("auto_bump", 0.20)
				node.material_override = material
				node.set_meta("paper_pose_key", key)

static func _keepsake_texture(key: String, sequence: Array) -> Texture2D:
	if keepsakes.has(key):
		return keepsakes[key]
	const SIZE := Vector2i(144, 76)
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var width := 124.0 if sequence[1] == "B" else 97.0
	var height := 65.0 if sequence[3] == "A" else 48.0
	var seam := 24.0 if sequence[2] == "B" else 8.0
	var faces := _faces(width, height, seam)
	var origin := Vector2(72, 43)
	for i in range(faces.size()):
		var polygon: PackedVector2Array = faces[i][0]
		var ink: Color = faces[i][1]
		for y in range(SIZE.y):
			for x in range(SIZE.x):
				if Geometry2D.is_point_in_polygon((Vector2(x, y) - origin) * 2.0, polygon):
					var speckle := ((x * 11 + y * 19) % 17) * 0.004
					image.set_pixel(x, y, ink.darkened(speckle))
	var result := ImageTexture.create_from_image(image)
	keepsakes[key] = result
	return result

func draw_stage(view: Stage) -> void:
	var index := mini(3, sequence.size())
	view.tagline = "纸船成形" if sequence.size() == 4 else TITLES[index]
	view.hint = "点击选折法　 A/D 或 1/2 选卡　 Space/Enter 确认　 Esc 离开"
	view.tex("mg_08_ticket_punch", "ticket_window_desk", view.ART, Color("b3a79a"))
	var pivot := Vector2(384, 174)
	var eased := smoothstep(0, 1, bend)
	if sequence.size() < 2:
		var angle := 0.0 if sequence.is_empty() or sequence[0] == "A" else -11.0 * eased
		var h := 145.0 if sequence.is_empty() else lerpf(145, 91, eased)
		view.part(ASSET, "old_ticket_paper_sheet", Rect2(pivot - Vector2(117, h / 2), Vector2(234, h)), angle)
		view.center("永昌旧渡 · 单程", pivot + Vector2(0, -21), 18, Color("583e33"))
		view.draw_dashed_line(pivot - Vector2(106, 0), pivot + Vector2(106, 0), Color("7d5d45"), 1, 6)
	else:
		var past := sequence.duplicate()
		var latest: String = past.pop_back()
		var width := 124.0 if sequence[1] == "B" else 97.0
		var theta := -0.09 if sequence[0] == "B" else 0.04
		if sequence.size() == 4:
			var trace := trace_for(sequence)
			theta = lerpf(theta, deg_to_rad(float(trace.skew_angle)), eased)
		var height := lerpf(24, 65 if latest == "A" else 48, eased)
		var offset := 24.0 if sequence.size() >= 3 and sequence[2] == "B" else 8.0
		_draw_boat(view, pivot + Vector2(0, 12), width, height, theta, offset)
	if sequence.size() < 4:
		for i in range(2):
			var box := CARD_A if i == 0 else CARD_B
			view.button(box, "", i == selected)
			var origin := box.position + Vector2(60, 39)
			_draw_diagram(view, origin, index, i == 1)
			view.text(OPTIONS[index][i], box.position + Vector2(116, 44), 18, view.IVORY)
	else:
		view.bubble("小舟：歪一点也好，我一眼就能认出它。", Vector2(384, 309), true)

func _draw_boat(view: Stage, at: Vector2, w: float, h: float, angle: float, seam: float) -> void:
	view.draw_set_transform(at, angle)
	for face in _faces(w, h, seam):
		view.draw_colored_polygon(face[0], face[1])
	view.draw_line(Vector2(-seam, -h + 5), Vector2(seam * 1.3, 8), Color("92694b"), 1.5, true)
	for i in range(8):
		view.draw_line(Vector2(-w * 0.53 + i * 4, 13 + i * 0.6), Vector2(-w * 0.11 + i * 3.8, 14 + i * 0.4), Color(0.48, 0.35, 0.24, 0.32))
	view.draw_set_transform(Vector2.ZERO)

static func _faces(w: float, h: float, seam: float) -> Array:
	return [
		[PackedVector2Array([Vector2(-w, -12), Vector2(w, -12), Vector2(w * 0.65, 35), Vector2(-w * 0.58, 35)]), Color("9a7756")],
		[PackedVector2Array([Vector2(-w, -12), Vector2(w, -12), Vector2(w * 0.57, 22), Vector2(-w * 0.55, 27)]), PALE],
		[PackedVector2Array([Vector2(-w * 0.82, 3), Vector2(-seam, -h), Vector2(w * 0.70, 10)]), SHADE],
		[PackedVector2Array([Vector2(-w * 0.73, 4), Vector2(-seam, -h + 4), Vector2(seam * 1.32, 8)]), Color("f0d8a0")],
	]

func _draw_diagram(view: Stage, at: Vector2, index: int, alternate: bool) -> void:
	var profile := PackedVector2Array()
	var crease := PackedVector2Array()
	match index:
		0:
			profile = PackedVector2Array([Vector2(-31, -19), Vector2(31, -19), Vector2(31, 19), Vector2(-31, 19)])
			crease = PackedVector2Array([Vector2(-30, -11 if alternate else 0), Vector2(30, 13 if alternate else 0)])
		1:
			profile = PackedVector2Array([Vector2(-31, 5), Vector2(-13 if alternate else 0, -19), Vector2(15 if alternate else 0, -19), Vector2(31, 5), Vector2(23, 18), Vector2(-24, 18)])
			crease = PackedVector2Array([Vector2(-22, 5), Vector2(23, 5)])
		2:
			profile = PackedVector2Array([Vector2(-32, 5), Vector2(-17, -11), Vector2(17, -11), Vector2(32, 5), Vector2(25, 17), Vector2(-25, 17)])
			crease = PackedVector2Array([Vector2(-30, 6), Vector2(-15, 11 if alternate else 6), Vector2(13, 13 if alternate else 6), Vector2(30, 6)])
		3:
			profile = PackedVector2Array([Vector2(-32, 9), Vector2(12 if alternate else 0, -24), Vector2(32, 9), Vector2(23, 19), Vector2(-23, 19)])
			crease = PackedVector2Array([Vector2(12 if alternate else 0, -24), Vector2(8 if alternate else 0, 11)])
	view.draw_set_transform(at)
	view.draw_colored_polygon(profile, PALE)
	view.draw_polyline(crease, Color("806349"), 2, true)
	view.draw_set_transform(Vector2.ZERO)

func cancel() -> void:
	stage.close()
