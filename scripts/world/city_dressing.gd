extends RefCounted
class_name CityDressing

const CosartKit := preload("res://scripts/world/cosart_kit.gd")
const LightConeShader := preload("res://shaders/cinematic/volumetric_light_cone.gdshader")

const PIXEL_SIGNS := {
	"永昌米行": "ancient_sign_00",
	"老周船行": "ancient_sign_01",
	"阿秀麦饼": "ancient_sign_02",
	"临水茶肆": "ancient_sign_03",
	"陈记竹艺": "ancient_sign_04",
	"水门值房": "ancient_sign_05",
	"永昌水门": "ancient_sign_06",
	"米": "ancient_sign_07",
	"茶汤": "ancient_sign_08",
	"永昌旧渡口": "modern_sign_00",
	"临水老街": "modern_sign_01",
	"永昌新食集": "modern_sign_02",
	"周阿婆麦饼": "modern_sign_03",
	"热粥与馄饨": "modern_sign_04",
	"二楼观河座": "modern_sign_05",
	"永昌社区服务站": "modern_sign_06",
	"末班船志愿服务点": "modern_sign_07",
	"市级文保 · 古水门": "modern_sign_08",
	"老吴麦饼": "future_sign_00",
	"西光梯": "future_sign_01",
	"静水背风区": "future_sign_02",
	"河湾观景天桥 · 3F": "future_sign_03",
	"明代鱼灯复原展": "future_sign_04",
	"河湾灯景调试中枢": "future_sign_05",
	"东光梯": "future_sign_06",
	"河湾灯船工坊": "future_sign_07",
}

static func _serif_font(weight: int = 600) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Noto Serif SC", "Source Han Serif SC", "STSong", "SimSun", "Serif"])
	f.font_weight = weight
	return f

static func _sans_font(weight: int = 600) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Noto Sans SC", "Microsoft YaHei", "PingFang SC", "Sans-Serif"])
	f.font_weight = weight
	return f

static func fitted_text(label: Label3D, text: String, area: Vector2) -> void:
	label.text = text
	label.font_size = 80
	var columns := 1
	for line in text.split("\n"):
		columns = maxi(columns, line.length())
	var target_height := minf(area.y / float(text.count("\n") + 1), area.x / float(columns))
	label.pixel_size = target_height / label.font_size
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.outline_size = 2
	label.shaded = false

static func _box(parent: Node3D, n: String, pos: Vector3, sz: Vector3, col: Color, roughness: float = 0.85, emissive: Color = Color.BLACK, emis_energy: float = 0.0, alpha: float = 1.0, cast_shadow: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = n
	var mesh := BoxMesh.new()
	mesh.size = sz
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.roughness = roughness
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emis_energy > 0.001:
		mat.emission_enabled = true
		mat.emission = emissive
		mat.emission_energy_multiplier = emis_energy
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)
	return node

static func _pixel_sign_card(parent: Node3D, n: String, pos: Vector3, text: String, target_w: float, target_h: float, emission_energy: float = 1.4, tint: Color = Color("ebe6dc")) -> Node3D:
	if not PIXEL_SIGNS.has(text):
		return null
	var stem: String = PIXEL_SIGNS[text]
	var tex := CosartKit.load_tex(("res:" + "//art/cosart/art_gap_batch2/").path_join(stem + ".png"))
	if tex == null:
		return null
	var root := Node3D.new()
	root.name = n
	root.position = pos
	root.set_meta("sign_text", text)
	root.set_meta("sign_stem", stem)
	parent.add_child(root, true)
	var nat_w := float(tex.get_width()) / CosartKit.PPM
	var nat_h := float(tex.get_height()) / CosartKit.PPM
	var s := minf((target_w * 1.10) / maxf(0.1, nat_w), (target_h * 1.22) / maxf(0.1, nat_h))
	var card := CosartKit.card(root, "SignArt", "art_gap_batch2", stem, Vector3.ZERO, tint, s, emission_energy, false)
	if card:
		card.position.y = 0.0
	return root

static func ancient_plaque(parent: Node3D, n: String, pos: Vector3, text: String, width: float = 2.0, height: float = 0.52, vertical: bool = false) -> Node3D:
	var px := _pixel_sign_card(parent, n, pos, text, width, height, 0.85, Color("dfd6c4"))
	if px:
		return px
	var root := Node3D.new()
	root.name = n
	root.position = pos
	parent.add_child(root, true)
	var board_sz := Vector3(width, height, 0.08)
	_box(root, "Frame", Vector3.ZERO, board_sz + Vector3(0.08, 0.08, -0.02), Color("5e4528"), 0.82)
	_box(root, "Board", Vector3(0, 0, 0.01), board_sz, Color("1d1510"), 0.88)
	var lbl := Label3D.new()
	lbl.name = "Text"
	lbl.font = _serif_font(600)
	fitted_text(lbl, "\n".join(text.split("")) if vertical else text, Vector2(width * 0.89, height * 0.78))
	lbl.modulate = Color("f2d694")
	lbl.outline_modulate = Color("160e08")
	lbl.position = Vector3(0, 0, 0.06)
	root.add_child(lbl, true)
	return root

