extends Node3D
## Visual dressing only. The authored route, collision surfaces and arrival markers stay untouched.

const Cosart = preload("res://scripts/world/cosart_kit.gd")
const MASONRY = preload("res://shaders/cinematic/ancient_pixel_arch.gdshader")
const FOLIAGE = "pack_street_common/foliage"
const ANCIENT_PROPS = "pack_street_ancient/m_props"
const ART = "riverfront_v20"
const COSART_ROOT = "res:" + "//art/cosart"
const RAIL_ROWS = {
	"road": [8.0, 19.8, 34.8, 43.8, 57.7],
	"ancient": [6.8, 23.3, 35.5, 45.5, 63.4, 73.8, 86.6, 97.5, 116.4],
	"modern": [2.6, 19.0, 33.0, 40.0, 52.8, 66.5, 78.5, 92.0],
	"future": [4.3, 14.0, 26.0, 34.0, 46.0, 56.0, 67.0, 77.0, 91.0, 102.0],
}
const DOCK_OPENINGS = {
	"road": [52.5], "ancient": [17.0, 69.0],
	"modern": [8.5, 16.0], "future": [51.0, 97.0],
}
const FOREGROUND = {
	"road": [[8.4, "willow"], [21.1, "mooring"], [34.2, "reeds"], [42.3, "willow"], [57.0, "mooring"]],
	"ancient": [[7.2, "reeds"], [23.3, "willow"], [37.0, "mooring"], [45.3, "reeds"], [64.0, "willow"], [73.8, "mooring"], [86.4, "reeds"], [96.7, "mooring"]],
	"modern": [[3.0, "mooring"], [19.7, "willow"], [33.0, "lamp"], [40.0, "mooring"], [52.8, "reeds"], [66.5, "willow"], [78.5, "lamp"], [89.0, "mooring"]],
	"future": [[4.3, "reeds"], [14.0, "guide"], [25.9, "reeds"], [34.0, "guide"], [45.6, "guide"], [57.6, "guide"], [66.0, "reeds"], [76.0, "guide"], [91.3, "reeds"], [102.0, "guide"]],
}

var stone: ShaderMaterial
var cap: ShaderMaterial
var iron: StandardMaterial3D
var drift: GPUParticles3D
var drift_center := INF

func build(level) -> void:
	name = "RiverfrontDepth"
	var era: String = level.map_id
	var heritage := era in ["road", "ancient"]
	stone = _stone_material(Color("62685c") if heritage else Color("677675"), Color("424c39"))
	cap = _stone_material(Color("798074") if heritage else Color("809087"), Color("4a594e"))
	iron = StandardMaterial3D.new()
	iron.albedo_color = Color("556460") if era == "modern" else Color("758f87")
	iron.metallic = 0.52
	iron.roughness = 0.61
	iron.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var landmarks: Array[float] = []
	for point in level.get_node("Landmarks").get_children():
		if not point.spawn and not point.action.is_empty():
			landmarks.append(point.position.x)
	for x: float in RAIL_ROWS[era]:
		if _clear_span(x, 2.4, DOCK_OPENINGS[era]):
			_rail(era, x)
		_surface_detail(x - 1.0, x)
	for entrance: float in DOCK_OPENINGS[era]:
		_steps(era, entrance)
	for index in FOREGROUND[era].size():
		var entry: Array = FOREGROUND[era][index]
		_foreground(entry[1], entry[0], index, landmarks, DOCK_OPENINGS[era])
	if heritage:
		_build_drift()
		if era == "ancient":
			_heritage_clutter()
	if era == "road":
		_refine_card(level.get_node("Scenery/StoneSignpost"), "road_stele", 0.0)
		_road_court()
	elif era == "ancient":
		_refine_card(level.get_node("Scenery/WestSacks"), "woven_rice_sacks", 0.0)
		for fence in ["OuterFence_101", "OuterFence_114"]:
			_refine_card(level.get_node("Scenery/" + fence), "weathered_fence", 0.0)
		_card("Dockdog", "chr_animal_dog_bird", "dog_idle", Vector3(13.83, 0, -0.59), 0.88, Color("d1b890"), false)
	elif era == "future":
		_refine_future_stonework(level.get_node("Scenery"))

func _clear_span(x: float, margin: float, positions: Array) -> bool:
	for position_x: float in positions:
		if absf(position_x - x) < margin:
			return false
	return true

