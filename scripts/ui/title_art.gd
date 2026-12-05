extends Control
# True Incompressible 4-Pass Navier-Stokes (Vel -> Div -> 4x Pressure Jacobi -> GradSub)
# + 1024x512 3-Phase Suminagashi (墨流し) Ink Sea + Physical Ink Splatter Droplets + Title Soundscape.

const VEL_SHADER := preload("res://shaders/ui/ink_sim_velocity.gdshader")
const DIV_SHADER := preload("res://shaders/ui/ink_sim_divergence.gdshader")
const PRES_SHADER := preload("res://shaders/ui/ink_sim_pressure.gdshader")
const GRAD_SHADER := preload("res://shaders/ui/ink_sim_gradsub.gdshader")
const DYE_SHADER := preload("res://shaders/ui/ink_sim_dye.gdshader")

const VEL_SIZE := Vector2i(384, 192)
const PRES_SIZE := Vector2i(256, 128)
const DYE_SIZE := Vector2i(1024, 512)
const JACOBI_ITERS := 4

var era := "ancient"
var live := false
var elapsed := 0.0
var title_music: AudioStreamPlayer
var title_river: AudioStreamPlayer
var material_bg: ShaderMaterial
var _audio_fade: Tween
var _open_tween: Tween
var _parallax := Vector2.ZERO
var _ambience_mix := 0.0

# Chained Incompressible Navier-Stokes GPU SubViewports
var _vel_adv_vp: SubViewport
var _vel_adv_mat: ShaderMaterial
var _div_vp: SubViewport
var _div_mat: ShaderMaterial
var _pres_vps: Array[SubViewport] = []
var _pres_mats: Array[ShaderMaterial] = []
var _vel_proj_vps: Array[SubViewport] = []
var _vel_proj_mats: Array[ShaderMaterial] = []
var _ink_vps: Array[SubViewport] = []
var _ink_mats: Array[ShaderMaterial] = []

var _ping := false
var _sim_frame := 0
var _prev_mouse_uv := Vector2(-1.0, -1.0)
var _cycle_timer := 0.0
var _cycle_idx := 0

# Physical flying ink splatter droplets (ballistic splash -> bleed onto Xuan paper!)
var _droplets: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material_bg = get_parent().get_node("InkCanvas").material
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func era_for_map(map_id: String) -> String:
	if map_id == "future": return "future"
	if map_id in ["modern", "ferry_deck"]: return "modern"
	return "ancient"

func configure_for_map(map_id: String) -> void:
	var next_era := era_for_map(map_id)
	material_bg.set_shader_parameter("era_theme", ["ancient", "modern", "future"].find(next_era))
	if live and era == next_era: return
	teardown()
	era = next_era
	if DisplayServer.get_name() == "headless":
		material_bg.set_shader_parameter("open_progress", 1.0)
		return
	live = true
	elapsed = 0.0
	_sim_frame = 0
	_ping = false
	_cycle_timer = 0.0
	_cycle_idx = 0
	_prev_mouse_uv = Vector2(-1.0, -1.0)
	_seed_splatter_droplets()
	_build_fluid_pipeline()
	material_bg.set_shader_parameter("open_progress", 0.0)
	_open_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_open_tween.tween_method(func(v: float): material_bg.set_shader_parameter("open_progress", v), 0.0, 1.0, 2.8)
	title_music = _player("TitleMusic", &"Music", "res://audio/bgm/ancient_watergate_night_guqin.wav", -80)
	title_river = _player("TitleRiver", &"Ambience", "res://audio/ambience/ancient_river_night.wav", -80)
	_audio_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_audio_fade.tween_method(_set_ambience_mix,0.0,1.0,1.2)

