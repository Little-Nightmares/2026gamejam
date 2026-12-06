extends Node3D

const Cosart := preload("res://scripts/world/cosart_kit.gd")
const Props := preload("res://scripts/cinematic/street_props_atlas.gd")
const ATLAS_COLUMNS := 4
const ATLAS_ROWS := 3
static var _gait_assets: Dictionary = {}

var _time: float = 0.0
var _walkers: Array = []
var _birds: Array = []
var _gliders: Array = []
var _steam_nodes: Array = []
var _mist_nodes: Array = []
var _jobs: Array = []
var _tex_cache: Dictionary = {}

func _exit_tree() -> void:
	_tex_cache.clear()
	_gait_assets.clear()

func _ready() -> void:
	for child in get_children():
		if child.has_meta("walker"):
			var idle := str(child.get_meta("idle_tex", ""))
			var move := str(child.get_meta("move_tex", ""))
			var direction := 1.0 if fmod(float(child.get_meta("phase", 0.0)), 2.0) < 1.0 else -1.0
			_walkers.append({
				"node": child,
				"min_x": float(child.get_meta("min_x", 0.0)),
				"max_x": float(child.get_meta("max_x", 10.0)),
				"speed": float(child.get_meta("speed", 0.85)),
				"dir": direction,
				"pause": 0.3 + fmod(float(child.get_meta("phase", 0.0)), 1.0),
				"ground": float(child.get_meta("ground_y", 0.0)),
				"lane": child.position.z,
				"velocity": 0.0,
				"distance": 0.0,
				"crossed_stop": false,
				"gait": prepare_gait(child, idle, move),
			})
		elif child.has_meta("bird"):
			_birds.append({
				"node": child,
				"min_x": float(child.get_meta("min_x", 0.0)),
				"max_x": float(child.get_meta("max_x", 60.0)),
				"base_y": float(child.get_meta("base_y", 5.5)),
				"speed": float(child.get_meta("speed", 3.2)),
				"phase": float(child.get_meta("phase", 0.0)),
				"up": _load_tex(str(child.get_meta("up_tex", ""))),
				"down": _load_tex(str(child.get_meta("down_tex", ""))),
				"flap_state": true,
			})
		elif child.has_meta("glider"):
			_gliders.append({
				"node": child,
				"min_x": float(child.get_meta("min_x", 0.0)),
				"max_x": float(child.get_meta("max_x", 100.0)),
				"speed": float(child.get_meta("speed", 6.0)),
				"base_y": child.position.y,
				"bob_amp": float(child.get_meta("bob_amp", 0.0)),
				"phase": float(child.get_meta("phase", 0.0)),
			})
		elif child.has_meta("mist_atlas"):
			_mist_nodes.append(child)
		elif child.has_meta("steam_frames"):
			var frames: Array = []
			for p in child.get_meta("steam_frames"):
				var t := _load_tex(str(p))
				if t:
					frames.append(t)
			if not frames.is_empty():
				_steam_nodes.append({"node": child, "frames": frames, "idx": 0})
	for actor in get_parent().find_children("*", "MeshInstance3D", true, false):
		if not actor.has_meta("street_job"):
			continue
		var job: PackedStringArray = actor.get_meta("street_job")
		var poses := []
		for path in job:
			var tex := _load_tex(path)
			if tex:
				poses.append([tex, _load_tex(path.get_basename() + "_normal.png")])
		if poses.size() > 1:
			var painting: Texture2D = actor.material_override.get_shader_parameter("painting")
			var ground: float = actor.position.y - Cosart.foot_center_offset(painting, actor.mesh.size.y)
			_jobs.append({"node":actor, "poses":poses, "ground":ground, "slot":-1,
				"offset": fposmod(actor.position.x, 5.4)})