func _foreground(kind: String, preferred: float, index: int, landmarks: Array[float], openings: Array) -> void:
	var x := preferred
	# Tall foreground silhouettes get a wider exclusion zone than knee-height props.
	var tall := kind in ["willow", "lamp"]
	var margin := 4.1 if tall else 1.6
	for shift in [0.0, 0.9, -0.9, 1.8, -1.8]:
		x = preferred + shift
		if _clear_span(x, margin, landmarks) and _clear_span(x, 2.9, openings):
			break
		x = INF
	if not is_finite(x):
		return
	var piece: MeshInstance3D
	match kind:
		"willow":
			piece = _card("ForegroundWillow", FOLIAGE, "com_foliage_weeping_willow_v0%d" % (index % 3 + 1),
				Vector3(x, 0, 2.67), 3.6, Color("8c9576"), true, index % 2 == 0)
			_wind(piece, 0.15)
		"reeds":
			for i in 3:
				piece = _card("ShoreReeds", FOLIAGE, "com_foliage_reeds_cattail_v0%d" % ((index+i) % 3 + 1),
					Vector3(x + (i-1)*0.58, -0.48, 4.25+i*0.10), 0.77+i*0.24, Color("adb28c"), true, i % 2 == 0)
				_wind(piece, 0.10 + 0.04*i)
		"mooring":
			piece = _card("MooringBollard", ANCIENT_PROPS, "anc_prop_dock_mooring_bollard_v0%d" % (index % 2 + 1),
				Vector3(x, 0, 3.8), 0.65, Color("bbb19c"))
			_hanging_rope(x)
		"lamp":
			piece = _card("ForegroundStreetLamp", "pack_street_modern/m_props", "mod_prop_street_lamp_v01",
				Vector3(x, 0, 3.55), 0.60, Color("bbb9a3"))
		"guide":
			piece = _card("EcoGuide", ART, "guide_light", Vector3(x, 0, 3.74), 0.33, Color("e4cc9d"), false)
			var light := OmniLight3D.new()
			light.position = Vector3(x, 0.66, 3.71)
			light.light_color = Color("ffbb6d")
			light.light_energy = 0.72
			light.omni_range = 1.6
			add_child(light)
	if piece:
		piece.set_meta("foreground_clearance", margin)

func _rail(era: String, x: float) -> void:
	var heritage := era in ["road", "ancient"]
	var length := 2.85 if heritage else 3.30
	var z := 3.88
	if heritage:
		var rail := _card("CarvedStoneBalustrade", ANCIENT_PROPS, "anc_prop_stone_railing_seg_v01", Vector3(x, 0, z), length, Color("c8c6ab"))
		# Recessed masonry gives the painted carved elevation a real top and return faces.
		_block("StoneCopings", Vector3(x, 0.46, z-0.08), Vector3(length-0.22, 0.105, 0.23), cap)
		_block("StoneSill", Vector3(x, 0.06, z-0.08), Vector3(length, 0.12, 0.29), stone)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var rail_height := 0.68 if era == "modern" else 0.45
		_block("Handrail", Vector3(x, rail_height, z), Vector3(length, 0.06, 0.08), iron)
		_block("LowerRail", Vector3(x, rail_height*0.41, z), Vector3(length, 0.035, 0.055), iron)
		for i in range(-4, 5):
			var bar := _block("Baluster", Vector3(x + i*length/9.0, rail_height*0.52, z), Vector3(0.032, rail_height*0.89, 0.042), iron)
			if era == "modern" and i % 2 != 0:
				bar.rotation.z = 0.08
			if era == "modern" and i % 2 == 0:
				var ornament := _block("WroughtIronDiamond", Vector3(x+i*length/9.0, 0.46, z+0.01), Vector3(0.10, 0.10, 0.042), iron)
				ornament.rotation.z = PI*0.25
	for side: float in [-1.0, 1.0]:
		var post_x := x + side*length*0.52
		_block("Plinth", Vector3(post_x, 0.065, z), Vector3(0.38, 0.13, 0.35), stone)
		_block("RailPost", Vector3(post_x, 0.30, z), Vector3(0.24, 0.52, 0.25), cap)
		_block("PostCrown", Vector3(post_x, 0.59, z), Vector3(0.30, 0.095, 0.30), cap)

func _steps(era: String, x: float) -> void:
	var span := 2.95 if era == "future" else 1.88
	for i in 3:
		var top := -i*0.16
		_block("LandingTread", Vector3(x, top-0.22, 4.14+i*0.27), Vector3(span+i*0.18, 0.44, 0.42), stone)
	if era == "modern":
		for side: float in [-1.0, 1.0]:
			var first := Vector3(x+side*1.3, 0.56, 3.69)
			var last := first + Vector3(side*0.96, 0, 0)
			_block("DockChainHook", first-Vector3(0, 0.28, 0), Vector3(0.10, 0.56, 0.10), iron)
			_block("DockChainHook", last-Vector3(0, 0.28, 0), Vector3(0.10, 0.56, 0.10), iron)
			_chain(first, last)

