extends RefCounted
class_name CosartKit

# Unified pixel density matching the approved 186x69 connected_shops_186.png (= 15.3m x 5.676m).
const PPM := 186.0 / 15.3
const PAINTED_SHADER := preload("res://shaders/cinematic/painted_surface.gdshader")
const DISTANCE_SHADER := preload("res://shaders/cinematic/painted_distance.gdshader")
static var _foot_padding: Dictionary = {}

static func foot_center_offset(texture: Texture2D, height: float) -> float:
	var path := texture.resource_path
	if not _foot_padding.has(path):
		var image := texture.get_image()
		var painted := image.get_used_rect()
		_foot_padding[path] = float(image.get_height() - painted.end.y) / image.get_height()
	return height * (0.5 - float(_foot_padding[path]))

# A painted quad may have transparent padding below the actual feet.
static func card_texture(node:MeshInstance3D) -> Texture2D:
	var material:=node.material_override
	if material is ShaderMaterial:
		return material.get_shader_parameter("painting") as Texture2D
	if material is StandardMaterial3D:return material.albedo_texture
	return null

static func painted_bottom(node:MeshInstance3D) -> float:
	var quad:=node.mesh as QuadMesh
	if quad==null:return (node.global_transform*node.mesh.get_aabb()).position.y
	var texture:=card_texture(node)
	var foot:=foot_center_offset(texture,quad.size.y) if texture!=null else quad.size.y*0.5
	return (node.global_transform*Vector3(0,-foot,0)).y

static func plant_card(node:MeshInstance3D,base_y:float) -> void:
	node.global_position.y+=base_y-painted_bottom(node)

