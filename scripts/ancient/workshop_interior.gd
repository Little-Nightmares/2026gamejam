extends Node3D
## Visual set for the Chen household; interaction markers and mechanics are scene siblings.

const Cosart = preload("res://scripts/world/cosart_kit.gd")
const Masonry = preload("res://shaders/cinematic/ancient_pixel_arch.gdshader")
const Atlas = "workshop_v22"
const Props = "pack_street_ancient/s_clutter"
const Fish = "prop_01_fish_lantern"
const WallTexture = preload("res://art/cosart/workshop_v22/limewash_brick.png")
const Limewash = preload("res://shaders/cinematic/workshop_limewash.gdshader")
const RainTexture = preload("res://art/cosart/workshop_v22/courtyard_rain.png")
const MoonTexture = preload("res://art/cosart/workshop_v22/courtyard_moon.png")
const SmokeTexture = preload("res://art/cosart/mg_04_brick_stove/thick_smoke_cloud.png")
const FlameFrames = [
	preload("res://art/cosart/mg_04_brick_stove/stove_flame_00.png"),
	preload("res://art/cosart/mg_04_brick_stove/stove_flame_01.png"),
	preload("res://art/cosart/mg_04_brick_stove/stove_flame_02.png"),
	preload("res://art/cosart/mg_04_brick_stove/stove_flame_03.png"),
	preload("res://art/cosart/mg_04_brick_stove/stove_flame_04.png"),
	preload("res://art/cosart/mg_04_brick_stove/stove_flame_05.png"),
]

var timber: ShaderMaterial
var dark_timber: ShaderMaterial
var stone: ShaderMaterial
var trim: ShaderMaterial
var plaster: ShaderMaterial
var moon: StandardMaterial3D
var rain_view: StandardMaterial3D
var lanterns: Array[Node3D] = []
var window_light: Array[OmniLight3D] = []
var coals: Sprite3D
var firewood: Node3D
var elapsed := 0.0

func _ready() -> void:
	timber = _finish(Color("664534"), Color("694a33"), 2)
	dark_timber = _finish(Color("382920"), Color("4e3740"), 2)
	stone = _finish(Color("777970"), Color("4e5347"), 0)
	trim = _finish(Color("82604a"), Color("75533d"), 2)
	plaster = ShaderMaterial.new()
	plaster.shader = Limewash
	plaster.set_shader_parameter("limewash", WallTexture)
	moon = _texture(MoonTexture)
	moon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_view = _texture(RainTexture)
	rain_view.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_build_shell()
	_build_workshop()
	_build_supper()
	_build_hearth()
	_build_foreground()
	_build_aftermath()
	if DisplayServer.get_name() == "headless":
		set_process(false)
	else:
		_airborne("WarmDust", Vector3(14.1, 2.16, -0.24), Vector3(7.8, 1.3, 1.3), null, 31)
		firewood = get_parent().get_node("WetFirewood")

func _build_shell() -> void:
	# The rear plane extends past both camera stops; all openings sit in front of that continuous backing.
	_box("BackCourt", Vector3(14.0, 4.2, -5.8), Vector3(86.0, 9.0, 0.24), dark_timber)
	for i in range(15):
		_box("CeilingBoard", Vector3(14, 5.62, -3.74+float(i)*0.47),
			Vector3(83.0, 0.14, 0.465), timber if i%5==0 else dark_timber)
	_box("CeilingValance", Vector3(14, 5.47, 2.93), Vector3(83, 0.43, 0.37), dark_timber)
	var windows: Array[Vector2] = [Vector2(7.7, 2.55), Vector2(16.95, 3.15), Vector2(26.2, 2.35)]
	var door_left := 2.54
	var door_right := 4.56
	_wall_bay(-25.0, door_left+25.0, 0.0, 5.6)
	_wall_bay(door_left, door_right-door_left, 3.16, 2.44)
	var wall_edge := door_right
	for window in windows:
		var left := window.x-window.y*0.5
		var span := left-wall_edge
		_wall_bay(wall_edge, span, 0.0, 5.6)
		_wall_bay(left, window.y, 0.0, 1.35)
		_wall_bay(left, window.y, 3.62, 2.0)
		_window(window.x, window.y)
		wall_edge = window.x+window.y*0.5
	_wall_bay(wall_edge, 53.0-wall_edge, 0.0, 5.6)
	for x in [0.9, 5.0, 10.15, 14.65, 19.85, 24.25, 28.3]:
		_post(self, x, -2.92, 4.62, timber, 0.22)
		for z in [-2.34, -1.26, -0.16]:
			_box("RafterReturn", Vector3(x, 4.52+(z+2.34)*0.11, z), Vector3(0.23, 0.25, 1.18), dark_timber)
	for y in [3.72, 4.45, 5.20]:
		_box("CrossBeam", Vector3(14.0, y, -2.92), Vector3(78, 0.22, 0.30), dark_timber)
		_box("BeamBead", Vector3(14.0, y-0.12, -2.74), Vector3(78, 0.035, 0.08), trim)
	_box("BaseCourse", Vector3(14, 0.18, -2.96), Vector3(78, 0.36, 0.24), stone)
	_door()

