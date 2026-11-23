extends Node2D

const RIVER_SHADER = preload("res://shaders/river_reflection.gdshader")
const HAZE_SHADER = preload("res://shaders/depth_haze.gdshader")
const LIT_MIST_SHADER = preload("res://shaders/lit_ground_mist.gdshader")
const CLOUD_SHADER = preload("res://shaders/pixel_clouds.gdshader")
const GODRAYS_SHADER = preload("res://shaders/moon_godrays.gdshader")
const LANTERN_GLOW_SHADER = preload("res://shaders/lantern_glow.gdshader")
const MapArtwork = preload("res://scripts/world/map_artwork.gd")
const SceneScale = preload("res://scripts/world/scene_scale.gd")
const LAMP_COLOR = Color("ffb463")
const SCENERY_MARGIN := 960
const LAMP_HEIGHT := 96

var era: String
var span: int
var floor_y: int
var sky: Color
var stone: Color
var ground: Color
var landmarks: Array[Node]
var artwork: MapArtwork
var lamps: Array[PointLight2D] = []
var lamp_glow_materials: Array[ShaderMaterial] = []
var haze_materials: Array[ShaderMaterial] = []
var godrays_material: ShaderMaterial
var river_material: ShaderMaterial
var distant_lights_layer: Node2D
var water_drops_layer: Node2D
var ultra_near_reeds: Node2D
var ambient: CanvasModulate
var riverbank: Node2D
var fog_layer: Node2D
var cloud_layers: Node2D
var fog_enabled := true
var gaze_weight := 0.0
var elapsed := 0.0

func configure(id: String, width: float, baseline: float, sky_color: Color, masonry: Color, paving: Color, targets: Array[Node], map_artwork: MapArtwork) -> void:
	era = id
	span = int(width)
	floor_y = int(baseline)
	sky = sky_color
	stone = masonry
	ground = paving
	landmarks = targets
	artwork = map_artwork if map_artwork != null else MapArtwork.new()

func _ready() -> void:
	ambient = CanvasModulate.new()
	ambient.name = "Ambient"
	add_child(ambient)
	if era == "workshop":
		make_draw_layer("Workshop", self, -1, draw_workshop, artwork.ground)
	else:
		fog_layer = Node2D.new()
		fog_layer.name = "FogLayer"
		add_child(fog_layer)
		add_parallax_layer("Sky", 0.0, -8, draw_sky, artwork.sky)
		cloud_layers = Node2D.new()
		cloud_layers.name = "CloudLayers"
		add_child(cloud_layers)
		add_cloud_bands()
		var hills := add_parallax_layer("DistantHills", 0.19, -7, draw_hills, artwork.distant_hills)
		add_haze_band("FarValleyMist", 0.26, -7, floor_y - 200, 154, Color(0.12, 0.20, 0.30, 0.34 if era == "ancient" else 0.12), Color(0.24, 0.36, 0.48, 0.34), Vector2(5.2, 2.0), 0.46, 1.1)
		var woodland := add_parallax_layer("Woodland", 0.42, -6, draw_woodland, artwork.woodland)
		add_haze_band("ForestMist", 0.50, -6, floor_y - 165, 130, Color(0.14, 0.22, 0.31, 0.24 if era == "ancient" else 0.09), Color(0.26, 0.38, 0.48, 0.24), Vector2(6.0, 2.1), 0.48, 2.4)
		var far_shore := add_parallax_layer("FarShore", 0.67, -5, draw_far_shore, artwork.far_shore)
		if era == "ancient":
			distant_lights_layer = make_draw_layer("DistantLights", far_shore, -5, draw_distant_lights)
		add_haze_band("MidChannelMist", 0.74, -5, floor_y - 120, 132, Color(0.16, 0.26, 0.35, 0.30 if era == "ancient" else 0.10), Color(0.30, 0.42, 0.52, 0.30), Vector2(6.8, 2.2), 0.45, 3.7)
		if era == "ancient":
			hills.modulate = Color(0.58, 0.68, 0.82, 1.0)
			woodland.modulate = Color(0.64, 0.74, 0.82, 1.0)
			far_shore.modulate = Color(0.66, 0.73, 0.80, 1.0)
			var near_bg_host := Node2D.new()
			near_bg_host.name = "NearBgHost"
			add_child(near_bg_host)
			add_parallax_layer("NearBgDepth", 0.86, -3, draw_near_bg_depth, null, near_bg_host)
		riverbank = make_draw_layer("Riverbank", self, -1, draw_riverbank, artwork.ground)
		if artwork.ground_details != null:
			var details := artwork.ground_details.instantiate()
			details.name = "GroundDetails"
			add_child(details)
		add_player_ground_mist()
		if era == "ancient":
			add_moon_godrays()
			water_drops_layer = make_draw_layer("WaterDrops", self, 5, draw_water_drops)
		add_river()
		add_haze_band("RiverSkimMist", 1.08, 10, SceneScale.RIVER_Y - 8, 70, Color(0.18, 0.28, 0.38, 0.20 if era == "ancient" else 0.08), Color(0.34, 0.46, 0.56, 0.20), Vector2(9.2, 2.4), 0.52, 6.4)
		if artwork.foreground != null:
			var fg_host := Node2D.new()
			fg_host.name = "ForegroundHost"
			add_child(fg_host)
			add_parallax_layer("Foreground", 1.28, 12, Callable(), artwork.foreground, fg_host)
			var ultra_fg := add_parallax_layer("ForegroundUltraNear", 1.38, 13, draw_ultra_near_reeds, null, fg_host)
			ultra_near_reeds = ultra_fg.get_node("Artwork")
		set_fog_enabled(artwork.fog_enabled_default)
	var lantern_depth := 1 if artwork.lantern_texture != null else -1
	make_draw_layer("Lanterns", self, lantern_depth, draw_lanterns)
	add_lamps()
	add_particles()
	GameState.changed.connect(update_mood)
	update_mood()

