
extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const ASSET := "mg_05_saw_rack"
const INK_X := 461.0
const HANDLE_X := INK_X + 97.0
const WORK_Y := 180.0
const TRAVEL := 118.0
var game
var stage: Stage
var down := false
var back := false
var dragging := false
var mouse_target := 0.0
var aim := 0.0
var stroke := 0.0
var speed := 0.0
var depth := 0.0
var scar := 0.0
var bias := 0.0
var chips := 0.0
var jammed := false
var settle := -1.0
var age := 0.0
var outcome: Dictionary = {}

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "锯短旧竹架", "顺墨线推，回拉排屑", "modern")

func input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		match event.physical_keycode:
			KEY_D, KEY_RIGHT, KEY_S, KEY_DOWN: down = event.pressed
			KEY_A, KEY_LEFT, KEY_W, KEY_UP: back = event.pressed
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if event.pressed:finish_on_exit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		dragging = event.pressed and at.distance_to(handle()) < 111
		if dragging:
			_aim(at)
	elif event is InputEventMouseMotion and dragging:
		_aim(stage.local_point(event))

func _aim(at: Vector2) -> void:
	mouse_target = clampf((at.y - WORK_Y) / TRAVEL, 0, 1)
	aim = clampf(at.x - HANDLE_X, -100, 100)

func handle() -> Vector2:
	return Vector2(HANDLE_X + aim * 0.36, WORK_Y + stroke * TRAVEL)

func tick(delta: float) -> void:
	age += delta
	chips = maxf(0, chips - delta * 2.6)
	if settle >= 0:
		settle += delta
		if settle > 1.05:
			_finish()
		return
	var direction := float(down) - float(back)
	var desired := direction * 0.94
	if dragging:
		desired = clampf((mouse_target - stroke) * 2.65, -1.72, 1.72)
	else:
		aim = move_toward(aim, 0, delta * 150)
	var knot := smoothstep(0.32, 0.48, depth) * (1.0 - smoothstep(0.54, 0.70, depth))
	var force_limit := lerpf(1.65, 1.39, knot)
	if desired > 0.24 and (absf(aim) > 43 or desired > force_limit):
		if not jammed:
			jammed = true
			scar += 0.052
			game.sound.cue("bamboo_saw", 0.13, 180)
	elif desired <= 0.30 or (absf(aim) < 26 and desired < force_limit - 0.10):
		jammed = false
	var resistance := lerpf(1.0, 0.56, knot)
	speed = move_toward(speed, desired * resistance * (0.03 if jammed else 1.0), delta * 5.2)
	var before := stroke
	stroke = clampf(stroke + speed * delta, 0, 1)
	var cutting := maxf(0.0, stroke - before)
	if cutting > 0.0001 and not jammed:
		depth = minf(1.0, depth + cutting * (0.51 - absf(aim) * 0.002))
		bias += cutting * aim
		scar += cutting * absf(aim) * 0.0028
		chips = 1.0
		game.sound.cue("bamboo_saw", 0.07, 380)
	if depth >= 1.0:
		game.sound.cue("sack_thud", 0.04)
		settle = 0.0

func finish_on_exit() -> bool:
	if depth < 1.0:return false
	if outcome.is_empty():_finish()
	return true

func _finish() -> void:
	outcome = {"cut_smoothness": clampf(1 - scar, 0.05, 1.0),
		"length_deviation": clampf(bias / 780.0, -0.16, 0.16)}

func draw_stage(view: Stage) -> void:
	view.hint = "拖锯柄上下往复 · S/↓ 或 D/→ 下推 · W/↑ 或 A/← 回拉 · Esc 离开"
	view.tex(ASSET, "bamboo_closeup_inkline", view.ART)
	if settle >= 0:
		var fall := smoothstep(0, 0.67, settle)
		view.draw_rect(Rect2(455, 74, 280, 285), Color(0.13, 0.09, 0.07, fall * 0.64))
		view.part(ASSET, "rack_cut", Rect2(497, 190 + fall * 37, 204, 107), fall * 11)
		view.part(ASSET, "cut_face", Rect2(391, 141, 144, 138), clampf(bias * 0.14, -12, 12))
		view.bubble("短段落下了，切口留着你的锯纹。", Vector2(385, 98), true)
		return
	view.text("↑ 回拉", Vector2(602,157),14,view.MODERN)
	view.text("↓ 下推", Vector2(602,302),14,view.MODERN)
	var cut_y := lerpf(145, 311, depth)
	view.draw_line(Vector2(461, 139), Vector2(461, cut_y), Color("1b1714"), 5, true)
	view.draw_line(Vector2(464, 140), Vector2(464, cut_y), Color("d4a76d"), 1, true)
	var where := handle()
	var shake := sin(age * 77) * (7.0 if jammed else 1.0)
	view.part(ASSET, "hand_saw", Rect2(where - Vector2(201, 50) + Vector2(shake, 0), Vector2(232, 105)), -10 + aim * 0.09)
	if chips > 0.1:
		view.part(ASSET, "sawdust_0%d" % posmod(int(age * 16), 5), Rect2(426, where.y - 20, 85, 63), 0, Color(1, 1, 1, chips))
	var note := "锯齿咬住了，轻轻回拉；过竹节时放慢手速。" if jammed else ("竹节紧实，顺着墨线慢推。" if depth > 0.32 and depth < 0.70 else "周阿婆：照墨线锯，回手时把屑带出来。")
	view.bubble(note, Vector2(385, 88), jammed)

func cancel() -> void:
	stage.close()