func _wall_bay(left: float, span: float, base: float, height: float) -> void:
	_box("LimewashedBrick", Vector3(left+span*0.5, base+height*0.5, -3.13),
		Vector3(span, height, 0.24), plaster)

func _window(x: float, width: float) -> void:
	_quad("CourtyardThroughLattice", Vector3(x, 2.49, -3.80), Vector2(width+0.41, 2.55), moon if x>10.0 and x<20.0 else rain_view)
	var bamboo := _sprite(self, "RainBamboo", "pack_street_common/foliage", "com_foliage_bamboo_grove_v02",
		Vector3(x-width*0.32, 1.11, -3.49), width*0.79, Color("375c6d"), false)
	var material := bamboo.material_override as ShaderMaterial
	material.set_shader_parameter("sway_amount", 0.13)
	(bamboo.mesh as QuadMesh).subdivide_depth = 8
	for y in [1.39, 1.53, 3.46, 3.58]:
		_box("Lintel", Vector3(x, y, -2.98), Vector3(width+0.30, 0.13, 0.26), timber)
	for offset: float in [-0.5, 0.0, 0.5]:
		_box("Mullion", Vector3(x+width*offset, 2.50, -2.96), Vector3(0.108, 2.14, 0.19), dark_timber)
	for i in range(1, 8):
		var bar_x := x+width*(float(i)/8.0-0.5)
		_box("CarvedVertical", Vector3(bar_x, 2.50, -3.04), Vector3(0.035, 1.84, 0.09), timber)
		for y: float in [1.92, 2.54, 3.13]:
			var motif := _box("DiamondLattice", Vector3(bar_x, y, -3.00), Vector3(0.15, 0.15, 0.072), trim)
			motif.rotation.z = PI*0.25
	for y: float in [1.93, 2.53, 3.13]:
		_box("CarvedHorizontal", Vector3(x, y, -3.04), Vector3(width, 0.049, 0.08), timber)
	_box("Sill", Vector3(x, 1.32, -2.87), Vector3(width+0.38, 0.14, 0.46), stone)
	window_light.append(_pool("MoonThroughWindow", Vector3(x, 2.78, -2.60), Color("91c0ee"), 1.8, 5.0))

func _door() -> void:
	var x := 3.55
	_quad("NightCourtThroughDoor", Vector3(x, 1.58, -4.48), Vector2(2.64, 3.20), rain_view)
	_box("PorchFlagstones", Vector3(x, 0.025, -3.54), Vector3(2.26, 0.10, 2.32), stone)
	for side: float in [-1.0, 1.0]:
		_post(self, x+side*1.0, -2.51, 3.36, timber, 0.23)
		_box("OpenShutter", Vector3(x+side*0.95, 1.56, -2.24), Vector3(0.28, 2.71, 0.23), trim)
	_box("DoorLintel", Vector3(x, 3.29, -2.52), Vector3(2.6, 0.31, 0.46), timber)
	_box("StoneThreshold", Vector3(x, 0.085, -1.99), Vector3(2.22, 0.17, 0.43), stone)
	_pool("EntryOilLight", Vector3(4.62, 2.51, -1.25), Color("ffc48b"), 2.05, 4.9)