func make_draw_layer(label: String, parent: Node2D, depth: int, painter: Callable, art_scene: PackedScene = null) -> Node2D:
	var layer := Node2D.new()
	layer.name = label
	layer.z_index = depth
	if art_scene == null:
		layer.draw.connect(painter.bind(layer))
	else:
		layer.add_child(art_scene.instantiate())
	parent.add_child(layer)
	return layer

func add_parallax_layer(label: String, speed: float, depth: int, painter: Callable, art_scene: PackedScene, host: Node = null) -> Parallax2D:
	var parallax := Parallax2D.new()
	parallax.name = label
	parallax.scroll_scale = Vector2(speed, 1.0)
	(host if host != null else self).add_child(parallax)
	make_draw_layer("Artwork", parallax, depth, painter, art_scene)
	return parallax

func add_haze_band(label: String, speed: float, depth: int, top_y: float, band_height: float, deep_tint: Color, light_tint: Color, mist_scale: Vector2, cov: float, phase: float) -> void:
	var root_host: Node = fog_layer if fog_layer != null else self
	var parent: Node = root_host
	if not is_equal_approx(speed, 1.0):
		var parallax := Parallax2D.new()
		parallax.name = label
		parallax.scroll_scale = Vector2(speed, 1.0)
		root_host.add_child(parallax)
		parent = parallax
	var band_width := float(span + 2 * SCENERY_MARGIN)
	var rect := ColorRect.new()
	rect.name = "Band" if parent != root_host else label
	rect.position = Vector2(-SCENERY_MARGIN, top_y)
	rect.size = Vector2(band_width, band_height)
	rect.z_index = depth
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = HAZE_SHADER
	mat.set_shader_parameter("mist_deep_color", deep_tint)
	mat.set_shader_parameter("mist_light_color", light_tint)
	mat.set_shader_parameter("mist_scale", mist_scale)
	mat.set_shader_parameter("coverage", cov)
	mat.set_shader_parameter("band_width", band_width)
	mat.set_shader_parameter("band_height", band_height)
	mat.set_shader_parameter("phase_offset", phase)
	rect.material = mat
	parent.add_child(rect)
	haze_materials.append(mat)

func add_player_ground_mist() -> void:
	var band_width := float(span + 2 * SCENERY_MARGIN)
	var band_height := 106.0
	var rect := ColorRect.new()
	rect.name = "PlayerGroundMist"
	rect.position = Vector2(-SCENERY_MARGIN, floor_y - 90.0)
	rect.size = Vector2(band_width, band_height)
	rect.z_index = 4
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = LIT_MIST_SHADER
	mat.set_shader_parameter("base_mist_color", Color(0.46, 0.60, 0.70, 0.28 if era == "ancient" else 0.14))
	mat.set_shader_parameter("mist_scale", Vector2(10.5, 2.0))
	mat.set_shader_parameter("coverage", 0.45)
	mat.set_shader_parameter("band_width", band_width)
	mat.set_shader_parameter("band_height", band_height)
	rect.material = mat
	fog_layer.add_child(rect)
	haze_materials.append(mat)

