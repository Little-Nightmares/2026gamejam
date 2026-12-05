extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
var stage: Stage
const SITE := Vector3(31.25, 0, -0.50)
const ASSET := "mg_01_pancake_griddle"
const ORDERS := [
	{"id": "golden", "quote": "阿秀：看饼边，泛黄了再翻。两面金黄就装盘。", "label": "金黄", "heat": Vector2(0.52, 0.79)},
	{"id": "soft", "quote": "食客：给老人吃，烙软些。", "label": "软些", "heat": Vector2(0.34, 0.61)},
	{"id": "toasted", "quote": "食客：我这张要带点焦香。", "label": "焦香", "heat": Vector2(0.63, 1.09)},
]
static var sizzle_loop: AudioStreamWAV
var game
var pans: Array[Dictionary] = []
var batch: Array[Dictionary] = []
var records: Array[Dictionary] = []
var focus := 0
var rate := 0.25
var orders: Array
var served_note := ""
var vendor: String
var note_time := 0.0
var sizzle: AudioStreamPlayer
var reaction := ""
var compatibility_score := 0
var dragging := -1
var mouse_pan := -1
var pointer := Vector2.ZERO
var press_point := Vector2.ZERO
var age := 0.0
var plated_heat := [0.0, 0.0]
var first_heat := 0.0

func _init(chapter, settings := {}) -> void:
	game = chapter
	stage = Stage.open(chapter, self, settings.get("title", "烙麦饼"), "看饼色，听油响", settings.get("era", "ancient"))
	rate = float(settings.get("heat_rate", 0.25))
	orders = settings.get("orders", ORDERS)
	vendor = settings.get("vendor", "阿秀")
	_add_pan(0)
	sizzle = AudioStreamPlayer.new()
	sizzle.bus = &"SFX"
	sizzle.volume_db = -30.0
	sizzle.stream = _sizzle()
	game.sound.add_child(sizzle)
	sizzle.play()

func _add_pan(order: int) -> void:
	pans.append({"heat": [0.0, 0.0], "side": 0, "rest": 0.0, "flip": 0.0, "order": order, "served": false})

func tick(delta: float) -> void:
	age += delta
	var sizzle_heat := 0.0
	note_time = maxf(0.0, note_time - delta)
	for i in range(pans.size()):
		var pan := pans[i]
		if pan.served:
			continue
		var on_heat: bool = pan.rest <= 0.0
		pan.rest = maxf(0.0, pan.rest - delta)
		pan.flip = maxf(0.0, pan.flip - delta * 4.0)
		var gained := _heat_delta(i, pan, delta, on_heat)
		pan.heat[pan.side] = minf(1.5, pan.heat[pan.side] + gained)
		if on_heat or gained > 0.0:
			sizzle_heat = maxf(sizzle_heat, pan.heat[pan.side])
	sizzle.pitch_scale = lerpf(0.61, 1.46, clampf(sizzle_heat, 0, 1))
	sizzle.volume_db = lerpf(-35, -15, smoothstep(0.03, 1.0, sizzle_heat))

func _heat_delta(index: int, _pan: Dictionary, delta: float, on_heat: bool) -> float:
	return delta * rate * (1.0 if index == 0 else 1.13) if on_heat else 0.0

func pan_points() -> Array:
	return Closeups.PANS

func plate_points() -> Array:
	return Closeups.PLATES

func draw_stage(view: Stage) -> void:
	Closeups.bread(view, self)
func input(event: InputEvent) -> bool:
	var action := 0
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_A, KEY_LEFT, KEY_1: select(0)
			KEY_D, KEY_RIGHT, KEY_2: select(1)
			KEY_SPACE: action = 1
			KEY_W, KEY_F: action = 2
			KEY_ENTER, KEY_KP_ENTER: action = 3
	elif event is InputEventMouseMotion and mouse_pan >= 0:
		pointer = stage.local_point(event).clamp(Stage.ART.position + Vector2(49, 48), Stage.ART.end - Vector2(49, 48))
		if pointer.distance_to(press_point) > 14.0:
			dragging = mouse_pan
	elif event is InputEventMouseButton:
		var point := stage.local_point(event)
		var pot: int = Closeups.nearest(point, pan_points(), 103)
		var plate := -1
		for i in range(pans.size()):
			if Closeups.art_box(plate_points()[i], Vector2(104, 78)).has_point(point):
				plate = i
				break
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and select(pot):
			action = 2
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if select(plate):
					action = 3
				elif select(pot):
					press_point = point
					mouse_pan = pot
			elif mouse_pan >= 0:
				if dragging >= 0 and plate == mouse_pan and select(mouse_pan):
					action = 3
				elif dragging < 0 and select(mouse_pan):
					action = 1
				mouse_pan = -1
				dragging = -1
	var pan := pans[focus]
	match action:
		1:
			if pan.flip <= 0.0:
				pan.side = 1 - pan.side
				pan.flip = 1.0
				game.sound.cue("pancake_flip", 0.04)
		2:
			pan.rest = 1.25
		3:
			return _serve(pan)
	return false

func select(index: int) -> bool:
	if index < 0 or index >= pans.size() or pans[index].served:
		return false
	focus = index
	return true