static func prepare_gait(node: MeshInstance3D, idle_path: String, move_path: String) -> Dictionary:
	if not _gait_assets.has(move_path):
		var idle := Cosart.load_tex(idle_path)
		var move := Cosart.load_tex(move_path)
		var atlas_path := "res://art/city_motion/".path_join(move_path.get_file())
		var atlas_norm_path := atlas_path.get_basename() + "_normal.png"
		_gait_assets[move_path] = {"idle":idle, "move":move, "atlas":Cosart.load_tex(atlas_path),
			"atlas_normal":Cosart.load_tex(atlas_norm_path),
			"idle_normal":Cosart.load_tex(idle_path.get_basename() + "_normal.png")}
	var assets: Dictionary = _gait_assets[move_path]
	node.material_override = node.material_override.duplicate()
	var shadow := MeshInstance3D.new()
	shadow.name = "FootContact"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.75, 0.47)
	shadow.mesh = mesh
	shadow.rotation_degrees.x = -90
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.layers = 2
	shadow.material_override = Props.contact_shadow_material()
	node.add_child(shadow)
	return {"assets":assets, "frame":-2, "shadow":shadow}

static func place_gait(node: MeshInstance3D, gait: Dictionary, ground: float, distance: float, direction: float, moving: bool) -> void:
	var assets: Dictionary = gait.assets
	var height: float = node.mesh.size.y * node.scale.y
	var move_source: Texture2D = assets.move
	var idle_source: Texture2D = assets.idle
	var atlas: Texture2D = assets.atlas
	if not move_source or not idle_source:
		return
	var cycle: float = height * (0.53 if "wheelchair" in move_source.resource_path or "delegate" in move_source.resource_path else 64.0 / 192.0)
	var porter := "ancient_river_porter" in move_source.resource_path
	if porter:cycle=height*0.48
	var frame := floori(fposmod(distance, cycle) / cycle * ATLAS_COLUMNS * ATLAS_ROWS) if moving and atlas else -1
	# The porter source and every gait cell share the same 168/192 sole.
	node.position.y = ground + (height * 0.375 if porter or frame >= 0 else Cosart.foot_center_offset(idle_source, height))
	node.scale.x = absf(node.scale.x)
	var mat_dir := node.material_override as ShaderMaterial
	if mat_dir:
		mat_dir.set_shader_parameter("flip_normal_x", 1.0 if direction < 0.0 else 0.0)
	gait.shadow.position.y = (ground + 0.009 - node.position.y) / node.scale.y
	if frame == int(gait.frame):
		return
	gait.frame = frame
	var mat := node.material_override as ShaderMaterial
	if frame >= 0:
		mat.set_shader_parameter("painting", atlas)
		mat.set_shader_parameter("uv_rect", Vector4(
			float(frame % ATLAS_COLUMNS) / ATLAS_COLUMNS,
			float(floori(float(frame) / ATLAS_COLUMNS)) / ATLAS_ROWS,
			1.0 / ATLAS_COLUMNS, 1.0 / ATLAS_ROWS))
		var anorm: Texture2D = assets.get("atlas_normal", null)
		if anorm:
			mat.set_shader_parameter("relief_map", anorm)
			mat.set_shader_parameter("normal_strength", 0.85)
		else:
			mat.set_shader_parameter("normal_strength", 0.0)
			mat.set_shader_parameter("auto_bump", 0.65)
	else:
		mat.set_shader_parameter("painting", idle_source)
		mat.set_shader_parameter("uv_rect", Vector4(0, 0, 1, 1))
		mat.set_shader_parameter("relief_map", assets.idle_normal)
		mat.set_shader_parameter("normal_strength", 0.82 if assets.idle_normal else 0.0)

