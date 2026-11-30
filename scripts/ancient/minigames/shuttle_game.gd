extends "res://scripts/ancient/minigames/resident_activity.gd"

const Run = preload("res://scripts/ancient/minigames/ancient_run.gd")
var run := Run.new()
var round_best := 0
var footwork := 0
var falls := 0
var tricks := 0
var finale_bonus := 0
var footing := 1.0
const ART := "mg_12_shuttlecock"
const FLOOR := 295.0
const MOVE := Rect2(38, 113, 691, 197)
const STYLES := ["普通接毽", "高踢蓄势", "转身花式"]
const CHAIN_TEXT := {"high_spin":"高踢接转身", "double_turn":"双转身", "windward_turn":"迎风转身"}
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
var last_style := -1
var special: Array = []
var best := 0
var flair := 0.0
var note := "先开毽，沿落点跑位，再选脚法。"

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
			KEY_E, KEY_SHIFT:
				if event.pressed: kick(2)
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
			if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
				kick([MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT].find(event.button_index))
		elif event.button_index == MOUSE_BUTTON_LEFT and Rect2(69, 325, 630, 32).has_point(at):
			kick(clampi(int((at.x - 69) / 210), 0, 2))

func tick(delta: float) -> void:
	if run.reviewing:return
	run.tick(delta,game)
	if run.done():
		var quality:=mini(100,round_best*6+tricks*6+finale_bonus*4+mini(22,footwork))
		run.review(game,"shuttle",quality,["最高连踢 %d · 花式 %d 次"%[round_best,tricks],"落地 %d 次 · 强风接住 %d 次"%[falls,finale_bonus]],["gust_chain"] if finale_bonus>=3 else [])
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
	if run.phase>0:
		var traveling:=virtual!=0 or (pointer_control and absf(foot-foot_target)>24)
		footing=clampf(footing+delta*(-0.25 if traveling else 0.91),0.26,1)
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
		note = "本轮 %d 连踢 · %d 花式分。随时开下一轮。" % [combo, score]

func kick(style: int) -> void:
	if not active:
		active = true
		x = foot
		height = 19
		dy = 266 if style == 1 else 205
		dx = 10
		combo = 0
		score = 0
		last_style = style
		note = "看浅影和风向，跑到它下面。"
		game.sound.cue("shuttle_kick", 0.04)
		return
	var range_x: float = [51.0, 42.0, 34.0][style]
	var window := Vector2(7, 84) if style == 0 else (Vector2(9, 64) if style == 1 else Vector2(18, 46))
	if absf(x - foot) > range_x*lerpf(0.72,1.0,footing) or dy >= 0 or height < window.x or height > window.y:
		if style == 2 and dy < 0:
			dx += signf(x - foot) * 44.0
		return
	combo += 1
	round_best=maxi(round_best,combo)
	footwork+=1
	if run.phase==2:finale_bonus+=1
	if style==2:tricks+=1
	var approach:=clampf((x-foot)/45,-1,1)
	run.flash=0.18 if style==0 else 0.30
	score += [1, 2, 4][style]
	if style == 2:
		flair = 0.46
		if last_style == 1:
			_chain("high_spin")
		elif last_style == 2:
			_chain("double_turn")
		elif absf(wind) > 42.0:
			_chain("windward_turn")
	note = STYLES[style] + (" · %d 连踢" % combo)
	if style == 2 and last_style == 1:
		note = "高空蓄势接转身！巷口一阵喝彩。"
		game.sound.cue("crowd_applause", 0.05, 450)
	last_style = style
	dx = -dx * (0.43 if style < 2 else 0.70) + (x - foot) * (1.3 if style == 0 else 2.3)
	dy = [216.0, 335.0, 255.0][style]
	if run.phase>0:dx+=approach*(38 if style==0 else 26)
	height = maxf(19, height)
	game.sound.cue("shuttle_kick",0.025,70,1.0+0.034*mini(combo,10),-1.0)
	if combo > best or game.state.ancient_trace("shuttlecock_records", {}).get("special_chains", []) != special:
		best = maxi(combo, best)
		save_trace("ancient", "shuttlecock_records", {"max_combo":best,"special_chains":special.duplicate()})
		update_result("ancient.shuttle", best, "shuttle")

func _chain(id: String) -> void:
	if id not in special:
		special.append(id)
	score += 5

func draw_stage(view: Stage) -> void:
	view.tex(ART, "shuttle_alley_bg", view.ART)
	view.hint = "A/D 或鼠标移动跑位　 Space / 左键接　 W / 中键高踢　 E、Shift / 右键转身　 Esc 离开"
	var caster := Vector2(foot, FLOOR + 4)
	ellipse(view, caster, 21, 4, Color(0.20, 0.22, 0.19, 0.40))
	view.draw_arc(caster - Vector2(0, 7), 11, PI * 0.15, PI * 0.85, 23, Color("efd092"), 2, true)
	var ball := Vector2(x, FLOOR - height)
	var shadow_size := lerpf(14.0, 33.0, clampf(height / 148, 0, 1))
	ellipse(view, Vector2(x, FLOOR), shadow_size, shadow_size * 0.21, Color(0.15, 0.16, 0.14, 0.30 - minf(0.16, height * 0.001)))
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
	var learned := PackedStringArray()
	for name in special:
		learned.append(CHAIN_TEXT[name])
	if not learned.is_empty():
		view.bubble("已会 " + " · ".join(learned), Vector2(604, 152))
	for i in range(3):
		view.button(Rect2(69 + i * 210, 325, 184, 33), ["接毽 · Space", "高踢 · W", "转身 · E"][i], active and last_style == i)
	if run.phase>0:
		view.draw_arc(Vector2(foot,FLOOR+8),15,0,maxf(0.1,TAU*footing),28,Color("d9c088"),1.5,true)
	run.draw(view,["看影开毽","穿巷风 · 停步站稳","风口献技 · 保连踢或转身"][run.phase],false)