func add_moon_godrays() -> void:
	var host := Node2D.new()
	host.name = "GodRaysHost"
	add_child(host)
	var parallax := Parallax2D.new()
	parallax.name = "MoonGodRays"
	parallax.scroll_scale = Vector2(0.18, 1.0)
	host.add_child(parallax)
	var rect := ColorRect.new()
	rect.name = "Shafts"
	rect.position = Vector2(-SCENERY_MARGIN, 84.0)
	rect.size = Vector2(span + 2 * SCENERY_MARGIN, 330.0)
	rect.z_index = 6
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	godrays_material = ShaderMaterial.new()
	godrays_material.shader = GODRAYS_SHADER
	godrays_material.set_shader_parameter("ray_strength", 0.14)
	rect.material = godrays_material
	parallax.add_child(rect)

func add_cloud_bands() -> void:
	# Three distinct altitudes positioned for the human eye-level viewport (y ~ 108..543).
	var specs := [
		{
			"name": "CloudHigh", "speed": 0.02, "depth": -8, "top": 88.0, "height": 94.0,
			"scroll_px": 16.0, "morph": 0.06, "warp": 0.36, "scale": Vector2(4.2, 1.3),
			"cov": 0.54, "soft": 0.12, "relief": 2.4, "alpha": 0.46, "phase": 1.4,
			"lit": Color(0.32, 0.44, 0.58), "mid": Color(0.15, 0.23, 0.35), "shadow": Color(0.08, 0.12, 0.20),
		},
		{
			"name": "CloudMid", "speed": 0.06, "depth": -8, "top": 106.0, "height": 132.0,
			"scroll_px": 28.0, "morph": 0.12, "warp": 0.56, "scale": Vector2(2.6, 1.8),
			"cov": 0.51, "soft": 0.12, "relief": 3.4, "alpha": 0.66, "phase": 4.9,
			"lit": Color(0.38, 0.50, 0.64), "mid": Color(0.17, 0.26, 0.38), "shadow": Color(0.07, 0.12, 0.20),
		},
		{
			"name": "CloudLow", "speed": 0.14, "depth": -7, "top": 168.0, "height": 106.0,
			"scroll_px": 42.0, "morph": 0.16, "warp": 0.62, "scale": Vector2(2.0, 1.4),
			"cov": 0.55, "soft": 0.14, "relief": 2.2, "alpha": 0.44, "phase": 9.3,
			"lit": Color(0.28, 0.39, 0.52), "mid": Color(0.14, 0.22, 0.33), "shadow": Color(0.07, 0.11, 0.19),
		},
	]
	if era == "modern":
		specs[0]["lit"] = Color(0.56, 0.46, 0.48)
		specs[1]["lit"] = Color(0.60, 0.48, 0.46)
		specs[2]["lit"] = Color(0.48, 0.40, 0.44)
	var band_width := float(span + 2 * SCENERY_MARGIN)
	for spec in specs:
		var parallax := Parallax2D.new()
		parallax.name = spec["name"]
		parallax.scroll_scale = Vector2(spec["speed"], 1.0)
		cloud_layers.add_child(parallax)
		var rect := ColorRect.new()
		rect.name = "Band"
		rect.position = Vector2(-SCENERY_MARGIN, spec["top"])
		rect.size = Vector2(band_width, spec["height"])
		rect.z_index = spec["depth"]
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = CLOUD_SHADER
		mat.set_shader_parameter("lit_color", spec["lit"])
		mat.set_shader_parameter("mid_color", spec["mid"])
		mat.set_shader_parameter("shadow_color", spec["shadow"])
		mat.set_shader_parameter("max_alpha", spec["alpha"])
		mat.set_shader_parameter("cloud_scale", spec["scale"])
		mat.set_shader_parameter("scroll_px_per_sec", spec["scroll_px"])
		mat.set_shader_parameter("morph_speed", spec["morph"])
		mat.set_shader_parameter("warp_strength", spec["warp"])
		mat.set_shader_parameter("coverage", spec["cov"])
		mat.set_shader_parameter("softness", spec["soft"])
		mat.set_shader_parameter("relief", spec["relief"])
		mat.set_shader_parameter("band_width", band_width)
		mat.set_shader_parameter("band_height", spec["height"])
		mat.set_shader_parameter("phase_offset", spec["phase"])
		rect.material = mat
		parallax.add_child(rect)

