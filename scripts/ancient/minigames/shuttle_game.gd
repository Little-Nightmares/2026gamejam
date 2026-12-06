extends "res://scripts/ancient/minigames/resident_activity.gd"

const Run = preload("res://scripts/ancient/minigames/ancient_run.gd")
var run := Run.new()
var round_best := 0
var falls := 0
const ART := "mg_12_shuttlecock"
const FLOOR := 295.0
const MOVE := Rect2(38, 113, 691, 197)
var x := 384.0
var foot := 384.0
var foot_target := 384.0
var height := 0.0
var dx := 0.0
var dy := 0.0
var age := 0.0
var wind := 0.0
var active := false
var left := false
var right := false
var pointer_control := false
var combo := 0
var score := 0
var high_flight := false
var doubles := 0
var special: Array = []
var best := 0
var flair := 0.0
var note := "先开毽，再跟着地面的落点跑。"

func _init(chapter) -> void:
	open(chapter, "巷口踢毽子", "看影子接落点", "ancient")
	var data: Dictionary = game.state.ancient_trace("shuttlecock_records", {})
	best = int(data.get("max_combo", game.state.results.get("ancient.shuttle", 0)))
	special = data.get("special_chains", []).duplicate()

func input(event: InputEvent) -> void:
	if run.reviewing:
		match run.command(stage,event):
			1:game.journey.activities.cancel()
			2:game.journey.activities.restart_ancient()
		return
	if event is InputEventKey and not event.echo:
		match event.physical_keycode:
			KEY_A, KEY_LEFT: left = event.pressed
			KEY_D, KEY_RIGHT: right = event.pressed
			KEY_SPACE:
				if event.pressed: kick(0)
			KEY_W, KEY_UP:
				if event.pressed: kick(1)

	elif event is InputEventMouseMotion:
		var at := stage.local_point(event)
		if MOVE.has_point(at):
			foot_target = at.x
			pointer_control = true
	elif event is InputEventMouseButton and event.pressed:
		var at := stage.local_point(event)
		if MOVE.has_point(at):
			foot_target = at.x
			pointer_control = true
			if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				kick(int(event.button_index == MOUSE_BUTTON_RIGHT))
		elif event.button_index == MOUSE_BUTTON_LEFT and Rect2(64, 325, 640, 32).has_point(at):
			kick(int(at.x >= 384))

func tick(delta: float) -> void:
	if run.reviewing:return
	run.tick(delta,game)
	if run.done():
		var quality := mini(100, round_best * 8 + doubles * 4)
		run.review(game,"shuttle",quality,["最高连踢 %d · 双倍接毽 %d 次"%[round_best,doubles],"本轮落地 %d 次"%falls],[])
		return
	age += delta
	var virtual := float(right) - float(left)
	if virtual != 0:
		pointer_control = false
		foot += virtual * delta * 325.0
	elif pointer_control:
		foot = move_toward(foot, foot_target, delta * 550)
	foot = clampf(foot, 65, 705)
	var phase_noise := float(run.seed%17)*0.19 if run.phase>0 else 0.0
	var gain: float = [1.0,1.42,1.82][run.phase]
	wind = float(gain)*(34.0*sin(age*0.74+phase_noise)+24.0*sin(age*1.37+1.2))

	flair = maxf(0, flair - delta)
	if not active:
		return
	var t := minf(delta, 0.08)
	dx += (wind - dx * 0.19) * t
	x += dx * t
	if x < 58 or x > 713:
		dx *= -0.56
		x = clampf(x, 58, 713)
	dy -= 440.0 * t
	height += dy * t
	if height <= 0.0:
		active = false
		falls+=1
		height = 0
		game.sound.cue("sack_thud",0.05,240)
		note = "本轮 %d 连踢 · %d 分。随时开下一轮。" % [combo, score]

func landing_x() -> float:
	var time := maxf(0.0,(dy + sqrt(dy*dy+880.0*height))/440.0)
	var forecast := x
	var vx := dx
	var t := age
	while time > 0.0:
		var dt := minf(time,0.05)
		t += dt
		var gust: float = [1.0,1.42,1.82][run.phase]
		var offset := float(run.seed%17)*0.19 if run.phase>0 else 0.0
		vx += (gust*(34.0*sin(t*0.74+offset)+24.0*sin(t*1.37+1.2))-vx*0.19)*dt
		forecast += vx*dt
		if forecast < 58 or forecast > 713:
			vx *= -0.56
			forecast = clampf(forecast,58,713)
		time -= dt
	return forecast