static func load_tex(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

static func px_to_m(px: float) -> float:
	return px / PPM

static func card(
	parent: Node3D,
	node_name: String,
	asset_id: String,
	tex_stem: String,
	bottom_center: Vector3,
	tint: Color = Color(0.86, 0.84, 0.78, 1.0),
	scale_mul: float = 1.0,
	emissive_strength: float = 1.8,
	cast_shadows: bool = true,
	is_glass: bool = false,
	uv_rect: Vector4 = Vector4(0.0, 0.0, 1.0, 1.0),
	flip_x: bool = false
) -> MeshInstance3D:
	var base_dir := ("res:" + "//art/cosart/").path_join(asset_id) + "/"
	var albedo_path := base_dir + tex_stem + ".png"
	var normal_path := base_dir + tex_stem + "_normal.png"
	var emission_path := base_dir + tex_stem + "_emission.png"
	var tex := load_tex(albedo_path)
	if tex == null:
		push_error("CosartKit missing texture: " + albedo_path)
		return null

	var w := (float(tex.get_width()) * uv_rect.z / PPM) * scale_mul
	var h := (float(tex.get_height()) * uv_rect.w / PPM) * scale_mul
	var mesh := QuadMesh.new()
	mesh.size = Vector2(w, h)

	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.position = Vector3(bottom_center.x, bottom_center.y + h * 0.5, bottom_center.z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (cast_shadows and not is_glass) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if is_glass:
		var gmat := StandardMaterial3D.new()
		gmat.albedo_texture = tex
		gmat.albedo_color = tint
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		gmat.roughness = 0.14
		gmat.metallic = 0.18
		gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		node.material_override = gmat
	else:
		var mat := ShaderMaterial.new()
		mat.shader = PAINTED_SHADER
		mat.set_shader_parameter("painting", tex)
		var norm := load_tex(normal_path)
		if norm != null:
			mat.set_shader_parameter("relief_map", norm)
			mat.set_shader_parameter("normal_strength", 1.42)
			mat.set_shader_parameter("auto_bump", 0.34)
		else:
			mat.set_shader_parameter("normal_strength", 0.0)
			mat.set_shader_parameter("auto_bump", 0.72)
		mat.set_shader_parameter("uv_rect", uv_rect)
		mat.set_shader_parameter("flip_normal_x", 1.0 if flip_x else 0.0)
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("roughness", 0.68)
		mat.set_shader_parameter("pom_depth", 0.024)
		var low_stem := tex_stem.to_lower()
		var is_foliage := ("camphor" in low_stem) or ((not ("street" in low_stem)) and ("willow" in low_stem or "_tree" in low_stem or low_stem.begins_with("tree_") or "canopy" in low_stem or "curtain" in low_stem or "reed" in low_stem))
		mat.set_shader_parameter("rim_strength", 0.0 if is_foliage else 0.08)
		mat.set_shader_parameter("rim_color", Color(0.42, 0.54, 0.66, 1.0))
		mat.set_shader_parameter("carving_strength", 0.0)
		mat.set_shader_parameter("warm_emissive_strength", 0.0 if ResourceLoader.exists(emission_path) else 0.18)
		# Automatic Z-depth atmospheric aerial perspective for L3/L4 background depth separation
		if bottom_center.z < -4.0:
			var haze := clampf((-bottom_center.z - 4.0) / 22.0, 0.0, 0.48)
			mat.set_shader_parameter("depth_haze_amount", haze)
			mat.set_shader_parameter("depth_haze_color", Color(0.14, 0.22, 0.34, 1.0))
		# Automatic gentle wind sway strictly on foliage, tea pennants & hanging ropes (never buildings!)
		var is_sway_cloth := ("pennant" in low_stem or "alley_rope" in low_stem or "laundry" in low_stem)
		if "curtain" in low_stem:
			mat.set_shader_parameter("sway_amount", 0.13)
		elif is_foliage:
			mat.set_shader_parameter("sway_amount", 0.085)
		elif is_sway_cloth:
			mat.set_shader_parameter("sway_amount", 0.06)
		node.material_override = mat

	parent.add_child(node, true)

	# Auto-attach dedicated HDR emission overlay if _emission.png exists and emissive_strength > 0.01
	var emis := load_tex(emission_path) if emissive_strength > 0.01 else null
	if emis != null:
		var em_node := MeshInstance3D.new()
		em_node.name = node_name + "_Emission"
		var em_mesh := QuadMesh.new()
		em_mesh.size = Vector2(w, h)
		em_node.mesh = em_mesh
		em_node.position = Vector3(0.0, 0.0, 0.018)
		em_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var emat := StandardMaterial3D.new()
		emat.albedo_texture = emis
		emat.albedo_color = Color(1.0, 0.96, 0.88, 1.0)
		emat.emission_enabled = true
		emat.emission_texture = emis
		emat.emission = Color(1.0, 0.88, 0.65, 1.0)
		emat.emission_energy_multiplier = emissive_strength
		emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		emat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		if flip_x:
			emat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
			emat.uv1_offset = Vector3(1.0, 0.0, 0.0)
		em_node.material_override = emat
		node.add_child(em_node, true)

	return node

static func npc(
	parent: Node3D,
	node_name: String,
	asset_id: String,
	pose: String,
	bottom_center: Vector3,
	display_name: String = "",
	target_height: float = 1.62,
	flip_h: bool = false
) -> MeshInstance3D:
	var base_dir := ("res:" + "//art/cosart/").path_join(asset_id) + "/"
	var albedo_path := base_dir + pose + ".png"
	var normal_path := base_dir + pose + "_normal.png"
	var tex := load_tex(albedo_path)
	if tex == null:
		push_error("CosartKit missing NPC sprite: " + albedo_path)
		return null

	var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var h := target_height
	var w := h * aspect
	var mesh := QuadMesh.new()
	mesh.size = Vector2(w, h)

	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.position = Vector3(bottom_center.x, bottom_center.y + foot_center_offset(tex, h), bottom_center.z)
	var mat := ShaderMaterial.new()
	mat.shader = PAINTED_SHADER
	mat.set_shader_parameter("painting", tex)
	var norm := load_tex(normal_path)
	if norm != null:
		mat.set_shader_parameter("relief_map", norm)
		mat.set_shader_parameter("normal_strength", 1.15)
	else:
		mat.set_shader_parameter("normal_strength", 0.0)
	mat.set_shader_parameter("flip_normal_x", 1.0 if flip_h else 0.0)
	mat.set_shader_parameter("tint", Color(0.95, 0.92, 0.88, 1.0))
	mat.set_shader_parameter("roughness", 0.66)
	mat.set_shader_parameter("auto_bump", 0.45)
	mat.set_shader_parameter("rim_strength", 0.30)
	mat.set_shader_parameter("rim_color", Color(0.68, 0.80, 0.90, 1.0))
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if display_name != "":
		node.set_meta("display_name", display_name)
	parent.add_child(node, true)
	return node

static func add_point_light(parent: Node3D, node_name: String, pos: Vector3, color: Color, energy: float = 1.8, light_range: float = 7.0, shadows: bool = true) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.55
	light.shadow_enabled = shadows
	light.shadow_bias = 0.04
	light.light_volumetric_fog_energy = 2.6
	parent.add_child(light, true)
	return light

static func add_hero_spot(parent: Node3D, node_name: String, pos: Vector3, color: Color, energy: float = 4.4, light_range: float = 9.5, angle_deg: float = 40.0, fog_energy: float = 4.8, shadows: bool = true, pitch_deg: float = -78.0, yaw_deg: float = 0.0) -> SpotLight3D:
	var spot := SpotLight3D.new()
	spot.name = node_name
	spot.position = pos
	spot.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
	spot.light_color = color
	spot.light_energy = energy
	spot.spot_range = light_range
	spot.spot_angle = angle_deg
	spot.spot_attenuation = 1.35
	spot.shadow_enabled = shadows
	spot.shadow_bias = 0.03
	spot.light_volumetric_fog_energy = fog_energy
	parent.add_child(spot, true)
	return spot