func _seed_splatter_droplets() -> void:
	_droplets.clear()
	# Deterministic artistic splatter droplets launched during the opening brush flick
	var seeds := [
		[0.10, Vector2(0.56, 0.36), Vector2(-0.18, -0.14), 3.6, 0.72, 0],
		[0.14, Vector2(0.62, 0.32), Vector2(0.24, -0.18), 2.8, 0.65, 1],
		[0.20, Vector2(0.72, 0.42), Vector2(0.19, 0.12), 4.2, 0.78, 0],
		[0.34, Vector2(0.80, 0.34), Vector2(-0.22, -0.12), 3.1, 0.68, 1],
		[0.48, Vector2(0.76, 0.44), Vector2(-0.26, 0.08), 3.8, 0.75, 0],
		[0.56, Vector2(0.66, 0.50), Vector2(0.16, -0.20), 2.5, 0.60, 2],
		[0.68, Vector2(0.54, 0.58), Vector2(-0.14, -0.12), 3.2, 0.70, 0],
		[0.82, Vector2(0.84, 0.54), Vector2(0.10, -0.16), 2.9, 0.64, 1],
		[0.95, Vector2(0.62, 0.60), Vector2(-0.16, -0.10), 2.4, 0.58, 2],
		[1.08, Vector2(0.74, 0.28), Vector2(0.14, -0.09), 3.4, 0.72, 0],
	]
	for d in seeds:
		_droplets.append({
			"spawn_t": float(d[0]),
			"pos": d[1],
			"vel": d[2],
			"rad": float(d[3]),
			"life": float(d[4]),
			"age": 0.0,
			"kind": int(d[5]), # 0=sumi, 1=celadon, 2=gold
			"landed": false,
		})

func _build_fluid_pipeline() -> void:
	var vel_texel := Vector2(1.0 / float(VEL_SIZE.x), 1.0 / float(VEL_SIZE.y))
	var pres_texel := Vector2(1.0 / float(PRES_SIZE.x), 1.0 / float(PRES_SIZE.y))
	var dye_texel := Vector2(1.0 / float(DYE_SIZE.x), 1.0 / float(DYE_SIZE.y))

	# 1. Advect + Vorticity intermediate velocity VP
	_vel_adv_vp = _make_sim_vp("VelAdvVP", VEL_SIZE, VEL_SHADER, vel_texel)
	_vel_adv_mat = (_vel_adv_vp.get_child(0) as ColorRect).material as ShaderMaterial

	# 2. Divergence VP (reads VelAdvVP)
	_div_vp = _make_sim_vp("DivVP", PRES_SIZE, DIV_SHADER, pres_texel)
	_div_mat = (_div_vp.get_child(0) as ColorRect).material as ShaderMaterial
	_div_mat.set_shader_parameter("vel_tex", _vel_adv_vp.get_texture())

	# 3. 4x Chained Pressure Poisson Jacobi VPs (executes 4 true pressure iterations per frame!)
	for i in range(JACOBI_ITERS):
		var pvp := _make_sim_vp("PresVP_%d" % i, PRES_SIZE, PRES_SHADER, pres_texel)
		var pmat := (pvp.get_child(0) as ColorRect).material as ShaderMaterial
		pmat.set_shader_parameter("div_tex", _div_vp.get_texture())
		_pres_vps.append(pvp)
		_pres_mats.append(pmat)

	# 4. Ping-Pong Projected Divergence-Free Velocity VPs (reads VelAdvVP & PresVP_last)
	for i in range(2):
		var vvp := _make_sim_vp("VelProjVP_%d" % i, VEL_SIZE, GRAD_SHADER, vel_texel)
		var vmat := (vvp.get_child(0) as ColorRect).material as ShaderMaterial
		vmat.set_shader_parameter("vel_tex", _vel_adv_vp.get_texture())
		vmat.set_shader_parameter("pres_tex", _pres_vps[JACOBI_ITERS - 1].get_texture())
		_vel_proj_vps.append(vvp)
		_vel_proj_mats.append(vmat)

	# 5. High-Res 1024x512 Ping-Pong Suminagashi Ink VPs
	for i in range(2):
		var ivp := _make_sim_vp("InkVP_%d" % i, DYE_SIZE, DYE_SHADER, dye_texel)
		_ink_vps.append(ivp)
		_ink_mats.append((ivp.get_child(0) as ColorRect).material as ShaderMaterial)

	material_bg.set_shader_parameter("ink_sim_tex", _ink_vps[0].get_texture())
	material_bg.set_shader_parameter("vel_sim_tex", _vel_proj_vps[0].get_texture())

func _make_sim_vp(vp_name: String, sz: Vector2i, sh: Shader, texel: Vector2) -> SubViewport:
	var vp := SubViewport.new()
	vp.name = vp_name
	vp.size = sz
	vp.disable_3d = true
	vp.use_hdr_2d = true
	vp.transparent_bg = false
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var rect := ColorRect.new()
	rect.size = Vector2(sz)
	rect.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("texel", texel)
	rect.material = mat
	vp.add_child(rect)
	add_child(vp)
	return vp

