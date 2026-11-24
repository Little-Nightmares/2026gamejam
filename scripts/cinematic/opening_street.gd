extends "res://scripts/cinematic/painted_stage.gd"

const PropsAtlas = preload("res://scripts/cinematic/street_props_atlas.gd")
const FRONTAGE = preload("res://art/environment/riverbank_rebuild/street/connected_shops_186.png")
const FRONTAGE_NORMAL = preload("res://art/environment/riverbank_rebuild/street/connected_shops_186_normal.png")
const OPENING_REEDS = preload("res://art/environment/riverbank_rebuild/opening/reeds.png")
const OPENING_LANTERN = preload("res://art/environment/riverbank_rebuild/opening/lantern.png")
const OPENING_RIDGE = preload("res://art/environment/riverbank_rebuild/opening/ridge.png")
const OPENING_FOREST = preload("res://art/environment/riverbank_rebuild/opening/forest.png")
const OPENING_SHORE = preload("res://art/environment/riverbank_rebuild/opening/shore.png")
const WORKSHOP = preload("res://art/environment/riverbank_rebuild/opening/workshop.png")
const WORKSHOP_NORMAL = preload("res://art/environment/riverbank_rebuild/opening/workshop_normal.png")
const WATERGATE = preload("res://art/environment/riverbank_rebuild/opening/watergate.png")
const WATERGATE_NORMAL = preload("res://art/environment/riverbank_rebuild/opening/watergate_normal.png")
const PASSAGE = preload("res://art/environment/riverbank_rebuild/opening/passage.png")
const PASSAGE_NORMAL = preload("res://art/environment/riverbank_rebuild/opening/passage_normal.png")
const FAMILY = preload("res://art/environment/riverbank_rebuild/opening/family.png")
const FAMILY_NORMAL = preload("res://art/environment/riverbank_rebuild/opening/family_normal.png")
const PROPS := {
	"jars": preload("res://art/environment/riverbank_rebuild/opening/jars.png"),
	"crates": preload("res://art/environment/riverbank_rebuild/opening/crates.png"),
	"bench": preload("res://art/environment/riverbank_rebuild/opening/bench.png"),
	"rope": preload("res://art/environment/riverbank_rebuild/opening/rope.png"),
	"sacks": preload("res://art/environment/riverbank_rebuild/opening/sacks.png"),
	"crocks": preload("res://art/environment/riverbank_rebuild/opening/crocks.png"),
	"wall": preload("res://art/environment/riverbank_rebuild/opening/wall.png"),
	"boat": preload("res://art/environment/riverbank_rebuild/opening/boat.png"),
}
const PROP_NORMALS := {
	"jars": preload("res://art/environment/riverbank_rebuild/opening/jars_normal.png"),
	"crates": preload("res://art/environment/riverbank_rebuild/opening/crates_normal.png"),
	"bench": preload("res://art/environment/riverbank_rebuild/opening/bench_normal.png"),
	"rope": preload("res://art/environment/riverbank_rebuild/opening/rope_normal.png"),
	"sacks": preload("res://art/environment/riverbank_rebuild/opening/sacks_normal.png"),
	"crocks": preload("res://art/environment/riverbank_rebuild/opening/crocks_normal.png"),
	"wall": preload("res://art/environment/riverbank_rebuild/opening/wall_normal.png"),
	"boat": preload("res://art/environment/riverbank_rebuild/opening/boat_normal.png"),
}

