extends Node3D

const SURFACE = preload("res://shaders/cinematic/painted_surface.gdshader")
const DISTANCE = preload("res://shaders/cinematic/painted_distance.gdshader")
const HALO_3D = preload("res://shaders/cinematic/lantern_halo_3d.gdshader")
const WILLOW = preload("res://art/environment/riverbank_rebuild/willow_ground_view.png")
const WILLOW_NORMAL = preload("res://art/environment/riverbank_rebuild/willow_normal.png")
const FACADE = preload("res://art/environment/riverbank_rebuild/workshop_elevation.png")
const FACADE_NORMAL = preload("res://art/environment/riverbank_rebuild/workshop_normal.png")
const REEDS = preload("res://art/environment/riverbank_rebuild/near_reeds.png")
const RIDGE = preload("res://art/environment/ancient_riverbank/ridge_v01.png")
const FOREST = preload("res://art/environment/ancient_riverbank/woodland_v01.png")
const SHORE = preload("res://art/environment/ancient_riverbank/distant_shore_v01.png")
const LANTERN = preload("res://art/environment/ancient_riverbank/lantern_post_v01.png")
const SIDE_HOUSE = preload("res://art/environment/ancient_riverbank/carpenter_house_v01.png")
const SIDE_HOUSE_NORMAL = preload("res://art/environment/ancient_riverbank/carpenter_house_normal_v01.png")
const BOAT = preload("res://art/environment/riverbank_rebuild/moored_boat.png")
const WALL = preload("res://art/environment/riverbank_rebuild/courtyard_wall.png")
const NEIGHBOR = preload("res://art/environment/riverbank_rebuild/street/neighbor_wall.png")
const JARS = preload("res://art/environment/riverbank_rebuild/street/jars.png")
const CRATES = preload("res://art/environment/riverbank_rebuild/street/crates.png")
const BENCH = preload("res://art/environment/riverbank_rebuild/street/bench.png")
const ROPE = preload("res://art/environment/riverbank_rebuild/street/rope.png")
const SACKS = preload("res://art/environment/riverbank_rebuild/street/sacks.png")
const CROCKS = preload("res://art/environment/riverbank_rebuild/street/crocks.png")
const NEAR_LAYER := 2

var materials: Array[ShaderMaterial] = []
var distance_materials: Array[ShaderMaterial] = []
var halo_materials: Array[ShaderMaterial] = []

func bind_landmarks(_map: Node2D, _origin: float, _units: float) -> void:
	pass