func _player(label: String, bus: StringName, path: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = label
	player.bus = bus
	player.stream = load(path)
	player.volume_db = volume
	add_child(player)
	player.play()
	return player

func _compute_splats(delta: float) -> Dictionary:
	# Dual simultaneous splats: splat0 = bold sumi ink jet, splat1 = contrasting celadon/gold ribbon or mouse brush!
	var p0 := Vector2(-1.0, -1.0); var v0 := Vector2.ZERO; var r0 := 0.05; var s0 := 0.0; var pig0 := Vector4.ZERO
	var p1 := Vector2(-1.0, -1.0); var v1 := Vector2.ZERO; var r1 := 0.04; var s1 := 0.0; var pig1 := Vector4.ZERO

	# 1. Grand Opposing Suminagashi Opening Jets (0.04s .. 1.65s) — Pure Pine-Soot + Huāqīng Indigo + Clean-Water Mist Carve
	if elapsed >= 0.04 and elapsed < 0.48:
		var u := (elapsed - 0.04) / 0.44
		# Primary sweeping Pine-Soot diagonal surge from upper-center-right
		p0 = Vector2(0.48, 0.24).lerp(Vector2(0.80, 0.58), u)
		v0 = Vector2(0.88, 0.50)
		r0 = lerpf(0.064, 0.040, u)
		s0 = 1.22
		pig0 = Vector4(0.48, 0.12, 0.02, 0.68)
		# Simultaneous counter-jet of Huāqīng Indigo + Clean-Water Mist Carve from far right!
		p1 = Vector2(0.94, 0.28).lerp(Vector2(0.64, 0.52), u)
		v1 = Vector2(-0.90, 0.40)
		r1 = lerpf(0.058, 0.036, u)
		s1 = 1.20
		pig1 = Vector4(0.14, 0.42, 0.24, 0.66)
	elif elapsed >= 0.50 and elapsed < 1.02:
		var u := (elapsed - 0.50) / 0.52
		# Sweeping horizontal ink sea along Yongchang Fort foundation & arch
		p0 = Vector2(0.44, 0.64).lerp(Vector2(0.92, 0.58), u)
		v0 = Vector2(0.84, -0.26)
		r0 = 0.054
		s0 = 1.10
		pig0 = Vector4(0.42, 0.18, 0.02, 0.60)
		# High curling sumi + indigo + mist plume sweeping across upper-right sky
		p1 = Vector2(0.90, 0.52).lerp(Vector2(0.54, 0.24), u)
		v1 = Vector2(-0.76, -0.42)
		r1 = 0.044
		s1 = 1.04
		pig1 = Vector4(0.18, 0.34, 0.26, 0.58)
	elif elapsed >= 1.05 and elapsed < 1.55:
		var u := (elapsed - 1.05) / 0.50
		# Swirling vortex kick around the watergate crown
		var ang := u * TAU * 0.65
		p0 = Vector2(0.68, 0.46) + Vector2(cos(ang) * 0.16, sin(ang) * 0.13)
		v0 = Vector2(-sin(ang), cos(ang)) * 0.80
		r0 = 0.042
		s0 = 0.94
		pig0 = Vector4(0.30, 0.22, 0.04, 0.50)
		# Clean-water mist ribbon carving luminous paper breath near the arch
		p1 = Vector2(0.58, 0.62).lerp(Vector2(0.78, 0.42), u)
		v1 = Vector2(0.52, -0.42)
		r1 = 0.026
		s1 = 0.84
		pig1 = Vector4(0.08, 0.14, 0.34, 0.46)
	else:
		# 2. Recurring ink splashes with a pause for the existing wash to disperse.
		_cycle_timer += delta
		if _cycle_timer >= 3.2:
			_cycle_timer = 0.0
			_cycle_idx = (_cycle_idx + 1) % 4
		if _cycle_timer < 0.58:
			var u := _cycle_timer / 0.58
			var w := sin(u * PI)
			var scripts := [
				[Vector2(0.46, 0.56), Vector2(0.82, 0.38), Vector2(0.76, -0.30), Vector4(0.32, 0.14, 0.02, 0.48),
				 Vector2(0.90, 0.28), Vector2(0.62, 0.58), Vector2(-0.70, 0.42), Vector4(0.12, 0.30, 0.22, 0.46)],
				[Vector2(0.90, 0.58), Vector2(0.50, 0.48), Vector2(-0.80, -0.18), Vector4(0.28, 0.18, 0.02, 0.48),
				 Vector2(0.52, 0.26), Vector2(0.78, 0.54), Vector2(0.66, 0.40), Vector4(0.14, 0.26, 0.24, 0.44)],
				[Vector2(0.50, 0.26), Vector2(0.86, 0.60), Vector2(0.72, 0.46), Vector4(0.30, 0.14, 0.02, 0.50),
				 Vector2(0.86, 0.64), Vector2(0.56, 0.36), Vector2(-0.64, -0.46), Vector4(0.12, 0.28, 0.22, 0.46)],
				[Vector2(0.80, 0.66), Vector2(0.48, 0.56), Vector2(-0.72, -0.22), Vector4(0.24, 0.22, 0.04, 0.52),
				 Vector2(0.56, 0.60), Vector2(0.84, 0.36), Vector2(0.60, -0.40), Vector4(0.10, 0.18, 0.28, 0.44)],
			]
			var sc: Array = scripts[_cycle_idx]
			p0 = (sc[0] as Vector2).lerp(sc[1] as Vector2, u); v0 = sc[2]; r0 = 0.052; s0 = 0.92 * w; pig0 = (sc[3] as Vector4) * w
			p1 = (sc[4] as Vector2).lerp(sc[5] as Vector2, u); v1 = sc[6]; r1 = 0.044; s1 = 0.88 * w; pig1 = (sc[7] as Vector4) * w

	# 3. Interactive Real-Time Mouse Ink Stirring (overrides splat1 when moving across right painting area!)
	var m_uv := (get_local_mouse_position() / size.max(Vector2.ONE)).clamp(Vector2.ZERO, Vector2.ONE)
	if _prev_mouse_uv.x >= 0.0 and m_uv.x > 0.30 and m_uv.y > 0.04 and m_uv.y < 0.90:
		var m_delta := m_uv - _prev_mouse_uv
		var m_speed := m_delta.length() / maxf(delta, 0.004)
		if m_speed > 0.06:
			p1 = m_uv
			v1 = (m_delta / maxf(delta, 0.004)).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0)) * 1.15
			r1 = 0.042
			s1 = clampf(m_speed * 0.85, 0.45, 1.35)
			pig1 = Vector4(0.14, 0.22, 0.10, 0.42)
	_prev_mouse_uv = m_uv

	return {"p0": p0, "v0": v0, "r0": r0, "s0": s0, "pig0": pig0,
			"p1": p1, "v1": v1, "r1": r1, "s1": s1, "pig1": pig1}