func in_window() -> bool:
	return active and dy < 0 and height >= 13 and height <= 55 and absf(x-foot) <= 48

func kick(style: int) -> void:
	var high := style == 1
	if not active:
		active = true
		x = foot
		height = 19
		dy = 330 if high else 237
		dx = 32
		combo = 0
		score = 0
		high_flight = high
		note = "跟着地面的落点，等毽子落进金环。"
		game.sound.cue("shuttle_kick",0.04)
		return
	if not in_window():
		note = "先到落点下，等毽子落进金环。"
		return
	var doubled := high_flight
	combo += 1
	score += 2 if doubled else 1
	if doubled: doubles += 1
	round_best = maxi(round_best,combo)
	high_flight = high
	flair = 0.34
	run.flash = 0.20
	note = "完美接高毽 · +2 分" if doubled else ("高踢 · 下次接住得 2 分" if high else "完美轻踢 · +1 分")
	dx = -dx*0.53 + clampf((x-foot)*2.4,-62,62)
	if absf(dx)<24:
		dx += 46.0*(-1 if x>384 else 1)
	dy = 340 if high else 236
	height = maxf(19,height)
	game.sound.cue("shuttle_kick",0.025,70,1.06+0.035*mini(combo,10),-1.0)
	if combo > best:
		best = combo
		save_trace("ancient","shuttlecock_records",{"max_combo":best,"special_chains":special.duplicate()})
		update_result("ancient.shuttle",best,"shuttle")
func draw_stage(view: Stage) -> void:
	view.tex(ART, "shuttle_alley_bg", view.ART)
	view.hint = "A/D 或鼠标接落点 · Space / 左键 轻踢 · W / 右键 高踢 · Esc 离开"
	var caster := Vector2(foot, FLOOR + 4)
	ellipse(view, caster, 21, 4, Color(0.20, 0.22, 0.19, 0.40))
	view.draw_arc(caster - Vector2(0, 7), 11, PI * 0.15, PI * 0.85, 23, Color("efd092"), 2, true)
	var ball := Vector2(x, FLOOR - height)
	var landing := landing_x() if active else foot
	var shadow_size := lerpf(14.0, 33.0, clampf(height / 148, 0, 1))
	ellipse(view, Vector2(landing, FLOOR), shadow_size, shadow_size * 0.21, Color(0.15, 0.16, 0.14, 0.30 - minf(0.16, height * 0.001)))
	view.draw_arc(Vector2(landing,FLOOR),30,0,TAU,32,Color("eac58d"),1.5,true)
	var ring := Color("fff0a8") if in_window() else Color(0.93,0.72,0.35,0.53)
	view.draw_arc(Vector2(foot,FLOOR-34),21,0,TAU,28,ring,2,true)
	var flag := Vector2(52, 89)
	var flag_wind := wind if absf(wind) > 4.0 else (4.0 if wind >= 0.0 else -4.0)
	view.draw_line(flag, flag + Vector2(0, 79), Color("504437"), 3)
	view.draw_colored_polygon(PackedVector2Array([flag, flag + Vector2(flag_wind * 1.24, 9 + absf(sin(age * 10)) * 5), flag + Vector2(flag_wind * 0.84, 22), flag + Vector2(0, 13)]), Color("bf7857"))
	if active:
		for i in range(6):
			var t := i * 0.046
			var at := ball + Vector2(-dx * t, dy * t + 220.0 * t * t)
			if at.y < FLOOR:
				view.part(ART, "shuttlecock", box(at, Vector2(39, 45)), age * 170 + i * 15, Color(1, 0.87, 0.63, (0.36 if flair > 0 else 0.13) * (1 - i / 7.0)))
	view.part(ART, "shuttlecock", box(ball, Vector2(43, 53)), (age * (310 if flair > 0 else 132) if active else -5))
	view.bubble(note, Vector2(381, 89), flair > 0.0)
	view.text("%d 连踢 · 最高 %d" % [combo,best], Vector2(545, 124), 18)
	view.button(Rect2(64,325,303,33),"轻踢 · Space / 左键",in_window())
	view.button(Rect2(400,325,304,33),"高踢 · W / 右键",high_flight)
	run.draw(view,["看影开毽","穿巷风 · 跟住落点","风渐大 · 接高毽得双分"][run.phase],false)
