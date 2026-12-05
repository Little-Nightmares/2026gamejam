extends "res://scripts/ancient/minigames/resident_activity.gd"

const ART := "mg_15_stone_skipping"
const ORIGIN := Vector2(137, 286)
const TRAY := Rect2(55, 319, 443, 39)
const RESET := Rect2(548, 321, 151, 33)
const NAMES := ["扁平青石片", "较重鹅卵片", "不规则棱石"]
const MATERIALS := [
	{"art":"flat_skipping_stone","angle":0.32,"retention":0.86,"threshold":3.0,"speed":1.00},
	{"art":"heavy_stone","angle":0.226,"retention":0.81,"threshold":4.3,"speed":1.26},
	{"art":"irregular_stone","angle":0.30,"retention":0.84,"threshold":3.25,"speed":1.04},
]
const GRAVITY := 9.81
enum Phase { READY, AIM, FLIGHT, LANDED }
var phase := Phase.READY
var selected := 0
var angle := 6.0
var age := 0.0
var hold_time := 0.0
var drag_start := Vector2.ZERO
var drag_shadow := Vector2.ZERO
var flick_speed := 0.0
var keyboard := false
var pos := Vector3.ZERO
var velocity := Vector3.ZERO
var hits: Array[Vector3] = []
var ripples: Array[Dictionary] = []
var spin := 0.0
var best := 0
var furthest := 0.0
var note := ""
var random := RandomNumberGenerator.new()

func _init(chapter) -> void:
	open(chapter, "蓄力打水漂", "晚风里的河面", "future")
	random.randomize()
	best = int(game.state.trace("future","stone_skip_max",game.state.results.get("future.skips",0)))
	furthest = float(game.state.trace("future","stone_skip_distance_m",0))
	note = "青石宽容，鹅卵片跳得远，棱石会偏转。"

func input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if event.pressed:
			match key:
				KEY_1, KEY_2, KEY_3: _choose(key - KEY_1)
				KEY_A, KEY_LEFT: _choose(posmod(selected - 1, 3))
				KEY_D, KEY_RIGHT: _choose(posmod(selected + 1, 3))
				KEY_W, KEY_UP: angle = minf(25, angle + 1.5)
				KEY_S, KEY_DOWN: angle = maxf(0, angle - 1.5)
				KEY_R: _reset()
				KEY_SPACE: _begin(true, ORIGIN)
		elif key == KEY_SPACE and phase == Phase.AIM and keyboard:
			_launch(lerpf(4.2, 17.4, smoothstep(0.0,1.18,hold_time)), angle)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		if event.pressed:
			if TRAY.has_point(at):
				_choose(clampi(int((at.x - TRAY.position.x) / 147),0,2))
			elif RESET.has_point(at):
				_reset()
			elif Stage.ART.has_point(at):
				_begin(false, at)
		elif phase == Phase.AIM and not keyboard:
			var pull := drag_shadow
			var tilt := maxf(0.0, pull.y) / maxf(24.0, pull.length()) * 27
			_launch(4.9 + minf(13.0, pull.length() * 0.091 + flick_speed * 0.0025), tilt)
	elif event is InputEventMouseMotion and phase == Phase.AIM and not keyboard:
		drag_shadow = (stage.local_point(event) - drag_start).limit_length(168.0)
		flick_speed = clampf(event.velocity.length(),0,1180)

func _choose(index: int) -> void:
	if phase != Phase.FLIGHT:
		selected = index

func _begin(by_key: bool, at: Vector2) -> void:
	if phase == Phase.FLIGHT:
		return
	phase = Phase.AIM
	hold_time = 0
	drag_start = at
	drag_shadow = Vector2.ZERO
	flick_speed = 0
	keyboard = by_key

func _launch(speed: float, degrees: float) -> void:
	var material: Dictionary = MATERIALS[selected]
	phase = Phase.FLIGHT
	hits.clear()
	ripples.clear()
	pos = Vector3(0, 0.18, 0)
	spin = random.randf_range(-1,1)
	var aim := deg_to_rad(degrees)
	var side := clampf(drag_shadow.x + absf(drag_shadow.y), -140, 95) * 0.001 if not keyboard else 0.0
	speed *= float(material.speed)
	velocity = Vector3(cos(aim) * speed, sin(aim) * speed, side * speed)
	note = "留心石片触水后的角度。"
	game.sound.cue("stone_skip", 0.03)

func tick(delta: float) -> void:
	age += delta
	for i in range(ripples.size()-1,-1,-1):
		if age - float(ripples[i].age) > 2.4:
			ripples.remove_at(i)
	if phase == Phase.AIM:
		hold_time = minf(1.38, hold_time + delta)
	elif phase == Phase.FLIGHT:
		var remaining := delta
		while remaining > 0.0001 and phase == Phase.FLIGHT:
			var step := minf(1.0 / 120.0, remaining)
			_simulate(step)
			remaining -= step