func set_fog_enabled(enabled: bool) -> void:
	fog_enabled = enabled
	if fog_layer != null:
		fog_layer.visible = fog_enabled
	update_weather_coupling()

func toggle_fog() -> bool:
	set_fog_enabled(not fog_enabled)
	return fog_enabled

func set_gaze_weight(weight: float) -> void:
	gaze_weight = clampf(weight, 0.0, 1.0)
	update_weather_coupling()
	if river_material != null:
		river_material.set_shader_parameter("memory_echo", gaze_weight if era == "ancient" else 0.0)

func update_weather_coupling() -> void:
	if godrays_material != null:
		var base_weather := 1.0 if fog_enabled else 0.30
		godrays_material.set_shader_parameter("weather_factor", base_weather * (1.0 + gaze_weight * 0.28))

func draw_distant_lights(layer: Node2D) -> void:
	# Tiny flickering warm amber village & fisherman pinpricks across the dark river (Layer 7).
	var points := [Vector2(185, 314), Vector2(312, 308), Vector2(548, 318), Vector2(764, 310), Vector2(1042, 315), Vector2(1290, 312), Vector2(1580, 316)]
	for i in range(points.size()):
		var pt: Vector2 = points[i]
		var pulse := 0.65 + 0.35 * sin(elapsed * (1.4 + float(i % 3) * 0.45) + float(i) * 2.3)
		var glow := Color(1.0, 0.68, 0.32, 0.32 * pulse * (1.0 + gaze_weight * 0.4))
		var core := Color(1.0, 0.82, 0.48, 0.85 * pulse)
		layer.draw_rect(Rect2(pt.x - 2, pt.y - 2, 6, 6), glow)
		layer.draw_rect(Rect2(pt.x, pt.y, 2, 2), core)

func draw_near_bg_depth(layer: Node2D) -> void:
	# Layer 8 (Parallax 0.86, z=-3): low stepped courtyard garden walls & tiled eaves behind the walkway.
	var wall_col := Color(0.065, 0.105, 0.150, 0.72)
	var cap_col := Color(0.115, 0.175, 0.235, 0.72)
	var shadow_col := Color(0.045, 0.075, 0.110, 0.78)
	for x in range(-120, span + 240, 360):
		layer.draw_rect(Rect2(x, floor_y - 42, 168, 42), wall_col)
		layer.draw_rect(Rect2(x - 6, floor_y - 47, 180, 6), cap_col)
		layer.draw_rect(Rect2(x, floor_y - 41, 168, 3), shadow_col)
		# Stepped horse-head gable (马头墙) silhouette rising cleanly above the courtyard wall.
		layer.draw_rect(Rect2(x + 140, floor_y - 68, 28, 26), wall_col)
		layer.draw_rect(Rect2(x + 136, floor_y - 72, 36, 5), cap_col)
		layer.draw_rect(Rect2(x + 148, floor_y - 84, 20, 14), wall_col)
		layer.draw_rect(Rect2(x + 144, floor_y - 88, 28, 4), cap_col)

func draw_water_drops(layer: Node2D) -> void:
	# Subtle rain-night micro-ecology: occasional cold bright water drops hitting Y=376 with a tiny ripple.
	var drop_xs := [164.0, 342.0, 610.0, 818.0, 1140.0, 1490.0]
	for i in range(drop_xs.size()):
		var cycle := fposmod(elapsed + float(i) * 1.37, 3.6)
		var x: float = drop_xs[i]
		if cycle < 0.55:
			var t := cycle / 0.55
			var y := lerpf(210.0, float(SceneScale.RIVER_Y), t * t)
			layer.draw_rect(Rect2(floorf(x), floorf(y), 2.0, 4.0), Color(0.58, 0.74, 0.86, 0.55))
		elif cycle < 0.95:
			var rt := (cycle - 0.55) / 0.40
			var rw := floorf(lerpf(4.0, 18.0, rt) / 2.0) * 2.0
			layer.draw_rect(Rect2(floorf(x - rw * 0.5), float(SceneScale.RIVER_Y) + 2.0, rw, 2.0), Color(0.54, 0.72, 0.84, (1.0 - rt) * 0.42))