func _step_fluid(delta: float) -> void:
	if _vel_proj_vps.size() < 2 or _ink_vps.size() < 2: return
	var dt_c := clampf(delta, 0.005, 0.030)

	if _sim_frame < 2:
		var idx := _sim_frame
		_vel_adv_mat.set_shader_parameter("init_clear", 1.0)
		_vel_adv_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		for i in range(JACOBI_ITERS):
			_pres_mats[i].set_shader_parameter("init_clear", 1.0)
			_pres_vps[i].render_target_update_mode = SubViewport.UPDATE_ONCE
		_vel_proj_vps[idx].render_target_update_mode = SubViewport.UPDATE_ONCE
		_ink_mats[idx].set_shader_parameter("init_clear", 1.0)
		_ink_vps[idx].render_target_update_mode = SubViewport.UPDATE_ONCE
		_sim_frame += 1
		return

	var src := 0 if _ping else 1
	var dst := 1 if _ping else 0
	var sp := _compute_splats(dt_c)

	# Pass 1: Advect + Vorticity + Dual Force Splat -> VelAdvVP
	_vel_adv_mat.set_shader_parameter("init_clear", 0.0)
	_vel_adv_mat.set_shader_parameter("prev_vel", _vel_proj_vps[src].get_texture())
	_vel_adv_mat.set_shader_parameter("dt", dt_c)
	_vel_adv_mat.set_shader_parameter("splat0_pos", sp.p0)
	_vel_adv_mat.set_shader_parameter("splat0_vel", sp.v0)
	_vel_adv_mat.set_shader_parameter("splat0_rad", sp.r0)
	_vel_adv_mat.set_shader_parameter("splat0_str", sp.s0)
	_vel_adv_mat.set_shader_parameter("splat1_pos", sp.p1)
	_vel_adv_mat.set_shader_parameter("splat1_vel", sp.v1)
	_vel_adv_mat.set_shader_parameter("splat1_rad", sp.r1)
	_vel_adv_mat.set_shader_parameter("splat1_str", sp.s1)
	_vel_adv_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	# Pass 2: Divergence of VelAdvVP -> DivVP
	_div_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	# Pass 3: 4 Chained Pressure Poisson Jacobi Iterations -> PresVP_0..3
	for i in range(JACOBI_ITERS):
		_pres_mats[i].set_shader_parameter("init_clear", 0.0)
		var prev_p_tex := _pres_vps[JACOBI_ITERS - 1].get_texture() if i == 0 else _pres_vps[i - 1].get_texture()
		_pres_mats[i].set_shader_parameter("prev_pres", prev_p_tex)
		_pres_vps[i].render_target_update_mode = SubViewport.UPDATE_ONCE

	# Pass 4: Subtract Pressure Gradient -> VelProjVP[dst] (True Divergence-Free Velocity!)
	_vel_proj_vps[dst].render_target_update_mode = SubViewport.UPDATE_ONCE

	# Pass 5: 1024x512 Suminagashi 3-Phase Pigment Advection -> InkVP[dst]
	var im := _ink_mats[dst]
	im.set_shader_parameter("init_clear", 0.0)
	im.set_shader_parameter("prev_ink", _ink_vps[src].get_texture())
	im.set_shader_parameter("vel_tex", _vel_proj_vps[src].get_texture())
	im.set_shader_parameter("dt", dt_c)
	im.set_shader_parameter("splat0_pos", sp.p0)
	im.set_shader_parameter("splat0_rad", sp.r0)
	im.set_shader_parameter("splat0_pigment", sp.pig0)
	im.set_shader_parameter("splat1_pos", sp.p1)
	im.set_shader_parameter("splat1_rad", sp.r1)
	im.set_shader_parameter("splat1_pigment", sp.pig1)
	_ink_vps[dst].render_target_update_mode = SubViewport.UPDATE_ONCE

	material_bg.set_shader_parameter("ink_sim_tex", _ink_vps[dst].get_texture())
	material_bg.set_shader_parameter("vel_sim_tex", _vel_proj_vps[dst].get_texture())
	_ping = not _ping
	_sim_frame += 1

