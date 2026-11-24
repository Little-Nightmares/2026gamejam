extends Node3D

const Geometry = preload("res://scripts/cinematic/study_geometry.gd")
const PaintedStage = preload("res://scripts/cinematic/painted_stage.gd")
const OpeningStreet = preload("res://scripts/cinematic/opening_street.gd")
const WorkshopInterior = preload("res://scripts/cinematic/workshop_interior.gd")
const StreetLife = preload("res://scripts/cinematic/street_life.gd")
const PropsAtlas = preload("res://scripts/cinematic/street_props_atlas.gd")
const PLAYER = preload("res://scenes/player/player.tscn")
const MAIN := "res://scenes/main/main.tscn"
const FIELD = preload("res://art/environment/riverbank_rebuild/air_density.png")
const DISTANT = preload("res://shaders/cinematic/distant_bank.gdshader")
const WATER = preload("res://shaders/cinematic/river.gdshader")
const MIST = preload("res://shaders/cinematic/mist.gdshader")
const FILM_GRADE = preload("res://shaders/cinematic/film_grade.gdshader")
const ACTOR_NORMAL = preload("res://shaders/cinematic/actor_normal.gdshader")
const WORLD_SIZE := Vector2i(960, 480)
const WATER_HEIGHT := -0.39
# --- Telephoto Cinema Camera & Physical DOF ---
const EYE_HEIGHT := 1.88
const CAMERA_Z := 27.5
const BASE_FOV := 20.5
const GAZE_FOV := 22.2
const DOF_NEAR_DIST := 17.5
const DOF_NEAR_TRANSITION := 6.5
const DOF_FAR_DIST := 48.0
const DOF_FAR_TRANSITION := 28.0
const DOF_AMOUNT := 0.14
# --- Global Night Lighting & Tonemap Baseline ---
const AMBIENT_EXTERIOR := 0.34
const AMBIENT_INDOOR := 0.32
const TONEMAP_EXPOSURE := 1.24
const MOON_ENERGY := 0.74
const FOCUS := 0.4
const ORIGIN := 544.0
const FLOOR_Y := 364.0
const UNITS := 40.0
const MODES := ["01_direct", "02_indirect", "03_material", "04_final"]

var viewport: SubViewport
var camera: Camera3D
var mirror: SubViewport
var mirror_camera: Camera3D
var mirror_environment: Environment
var environment: Environment
var sky: Sky
var world: Node3D
var geometry: Geometry
var painted_stage: PaintedStage
var sun: DirectionalLight3D
var window_light: SpotLight3D
var moon_opening: SpotLight3D
var door_light: OmniLight3D
var bounce_light: SpotLight3D
var static_bounce: Array[SpotLight3D] = []
var lantern_light: OmniLight3D
var lantern_view: MeshInstance3D
var sprite: Sprite3D
var actor_material: ShaderMaterial
var _last_actor_tex: Texture2D
var contact_shadow: MeshInstance3D
var street_life: StreetLife
var player: CharacterBody2D
var material_slots: Dictionary[MeshInstance3D, Material] = {}
var sky_cards: Array[ShaderMaterial] = []
var water: ShaderMaterial
var water_view: MeshInstance3D
var vapors: Array[ShaderMaterial] = []
var film_grade: ShaderMaterial
var display: TextureRect
var label: Label
var physics_view: SubViewport
var visual_time := 0.0
var fog_weight := 1.0
var fog_on := true
var idle_time := 0.0
var gaze_weight := 0.0
var mode := 3
var frozen := false
var camera_x := FOCUS
var return_callback: Callable
var external_player: CharacterBody2D
var embedded := false
var mapping_origin := ORIGIN
var room_stage: PaintedStage
var room_light: SpotLight3D
var room_floor: MeshInstance3D
var exterior_nodes: Array[Node3D] = []
var location_instance_id := 0
var indoor := false
var route_end := 49.4