func configure() -> void:
	# Distant layers with atmospheric haze separation.
	for x in [-55.0, 25.0, 105.0]:
		distance_card("MountainRidge", OPENING_RIDGE, Vector3(x, 7.2, -52.0), Vector2(99.0, 10.2), 0.34, Color("#4a5f70"))
	for x in [-45.0, 10.0, 65.0]:
		distance_card("OppositeWoods", OPENING_FOREST, Vector3(x, 2.8, -30.0), Vector2(65.0, 9.75), 0.22, Color("#3f565d"))
	for x in [-35.0, 8.0, 51.0, 94.0]:
		distance_card("OppositeSettlement", OPENING_SHORE, Vector3(x, 0.35, -17.0), Vector2(49.0, 4.48), 0.16, Color("#3f5866"), true)

	# Uniform scale of the approved 186x69 drawing with multi-frequency pixel normal map.
	var width := 15.3
	var height := width * 69.0 / 186.0
	var row := card("ConnectedShops", FRONTAGE, FRONTAGE_NORMAL, Vector3(1.0, height * 0.5, -1.8), Vector2(width, height),
		Rect2(), Color("#cfc9b8"), 0.96)
	var paint := row.material_override as ShaderMaterial
	paint.set_shader_parameter("lit_window", Vector4(90.0 / 186.0, 12.0 / 69.0, 125.0 / 186.0, 24.0 / 69.0))
	paint.set_shader_parameter("roughness", 0.86)
	paint.set_shader_parameter("auto_bump", 0.35)
	paint.set_shader_parameter("pom_depth", 0.030)
	paint.set_shader_parameter("carving_strength", 0.22)
	add_building_shell(row, FRONTAGE, 2.8, Color("#8b8c82"), 0.48, 0.86)

	# Taller rear buildings grounded strictly at y = 0 (uniformly scaled 1.18x so roof peeks naturally above without floating!).
	var rear_w := width * 1.18
	var rear_h := height * 1.18
	var rear_row := card("RearShopRow", FRONTAGE, FRONTAGE_NORMAL, Vector3(-4.6, rear_h * 0.5, -6.2), Vector2(rear_w, rear_h),
		Rect2(), Color("#5c6f76"), 0.68)
	var rear_east := card("RearShopEast", FRONTAGE, FRONTAGE_NORMAL, Vector3(11.6, rear_h * 0.5, -7.4), Vector2(rear_w, rear_h),
		Rect2(), Color("#4e626a"), 0.64)

	# Rear grounded willow trees (bottom strictly at y = 0) scaled so flat top edge clears telephoto + gaze viewport top (~8.3m at z=-5).
	var rear_tree_w := 5.8
	var rear_tree_h := rear_tree_w * WILLOW.get_height() / float(WILLOW.get_width())
	for rx in [-3.4, 5.4, 13.8, 25.5, 39.0]:
		var rear_tree := card("RearCanopy", WILLOW, WILLOW_NORMAL, Vector3(rx, rear_tree_h * 0.5, -5.0),
			Vector2(rear_tree_w, rear_tree_h), Rect2(), Color("#435b59"), 0.32)
		(rear_tree.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.045)
		rear_tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	prop("BoundaryWall", "wall", Vector3(10.2, 0.0, -4.5), 1.5, Color("#788682"))
	for item in [
		["DoorJars", "jars", Vector3(-4.8, 0.0, -1.15), 0.72],
		["DeliveryCrates", "crates", Vector3(-2.5, 0.0, -1.05), 0.69],
		["JoineryBench", "bench", Vector3(4.7, 0.0, -0.95), 0.82],
		["Sacks", "sacks", Vector3(7.5, 0.0, -1.05), 0.64],
		["Crocks", "crocks", Vector3(-6.7, 0.0, -0.75), 0.91],
		["MooringRope", "rope", Vector3(5.3, 0.0, 3.72), 0.62],
		["MooredBoat", "boat", Vector3(7.0, -0.38, 4.9), 0.66],
	]:
		prop(item[0], item[1], item[2], item[3], Color("#cac6b0"))

	# Hero riverside willow firmly rooted on the walkway at y = 0, z = 0.14; scaled so flat top edge clears viewport top (~7.3m).
	var hero_w := 5.1
	var hero_h := hero_w * WILLOW.get_height() / float(WILLOW.get_width())
	var hero_willow := card("AncientWillow", WILLOW, WILLOW_NORMAL, Vector3(8.8, hero_h * 0.5, 0.14),
		Vector2(hero_w, hero_h), Rect2(), Color("#aeb8a2"), 0.55)
	(hero_willow.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.05)

	build_route()
	build_alleyways()
	build_hanging_details()
	build_foreground_occlusion()

func build_alleyways() -> void:
	# Two recessed dark foggy alleyways extending back into -Z with cross-alley hanging ropes.
	for alley_x in [11.4, 35.0]:
		var wall_h := 4.4
		var alley_depth := 6.8
		var half_gap := 1.25
		for side in [-1.0, 1.0]:
			var side_wall := card("AlleyWall", FRONTAGE, FRONTAGE_NORMAL,
				Vector3(alley_x + side * half_gap, wall_h * 0.5, -1.9 - alley_depth * 0.5),
				Vector2(alley_depth, wall_h), Rect2(0, 10, 42, 59), Color("#637275"), 0.72)
			side_wall.rotation_degrees.y = -90.0 * side
		var back_wall := prop("AlleyBackWall", "wall", Vector3(alley_x, 0.0, -8.5), 2.8, Color("#56666d"))
		back_wall.scale.x = 1.4
		var rope := card("AlleyCrossRope", PropsAtlas.cross_rope_texture(), null,
			Vector3(alley_x, 3.65, -2.15), Vector2(3.1, 0.78), Rect2(), Color("#b4a894"), 0.0)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(rope.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.045)

