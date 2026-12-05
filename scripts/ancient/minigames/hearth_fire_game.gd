extends RefCounted

const Run = preload("res://scripts/ancient/minigames/ancient_run.gd")
var run := Run.new()
var vent_open := 0.72
var fuel := 0
var stock := 0
var smoke_peak := 0.0
var hot_seconds := 0.0
var bellows_origin := Vector2.ZERO
var pull := 0.0
const VENT := Rect2(51,143,118,51)
var dragging_vent := false
const FUEL := Rect2(621,241,73,84)
var dragging_fuel := false
const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
var stage: Stage
const SITE := Vector3(22.02, 0, -0.42)
const STEADY_SECONDS := 2.75

var game
var advice := "阿秀：从灶底的火星吹起。"
var zones: Array[Dictionary] = []
var selected := 1
var key_down := false
var mouse_down := false
var breath := 0.0
var steady := 0.0
var elapsed := 0.0
var coughing := false

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "吹旺湿柴", "从底火吹起")
	for i in range(3):
		zones.append({"dry": 0.28 if i == 1 else 0.16, "heat": 0.27 if i == 1 else 0.07,
			"smoke": 0.11 if i == 1 else 0.04})

func input(event: InputEvent) -> void:
	if run.reviewing:
		var command:=run.command(stage,event)
		if command==2:game.journey.activities.restart_ancient()
		run.confirmed=command==1
		return
	if run.deliver(stage,event):
		_review()
		return
	if event is InputEventKey and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			key_down = event.pressed
		elif event.pressed:
			match event.physical_keycode:
				KEY_A, KEY_LEFT: selected = maxi(0, selected - 1)
				KEY_D, KEY_RIGHT: selected = mini(2, selected + 1)
				KEY_1: selected = 0
				KEY_2: selected = 1
				KEY_3: selected = 2
				KEY_W: _vent(0.12)
				KEY_S: _vent(-0.12)
				KEY_F: _fuel()
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		var hovered: int = Closeups.nearest(stage.local_point(event), Closeups.FIRE_ZONES, 99)
		if hovered >= 0:
			selected = hovered
		if event is InputEventMouseMotion and dragging_vent:
			_slide_vent(stage.local_point(event).x)
		elif event is InputEventMouseMotion and mouse_down:
			pull=clampf(absf(stage.local_point(event).x-bellows_origin.x)/80.0,0,1)
		if event is InputEventMouseButton:
			if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:_vent(0.12)
			if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_vent(-0.12)
			if event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed:
					bellows_origin=stage.local_point(event)
					dragging_vent=VENT.has_point(bellows_origin)
					if dragging_vent:_slide_vent(bellows_origin.x)
					dragging_fuel=FUEL.has_point(bellows_origin)
					pull=0.0
				elif dragging_fuel and hovered>=0:
					_fuel()
				if not event.pressed:
					dragging_fuel=false
					dragging_vent=false
				mouse_down=event.pressed and hovered>=0 and not dragging_fuel and not dragging_vent

func finish_on_exit() -> bool:
	if not run.reviewing:return false
	run.confirmed=true
	game.state.set_ancient_trace("hearth_fire_lit",true)
	return true