func _chain(first: Vector3, last: Vector3) -> void:
	var link := TorusMesh.new()
	link.inner_radius = 0.030
	link.outer_radius = 0.046
	link.rings = 8
	link.ring_segments = 6
	for index in 16:
		var t := float(index)/15.0
		var node := MeshInstance3D.new()
		node.name = "IronChainLink"
		node.mesh = link
		node.material_override = iron
		node.position = first.lerp(last, t) - Vector3(0, sin(t*PI)*0.16, 0)
		node.rotation.x = PI*0.5 if index % 2 == 0 else 0.0
		add_child(node, true)

func _hanging_rope(x: float) -> void:
	var rope_mat := StandardMaterial3D.new()
	rope_mat.albedo_color = Color("938264")
	rope_mat.roughness = 0.94
	var previous := Vector3(x-0.17, 0.40, 4.05)
	for i in range(1, 10):
		var phase := float(i)*TAU/9.0
		var next := Vector3(x-0.17+sin(phase)*0.11, 0.22+cos(phase)*0.18, 4.05)
		var length := previous.distance_to(next)
		var fibre := _block("HempRope", (previous+next)*0.5, Vector3(0.025, length+0.015, 0.026), rope_mat)
		fibre.rotation.z = Vector2(next.x-previous.x, next.y-previous.y).angle() - PI*0.5
		previous = next

func _surface_detail(x: float, seed: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://art/cosart/riverfront_v20/wet_paving.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.38
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.5+fposmod(seed, 1.2), 0.64)
	var puddle := MeshInstance3D.new()
	puddle.name = "WetPaving"
	puddle.mesh = plane
	puddle.material_override = mat
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.position = Vector3(x, 0.022, 0.24+fposmod(seed, 2.40))
	puddle.rotation.y = sin(seed)*0.35
	add_child(puddle, true)
	var pieces := ["anc_decal_wall_moss_v01", "anc_decal_fallen_willow_leaves_v01", "anc_decal_wall_moss_v02"]
	var flecks := _card("PavingFlecks", "pack_street_ancient/xs_decals", pieces[int(seed)%3],
		Vector3(x+0.95, 0.026, -0.72), 0.76, Color("a3a48a"), false)
	flecks.rotation.x = -PI*0.5
	flecks.position = Vector3(x+0.95, 0.026, -0.72)

func _road_court() -> void:
	for i in 4:
		var x := 7.9+i*3.1
		_block("CourtyardWall", Vector3(x, 0.40, -4.35-i*0.55), Vector3(3.18, 0.8, 0.52), stone)
		_block("CourtyardCoping", Vector3(x, 0.83, -4.35-i*0.55), Vector3(3.25, 0.12, 0.64), cap)
		var shrub := _card("CourtShrub", FOLIAGE, "com_foliage_shrub_flower_v0%d"%(i%3+1),
			Vector3(x+0.6, 0, -3.87-i*0.55), 2.05+0.38*(i%2), Color("a1a487"), true, i%2==0)
		_wind(shrub, 0.075)
	_card("InnerGrove", FOLIAGE, "com_foliage_bamboo_grove_v02", Vector3(11.4, 0, -7.3), 2.2, Color("848b75"), false)
	_card("BehindPavilionRoof", "pack_street_ancient/xl_buildings", "anc_road_distant_fort_wall_v01",
		Vector3(18.5, 0, -11.4), 8.6, Color("6c7881"), false)
	_card("StoneSeat", "pack_street_ancient/s_clutter", "anc_clutter_stone_roller_v01", Vector3(19.2, 0, -3.35), 1.0, Color("a4a68c"), false)
	_card("Pottery", "pack_street_ancient/s_clutter", "anc_clutter_ceramic_jars_v01", Vector3(11.8, 0, -2.85), 0.95, Color("ba9e82"), false)

	_court_mist()

func _heritage_clutter() -> void:
	var basket := _card("WovenBaskets", "pack_street_ancient/s_clutter", "anc_clutter_bamboo_baskets_v01",
		Vector3(24.7, 0, -0.96), 1.24, Color("a99373"), false)
	var pot := _card("StreetPottery", "pack_street_ancient/s_clutter", "anc_clutter_ceramic_jars_v02",
		Vector3(42.3, 0, -1.1), 1.05, Color("ad9780"), false)
	for item in [basket, pot]:
		var shrub := _card("WallFootGrowth", FOLIAGE, "com_foliage_shrub_flower_v02",
			item.position * Vector3(1, 0, 1) + Vector3(0.80, 0, -0.20), 0.72, Color("879173"), false)
		_wind(shrub, 0.045)

