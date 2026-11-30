extends RefCounted

static var smoke_texture: ImageTexture

static func plume(parent: Node3D, at: Vector3, sparks := false) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = 16 if sparks else 22
	particles.lifetime = 0.78 if sparks else 1.7
	particles.local_coords = false
	particles.direction = Vector3.UP
	particles.spread = 35
	particles.gravity = Vector3(0.18, 0.21, 0)
	particles.initial_velocity_min = 0.18
	particles.initial_velocity_max = 0.40
	particles.angle_min = -75.0
	particles.angle_max = 75.0
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 1.3
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.23, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	particles.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035) if sparks else Vector2(0.46, 0.40)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	if not sparks:
		material.albedo_texture = _smoke_texture()
	quad.material = material
	particles.mesh = quad
	particles.position = at
	particles.emitting = false
	parent.add_child(particles)
	return particles


static func _smoke_texture() -> ImageTexture:
	if smoke_texture:
		return smoke_texture
	const SIZE := 48
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 8021
	noise.frequency = 0.12
	for y in range(SIZE):
		for x in range(SIZE):
			var uv := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(SIZE)
			var body := 0.91 - ((uv - Vector2(0.45, 0.56)) * Vector2(2.2, 2.4)).length()
			var shoulder := 0.82 - ((uv - Vector2(0.65, 0.37)) * Vector2(2.9, 3.1)).length()
			var density := maxf(body, shoulder) + 0.25 * noise.get_noise_2d(x, y)
			image.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.10, 0.92, density) * 0.52))
	smoke_texture = ImageTexture.create_from_image(image)
	return smoke_texture
