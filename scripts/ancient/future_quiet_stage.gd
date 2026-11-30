extends "res://scripts/ancient/minigames/resident_activity.gd"

const Data = preload("res://scripts/ancient/future_puzzle_data.gd")
const KEYS := ["box","speaker","chair"]
const OBJECTS := ["物料箱","音箱","座椅"]
const BOXES := [Vector2(169,185),Vector2(100,166),Vector2(150,257)]
const CHAIRS := [Vector2(145,222),Vector2(222,219),Vector2(559,191)]
const SPEAKER := Vector2(365,186)
const POLES := [Vector2(132,124),Vector2(376,124),Vector2(646,124)]

var kind := "quiet"
var settings: Dictionary
var focus := 0
var drag := -1
var age := 0.0
var note := ""

func _init(chapter, selected := 0) -> void:
	open(chapter,"郑伯听水静角","", "future")
	settings = Data.quiet_settings(game.state).duplicate(true)
	focus = clampi(selected,0,5)

func tick(delta: float) -> void:
	age += delta

func object_control(index: int) -> Rect2:
	return Rect2(53+index*230,300,210,26)

func lamp_control(index: int) -> Rect2:
	return Rect2(53+index*230,332,210,20)

func adjust(index: int, amount: int) -> void:
	if index<3:
		var key: String = KEYS[index]
		settings[key] = posmod(int(settings[key])+amount,3)
		game.sound.cue("chair_move",0.05,160)
	else:
		var lamps: Array = settings.lamps
		lamps[index-3] = clampf(float(lamps[index-3])+amount*0.08,0.25,1.3)
	_commit()

func lamp_at(index: int, x: float) -> void:
	var track := lamp_control(index)
	settings.lamps[index] = lerpf(0.25,1.3,clampf(inverse_lerp(track.position.x,track.end.x,x),0,1))
	_commit()

func _commit() -> void:
	var stats := Data.comfort(settings)
	var tuned: bool = stats.public_ok and stats.seat_ok
	var was_tuned: bool = game.state.trace("future","quiet_corner_tuned",false)
	save_trace("future","quiet_corner_settings",settings)
	save_trace("future","quiet_corner_tuned",tuned)
	game.state.facts["future.box"] = int(settings.box)==1
	game.state.facts["future.speaker"] = int(settings.speaker)==2
	game.state.facts["future.chair"] = int(settings.chair)==1
	for i in range(3):
		game.state.results["future.dim%d"%(i+1)] = settings.lamps[i]
	if tuned and not was_tuned:
		game.sound.cue("future_chime",0.025)
		note = "郑伯：东边热闹着呢。坐这儿，正好听见水。"
	elif not tuned:
		note = ""

func input(event: InputEvent) -> void:
	if tap(event):
		match event.physical_keycode:
			KEY_TAB,KEY_S,KEY_DOWN: focus=(focus+1)%6
			KEY_W,KEY_UP: focus=posmod(focus-1,6)
			KEY_A,KEY_LEFT: adjust(focus,-1)
			KEY_D,KEY_RIGHT,KEY_SPACE: adjust(focus,1)
	elif event is InputEventMouseMotion and drag>=0:
		lamp_at(drag,stage.local_point(event).x)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		drag = -1
		if not event.pressed:
			return
		for i in range(3):
			var hotspots := [BOXES[int(settings.box)],SPEAKER,CHAIRS[int(settings.chair)]]
			if object_control(i).has_point(at) or at.distance_to(hotspots[i])<=23.0:
				focus=i
				adjust(i,1)
				return
			if lamp_control(i).grow(4).has_point(at):
				drag=i
				focus=i+3
				lamp_at(i,at.x)
				return

func draw_stage(view: Stage) -> void:
	view.tex(Data.ART,"quiet_corner_tuner_bg",view.ART)
	view.button(Data.BACK,"返回")
	var stats := Data.comfort(settings)
	var lamps: Array = settings.lamps
	view.center("西风入口",Vector2(104,96),15)
	view.center("东侧活动区",Vector2(648,96),16)
	for i in range(3):
		var at: Vector2 = POLES[i]
		view.glow(at,39.0+float(lamps[i])*15.0,Color(1,0.72,0.32,0.20+float(lamps[i])*0.41))
		view.center("%02d"%int(i+1),at+Vector2(0,6),14)
	var a: Vector2 = BOXES[int(settings.box)]
	var seat: Vector2 = CHAIRS[int(settings.chair)]
	view.part("prop_03_speaker_crates","material_crates",box(a,Vector2(71,58)))
	view.part("prop_03_speaker_crates","bench",box(seat,Vector2(94,46)))
	view.part("prop_03_speaker_crates","speaker_front",box(SPEAKER,Vector2(46,57)))
	view.center("郑伯座椅",seat+Vector2(0,31),14)
	var arrow := Vector2.DOWN.rotated(float(settings.speaker)*-0.77)
	for i in range(1,4):
		var at := SPEAKER+arrow*(39.0+i*17.0)
		view.draw_arc(at,19+i*5,arrow.angle()-0.48,arrow.angle()+0.48,17,Color(0.76,0.91,0.83,0.58),1.7,true)
	for i in range(6):
		var x := 44+fposmod(age*66+i*21,141 if settings.box==1 else 250)
		var y := 145.0+float(i)*14
		view.draw_line(Vector2(x,y),Vector2(x+17,y),Color(0.77,0.88,0.81,0.37),1.3,true)
	view.bubble("河水声带",Vector2(382,233))
	_draw_meter(view,Rect2(51,255,334,36),"静角　%.1f m/s · %d dB · %d%%"%[float(stats.wind),int(stats.seat_sound),roundi(float(stats.seat_light)*100)],stats.seat_ok)
	_draw_meter(view,Rect2(391,255,333,36),"东侧　%d dB · %d%% · %s"%[int(stats.public_sound),roundi(float(stats.public_light)*100),"通道畅通" if settings.box!=0 else "通道受阻"],stats.public_ok)
	for i in range(3):
		view.button(object_control(i),OBJECTS[i]+" · "+Data.QUIET_LABELS[i][int(settings[KEYS[i]])],focus==i)
		var area := lamp_control(i)
		var fill := lerpf(0,area.size.x,inverse_lerp(0.25,1.3,float(lamps[i])))
		view.draw_rect(area,Color("303d45"))
		view.draw_rect(Rect2(area.position,Vector2(fill,area.size.y)),Color("655643"))
		view.draw_rect(area,Color("dcc78f") if focus==i+3 else Color("788d8b"),false,1)
		view.center("%d 段路灯　%d%%"%[i+1,roundi(float(lamps[i])*100)],area.get_center()+Vector2(0,5),13)
	view.hint = note if not note.is_empty() else "静角：风 ≤ 1.35 m/s、46–55 dB、亮度 38–68%　东侧：≥ 60 dB、亮度 ≥ 84%、通道通畅"
	view.tagline = ""
	if not (stats.public_ok and stats.seat_ok):
		view.text("Tab / ↑↓ 选项　←→ 调整　点击或拖动控件",Vector2(53,364),11)
	else:
		view.center("双目标已达标 · 东侧明亮有声，西侧柔光听水",Vector2(387,365),11,Color("e6e6bc"))

func _draw_meter(view: Stage, panel: Rect2, value: String, good: bool) -> void:
	view.draw_rect(panel,Color("2e514f") if good else Color("473e35"))
	view.draw_rect(panel,Color("a9d2b4") if good else Color("b7a07b"),false,1)
	view.text(value+("　✓" if good else "　待调"),panel.position+Vector2(11,23),14)