func _court_mist() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mist := FogVolume.new()
	mist.name = "LowCourtMist"
	mist.size = Vector3(19.0, 1.25, 3.7)
	mist.position = Vector3(13.6, 0.56, -6.6)
	var material := FogMaterial.new()
	material.density = 0.085
	material.albedo = Color("677f8b")
	material.height_falloff = 1.3
	material.edge_fade = 0.38
	mist.material = material
	add_child(mist)

func _build_drift() -> void:
	if DisplayServer.get_name() == "headless":
		return
	drift = GPUParticles3D.new()
	drift.name = "RiverLeafDrift"
	drift.amount = 26
	drift.lifetime = 6.5
	drift.preprocess = 6.5
	var particles := ParticleProcessMaterial.new()
	particles.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(12, 1.4, 0.8)
	particles.direction = Vector3(1, -0.40, 0)
	particles.spread = 22.0
	particles.initial_velocity_min = 0.22
	particles.initial_velocity_max = 0.56
	particles.gravity = Vector3(0, -0.087, 0)
	particles.angle_min = -140.0
	particles.angle_max = 120.0
	particles.angular_velocity_min = -38.0
	particles.angular_velocity_max = 43.0
	particles.color = Color(0.78, 0.76, 0.51, 0.54)
	drift.process_material = particles
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.045, 0.018)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	drift.draw_pass_1 = mesh
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift.position = Vector3(12, 2.15, 2.0)
	add_child(drift)

func follow_camera(x: float) -> void:
	if drift != null and absf(x - drift_center) > 5.0:
		drift_center = x
		drift.position.x = x

func _wind(piece: MeshInstance3D, amount: float) -> void:
	var material := piece.material_override as ShaderMaterial
	var texture := Cosart.card_texture(piece)
	var mesh := piece.mesh as QuadMesh
	mesh.subdivide_width = 2
	mesh.subdivide_depth = 8
	material.set_shader_parameter("sway_amount", amount)
	material.set_shader_parameter("sway_root", float(texture.get_image().get_used_rect().end.y)/texture.get_height())

func _refine_future_stonework(scenery: Node3D) -> void:
	for piece in scenery.get_children():
		var label := String(piece.name)
		if label not in ["WindbreakWall", "TrialPoolRim"] and not label.begins_with("SegmentedStoneWall"):
			continue
		var elevation := piece.mesh as QuadMesh
		var ground := Cosart.painted_bottom(piece)
		var height := elevation.size.y * (0.67 if label == "TrialPoolRim" else 0.82)
		var span := elevation.size.x
		piece.hide()
		var segments := ceili(span/2.35)
		var segment := span/segments
		for i in segments:
			var x: float = piece.position.x-span*0.5+segment*(i+0.5)
			var position := Vector3(x, ground+height*0.5, piece.position.z)
			_block("QuayAshlar", position, Vector3(segment-0.035, height, 0.32), stone)
			_block("QuayCap", position+Vector3(0, height*0.5-0.035, 0), Vector3(segment-0.04, 0.092, 0.39), cap)

func _refine_card(piece: MeshInstance3D, stem: String, ground: float) -> void:
	var mat := piece.material_override.duplicate() as ShaderMaterial
	mat.set_shader_parameter("painting", load("res://art/cosart/riverfront_v20/" + stem + ".png"))
	mat.set_shader_parameter("normal_strength", 0.0)
	mat.set_shader_parameter("auto_bump", 0.43)
	piece.material_override = mat
	Cosart.plant_card(piece, ground)

func _card(label: String, directory: String, stem: String, pos: Vector3, width: float, tint: Color, shadows := true, flip := false) -> MeshInstance3D:
	var texture := Cosart.load_tex(COSART_ROOT.path_join(directory).path_join(stem + ".png"))
	var factor := width/Cosart.px_to_m(texture.get_width())
	var node := Cosart.card(self, label, directory, stem, pos, tint, factor, 1.05, shadows, false, Vector4(0, 0, 1, 1), flip)
	Cosart.plant_card(node, pos.y)
	return node

func _stone_material(base: Color, moss: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MASONRY
	mat.set_shader_parameter("base_color", base)
	mat.set_shader_parameter("accent_color", moss)
	mat.set_shader_parameter("mat_mode", 0)
	mat.set_shader_parameter("pixels_per_meter", 41.0)
	mat.set_shader_parameter("mortar_strength", 0.16)
	return mat

func _block(label: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	add_child(node, true)
	return node