func tick(delta: float) -> bool:
	if run.reviewing:
		if run.confirmed:game.state.set_ancient_trace("hearth_fire_lit",true)
		return run.confirmed
	if run.tick(delta,game):
		stock=3 if run.phase==1 else 1
		if run.phase==1:
			for side in [0,2]:zones[side].dry=minf(float(zones[side].dry),run.rng.randf_range(0.27,0.48))
	elapsed += delta
	var blowing := key_down or mouse_down
	if blowing and breath == 0.0:
		game.sound.cue("stove_blow", 0.04, 330)
	breath = breath + delta if blowing else 0.0
	var wind := lerpf(0.45, 1.15, smoothstep(0.35, 1.15, breath)) if blowing else 0.0
	if mouse_down and not key_down:wind=0.35+0.9*pull
	var heat_before := [zones[0].heat, zones[1].heat, zones[2].heat]
	var starved := false
	for i in range(3):
		var zone := zones[i]
		var gust := wind if i == selected else 0.0
		var neighbour: float = maxf(heat_before[maxi(0, i - 1)], heat_before[mini(2, i + 1)])
		var spread_heat := smoothstep(0.43, 0.86, neighbour)
		var choked: bool = gust > 0.0 and zone.smoke > 0.62
		starved = starved or choked
		zone.dry = clampf(zone.dry + delta * (gust * (0.19 if choked else 0.32) + spread_heat * 0.33), 0, 1)
		var airflow := -gust * 0.28 if choked else gust * lerpf(0.13, 0.63, zone.dry)
		var embers := 0.16 if i == 1 else 0.045
		var burning := 0.52 if zone.dry > 0.65 and zone.heat > 0.48 and not choked else 0.0
		zone.heat = clampf(zone.heat + delta * (airflow + spread_heat * 0.32 + burning - 0.12), embers, 1)
		var smoke_gain: float = gust * (1.0 - zone.dry) * 1.31 + (0.18 * zone.heat * (1.0 - zone.dry))
		var vent := vent_open * (0.25 if choked else (0.35 if gust > 0 else 0.80))
		zone.smoke = clampf(zone.smoke + delta * (smoke_gain - vent), 0, 1)
	if starved and not coughing:
		game.sound.cue("stove_blow", 0.22, 380)
	coughing = starved
	var center: Dictionary = zones[1]
	var text := "阿秀：咳，先停一停，等烟散了。"
	if not coughing:
		if zones[selected].smoke > 0.56:
			text = "阿秀：烟浓了，先松口气。"
		elif center.heat < 0.55:
			text = "阿秀：从灶底的火星吹起。"
		elif minf(zones[0].heat, zones[2].heat) < 0.55:
			text = "阿秀：灶底着了，让火引到两边。"
		else:
			text = "阿秀：柴接上火了，让它烧稳。"
	advice = text
	var burning_all: bool = center.heat >= 0.76 and minf(zones[0].heat, zones[2].heat) >= 0.63
	var vented := maxf(center.smoke, maxf(zones[0].smoke, zones[2].smoke)) < 0.56
	steady = steady + delta if burning_all and vented else 0.0
	if burning_all and vented:hot_seconds+=delta
	for zone in zones:smoke_peak=maxf(smoke_peak,float(zone.smoke))
	if run.done():_review()
	return false

func _slide_vent(x:float) -> void:
	var level:=clampf(inverse_lerp(VENT.position.x+13,VENT.end.x-13,x),0,1)
	vent_open=lerpf(0.1,1.0,level)
	game.sound.cue("interact",0.03,160)

func _vent(change: float) -> void:
	vent_open=clampf(vent_open+change,0.1,1)
	game.sound.cue("interact",0.03,160)

func _fuel() -> void:
	if stock<=0:return
	stock-=1
	fuel+=1
	zones[selected].dry*=0.59
	zones[selected].heat=maxf(0.13,float(zones[selected].heat)-0.19)
	run.flash=0.26
	game.sound.cue("sack_thud",0.06,180)

func _review() -> void:
	run.review(game,"stove",roundi(42*clampf(hot_seconds/20,0,1)+35*(1-smoke_peak)+23*minf(1,fuel/3.0)),["稳燃 %.0f 秒 · 添柴 %d 根"%[hot_seconds,fuel],"烟峰 %d%% · %s"%[int(smoke_peak*100),"火床已稳" if hot_seconds>=6 else "阿秀帮忙护住余炭"]],["steady"] if hot_seconds>=12 else [])

func draw_stage(view: Stage) -> void:
	Closeups.stove(view, self)
	if stock>0:view.part("mg_04_brick_stove","wet_wood",FUEL)
	view.part("mg_04_brick_stove","stove_air_damper",VENT)
	var handle:=Vector2(lerpf(VENT.position.x+13,VENT.end.x-13,inverse_lerp(0.1,1.0,vent_open)),VENT.get_center().y)
	view.draw_rect(Rect2(handle-Vector2(4,10),Vector2(8,20)),Color("d1ac78"))
	view.draw_line(handle+Vector2(0,-7),handle+Vector2(0,7),Color("5c4330"),2)
	view.text("风门 %d%% · 备柴 %d"%[int(vent_open*100),stock],Vector2(50,131),15)
	view.hint="1–3/A·D 选火床 · Space/拖风箱 吹 · W/S/拖风门 · F 添柴 · T 交付 · Esc 离开"
	run.draw(view,["护底火","分配湿柴与风门","添末柴 · 稳住火床"][run.phase])

func cancel() -> void:
	if is_instance_valid(stage):
		stage.close()