func _simulate(dt: float) -> void:
	velocity.y -= GRAVITY * dt
	velocity.x *= exp(-dt * 0.05)
	if selected == 2:
		velocity.z += spin * dt * 0.58
	var next := pos + velocity * dt
	if next.y > 0 or velocity.y >= 0:
		pos = next
		return
	var fraction := pos.y / maxf(0.0001,pos.y - next.y)
	pos = pos.lerp(next, clampf(fraction,0,1))
	pos.y = 0
	var material: Dictionary = MATERIALS[selected]
	var horizontal := Vector2(velocity.x,velocity.z).length()
	var impact := atan2(-velocity.y,horizontal)
	ripples.append({"point":pos,"age":age})
	var tolerance := float(material.angle) + (random.randf_range(-0.10,0.14) if selected == 2 else 0.0)
	if impact > tolerance or horizontal < float(material.threshold):
		_land()
		return
	hits.append(pos)
	var retention := float(material.retention) + (random.randf_range(-0.11,0.09) if selected == 2 else 0.0)
	velocity.x *= retention
	velocity.z = velocity.z * retention + (spin * 0.49 if selected == 2 else 0.0)
	velocity.y = maxf(0.32, -velocity.y * (0.48 + retention * 0.16))
	pos.y = 0.006
	game.sound.cue("splash",0.08,100)

func _land() -> void:
	phase = Phase.LANDED
	var distance := Vector2(pos.x,pos.z).length()
	var count := hits.size()
	note = "%d 连跳 · %.1f 米，随时能再抛。" % [count,distance]
	best = maxi(best, count)
	if game.state.trace("future","stone_skip_max") != best:
		save_trace("future","stone_skip_max",best)
		update_result("future.skips",best)
	if distance > furthest:
		furthest = distance
		save_trace("future","stone_skip_distance_m",furthest)
	game.sound.cue("splash",0.06,80)

func _reset() -> void:
	phase = Phase.READY
	hits.clear()
	ripples.clear()
	note = "靠手感选角度和出手的劲。"

func screen_point(point: Vector3) -> Vector2:
	var range_factor := 1.0 - exp(-point.x / 32.0)
	return ORIGIN + Vector2(range_factor * 518.0, -range_factor * 79.0 + point.z * 3.6 - point.y * 62.0)

func draw_stage(view: Stage) -> void:
	view.tex(ART,"stone_skip_river_bg",view.ART)
	view.hint = "1–3 选石　 W/S 调角　 按住 Space 蓄力松手　 或向后下拖再甩出　 R 再来　 Esc 离开"
	for i in range(1,6):
		var at := screen_point(Vector3(i * 8,0,0))
		view.text("%d 米" % (i * 8),at + Vector2(-5,28),11,Color("bed1ce"))
	for record in ripples:
		var t: float = age - record.age
		var frame := mini(4,int(t * 8))
		var at := screen_point(record.point)
		var size := Vector2(52,23) * (1 + t * 1.2)
		view.part(ART,"ripple_0%d" % frame,box(at,size),0,Color(0.83,0.94,0.91,maxf(0.1,0.92-t*0.30)))
	if phase in [Phase.FLIGHT,Phase.LANDED]:
		for i in range(hits.size()):
			view.text(str(i+1),screen_point(hits[i])+Vector2(-3,-11),12,Color("f0d5a0"))
	else:
		var arm := drag_shadow * 0.58 if phase == Phase.AIM and not keyboard else Vector2(-minf(29,hold_time*22),2)
		var at := (ORIGIN + arm).clamp(Vector2(56,166),Vector2(201,300))
		view.part(ART,"charge_angle_arc",Rect2(ORIGIN - Vector2(30,59),Vector2(107,95)),0,Color(1,1,1,0.34))
		var aim := angle
		if phase == Phase.AIM and not keyboard:
			aim = maxf(0.0, drag_shadow.y) / maxf(24.0, drag_shadow.length()) * 27
		view.draw_line(at, at + Vector2(42, 0).rotated(-deg_to_rad(aim)), (Color("78d8a5") if deg_to_rad(aim)<float(MATERIALS[selected].angle) else Color("fb825f")),2,true)
		view.part(ART,MATERIALS[selected].art,box(at,Vector2(47,30)),-aim)
	if phase == Phase.FLIGHT:
		view.part(ART,MATERIALS[selected].art,box(screen_point(pos),Vector2(37,21)),age*(218+absf(spin)*290))
	view.bubble(note,Vector2(377,94),phase == Phase.LANDED)
	view.text("最高 %s 跳　最远 %.1f 米" % [count_label(best),furthest],Vector2(491,135),16)
	for i in range(3):
		var tile := Rect2(TRAY.position + Vector2(i*147,0),Vector2(136,38))
		view.button(tile,"",selected == i)
		view.part(ART,MATERIALS[i].art,box(tile.position+Vector2(27,18),Vector2(37,26)))
		view.text(NAMES[i],tile.position+Vector2(48,24),13)
	view.button(RESET,"再抛一片 · R",phase == Phase.LANDED)
