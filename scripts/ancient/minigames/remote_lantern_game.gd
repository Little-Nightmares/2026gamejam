extends "res://scripts/ancient/minigames/resident_activity.gd"

const Stickers = preload("res://scripts/ancient/minigames/lantern_sticker_game.gd")
const ART := "mg_16_rc_light_boat"
const WATER := Rect2(49, 100, 663, 213)
const DOCK := Vector2(114, 255)
const ZONE_IDS := ["calm_bay","eddy_bend","rapids_shortcut","narrow_bridge"]
const NAMES := ["缓流镜面区","回水湾","急流近路","窄桥洞"]
const GATES := [Vector2(159,221), Vector2(258,244), Vector2(467,185), Vector2(640,172)]
const POSTS := [Vector2(586,115),Vector2(682,115),Vector2(586,213),Vector2(682,213)]
const ZONE_LABELS := [Vector2(127,133),Vector2(278,133),Vector2(446,133),Vector2(632,92)]
const RETURN := Rect2(574, 322, 138, 35)
var tuning: Dictionary
var projection: Texture2D
var age := 0.0
var at := DOCK
var velocity := Vector2.ZERO
var heading := -0.16
var rudder := 0.0
var bank := 0.0
var key_states: Dictionary = {}
var mouse_throttle := false
var mouse_reverse := false
var steer_to := Vector2.ZERO
var touched: Array = []
var unlocked: Array = []
var zone := 0
var wake: Array[Dictionary] = []
var last_wake := -0.2
var contact := 0.0
var note := "小满：顺流去玩，撞墩也能慢慢退出来。"

func _init(chapter) -> void:
	open(chapter,"遥控光影灯船","夜湾 · 分流与回水", "future")
	tuning = game.state.trace("future","lantern_ballast",{
		"total_weight":2.0,"lr_balance":0.0,"drift_tendency":0.0,"accel_factor":1.0,"items":[]
	}).duplicate(true)
	var layout: Array = game.state.trace("future","lantern_stickers",[])
	projection = Stickers.projection_mask(layout)
	unlocked = game.state.trace("future","rc_boat_routes_unlocked",[]).duplicate()

func input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if key == KEY_R and event.pressed:
			_dock()
		elif key in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			key_states[key] = event.pressed
	elif event is InputEventMouseMotion:
		if mouse_throttle or mouse_reverse:
			steer_to = stage.local_point(event)
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		var where := stage.local_point(event)
		if event.pressed and RETURN.has_point(where):
			_dock()
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_throttle = event.pressed and WATER.has_point(where)
		else:
			mouse_reverse = event.pressed and WATER.has_point(where)
		if mouse_throttle or mouse_reverse:
			steer_to = where

func _dock() -> void:
	at = DOCK
	velocity = Vector2.ZERO
	heading = -0.16
	rudder = 0
	bank = 0
	wake.clear()
	note = "小满：船已轻推回缓流，可以接着玩。"

func _key(a: int, b: int) -> bool:
	return key_states.get(a,false) or key_states.get(b,false)

func zone_at(point: Vector2) -> int:
	if point.x >= 552:
		return 3
	if point.x >= 378:
		return 2
	if point.x >= 201:
		return 1
	return 0

func current_at(point: Vector2, time: float) -> Vector2:
	match zone_at(point):
		1:
			var arm := point - Vector2(290, 207)
			return arm.orthogonal().limit_length(95.0) * 0.44 + Vector2(-6,2)
		2:
			return Vector2(44 + sin(point.y * 0.028 + time * 1.6) * 21, -36)
		3:
			return Vector2(-6, 12 + sin(point.x * 0.028) * 8)
	return Vector2(6, sin(time * 0.8) * 4)

func tick(delta: float) -> void:
	var remaining := minf(delta,0.24)
	while remaining > 0.0001:
		var dt := minf(remaining, 1.0/60)
		_sail(dt)
		remaining -= dt
	for i in range(wake.size()-1,-1,-1):
		if age - float(wake[i].age) > 1.30:
			wake.remove_at(i)

