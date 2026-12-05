
extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const ART := "prop_03_smart_meal_wall"
const PORT := Vector2(196, 182)
const PHONE_HOME := Vector2(136, 294)
const HATCH := Rect2(347, 106, 316, 203)
const COLLECT := Rect2(442, 316, 127, 32)

enum Phase { READY, SCAN, OPEN, RECEIPT }
var game
var stage: Stage
var phase := Phase.READY
var age := 0.0
var phone := PHONE_HOME
var drag := false
var assist := false
var outcome: Dictionary = {}

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "扫码取餐", "温控餐格 · 07", "future")

func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]:
		if phase == Phase.READY:
			assist = true
		elif phase == Phase.OPEN:
			_take()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		if phase == Phase.READY:
			drag = event.pressed and (at.distance_to(phone) < 83 or at.distance_to(PORT) < 55)
			if drag and at.distance_to(PORT) < 55:
				assist = true
			elif not event.pressed and not assist:
				phone = PHONE_HOME
		elif phase == Phase.OPEN and event.pressed and (HATCH.has_point(at) or COLLECT.has_point(at)):
			_take()
	elif event is InputEventMouseMotion and drag and phase == Phase.READY:
		phone = stage.local_point(event).clamp(Vector2(90, 123), Vector2(307, 309))
		if phone.distance_to(PORT) < 55:
			_begin_scan()

func tick(delta: float) -> void:
	age += delta
	if phase == Phase.READY and assist:
		phone = phone.move_toward(PORT, delta * 465)
		if phone.distance_to(PORT) < 8:
			_begin_scan()
	elif phase == Phase.SCAN and age >= 0.55:
		phase = Phase.OPEN
		age = 0
		game.sound.cue("breaker_switch", 0.02)
	elif phase == Phase.RECEIPT and age >= 1.25:
		finish_on_exit()

func finish_on_exit() -> void:
	if phase == Phase.RECEIPT:
		outcome = {"locker_id":7, "collected":true, "receipt_id":"meal-07"}

func _begin_scan() -> void:
	phase = Phase.SCAN
	age = 0
	phone = PORT
	drag = false
	game.sound.cue("future_chime")

func _take() -> void:
	phase = Phase.RECEIPT
	age = 0
	game.sound.cue("ticket_punch", 0.02)

func draw_stage(view: Stage) -> void:
	view.tex(ART, "meal_scanner_closeup", view.ART)
	view.hint = "拖手机到扫码口或按 Space/E　 餐格打开后点击餐盒或按 Space　 Esc 离开"
	var opened := phase >= Phase.OPEN
	var green: float = 0.78 if opened else (sin(age * 5.6) if phase == Phase.SCAN else 0.0)
	view.glow(PORT, 83, Color(0.33, 0.91, 0.63, green * 0.55))
	view.part(ART, "phone_qr_hand", Rect2(phone - Vector2(40, 52), Vector2(83, 106)), -8 if phase == Phase.READY else 0)
	if phase == Phase.SCAN:
		var y := PORT.y - 32 + age * 125
		view.draw_line(Vector2(PORT.x - 43, y), Vector2(PORT.x + 44, y), Color("a2efbf"), 3)
	view.text("07  恒温餐格", Vector2(383, 133), 18, Color("cbe5e6"))
	if opened:
		view.glow(Vector2(506, 225), 126, Color(0.97, 0.81, 0.46, 0.42))
		var door := smoothstep(0.0, 0.23, age) if phase == Phase.OPEN else 1.0
		view.part(ART, "locker_glass", Rect2(351 + door * 185, 145 - door * 26, 288 - 181 * door, 112), -door * 7)
		var tray_y := 195.0 + (45.0 * smoothstep(0, 1.2, age) if phase == Phase.RECEIPT else 0.0)
		view.part(ART, "standard_meal_box", Rect2(427, tray_y, 160, 103))
		if phase == Phase.OPEN:
			view.button(COLLECT, "取出餐盒", true)
	else:
		view.part(ART, "locker_glass", Rect2(351, 145, 288, 113))
	if phase == Phase.RECEIPT:
		var slip := minf(age * 155, 89)
		view.draw_rect(Rect2(611, 226, 45, slip), Color("ebddbb"))
		if slip > 45:
			view.text("07", Vector2(621, 257), 19, Color("4a5e61"))
		view.bubble("电子凭条 · 已取餐", Vector2(518, 328), true)
	elif phase == Phase.READY:
		view.bubble("请出示取餐码", Vector2(496, 317), true)

func cancel() -> void:
	stage.close()