func draw_ultra_near_reeds(layer: Node2D) -> void:
	# Layer 13b (Parallax 1.38, z=13): ultra-near bottom reed tips for dual-speed foreground depth.
	var col := Color(0.032, 0.055, 0.078, 0.92)
	var tip := Color(0.085, 0.145, 0.175, 0.88)
	for cx in [190.0, 720.0, 1340.0, 1960.0, 2540.0]:
		for i in range(5):
			var ox := (float(i) - 2.0) * 14.0
			var h := 22.0 + float((i * 13) % 24)
			var sway := sin(elapsed * 1.55 + cx * 0.02 + float(i)) * 4.5
			for s in range(4):
				var t := float(s) / 4.0
				var bx := floorf((cx + ox + sway * t) / 2.0) * 2.0
				var by := 540.0 - float(s + 1) * (h / 4.0)
				layer.draw_rect(Rect2(bx, by, 4.0 if s < 2 else 2.0, h / 4.0 + 1.0), tip if s == 3 else col)

func draw_sky(layer: Node2D) -> void:
	var horizon := sky.lerp(Color("c1856f"), 0.38 if era == "modern" else 0.17)
	var zenith := sky.darkened(0.55)
	layer.draw_rect(Rect2(-SCENERY_MARGIN, -540, span + 2 * SCENERY_MARGIN, 540), zenith)
	for y in range(0, floor_y, 8):
		layer.draw_rect(Rect2(-SCENERY_MARGIN, y, span + 2 * SCENERY_MARGIN, 8), zenith.lerp(horizon, float(y) / floor_y))
	var disk := Color("f1c79c") if era == "modern" else Color("cbd9c8")
	for row in range(-22, 24, 2):
		var half_width := floorf(sqrt(maxf(0.0, 24.0 * 24.0 - row * row)) / 2.0) * 2
		layer.draw_rect(Rect2(752 - half_width, 108 + row, half_width * 2, 2), disk)
	for index in range(30):
		var x := (index * 157 + 38) % 960
		var y := 44 + (index * 61) % 150
		if era == "modern":
			layer.draw_rect(Rect2(x, y, 18 + index % 4 * 8, 2), horizon.darkened(0.15))
		else:
			layer.draw_rect(Rect2(x, y, 1 + index % 2, 2), sky.lightened(0.36))

func draw_hills(layer: Node2D) -> void:
	for x in range(-SCENERY_MARGIN, span + SCENERY_MARGIN, 4):
		var ridge := sin(x * 0.009) * 38.0 + sin(x * 0.021 + 1.6) * 18.0
		var y := floor_y - 198 + roundi(ridge / 4.0) * 4
		layer.draw_rect(Rect2(x, y + 13, 4, 154), sky.lerp(stone, 0.34))
		layer.draw_rect(Rect2(x, y, 4, 14), sky.lerp(stone, 0.48))

func draw_woodland(layer: Node2D) -> void:
	var shade := ground.darkened(0.26)
	layer.draw_rect(Rect2(-SCENERY_MARGIN, floor_y - 112, span + 2 * SCENERY_MARGIN, 54), shade)
	for x in range(-SCENERY_MARGIN, span + SCENERY_MARGIN, 49):
		var crown := floor_y - 165 + posmod(x * 3, 68)
		draw_tree(layer, x, crown, floor_y - 84, 1.0, shade.lerp(stone, posmod(x, 5) * 0.05))

func draw_tree(layer: Node2D, x: int, crown: int, base: int, canopy_scale: float, leaf: Color) -> void:
	layer.draw_rect(Rect2(x - 4, crown + 9, 8, base - crown - 9), ground.darkened(0.45))
	layer.draw_set_transform(Vector2(x, crown), 0.0, Vector2.ONE * canopy_scale)
	layer.draw_rect(Rect2(-11, 0, 22, 22), leaf)
	layer.draw_rect(Rect2(-17, 10, 33, 24), leaf)
	layer.draw_rect(Rect2(-23, 23, 43, 14), leaf.darkened(0.16))
	layer.draw_rect(Rect2(-12, 3, 17, 3), leaf.lightened(0.16))
	layer.draw_set_transform(Vector2.ZERO)

