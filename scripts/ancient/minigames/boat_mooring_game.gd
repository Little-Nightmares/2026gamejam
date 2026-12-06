extends RefCounted

const Run = preload("res://scripts/ancient/minigames/ancient_run.gd")
const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
const Rope = preload("res://scripts/ancient/mooring_rope.gd")
const READY_MIN := 0.45
const READY_MAX := 0.65
const REACTIONS := {
	"steady": "老周头：两头都靠得稳，潮过来船也不磕岸。",
	"slack": "老周头：够稳了。绳弧留得松，下阵风再瞧一眼。",
	"rough": "老周头：船靠好了。下回浪一顶，先送一点绳给它。",
}

var run := Run.new()
var game
var stage: Stage
var rope: Rope
var boat: Node3D
var rest_pose: Transform3D
var work: Array[float] = [0.18, 0.87]
var selected := 0
var elapsed := 0.0
var distance := 0.68
var yaw := 0.0
var corrections := 0
var was_ready: Array[bool] = [false, false]
var keys: Dictionary = {}
var mouse_reel := false
var mouse_pay := false
var advice := ""

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter,self,"松紧拴船绳","双缆进绿区，松手即完成")
	rope = game.level.get_node("Mechanics/MooringRope")
	boat = rope.boat
	rest_pose = boat.transform
	work[0] = run.rng.randf_range(0.16,0.25)
	work[1] = run.rng.randf_range(0.83,0.92)
	_update_boat(0.0,0.0)

func input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if key in [KEY_E, KEY_Q, KEY_S, KEY_DOWN]:
			keys[key] = event.pressed
		elif event.pressed:
			if key in [KEY_1, KEY_LEFT, KEY_A]: selected = 0
			elif key in [KEY_2, KEY_RIGHT, KEY_D]: selected = 1
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var at := stage.local_point(event)
		if event.pressed:
			var index := Closeups.nearest(at,Closeups.POSTS,96)
			if index>=0: selected=index
		var on_stage: bool = event.pressed and Stage.ART.has_point(at)
		if event.button_index==MOUSE_BUTTON_LEFT: mouse_reel=on_stage
		else: mouse_pay=on_stage

func ready(index: int) -> bool:
	return work[index]>=READY_MIN and work[index]<=READY_MAX

func status(index: int) -> String:
	if ready(index): return "合适"
	return "太松 · 收绳" if work[index]<READY_MIN else "太紧 · 放绳"

func tick(delta: float) -> bool:
	elapsed += delta
	var wave := sin(elapsed*TAU/3.3)
	var pay: bool = keys.get(KEY_Q,false) or keys.get(KEY_S,false) or keys.get(KEY_DOWN,false) or mouse_pay
	var reel: bool = keys.get(KEY_E,false) or mouse_reel
	var pulling := reel and not pay
	if pulling or pay:
		# Incoming water resists reeling and helps pay the line out.
		var rate := (0.52-wave*0.13) if pulling else -(0.54+wave*0.13)
		work[selected] = clampf(work[selected]+rate*delta,0.0,1.0)
		game.sound.cue("rope_strain",0.025,450,1.0,-4)
	_update_boat(wave,delta)
	if ready(0) and ready(1) and not (pay or reel):
		_settle()
		return true
	return false

func _update_boat(wave: float, delta: float) -> void:
	for i in range(2):
		rope.tension[i] = clampf(work[i]+wave*(0.10 if i==0 else 0.075),0,1)
		rope.sag[i] = lerpf(0.68,0.07,rope.tension[i])
		var in_band := ready(i)
		if in_band and not was_ready[i]:
			game.sound.cue("interact",0.025,70,1.18)
		elif not in_band and was_ready[i]:
			corrections += 1
		was_ready[i] = in_band
		rope.tied[i] = in_band
	var slack := maxf(0.0,READY_MIN-minf(work[0],work[1]))
	var target_distance := 0.33 + slack*1.10 + absf(work[0]-work[1])*0.44
	distance = lerpf(distance,target_distance+wave*(0.05+slack*0.35),1.0-exp(-delta*7.0))
	yaw = lerpf(yaw,(work[1]-work[0])*0.24+wave*slack*0.22,1.0-exp(-delta*8.0))
	boat.position.z = rest_pose.origin.z+distance
	boat.position.y = rest_pose.origin.y+wave*(0.018+slack*0.12)
	boat.rotation.z = yaw
	rope.selected = selected
	rope.draw_rope()
	if ready(0) and ready(1):
		advice="双缆合适 · 松手收结"
	elif ready(selected):
		advice="这头合适，换另一根"
	else:
		advice=("老周头：借回摆收一点。" if wave< -0.16 else "老周头：这头松，收一点。") if work[selected]<READY_MIN else "老周头：这头绷着，送一点绳。"

func _settle() -> void:
	var slack := (work[0]+work[1])*0.5
	var trace := {
		"dock_offset":0.33+absf(work[0]-work[1])*0.44,
		"rope_sag":lerpf(0.47,0.08,slack),
		"laozhou_comment_id":"rough" if corrections>=3 else ("slack" if slack<0.51 else "steady"),
	}
	var score := 100 - mini(40,corrections*8) - roundi(absf(work[0]-work[1])*40)
	run.elapsed=elapsed
	run.review(game,"daily.rope",score,[],["steady_moor"] if score>=80 else [])
	game.state.set_ancient_trace("boat_mooring",trace)
	game.save_pending=true
	restore(rope,trace,rest_pose)
	clear()

func cancel() -> void:
	var trace: Dictionary = game.state.ancient_trace("boat_mooring",{})
	if is_instance_valid(rope) and is_instance_valid(boat):
		restore(rope,trace,rest_pose,not trace.is_empty())
	clear()

func clear() -> void:
	if is_instance_valid(stage):
		stage.close()

static func restore(line: Rope, trace: Dictionary, base: Transform3D, moored := true) -> void:
	line.boat.transform = base
	line.boat.position.z += float(trace.get("dock_offset", 0.0))
	var sag := float(trace.get("rope_sag", 0.40))
	line.sag = [sag, sag]
	line.tension = [0.25, 0.25]
	line.tied = [moored, moored]
	line.selected = -1
	line.draw_rope()

func draw_stage(view: Stage) -> void:
	Closeups.mooring(view,self)
	view.tagline = "双缆进绿区，松手即完成"
	view.hint = "1/2 或点绳桩选端 · E/左键 收绳 · S/右键 放绳 · Esc 离开"
	for i in range(2):
		var meter := Rect2(Closeups.POSTS[i].x-90,325,180,20)
		var safe := Rect2(meter.position+Vector2(meter.size.x*READY_MIN,0),Vector2(meter.size.x*(READY_MAX-READY_MIN),meter.size.y))
		var color := Color("9cdeae") if ready(i) else Color("f4ce89")
		view.draw_rect(meter,Color("193033"))
		view.draw_rect(safe,Color("527f66"))
		view.draw_rect(meter,Color("c4ad7b") if selected==i else Color("677b71"),false,1)
		var marker_x := clampf(meter.position.x+meter.size.x*work[i],meter.position.x+2,meter.end.x-2)
		view.draw_line(Vector2(marker_x,meter.position.y-3),Vector2(marker_x,meter.end.y+3),color,3)
		view.center("松",Vector2(meter.position.x+8,361),11)
		view.center("紧",Vector2(meter.end.x-8,361),11)
		view.center(status(i),Vector2(meter.get_center().x,361),13,color)