static func modern_lightbox(parent: Node3D, n: String, pos: Vector3, sz: Vector2, text: String, bg: Color, fg: Color, emis_energy: float = 0.65, font_px: int = 44) -> Node3D:
	var px := _pixel_sign_card(parent, n, pos, text, sz.x, sz.y, maxf(1.15, emis_energy * 2.1), Color("ece8de"))
	if px:
		return px
	var root := Node3D.new()
	root.name = n
	root.position = pos
	parent.add_child(root, true)
	_box(root, "Casing", Vector3(0, 0, -0.03), Vector3(sz.x + 0.08, sz.y + 0.08, 0.08), Color("283036"), 0.72)
	_box(root, "Face", Vector3(0, 0, 0.01), Vector3(sz.x, sz.y, 0.04), bg, 0.45, bg, emis_energy)
	var lbl := Label3D.new()
	lbl.name = "Text"
	lbl.font = _sans_font(700)
	fitted_text(lbl, text, Vector2(sz.x * 0.91, sz.y * minf(0.80, float(font_px) / 54.0)))
	lbl.modulate = fg
	lbl.outline_modulate = Color(bg.r * 0.35, bg.g * 0.35, bg.b * 0.35, 0.9)
	lbl.position = Vector3(0, 0, 0.05)
	root.add_child(lbl, true)
	return root

static func future_holo_sign(parent: Node3D, n: String, pos: Vector3, sz: Vector2, title: String, subtitle: String = "", accent: Color = Color("8ae6f5")) -> Node3D:
	var px := _pixel_sign_card(parent, n, pos, title, sz.x, sz.y, 1.85, Color("e6f2f6"))
	if px:
		return px
	var root := Node3D.new()
	root.name = n
	root.position = pos
	parent.add_child(root, true)
	_box(root, "Glass", Vector3.ZERO, Vector3(sz.x, sz.y, 0.03), Color(0.07, 0.14, 0.19), 0.25, accent * 0.22, 0.32, 1.0)
	_box(root, "TopBar", Vector3(0, sz.y * 0.5, 0.02), Vector3(sz.x, 0.035, 0.03), accent, 0.3, accent, 1.5)
	_box(root, "BotBar", Vector3(0, -sz.y * 0.5, 0.02), Vector3(sz.x, 0.025, 0.03), accent, 0.3, accent, 1.1)
	var lbl := Label3D.new()
	lbl.name = "Title"
	lbl.font = _sans_font(600)
	fitted_text(lbl, title, Vector2(sz.x * 0.91, sz.y * (0.47 if subtitle != "" else 0.75)))
	lbl.modulate = Color("eef9fc")
	lbl.outline_modulate = Color("0a1820")
	lbl.position = Vector3(0, 0.13 if subtitle != "" else 0.0, 0.04)
	root.add_child(lbl, true)
	if subtitle != "":
		var sub := Label3D.new()
		sub.name = "Subtitle"
		sub.font = _sans_font(400)
		fitted_text(sub, subtitle, Vector2(sz.x * 0.91, sz.y * 0.34))
		sub.modulate = accent
		sub.outline_modulate = Color("0a1820")
		sub.position = Vector3(0, -0.17, 0.04)
		root.add_child(sub, true)
	return root

static func recessed_bay(parent: Node3D, n: String, at: Vector3, width: float, height: float, depth: float, trim: Color, canopy: Color, near_post: bool = true) -> Node3D:
	var bay := Node3D.new()
	bay.name = n
	bay.position = at
	parent.add_child(bay, true)
	_box(bay, "RaisedFloor", Vector3(0, -0.01, -depth * 0.38), Vector3(width, 0.10, depth * 1.24), trim.darkened(0.19), 0.89)
	_box(bay, "BackWall", Vector3(0, height * 0.5, -depth), Vector3(width, height, 0.12), trim.darkened(0.29))
	for side in [-1.0, 1.0]:
		_box(bay, "ReturnWall", Vector3(side * width * 0.5, height * 0.5, -depth * 0.52), Vector3(0.19, height, depth), trim, 0.87, Color.BLACK, 0.0, 1.0, true)
		if near_post or side < 0.0:
			_box(bay, "Pier", Vector3(side * width * 0.5, height * 0.5, 0.14), Vector3(0.22, height, 0.26), trim, 0.86, Color.BLACK, 0.0, 1.0, true)
	var roof := _box(bay, "Canopy", Vector3(0, height + 0.1, -depth * 0.39), Vector3(width + 0.42, 0.13, depth + 0.70), canopy, 0.94)
	roof.rotation_degrees.x = -6
	_box(bay, "Fascia", Vector3(0, height - 0.06, 0.48), Vector3(width + 0.20, 0.18, 0.10), canopy.darkened(0.13))
	return bay