func draw_far_shore(layer: Node2D) -> void:
	var silhouette := sky.lerp(ground, 0.56).darkened(0.19)
	var shore_y := floor_y - 82
	for x in range(-SCENERY_MARGIN, span + SCENERY_MARGIN, 163):
		var roof := shore_y - 34 + posmod(x, 19)
		var house_width := 36 + posmod(x, 16)
		layer.draw_rect(Rect2(x, roof + 6, house_width, 29), silhouette)
		layer.draw_rect(Rect2(x - 5, roof + 3, house_width + 10, 4), silhouette.darkened(0.14))
		layer.draw_rect(Rect2(x + 6, roof, house_width - 12, 4), silhouette)
		layer.draw_rect(Rect2(x + 12, roof + 14, 4, 5), stone.lerp(Color("bb9877"), 0.23))
	layer.draw_rect(Rect2(-SCENERY_MARGIN, shore_y, span + 2 * SCENERY_MARGIN, 84), sky.darkened(0.10))
	layer.draw_rect(Rect2(-SCENERY_MARGIN, shore_y - 2, span + 2 * SCENERY_MARGIN, 4), stone.darkened(0.20))
	for x in range(-SCENERY_MARGIN, span + SCENERY_MARGIN, 46):
		layer.draw_rect(Rect2(x, shore_y + 6 + posmod(x, 13), 12 + posmod(x, 19), 2), stone.darkened(0.34))

func draw_riverbank(layer: Node2D) -> void:
	layer.draw_rect(Rect2(0, floor_y - 24, span, 24), ground.darkened(0.25))
	for x in range(0, span, 36):
		layer.draw_rect(Rect2(x + 2, floor_y - 20 + x % 7, 9, 2), ground)
		layer.draw_rect(Rect2(x + 19, floor_y - 24, 8, 3), stone.darkened(0.43))
	for x in range(52, span, 260):
		if artwork.ground_details == null or not artwork.replaced_tree_positions.has(x):
			draw_tree(layer, x, floor_y - 123 - x % 36, floor_y - 11, 1.5, ground.lerp(stone, 0.38))
	for target in landmarks:
		if not target.show_placeholder:
			continue
		var x := roundi(target.position.x)
		match target.kind:
			"door":
				draw_building(layer, x, 156, 138, false)
			"gate":
				draw_building(layer, x, 260, 182, true)
	layer.draw_rect(Rect2(0, floor_y - 8, span, SceneScale.RIVER_Y - floor_y + 8), ground)
	for x in range(0, span, 24):
		layer.draw_rect(Rect2(x + 2, floor_y + 1 + x % 3, 20, 2), stone)
		layer.draw_rect(Rect2(x + 4, floor_y + 4, 12, 2), stone.darkened(0.25))
	layer.draw_rect(Rect2(0, SceneScale.RIVER_Y - 1, span, 1), stone.lightened(0.15))

func draw_building(layer: Node2D, x: int, building_width: int, height: int, water_gate: bool) -> void:
	var left := x - building_width / 2.0
	var top := floor_y - height
	var timber := ground.darkened(0.38)
	layer.draw_rect(Rect2(left, top, building_width, height), timber)
	layer.draw_rect(Rect2(left + 6, top + 14, building_width - 12, height - 26), stone)
	for beam in range(12, building_width - 10, 29):
		layer.draw_rect(Rect2(left + beam, top + 22, 3, height - 28), timber)
	var roof_rows := 5 if era == "ancient" else 3
	for row in range(roof_rows):
		var inset := (roof_rows - row - 1) * 8
		layer.draw_rect(Rect2(left - 12 + inset, top - roof_rows * 5 + row * 5, building_width + 24 - inset * 2, 5), timber.lightened(0.12 - row * 0.018))
	layer.draw_rect(Rect2(left - 14, top, building_width + 28, 4), timber)
	layer.draw_rect(Rect2(left - 10, top - 1, building_width + 20, 2), stone.lightened(0.11))
	if water_gate:
		layer.draw_rect(Rect2(x - 36, top - 54, 72, 32), stone)
		layer.draw_rect(Rect2(x - 47, top - 61, 94, 8), timber)
		layer.draw_rect(Rect2(x - 35, top - 65, 70, 4), timber.lightened(0.16))
		layer.draw_rect(Rect2(x - 9, top - 48, 18, 15), timber)
		layer.draw_rect(Rect2(x - 38, floor_y - 118, 76, 118), timber)
		layer.draw_rect(Rect2(x - 41, floor_y - 122, 82, 6), stone.lightened(0.13))
	elif era == "future":
		layer.draw_rect(Rect2(left + 10, top - 20, building_width - 20, 4), Color("7eb5a6"))
	var lit := era == "future" or GameState.has_fact(era + ".complete")
	for offset in [-44, 44]:
		layer.draw_rect(Rect2(x + offset - 9, top + 28, 18, 26), timber)
		layer.draw_rect(Rect2(x + offset - 6, top + 31, 12, 19), Color("ce955b") if lit else sky.darkened(0.22))
		layer.draw_rect(Rect2(x + offset - 1, top + 30, 2, 21), timber)