func build_hanging_details() -> void:
	# Swaying ancient-town cloth banners / wine flags & wooden shop signboards breaking up horizontal eaves.
	var banners := [
		[-2.35, 3.10, -1.48, 0, 0.72, 1.44],
		[2.10, 3.05, -1.46, 1, 0.66, 1.32],
		[6.15, 2.98, -1.48, 2, 0.68, 1.36],
		[13.45, 3.12, -1.46, 0, 0.70, 1.40],
		[19.85, 3.08, -1.95, 1, 0.68, 1.36],
		[25.35, 2.98, -1.95, 2, 0.66, 1.32],
		[33.15, 3.05, -1.42, 0, 0.72, 1.44],
		[39.20, 3.10, -1.35, 2, 0.70, 1.40],
		[46.80, 3.05, -1.85, 1, 0.68, 1.36],
	]
	for b in banners:
		var node := card("ShopBanner", PropsAtlas.banner_texture(b[3]), PropsAtlas.banner_normal_texture(),
			Vector3(b[0], b[1], b[2]), Vector2(b[4], b[5]), Rect2(), Color("#d4ccb8"), 0.85)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := node.material_override as ShaderMaterial
		mat.set_shader_parameter("sway_amount", 0.075)
		mat.set_shader_parameter("warm_emissive_strength", 0.25)

	var signs := [
		[0.55, 3.32, -1.62, 0],
		[5.10, 3.30, -1.62, 1],
		[23.05, 3.25, -2.18, 0],
		[38.30, 3.35, -1.48, 1],
		[43.10, 3.32, -1.48, 0],
	]
	for s in signs:
		var sign_node := card("ShopSignboard", PropsAtlas.signboard_texture(s[3]), PropsAtlas.signboard_normal_texture(),
			Vector3(s[0], s[1], s[2]), Vector2(1.55, 0.56), Rect2(), Color("#d8cdb6"), 0.90)
		var smat := sign_node.material_override as ShaderMaterial
		smat.set_shader_parameter("warm_emissive_strength", 0.95)

	# Wooden lantern brackets holding projecting eaves lanterns.
	for bx in [3.48, 16.72, 22.12, 27.82, 38.42, 42.82]:
		var bracket := card("LanternBracket", PropsAtlas.lantern_bracket_texture(), null,
			Vector3(bx, 2.58, -1.32), Vector2(0.56, 0.40), Rect2(), Color("#988d7c"), 0.0)
		bracket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Low riverside bank reed tufts breaking up the straight stone curb line.
	for rx in [-5.8, -0.4, 4.1, 10.4, 15.2, 20.6, 26.8, 33.4, 40.5, 47.4]:
		var bank_reed := card("BankReeds", OPENING_REEDS, null,
			Vector3(rx, 0.16, 3.68), Vector2(1.25, 0.62), Rect2(), Color("#728378"), 0.0)
		bank_reed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(bank_reed.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.045)

	# Additional moored wooden boats along the canal (each paired with a bow oil lamp in lighting_study.gd).
	for boat_x in [21.6, 36.8]:
		var boat := prop("MooredBoat", "boat", Vector3(boat_x, -0.38, 4.95), 0.68, Color("#aeb4a4"))
		boat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_foreground_occlusion() -> void:
	# Grounded quay-edge mooring posts strictly INSIDE QUAY_EDGE (4.12) at z = 3.82, y = 0.
	for mx in [1.85, 11.1, 18.8, 31.5, 41.2]:
		prop("QuayMooring", "rope", Vector3(mx, 0.0, 3.82), 0.64, Color("#6e7874"))

	# The Final Escape-style out-of-focus near-lens foreground occlusion (z = 15.2 ~ 17.6 for CAMERA_Z = 27.5):
	# Physically blurred by CameraAttributesPractical near-DOF (zero fake hard rim outline!).
	# Trunks extend below the bottom of the camera frustum so they NEVER appear floating on water.
	for data in [
		[-1.8, 15.4, 3.8],
		[5.6, 15.6, 3.6],
		[14.2, 15.5, 3.8],
		[23.4, 15.7, 3.6],
		[35.2, 15.5, 3.8],
		[46.4, 15.6, 3.6],
	]:
		var w: float = data[2]
		var h := w * WILLOW.get_height() / float(WILLOW.get_width())
		var tree := card("NearWillow", WILLOW, WILLOW_NORMAL, Vector3(data[0], h * 0.36 - 0.55, data[1]),
			Vector2(w, h), Rect2(), Color("#263437"), 0.30)
		tree.layers = NEAR_LAYER
		tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(tree.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.06)

	# Two-depth lush out-of-focus bottom foreground foliage (just like The Final Escape!).
	for x in [-4.2, -0.9, 2.4, 5.8, 9.6, 13.4, 17.8, 22.4, 27.2, 32.8, 38.2, 44.2, 49.6]:
		var reeds := card("NearReeds", OPENING_REEDS, null, Vector3(x, 0.14, 17.3),
			Vector2(4.2, 2.25), Rect2(), Color("#1a2628"), 0.0)
		reeds.layers = NEAR_LAYER
		reeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(reeds.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.065)
	for x in [-2.4, 4.0, 11.4, 19.6, 29.8, 41.0]:
		var inner_reeds := card("NearReedsMid", OPENING_REEDS, null, Vector3(x, 0.24, 16.3),
			Vector2(3.5, 1.95), Rect2(), Color("#233234"), 0.0)
		inner_reeds.layers = NEAR_LAYER
		inner_reeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(inner_reeds.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.055)

