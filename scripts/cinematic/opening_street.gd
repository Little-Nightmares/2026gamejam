extends "res://scripts/cinematic/painted_stage.gd"

const FRONTAGE = preload("res://art/environment/riverbank_rebuild/street/connected_shops_186.png")
const OPENING_WILLOW = preload("res://art/environment/riverbank_rebuild/opening/willow.png")
const OPENING_REEDS = preload("res://art/environment/riverbank_rebuild/opening/reeds.png")
const OPENING_LANTERN = preload("res://art/environment/riverbank_rebuild/opening/lantern.png")
const OPENING_RIDGE = preload("res://art/environment/riverbank_rebuild/opening/ridge.png")
const OPENING_FOREST = preload("res://art/environment/riverbank_rebuild/opening/forest.png")
const OPENING_SHORE = preload("res://art/environment/riverbank_rebuild/opening/shore.png")
const WORKSHOP = preload("res://art/environment/riverbank_rebuild/opening/workshop.png")
const WATERGATE = preload("res://art/environment/riverbank_rebuild/opening/watergate.png")
const PASSAGE = preload("res://art/environment/riverbank_rebuild/opening/passage.png")
const FAMILY = preload("res://art/environment/riverbank_rebuild/opening/family.png")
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

func configure() -> void:
	# Distant layers with atmospheric haze separation.
	for x in [-55.0, 25.0, 105.0]:
		distance_card("MountainRidge", OPENING_RIDGE, Vector3(x, 7.2, -52.0), Vector2(99.0, 10.2), 0.34, Color("#4a5f70"))
	for x in [-45.0, 10.0, 65.0]:
		distance_card("OppositeWoods", OPENING_FOREST, Vector3(x, 2.8, -30.0), Vector2(65.0, 9.75), 0.22, Color("#3f565d"))
	for x in [-35.0, 8.0, 51.0, 94.0]:
		distance_card("OppositeSettlement", OPENING_SHORE, Vector3(x, 0.35, -17.0), Vector2(49.0, 4.48), 0.16, Color("#3f5866"), true)

	# Uniform scale of the approved 186x69 drawing. Grounded strictly at y = 0.
	var width := 15.3
	var height := width * 69.0 / 186.0
	var row := card("ConnectedShops", FRONTAGE, null, Vector3(1.0, height * 0.5, -1.8), Vector2(width, height),
		Rect2(), Color("#cfc9b8"), 0.0)
	var paint := row.material_override as ShaderMaterial
	paint.set_shader_parameter("lit_window", Vector4(90.0 / 186.0, 12.0 / 69.0, 125.0 / 186.0, 24.0 / 69.0))
	paint.set_shader_parameter("roughness", 0.86)
	paint.set_shader_parameter("auto_bump", 0.58)
	paint.set_shader_parameter("pom_depth", 0.030)
	paint.set_shader_parameter("carving_strength", 0.22)
	add_building_shell(row, FRONTAGE, 2.8, Color("#8b8c82"), 0.48, 0.86)

	# Taller rear buildings grounded strictly at y = 0 (uniformly scaled 1.18x so roof peeks naturally above without floating!).
	var rear_w := width * 1.18
	var rear_h := height * 1.18
	var rear_row := card("RearShopRow", FRONTAGE, null, Vector3(-4.6, rear_h * 0.5, -6.2), Vector2(rear_w, rear_h),
		Rect2(), Color("#5c6f76"), 0.0)
	(rear_row.material_override as ShaderMaterial).set_shader_parameter("auto_bump", 0.22)
	var rear_east := card("RearShopEast", FRONTAGE, null, Vector3(11.6, rear_h * 0.5, -7.4), Vector2(rear_w, rear_h),
		Rect2(), Color("#4e626a"), 0.0)
	(rear_east.material_override as ShaderMaterial).set_shader_parameter("auto_bump", 0.20)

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
	build_foreground_occlusion()

func build_foreground_occlusion() -> void:
	# Grounded quay-edge mooring posts strictly INSIDE QUAY_EDGE (4.12) at z = 3.82, y = 0.
	for mx in [1.85, 11.1, 18.8, 31.5, 41.2]:
		prop("QuayMooring", "rope", Vector3(mx, 0.0, 3.82), 0.64, Color("#6e7874"))

	# The Final Escape-style out-of-focus near-lens foreground occlusion (z = 15.2 ~ 17.4 for CAMERA_Z = 27.5):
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

	# Soft out-of-focus foreground foliage hugging the very bottom lens edge (just like The Final Escape!).
	for x in [-4.0, -0.8, 2.2, 5.4, 9.2, 13.0, 17.5, 22.0, 27.0, 32.5, 38.0, 44.0, 49.5]:
		var reeds := card("NearReeds", OPENING_REEDS, null, Vector3(x, -0.05, 17.2),
			Vector2(3.8, 1.95), Rect2(), Color("#1c2829"), 0.0)
		reeds.layers = NEAR_LAYER
		reeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(reeds.material_override as ShaderMaterial).set_shader_parameter("sway_amount", 0.06)