func _ready() -> void:
	setup_renderer()
	build_scene()
	painted_stage = OpeningStreet.new() if embedded else PaintedStage.new()
	painted_stage.name = "ArtworkSurfaces"
	world.add_child(painted_stage)
	painted_stage.configure()
	painted_stage.lantern("ThresholdLantern", Vector3(3.66, 2.47, -1.43), 0.43)
	var neighbor_lamp := painted_stage.lantern("NeighborLantern", Vector3(-3.07, 2.34, -2.93), 0.31)
	(neighbor_lamp.material_override as ShaderMaterial).set_shader_parameter("lamp_core", 0.26)
	var alley_lamp := painted_stage.lantern("AlleyLantern", Vector3(0.06, 1.76, -5.94), 0.24)
	(alley_lamp.material_override as ShaderMaterial).set_shader_parameter("lamp_core", 0.22)
	if embedded:
		build_route_lights()
		street_life = StreetLife.new()
		street_life.name = "StreetLife"
		world.add_child(street_life)
		street_life.build(true)
		for child in world.get_children():
			if child is Node3D and child not in [camera,geometry,lantern_light,bounce_light]:
				exterior_nodes.append(child)
		room_stage = WorkshopInterior.new()
		room_stage.name = "WorkshopInterior"
		world.add_child(room_stage)
		room_stage.configure()
		room_stage.hide()
		room_light = spot("RoomPractical",Vector3(4.8,2.58,-0.8),Vector3(3.9,0,0),Color("#ffcb91"),1.8,7,65)
		room_light.hide()
		var floor_mesh := PlaneMesh.new()
		floor_mesh.size = Vector2(80,32)
		room_floor = mount_mesh("RoomFloor",floor_mesh,geometry.authored_surfaces[0].material_override,Vector3.ZERO)
		room_floor.hide()
		player = external_player
		mapping_origin = 104.0
		camera_x = 2.8
		build_actor_view()
	else:
		build_player()
	setup_display()
	set_mode(3)
	if embedded:
		label.hide()

func setup_renderer() -> void:
	viewport = SubViewport.new()
	viewport.name = "CinematicViewport"
	viewport.size = WORLD_SIZE
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.positional_shadow_atlas_size = 2048
	add_child(viewport)
	world = Node3D.new()
	world.name = "LightingWorld"
	# All moving 3D views consume a pose already interpolated by the 2D controller.
	world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	viewport.add_child(world)
	camera = Camera3D.new()
	camera.position = Vector3(FOCUS, EYE_HEIGHT, CAMERA_Z)
	camera.fov = BASE_FOV
	camera.near = 0.08
	camera.far = 155.0
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_near_enabled = true
	lens.dof_blur_near_distance = DOF_NEAR_DIST
	lens.dof_blur_near_transition = DOF_NEAR_TRANSITION
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = DOF_FAR_DIST
	lens.dof_blur_far_transition = DOF_FAR_TRANSITION
	lens.dof_blur_amount = DOF_AMOUNT
	camera.attributes = lens
	world.add_child(camera)

	mirror = SubViewport.new()
	mirror.name = "ReflectionViewport"
	mirror.size = WORLD_SIZE
	mirror.world_3d = viewport.find_world_3d()
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mirror)
	mirror_camera = Camera3D.new()
	mirror_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mirror_camera.cull_mask = Geometry.AUTHORED_LAYER
	mirror_camera.fov = camera.fov
	mirror_camera.near = camera.near
	mirror_camera.far = camera.far
	mirror.add_child(mirror_camera)

