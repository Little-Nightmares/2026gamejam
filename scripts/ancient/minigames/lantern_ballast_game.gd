
extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const ASSET := "mg_09_toy_boat_balance"
const PARTS := {
	"heavy_battery":{"name":"重电池", "art":"battery_02", "weight":1.42, "thrust":1.63, "stability":0.0},
	"light_battery":{"name":"轻电池", "art":"light_battery", "weight":0.47, "thrust":0.78, "stability":0.0},
	"waterproof_tape":{"name":"防水胶带", "art":"waterproof_tape", "weight":0.19, "thrust":0.0, "stability":0.43},
	"lead_weight":{"name":"配重铅片", "art":"lead_weight", "weight":0.86, "thrust":0.0, "stability":0.10},
}
const IDS := ["heavy_battery", "light_battery", "waterproof_tape", "lead_weight"]
const SLOT_OFFSET := [Vector2(-42, 0), Vector2.ZERO, Vector2(42, 0)]
const POOL := Rect2(48, 312, 380, 52)
const LAUNCH := Rect2(544, 323, 174, 32)
const RECOVER := Rect2(449, 323, 114, 32)
const CONFIRM := Rect2(573, 323, 146, 32)
const ORIGIN := Vector2(432, 241)
const RUN_TIME := 3.0

var game
var stage: Stage
var slots: Array = ["", "", ""]
var history: Array[Array] = []
var selected_part := 0
var selected_slot := 1
var choosing_slot := false
var drag := ""
var drag_slot := -1
var pointer := Vector2.ZERO
var age := 0.0
var trial_age := -1.0
var tipped := false
var at := ORIGIN
var heading := 0.0
var roll := 0.0
var velocity := Vector2.ZERO
var trail := PackedVector2Array()
var tuning: Dictionary = {}
var motor_force := 0.4
var outcome: Dictionary = {}
var hint := ""

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "灯船配重试漂", "小满的侧流试航槽", "future")
	var saved: Dictionary = game.state.trace("future", "lantern_ballast", {})
	for item in saved.get("items", []):
		slots[int(item.slot)] = item.part_id

static func profile(slots: Array) -> Dictionary:
	var items := []
	var weight := 0.72
	var torque := 0.0
	var thrust := 0.40
	var stability := 1.0
	for slot in range(slots.size()):
		var name: String = slots[slot]
		if name.is_empty():
			continue
		var part: Dictionary = PARTS[name]
		weight += part.weight
		thrust += part.thrust
		torque += float(slot - 1) * part.weight
		stability += part.stability
		items.append({"part_id":name, "slot":slot})
	var balance := clampf(torque / weight, -1, 1)
	var drift := clampf(balance * 1.70 / stability + 0.23 / weight, -1, 1)
	var accel := clampf(thrust / (0.50 + pow(weight, 1.65) * 0.74), 0.18, 2.2)
	return {"items":items, "total_weight":weight, "lr_balance":balance, "drift_tendency":drift, "accel_factor":accel}

func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_A, KEY_LEFT: _shift(-1)
			KEY_D, KEY_RIGHT: _shift(1)
			KEY_TAB: choosing_slot = not choosing_slot
			KEY_1, KEY_2, KEY_3, KEY_4:
				selected_part = event.physical_keycode - KEY_1
				choosing_slot = false
			KEY_SPACE:
				if trial_age < 0:
					_place(IDS[selected_part], selected_slot)
					choosing_slot = true
			KEY_BACKSPACE, KEY_DELETE:
				if trial_age >= 0:
					_recover()
				elif choosing_slot and not slots[selected_slot].is_empty():
					history.append(slots.duplicate())
					slots[selected_slot]=""
				elif event.physical_keycode==KEY_BACKSPACE and not history.is_empty():
					slots = history.pop_back()
			KEY_ENTER, KEY_KP_ENTER:
				if trial_age < 0:
					_launch()
				else:
					_confirm()
			KEY_R:
				if trial_age >= 0:
					_recover()
		return
	if event is InputEventMouseMotion and not drag.is_empty():
		pointer = stage.local_point(event).clamp(Stage.ART.position + Vector2(28, 24), Stage.ART.end - Vector2(28, 24))
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var point := stage.local_point(event)
	if event.pressed:
		if trial_age >= 0:
			if RECOVER.has_point(point):
				_recover()
			elif CONFIRM.has_point(point):
				_confirm()
		elif LAUNCH.has_point(point):
			_launch()
		elif POOL.has_point(point):
			selected_part = clampi(int((point.x - POOL.position.x) / 95), 0, 3)
			drag = IDS[selected_part]
			pointer = point
			drag_slot = -1
		else:
			var slot := _hit_slot(point)
			if slot >= 0:
				selected_slot = slot
				choosing_slot = true
				drag_slot = slot
				drag = slots[slot]
				pointer = point
	elif not drag.is_empty():
		var slot := _hit_slot(point)
		if slot >= 0:
			_place(drag, slot, drag_slot)
		drag = ""
		drag_slot = -1

