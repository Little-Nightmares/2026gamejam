extends RefCounted

static var _cache: Dictionary = {}

static func banner_texture(variant: int) -> ImageTexture:
	var key := "banner_%d" % variant
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(14, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var wood := Color("#4b3526")
	var wood_hi := Color("#6b4e38")
	var palettes := [
		[Color("#7e2c26"), Color("#5c1f1b"), Color("#c89b52")], # Dark vermilion wine flag
		[Color("#2b455e"), Color("#1d3042"), Color("#bab6a2")], # Indigo dye banner
		[Color("#845d34"), Color("#5b3f22"), Color("#d6b274")], # Ochre tea flag
	]
	var pal: Array = palettes[variant % palettes.size()]
	var body: Color = pal[0]
	var shade: Color = pal[1]
	var trim: Color = pal[2]

	# Horizontal wooden crossbar + hanger loops at top.
	for x in range(1, 13):
		img.set_pixel(x, 1, wood_hi)
		img.set_pixel(x, 2, wood)
	img.set_pixel(4, 0, wood)
	img.set_pixel(9, 0, wood)

	# Cloth body with notched swallowtail bottom and subtle weathered folds.
	for y in range(3, 25):
		for x in range(3, 11):
			if y >= 22 and x >= 6 and x <= 7:
				continue
			if y == 24 and (x == 5 or x == 8):
				continue
			var col := body
			if x == 3 or x == 10 or y == 3:
				col = shade
			elif (x == 4 or x == 9) and y < 21:
				col = trim if (y == 4 or y == 20) else body
			elif y == 4 or y == 20:
				col = trim
			elif y % 5 == 0 and x > 4 and x < 9:
				col = shade
			img.set_pixel(x, y, col)

	# Stylized pixel calligraphy / emblem in the center.
	for pt in [
		Vector2i(6, 7), Vector2i(7, 7),
		Vector2i(5, 8), Vector2i(8, 8),
		Vector2i(6, 9), Vector2i(7, 9),
		Vector2i(6, 11), Vector2i(7, 11),
		Vector2i(5, 13), Vector2i(6, 13), Vector2i(7, 13), Vector2i(8, 13),
		Vector2i(6, 15), Vector2i(7, 16),
	]:
		img.set_pixel(pt.x, pt.y, trim)

	# Bottom tassels.
	for x in [3, 4, 9, 10]:
		img.set_pixel(x, 25, trim)
		img.set_pixel(x, 26, shade)

	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func banner_normal_texture() -> ImageTexture:
	if _cache.has("banner_normal"):
		return _cache["banner_normal"]
	var img := Image.create(14, 28, false, Image.FORMAT_RGB8)
	img.fill(Color(0.5, 0.5, 1.0))
	for y in range(28):
		for x in range(14):
			var nx := 0.0
			var ny := 0.0
			if y == 1:
				ny = -0.55
			elif y == 2:
				ny = 0.45
			elif y >= 3 and y <= 24 and x >= 3 and x <= 10:
				# Gentle vertical cloth folds + curved horizontal drape.
				nx = sin(float(x - 3) / 7.0 * PI * 2.0) * 0.36
				ny = sin(float(y - 3) * 0.65) * 0.24
				if x == 3:
					nx = -0.52
				elif x == 10:
					nx = 0.52
			var v := Vector3(nx, ny, 1.0).normalized()
			img.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	var tex := ImageTexture.create_from_image(img)
	_cache["banner_normal"] = tex
	return tex

static func signboard_normal_texture() -> ImageTexture:
	if _cache.has("sign_normal"):
		return _cache["sign_normal"]
	var img := Image.create(28, 10, false, Image.FORMAT_RGB8)
	img.fill(Color(0.5, 0.5, 1.0))
	for y in range(1, 9):
		for x in range(1, 27):
			var nx := 0.0
			var ny := 0.0
			if x == 1:
				nx = -0.65
			elif x == 26:
				nx = 0.65
			if y == 1:
				ny = -0.65
			elif y == 8:
				ny = 0.65
			elif y == 2:
				ny = 0.32
			elif y == 7:
				ny = -0.32
			var v := Vector3(nx, ny, 1.0).normalized()
			img.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	var tex := ImageTexture.create_from_image(img)
	_cache["sign_normal"] = tex
	return tex

static func signboard_texture(variant: int) -> ImageTexture:
	var key := "sign_%d" % variant
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(28, 10, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var frame := Color("#3d2a1e")
	var bg := Color("#231914") if variant % 2 == 0 else Color("#1c2429")
	var gold := Color("#d8a85c") if variant % 2 == 0 else Color("#c99d5e")
	for y in range(1, 9):
		for x in range(1, 27):
			var is_border := (x == 1 or x == 26 or y == 1 or y == 8)
			img.set_pixel(x, y, frame if is_border else bg)
	# Corner brass studs.
	for pt in [Vector2i(2, 2), Vector2i(25, 2), Vector2i(2, 7), Vector2i(25, 7)]:
		img.set_pixel(pt.x, pt.y, gold)
	# Three crisp pixel-glyph blocks.
	for gx in [6, 13, 20]:
		img.set_pixel(gx, 3, gold)
		img.set_pixel(gx + 1, 3, gold)
		img.set_pixel(gx - 1, 4, gold)
		img.set_pixel(gx + 1, 4, gold)
		img.set_pixel(gx, 5, gold)
		img.set_pixel(gx + 2, 5, gold)
		img.set_pixel(gx - 1, 6, gold)
		img.set_pixel(gx + 1, 6, gold)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func lantern_bracket_texture() -> ImageTexture:
	if _cache.has("bracket"):
		return _cache["bracket"]
	var img := Image.create(14, 10, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var wood := Color("#3d2c20")
	var hi := Color("#5b4432")
	for x in range(0, 12):
		img.set_pixel(x, 2, hi)
		img.set_pixel(x, 3, wood)
	for i in range(0, 6):
		img.set_pixel(1 + i, 8 - i, wood)
		img.set_pixel(2 + i, 8 - i, hi)
	for y in range(4, 9):
		img.set_pixel(11, y, wood)
	var tex := ImageTexture.create_from_image(img)
	_cache["bracket"] = tex
	return tex

static func cross_rope_texture() -> ImageTexture:
	if _cache.has("cross_rope"):
		return _cache["cross_rope"]
	var img := Image.create(48, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rope := Color("#4f4335")
	var cloth_a := Color("#6b2d28")
	var cloth_b := Color("#334857")
	for x in range(0, 48):
		var t := float(x) / 47.0
		var sag := int(round(sin(t * PI) * 4.2))
		var y := 1 + sag
		img.set_pixel(x, y, rope)
		if x % 8 == 4 and x > 4 and x < 44:
			var c := cloth_a if ((x / 8) % 2 == 0) else cloth_b
			for dy in range(1, 5):
				if y + dy < 12:
					img.set_pixel(x, y + dy, c)
					if x + 1 < 48 and dy < 4:
						img.set_pixel(x + 1, y + dy, c.darkened(0.2))
	var tex := ImageTexture.create_from_image(img)
	_cache["cross_rope"] = tex
	return tex

static func pedestrian_silhouette_texture(pose: int) -> ImageTexture:
	var key := "ped_%d" % pose
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(14, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dark := Color("#1a2329")
	var coat := Color("#26323a")
	var rim := Color("#415460")
	# Straw hat / head.
	for x in range(4, 10):
		img.set_pixel(x, 3, rim if x == 6 or x == 7 else dark)
	for x in range(3, 11):
		img.set_pixel(x, 4, dark)
	for y in range(5, 8):
		for x in range(5, 9):
			img.set_pixel(x, y, dark)
	# Shoulders & long robe.
	for y in range(8, 22):
		var half := 3 if y < 14 else 4
		for x in range(7 - half, 7 + half):
			var c := coat if (x == 7 - half or x == 6 + half) else dark
			if y == 8 and (x == 5 or x == 8):
				c = rim
			img.set_pixel(x, y, c)
	# Legs (two subtle stride poses).
	var l_off := -1 if pose % 2 == 0 else 0
	var r_off := 1 if pose % 2 == 0 else 0
	for y in range(22, 27):
		img.set_pixel(5 + l_off, y, dark)
		img.set_pixel(6 + l_off, y, dark)
		img.set_pixel(8 + r_off, y, dark)
		img.set_pixel(9 + r_off, y, dark)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func contact_shadow_material() -> ShaderMaterial:
	if _cache.has("contact_shadow_mat"):
		return _cache["contact_shadow_mat"]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float opacity = 0.56;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r = length(d * vec2(1.0, 1.35));
	float a = (1.0 - smoothstep(0.18, 0.96, r)) * opacity;
	ALBEDO = vec3(0.02, 0.03, 0.04);
	ALPHA = a;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_cache["contact_shadow_mat"] = mat
	return mat