static func catenary_lanterns(parent: Node3D, n: String, a: Vector3, b: Vector3, count: int = 5, sag: float = 0.65, lantern_color: Color = Color("ff8c42")) -> Node3D:
	var root := Node3D.new()
	root.name = n
	parent.add_child(root, true)
	var segs := count + 1
	var prev := a
	for i in range(1, segs + 1):
		var u := float(i) / float(segs)
		var pt := a.lerp(b, u)
		pt.y -= sin(u * PI) * sag
		var mid := (prev + pt) * 0.5
		var diff := pt - prev
		var rope := _box(root, "Rope_%d" % i, mid, Vector3(diff.length(), 0.025, 0.025), Color("3c3024"), 0.95)
		rope.rotation.z = atan2(diff.y, diff.x)
		if i < segs:
			_box(root, "LanternCap_%d" % i, pt + Vector3(0, -0.07, 0), Vector3(0.11, 0.035, 0.11), Color("241710"), 0.88)
			var orb := MeshInstance3D.new()
			orb.name = "LanternGlow_%d" % i
			var sm := SphereMesh.new()
			sm.radius = 0.11
			sm.height = 0.24
			sm.radial_segments = 10
			sm.rings = 6
			orb.mesh = sm
			var omat := StandardMaterial3D.new()
			omat.albedo_color = lantern_color
			omat.emission_enabled = true
			omat.emission = lantern_color
			omat.emission_energy_multiplier = 2.0
			omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			orb.material_override = omat
			orb.position = pt + Vector3(0, -0.20, 0)
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(orb, true)
			_box(root, "LanternTassel_%d" % i, pt + Vector3(0, -0.35, 0), Vector3(0.035, 0.08, 0.035), Color("8a281e"), 0.88)
		prev = pt
	return root

static func utility_wires(parent: Node3D, n: String, pole_xs: Array, top_y: float = 5.4, z: float = -0.95) -> Node3D:
	var root := Node3D.new()
	root.name = n
	parent.add_child(root, true)
	for i in range(pole_xs.size()):
		var px: float = float(pole_xs[i])
		_box(root, "Pole_%d" % i, Vector3(px, top_y * 0.5, z), Vector3(0.14, top_y, 0.14), Color("3d454a"), 0.78)
		_box(root, "CrossArm_%d" % i, Vector3(px, top_y - 0.35, z), Vector3(0.85, 0.07, 0.08), Color("4a5359"), 0.75)
		# Cantilevered modern warm-white streetlight lamp + real downward SpotLight3D pool
		_box(root, "LampArm_%d" % i, Vector3(px + 0.42, top_y - 0.12, z + 0.15), Vector3(0.88, 0.055, 0.055), Color("485258"), 0.65)
		_box(root, "LampHead_%d" % i, Vector3(px + 0.82, top_y - 0.18, z + 0.15), Vector3(0.32, 0.08, 0.16), Color("ffe4bc"), 0.2, Color("ffdfa8"), 2.4)
		var spot := SpotLight3D.new()
		spot.name = "StreetSpot_%d" % i
		spot.position = Vector3(px + 0.82, top_y - 0.24, z + 0.45)
		spot.rotation_degrees = Vector3(-76.0, 0.0, 0.0)
		spot.light_color = Color("ffcf88")
		spot.light_energy = 4.2
		spot.spot_range = 9.2
		spot.spot_angle = 42.0
		spot.spot_attenuation = 1.45
		spot.light_volumetric_fog_energy = 4.6
		spot.shadow_enabled = (i % 2 == 0)
		spot.shadow_bias = 0.03
		root.add_child(spot, true)
		if i > 0:
			var p0 := Vector3(float(pole_xs[i - 1]), top_y - 0.35, z)
			var p1 := Vector3(px, top_y - 0.35, z)
			for wire_idx in range(2):
				var y_off := -0.18 * wire_idx
				var sag := 0.55 + 0.22 * wire_idx
				var prev := p0 + Vector3(0, y_off, 0)
				for s in range(1, 7):
					var u := float(s) / 6.0
					var pt := p0.lerp(p1, u) + Vector3(0, y_off - sin(u * PI) * sag, 0)
					var d := pt - prev
					var seg := _box(root, "Wire_%d_%d_%d" % [i, wire_idx, s], (prev + pt) * 0.5, Vector3(d.length(), 0.02, 0.02), Color("1e2428"), 0.9)
					seg.rotation.z = atan2(d.y, d.x)
					prev = pt
	return root