func _shift(direction: int) -> void:
	if trial_age >= 0:
		return
	if choosing_slot:
		selected_slot = posmod(selected_slot + direction, slots.size())
	else:
		selected_part = posmod(selected_part + direction, IDS.size())

func _hit_slot(point: Vector2) -> int:
	for i in range(SLOT_OFFSET.size()):
		if point.distance_to(ORIGIN + SLOT_OFFSET[i]) <= 21:
			return i
	return -1

func _place(part: String, slot: int, from := -1) -> void:
	if from == slot:
		return
	history.append(slots.duplicate())
	if history.size() > 48:
		history.pop_front()
	var old: String = slots[slot]
	slots[slot] = part
	if from >= 0:
		slots[from] = old
	game.sound.cue("chair_move", 0.05)

func _launch() -> void:
	tuning = profile(slots)
	if tuning.items.size() < 2:
		hint = "小满：先装两件，船就可以试漂。"
		return
	trial_age = 0.0
	motor_force = 0.40
	for item in tuning.items:
		motor_force += PARTS[item.part_id].thrust
	tipped = false
	at = ORIGIN
	velocity = Vector2.ZERO
	heading = 0.0
	roll = 0.0
	trail = PackedVector2Array([at])
	game.sound.cue("splash", 0.03)

func _recover() -> void:
	trial_age = -1.0
	hint = "小满：捞回来啦，换个舱位再试。"
	game.sound.cue("splash", 0.03)

func _confirm() -> void:
	if tipped:
		hint = "小满：船侧翻了！先捞起调整配重再试漂。"
		game.sound.cue("ui_pause", 0.01, 120, 0.72, -2)
		return
	if trial_age >= 1.45:
		outcome = tuning.duplicate(true)
	elif trial_age >= 0.0:
		hint = "小满：再看一秒，稳过侧流才能确认！"
		game.sound.cue("ui_pause", 0.01, 120, 0.78, -3)

func tick(delta: float) -> void:
	age += delta
	if trial_age < 0 or trial_age >= RUN_TIME:
		return
	var left := minf(delta, RUN_TIME - trial_age)
	while left > 0.00001:
		var dt := minf(left, 1.0 / 60.0)
		_simulate(dt)
		left -= dt
	if trial_age > RUN_TIME - 0.00001:
		trial_age = RUN_TIME

func _simulate(dt: float) -> void:
	trial_age += dt
	var mass: float = tuning.total_weight
	var balance: float = tuning.lr_balance
	var resistance := 1.0 / (0.72 + mass * 0.47)
	var tape := 0.0
	for part in slots:
		if part == "waterproof_tape":
			tape += 1.0
	var current := 25.0 + 12.0 * sin(trial_age * 4.3)
	var wanted_roll := balance * (1.33 - 0.14 * tape) + sin(trial_age * 8.3) * 0.12 * resistance
	roll = lerpf(roll, wanted_roll, 1 - exp(-dt * 4.1))
	heading += balance * dt * 0.78 / (1 + 0.18 * mass + 0.24 * tape)
	if not tipped and absf(roll) > 0.68 and trial_age > 1.23:
		tipped = true
		game.sound.cue("splash")
	var thrust: float = (34.0 + 15.0 * motor_force) * (0.0 if tipped else 1.0)
	var desired := Vector2(current * resistance / (1.0 + 0.22 * tape) + sin(heading) * thrust, -cos(heading) * thrust)
	velocity = velocity.lerp(desired, 1 - exp(-dt * (0.68 + tuning.accel_factor)))
	at = (at + velocity * dt).clamp(Vector2(126, 104), Vector2(650, 252))
	if trail[-1].distance_to(at) > 4.0:
		trail.append(at)