func draw_workshop(layer: Node2D) -> void:
	layer.draw_rect(Rect2(-SCENERY_MARGIN, 0, span + 2 * SCENERY_MARGIN, 540), ground.darkened(0.72))
	var wall_top := floor_y - 3 * SceneScale.PLAYER_HEIGHT
	layer.draw_rect(Rect2(0, wall_top, span, floor_y - wall_top), stone.darkened(0.25))
	for x in range(0, span - 78, 124):
		layer.draw_rect(Rect2(x, wall_top, 7, floor_y - wall_top), ground.darkened(0.46))
		layer.draw_rect(Rect2(x + 30, floor_y - 124, 48, 62), sky.darkened(0.3))
		layer.draw_rect(Rect2(x + 53, floor_y - 122, 3, 58), stone)
	for y in range(floor_y, 540, 12):
		layer.draw_rect(Rect2(0, y, span, 11), ground.lightened((y % 7) * 0.013))

func draw_lanterns(layer: Node2D) -> void:
	var post := ground.darkened(0.43)
	for x in lamp_positions():
		if artwork.lantern_texture != null:
			var size := artwork.lantern_texture.get_size() * 0.5
			layer.draw_texture_rect(artwork.lantern_texture, Rect2(Vector2(x - size.x * 0.5, floor_y - size.y), size), false)
			continue
		var lamp_y := floor_y - LAMP_HEIGHT
		layer.draw_rect(Rect2(x - 2, lamp_y, 4, LAMP_HEIGHT), post)
		layer.draw_rect(Rect2(x - 7, lamp_y - 10, 14, 20), post)
		layer.draw_rect(Rect2(x - 4, lamp_y - 7, 8, 14), LAMP_COLOR)
		layer.draw_rect(Rect2(x - 2, lamp_y - 5, 4, 10), Color("ffe4a5"))

func lamp_positions() -> PackedInt32Array:
	if era == "workshop":
		return PackedInt32Array([156, 390, 650])
	return PackedInt32Array(range(200, span, 280))