func _serve(pan: Dictionary) -> bool:
	var a: float = pan.heat[0]
	var b: float = pan.heat[1]
	if minf(a,b)<0.45:
		served_note="面饼还没烙熟，再等等或先翻面。"
		note_time=1.6
		return false
	var burn := maxf(_burn(a), _burn(b))
	var doneness := clampf(minf(a, b) / 0.70, 0.0, 1.0)
	var order: Dictionary = orders[pan.order]
	var wanted: Vector2 = order.heat
	var matched := minf(a, b) >= wanted.x and maxf(a, b) <= wanted.y
	batch.append({"side_a_burn": _burn(a), "side_b_burn": _burn(b), "is_undercooked": minf(a, b) < 0.34,
		"doneness": doneness, "order_id": order.id, "order_met": matched})
	records.append({"doneness": doneness, "burn_level": burn, "visual_seed": randi()})
	plated_heat[focus] = record_heat(records[-1])
	pan.served = true
	if batch.size() == 2:
		served_note = "食客：火候正合我口味。" if matched else "%s：这张有自己的火候，也盛上吧。" % vendor
		note_time = 1.4
	if batch.size() == 1:
		first_heat = plated_heat[focus]
		pan.heat = [0.0, 0.0]
		pan.side = 0
		pan.rest = 0.0
		pan.flip = 0.0
		pan.order = 1
		pan.served = false
		_add_pan(2)
		return false
	if batch.size() == 2:
		select(1 - focus)
		return false
	_settle()
	return true

func make_trace(prior: Dictionary) -> Dictionary:
	if records.is_empty():return prior
	var best: Dictionary = prior.get("best_record", records[0])
	for record in records:
		if _quality(record) > _quality(best):
			best = record
	return {
		"saved_count": mini(2147483647, int(prior.get("saved_count", 0)) + batch.size()),
		"best_record": best, "latest_batch": batch.slice(maxi(0,batch.size()-3)),
	}

func _settle() -> void:
	var last := records[-1]
	compatibility_score = 2 if last.doneness >= 0.75 and last.burn_level < 0.24 else (1 if last.doneness >= 0.48 else 0)
	if last.burn_level > 0.44:
		reaction = "%s：这张边上有点焦，掰掉焦边就能吃。" % vendor
	elif last.doneness < 0.75:
		reaction = "%s：这张烙得软，我先盛着，趁热吃。" % vendor
	else:
		reaction = "%s：闻着有焦香，里头还软。留一张等会儿吃。" % vendor

func cancel() -> void:
	if is_instance_valid(stage):
		stage.close()
	if is_instance_valid(sizzle):
		sizzle.stop()
		sizzle.queue_free()

static func _burn(heat: float) -> float:
	return clampf((heat - 0.69) / 0.81, 0.0, 1.0)

static func _quality(record: Dictionary) -> float:
	return float(record.doneness) - float(record.burn_level) * 1.10

static func record_heat(record: Dictionary) -> float:
	if float(record.burn_level) > 0.04:
		return 0.69 + 0.81 * float(record.burn_level)
	return 0.70 * float(record.doneness)

static func piece_heat(piece: Dictionary) -> float:
	var burn := maxf(piece.side_a_burn, piece.side_b_burn)
	return record_heat({"burn_level":burn, "doneness":piece.get("doneness", 0.36 if piece.is_undercooked else 0.86)})

static func paint_bread(activity_world, dough: MeshInstance3D, heat: float) -> void:
	var stem := "pancake_raw" if heat < 0.39 else ("pancake_golden" if heat < 0.84 else "pancake_scorched")
	activity_world.paint(dough, ASSET, stem)
	var tint := Color("f7edcf").lerp(Color("edcc83"), smoothstep(0.05, 0.38, heat))
	if heat >= 0.39:
		tint = Color("ffe9b4").lerp(Color("825449"), smoothstep(0.65, 1.22, heat))
	if heat >= 1.18:
		tint = tint.lerp(Color("2c2728"), smoothstep(1.18, 1.5, heat))
	dough.material_override.set_shader_parameter("tint", tint)

static func _sizzle() -> AudioStreamWAV:
	if sizzle_loop:
		return sizzle_loop
	const SAMPLE_RATE := 22050
	var bytes := PackedByteArray()
	bytes.resize(SAMPLE_RATE * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3801
	var slow := 0.0
	var snap := 0.0
	for i in range(SAMPLE_RATE):
		var noise := rng.randf_range(-1, 1)
		slow = lerpf(slow, noise, 0.16)
		snap *= 0.91
		if rng.randf() < 0.009:
			snap = rng.randf_range(0.18, 0.43)
		var envelope := minf(1.0, minf(i, SAMPLE_RATE - i - 1) / 32.0)
		bytes.encode_s16(i * 2, int((slow * 0.28 + (noise - slow) * (0.10 + snap)) * envelope * 32767))
	sizzle_loop = AudioStreamWAV.new()
	sizzle_loop.format = AudioStreamWAV.FORMAT_16_BITS
	sizzle_loop.mix_rate = SAMPLE_RATE
	sizzle_loop.data = bytes
	sizzle_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sizzle_loop.loop_end = SAMPLE_RATE
	return sizzle_loop
