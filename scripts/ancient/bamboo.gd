extends Node3D

signal completed

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
var stage: Stage
const SUPPORTS: Array[float] = [-0.57, 0.0, 0.57]
const NAMES := ["左支点", "中支点", "右支点"]

var active := false
var choosing := true
var selected := 1
var wraps := 0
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
	stage = Stage.open(chapter, self, "双键稳竹骨", "找支点，再缠绳")
	active = true
	choosing = true
	selected = 1
	wraps = 0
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
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if choosing and event.pressed:
			match key:
				KEY_A, KEY_LEFT: selected = maxi(0, selected - 1)
				KEY_D, KEY_RIGHT: selected = mini(2, selected + 1)
				KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: _confirm()
		elif not choosing:
			if key == KEY_A:
				key_down = event.pressed
			elif key == KEY_D and event.pressed:
				bind_once()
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
				mouse_down = event.pressed and Stage.ART.has_point(stage.local_point(event))
			elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				bind_once()

func _confirm() -> void:
	choosing = false
	game.sound.cue("bamboo_bind", 0.11, 150)

func tick(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	var pressing := key_down or mouse_down
	if held and not pressing and wraps > 0:
		_slide()
	if pressing and not held:
		game.sound.cue("bamboo_saw", 0.19, 200)
	held = pressing
	var leverage := absf(SUPPORTS[selected]) / SUPPORTS[-1]
	pressure = move_toward(pressure, 1.0 if held else 0.0, delta * (2.8 - leverage * 0.7))
	var vibration := sin(elapsed * (23.0 if held else 9.0)) * (0.023 + 0.052 * leverage)
	var gap := 1.0 - pressure
	left.rotation.z = -0.21 * gap + vibration * (0.22 + gap)
	right.rotation.z = 0.12 * gap - vibration
	bindings.rotation.z = left.rotation.z * 0.6
	brace.rotation.z = PI * 0.5 + bindings.rotation.z
func draw_stage(view: Stage) -> void:
	Closeups.bamboo(view, self)

func bind_once() -> void:
	if not active or choosing:
		return
	if not (key_down or mouse_down) or pressure < 0.73:
		_slide()
		return
	wraps += 1
	tightness = minf(1.0, tightness + 1.0 / 3.0)
	game.sound.cue("bamboo_bind", 0.04)
	var coil: Node3D = bindings.get_child(wraps - 1)
	coil.position = Vector3(SUPPORTS[selected] + (wraps - 2) * 0.047, -0.055, 0.19)
	coil.show()
	if wraps < 3:
		return
	var tilt := signf(SUPPORTS[selected]) * 2.8
	tilt += (-1.0 if selected == 0 else 1.0) * minf(slips * 0.92, 9.0)
	var knots := []
	for child in bindings.get_children():
		knots.append(child.position.x)
	var trace := {"stability": clampf(tightness - absf(SUPPORTS[selected]) * 0.16, 0.0, 1.0),
		"tilt_angle": tilt, "knot_positions": knots}
	game.state.set_ancient_trace("bamboo_frame", trace)
	active = false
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