static func volumetric_light_cone(parent: Node3D, n: String, pos: Vector3, width: float = 3.2, height: float = 4.2, col: Color = Color(1.0, 0.78, 0.44, 0.22), rot_z_deg: float = 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = n
	var q := QuadMesh.new()
	q.size = Vector2(width, height)
	node.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = LightConeShader
	mat.set_shader_parameter("cone_color", col)
	mat.set_shader_parameter("pixel_steps", 44.0)
	node.material_override = mat
	node.position = pos + Vector3(0.0, -height * 0.5, 0.0)
	node.rotation_degrees.z = rot_z_deg
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)
	return node

static func street_prop(parent: Node3D, n: String, stem: String, pos: Vector3, scale_mul: float = 0.38, flip_x: bool = false, emission_energy: float = 1.4) -> MeshInstance3D:
	return CosartKit.card(parent, n, "prop_city_life", stem, pos, Color("dad6cc"), scale_mul, emission_energy, false, false, Vector4(0.0, 0.0, 1.0, 1.0), flip_x)

static func ancient_courtyard_backdrop(parent: Node3D, n: String, x: float, z: float, scale_mul: float = 0.88, flip_x: bool = false) -> MeshInstance3D:
	return CosartKit.card(parent, n, "env_city_mid", "ancient_courtyards", Vector3(x, -0.35, z), Color("a2b6ca"), scale_mul, 1.35, false, false, Vector4(0.0, 0.0, 1.0, 1.0), flip_x)

static func modern_apartment_block(parent: Node3D, n: String, x: float, z: float, scale_mul: float = 0.96, flip_x: bool = false) -> MeshInstance3D:
	return CosartKit.card(parent, n, "env_city_mid", "modern_apartments", Vector3(x, -0.4, z), Color("b0b8c2"), scale_mul, 1.2, false, false, Vector4(0.0, 0.0, 1.0, 1.0), flip_x)

static func future_tower_cluster(parent: Node3D, n: String, x: float, z: float, scale_mul: float = 1.08, flip_x: bool = false) -> MeshInstance3D:
	return CosartKit.card(parent, n, "env_city_mid", "future_towers", Vector3(x, -0.4, z), Color("aac6d6"), scale_mul, 1.45, false, false, Vector4(0.0, 0.0, 1.0, 1.0), flip_x)

static func skybridge_led_strip(parent: Node3D, n: String, x_start: float, x_end: float, y: float, z: float, col: Color = Color("84deee")) -> MeshInstance3D:
	var cx := (x_start + x_end) * 0.5
	var w := absf(x_end - x_start)
	return _box(parent, n, Vector3(cx, y, z), Vector3(w, 0.065, 0.065), col, 0.2, col, 1.65)

static func batch2_prop(parent: Node3D, n: String, stem: String, pos: Vector3, scale_mul: float = 0.36, flip_x: bool = false, emission_energy: float = 1.6) -> MeshInstance3D:
	return CosartKit.card(parent, n, "art_gap_batch2", stem, pos, Color("dcd6c8"), scale_mul, emission_energy, true, false, Vector4(0.0, 0.0, 1.0, 1.0), flip_x)

static func pixel_halo(parent: Node3D, n: String, pos: Vector3, stem: String, size_m: float = 2.0, alpha: float = 0.85) -> MeshInstance3D:
	var tex := CosartKit.load_tex(("res:" + "//art/cosart/art_gap_batch2/").path_join(stem + ".png"))
	if tex == null:
		return null
	var node := MeshInstance3D.new()
	node.name = n
	var q := QuadMesh.new()
	q.size = Vector2(size_m, size_m)
	node.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)
	return node

static func far_mountains(parent: Node3D, n: String, stem: String, x: float, y: float, z: float, width_m: float = 96.0, tint: Color = Color("b8c6d0")) -> MeshInstance3D:
	var tex := CosartKit.load_tex(("res:" + "//art/cosart/art_gap_batch2/").path_join(stem + ".png"))
	if tex == null:
		return null
	var h_m := width_m * (float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
	var node := MeshInstance3D.new()
	node.name = n
	var q := QuadMesh.new()
	q.size = Vector2(width_m, h_m)
	node.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.position = Vector3(x, y + h_m * 0.5, z)
	node.layers = 8
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)
	return node

