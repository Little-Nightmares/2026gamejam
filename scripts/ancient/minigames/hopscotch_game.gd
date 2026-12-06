extends "res://scripts/ancient/minigames/resident_activity.gd"

const ART := "mg_13_hopscotch"
const BOARD := Rect2(49, 77, 426, 267)
const REPLAY := Rect2(541, 318, 155, 32)
const TILE_BUTTON := Rect2(541, 279, 155, 32)
const FIELD := [
	[Vector2(0,5),Vector2(0,4),Vector2(-1,3),Vector2(1,3),Vector2(0,2),Vector2(0,1),Vector2(0,0)],
	[Vector2(0,5),Vector2(1,4),Vector2(-1,3),Vector2(1,3),Vector2(-2,2),Vector2(0,2),Vector2(2,2),Vector2(1,1),Vector2(0,0)],
	[Vector2(-1,5),Vector2(1,4),Vector2(0,3),Vector2(2,3),Vector2(-1,2),Vector2(-2,1),Vector2(0,1),Vector2(2,1),Vector2(1,0)],
	[Vector2(1,5),Vector2(-1,4),Vector2(-2,3),Vector2(0,3),Vector2(1,2),Vector2(2,2),Vector2(-1,1),Vector2(1,1),Vector2(-2,0),Vector2(0,0)],
	[Vector2(-1,5),Vector2(1,4),Vector2(0,3),Vector2(-2,2),Vector2(0,2),Vector2(2,2),Vector2(2,1),Vector2(-1,1),Vector2(-2,0),Vector2(0,0),Vector2(2,0)],
]
const DOUBLE := [[2,3],[2,3,5],[2,3,7],[2,3,7],[2,5,8]]
const TITLES := ["七格折返", "双分叉", "折返双压格", "进阶错位格", "三岔回跳"]
enum Phase { DEMO, AIM, THROW, HOP, DONE }
var phase := Phase.DEMO
var level := 0
var best := 0
var clock := 0.0
var age := 0.0
var cursor := 0
var targets: Array[int] = []
var blocked: Array[int] = []
var order: Array[int] = []
var turn := 0
var stone_from := Vector2(256, 341)
var stone_to := Vector2.ZERO
var foot := Vector2(256, 340)
var takeoff := Vector2.ZERO
var land := Vector2.ZERO
var hop_anim := 0.0
var aim_drag := false
var just_wrong := -1
var note := ""
var double_toggle := false

func _init(chapter) -> void:
	open(chapter, "跳房子", "现代老街 · 粉笔格", "modern")
	best = int(game.state.trace("modern", "hopscotch_best_level", 0))
	_prepare()

func _prepare() -> void:
	phase = Phase.DEMO
	clock = 0
	cursor = 0
	turn = 0
	blocked.clear()
	targets.clear()
	targets.append((level + 1) % (FIELD[level].size() - 2) + 1)
	if level >= 2:
		targets.append(FIELD[level].size() - 2)
	foot = Vector2(256, 340)
	hop_anim = 0
	just_wrong = -1
	double_toggle = false
	note = "记住编号的亮起顺序，双脚格有两条粉笔印。"

func input(event: InputEvent) -> void:
	if tap(event):
		var key: int = event.physical_keycode
		match key:
			KEY_R: _prepare()
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				level = posmod(level + (1 if key == KEY_BRACKETRIGHT else -1), mini(5, best + 1))
				_prepare()
			KEY_A, KEY_LEFT: _aim(Vector2.LEFT)
			KEY_D, KEY_RIGHT: _aim(Vector2.RIGHT)
			KEY_W, KEY_UP: _aim(Vector2.UP)
			KEY_S, KEY_DOWN: _aim(Vector2.DOWN)
			KEY_F: double_toggle = not double_toggle
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				_action(cursor, event.shift_pressed or double_toggle, key in [KEY_ENTER,KEY_KP_ENTER] or phase==Phase.DONE)
	elif event is InputEventMouseMotion and aim_drag and phase == Phase.AIM:
		var nearest := _hit(stage.local_point(event))
		if nearest >= 0:
			cursor = nearest
	elif event is InputEventMouseButton:
		var where := stage.local_point(event)
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if REPLAY.has_point(where):
				_prepare()
			elif TILE_BUTTON.has_point(where):
				if phase == Phase.HOP:
					double_toggle = not double_toggle
				else:
					_action(cursor, double_toggle, true)
			else:
				var mark := _hit(where)
				if mark >= 0:
					cursor = mark
					if phase == Phase.AIM:
						aim_drag = true
					elif event.double_click or phase == Phase.HOP:
						_action(mark, event.button_index == MOUSE_BUTTON_RIGHT or double_toggle, false)
		elif not event.pressed and aim_drag:
			aim_drag = false
			if phase == Phase.AIM:
				_throw(cursor)