func _build_workshop() -> void:
	var rack_x := 12.78
	for x in [9.64, 15.92]:
		_post(self, x, -2.38, 3.62, trim, 0.16)
	for y in [2.19, 3.55]:
		_box("BambooRack", Vector3(rack_x, y, -2.38), Vector3(6.45, 0.135, 0.18), trim)
	var poses := [
		[10.24, 3.34, 0.78, false, Color("e5c48c")],
		[11.44, 3.34, 1.21, true, Color("efae6d")],
		[12.85, 3.45, 1.46, true, Color("ffe1a4")],
		[14.42, 3.42, 1.06, false, Color("d2b991")],
		[15.32, 3.36, 0.95, true, Color("edac6c")],
		[13.27, 2.16, 1.01, false, Color("ddc499")],
		[18.62, 4.38, 1.48, true, Color("ffbe72")],
		[20.67, 4.34, 1.14, true, Color("f6c98e")],
	]
	for index in poses.size():
		var pose: Array = poses[index]
		_hanging_fish(float(pose[0]), float(pose[1]), float(pose[2]), bool(pose[3]), pose[4], index)
	_table_frame("JoineryBench", 14.12, -1.50, 4.12, 0.84, 1.06)
	_sprite(self, "SplitCanePasteScissorsAndCinnabar", Atlas, "bench_tools",
		Vector3(14.11, 1.066, -1.15), 3.28, Color("eee2c4"), false)
	_sprite(self, "CaneStock", "pack_street_ancient/m_props", "anc_prop_bamboo_bundle_stack_v01",
		Vector3(9.08, 0.0, -2.05), 1.31, Color("c3b08b"))
	_sprite(self, "WickerOffcuts", Props, "anc_clutter_bamboo_baskets_v02", Vector3(10.33, 0, -1.42), 0.91, Color("b6a077"))
	_oil_lamp(Vector3(10.43, 2.21, -2.02))
	_oil_lamp(Vector3(17.74, 2.68, -2.51))
	_pool("BenchOilLight", Vector3(13.94, 2.61, 0.25), Color("ffd3a8"), 3.25, 6.1)
	_pool("ChenBoFill", Vector3(11.24, 1.78, 2.05), Color("f8c291"), 1.55, 4.7)

func _hanging_fish(x: float, y: float, width: float, lit: bool, tint: Color, index: int) -> void:
	var pivot := Node3D.new()
	pivot.name = "HangingFish%d" % index
	pivot.position = Vector3(x, y, -2.09+float(index%3)*0.14)
	add_child(pivot)
	pivot.set_meta("turn", 0.045*float(index%3-1))
	var drop := float([0.27, 0.49, 0.38][index%3])
	_box("SilkCord", Vector3(0, -drop*0.5, 0), Vector3(0.016, drop, 0.016), trim, pivot)
	_sprite(pivot, "Lantern", Atlas, "hanging_fish_paper" if lit else "hanging_fish_frame",
		Vector3(0, -drop-width*0.48, 0), width, tint, false, index%2==0)
	lanterns.append(pivot)

func _build_supper() -> void:
	var x := 19.0
	var z := -1.30
	_ring("RoundSupperTop", Vector3(x, 0.90, z), 1.22, 0.14, trim)
	_ring("RoundSupperApron", Vector3(x, 0.76, z), 1.04, 0.15, timber)
	for side: float in [-1.0, 1.0]:
		for rear: float in [-1.0, 1.0]:
			_box("TableFoot", Vector3(x+side*0.60, 0.40, z+rear*0.54), Vector3(0.17, 0.80, 0.17), timber)
		_stool(Vector3(x+side*1.34, 0, z+0.15))
	var dishes := _sprite(self, "TeaAndRice", Atlas, "supper_crockery", Vector3(x, 0.972, z+0.42), 1.65, Color("efe9d3"), false)
	dishes.scale.y = 0.72
	Cosart.plant_card(dishes, 0.966)
	_pool("TablePaperGlow", Vector3(19.15, 2.42, -0.31), Color("ffbf81"), 2.0, 4.7)