func build_route() -> void:
	# Preserve the existing interaction landmarks: family 416, house 728,
	# watergate 1274, east passage 1794. All dimensions are uniform in x/y and grounded at y = 0.
	var home := illustration("WorkshopFacade", WORKSHOP, Vector3(15.6, 0.0, -1.8), 7.4, Color("#cec8ba"), WORKSHOP_NORMAL, 1.0)
	var home_paint := home.material_override as ShaderMaterial
	var door_rect := Vector4(0.395, 0.456, 0.598, 0.949)
	home_paint.set_shader_parameter("painted_door", door_rect)
	home_paint.set_shader_parameter("lit_window", Vector4(0.676, 0.459, 0.827, 0.740))
	home_paint.set_shader_parameter("auto_bump", 0.32)
	home_paint.set_shader_parameter("pom_depth", 0.036)
	home_paint.set_shader_parameter("carving_strength", 0.24)
	add_building_shell(home, WORKSHOP, 3.0, Color("#88867c"), 0.52, 0.78, door_rect)

	var mid_h := 7.65 * 69.0 / 93.0
	var mid_shops := card("JoinedMiddleShops", FRONTAGE, FRONTAGE_NORMAL, Vector3(23.1, mid_h * 0.5, -2.35), Vector2(7.65, mid_h),
		Rect2(0, 0, 93, 69), Color("#aeb8ae"), 0.92)
	var mid_mat := mid_shops.material_override as ShaderMaterial
	mid_mat.set_shader_parameter("auto_bump", 0.28)
	mid_mat.set_shader_parameter("pom_depth", 0.028)
	add_building_shell(mid_shops, FRONTAGE, 2.4, Color("#77837f"), 0.42, 0.85)

	var gate := illustration("WatergateFacade", WATERGATE, Vector3(29.25, 0.0, -1.55), 6.7, Color("#b8c1b6"), WATERGATE_NORMAL, 0.96)
	var gate_mat := gate.material_override as ShaderMaterial
	gate_mat.set_shader_parameter("auto_bump", 0.30)
	gate_mat.set_shader_parameter("pom_depth", 0.034)
	gate_mat.set_shader_parameter("carving_strength", 0.26)
	add_building_shell(gate, WATERGATE, 2.8, Color("#7c8782"), 0.42, 0.62, Vector4(-1, -1, -1, -1), 0.60)

	var east := illustration("EastPassageFacade", PASSAGE, Vector3(42.25, 0.0, -1.65), 7.8, Color("#b8bbb0"), PASSAGE_NORMAL, 0.95)
	var east_mat := east.material_override as ShaderMaterial
	east_mat.set_shader_parameter("auto_bump", 0.28)
	east_mat.set_shader_parameter("pom_depth", 0.030)
	add_building_shell(east, PASSAGE, 2.6, Color("#7c8480"), 0.44, 0.82)

	var rear_w := 15.3 * 1.18
	var rear_h := rear_w * 69.0 / 186.0
	var rear_east_shops := card("EastRearShops", FRONTAGE, FRONTAGE_NORMAL, Vector3(36.5, rear_h * 0.5, -6.2), Vector2(rear_w, rear_h),
		Rect2(), Color("#5a6c72"), 0.64)

	var ej_h := 15.3 * 69.0 / 186.0
	var east_joined := card("EastJoinedShops", FRONTAGE, FRONTAGE_NORMAL, Vector3(53.8, ej_h * 0.5, -2.2), Vector2(15.3, ej_h),
		Rect2(), Color("#aeb6aa"), 0.88)
	var ej_mat := east_joined.material_override as ShaderMaterial
	ej_mat.set_shader_parameter("auto_bump", 0.28)
	ej_mat.set_shader_parameter("pom_depth", 0.028)
	add_building_shell(east_joined, FRONTAGE, 2.4, Color("#77837f"), 0.42, 0.85)

	var person_height := 1.6
	var family := card("Family", FAMILY, FAMILY_NORMAL, Vector3(7.8, person_height / 2.0, 0.03),
		Vector2(person_height * 24.0 / 70.0, person_height), Rect2(), Color("#dcd0ba"), 0.90)
	family.set_meta("entity_id", "ancient.family")
	for item in [
		# Clustered lived-in street props instead of sparse single placements.
		["WorkshopBench", "bench", Vector3(17.9, 0.0, -0.95), 0.85],
		["WorkshopCrates", "crates", Vector3(18.7, 0.0, -1.15), 0.62],
		["WorkshopJars", "jars", Vector3(13.6, 0.0, -1.12), 0.72],
		["MiddleJars", "jars", Vector3(20.4, 0.0, -1.15), 0.74],
		["MiddleSacks", "sacks", Vector3(21.1, 0.0, -1.05), 0.58],
		["MiddleBench", "bench", Vector3(24.6, 0.0, -1.10), 0.82],
		["GateCrates", "crates", Vector3(26.2, 0.0, -0.95), 0.85],
		["GateSacks", "sacks", Vector3(26.9, 0.0, -1.10), 0.62],
		["GateRope", "rope", Vector3(31.5, 0.0, 3.72), 0.62],
		["EastAlleyJars", "jars", Vector3(33.3, 0.0, -1.12), 0.74],
		["EastTeahouseBench", "bench", Vector3(37.6, 0.0, -0.98), 0.84],
		["EastSacks", "sacks", Vector3(38.6, 0.0, -1.05), 0.64],
		["EastCrocks", "crocks", Vector3(45.0, 0.0, -0.95), 0.78],
		["FarEastCrates", "crates", Vector3(47.4, 0.0, -1.08), 0.70],
	]:
		prop(item[0], item[1], item[2], item[3], Color("#cac6b0"))
	for x in [24.0, 35.0]:
		prop("RiverWall", "wall", Vector3(x, 0.0, -4.5), 1.35, Color("#788682"))