func _aim(direction: Vector2) -> void:
	if phase not in [Phase.AIM, Phase.HOP]:
		return
	var start := center(cursor)
	var index := cursor
	var score := INF
	for i in range(FIELD[level].size()):
		var offset := center(i) - start
		if offset.dot(direction) < 10:
			continue
		var weight := offset.length() + absf(offset.cross(direction)) * 2.8
		if weight < score:
			index = i
			score = weight
	cursor = index

func _action(mark: int, doubled: bool, advance: bool) -> void:
	match phase:
		Phase.DEMO: _finish_demo()
		Phase.AIM: _throw(mark)
		Phase.HOP: _jump(mark, doubled)
		Phase.DONE:
			if advance: level = mini(level + 1, 4)
			_prepare()

func center(index: int) -> Vector2:
	var at: Vector2 = FIELD[level][index]
	return Vector2(263 + at.x * 64, 108 + at.y * 42)

func _hit(point: Vector2) -> int:
	for i in range(FIELD[level].size()):
		if box(center(i), Vector2(59, 39)).has_point(point):
			return i
	return -1

func _finish_demo() -> void:
	phase = Phase.AIM
	cursor = 0
	clock = 0
	note = "投瓦片压第 %d 格，来回都要跳过它。" % (targets[blocked.size()] + 1)

func _throw(mark: int) -> void:
	cursor = mark
	stone_to = center(mark)
	phase = Phase.THROW
	clock = 0
	game.sound.cue("hop_tile", 0.05)

func _finish_throw() -> void:
	if cursor != targets[blocked.size()]:
		phase = Phase.AIM
		note = "瓦片落在别格了，拾起来再投第 %d 格。" % (targets[blocked.size()] + 1)
		return
	blocked.append(cursor)
	if blocked.size() < targets.size():
		_finish_demo()
		return
	order.clear()
	for i in range(FIELD[level].size()):
		if i not in blocked: order.append(i)
	for i in range(FIELD[level].size() - 2, -1, -1):
		if i not in blocked: order.append(i)
	phase = Phase.HOP
	cursor = 0
	note = "沿刚才的路线跳。跳过画了斜线的压格。"

func _jump(mark: int, doubled: bool) -> void:
	var required := order[turn]
	var need_double: bool = required in DOUBLE[level]
	if mark in blocked:
		just_wrong = mark
		turn = 0
		cursor = order[0]
		foot = Vector2(256, 340)
		hop_anim = 0
		double_toggle = false
		note = "踩到压瓦格了！从起点重跳，注意跨过画斜线的格。"
		return
	if mark != required or need_double != doubled:
		just_wrong = mark
		double_toggle = false
		if mark != required:
			note = "顺序不对：下一格应跳第 %d 格（%s脚）。" % [required + 1, "双" if need_double else "单"]
		else:
			note = "脚法不对：第 %d 格需要%s脚（按 F 或右键切换双脚）。" % [required + 1, "双" if need_double else "单"]
		return
	note = "到尽头转身，原路绕格回来。" if turn + 1 >= (order.size() + 1) / 2 else "稳！准备跳第 %d 格。" % (order[mini(turn + 1, order.size() - 1)] + 1)
	just_wrong = -1
	double_toggle = false
	takeoff = foot
	land = center(mark)
	foot = land
	hop_anim = 0.22
	game.sound.cue("hop_tile", 0.05)
	turn += 1
	if turn >= order.size():
		phase = Phase.DONE
		best = maxi(best, level + 1)
		save_trace("modern", "hopscotch_best_level", best)
		game.journey.activities.world.record("hop", true)
		note = "折返回起点，瓦片也拾好了。"