func _load_tex(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

func _set_painting(node: MeshInstance3D, tex: Texture2D) -> void:
	if tex == null or node == null:
		return
	var mat := node.material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter("painting", tex)

func _process(delta: float) -> void:
	_time += delta
	for w in _walkers:
		var node: MeshInstance3D = w["node"]
		if not is_instance_valid(node):
			continue
		if w["pause"] > 0.0:
			w["pause"] -= delta
			place_gait(node, w.gait, w.ground, w.distance, w.dir, false)
			continue
		var end: float = w.max_x if w.dir > 0.0 else w.min_x
		var stop: float = lerpf(w.min_x, w.max_x, 0.58)
		var approaching_stop: bool = not w.crossed_stop and (stop - node.position.x) * w.dir > 0.04
		var destination := stop if approaching_stop else end
		var remaining := absf(destination - node.position.x)
		var walking_speed := float(w.speed) * minf(1.0, sqrt(remaining / 0.48))
		w.velocity = move_toward(w.velocity, walking_speed, delta * 1.7)
		var old_position := node.position
		node.position.x = move_toward(node.position.x, destination, maxf(0.07, w.velocity) * delta)
		var segment := inverse_lerp(w.min_x, w.max_x, node.position.x)
		node.position.z = float(w.lane) + sin(segment * TAU) * 0.24
		w.distance += Vector2(node.position.x-old_position.x, node.position.z-old_position.z).length()
		place_gait(node, w.gait, w.ground, w.distance, w.dir, true)
		if absf(node.position.x - destination) < 0.03:
			w.velocity = 0.0
			w.crossed_stop = approaching_stop
			w.pause = 2.3 + fposmod(float(w.min_x), 1.4) if approaching_stop else 0.7
			if not approaching_stop:
				w.dir = -float(w.dir)

	for job in _jobs:
		var node: MeshInstance3D = job.node
		if not is_instance_valid(node):
			continue
		var cycle := fposmod(_time + float(job.offset), 5.4)
		var poses: Array = job.poses
		var slot := 0 if cycle > 2.2 else mini(poses.size() - 1, floori(cycle / (2.2 / poses.size())))
		if slot != int(job.slot):
			job.slot = slot
			var tex: Texture2D = poses[slot][0]
			_set_painting(node, tex)
			var material := node.material_override as ShaderMaterial
			var normal: Texture2D = poses[slot][1]
			material.set_shader_parameter("relief_map", normal)
			material.set_shader_parameter("normal_strength", 0.72 if normal else 0.0)
			node.position.y = float(job.ground) + Cosart.foot_center_offset(tex, node.mesh.size.y)

	for b in _birds:
		var node: MeshInstance3D = b["node"]
		if not is_instance_valid(node):
			continue
		var span: float = maxf(1.0, float(b["max_x"]) - float(b["min_x"]))
		var u := fmod((_time * float(b["speed"]) + float(b["phase"]) * 13.0), span)
		node.position.x = float(b["min_x"]) + u
		node.position.y = float(b["base_y"]) + sin(_time * 2.2 + float(b["phase"])) * 0.45
		var is_up := sin(_time * 7.5 + float(b["phase"])) >= 0.0
		if is_up != bool(b["flap_state"]):
			b["flap_state"] = is_up
			_set_painting(node, b["up"] if is_up else b["down"])

	for g in _gliders:
		var node: Node3D = g["node"]
		if not is_instance_valid(node):
			continue
		var span: float = maxf(1.0, float(g["max_x"]) - float(g["min_x"]))
		var u := fmod((_time * float(g["speed"]) + float(g["phase"]) * 19.0), span)
		node.position.x = float(g["min_x"]) + u
		if float(g["bob_amp"]) > 0.001:
			node.position.y = float(g["base_y"]) + sin(_time * 2.0 + float(g["phase"])) * float(g["bob_amp"])

	for s in _steam_nodes:
		var node: MeshInstance3D = s["node"]
		if not is_instance_valid(node):
			continue
		var frames: Array = s["frames"]
		var idx := int(floor(_time * 5.0)) % frames.size()
		if idx != int(s["idx"]):
			s["idx"] = idx
			_set_painting(node, frames[idx])

	for m in _mist_nodes:
		var node: MeshInstance3D = m
		if not is_instance_valid(node):
			continue
		var mat := node.material_override as StandardMaterial3D
		if mat:
			var frame := int(floor(_time * 2.0 + absf(node.position.x) * 0.35)) % 24
			var col := frame % 6
			var row := frame / 6
			mat.uv1_offset = Vector3(float(col) / 6.0, float(row) / 4.0, 0.0)
