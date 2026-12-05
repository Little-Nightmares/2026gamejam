extends RefCounted

const Run = preload("res://scripts/ancient/minigames/ancient_run.gd")
var run := Run.new()
var peak := 0.0
var yaw := 0.0
var drag_start := Vector2.ZERO
var drag_value := 0.0
const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
var stage: Stage
const Rope = preload("res://scripts/ancient/mooring_rope.gd")
const REACTIONS := {
	"steady": "老周头：两头都靠得稳，潮过来船也不磕岸。",
	"slack": "老周头：够稳了。绳弧留得松，下阵风再瞧一眼。",
	"rough": "老周头：船靠好了。下回浪一顶，先送一点绳给它。",
}

var game
var rope: Rope
var boat: Node3D
var rest_pose: Transform3D
var work: Array[float] = [0.18, 0.23]
var fixed_sag: Array[float] = [0.30, 0.30]
var selected := 0
var elapsed := 0.0
var distance := 0.94
var velocity := 0.0
var slipped := 0
var released_at_risk := 0.0
var strain_age := 0.0
var keys: Dictionary = {}
var mouse_reel := false
var mouse_pay := false
var phase_text := ""
var advice := "老周头：先看浪，等船回摆。"

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "松紧拴船绳", "看浪回摆")
	rope = game.level.get_node("Mechanics/MooringRope")
	boat = rope.boat
	rest_pose = boat.transform
	rope.tied = [false, false]
func input(event: InputEvent) -> void:
	if run.reviewing:
		match run.command(stage,event):
			1:run.confirmed=true
			2:game.restart_mooring()
		return
	if run.deliver(stage,event):
		_review()
		return
	if event is InputEventMouseMotion and mouse_reel:
		drag_value=clampf(0.85+(drag_start.y-stage.local_point(event).y)/48.0,-1,1)
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if key in [KEY_E, KEY_Q, KEY_S, KEY_DOWN]:
			keys[key] = event.pressed
		elif event.pressed:
			if key in [KEY_1, KEY_LEFT, KEY_A]:
				select(0)
			elif key in [KEY_2, KEY_RIGHT, KEY_D]:
				select(1)
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var index: int = Closeups.nearest(stage.local_point(event), Closeups.POSTS, 96)
			if index >= 0:
				select(index)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				drag_start=stage.local_point(event)
				drag_value=0.85
			mouse_reel = event.pressed and Stage.ART.has_point(stage.local_point(event))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			mouse_pay = event.pressed and Stage.ART.has_point(stage.local_point(event))

func select(index: int) -> void:
	if selected != index:
		selected = index
		strain_age = 0.0