func tick(delta: float) -> void:
	age += delta
	clock += delta
	hop_anim = maxf(0, hop_anim - delta)
	if phase == Phase.DEMO and clock >= FIELD[level].size() * 0.52 + 0.39:
		_finish_demo()
	elif phase == Phase.THROW and clock >= 0.39:
		_finish_throw()

func draw_stage(view: Stage) -> void:
	view.tex(ART, "hopscotch_court_bg", view.ART)
	view.hint = "Space/Enter 下一关 · R 重玩 · [ / ] 换关 · Esc 离开" if phase==Phase.DONE else "点击/Space 跳 · WASD/方向选格 · F 单双脚 · [ / ] 换关 · R 重看 · Esc 离开"
	for i in range(FIELD[level].size()):
		var at := center(i)
		var cell := box(at, Vector2(60,38))
		var preview := phase == Phase.DEMO and int(clock / 0.52) == i
		var loaded := i in blocked
		var dead := i == just_wrong
		var ink := Color("f9dfa1") if preview else (Color("f0b094") if dead or loaded else Color("ddd2b4"))
		if preview or loaded:
			view.draw_rect(cell, Color(ink, 0.20))
		if i == cursor and phase != Phase.DEMO:
			view.draw_rect(cell.grow(-3), Color("f3cd82"), false, 1)
		view.draw_rect(cell, ink, false, 2)
		view.draw_line(cell.position + Vector2(1, 3), Vector2(cell.end.x - 4, cell.position.y + 2), Color(ink, 0.55), 1, true)
		view.center(str(i + 1) + ("双" if i in DOUBLE[level] else ""), at + Vector2(0, 5), 14, ink)
		if i in DOUBLE[level]:
			view.draw_line(at + Vector2(-13,10),at + Vector2(-3,10), ink,1.5)
			view.draw_line(at + Vector2(3,10),at + Vector2(13,10), ink,1.5)
		if loaded and phase != Phase.DONE:
			view.draw_line(cell.position + Vector2(5,5),cell.end - Vector2(5,5),ink,2)
			view.part(ART, "throw_tile", box(at + Vector2(7,-5), Vector2(28, 25)))
	var at := foot
	if hop_anim > 0:
		var air := 1.0 - hop_anim / 0.22
		at = takeoff.lerp(land, air) - Vector2(0, 17 * sin(PI * air))
		for i in range(6):
			var spread := 5.0 + air * 13.0
			view.draw_circle(land + Vector2(cos(i * 1.5),sin(i * 1.5) * 0.42) * spread, 1.5, Color(0.96,0.85,0.63,1.0-air))
	view.draw_arc(at + Vector2(0,8),7,0,TAU,22,Color("f5d19a"),2,true)
	if phase in [Phase.AIM, Phase.THROW, Phase.DONE]:
		var f := clampf(clock / 0.39, 0, 1) if phase == Phase.THROW else 0.0
		var tile := stone_from.lerp(stone_to, f) - Vector2(0, 67 * sin(f * PI))
		view.part(ART, "throw_tile", box(tile, Vector2(32, 28)), f * 120)
	view.draw_rect(Rect2(500, 82, 228, 279), Color(0.16,0.23,0.22,0.91))
	view.center(TITLES[level],Vector2(613,111),21)
	view.center("第 %d 关 · 纪录 %d" % [level+1,best],Vector2(613,137),14,view.MODERN)
	var explanation := note
	for i in range(0, explanation.length(), 13):
		view.text(explanation.substr(i,13),Vector2(520,175+(i/13)*24),15)
	view.text("双印格 · 双脚落地", Vector2(521,246),15)
	view.button(TILE_BUTTON, "下一关 · Enter" if phase == Phase.DONE else ("投瓦 · Space" if phase == Phase.AIM else ("双脚已选 · F" if double_toggle else "切换双脚 · F")), phase == Phase.DONE)
	view.button(REPLAY,"重看路线 · R")