func _sail(dt: float) -> void:
	age += dt
	contact = maxf(0,contact - dt)
	var mass: float = tuning.total_weight
	var thrust := float(_key(KEY_W,KEY_UP)) - float(_key(KEY_S,KEY_DOWN))
	var helm := float(_key(KEY_D,KEY_RIGHT)) - float(_key(KEY_A,KEY_LEFT))
	if mouse_throttle or mouse_reverse:
		var arm := steer_to - at
		var goal := arm.angle() + (PI if mouse_reverse else 0.0)
		helm = clampf(angle_difference(heading,goal) * 1.7,-1,1)
		thrust = smoothstep(11,90,arm.length()) * (-0.66 if mouse_reverse else 1.0)
	var turn_rate := 3.18 / (0.68 + mass * 0.29)
	var turn_strength := 0.26 + 0.74 * smoothstep(0,105,velocity.length())
	rudder = move_toward(rudder,helm * turn_rate * turn_strength,dt * (4.9 / (0.77+mass*0.17)))
	var drift: float = tuning.drift_tendency
	var lr: float = tuning.lr_balance
	heading = wrapf(heading + dt * (rudder + drift * 0.17 + lr * 0.15),-PI,PI)
	var forward := Vector2.RIGHT.rotated(heading)
	var motor: float = 107.0 * tuning.accel_factor
	velocity += forward * motor * thrust * dt
	var flow := current_at(at,age) / (0.59 + mass * 0.28)
	velocity += (flow - forward.orthogonal() * velocity.dot(forward.orthogonal()) * 0.25) * dt
	velocity *= exp(-dt*(0.43 + 0.14/(0.7+mass)))
	velocity = velocity.limit_length(172)
	var target := at + velocity*dt
	var clamped := target.clamp(WATER.position + Vector2(9,8),WATER.end - Vector2(9,8))
	if clamped != target:
		if clamped.x != target.x: velocity.x = -velocity.x * 0.36
		if clamped.y != target.y: velocity.y = -velocity.y * 0.36
		_bump("蹭到浅滩，船被水推回来了。")
	at = clamped
	for post in POSTS:
		var normal := at - Vector2(post)
		if normal.length() < 24:
			var outward := normal.normalized() if normal.length() > 0.1 else Vector2.LEFT
			at = post + outward * 25
			velocity = velocity.bounce(outward) * 0.38 if velocity.dot(outward)<0 else velocity + outward * 12
			_bump("轻碰桥墩，松油门倒一下就好。")
	bank = lerpf(bank,lr + rudder * 0.15,1.0-exp(-4.0*dt))
	zone = zone_at(at)
	if velocity.length() > 12 and age - last_wake > 0.095:
		wake.append({"pos":at - forward * 22, "angle":heading,"age":age})
		last_wake = age
	for i in range(GATES.size()):
		if i not in touched and at.distance_to(GATES[i]) < 24:
			_gate(i)

func _bump(message: String) -> void:
	if contact <= 0:
		contact = 1.1
		note = message
		game.sound.cue("boat_crash",0.07,390)

func _gate(index: int) -> void:
	touched.append(index)
	game.sound.cue("rc_boat_gate")
	var id: String = ZONE_IDS[index]
	if id not in unlocked:
		unlocked.append(id)
		save_trace("future","rc_boat_routes_unlocked",unlocked.duplicate())
	note = "%s · 水光门打卡。%s" % [NAMES[index],"四处都到过了，继续顺流逛吧。" if unlocked.size()==4 else ""]
	if unlocked.size()==4 and not game.state.results.has("activity.remote"):
		game.journey.activities.world.record("remote",true)

func draw_stage(view: Stage) -> void:
	view.tex(ART,"rc_bay_water_bg",view.ART)
	view.hint = "W/S 推进倒车　 A/D 转舵　 或按住鼠标左键拖控、右键倒车　 松手滑行　 R 回埠　 Esc 离开"
	for i in range(ZONE_LABELS.size()):
		var name := String(NAMES[i]) + (" ✓" if ZONE_IDS[i] in unlocked else "")
		view.bubble(name,ZONE_LABELS[i],i==zone)
	for row in range(5):
		for col in range(13):
			var p := Vector2(63+col*50+fmod(age*23+row*9,14),153+row*29)
			var flow := current_at(p,age).limit_length(34)
			view.draw_line(p,p+flow*0.52,Color(0.62,0.82,0.79,0.21),1.25,true)
	for i in range(GATES.size()):
		var lit := i in touched
		view.part(ART,"water_light_gate",box(GATES[i],Vector2(62,51)),0,Color("f5dc93") if lit else Color(0.66,0.93,0.88,0.82))
		view.draw_arc(GATES[i],24,0,TAU,36,Color("efcd8b") if lit else Color(0.60,0.83,0.78,0.7),1,true)
	for sample in wake:
		var t: float = age - sample.age
		var size := Vector2(40,23) * (1 + t*0.89)
		view.part(ART,"gold_wake_0%d" % mini(4,int(t*5.5)),box(sample.pos,size),rad_to_deg(sample.angle),Color(1,0.88,0.57,0.60*(1-t/1.30)))
	var bearing := rad_to_deg(heading)
	var draft := clampf((float(tuning.total_weight)-0.72)*0.095,0,0.43)
	var pool := at + Vector2(49.0, 48.0 + sin(age * 2.4) * 3.0).rotated(heading * 0.45)
	pool = pool.clamp(Vector2(130,144), Vector2(636,294))
	view.glow(pool, 73, Color(1.0,0.63,0.24,0.25))
	view.draw_set_transform(pool,heading * 0.26 + sin(age * 2.4) * 0.04)
	view.draw_texture_rect(projection,Rect2(-95,-39,190,78),false,Color(1,0.95,0.79,1))
	view.draw_set_transform(Vector2.ZERO)
	view.part(ART,"rc_lamp_boat",box(at,Vector2(92,53*(1-draft*0.23-absf(bank)*0.13))),bearing,Color("fff0ca").lerp(Color("a8c0b3"),draft))
	view.part(ART,"boat_window_emission",box(at,Vector2(87,46)),bearing,Color(1,0.88,0.56,0.88))
	if mouse_throttle or mouse_reverse:
		view.draw_dashed_line(at,steer_to.clamp(WATER.position,WATER.end),Color(0.92,0.84,0.63,0.45),1,7,true)
	view.center(note,Vector2(400,345),13,Color("f3cf91") if contact>0 else Color("ded1ac"))
	view.text("已到访 %d / 4　吃水 %s" % [unlocked.size(),"较深" if draft>0.18 else "较浅"],Vector2(58,345),17)
	view.button(RETURN,"推回缓流 · R")