func tick(delta: float) -> bool:
	if run.reviewing:
		if run.confirmed:
			_settle()
			return true
		return false
	if run.tick(delta,game):
		strain_age=0.0
		if run.phase==2:velocity+=0.14
	elapsed += delta
	var phase := fposmod(elapsed / 4.2, 1.0)
	var curl:=float(run.seed%13)*0.17
	var push := sin(TAU*phase)*(0.54 if run.phase==0 else 0.86) 
	if run.phase>0:push=clampf(push+sin(elapsed*(4.1 if run.phase==2 else 2.9)+curl)*0.48,-1.2,1.2)
	var pay: bool = keys.get(KEY_Q, false) or keys.get(KEY_S, false) or keys.get(KEY_DOWN, false) or mouse_pay or (mouse_reel and drag_value< -0.10)
	var reel: bool = (keys.get(KEY_E, false) or mouse_reel or Input.is_action_pressed("ancient_interact")) and not pay
	var force := 0.73 * push
	if pay:
		if push > 0.28 and rope.tension[selected] > 0.45:
			released_at_risk += delta
		work[selected] = maxf(0.0, work[selected] - delta * 0.20)
		force += 0.13
	elif reel:
		var strength:=clampf(drag_value,0.20,1.0) if mouse_reel else 1.0
		work[selected] = minf(1.0, work[selected] + delta * strength * lerpf(0.09, 0.53, smoothstep(-0.10, 1.0, -push)))
		force -= 0.24 + work[selected] * 0.83
	var limit := 1.16 - (0.67*work[selected]+0.33*work[1-selected])*0.9
	yaw=move_toward(yaw,(work[0]-work[1])*0.14+push*0.048,delta*1.2)
	velocity += (force + (limit - distance) * 2.4 - velocity * 1.9) * delta
	distance = clampf(distance + velocity * delta, 0.14, 1.55)
	if distance in [0.14, 1.55]:
		velocity *= 0.2
	var tightness := clampf(0.14 + maxf(0.0, push) * (0.52 if reel else 0.27)
		+ (0.33 * work[selected] if reel else 0.15 * work[selected]) + maxf(0.0, distance - limit) * 0.45, 0, 1)
	peak=maxf(peak,tightness)
	strain_age = strain_age + delta if reel and tightness > 0.76 else 0.0
	if strain_age > 0.46:
		work[selected] = maxf(0.0, work[selected] - 0.13)
		strain_age = 0.0
		velocity += 0.12
		slipped += 1
		run.flash=0.33
		game.sound.cue("splash",0.10,320)
		game.sound.cue("rope_strain", 0.08, 490)
	for i in range(2):
		rope.tension[i] = tightness if i==selected else clampf(0.15+work[i]*0.26+absf(yaw)*1.5,0,1)
		rope.sag[i] = lerpf(0.66,0.09,rope.tension[i])
	boat.position.z = rest_pose.origin.z + distance
	boat.position.y = rest_pose.origin.y + 0.045 * push
	boat.rotation.z = yaw

	for i in range(2):
		rope.tied[i]=work[i]>=0.73
		fixed_sag[i]=clampf(0.15+(1-work[i])*0.37+absf(velocity)*0.12,0.13,0.62)
	if run.done():_review()
	rope.selected = selected
	rope.draw_rope()
	_draw_labels(push, tightness)
	return false

func _review() -> void:
	var score:=roundi(55*(work[0]+work[1])/2.0+25*(1-clampf(distance/1.55,0,1))+20*(1-clampf(slipped/10.0,0,1)))
	run.review(game,"daily.rope",score,["偏距 %.2f · 船头 %d%% / 船尾 %d%%"%[distance,int(work[0]*100),int(work[1]*100)],"峰值张力 %d%% · 打滑 %d 次"%[int(peak*100),slipped]],["steady_moor"] if score>=80 else [])

func _settle() -> void:
	var sag := (fixed_sag[0] + fixed_sag[1]) * 0.5
	var comment := "steady"
	if slipped >= 2 and float(slipped) * 0.42 > released_at_risk:
		comment = "rough"
	elif sag > 0.24:
		comment = "slack"
	var trace := {"dock_offset": distance, "rope_sag": sag, "laozhou_comment_id": comment}
	game.state.set_ancient_trace("boat_mooring", trace)
	restore(rope, trace, rest_pose)
	clear()

func accept_review_on_exit() -> bool:
	if not run.reviewing:return false
	run.confirmed=true
	return true

func cancel() -> void:
	var trace: Dictionary = game.state.ancient_trace("boat_mooring", {})
	if not is_instance_valid(rope) or not is_instance_valid(boat):
		clear()
		return
	boat.transform = rest_pose
	restore(rope, trace, rest_pose, not trace.is_empty())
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

func _draw_labels(push: float, tightness: float) -> void:
	phase_text = "浪在退 · 借势收绳" if push < -0.18 else ("浪峰推船 · 放一点绳" if push > 0.58 else "浪涌近岸 · 看船回摆")
	advice = "老周头：" + ("别硬扯，送一点绳！" if tightness > 0.72 else phase_text)

func draw_stage(view: Stage) -> void:
	Closeups.mooring(view, self)
	view.hint="1/2 或 A/D、←/→ 切桩位 · 按住 E/左键 收绳 · 按住 S/右键 放绳 · Esc 离开"
	run.draw(view,["缓水 · 试收船首","交替浪 · 两端联动","交叉涌浪 · 留绳垂"][run.phase])