func illustration(label: String, art: Texture2D, foot: Vector3, width: float, tint: Color,
		normal: Texture2D = null, relief := 0.0) -> MeshInstance3D:
	var height := width * art.get_height() / float(art.get_width())
	return card(label, art, normal, foot + Vector3.UP * height / 2.0, Vector2(width, height), Rect2(), tint, relief)

func bind_landmarks(map: Node2D, origin: float, units: float) -> void:
	for pair in [["Family", "Family"], ["House", "WorkshopFacade"], ["Gate", "WatergateFacade"], ["Passage", "EastPassageFacade"]]:
		get_node(pair[1]).position.x = (map.get_node("Interactions/" + pair[0]).position.x - origin) / units

func prop(label: String, key: String, foot: Vector3, height: float, tint: Color) -> MeshInstance3D:
	var art: Texture2D = PROPS[key]
	var normal: Texture2D = PROP_NORMALS.get(key, null)
	var relief := 0.92 if normal != null else 0.0
	var node := card(label, art, normal, foot + Vector3.UP * height * 0.5, Vector2(height * art.get_width() / art.get_height(), height),
		Rect2(), tint, relief)
	if normal == null:
		(node.material_override as ShaderMaterial).set_shader_parameter("auto_bump", 0.42)
	return node

func lantern(label: String, at: Vector3, height: float) -> MeshInstance3D:
	var view := card(label, OPENING_LANTERN, null, at, Vector2(height * 7.0 / 10.0, height), Rect2(), Color("#d4bc98"), 0.0)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(view.material_override as ShaderMaterial).set_shader_parameter("lamp_core", 0.48)
	attach_lantern_halo(view, height * 3.6, 0.34)
	return view