func draw_stage(view: Stage) -> void:
	view.tex(ASSET, "test_tank_bg", view.ART)
	view.hint = "拖拽/Space 放入 · A/D 选件槽 · Tab 切换 · Del 取下 · Enter 试漂/确认 · R 捞起 · Esc 离开"
	for row in range(5):
		for mark in range(10):
			var x := 58.0 + fposmod(mark * 68.0 + age * (46.0 + row * 4) + row * 12, 646.0)
			var y := 111.0 + row * 28.0
			var op := 0.31 + 0.17 * sin(age * 2 + mark)
			view.draw_polyline(PackedVector2Array([Vector2(x, y + 2), Vector2(x + 12, y), Vector2(x + 22, y + 2)]), Color(0.62, 0.91, 0.86, op), 1.5, true)
	if trail.size() > 1 and trial_age >= 0:
		view.draw_polyline(trail, Color(0.73, 0.87, 0.75, 0.61), 2, true)
	var moving := trial_age >= 0
	var pos := at if moving else ORIGIN
	var angle := rad_to_deg(heading) + roll * 22.0 if moving else 0.0
	var mass: float = tuning.total_weight if moving else profile(slots).total_weight
	var draft := clampf((mass - 0.72) * 0.10, 0, 0.49)
	var boat_size := Vector2(157 * (1.0 - absf(roll) * 0.22), 102)
	view.glow(pos + Vector2(0, 9), 64, Color(0.08, 0.16, 0.22, 0.20 + draft))
	view.part(ASSET, "small_lamp_boat_top", Rect2(pos - boat_size * 0.5, boat_size), angle, Color("f0e6b4").lerp(Color("7faeab"), draft))
	for slot in range(slots.size()):
		var center: Vector2 = pos + SLOT_OFFSET[slot].rotated(deg_to_rad(angle))
		if not moving:
			view.draw_arc(center, 19, 0, TAU, 26, Color("eccc89") if slot == selected_slot else Color("a68c67"), 1.5, true)
			view.center(["左", "中", "右"][slot], center + Vector2(0, 43), 13)
		if not slots[slot].is_empty() and drag_slot != slot:
			_part(view, slots[slot], center, 37, angle)
	for i in range(IDS.size()):
		var item: String = IDS[i]
		var box := Rect2(POOL.position + Vector2(i * 95, 0), Vector2(84, 49))
		view.button(box, "", i == selected_part and not choosing_slot)
		_part(view, item, box.get_center() - Vector2(0, 9), 38, 0)
		view.center(PARTS[item].name, box.get_center() + Vector2(0, 18), 12)
	if moving:
		var note := "小满：有点进水，我帮你托住了。" if tipped else ("小满：船停稳了，留这套也行。" if trial_age >= RUN_TIME else "侧流从左吹过，看看航迹。")
		view.bubble(note, Vector2(400, 84), tipped)
		view.text("吃水 %s　%s" % ["较深" if mass > 2.35 else "较浅", "左倾" if roll < -0.13 else ("右倾" if roll > 0.13 else "接近平稳")], Vector2(456, 303), 14)
		view.button(RECOVER, "捞起调整 · R")
		view.button(CONFIRM, "确认当前方案", true)
	else:
		view.button(LAUNCH, "下水试漂 · Enter", true)
		if not hint.is_empty():
			view.bubble(hint, Vector2(398, 84))
	if not drag.is_empty():
		_part(view, drag, pointer, 50, 0)

func _part(view: Stage, part: String, center: Vector2, width: float, angle: float) -> void:
	var size := Vector2(width, width * 0.70)
	view.part(ASSET, PARTS[part].art, Rect2(center - size * 0.5, size), angle)

func cancel() -> void:
	stage.close()
