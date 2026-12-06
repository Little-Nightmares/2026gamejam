extends Node3D

signal completed

const Run = preload("res://scripts/ancient/minigames/ancient_run.gd")
var run: Run
var knots_done := 0
var tail := false
var check_interval := 0.0
var balance_checked := false
var knot_x := [0.0,0.0,0.0]
var flex := 0.0
var demand := 1
var winding := 0.0
var pointer_angle := 0.0
var wrap_wait := 0.0
const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
var stage: Stage
const SUPPORTS: Array[float] = [-0.57, 0.0, 0.57]
const NAMES := ["左支点", "中支点", "右支点"]

var active := false
var choosing := true
var selected := 1
var wraps := 0
var bound_counts: Array[int] = [0, 0, 0]
var held := false
var pressure := 0.0
var tightness := 0.0
var slips := 0
var elapsed := 0.0
var key_down := false
var mouse_down := false
var game
var brace: MeshInstance3D
var support_marks: Array[MeshInstance3D] = []

@onready var left: Node3D = $LeftBone
@onready var right: Node3D = $RightBone
@onready var unfinished: MeshInstance3D = $LeftBone/Unfinished
@onready var finished: MeshInstance3D = $RightBone/Lit
@onready var bindings: Node3D = $Bindings

func _ready() -> void:
	var coil_mesh := TorusMesh.new()
	coil_mesh.inner_radius = 0.093
	coil_mesh.outer_radius = 0.113
	coil_mesh.rings = 12
	coil_mesh.ring_segments = 8
	var jute := StandardMaterial3D.new()
	jute.albedo_color = Color("e4b978")
	jute.roughness = 0.92
	for coil in bindings.get_children():
		coil.mesh = coil_mesh
		coil.rotation_degrees.z = 90
		coil.material_override = jute
	brace = MeshInstance3D.new()
	brace.name = "BambooBrace"
	var cane := CylinderMesh.new()
	cane.height = 1.43
	cane.top_radius = 0.024
	cane.bottom_radius = 0.035
	cane.radial_segments = 8
	brace.mesh = cane
	var bamboo_material := StandardMaterial3D.new()
	bamboo_material.albedo_color = Color("d6ae72")
	brace.material_override = bamboo_material
	brace.rotation_degrees.z = 90.0
	brace.position = Vector3(0, -0.055, 0.19)
	add_child(brace)
	brace.hide()
	for x in SUPPORTS:
		var mesh := SphereMesh.new()
		mesh.radius = 0.040
		mesh.height = 0.080
		mesh.radial_segments = 8
		mesh.rings = 4
		var mark := MeshInstance3D.new()
		mark.mesh = mesh
		var lacquer := StandardMaterial3D.new()
		lacquer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mark.material_override = lacquer
		mark.position = Vector3(x, 0.41, 0.22)
		add_child(mark)
		mark.hide()
		support_marks.append(mark)

func start(chapter) -> void:
	game = chapter
	run=Run.new()
	knots_done=0
	tail=false
	check_interval=0.0
	balance_checked=false
	knot_x=[0.0,0.0,0.0]
	flex=0.0
	demand=1
	winding=0.0
	wrap_wait=0.0
	stage = Stage.open(chapter, self, "双键稳竹骨", "找支点，再缠绳")
	active = true
	choosing = true
	selected = 1
	wraps = 0
	bound_counts = [0, 0, 0]
	slips = 0
	pressure = 0.0
	tightness = 0.0
	elapsed = 0.0
	key_down = false
	mouse_down = false
	held = false
	apply_trace({})
	brace.show()
	for mark in support_marks:
		mark.show()