func _build_hearth() -> void:
	var x := 22.02
	var z := -0.76
	_box("ChimneyBrick", Vector3(x+0.81, 1.65, z-0.25), Vector3(0.69, 3.30, 0.59), stone)
	_box("HearthPlinth", Vector3(x, 0.12, z), Vector3(2.24, 0.24, 1.02), stone)
	for side: float in [-1.0, 1.0]:
		_box("FireboxJamb", Vector3(x+side*0.75, 0.60, z), Vector3(0.72, 0.76, 1.01), stone)
	_box("SootedFirebox", Vector3(x, 0.52, z-0.36), Vector3(0.82, 0.60, 0.20), dark_timber)
	_box("HearthLintel", Vector3(x, 0.96, z), Vector3(2.23, 0.32, 1.01), stone)
	_box("StoneStoveTop", Vector3(x, 1.12, z+0.01), Vector3(2.37, 0.14, 1.12), stone)
	_sprite(self, "EarthenPot", Props, "anc_clutter_ceramic_jars_v02", Vector3(x+0.22, 1.19, z+0.24), 0.46, Color("c9a082"))
	coals = Sprite3D.new()
	coals.name = "BreathingEmbers"
	coals.position = Vector3(x, 0.44, z+0.49)
	coals.pixel_size = 0.0044
	coals.texture = FlameFrames[1]
	coals.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	coals.modulate = Color(0.82, 0.56, 0.32, 0.83)
	add_child(coals)
	_pool("FireboxLight", Vector3(x, 0.52, z+0.58), Color("ff945a"), 0.74, 1.55)
	_pool("HearthTaskLight", Vector3(x+0.1, 2.22, -0.26), Color("ffc28a"), 2.05, 4.6)
	if DisplayServer.get_name() != "headless":
		_airborne("PotSteam", Vector3(x+0.22, 1.82, z+0.34), Vector3(0.12, 0.035, 0.12), SmokeTexture, 8)

func _build_foreground() -> void:
	for x: float in [0.3, 7.31, 24.1, 28.4]:
		_post(self, x, 2.78, 5.11, dark_timber, 0.30)
		_box("FrontMortise", Vector3(x, 3.91, 2.73), Vector3(0.49, 0.21, 0.41), timber)
	_stool(Vector3(7.65, 0.0, 2.48))
	_stool(Vector3(23.79, 0.0, 2.45))
	_sprite(self, "ForegroundWicker", Props, "anc_clutter_bamboo_baskets_v01",
		Vector3(7.60, 2.50, 2.72), 0.57, Color("947860"), false)
	_box("BasketCord", Vector3(7.62, 3.12, 2.74), Vector3(0.024, 0.68, 0.025), trim)

func _oil_lamp(at: Vector3) -> void:
	_sprite(self, "WarmPaperOilLantern", "pack_street_ancient/xs_decals", "anc_decal_hanging_lantern_v03",
		at, 0.42, Color("ffe0a9"), false)
	_pool("OilLanternGlow", at+Vector3(0, 0.30, 0.34), Color("ffbc7a"), 1.38, 3.3)

func _build_aftermath() -> void:
	var intact := get_parent().get_node("WorkshopIntact")
	var damage := get_parent().get_node("WorkshopDamaged")
	_sprite(intact, "RailSample", Atlas, "hanging_fish_frame", Vector3(10.46, 1.92, -1.95), 0.84, Color("d3c395"), false)
	_sprite(damage, "ScorchedPaper", Fish, "fish_charred", Vector3(10.46, 1.92, -1.95), 0.82, Color("c7a18b"), false)
	var broken := _box("FallenBrace", Vector3(10.29, 0.27, -1.99), Vector3(1.5, 0.094, 0.095), timber, damage)
	broken.rotation.z = -0.32

func _process(delta: float) -> void:
	elapsed += delta
	for index in lanterns.size():
		var pivot := lanterns[index]
		pivot.rotation.z = float(pivot.get_meta("turn")) + (sin(elapsed*1.29+index*1.81)+sin(elapsed*2.20-index*0.74)*0.27)*0.045
		pivot.rotation.y = sin(elapsed*0.78+index*0.90)*0.065
	var tended := is_instance_valid(firewood) and not firewood.visible
	coals.texture = FlameFrames[int(elapsed*9.0)%FlameFrames.size()]
	coals.scale = Vector3.ONE*(1.10 if tended else 0.83)
	coals.modulate.a = (0.94 if tended else 0.58) + sin(elapsed*3.4)*0.051

func light_for_hour(daylight: bool) -> void:
	# Both fresh and post-flood visits retain a readable window against the oil-lit room.
	moon.albedo_color = Color("c4c7b9") if daylight else Color("b0ccea")
	rain_view.albedo_color = moon.albedo_color
	for light in window_light:
		light.light_color = Color("b9c4c3") if daylight else Color("91c0ee")