func build_scene() -> void:
	geometry = Geometry.new()
	geometry.name = "Ground"
	world.add_child(geometry)
	geometry.build(embedded)
	if geometry.paving_material:
		geometry.paving_material.set_shader_parameter("mirror_frame", mirror.get_texture())
	for item in geometry.authored_surfaces:
		material_slots[item] = item.material_override

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = AMBIENT_EXTERIOR
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = TONEMAP_EXPOSURE
	environment.tonemap_white = 2.8
	environment.ssao_enabled = true
	environment.ssao_radius = 0.45
	environment.ssao_intensity = 1.35
	environment.ssao_power = 1.6
	environment.ssao_detail = 0.4
	environment.volumetric_fog_density = 0.0
	environment.volumetric_fog_length = 44.0
	environment.volumetric_fog_sky_affect = 0.0
	environment.volumetric_fog_ambient_inject = 0.14
	environment.volumetric_fog_anisotropy = 0.72
	environment.volumetric_fog_detail_spread = 1.4
	environment.volumetric_fog_temporal_reprojection_enabled = true
	environment.volumetric_fog_temporal_reprojection_amount = 0.85
	environment.glow_bloom = 0.14
	environment.glow_intensity = 0.46
	environment.glow_hdr_threshold = 0.92
	environment.glow_hdr_scale = 1.8
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.set_glow_level(0, 0.0)
	environment.set_glow_level(1, 0.65)
	environment.set_glow_level(2, 0.90)
	environment.set_glow_level(3, 0.70)
	environment.set_glow_level(4, 0.40)
	environment.set_glow_level(5, 0.18)
	var dome := ProceduralSkyMaterial.new()
	dome.sky_top_color = Color("#2c3f52")
	dome.sky_horizon_color = Color("#4c6678")
	dome.ground_bottom_color = Color("#182228")
	dome.ground_horizon_color = Color("#2a3d47")
	dome.sky_curve = 0.24
	dome.ground_curve = 0.16
	sky = Sky.new()
	sky.sky_material = dome
	environment.sky = sky
	camera.environment = environment
	mirror_environment = environment.duplicate()
	mirror_environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	mirror_environment.tonemap_exposure = 1.0
	mirror_environment.ssao_enabled = false
	mirror_camera.environment = mirror_environment

	sun = DirectionalLight3D.new()
	sun.name = "MoonKey"
	sun.light_color = Color("#a8cce0")
	sun.light_energy = MOON_ENERGY
	sun.light_angular_distance = 1.25
	sun.directional_shadow_max_distance = 32.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.shadow_enabled = true
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 0.40
	sun.rotation_degrees = Vector3(-39.0, -36.0, 0.0)
	world.add_child(sun)

	window_light = spot("WindowPractical", Vector3(6.59, 2.33, -1.43), Vector3(5.92, -0.05, 1.38),
		Color("#ffd092"), 2.75, 5.8, 42.0)
	window_light.light_bake_mode = Light3D.BAKE_DYNAMIC
	window_light.light_volumetric_fog_energy = 1.85
	moon_opening = spot("CloudOpening", Vector3(-0.69, 7.2, -5.27), Vector3(1.16, -0.04, 1.29),
		Color("#b4d5e4"), 2.35, 13.5, 11.5)
	moon_opening.light_bake_mode = Light3D.BAKE_DISABLED
	moon_opening.light_size = 0.18
	moon_opening.light_volumetric_fog_energy = 5.4
	door_light = omni("ThresholdPractical", Vector3(3.66, 2.43, -1.18), Color("#ffbc7d"), 1.75, 5.2, true)
	door_light.light_bake_mode = Light3D.BAKE_DYNAMIC
	door_light.light_volumetric_fog_energy = 1.95
	var market_light := spot("NeighborPractical", Vector3(-3.07, 2.32, -2.59), Vector3(-2.07, 0, -0.64),
		Color("#ebb47a"), 1.55, 4.4, 46.0)
	market_light.light_volumetric_fog_energy = 1.45
	var alley_light := spot("AlleyPractical", Vector3(0.06, 1.73, -5.75), Vector3(0.51, 0, -4.33),
		Color("#e2b884"), 0.95, 3.8, 48.0)
	alley_light.light_volumetric_fog_energy = 1.65
	lantern_light = omni("PlayerLantern", Vector3(0.0, 1.0, 0.5), Color("#ffae54"), 1.72, 4.1, true)
	lantern_light.light_bake_mode = Light3D.BAKE_DISABLED
	lantern_light.light_size = 0.14
	lantern_light.light_volumetric_fog_energy = 2.15
	bounce_light = spot("LocalLanternBounce", Vector3(0, 0.71, 0), Vector3(0, 2, -2),
		Color("#d7aa78"), 0.0, 1.6, 57.0)
	bounce_light.light_bake_mode = Light3D.BAKE_DISABLED
	bounce_light.light_volumetric_fog_energy = 0.0
	# The small spots suggest light returning from the threshold and wet stones.
	add_bounce("ThresholdReturn", Vector3(4.28, 0.28, -1.04), Vector3(3.99, 1.32, -2.50), Color("#dab286"), 0.58, 2.6)
	add_bounce("StoneReturn", Vector3(5.36, 0.25, -0.74), Vector3(6.05, 0.82, -1.90), Color("#d5b095"), 0.33, 2.02)

	mount_sky("NightSky", Vector3(0, 11.3, -76.0), Vector2(124, 62), -1)
	mount_sky("HighCloud", Vector3(0, 12.1, -70.0), Vector2(121, 42), 0)
	mount_sky("MiddleCloud", Vector3(0, 9.3, -62.0), Vector2(110, 37), 1)
	mount_sky("LowCloud", Vector3(0, 7.2, -54.0), Vector2(98, 29), 2)
	if embedded:
		for title in ["NightSky","HighCloud","MiddleCloud","LowCloud"]:
			var backdrop := world.get_node(title) as MeshInstance3D
			backdrop.mesh.size.x += 140
			backdrop.position.x = 20

	var river_mesh := PlaneMesh.new()
	river_mesh.size = Vector2(160 if embedded else 85, 31.0)
	water = ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter("mirror_frame", mirror.get_texture())
	water_view = mount_mesh("River", river_mesh, water, Vector3(0, WATER_HEIGHT, Geometry.QUAY_EDGE + 15.5))
	if embedded:
		water_view.position.x = 20
	water_view.layers = Geometry.WATER_LAYER
	water_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var channel := PlaneMesh.new()
	channel.size = Vector2(180.0 if embedded else 94.0, 45.0)
	var channel_material := StandardMaterial3D.new()
	channel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	channel_material.albedo_color = Color("#273e49")
	mount_mesh("DistantRiver", channel, channel_material, Vector3(0, WATER_HEIGHT - 0.03, -26.45))

	add_fog(Vector3(0, 1.4, -7.2), Vector3(32, 3.8, 7.5), Color("#5c7b8c"), 0.068)
	add_fog(Vector3(0.0, 0.72, 0.9), Vector3(22, 1.85, 4.6), Color("#738f96"), 0.082)
	add_fog(Vector3(0.51, 2.65, -1.47), Vector3(6.2, 6.6, 6.4), Color("#7e98a8"), 0.095)
	if embedded:
		add_fog(Vector3(28, 1.4, -7.2), Vector3(48, 3.8, 7.5), Color("#5c7b8c"), 0.068)
		add_fog(Vector3(28, 0.72, 0.9), Vector3(52, 1.85, 4.6), Color("#738f96"), 0.088)
		add_fog(Vector3(11.4, 1.85, -5.2), Vector3(4.2, 4.4, 5.4), Color("#708b9a"), 0.125)
		add_fog(Vector3(35.0, 1.85, -5.4), Vector3(4.4, 4.4, 5.6), Color("#708b9a"), 0.125)
		add_fog(Vector3(12.2, 2.5, -1.3), Vector3(7.0, 6.0, 6.0), Color("#7e98a8"), 0.092)
		add_fog(Vector3(29.25, 2.5, -1.3), Vector3(6.8, 5.8, 5.8), Color("#7e98a8"), 0.094)

