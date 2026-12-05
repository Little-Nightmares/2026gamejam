
extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Bread = preload("res://scripts/ancient/minigames/flatbread_game.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
const ART := "chr_animal_dog_bird"
const HOME := Vector2(524, 240)
const THROW_FROM := Vector2(209, 294)
const SIT := Rect2(242, 319, 164, 34)
const LEAVE := Rect2(420, 319, 116, 34)

var game
var stage: Stage
var age := 0.0
var motion := 0.0
var phase := 0
var direction := 1
var heat := 0.0
var era := ""
var piece: Dictionary = {}
var choice_focused := 0
var shore_audio: AudioStreamPlayer
var landing := Vector2(438, 277)
var outcome: Dictionary = {}

func _init(chapter) -> void:
	game = chapter
	var remembering: Dictionary = game.state.trace("future", "dog_feeding", {})
	for period in ["future", "ancient"]:
		var stock: Dictionary = game.state.trace(period, "flatbread", {})
		var used := int(remembering.get("consumed_" + period, 0))
		var items: Array = stock.get("latest_batch", [])
		if int(stock.get("saved_count", 0)) <= used or items.is_empty():
			continue
		era = period
		piece = items[items.size() - 1 - (used % items.size())]
		if period=="ancient":
			var inventory: Dictionary = game.state.ancient_trace("flatbread_inventory",{})
			var position:=used-int(inventory.get("first_index",used+1))
			var stocked: Array = inventory.get("pieces",[])
			if position>=0 and position<stocked.size():piece=stocked[stocked.size()-1-position]
		heat = Bread.piece_heat(piece)
		break
	stage = Stage.open(chapter, self, "喂胖狗", "河岸石阶", "future")

func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_A, KEY_LEFT:
				direction = -1
				choice_focused = 0
			KEY_D, KEY_RIGHT:
				direction = 1
				choice_focused = 1
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if phase == 0:
					_toss(Vector2(510 if direction == 1 else 295, 273))
				elif phase == 2:
					_close("sit" if choice_focused == 0 else "leave")
				elif phase == 3:
					_close("sit")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		if phase == 0 and Stage.ART.has_point(at):
			_toss(at)
		elif phase == 2 or phase == 3:
			if phase == 2 and SIT.has_point(at):
				_close("sit")
			elif LEAVE.has_point(at):
				_close("sit" if phase == 3 else "leave")

func _toss(at: Vector2) -> void:
	landing = at.clamp(Vector2(155, 210), Vector2(649, 292)) if not piece.is_empty() else Vector2(299, 273)
	phase = 1
	motion = 0.0
	game.sound.cue("dog_bark")

func tick(delta: float) -> void:
	age += delta
	if phase != 1:
		return
	motion += delta
	if motion >= 1.32:
		if not piece.is_empty():
			game.set_dog_eating()
		phase = 2

func _close(choice: String) -> void:
	if choice == "sit" and phase == 2:
		phase = 3
		shore_audio = game.sound.new_ambience_player()
		shore_audio.stream = game.sound.loop_stream("river_lap")
		shore_audio.volume_db = -16.0
		shore_audio.play()
		return
	_set_outcome(choice)

func finish_on_exit() -> void:
	if phase >= 2 or piece.is_empty():
		_set_outcome("sit" if phase == 3 else "leave")

func _set_outcome(choice: String) -> void:
	var prior: Dictionary = game.state.trace("future", "dog_feeding", {})
	outcome = {"source_era":era, "choice":choice, "bread_heat":heat,
		"consumed_future":int(prior.get("consumed_future", 0)) + int(era == "future"),
		"consumed_ancient":int(prior.get("consumed_ancient", 0)) + int(era == "ancient")}

func draw_stage(view: Stage) -> void:
	view.tex(ART, "riverbank_dog_closeup_bg", view.ART)
	view.hint = "无存饼 · 点击石阶/Space 招呼胖狗 · Esc 离开" if piece.is_empty() and phase==0 else ("点石阶/Space 抛饼 · A/D 调方向 · Esc 离开" if phase==0 else "A/D 选收尾 · Space/Enter 确认 · Esc 离开")
	var travel := smoothstep(0.22, 1.32, motion) if phase > 0 else 0.0
	var pup := HOME.lerp(landing - Vector2(0, 42), travel)
	pup.y -= absf(sin(age * 17.0)) * 8 * (1.0 - travel) if phase == 1 else sin(age * 8.0) * 2
	var eating := not piece.is_empty() and (phase >= 2 or motion > 1.11)
	view.part(ART, "dog_eat_flatbread" if eating else "dog_idle", Closeups.art_box(pup, Vector2(218, 176)),
		sin(age * 13.0) * (4.0 if phase < 2 else 1.2), Color.WHITE, phase > 0 and landing.x < HOME.x)
	if not piece.is_empty():
		var throw_progress := clampf(motion / 0.79, 0, 1)
		var at := THROW_FROM.lerp(landing, throw_progress) - Vector2(0, sin(throw_progress * PI) * 103)
		if phase <= 1:
			view.part("mg_01_pancake_griddle", "wooden_plate", Closeups.art_box(THROW_FROM, Vector2(101, 75)))
			if motion < 1.13:
				Closeups.bread_piece(view, at, heat, 0.58)
	var line := ""
	if phase <= 1:
		line = "老吴留的麦饼" if era == "future" else ("阿秀摊留的麦饼" if era == "ancient" else "胖狗把脑袋靠过来，想让你摸摸。")
	elif phase >= 2:
		line = "水拍石阶，胖狗挨着你坐下了。" if phase == 3 else ("胖狗蹭了蹭你的裤脚。" if piece.is_empty() else "胖狗叼住了你烙的麦饼。")
	if not line.is_empty():
		view.bubble(line, Vector2(383, 91), true)
	if phase == 2:
		view.button(SIT, "再坐一会儿", choice_focused == 0)
		view.button(LEAVE, "离开", choice_focused == 1)
	elif phase == 3:
		view.button(LEAVE, "离开", true)

func cancel() -> void:
	if is_instance_valid(shore_audio):
		shore_audio.stop()
		shore_audio.queue_free()
	stage.close()