func configure() -> void:
	distance_card("MountainRidge", RIDGE, Vector3(-5.5, 7.1, -52.0), Vector2(99.0, 10.5), 0.24, Color("#74848f"))
	distance_card("OppositeWoods", FOREST, Vector3(-1.2, 2.70, -30.0), Vector2(65.0, 7.4), 0.12, Color("#627b7b"))
	distance_card("OppositeSettlement", SHORE, Vector3(-1.0, 0.30, -17.0), Vector2(49.0, 4.24), 0.10, Color("#5d7c87"), true)

	build_neighbors()
	card("Willow", WILLOW, WILLOW_NORMAL, Vector3(-6.15, 2.78, 0.18), Vector2(3.72, 5.60),
		Rect2(), Color("#c5cbb1"), 0.56)

	# The building is one flat illustration, including its doorway and window shapes.
	var facade := card("WorkshopFacade", FACADE, FACADE_NORMAL, Vector3(4.60, 3.09, -1.75), Vector2(7.4, 6.16),
		Rect2(), Color("#e2d6c5"), 0.41)
	var material := facade.material_override as ShaderMaterial
	material.set_shader_parameter("painted_door", Vector4(0.395, 0.456, 0.598, 0.949))
	material.set_shader_parameter("lit_window", Vector4(0.676, 0.459, 0.827, 0.740))
	material.set_shader_parameter("roughness", 0.81)

	build_street_props()
	for x in [-7.44, -2.55, 7.78]:
		var plants := card("BankReeds", REEDS, null, Vector3(x, 0.14, 3.45), Vector2(1.18, 0.62),
			Rect2(), Color("#a8b4a3"), 0.0)
		plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skiff := card("TiedSkiff", BOAT, null, Vector3(3.05, -0.22, 4.85), Vector2(2.24, 0.36),
		Rect2(), Color("#a3a89a"), 0.0)
	skiff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var near_trunk := card("NearWillow", WILLOW, WILLOW_NORMAL, Vector3(5.97, 2.35, 5.65), Vector2(3.9, 6.0),
		Rect2(), Color("#697a75"), 0.38)
	near_trunk.layers = NEAR_LAYER
	near_trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		var x: float = side * 3.94
		var front := card("NearReeds", REEDS, null, Vector3(x, -0.46, 7.85 + side * 0.30), Vector2(2.78, 1.39),
			Rect2(), Color("#65797a"), 0.0)
		front.layers = NEAR_LAYER
		front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_neighbors() -> void:
	card("NeighborStorefront", NEIGHBOR, null, Vector3(-4.36, 1.395, -3.18), Vector2(8.08, 2.79),
		Rect2(), Color("#959e9b"), 0.0)
	card("NeighborUpperWall", NEIGHBOR, null, Vector3(-4.36, 4.80, -3.19), Vector2(8.08, 4.05),
		Rect2(271, 0, 260, 191), Color("#84908c"), 0.0)
	card("NeighborTimberRail", NEIGHBOR, null, Vector3(-4.36, 2.77, -3.16), Vector2(8.11, 0.19),
		Rect2(45, 38, 163, 6), Color("#a89a82"), 0.0)
	card("LoftShutters", NEIGHBOR, null, Vector3(-2.51, 4.37, -3.16), Vector2(1.26, 1.32),
		Rect2(604, 72, 119, 109), Color("#929c90"), 0.0)
	card("LoftVent", NEIGHBOR, null, Vector3(-5.27, 4.58, -3.16), Vector2(0.56, 0.88),
		Rect2(611, 73, 52, 98), Color("#74837a"), 0.0)
	var return_wall := card("AlleySideWall", NEIGHBOR, null, Vector3(-0.34, 1.29, -4.46), Vector2(2.62, 2.58),
		Rect2(302, 130, 270, 146), Color("#72837c"), 0.0)
	return_wall.rotation_degrees.y = 90.0
	card("BackAlleyWall", WALL, null, Vector3(0.15, 0.82, -6.09), Vector2(6.7, 1.65),
		Rect2(), Color("#aeb1a4"), 0.0)
	card("EastNeighbor", SIDE_HOUSE, SIDE_HOUSE_NORMAL, Vector3(10.58, 2.88, -2.74), Vector2(6.3, 5.77),
		Rect2(25, 87, 548, 223), Color("#a1afa9"), 0.33)

func build_street_props() -> void:
	for prop: Dictionary in [
		{"name": "SealedJars", "art": JARS, "at": Vector3(-2.54, 0, -1.48), "height": 0.89},
		{"name": "DeliveryCrates", "art": CRATES, "at": Vector3(-3.71, 0, -0.43), "height": 0.73},
		{"name": "JoineryBench", "art": BENCH, "at": Vector3(2.41, 0, -1.02), "height": 0.90},
		{"name": "QuayRope", "art": ROPE, "at": Vector3(2.1, 0, 3.80), "height": 0.53},
		{"name": "SacksAtWall", "art": SACKS, "at": Vector3(7.02, 0, -0.81), "height": 0.66},
		{"name": "StoredCrocks", "art": CROCKS, "at": Vector3(-6.44, 0, -0.68), "height": 0.78},
	]:
		var texture: Texture2D = prop.art
		var height: float = prop.height
		var at: Vector3 = prop.at + Vector3.UP * height * 0.50
		var width := height * texture.get_width() / float(texture.get_height())
		card(prop.name, texture, null, at, Vector2(width, height), Rect2(), Color("#d7d0bb"), 0.0)

func lantern(label: String, at: Vector3, height: float) -> MeshInstance3D:
	var box := card(label, LANTERN, null, at, Vector2(height * 42.0 / 61.0, height),
		Rect2(0, 0, 42, 61), Color("#caa27d"), 0.0)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(box.material_override as ShaderMaterial).set_shader_parameter("lamp_core", 0.72)
	attach_lantern_halo(box, height * 3.8, 0.36)
	return box

func attach_lantern_halo(parent_lamp: MeshInstance3D, diameter: float, strength: float) -> ShaderMaterial:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(diameter, diameter)
	var mat := ShaderMaterial.new()
	mat.shader = HALO_3D
	mat.set_shader_parameter("intensity", strength)
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	halo.mesh = mesh
	halo.position = Vector3(0.0, 0.0, 0.06)
	halo.material_override = mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_lamp.add_child(halo)
	halo_materials.append(mat)
	return mat