func build_route_lights() -> void:
	# Primary shadowed practical street lamps along the main route.
	for lamp in [
		["Workshop", Vector3(16.9, 2.5, -1.35), 2.25],
		["MiddleShops", Vector3(22.3, 2.2, -1.7), 1.85],
		["Watergate", Vector3(28.0, 2.7, -1.1), 2.15],
		["EastTeahouse", Vector3(38.6, 2.45, -1.35), 2.15],
		["EastPassage", Vector3(43.0, 2.2, -1.2), 2.10],
	]:
		painted_stage.lantern(lamp[0] + "Lantern", lamp[1], 0.37)
		var light := spot(lamp[0] + "Practical", lamp[1] + Vector3(0, 0, 0.15),
			lamp[1] + Vector3(0.25, -2.5, 2.3), Color("#ffca88"), lamp[2], 6.8, 56)
		light.light_volumetric_fog_energy = 1.95
		add_bounce(lamp[0] + "Return", lamp[1] + Vector3(0.3, -2.25, 1.1),
			lamp[1] + Vector3(0, -1.0, -0.7), Color("#d7ae86"), 0.42, 3.0)

	# Secondary unshadowed practical lights filling dark gaps, upper windows, and recessed foggy alleys.
	for accent in [
		["WillowPier", Vector3(9.8, 2.05, 2.55), Color("#ffc178"), 1.65, 6.4, 0.32, 1.75],
		["WestAlleyDeep", Vector3(11.4, 2.15, -5.6), Color("#ffaa58"), 1.95, 7.2, 0.28, 2.60],
		["WorkshopWest", Vector3(13.4, 2.45, -1.35), Color("#ffca8a"), 1.75, 5.8, 0.34, 1.55],
		["MidUpperWindow", Vector3(20.6, 3.55, -1.65), Color("#ffd296"), 1.45, 5.6, 0.0, 1.35],
		["GateWestShop", Vector3(25.8, 2.38, -1.45), Color("#ffc682"), 1.70, 5.8, 0.33, 1.50],
		["EastAlleyDeep", Vector3(35.0, 2.15, -5.8), Color("#ffaa58"), 2.10, 7.6, 0.28, 2.75],
		["EastShopMid", Vector3(33.2, 2.40, -1.35), Color("#ffc684"), 1.65, 6.0, 0.34, 1.55],
		["FarEastShop", Vector3(48.2, 2.35, -1.55), Color("#ffc480"), 1.85, 6.6, 0.35, 1.65],
	]:
		if accent[5] > 0.0:
			var lview := painted_stage.lantern(accent[0] + "Lantern", accent[1], accent[5])
			(lview.material_override as ShaderMaterial).set_shader_parameter("lamp_core", 0.54)
		var o := omni(accent[0] + "Practical", accent[1] + Vector3(0, 0, 0.22), accent[2], accent[3], accent[4], false)
		o.light_bake_mode = Light3D.BAKE_DISABLED
		o.light_volumetric_fog_energy = accent[6]

	# Warm bow oil lamps on moored boats (creates rich broken-gold reflections across the river!).
	for bx in [6.1, 20.7, 35.9]:
		var bpos := Vector3(bx, 0.06, 4.92)
		var blamp := painted_stage.lantern("BoatLamp", bpos, 0.22)
		(blamp.material_override as ShaderMaterial).set_shader_parameter("lamp_core", 0.62)
		var bo := omni("BoatLight", bpos + Vector3(0, 0.08, 0.12), Color("#ffae52"), 1.05, 4.2, false)
		bo.light_bake_mode = Light3D.BAKE_DISABLED
		bo.light_volumetric_fog_energy = 1.15

	# Subtle cool river-reflected moonlight skimming upward onto eaves and dark facades.
	for rx in [4.0, 21.0, 37.5]:
		var river_fill := spot("RiverCoolBounce", Vector3(rx, 0.45, 5.4), Vector3(rx, 2.4, -2.0),
			Color("#7eaec9"), 0.84, 15.0, 74.0)
		river_fill.shadow_enabled = false
		river_fill.light_specular = 0.15
		river_fill.light_volumetric_fog_energy = 0.0
		static_bounce.append(river_fill)

	var mid_moon := spot("MidCloudOpening", Vector3(10.8, 7.2, -5.0), Vector3(12.4, 0, 1.2), Color("#b4d5e4"), 2.1, 13.5, 13.5)
	mid_moon.light_volumetric_fog_energy = 5.0
	var gate_moon := spot("GateCloudOpening", Vector3(30, 7, -5), Vector3(28.5, 0, 1), Color("#b4d5e4"), 2.15, 13.5, 14.5)
	gate_moon.light_volumetric_fog_energy = 5.2