func input(event: InputEvent) -> void:
	if not active:
		return
	if run.reviewing:
		match run.command(stage,event):
			1: _commit()
			2: cancel(); start(game)
		return
	if run.deliver(stage,event):
		_review()
		return
	if event is InputEventMouseMotion and mouse_down and not choosing:
		var at:=stage.local_point(event)-Vector2(Closeups.SUPPORTS[selected])
		if at.length()>16:
			if at.length()<118:
				winding+=absf(angle_difference(pointer_angle,at.angle()))
				if winding>2.2:
					winding=0.0
					bind_once()
			pointer_angle=at.angle()
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if choosing and event.pressed:
			match key:
				KEY_A, KEY_LEFT: selected = maxi(0, selected - 1)
				KEY_D, KEY_RIGHT: selected = mini(2, selected + 1)
				KEY_1, KEY_2, KEY_3: selected = key - KEY_1
				KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: _confirm()
		elif not choosing:
			if key == KEY_A:
				key_down = event.pressed
			elif key==KEY_D and event.pressed:
				bind_once()
			elif event.pressed and key in [KEY_1,KEY_2,KEY_3]:
				selected=key-KEY_1
			elif event.pressed and key == KEY_LEFT:
				selected = maxi(0, selected - 1)
			elif event.pressed and key == KEY_RIGHT:
				selected = mini(2, selected + 1)
			elif event.pressed and key==KEY_W and run.phase==2:
				_test_balance()
			elif event.pressed and key in [KEY_ENTER, KEY_KP_ENTER] and run.phase==2 and balance_checked:
				_review()
	elif event is InputEventMouseButton:
		if choosing and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var point := stage.local_point(event)
			var index: int = Closeups.nearest(point, Closeups.SUPPORTS, 64)
			if Closeups.CONFIRM.has_point(point):
				_confirm()
			elif index >= 0:
				selected = index
		elif not choosing:
			if event.button_index == MOUSE_BUTTON_LEFT:
				var point:=stage.local_point(event)
				if event.pressed and run.phase==2 and Closeups.CONFIRM.has_point(point):
					if balance_checked:
						_review()
					else:
						_test_balance()
					return
				var target:=Closeups.nearest(point,Closeups.SUPPORTS,54)
				if event.pressed and target>=0:selected=target
				mouse_down=event.pressed and Stage.ART.has_point(point)
				if mouse_down:
					winding=0.0
					pointer_angle=(point-Vector2(Closeups.SUPPORTS[selected])).angle()
			elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				bind_once()

func _confirm() -> void:
	choosing = false
	game.sound.cue("bamboo_bind", 0.11, 150)

func tick(delta: float) -> void:
	if not active:
		return
	if run.reviewing:return
	if choosing:
		elapsed += delta
		return
	if run.tick(delta,game):
		wraps=0
		demand=run.rng.randi_range(0,2)
	if run.phase==1 and run.elapsed>=32.0 and not tail:
		tail=true
		demand=(demand+1)%3
		run.flash=0.4
	if run.phase>0:
		check_interval+=delta
		if wraps==3 and check_interval>=3.1:
			check_interval=0.0
			demand=(demand+1+run.rng.randi_range(0,1))%3
			run.flash=0.24
	if run.done():
		_review()
		return
	wrap_wait=maxf(0,wrap_wait-delta)
	elapsed += delta
	var pressing := key_down or mouse_down
	if held and not pressing and wraps > 0 and flex > 0.55:
		_slide()
	if pressing and not held:
		game.sound.cue("bamboo_saw", 0.19, 200)
	held = pressing
	var leverage := absf(float(selected-demand))*0.5
	var load := 0.27 if run.phase==0 else (0.52+0.25*sin(elapsed*(2.15 if game.current_action=="promise" else 1.7)))
	flex=lerpf(flex,clampf(load+leverage*0.47-pressure*0.60,0,1),minf(1,delta*5.0))
	pressure = move_toward(pressure, 1.0 if held else 0.0, delta * (2.8 - leverage * 0.7))
	var vibration := sin(elapsed * (23.0 if held else 9.0)) * (0.023 + 0.052 * leverage)
	var gap := minf(1,1.0-pressure+flex*0.55)
	left.rotation.z = -0.21 * gap + vibration * (0.22 + gap)
	right.rotation.z = 0.12 * gap - vibration
	bindings.rotation.z = left.rotation.z * 0.6
	brace.rotation.z = PI * 0.5 + bindings.rotation.z
func draw_stage(view: Stage) -> void:
	Closeups.bamboo(view, self)
	var dem_pt: Vector2 = Closeups.SUPPORTS[demand]
	view.glow(dem_pt, 32, Color(0.96, 0.68, 0.34, 0.55))
	if not choosing and selected != demand:
		view.draw_arc(dem_pt, 20.0 + sin(elapsed * 6.0) * 3.0, 0.0, TAU, 24, Color("ffe39c"), 2.0)
		view.center("按 %d / 点此换支点" % (demand + 1), dem_pt + Vector2(0, -28), 11, Color("ffe39c"))
	if run.phase==2 and not choosing:
		view.button(Closeups.CONFIRM, "交付鱼灯 · Enter / T" if balance_checked else "举灯试摆 · W", false)
	view.hint="1–3 / A·D / 点击选支点 · Space/Enter 确认开始 · Esc 离开" if choosing else (("点击「交付鱼灯」或按 Enter / T 完成结算 · Esc 交付离开" if balance_checked else "按 W 或点击「举灯试摆」验收 · T 直接交付 · Esc 离开") if run.phase==2 else "1–3/←→/点击 换支点 · 按住 A/左键 扶稳 · 点按 D/右键 缠绳（满 3 圈自动进阶） · Esc 离开")
	var goal_text := ""
	if choosing:
		goal_text = "选择支点并确认开始"
	elif run.phase == 0:
		goal_text = "试绑 · 缠满 3 圈（%d/3）" % mini(wraps, 3)
	elif run.phase == 1:
		goal_text = "换支点加固 · 缠满 3 圈（%d/3）" % mini(wraps, 3)
	else:
		goal_text = "试摆已稳 · 点击交付" if balance_checked else "横撑完成 · 请举灯试摆"
	run.draw(view, goal_text)