static func water_mist_strip(parent: Node3D, n: String, stem: String, pos: Vector3, width_m: float = 28.0, alpha: float = 0.65) -> MeshInstance3D:
	var tex := CosartKit.load_tex(("res:" + "//art/cosart/art_gap_batch2/").path_join(stem + ".png"))
	if tex == null:
		return null
	var h_m := width_m * (40.0 / 256.0)
	var node := MeshInstance3D.new()
	node.name = n
	var q := QuadMesh.new()
	q.size = Vector2(width_m, h_m)
	node.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = Vector3(1.0 / 6.0, 1.0 / 4.0, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("mist_atlas", true)
	parent.add_child(node, true)
	return node

static func foreground_post(parent: Node3D, n: String, x: float, z: float, era: String) -> Node3D:
	# Bold L1 pass-behind bokeh foreground occlusion using Batch 1 + Batch 3 formal hero frames!
	var root := Node3D.new()
	root.name = n
	root.position = Vector3(x, 0.0, z)
	parent.add_child(root, true)
	if era == "ancient":
		CosartKit.card(root, "FgRescueBoat", "art_gap_batch3", "ancient_rescue_lantern_boat", Vector3(0.0, -0.48, 0.0), Color("dcd6c4"), 0.36, 1.8, false)
		CosartKit.add_point_light(root, "FgBoatFill", Vector3(0.0, 1.15, 0.95), Color("ffd8a4"), 1.45, 5.2, false)
	elif era == "modern":
		CosartKit.card(root, "FgViaductPier", "art_gap_batch1", "modern_viaduct_pier_fg", Vector3(0.0, -0.35, 0.0), Color("6e7680"), 0.66, 0.0, false)
	else:
		CosartKit.card(root, "FgGlassFrame", "art_gap_batch1", "future_glass_balustrade_fg", Vector3(0.0, -0.35, 0.0), Color("8ba4b2"), 0.48, 1.5, true, false)
		CosartKit.card(root, "FgGlassPane", "art_gap_batch1", "future_glass_balustrade_glass", Vector3(0.0, -0.35, 0.01), Color(1.0, 1.0, 1.0, 1.0), 0.48, 0.0, false, true)
	return root

static func add_ambient_walker(parent: Node3D, n: String, idle_pose: String, move_pose: String, min_x: float, max_x: float, y: float, z: float, speed: float = 0.85, phase: float = 0.0, height_m: float = 2.02) -> MeshInstance3D:
	var start_x := lerpf(min_x, max_x, fmod(absf(sin(phase * 1.7)), 1.0))
	var sprite := CosartKit.npc(parent, n, "chr_npc_citizens", move_pose, Vector3(start_x, y, z), "", height_m, false)
	if sprite == null:
		return null
	var base := "res:" + "//art/cosart/chr_npc_citizens/"
	sprite.set_meta("walker", true)
	sprite.set_meta("min_x", min_x)
	sprite.set_meta("max_x", max_x)
	sprite.set_meta("speed", speed)
	sprite.set_meta("phase", phase)
	sprite.set_meta("ground_y", y)
	sprite.set_meta("idle_tex", base + idle_pose + ".png")
	sprite.set_meta("move_tex", base + move_pose + ".png")
	return sprite

static func street_job(actor: MeshInstance3D, asset: String, poses: Array) -> void:
	if not actor:
		return
	var paths := PackedStringArray()
	for pose in poses:
		paths.append("res://art/cosart/".path_join(asset).path_join(str(pose) + ".png"))
	actor.set_meta("street_job", paths)

static func add_sky_bird(parent: Node3D, n: String, min_x: float, max_x: float, base_y: float, z: float, speed: float = 3.2, phase: float = 0.0) -> MeshInstance3D:
	var bird := CosartKit.npc(parent, n, "chr_animal_dog_bird", "bird_wings_up", Vector3(min_x, base_y, z), "", 0.88, false)
	if bird == null:
		return null
	var base := "res:" + "//art/cosart/chr_animal_dog_bird/"
	bird.set_meta("bird", true)
	bird.set_meta("min_x", min_x)
	bird.set_meta("max_x", max_x)
	bird.set_meta("base_y", base_y)
	bird.set_meta("speed", speed)
	bird.set_meta("phase", phase)
	bird.set_meta("up_tex", base + "bird_wings_up.png")
	bird.set_meta("down_tex", base + "bird_wings_down.png")
	return bird