func set_location(map: Node2D) -> void:
	if map.get_instance_id() == location_instance_id:
		return
	location_instance_id = map.get_instance_id()
	indoor = map.map_id == "workshop"
	for node in exterior_nodes:
		node.visible = not indoor
	room_stage.visible = indoor
	room_light.visible = indoor
	room_floor.visible = indoor
	geometry.visible = not indoor
	if indoor:
		room_stage.bind_landmarks(map,mapping_origin,UNITS)
	else:
		painted_stage.bind_landmarks(map,mapping_origin,UNITS)
	route_end = (map.width-mapping_origin)/UNITS
	camera_x = desired_camera_x(player.position.x)
	environment.ambient_light_energy = AMBIENT_INDOOR if indoor else AMBIENT_EXTERIOR
	environment.background_mode = Environment.BG_COLOR if indoor else Environment.BG_SKY
	environment.background_color = Color("#151c21")
	environment.volumetric_fog_enabled = not indoor
	mirror_environment.ambient_light_energy = environment.ambient_light_energy
	# These maps contain physics and interaction anchors only. The shared
	# player still ticks normally; artwork lives exclusively in this world.
	map.hide()
	player.use_riverbank_visuals(true)
	sync_views()

func desired_camera_x(player_x: float) -> float:
	return clampf((player_x-mapping_origin)/UNITS+2.8,2.8,maxf(2.8,route_end-3.5))

