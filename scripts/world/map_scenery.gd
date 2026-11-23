extends Node2D

const RIVER_SHADER = preload("res://shaders/river_reflection.gdshader")
const MapArtwork = preload("res://scripts/world/map_artwork.gd")
const SceneScale = preload("res://scripts/world/scene_scale.gd")
const LAMP_COLOR = Color("ffc27d")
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
var ambient: CanvasModulate
var riverbank: Node2D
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
		add_parallax_layer("Sky", 0.0, -8, draw_sky, artwork.sky)
		add_parallax_layer("DistantHills", 0.19, -7, draw_hills, artwork.distant_hills)
		add_parallax_layer("Woodland", 0.42, -6, draw_woodland, artwork.woodland)
		add_parallax_layer("FarShore", 0.67, -5, draw_far_shore, artwork.far_shore)
		riverbank = make_draw_layer("Riverbank", self, -1, draw_riverbank, artwork.ground)
		add_river()
	make_draw_layer("Lanterns", self, -1, draw_lanterns)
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

func add_parallax_layer(label: String, speed: float, depth: int, painter: Callable, art_scene: PackedScene) -> void:
	var parallax := Parallax2D.new()
	parallax.name = label
	parallax.scroll_scale = Vector2(speed, 1.0)
	add_child(parallax)
	make_draw_layer("Artwork", parallax, depth, painter, art_scene)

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
		draw_tree(layer, x, floor_y - 123 - x % 36, floor_y - 11, 1.5, ground.lerp(stone, 0.38))
	for target in landmarks:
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
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.25), Color.TRANSPARENT])
	gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	for x in lamp_positions():
		var lamp := PointLight2D.new()
		lamp.position = Vector2(x, floor_y - LAMP_HEIGHT)
		lamp.texture = texture
		lamp.color = LAMP_COLOR
		lamp.texture_scale = 1.65
		lamp.range_z_min = -1
		lamp.range_z_max = 3
		add_child(lamp)
		lamps.append(lamp)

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
	add_child(river)

func update_mood() -> void:
	var tint: Color = {
		"ancient": Color("b7c8d7"),
		"modern": Color("f3d8c5"),
		"future": Color("d0e4de"),
		"workshop": Color("d1b7a0"),
	}.get(era, Color.WHITE)
	ambient.color = tint.lightened(0.12) if GameState.has_fact(era + ".complete") else tint
	if riverbank != null:
		riverbank.queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	var base_energy := 0.32 if era == "modern" else 0.60
	for index in range(lamps.size()):
		var phase := elapsed + index * 1.77
		lamps[index].energy = base_energy + sin(phase * 3.9) * 0.045 + sin(phase * 7.2) * 0.018