func add_lamps() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([
		Color.WHITE,
		Color(1, 1, 1, 0.72),
		Color(1, 1, 1, 0.44),
		Color(1, 1, 1, 0.22),
		Color(1, 1, 1, 0.09),
		Color(1, 1, 1, 0.025),
		Color.TRANSPARENT,
	])
	gradient.offsets = PackedFloat32Array([0.0, 0.14, 0.28, 0.46, 0.66, 0.84, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 256
	texture.height = 256
	for x in lamp_positions():
		var lamp := PointLight2D.new()
		lamp.name = "Lamp%d" % x
		lamp.position = Vector2(x, floor_y - LAMP_HEIGHT)
		lamp.texture = texture
		lamp.height = artwork.lamp_height
		lamp.color = LAMP_COLOR
		lamp.texture_scale = 1.85
		lamp.range_z_min = -1
		lamp.range_z_max = 5
		if x == artwork.shadowed_lamp_x:
			lamp.texture_scale = 2.30
			lamp.shadow_enabled = true
			lamp.shadow_filter = Light2D.SHADOW_FILTER_PCF5
			lamp.shadow_filter_smooth = 0.75
			lamp.shadow_item_cull_mask = 2
		add_child(lamp)
		lamps.append(lamp)
		if era != "modern":
			var glow_size := 176.0 if x == artwork.shadowed_lamp_x else 152.0
			var halo := ColorRect.new()
			halo.name = "LampHalo%d" % x
			halo.position = lamp.position - Vector2(glow_size * 0.5, glow_size * 0.5)
			halo.size = Vector2(glow_size, glow_size)
			halo.z_index = 2
			halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var glow_mat := ShaderMaterial.new()
			glow_mat.shader = LANTERN_GLOW_SHADER
			glow_mat.set_shader_parameter("intensity", 0.44 if x == artwork.shadowed_lamp_x else 0.36)
			glow_mat.set_shader_parameter("pixel_grid", 76.0)
			halo.material = glow_mat
			add_child(halo)
			lamp_glow_materials.append(glow_mat)

func add_particles() -> void:
	var motes := CPUParticles2D.new()
	motes.name = "Dust" if era == "workshop" else "AirborneMotes"
	motes.position = Vector2(span / 2.0, floor_y - 120)
	motes.z_index = 4
	motes.amount = 42
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(span / 2.0 - 16, 74)
	motes.gravity = Vector2(1.2, -1.6)
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.72, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color("e6c597a0"), Color("e6c59765"), Color.TRANSPARENT])
	motes.color_ramp = fade
	add_child(motes)
	if era == "ancient":
		var bug_fade := Gradient.new()
		bug_fade.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
		bug_fade.colors = PackedColorArray([Color.TRANSPARENT, Color("ffe2a8b8"), Color("ffba7088"), Color.TRANSPARENT])
		for x in lamp_positions():
			var bugs := CPUParticles2D.new()
			bugs.name = "LampMotes%d" % x
			bugs.position = Vector2(x - span / 2.0, (floor_y - LAMP_HEIGHT) - (floor_y - 120))
			bugs.amount = 6
			bugs.lifetime = 3.2
			bugs.preprocess = 3.2
			bugs.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			bugs.emission_sphere_radius = 18.0
			bugs.gravity = Vector2.ZERO
			bugs.orbit_velocity_min = -0.35
			bugs.orbit_velocity_max = 0.35
			bugs.initial_velocity_min = 3.0
			bugs.initial_velocity_max = 9.0
			bugs.direction = Vector2(0, -1)
			bugs.spread = 180.0
			bugs.scale_amount_min = 1.0
			bugs.scale_amount_max = 1.6
			bugs.color_ramp = bug_fade
			motes.add_child(bugs)

func add_river() -> void:
	var capture := BackBufferCopy.new()
	capture.name = "ReflectionCapture"
	capture.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	capture.z_index = 8
	add_child(capture)
	var river := ColorRect.new()
	river.name = "River"
	river.position = Vector2(0, SceneScale.RIVER_Y)
	river.size = Vector2(span, SceneScale.RIVER_DEPTH)
	river.z_index = 9
	river.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := ShaderMaterial.new()
	surface.shader = RIVER_SHADER
	surface.set_shader_parameter("water_tint", sky.lerp(ground, 0.44).darkened(0.18))
	surface.set_shader_parameter("map_width", float(span))
	surface.set_shader_parameter("water_depth", float(SceneScale.RIVER_DEPTH))
	river.material = surface
	river_material = surface
	add_child(river)

func update_mood() -> void:
	var tint: Color = {
		"ancient": Color("5c738d"),
		"modern": Color("f3d8c5"),
		"future": Color("d0e4de"),
		"workshop": Color("d1b7a0"),
	}.get(era, Color.WHITE)
	ambient.color = tint.lightened(0.12) if GameState.has_fact(era + ".complete") else tint
	if riverbank != null:
		riverbank.queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	var base_energy := 0.32 if era == "modern" else (0.60 if era == "ancient" else 0.56)
	for index in range(lamps.size()):
		var phase := elapsed + index * 1.77
		var lamp := lamps[index]
		var energy := base_energy + 0.12 if lamp.position.x == artwork.shadowed_lamp_x else base_energy
		var flicker := sin(phase * 3.9) * 0.036 + sin(phase * 7.2) * 0.014
		lamp.energy = energy + flicker
		if index < lamp_glow_materials.size():
			var base_intensity := 0.44 if lamp.position.x == artwork.shadowed_lamp_x else 0.36
			lamp_glow_materials[index].set_shader_parameter("intensity", clampf(base_intensity + flicker * 0.50, 0.28, 0.56))
	if fog_enabled:
		for index in range(haze_materials.size()):
			haze_materials[index].set_shader_parameter("drift_time", elapsed * (0.65 + index * 0.25))
	if godrays_material != null:
		godrays_material.set_shader_parameter("drift_time", elapsed)
	if distant_lights_layer != null:
		distant_lights_layer.queue_redraw()
	if water_drops_layer != null:
		water_drops_layer.queue_redraw()
	if ultra_near_reeds != null:
		ultra_near_reeds.queue_redraw()