func card(label: String, texture: Texture2D, normal: Texture2D, at: Vector3, size: Vector2, region: Rect2,
		tint: Color, relief: float) -> MeshInstance3D:
	var surface := ShaderMaterial.new()
	surface.shader = SURFACE
	var source_size := texture.get_size()
	var area := region if region.has_area() else Rect2(Vector2.ZERO, source_size)
	surface.set_shader_parameter("painting", texture)
	surface.set_shader_parameter("relief_map", normal)
	surface.set_shader_parameter("uv_rect", Vector4(area.position.x / source_size.x, area.position.y / source_size.y,
		area.size.x / source_size.x, area.size.y / source_size.y))
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("normal_strength", relief)
	materials.append(surface)
	return quad(label, at, size, surface)

func distance_card(label: String, texture: Texture2D, at: Vector3, size: Vector2, haze: float, tint: Color,
		joins_water := false) -> void:
	var surface := ShaderMaterial.new()
	surface.shader = DISTANCE
	surface.set_shader_parameter("artwork", texture)
	surface.set_shader_parameter("distance_haze", haze)
	surface.set_shader_parameter("air", tint)
	surface.set_shader_parameter("joins_water", float(joins_water))
	distance_materials.append(surface)
	var scenery := quad(label, at, size, surface)
	scenery.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func quad(label: String, at: Vector3, size: Vector2, surface: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var facing := MeshInstance3D.new()
	facing.name = label
	facing.mesh = mesh
	facing.position = at
	facing.material_override = surface
	add_child(facing, true)
	return facing

func add_building_shell(parent_card: MeshInstance3D, texture: Texture2D, depth: float, side_tint: Color,
		_eave_overhang := 0.0, top_y_ratio := 0.96, door_uv := Vector4(-1.0, -1.0, -1.0, -1.0), wall_h_ratio := 0.96) -> void:
	# Assembles a watertight, closed 3D architectural box (Left/Right return walls, BackWall, TopCap)
	# fitted tightly to the ACTUAL opaque pixel bounds of the facade so transparent PNG margins never cause gaps.
	var size: Vector2 = (parent_card.mesh as QuadMesh).size
	var w := size.x
	var h := size.y
	var parent_mat := parent_card.material_override as ShaderMaterial
	var uv_rect: Vector4 = parent_mat.get_shader_parameter("uv_rect") if parent_mat != null else Vector4(0.0, 0.0, 1.0, 1.0)
	var bounds := measure_opaque_wall_bounds(texture, uv_rect)
	var left_x := (bounds.x - 0.5) * w
	var right_x := (bounds.z - 0.5) * w
	var box_w := maxf(right_x - left_x, 0.2)
	var mid_x := (left_x + right_x) * 0.5
	var bottom_y := -h * 0.5
	var box_h := h * minf(wall_h_ratio, top_y_ratio)
	var mid_y := bottom_y + box_h * 0.5
	var top_y := bottom_y + box_h

	var side_mat := ShaderMaterial.new()
	side_mat.shader = SURFACE
	side_mat.set_shader_parameter("painting", texture)
	side_mat.set_shader_parameter("uv_rect", Vector4(
		uv_rect.x + bounds.x * uv_rect.z,
		uv_rect.y + 0.15 * uv_rect.w,
		maxf(0.08 * uv_rect.z, 0.02),
		0.80 * uv_rect.w
	))
	side_mat.set_shader_parameter("tint", side_tint)
	side_mat.set_shader_parameter("auto_bump", 0.45)
	side_mat.set_shader_parameter("roughness", 0.90)
	materials.append(side_mat)

	# Left & Right closed side walls flush with the actual opaque facade edges.
	for side in [-1.0, 1.0]:
		var wall_mesh := QuadMesh.new()
		wall_mesh.size = Vector2(depth, box_h)
		var wall := MeshInstance3D.new()
		wall.name = "RightReturn" if side > 0.0 else "LeftReturn"
		wall.mesh = wall_mesh
		wall.material_override = side_mat
		wall.position = Vector3((right_x - 0.015) if side > 0.0 else (left_x + 0.015), mid_y, -depth * 0.5)
		wall.rotation_degrees.y = 90.0 * side
		parent_card.add_child(wall, true)

	# Back wall closing the rear of the box so sky/light never leaks through.
	var back_mesh := QuadMesh.new()
	back_mesh.size = Vector2(box_w, box_h)
	var back := MeshInstance3D.new()
	back.name = "BackClosure"
	back.mesh = back_mesh
	back.material_override = side_mat
	back.position = Vector3(mid_x, mid_y, -depth)
	back.rotation_degrees.y = 180.0
	parent_card.add_child(back, true)

	# Top cap sealing the roof volume cleanly (flush behind the facade, zero front hairline).
	var cap_mat := ShaderMaterial.new()
	cap_mat.shader = SURFACE
	cap_mat.set_shader_parameter("painting", texture)
	cap_mat.set_shader_parameter("uv_rect", Vector4(
		uv_rect.x + bounds.x * uv_rect.z,
		uv_rect.y + 0.05 * uv_rect.w,
		maxf((bounds.z - bounds.x) * uv_rect.z, 0.05),
		0.14 * uv_rect.w
	))
	cap_mat.set_shader_parameter("tint", side_tint.darkened(0.25))
	cap_mat.set_shader_parameter("roughness", 0.92)
	materials.append(cap_mat)
	var cap_mesh := QuadMesh.new()
	cap_mesh.size = Vector2(box_w, depth)
	var cap := MeshInstance3D.new()
	cap.name = "TopClosure"
	cap.mesh = cap_mesh
	cap.material_override = cap_mat
	cap.position = Vector3(mid_x, top_y, -depth * 0.5)
	cap.rotation_degrees.x = -90.0
	parent_card.add_child(cap, true)

	# Recessed doorway jambs extending INWARD behind z = 0 so they never protrude out of the facade.
	if door_uv.x >= 0.0:
		var jamb_depth := 0.55
		var door_h := (door_uv.w - door_uv.y) * h
		var door_mid_y := (0.5 - (door_uv.y + door_uv.w) * 0.5) * h
		var jamb_mat := ShaderMaterial.new()
		jamb_mat.shader = SURFACE
		jamb_mat.set_shader_parameter("painting", texture)
		jamb_mat.set_shader_parameter("uv_rect", Vector4(0.32, 0.45, 0.08, 0.48))
		jamb_mat.set_shader_parameter("tint", side_tint.darkened(0.35))
		jamb_mat.set_shader_parameter("auto_bump", 0.40)
		jamb_mat.set_shader_parameter("roughness", 0.88)
		materials.append(jamb_mat)
		for idx in [0, 1]:
			var u_edge := door_uv.x if idx == 0 else door_uv.z
			var x_pos := (u_edge - 0.5) * w
			var jamb_mesh := QuadMesh.new()
			jamb_mesh.size = Vector2(jamb_depth, door_h)
			var jamb := MeshInstance3D.new()
			jamb.name = "DoorJambLeft" if idx == 0 else "DoorJambRight"
			jamb.mesh = jamb_mesh
			jamb.material_override = jamb_mat
			jamb.position = Vector3(x_pos, door_mid_y, -jamb_depth * 0.5)
			jamb.rotation_degrees.y = 90.0 if idx == 0 else -90.0
			parent_card.add_child(jamb, true)

func measure_opaque_wall_bounds(texture: Texture2D, uv_rect: Vector4) -> Vector4:
	# Scans the lower-mid solid wall band (45%..92% height) to find exact normalized [left_u, top_v, right_u, bottom_v].
	var img := texture.get_image()
	if img == null or (img.is_compressed() and img.decompress() != OK):
		return Vector4(0.0, 0.0, 1.0, 1.0)
	var iw := img.get_width()
	var ih := img.get_height()
	var rx0 := clampi(int(round(uv_rect.x * iw)), 0, iw - 1)
	var rx1 := clampi(int(round((uv_rect.x + uv_rect.z) * iw)) - 1, rx0, iw - 1)
	var ry0 := clampi(int(round((uv_rect.y + uv_rect.w * 0.45) * ih)), 0, ih - 1)
	var ry1 := clampi(int(round((uv_rect.y + uv_rect.w * 0.92) * ih)) - 1, ry0, ih - 1)
	var min_x := rx1
	var max_x := rx0
	for y in range(ry0, ry1 + 1):
		for x in range(rx0, rx1 + 1):
			if img.get_pixel(x, y).a > 0.5:
				if x < min_x:
					min_x = x
				if x > max_x:
					max_x = x
	if max_x <= min_x:
		return Vector4(0.0, 0.0, 1.0, 1.0)
	var span_x := maxf(float(rx1 - rx0), 1.0)
	return Vector4(float(min_x - rx0) / span_x, 0.0, float(max_x - rx0) / span_x, 1.0)

func set_gray(gray: bool) -> void:
	for material in materials:
		material.set_shader_parameter("gray", float(gray))

func set_weather(amount: float) -> void:
	for material in distance_materials:
		material.set_shader_parameter("weather", amount)

func set_visual_time(t: float) -> void:
	for material in materials:
		material.set_shader_parameter("visual_time", t)
