extends SceneTree

# Dead-Cells-style 3D articulated adult traveler baker for Godot 4.7.
# Renders a true 3D young-adult traveler rig (7.3-head proportion, anatomically exact forward-bending knees)
# at native 80x96 true-pixel resolution in two passes:
#   1) Clean shaded Albedo atlas (640x480 = 8x5 grid of 80x96 cells)
#   2) True 3D View-Space OpenGL Normal atlas (640x480, G < 0.5 = UP for Godot Sprite3D)
# Also exports exact projected hand_points JSON for CarriedLantern attachment.

const CELL_W := 80
const CELL_H := 96
const COLS := 8
const ROWS := 5
const OUT_DIR := "D:/Domcuments/2026-gamejam/.runtime/traveler_3d_raw"

const NORMAL_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_back;
void fragment() {
	vec3 n = normalize(NORMAL);
	// Godot Sprite3D / QuadMesh OpenGL tangent-space convention:
	// +X right (R>0.5), +Y up in world -> UV.y down so G<0.5 = UP, +Z toward camera (B>0.5)
	ALBEDO = vec3(n.x * 0.5 + 0.5, (-n.y) * 0.5 + 0.5, n.z * 0.5 + 0.5);
	ALPHA = 1.0;
}
"""

var vp: SubViewport
var cam: Camera3D
var world_root: Node3D
var char_root: Node3D
var hips: Node3D
var torso: Node3D
var head_pivot: Node3D
var scarf_a: Node3D
var scarf_b: Node3D
var coat_front: Node3D
var coat_back: Node3D
var l_hip: Node3D
var l_knee: Node3D
var l_ankle: Node3D
var r_hip: Node3D
var r_knee: Node3D
var r_ankle: Node3D
var l_sh: Node3D
var l_elbow: Node3D
var r_sh: Node3D
var r_elbow: Node3D
var lantern_hand: Marker3D

var all_meshes: Array[MeshInstance3D] = []
var orig_mats: Array[Material] = []
var normal_mat: ShaderMaterial

func _initialize() -> void:
	call_deferred("_run")

func _mat(hex: String, rough := 0.88) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m

func _add_part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.material_override = mat
	parent.add_child(mi)
	all_meshes.append(mi)
	orig_mats.append(mat)
	return mi

func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 14
	c.rings = 6
	return c

func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b

func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	return s

func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 14
	return c

func _build_scene() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(CELL_W, CELL_H)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	world_root = Node3D.new()
	vp.add_child(world_root)

	# Neutral crisp studio lighting (top-front-left key + subtle cool rim)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b6c4d0")
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	world_root.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-34, 32, 0)
	key.light_color = Color("fff6e8")
	key.light_energy = 1.25
	world_root.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-12, -135, 0)
	rim.light_color = Color("8fb4d8")
	rim.light_energy = 0.45
	world_root.add_child(rim)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	# Match exact height & pixel scale of COSArt game NPCs
	cam.size = 2.62
	cam.position = Vector3(0.0, 0.96, 5.0)
	cam.current = true
	world_root.add_child(cam)

	# Materials (East-Asian Jiangnan calm palette, muted to match game NPCs)
	var m_skin := _mat("dfb392")
	var m_skin_sh := _mat("be8e6e")
	var m_hair := _mat("252126")
	var m_hair_hi := _mat("3a353d")
	var m_eye := _mat("1b1618")
	var m_scarf := _mat("bc8842")
	var m_scarf_dark := _mat("8c5e2a")
	var m_coat := _mat("3a4748")
	var m_coat_dark := _mat("293335")
	var m_gold := _mat("a69062")
	var m_belt := _mat("5a3d2e")
	var m_bag := _mat("6c4b36")
	var m_trouser_f := _mat("544038")
	var m_trouser_b := _mat("3e2f29")
	var m_boot_f := _mat("3c2b24")
	var m_boot_b := _mat("2c201b")
	var m_cuff := _mat("cfc2ad")

	# Character root (ground = y=0)
	char_root = Node3D.new()
	world_root.add_child(char_root)

	hips = Node3D.new()
	hips.position = Vector3(0, 0.92, 0)
	char_root.add_child(hips)

	# Pelvis core
	_add_part(hips, _box(Vector3(0.20, 0.14, 0.28)), Vector3(0, 0.02, 0), m_coat_dark)

	# Torso & Chest (broad, composed adult build)
	torso = Node3D.new()
	torso.position = Vector3(0, 0.06, 0)
	hips.add_child(torso)

	# Waist & ribcage
	_add_part(torso, _cyl(0.145, 0.125, 0.42), Vector3(0.0, 0.22, 0.0), m_coat, Vector3.ZERO, Vector3(0.86, 1.0, 1.28))
	# Belt + brass buckle
	_add_part(torso, _cyl(0.135, 0.135, 0.075), Vector3(0.0, 0.05, 0.0), m_belt, Vector3.ZERO, Vector3(0.90, 1.0, 1.32))
	_add_part(torso, _box(Vector3(0.05, 0.06, 0.06)), Vector3(0.11, 0.05, 0.0), m_gold)
	# Cross-body satchel strap & leather satchel on back-hip
	_add_part(torso, _box(Vector3(0.24, 0.04, 0.34)), Vector3(-0.02, 0.22, 0.0), m_belt, Vector3(0, 0, 38))
	_add_part(torso, _box(Vector3(0.15, 0.18, 0.11)), Vector3(-0.15, -0.02, 0.11), m_bag, Vector3(0, 0, -8))
	_add_part(torso, _box(Vector3(0.16, 0.07, 0.12)), Vector3(-0.15, 0.05, 0.11), m_belt, Vector3(0, 0, -8))
	_add_part(torso, _box(Vector3(0.03, 0.04, 0.03)), Vector3(-0.16, 0.01, 0.17), m_gold)

	# Shoulder capelet / lapel mantle with subtle antique-gold trim
	_add_part(torso, _cyl(0.125, 0.175, 0.14), Vector3(-0.01, 0.38, 0.0), m_coat_dark, Vector3.ZERO, Vector3(0.90, 1.0, 1.34))
	_add_part(torso, _cyl(0.172, 0.176, 0.018), Vector3(-0.01, 0.312, 0.0), m_gold, Vector3.ZERO, Vector3(0.90, 1.0, 1.34))
	# Understated thin front lapel edge
	_add_part(torso, _box(Vector3(0.022, 0.30, 0.028)), Vector3(0.112, 0.20, 0.0), m_gold)

	# Articulated Coat Skirt Panels (mid-thigh length, move with legs!)
	coat_front = Node3D.new()
	coat_front.position = Vector3(0.04, 0.02, 0)
	hips.add_child(coat_front)
	_add_part(coat_front, _box(Vector3(0.16, 0.34, 0.31)), Vector3(0.02, -0.17, 0), m_coat)
	_add_part(coat_front, _box(Vector3(0.165, 0.028, 0.315)), Vector3(0.02, -0.33, 0), m_gold)

	coat_back = Node3D.new()
	coat_back.position = Vector3(-0.04, 0.02, 0)
	hips.add_child(coat_back)
	_add_part(coat_back, _box(Vector3(0.17, 0.38, 0.32)), Vector3(-0.03, -0.19, 0), m_coat_dark)
	_add_part(coat_back, _box(Vector3(0.175, 0.028, 0.325)), Vector3(-0.03, -0.37, 0), m_gold)

	# Layered Ochre Scarf around collar
	_add_part(torso, _cyl(0.125, 0.14, 0.095), Vector3(0.0, 0.455, 0.0), m_scarf, Vector3.ZERO, Vector3(1.02, 1.0, 1.15))
	_add_part(torso, _cyl(0.118, 0.13, 0.045), Vector3(0.01, 0.49, 0.0), m_scarf_dark, Vector3.ZERO, Vector3(1.0, 1.0, 1.1))

	# Flowing Scarf Tail (2-segment chain behind neck)
	scarf_a = Node3D.new()
	scarf_a.position = Vector3(-0.10, 0.45, 0.03)
	torso.add_child(scarf_a)
	_add_part(scarf_a, _box(Vector3(0.08, 0.19, 0.10)), Vector3(-0.03, -0.09, 0), m_scarf, Vector3(0, 0, -18))
	scarf_b = Node3D.new()
	scarf_b.position = Vector3(-0.06, -0.17, 0)
	scarf_a.add_child(scarf_b)
	_add_part(scarf_b, _box(Vector3(0.065, 0.17, 0.09)), Vector3(-0.02, -0.08, 0), m_scarf_dark, Vector3(0, 0, -14))

	# Head & Neck (composed 26yo East-Asian adult: open clear face profile, sleek tapered hair, NO helmet look)
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.01, 0.49, 0.0)
	torso.add_child(head_pivot)
	# Neck
	_add_part(head_pivot, _cyl(0.052, 0.058, 0.10), Vector3(0.0, 0.04, 0.0), m_skin_sh)
	# Sculpted adult face & jawline
	_add_part(head_pivot, _sph(0.104), Vector3(0.008, 0.165, 0.0), m_skin, Vector3.ZERO, Vector3(0.95, 1.08, 0.88))
	_add_part(head_pivot, _box(Vector3(0.115, 0.085, 0.11)), Vector3(0.032, 0.112, 0.0), m_skin)
	# Clean nose bridge
	_add_part(head_pivot, _box(Vector3(0.026, 0.036, 0.022)), Vector3(0.102, 0.148, 0.0), m_skin)
	# Calm dark eyes & brow (positioned clearly below hairline)
	_add_part(head_pivot, _box(Vector3(0.02, 0.018, 0.105)), Vector3(0.088, 0.168, 0.0), m_eye)
	# Sleek tapered East-Asian hair (higher crown, exposed forehead/ear, neat tapered back)
	_add_part(head_pivot, _sph(0.108), Vector3(-0.024, 0.212, 0.0), m_hair, Vector3.ZERO, Vector3(0.98, 0.88, 0.96))
	_add_part(head_pivot, _box(Vector3(0.115, 0.115, 0.165)), Vector3(-0.058, 0.155, 0.0), m_hair)
	# Tapered side-swept top fringe (keeps face open & readable)
	_add_part(head_pivot, _box(Vector3(0.095, 0.042, 0.155)), Vector3(0.048, 0.232, 0.0), m_hair_hi, Vector3(0, 0, -10))

	# Helper to build an articulated leg
	var build_leg := func(z_off: float, m_tr: Material, m_bt: Material) -> Array[Node3D]:
		var hip := Node3D.new()
		hip.position = Vector3(0.0, 0.0, z_off)
		hips.add_child(hip)
		# Sleek thigh (0.44m)
		_add_part(hip, _cap(0.064, 0.46), Vector3(0, -0.22, 0), m_tr)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.44, 0)
		hip.add_child(knee)
		# Sleek shin (0.42m)
		_add_part(knee, _cap(0.052, 0.44), Vector3(0, -0.21, 0), m_tr)
		# Boot shaft cuff + subtle brass strap
		_add_part(knee, _cyl(0.058, 0.054, 0.16), Vector3(0, -0.34, 0), m_bt)
		_add_part(knee, _cyl(0.060, 0.060, 0.018), Vector3(0, -0.28, 0), m_gold)
		var ankle := Node3D.new()
		ankle.position = Vector3(0, -0.42, 0)
		knee.add_child(ankle)
		# Sleek leather boot (heel + tapered toe)
		_add_part(ankle, _box(Vector3(0.18, 0.075, 0.095)), Vector3(0.042, -0.02, 0), m_bt)
		_add_part(ankle, _box(Vector3(0.065, 0.05, 0.085)), Vector3(0.118, -0.032, 0), m_bt)
		return [hip, knee, ankle]

	var l_leg: Array[Node3D] = build_leg.call(-0.085, m_trouser_b, m_boot_b)
	l_hip = l_leg[0]; l_knee = l_leg[1]; l_ankle = l_leg[2]
	var r_leg: Array[Node3D] = build_leg.call(0.085, m_trouser_f, m_boot_f)
	r_hip = r_leg[0]; r_knee = r_leg[1]; r_ankle = r_leg[2]

	# Helper to build an articulated arm
	var build_arm := func(z_off: float, m_sleeve: Material, is_front: bool) -> Array[Node3D]:
		var sh := Node3D.new()
		sh.position = Vector3(0.0, 0.39, z_off)
		torso.add_child(sh)
		_add_part(sh, _cap(0.058, 0.30), Vector3(0, -0.14, 0), m_sleeve)
		var el := Node3D.new()
		el.position = Vector3(0, -0.27, 0)
		sh.add_child(el)
		_add_part(el, _cap(0.048, 0.27), Vector3(0, -0.13, 0), m_sleeve)
		# Shirt cuff + gold sleeve trim
		_add_part(el, _cyl(0.052, 0.048, 0.04), Vector3(0, -0.23, 0), m_gold)
		_add_part(el, _cyl(0.046, 0.044, 0.035), Vector3(0, -0.26, 0), m_cuff)
		# Hand
		_add_part(el, _sph(0.045), Vector3(0.01, -0.30, 0), m_skin)
		if is_front:
			lantern_hand = Marker3D.new()
			lantern_hand.position = Vector3(0.04, -0.31, 0.0)
			el.add_child(lantern_hand)
		return [sh, el]

	var l_arm: Array[Node3D] = build_arm.call(-0.175, m_coat_dark, false)
	l_sh = l_arm[0]; l_elbow = l_arm[1]
	var r_arm: Array[Node3D] = build_arm.call(0.175, m_coat, true)
	r_sh = r_arm[0]; r_elbow = r_arm[1]

	var shader := Shader.new()
	shader.code = NORMAL_SHADER_CODE
	normal_mat = ShaderMaterial.new()
	normal_mat.shader = shader

func _apply_pose(p: Dictionary) -> void:
	# Enforce anatomical knee constraint: knee >= 0 always (shin folds BACKWARD -Z rotation = forward knee!)
	var lh: float = p.get("lh", 0.0)
	var lk: float = maxf(0.0, p.get("lk", 0.0))
	var rh: float = p.get("rh", 0.0)
	var rk: float = maxf(0.0, p.get("rk", 0.0))

	char_root.rotation_degrees = Vector3(0, p.get("yaw", 0.0), 0)
	hips.position = Vector3(0, 0.92 + p.get("bob", 0.0), 0)
	torso.rotation_degrees = Vector3(0, p.get("twist", 0.0), -p.get("lean", 0.0))
	head_pivot.rotation_degrees = Vector3(0, -p.get("twist", 0.0) * 0.5, p.get("lean", 0.0) * 0.45)

	# Legs: +Z rotation swings thigh FORWARD (+X); -Z rotation at knee folds shin BACKWARD (-X)
	l_hip.rotation_degrees = Vector3(0, 0, lh)
	l_knee.rotation_degrees = Vector3(0, 0, -lk)
	l_ankle.rotation_degrees = Vector3(0, 0, p.get("la", 0.0))

	r_hip.rotation_degrees = Vector3(0, 0, rh)
	r_knee.rotation_degrees = Vector3(0, 0, -rk)
	r_ankle.rotation_degrees = Vector3(0, 0, p.get("ra", 0.0))

	# Coat flaps follow legs gently
	coat_front.rotation_degrees = Vector3(0, 0, maxf(0.0, maxf(lh, rh)) * 0.42 + 4.0)
	coat_back.rotation_degrees = Vector3(0, 0, minf(0.0, minf(lh, rh)) * 0.45 - 6.0)

	# Scarf tail subtle sway
	var sw: float = p.get("scarf", 0.0)
	scarf_a.rotation_degrees = Vector3(0, 0, -14.0 - absf(p.get("lean", 0.0)) * 1.5 + sw)
	scarf_b.rotation_degrees = Vector3(0, 0, -10.0 - sw * 0.7)

	# Arms: front arm (r) held calmly slightly forward to carry lantern; back arm (l) swings naturally
	l_sh.rotation_degrees = Vector3(0, 0, p.get("l_arm", 0.0))
	l_elbow.rotation_degrees = Vector3(0, 0, 16.0 + maxf(0.0, p.get("l_arm", 0.0)) * 0.35)
	r_sh.rotation_degrees = Vector3(0, 0, p.get("r_arm", 18.0))
	r_elbow.rotation_degrees = Vector3(0, 0, p.get("r_el", 34.0))

	# Smooth continuous grounding (no jerky per-frame lowest_y snapping!)
	char_root.force_update_transform()
	var lowest_y := minf(l_ankle.global_position.y, r_ankle.global_position.y) - 0.062
	var clamped_shift: float = lerpf(0.0, lowest_y, p.get("ground_blend", 0.35))
	hips.position.y -= clamped_shift
	char_root.force_update_transform()

func _set_normal_pass(enabled: bool) -> void:
	for i in range(all_meshes.size()):
		all_meshes[i].material_override = normal_mat if enabled else orig_mats[i]

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_build_scene()
	await process_frame
	await process_frame

	# Define poses for Row 0 (idle 4f), Row 1 (walk 8f), Row 3 (turn 6f).
	# Row 2 & Row 4 mirror walk/idle for full legacy SpriteFrames slot compatibility.
	var idle_poses: Array[Dictionary] = [
		{"bob": 0.000, "lean": 1.0, "lh": -4.0, "lk": 4.0, "rh": 6.0, "rk": 4.0, "l_arm": -6.0, "r_arm": 6.0, "r_el": 48.0, "scarf": 0.0},
		{"bob": 0.008, "lean": 1.2, "lh": -4.0, "lk": 4.0, "rh": 6.0, "rk": 4.0, "l_arm": -5.0, "r_arm": 7.0, "r_el": 49.0, "scarf": 3.5},
		{"bob": 0.014, "lean": 1.4, "lh": -4.0, "lk": 4.0, "rh": 6.0, "rk": 4.0, "l_arm": -4.0, "r_arm": 7.0, "r_el": 50.0, "scarf": 5.5},
		{"bob": 0.006, "lean": 1.1, "lh": -4.0, "lk": 4.0, "rh": 6.0, "rk": 4.0, "l_arm": -5.0, "r_arm": 6.0, "r_el": 49.0, "scarf": 2.0},
	]

	# Smooth 16-frame continuous trigonometric adult walk cycle (ZERO discrete keyframe snaps!)
	# Split across Row 1 (frames 0..7) and Row 2 (frames 8..15) in the same 1280x960 atlas.
	var walk_16: Array[Dictionary] = []
	for i in range(16):
		var ph := float(i) / 16.0
		var th := ph * TAU
		var th_opp := th + PI
		# Right leg (front) & Left leg (back): smooth periodic hip swing + anatomically forward-only knee flexion
		var rh := 21.0 * cos(th)
		var rk := 4.0 + 32.0 * pow(maxf(0.0, -sin(th - 0.35)), 1.35)
		var ra := -8.0 * cos(th) + 4.0 * sin(th)
		var lh := 21.0 * cos(th_opp)
		var lk := 4.0 + 32.0 * pow(maxf(0.0, -sin(th_opp - 0.35)), 1.35)
		var la := -8.0 * cos(th_opp) + 4.0 * sin(th_opp)
		# Smooth double-frequency vertical bob: lowest at contact (th=0,pi), highest at passing (th=pi/2,3pi/2)
		var bob := -0.022 * cos(th * 2.0) - 0.015
		var twist := 4.5 * cos(th)
		var l_arm := -14.0 * cos(th)
		var r_arm := 6.0 - 2.5 * cos(th)
		var r_el := 48.0 + 1.5 * sin(th)
		var scarf := 3.5 * sin(th * 2.0 - 0.6)
		walk_16.append({
			"bob": bob, "lean": 3.2, "twist": twist,
			"lh": lh, "lk": lk, "la": la,
			"rh": rh, "rk": rk, "ra": ra,
			"l_arm": l_arm, "r_arm": r_arm, "r_el": r_el,
			"scarf": scarf, "ground_blend": 0.25,
		})

	# True 3D 180-degree turn (0 -> 180 deg yaw around Y!)
	var turn_poses: Array[Dictionary] = [
		{"yaw":   0.0, "lean": 1.5, "lh":  -8.0, "lk":  8.0, "rh":  10.0, "rk":  6.0, "l_arm": -4.0, "r_arm": 6.0, "r_el": 48.0, "scarf": 3.0},
		{"yaw": -36.0, "lean": 1.0, "lh":  -4.0, "lk": 14.0, "rh":   6.0, "rk": 10.0, "l_arm": -2.0, "r_arm": 5.0, "r_el": 44.0, "scarf": 6.0},
		{"yaw": -78.0, "lean": 0.5, "lh":   4.0, "lk": 16.0, "rh":  -4.0, "rk": 12.0, "l_arm":  0.0, "r_arm": 4.0, "r_el": 40.0, "scarf": 8.0},
		{"yaw":-102.0, "lean": 0.5, "lh":  -4.0, "lk": 12.0, "rh":   4.0, "rk": 16.0, "l_arm":  0.0, "r_arm": 4.0, "r_el": 40.0, "scarf": 8.0},
		{"yaw":-144.0, "lean": 1.0, "lh":   6.0, "lk": 10.0, "rh":  -4.0, "rk": 14.0, "l_arm": -2.0, "r_arm": 5.0, "r_el": 44.0, "scarf": 5.0},
		{"yaw":-180.0, "lean": 1.5, "lh":  10.0, "lk":  6.0, "rh":  -8.0, "rk":  8.0, "l_arm": -4.0, "r_arm": 6.0, "r_el": 48.0, "scarf": 2.0},
	]

	var rows := [
		{"row": 0, "name": "idle", "poses": idle_poses},
		{"row": 1, "name": "walk_a", "poses": walk_16.slice(0, 8)},
		{"row": 2, "name": "walk_b", "poses": walk_16.slice(8, 16)},
		{"row": 3, "name": "turn", "poses": turn_poses},
		{"row": 4, "name": "sprint_brake", "poses": [idle_poses[0], idle_poses[1], idle_poses[2], idle_poses[3], idle_poses[0], idle_poses[0]]},
	]

	var albedo_atlas := Image.create_empty(CELL_W * COLS, CELL_H * ROWS, false, Image.FORMAT_RGBA8)
	var normal_atlas := Image.create_empty(CELL_W * COLS, CELL_H * ROWS, false, Image.FORMAT_RGBA8)
	var hand_points := {}

	for rinfo in rows:
		var r: int = rinfo.row
		var rname: String = rinfo.name
		var poses: Array = rinfo.poses
		var pts := []
		for c in range(poses.size()):
			_apply_pose(poses[c])
			# Project 3D lantern hand into 160x192 space (2x of 80x96)
			var hp2: Vector2 = cam.unproject_position(lantern_hand.global_position) * 2.0
			pts.append([int(round(hp2.x)), int(round(hp2.y))])

			# Pass 1: Albedo
			_set_normal_pass(false)
			await RenderingServer.frame_post_draw
			var img_a := vp.get_texture().get_image()
			albedo_atlas.blit_rect(img_a, Rect2i(0, 0, CELL_W, CELL_H), Vector2i(c * CELL_W, r * CELL_H))

			# Pass 2: Real 3D Normal
			_set_normal_pass(true)
			await RenderingServer.frame_post_draw
			var img_n := vp.get_texture().get_image()
			normal_atlas.blit_rect(img_n, Rect2i(0, 0, CELL_W, CELL_H), Vector2i(c * CELL_W, r * CELL_H))

		hand_points[rname] = pts

	albedo_atlas.save_png(OUT_DIR + "/raw_albedo_80x96.png")
	normal_atlas.save_png(OUT_DIR + "/raw_normal_80x96.png")
	var f := FileAccess.open(OUT_DIR + "/hand_points.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(hand_points, "  "))
	f.close()
	print("BAKED_3D_TRAVELER_OK ", OUT_DIR)
	quit(0)