func _process(delta: float) -> void:
	if not live: return
	elapsed += delta
	var norm := (get_local_mouse_position() / size.max(Vector2.ONE) - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	var pixel_bound := Vector2(12.0,12.0) / size.max(Vector2.ONE)
	_parallax = _parallax.lerp(norm * pixel_bound, 1.0 - exp(-delta * 4.0))
	material_bg.set_shader_parameter("parallax", _parallax)
	_step_fluid(delta)
	for d in _droplets:
		if elapsed >= d.spawn_t and not d.landed:
			d.age += delta
			d.pos += d.vel * delta
			d.vel.y += 0.22 * delta
			d.vel *= exp(-delta * 2.4)
			if d.age >= d.life:
				d.landed = true
	queue_redraw()

func _draw() -> void:
	if not live: return
	var px_off := _parallax * size * 0.85

	# 1. Physical ballistic ink splatter droplets (pure sumi-e pine-soot, slate-indigo & muted ink — zero yellow!)
	for d in _droplets:
		if elapsed < d.spawn_t: continue
		var p: Vector2 = d.pos * size - px_off * 0.45
		var t_a := clampf(d.age / maxf(0.01, d.life), 0.0, 1.0)
		var r: float = d.rad * (0.7 + 0.55 * t_a) * (size.y / 960.0)
		var base_c := Color(0.09, 0.11, 0.13, 0.66) if d.kind == 0 else (Color(0.18, 0.28, 0.33, 0.54) if d.kind == 1 else Color(0.32, 0.36, 0.38, 0.46))
		draw_circle(p, r * 1.9, Color(base_c.r, base_c.g, base_c.b, base_c.a * 0.16))
		draw_circle(p, r, base_c)

	# 2. Subtle drifting sumi ink specks & pale misty motes (zero yellow!)
	for index in range(18):
		var k := float(index)
		var speed := 0.022 + fmod(k, 4.0) * 0.008
		var prog := fposmod(k * 0.137 + elapsed * speed, 1.0)
		var x := 0.40 + fposmod(k * 0.083 + sin(elapsed * 0.65 + k) * 0.018 + prog * 0.06, 0.54)
		var y := 0.10 + prog * 0.71
		var alpha := sin(prog * PI) * (0.29 if index % 3 == 0 else 0.15)
		var r := 1.3 + fmod(k, 3.0) * 0.65
		var pos := Vector2(x, y) * size - px_off * (0.35 + fmod(k, 3.0) * 0.25)
		if index % 4 == 0:
			var slate := Color(0.20, 0.30, 0.34, alpha)
			draw_circle(pos, r * 2.0, Color(slate.r, slate.g, slate.b, alpha * 0.18))
			draw_circle(pos, r, slate)
		else:
			draw_circle(pos, r * 0.85, Color(0.14, 0.17, 0.19, alpha))

	# 3. Three minimalist sumi-e ink swallows gliding gracefully across the upper-right sky
	for b in range(3):
		var bf := float(b)
		var cycle := fposmod(elapsed * (0.042 + bf * 0.007) + bf * 0.34, 1.0)
		var bx := lerpf(0.96, 0.38, cycle)
		var by := 0.18 + bf * 0.072 + sin(elapsed * 1.1 + bf * 2.1) * 0.018
		var fade := sin(cycle * PI) * 0.74
		if fade <= 0.02: continue
		var wing := sin(elapsed * (4.8 + bf * 0.6) + bf * 1.7)
		var s := (8.5 - bf * 1.4) * (size.y / 960.0)
		var center := Vector2(bx, by) * size - px_off * (0.8 - bf * 0.18)
		var c := Color(0.13, 0.16, 0.18, fade)
		var l_tip := center + Vector2(-s, -s * 0.45 * wing - s * 0.12)
		var r_tip := center + Vector2(s, -s * 0.42 * wing - s * 0.10)
		var l_mid := center + Vector2(-s * 0.45, -s * 0.28 * wing - s * 0.18)
		var r_mid := center + Vector2(s * 0.45, -s * 0.26 * wing - s * 0.16)
		draw_polyline(PackedVector2Array([l_tip, l_mid, center, r_mid, r_tip]), c, 1.6, true)

func _set_ambience_mix(mix:float) -> void:
	_ambience_mix = mix
	var attenuation := linear_to_db(maxf(0.0001,mix))
	title_music.volume_db = -5.0 + attenuation
	title_river.volume_db = -14.0 + attenuation

func fade_out(duration:float) -> void:
	if not live: return
	if _audio_fade: _audio_fade.kill()
	_audio_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_audio_fade.tween_method(_set_ambience_mix,_ambience_mix,0.0,duration)

func teardown() -> void:
	live = false
	if _open_tween: _open_tween.kill()
	if _audio_fade: _audio_fade.kill()
	if material_bg:
		material_bg.set_shader_parameter("ink_sim_tex", null)
		material_bg.set_shader_parameter("vel_sim_tex", null)
	if is_instance_valid(_vel_adv_mat): _vel_adv_mat.set_shader_parameter("prev_vel", null)
	if is_instance_valid(_div_mat): _div_mat.set_shader_parameter("vel_tex", null)
	for m in _pres_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("prev_pres", null)
			m.set_shader_parameter("div_tex", null)
	for m in _vel_proj_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("vel_tex", null)
			m.set_shader_parameter("pres_tex", null)
	for m in _ink_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("prev_ink", null)
			m.set_shader_parameter("vel_tex", null)
	var all_vps: Array = []
	if is_instance_valid(_vel_adv_vp): all_vps.append(_vel_adv_vp)
	if is_instance_valid(_div_vp): all_vps.append(_div_vp)
	all_vps.append_array(_pres_vps)
	all_vps.append_array(_vel_proj_vps)
	all_vps.append_array(_ink_vps)
	for vp in all_vps:
		if is_instance_valid(vp):
			remove_child(vp)
			vp.queue_free()
	_vel_adv_vp = null; _vel_adv_mat = null
	_div_vp = null; _div_mat = null
	_pres_vps.clear(); _pres_mats.clear()
	_vel_proj_vps.clear(); _vel_proj_mats.clear()
	_ink_vps.clear(); _ink_mats.clear()
	_droplets.clear()
	for player in [title_music, title_river]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
			remove_child(player)
			player.queue_free()
	title_music = null
	title_river = null
	queue_redraw()

func _exit_tree() -> void:
	teardown()
