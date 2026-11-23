extends RefCounted

static func gray() -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color("#9d9d9d")
	surface.roughness = 0.94
	return surface