func build_route() -> void:
	# Preserve the existing interaction landmarks: family 416, house 728,
	# watergate 1274, east passage 1794. All dimensions are uniform in x/y and grounded at y = 0.
	var home := illustration("WorkshopFacade", WORKSHOP, Vector3(15.6, 0.0, -1.8), 7.4, Color("#cec8ba"))
	var home_paint := home.material_override as ShaderMaterial
	var door_rect := Vector4(0.395, 0.456, 0.598, 0.949)
	home_paint.set_shader_parameter("painted_door", door_rect)
	home_paint.set_shader_parameter("lit_window", Vector4(0.676, 0.459, 0.827, 0.740))
	home_paint.set_shader_parameter("auto_bump", 0.58)
	home_paint.set_shader_parameter("pom_depth", 0.036)
	home_paint.set_shader_parameter("carving_strength", 0.24)
	add_building_shell(home, WORKSHOP, 3.0, Color("#88867c"), 0.52, 0.78, door_rect)

	var mid_h := 7.65 * 69.0 / 93.0
	var mid_shops := card("JoinedMiddleShops", FRONTAGE, null, Vector3(23.1, mid_h * 0.5, -2.35), Vector2(7.65, mid_h),
		Rect2(0, 0, 93, 69), Color("#aeb8ae"), 0.0)
	var mid_mat := mid_shops.material_override as ShaderMaterial
	mid_mat.set_shader_parameter("auto_bump", 0.50)
	mid_mat.set_shader_parameter("pom_depth", 0.028)
	add_building_shell(mid_shops, FRONTAGE, 2.4, Color("#77837f"), 0.42, 0.85)

	var gate := illustration("WatergateFacade", WATERGATE, Vector3(29.25, 0.0, -1.55), 6.7, Color("#b8c1b6"))
	var gate_mat := gate.material_override as ShaderMaterial
	gate_mat.set_shader_parameter("auto_bump", 0.56)
	gate_mat.set_shader_parameter("pom_depth", 0.034)
	gate_mat.set_shader_parameter("carving_strength", 0.26)
	add_building_shell(gate, WATERGATE, 2.8, Color("#7c8782"), 0.42, 0.62, Vector4(-1, -1, -1, -1), 0.60)

	var east := illustration("EastPassageFacade", PASSAGE, Vector3(42.25, 0.0, -1.65), 7.8, Color("#b8bbb0"))
	var east_mat := east.material_override as ShaderMaterial
	east_mat.set_shader_parameter("auto_bump", 0.52)
	east_mat.set_shader_parameter("pom_depth", 0.030)
	add_building_shell(east, PASSAGE, 2.6, Color("#7c8480"), 0.44, 0.82)

	var rear_w := 15.3 * 1.18
	var rear_h := rear_w * 69.0 / 186.0
	var rear_east_shops := card("EastRearShops", FRONTAGE, null, Vector3(36.5, rear_h * 0.5, -6.2), Vector2(rear_w, rear_h),
		Rect2(), Color("#5a6c72"), 0.0)
	(rear_east_shops.material_override as ShaderMaterial).set_shader_parameter("auto_bump", 0.22)

	var ej_h := 15.3 * 69.0 / 186.0
	var east_joined := card("EastJoinedShops", FRONTAGE, null, Vector3(53.8, ej_h * 0.5, -2.2), Vector2(15.3, ej_h),
		Rect2(), Color("#aeb6aa"), 0.0)
	var ej_mat := east_joined.material_override as ShaderMaterial
	ej_mat.set_shader_parameter("auto_bump", 0.48)
	ej_mat.set_shader_parameter("pom_depth", 0.028)
	add_building_shell(east_joined, FRONTAGE, 2.4, Color("#77837f"), 0.42, 0.85)

	var person_height := 1.6
	var family := card("Family", FAMILY, null, Vector3(7.8, person_height / 2.0, 0.03),
		Vector2(person_height * 24.0 / 70.0, person_height), Rect2(), Color("#dcd0ba"), 0.0)
	family.set_meta("entity_id", "ancient.family")
	for item in [
		["WorkshopBench", "bench", Vector3(17.9, 0.0, -0.95), 0.85],
		["MiddleJars", "jars", Vector3(20.4, 0.0, -1.15), 0.72],
		["GateCrates", "crates", Vector3(26.2, 0.0, -0.95), 0.85],
		["GateRope", "rope", Vector3(31.5, 0.0, 3.72), 0.62],
		["EastSacks", "sacks", Vector3(38.6, 0.0, -1.05), 0.64],
		["EastCrocks", "crocks", Vector3(45.0, 0.0, -0.95), 0.78],
	]:
		prop(item[0], item[1], item[2], item[3], Color("#cac6b0"))
	for x in [24.0, 35.0]:
		prop("RiverWall", "wall", Vector3(x, 0.0, -4.5), 1.35, Color("#788682"))

func illustration(label: String, art: Texture2D, foot: Vector3, width: float, tint: Color) -> MeshInstance3D:
	var height := width * art.get_height() / float(art.get_width())
	return card(label, art, null, foot + Vector3.UP * height / 2.0, Vector2(width, height), Rect2(), tint, 0.0)

func bind_landmarks(map: Node2D, origin: float, units: float) -> void:
	for pair in [["Family", "Family"], ["House", "WorkshopFacade"], ["Gate", "WatergateFacade"], ["Passage", "EastPassageFacade"]]:
		get_node(pair[1]).position.x = (map.get_node("Interactions/" + pair[0]).position.x - origin) / units

func prop(label: String, key: String, foot: Vector3, height: float, tint: Color) -> MeshInstance3D:
	var art: Texture2D = PROPS[key]
	var node := card(label, art, null, foot + Vector3.UP * height * 0.5, Vector2(height * art.get_width() / art.get_height(), height),
		Rect2(), tint, 0.0)
	(node.material_override as ShaderMaterial).set_shader_parameter("auto_bump", 0.42)
	return node

func lantern(label: String, at: Vector3, height: float) -> MeshInstance3D:
	var view := card(label, OPENING_LANTERN, null, at, Vector2(height * 7.0 / 10.0, height), Rect2(), Color("#d4bc98"), 0.0)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(view.material_override as ShaderMaterial).set_shader_parameter("lamp_core", 0.48)
	attach_lantern_halo(view, height * 3.6, 0.34)
	return view