func _airborne(label: String, point: Vector3, extents: Vector3, tex: Texture2D, count: int) -> GPUParticles3D:
	var emitter := GPUParticles3D.new()
	emitter.name = label
	emitter.position = point
	emitter.amount = count
	emitter.lifetime = 3.6 if tex else 6.8
	emitter.preprocess = 3.6
	var flow := ParticleProcessMaterial.new()
	flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flow.emission_box_extents = extents
	flow.direction = Vector3(0.20, 1.0, 0.04)
	flow.spread = 42.0 if tex else 75.0
	flow.gravity = Vector3(0.004, 0.014, 0.0)
	flow.initial_velocity_min = 0.14 if tex else 0.035
	flow.initial_velocity_max = 0.23 if tex else 0.10
	flow.scale_min = 0.58
	flow.scale_max = 1.12
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.24, 0.78, 1.0])
	var tint := Color(0.76, 0.69, 0.58, 0.20) if tex else Color(0.88, 0.74, 0.45, 0.42)
	colors.colors = PackedColorArray([Color(tint, 0), tint, Color(tint, tint.a*0.5), Color(tint, 0)])
	var gradient := GradientTexture1D.new()
	gradient.gradient = colors
	flow.color_ramp = gradient
	emitter.process_material = flow
	var material := _texture(tex)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.36, 0.34) if tex else Vector2(0.027, 0.025)
	mesh.material = material
	emitter.draw_pass_1 = mesh
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)
	return emitter

func _post(parent: Node3D, x: float, z: float, height: float, mat: Material, breadth: float) -> void:
	_box("PostFoot", Vector3(x, 0.09, z), Vector3(breadth+0.16, 0.18, breadth+0.17), stone, parent)
	_box("MortisedPost", Vector3(x, height*0.5, z), Vector3(breadth, height, breadth), mat, parent)

func _table_frame(label: String, x: float, z: float, width: float, depth: float, height: float) -> void:
	_box(label, Vector3(x, height-0.075, z), Vector3(width, 0.15, depth), trim)
	_box("BenchApron", Vector3(x, height-0.23, z), Vector3(width-0.19, 0.19, depth-0.18), timber)
	for side: float in [-1.0, 1.0]:
		for rear: float in [-1.0, 1.0]:
			_box("SplayedBenchFoot", Vector3(x+side*(width*0.5-0.32), (height-0.29)*0.5, z+rear*depth*0.30),
				Vector3(0.15, height-0.29, 0.15), timber)

func _stool(at: Vector3) -> void:
	_box("StoolSeat", at+Vector3(0, 0.49, 0), Vector3(0.53, 0.084, 0.35), timber)
	for side: float in [-1.0, 1.0]:
		_box("StoolFoot", at+Vector3(side*0.175, 0.23, 0), Vector3(0.086, 0.46, 0.27), dark_timber)

func _pool(label: String, point: Vector3, color: Color, energy: float, spread: float) -> OmniLight3D:
	return Cosart.add_point_light(self, label, point, color, energy, spread, false)

func _sprite(parent: Node3D, label: String, directory: String, stem: String, at: Vector3,
		width: float, tint: Color, shadows := true, flip := false) -> MeshInstance3D:
	var directory_path := ("res:" + "//art/cosart").path_join(directory)
	var tex := Cosart.load_tex(directory_path.path_join(stem + ".png"))
	var piece := Cosart.card(parent, label, directory, stem, at, tint,
		width/Cosart.px_to_m(tex.get_width()), 1.7, shadows, false, Vector4(0, 0, 1, 1), flip)
	Cosart.plant_card(piece, parent.to_global(at).y)
	return piece

func _finish(base: Color, detail: Color, kind: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Masonry
	mat.set_shader_parameter("base_color", base)
	mat.set_shader_parameter("accent_color", detail)
	mat.set_shader_parameter("mat_mode", kind)
	mat.set_shader_parameter("pixels_per_meter", 40.0)
	mat.set_shader_parameter("mortar_strength", 0.38)
	return mat

func _texture(tex: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.90
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return mat

func _box(label: String, point: Vector3, dimensions: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _mount(label, point, mesh, material, parent if parent else self)

func _quad(label: String, point: Vector3, dimensions: Vector2, material: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = dimensions
	return _mount(label, point, mesh, material, self)

func _ring(label: String, point: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 32
	return _mount(label, point, mesh, material, self)

func _mount(label: String, point: Vector3, mesh: PrimitiveMesh, material: Material, parent: Node3D) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	prop.name = label
	prop.mesh = mesh
	prop.material_override = material
	prop.position = point
	parent.add_child(prop, true)
	return prop