func mount_sky(title: String, at: Vector3, extent: Vector2, sheet: int) -> void:
	var mesh := QuadMesh.new()
	mesh.size = extent
	var material := ShaderMaterial.new()
	material.shader = DISTANT
	material.set_shader_parameter("sheet", sheet)
	mount_mesh(title, mesh, material, at)
	sky_cards.append(material)

func mount_mesh(title: String, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.position = at
	instance.mesh = mesh
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(instance)
	return instance

func add_bounce(title: String, at: Vector3, target: Vector3, tint: Color, energy: float, reach: float) -> void:
	var fill := spot(title, at, target, tint, energy, reach, 49.0)
	fill.light_bake_mode = Light3D.BAKE_DISABLED
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0
	static_bounce.append(fill)

func add_fog(at: Vector3, extent: Vector3, tint: Color, density: float) -> void:
	var volume := FogVolume.new()
	volume.position = at
	volume.size = extent
	var material := ShaderMaterial.new()
	material.shader = MIST
	material.set_shader_parameter("density_field", FIELD)
	material.set_shader_parameter("mist_color", tint)
	material.set_meta("base_density", density)
	volume.material = material
	world.add_child(volume)
	vapors.append(material)

func omni(title: String, at: Vector3, tint: Color, energy: float, reach: float, cast_shadows: bool) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = title
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.48
	light.shadow_enabled = cast_shadows
	light.shadow_bias = 0.035
	light.shadow_normal_bias = 0.33
	world.add_child(light)
	return light

func spot(title: String, at: Vector3, target: Vector3, tint: Color, energy: float, reach: float, angle: float) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.name = title
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.spot_range = reach
	light.spot_angle = angle
	light.spot_attenuation = 1.25
	light.shadow_enabled = true
	light.shadow_bias = 0.04
	light.shadow_normal_bias = 0.35
	world.add_child(light)
	light.look_at(target)
	return light

func build_player() -> void:
	for entry in {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "sprint": [KEY_SHIFT]}.keys():
		if not InputMap.has_action(entry):
			InputMap.add_action(entry)
		var bindings := {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "sprint": [KEY_SHIFT]}
		for key in bindings[entry]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(entry, event):
				InputMap.action_add_event(entry, event)
	physics_view = SubViewport.new()
	physics_view.world_2d = World2D.new()
	physics_view.disable_3d = true
	physics_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(physics_view)
	collision(Vector2(ORIGIN, FLOOR_Y + 8.0), Vector2(699, 16))
	for offset in [-342.0, 350.0]:
		collision(Vector2(ORIGIN + offset, FLOOR_Y - 80), Vector2(12, 160))
	player = PLAYER.instantiate()
	physics_view.add_child(player)
	player.use_riverbank_visuals(true)
	player.teleport_to(Vector2(ORIGIN - 41.0, FLOOR_Y))
	player.set_lantern_available(true)
	build_actor_view()

func build_actor_view() -> void:
	sprite = Sprite3D.new()
	sprite.centered = false
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	actor_material = ShaderMaterial.new()
	actor_material.shader = ACTOR_NORMAL
	sprite.material_override = actor_material
	world.add_child(sprite)
	var shadow_mesh := QuadMesh.new()
	shadow_mesh.size = Vector2(0.86, 0.40)
	contact_shadow = MeshInstance3D.new()
	contact_shadow.name = "PlayerContactShadow"
	contact_shadow.mesh = shadow_mesh
	contact_shadow.material_override = PropsAtlas.contact_shadow_material()
	contact_shadow.rotation_degrees.x = -90.0
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(contact_shadow)
	lantern_view = painted_stage.lantern("CarriedLanternView", Vector3.ZERO, 0.43)

func collision(at: Vector2, extent: Vector2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = extent
	shape.shape = rect
	body.position = at
	body.add_child(shape)
	physics_view.add_child(body)

func setup_display() -> void:
	display = TextureRect.new()
	display.texture = viewport.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film_grade = ShaderMaterial.new()
	film_grade.shader = FILM_GRADE
	display.material = film_grade
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	layer.add_child(display)
	label = Label.new()
	label.position = Vector2(18, 12)
	label.modulate = Color("#e3edea")
	label.add_theme_color_override("font_shadow_color", Color("#16242c"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	display.add_child(label)
	fit()
	get_viewport().size_changed.connect(fit)

func fit() -> void:
	var available := get_viewport().get_visible_rect().size
	var factor := minf(available.x / WORLD_SIZE.x, available.y / WORLD_SIZE.y)
	display.size = Vector2(WORLD_SIZE) * factor
	display.position = ((available - display.size) * 0.5).round()

func set_mode(value: int) -> void:
	mode = clampi(value, 0, 3)
	for item in material_slots:
		item.material_override = material_slots[item] if mode >= 2 else geometry.gray_material
	painted_stage.set_gray(mode < 2)
	for fill in static_bounce:
		fill.visible = mode >= 1
	environment.ambient_light_energy = (AMBIENT_INDOOR if indoor else AMBIENT_EXTERIOR) if mode >= 1 else 0.08
	environment.ssao_enabled = mode >= 2
	environment.volumetric_fog_enabled = mode == 3 and not indoor
	environment.glow_enabled = mode == 3
	mirror_environment.ambient_light_energy = environment.ambient_light_energy
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode == 3 else SubViewport.UPDATE_DISABLED
	water.set_shader_parameter("sky_sheen", float(mode == 3))
	if geometry.paving_material:
		geometry.paving_material.set_shader_parameter("puddle_reflect", float(mode == 3))
	if film_grade:
		film_grade.set_shader_parameter("grade_strength", float(mode == 3))
	label.text = [
		"01  主光与结构投影",
		"02  天空填光与局部反弹",
		"03  木材、石材与干湿面",
		"04  雾、水面与辉光",
	][mode] + "   ·   分层像素布景" \
		+ "\n1–4 光照   A/D 移动   Shift 疾跑   L 提灯   F 雾   H 隐藏界面   Esc 返回"

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if not frozen:
		visual_time += delta
		fog_weight = move_toward(fog_weight, float(fog_on), delta / 1.5)
		var speed_x := absf(player.get_real_velocity().x)
		if not indoor and speed_x < 2.0:
			idle_time += delta
		else:
			idle_time = 0.0
		var gazing := not indoor and idle_time >= 1.8
		var gaze_rate := 0.80 if gazing else 2.6
		gaze_weight = lerpf(gaze_weight, 1.0 if gazing else 0.0, 1.0 - exp(-delta * gaze_rate))
		camera.fov = lerpf(BASE_FOV, GAZE_FOV, gaze_weight)
		mirror_camera.fov = camera.fov
		var desired: float = desired_camera_x(player.get_render_position().x) if embedded else FOCUS + clampf((player.get_render_position().x - ORIGIN) / UNITS * 0.29, -1.4, 1.4)
		camera_x = lerpf(camera_x, desired, 1.0 - exp(-delta * 2.3))
	sync_views()

func sync_views() -> void:
	var p: Vector2 = player.get_render_position()
	var art: AnimatedSprite2D = player.artwork
	if art.sprite_frames and art.sprite_frames.has_animation(art.animation):
		var frame_tex := art.sprite_frames.get_frame_texture(art.animation, art.frame)
		sprite.texture = frame_tex
		sprite.pixel_size = absf(art.scale.y) / UNITS
		sprite.flip_h = art.flip_h
		sprite.offset = Vector2(art.offset.x, -art.offset.y - sprite.texture.get_height())
		sprite.scale.x = absf(art.scale.x / art.scale.y)
		if actor_material:
			if frame_tex != _last_actor_tex:
				_last_actor_tex = frame_tex
				actor_material.set_shader_parameter("actor_tex", frame_tex)
			actor_material.set_shader_parameter("flip_x", float(art.flip_h))
			actor_material.set_shader_parameter("gray", float(mode < 2))
	sprite.position = map_point(p)
	if contact_shadow:
		contact_shadow.position = Vector3(sprite.position.x, 0.012, sprite.position.z + 0.04)
	if street_life:
		street_life.update_life(visual_time, not indoor and mode == 3)
	var lamp := map_point(p + Vector2(player.carried_lantern.position))
	lantern_view.visible = player.carried_lantern.visible
	lantern_light.visible = lantern_view.visible
	lantern_light.light_energy = 1.72 + 0.045 * sin(visual_time * 5.2)
	moon_opening.light_energy = 2.35 + 0.24 * sin(visual_time * 0.29)
	lantern_view.position = lamp + Vector3(0, 0, 0.05)
	lantern_light.position = lamp + Vector3(0, 0, 0.40)
	# This short, shadowed fill approximates light returning from the nearest lit path.
	var threshold := 1.0 - smoothstep(0.35, 1.35, absf(lamp.x - 4.55))
	bounce_light.position = Vector3(lamp.x, 0.18, -0.22)
	bounce_light.light_energy = 0.16 * threshold if lantern_view.visible and mode >= 1 else 0.0
	bounce_light.look_at(bounce_light.position + Vector3(0.12, 0.68, -0.50))
	camera.position.x = camera_x
	mirror_camera.position = Vector3(camera_x, 2.0 * WATER_HEIGHT - camera.position.y, camera.position.z)
	for cloud in sky_cards:
		cloud.set_shader_parameter("visual_time", visual_time)
	painted_stage.set_weather(fog_weight * float(mode == 3))
	painted_stage.set_visual_time(visual_time)
	water.set_shader_parameter("visual_time", visual_time)
	water.set_shader_parameter("memory_echo", gaze_weight if not indoor else 0.0)
	if film_grade:
		film_grade.set_shader_parameter("visual_time", visual_time)
	for material in vapors:
		material.set_shader_parameter("amount", float(material.get_meta("base_density")) * fog_weight)
		material.set_shader_parameter("visual_time", visual_time)

func map_point(p: Vector2) -> Vector3:
	return Vector3((p.x - mapping_origin) / UNITS, (FLOOR_Y - p.y) / UNITS, 0.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if embedded:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			set_mode(event.physical_keycode - KEY_1)
		KEY_L:
			player.toggle_lantern()
		KEY_F:
			fog_on = not fog_on
		KEY_H:
			label.visible = not label.visible
		KEY_ESCAPE:
			if return_callback.is_valid():
				return_callback.call()
			else:
				get_tree().change_scene_to_file(MAIN)
		_:
			return
	get_viewport().set_input_as_handled()
