extends Node3D

const PropsAtlas = preload("res://scripts/cinematic/street_props_atlas.gd")
const SURFACE = preload("res://shaders/cinematic/painted_surface.gdshader")

var walkers: Array[Dictionary] = []
var particle_systems: Array[GPUParticles3D] = []
var _ped_frames: Array[Texture2D] = []

func build(embedded: bool) -> void:
	if not embedded:
		return
	_ped_frames = [
		PropsAtlas.pedestrian_silhouette_texture(0),
		PropsAtlas.pedestrian_silhouette_texture(1),
	]
	build_ambient_pedestrians()
	build_steam_plumes()
	build_lantern_moths()

func build_ambient_pedestrians() -> void:
	var configs := [
		{"name": "WestAlleyWalker", "x0": 10.7, "x1": 12.5, "z": -4.2, "speed": 0.36, "phase": 0.2},
		{"name": "MidGalleryWatcher", "x0": 21.7, "x1": 21.7, "z": -3.5, "speed": 0.0, "phase": 1.1},
		{"name": "EastAlleyWalker", "x0": 34.1, "x1": 36.1, "z": -4.6, "speed": 0.32, "phase": 2.4},
	]
	for cfg in configs:
		var mat := ShaderMaterial.new()
		mat.shader = SURFACE
		mat.set_shader_parameter("painting", PropsAtlas.pedestrian_silhouette_texture(0))
		mat.set_shader_parameter("tint", Color("#586a74"))
		mat.set_shader_parameter("roughness", 0.92)
		mat.set_shader_parameter("warm_emissive_strength", 0.0)
		var mesh := QuadMesh.new()
		mesh.size = Vector2(0.76, 1.52)
		var node := MeshInstance3D.new()
		node.name = cfg.name
		node.mesh = mesh
		node.material_override = mat
		node.position = Vector3(cfg.x0, 0.76, cfg.z)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		walkers.append({
			"node": node,
			"mat": mat,
			"x0": cfg.x0,
			"x1": cfg.x1,
			"z": cfg.z,
			"speed": cfg.speed,
			"phase": cfg.phase,
			"last_pose": 0,
		})

func build_steam_plumes() -> void:
	# Generate a soft radial pixel-mist puff texture so steam particles never show hard quad edges.
	var puff_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for py in range(16):
		for px in range(16):
			var dx := (float(px) + 0.5 - 8.0) / 7.5
			var dy := (float(py) + 0.5 - 8.0) / 7.5
			var dist := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.18, 0.96, dist), 0.0, 1.0)
			a = a * a * 0.42
			puff_img.set_pixel(px, py, Color(0.82, 0.88, 0.90, a))
	var puff_tex := ImageTexture.create_from_image(puff_img)

	var draw_mat := StandardMaterial3D.new()
	draw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	draw_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	draw_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	draw_mat.albedo_texture = puff_tex
	draw_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	draw_mat.albedo_color = Color(0.84, 0.88, 0.90, 0.42)
	draw_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	draw_mat.roughness = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75, 0.75)
	quad.material = draw_mat

	for pt in [
		Vector3(16.6, 2.55, -1.65),
		Vector3(38.4, 2.45, -1.55),
		Vector3(11.6, 0.75, -5.2),
		Vector3(35.0, 0.75, -5.4),
	]:
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(0.45, 0.12, 0.25)
		pm.direction = Vector3(0.18, 1.0, 0.0)
		pm.spread = 18.0
		pm.initial_velocity_min = 0.22
		pm.initial_velocity_max = 0.48
		pm.gravity = Vector3(0.06, 0.04, 0.0)
		pm.scale_min = 0.65
		pm.scale_max = 1.85
		pm.color = Color(0.84, 0.88, 0.92, 0.22)
		var p := GPUParticles3D.new()
		p.name = "SteamPlume"
		p.position = pt
		p.amount = 14
		p.lifetime = 4.6
		p.preprocess = 2.5
		p.process_material = pm
		p.draw_pass_1 = quad
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		particle_systems.append(p)

func build_lantern_moths() -> void:
	var draw_mat := StandardMaterial3D.new()
	draw_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	draw_mat.albedo_color = Color(1.35, 0.96, 0.48, 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.055, 0.055)
	quad.material = draw_mat

	for pt in [
		Vector3(3.66, 2.42, -1.30),
		Vector3(9.8, 1.95, 2.5),
		Vector3(16.9, 2.48, -1.25),
		Vector3(28.0, 2.68, -1.0),
		Vector3(38.6, 2.42, -1.25),
	]:
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.55
		pm.direction = Vector3(0.0, 0.2, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 0.12
		pm.initial_velocity_max = 0.34
		pm.gravity = Vector3.ZERO
		pm.orbit_velocity_min = -0.35
		pm.orbit_velocity_max = 0.35
		var p := GPUParticles3D.new()
		p.name = "LanternMoths"
		p.position = pt
		p.amount = 7
		p.lifetime = 3.2
		p.preprocess = 1.5
		p.process_material = pm
		p.draw_pass_1 = quad
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		particle_systems.append(p)

func update_life(visual_time: float, active: bool) -> void:
	visible = active
	if not active:
		return
	for w in walkers:
		var node: MeshInstance3D = w.node
		var speed: float = w.speed
		if speed > 0.001:
			var s := 0.5 + 0.5 * sin(visual_time * speed + float(w.phase))
			var prev_x := node.position.x
			node.position.x = lerpf(float(w.x0), float(w.x1), s)
			node.scale.x = -1.0 if node.position.x < prev_x else 1.0
			var step_pose := int(floor(visual_time * 2.4 + float(w.phase))) % 2
			if step_pose != int(w.last_pose):
				w.last_pose = step_pose
				(w.mat as ShaderMaterial).set_shader_parameter("painting", _ped_frames[step_pose])
			node.position.y = 0.76 + absf(sin(visual_time * 3.6 + float(w.phase))) * 0.028
		else:
			node.position.y = 0.76 + sin(visual_time * 1.1 + float(w.phase)) * 0.012