func bind_once() -> void:
	if not active or choosing or run.reviewing or wrap_wait>0:return
	wrap_wait=0.38
	if not (key_down or mouse_down) or pressure<0.62 or flex>0.72:
		_slide()
		run.flash=0.24
		return
	if wraps>=3:
		if selected==demand:
			tightness=clampf(tightness+0.04,0,1)
			game.sound.cue("bamboo_bind",0.025,150,1.12,-1)
			run.flash=0.2
		else:
			_slide()
		return
	wraps+=1
	bound_counts[selected] = mini(3, bound_counts[selected] + 1)
	tightness=clampf(tightness+0.15+0.06*(1-flex),0,1)
	knots_done+=1
	knot_x[run.phase]=SUPPORTS[selected]
	game.sound.cue("bamboo_bind",0.04)
	run.flash=0.31
	var coil: Node3D=bindings.get_child(wraps-1)
	coil.position=Vector3(SUPPORTS[selected]+(wraps-2)*0.047,-0.055,0.19)
	coil.show()
	if wraps>=3 and run.phase<2:
		run.phase+=1
		wraps=0
		demand=(demand+1)%3
		run.flash=0.48
		game.sound.cue("future_chime",0.03)
	elif run.phase>0 and wraps==1:
		demand=(demand+1+run.rng.randi_range(0,1))%3

func _test_balance() -> void:
	if balance_checked:return
	balance_checked=true
	tightness=clampf(tightness+(0.12 if flex<0.5 else 0.02),0,1)
	game.sound.cue("bamboo_saw",0.04,230)
	run.flash=0.4

func _review() -> void:
	var score:=roundi(45*minf(1,knots_done/8.0)+35*tightness+15*float(balance_checked)+5*(1-flex))
	run.review(game,"promise" if game.current_action=="promise" else "bamboo",score,
		["绕线 %d 圈 · 滑绳 %d 次"%[knots_done,slips],"稳度 %d%% · %s"%[roundi(tightness*100),"已试摆" if balance_checked else "陈伯帮忙复核"]],["strong_frame"] if score>=85 else [])

func accept_review_on_exit() -> bool:
	if not active or not (run.reviewing or (not choosing and run.phase == 2)):
		return false
	_review()
	_commit()
	return true

func _commit() -> void:
	var tilt:=clampf((float(knot_x[0])+float(knot_x[1])+float(knot_x[2]))*2.6+(flex-0.40)*6,-15,15)
	var knots: Array=[]
	for i in range(3):knots.append(float(knot_x[i])+(i-1)*0.047)
	var trace:={"stability":tightness,"tilt_angle":tilt,"knot_positions":knots}
	game.state.set_ancient_trace("bamboo_frame",trace)
	active=false
	_clear_guides()
	apply_trace(trace)
	completed.emit()

func _slide() -> void:
	tightness = maxf(0.0, tightness - 0.09)
	slips += 1
	left.rotation.z -= 0.09
	game.sound.cue("bamboo_bind", 0.21, 220)

func cancel() -> void:
	if not active:
		return
	active = false
	_clear_guides()
	apply_trace(game.state.ancient_trace("bamboo_frame", {}))

func _clear_guides() -> void:
	if is_instance_valid(stage):
		stage.close()
	for mark in support_marks:
		mark.hide()

func apply_trace(trace: Dictionary) -> void:
	var made := not trace.is_empty()
	left.rotation.z = 0.0
	right.rotation_degrees.z = float(trace.get("tilt_angle", 0.0))
	bindings.rotation_degrees.z = right.rotation_degrees.z
	brace.rotation.z = PI * 0.5 + bindings.rotation.z
	brace.visible = made
	unfinished.visible = not made
	finished.visible = made
	for i in range(bindings.get_child_count()):
		var coil: Node3D = bindings.get_child(i)
		coil.visible = made
		if made:
			coil.position = Vector3(trace.knot_positions[i], -0.055, 0.19)
