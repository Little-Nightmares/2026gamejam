extends "res://scripts/ancient/minigames/resident_activity.gd"

const ART := "mg_11_fishing_kit"
const SITES := ["浅水草边", "深水洄湾", "桥墩急流"]
const MOOR := [Vector2(132, 211), Vector2(377, 212), Vector2(607, 216)]
const TROPHY := Rect2(562, 325, 150, 33)
const BUTTON := Rect2(57, 325, 179, 33)
const CATCHES := {
	"river_shrimp":["河虾","catch_river_shrimp",0.2,12,"老周头：这湾里的虾呀，借半步浅水。"],
	"crucian":["鲫鱼","catch_crucian_carp",0.38,37,"老周头：鲫鱼顶漂，手上来得正好。"],
	"grass_carp":["草鱼","catch_grass_carp",0.66,71,"老周头：草鱼劲大，肯等它歇气就好。"],
	"mandarin":["桂鱼","catch_mandarin_fish",0.86,84,"老周头：是桂鱼！桥墩那股横水可不好应付。"],
	"reed_sandal":["破草鞋","catch_reed_sandal",0.0,24,"老周头：谁的鞋漂回来了？搁边上晾吧。"],
	"bamboo_strip":["旧竹片","catch_bamboo_strip",0.0,31,"老周头：剖成细条，或许能扎灯。"],
}
const TABLES := [
	["river_shrimp","river_shrimp","crucian","reed_sandal","bamboo_strip"],
	["grass_carp","grass_carp","crucian","crucian","mandarin"],
	["mandarin","mandarin","grass_carp","bamboo_strip"],
]
enum Phase { READY, CAST, FIGHT }
var phase := Phase.READY
var selected := 0
var age := 0.0
var elapsed := 0.0
var bite_at := 2.8
var nibbles: Array[float] = []
var bite_kind := 0
var catch_id := ""
var bite_time := 0.0
var tension := 0.37
var line_length := 0.78
var reel_key := false
var reel_mouse := false
var surge := 0.0
var flash := 0.0
var note := "老周头：先挑一处水，再看漂怎么动。"
var book := false
var collection: Array = []
var records: Dictionary = {}
var random := RandomNumberGenerator.new()

func _init(chapter) -> void:
	open(chapter, "埠头垂钓", "老周头的三个钓点", "ancient")
	random.randomize()
	collection = game.state.ancient_trace("fishing_collection", []).duplicate()
	records = game.state.ancient_trace("fishing_records_cm", {}).duplicate()

func input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		if key == KEY_SPACE:
			reel_key = event.pressed
			if event.pressed:
				_action()
		elif event.pressed:
			match key:
				KEY_1, KEY_2, KEY_3: _choose(key - KEY_1)
				KEY_A, KEY_LEFT: _choose(posmod(selected - 1, 3))
				KEY_D, KEY_RIGHT: _choose(posmod(selected + 1, 3))
				KEY_TAB, KEY_I: book = not book
				KEY_R: _reset("船边还空着，可以再抛。")
	elif event is InputEventMouseButton:
		var at := stage.local_point(event)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if TROPHY.has_point(at):
					book = not book
				elif not book and Rect2(28, 68, 710, 38).has_point(at):
					_choose(clampi(int((at.x - 24.0) / 240.0), 0, 2))
				elif not book and (BUTTON.has_point(at) or Rect2(28, 107, 710, 202).has_point(at)):
					var area := clampi(int((at.x - 24.0) / 240), 0, 2)
					if not BUTTON.has_point(at) and area != selected and phase != Phase.FIGHT:
						_choose(area)
					else:
						reel_mouse = true
						_action()
			else:
				reel_mouse = false
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_reset("把浮漂收回来，再选一处水。")

func _choose(index: int) -> void:
	if phase == Phase.FIGHT:
		return
	selected = index
	_reset("老周头：%s，抛一竿看看。" % SITES[index])

func _action() -> void:
	if book:
		book = false
		return
	if phase == Phase.READY:
		_cast()
	elif phase == Phase.CAST:
		if elapsed < bite_at or elapsed > bite_at + 0.83:
			_reset("只是试探轻啄，水花一响，鱼先跑了。")
		elif float(CATCHES[catch_id][2]) < 0.50:
			_land()
		else:
			phase = Phase.FIGHT
			bite_time = 0
			line_length = 0.76
			tension = 0.35
			note = "老周头：大鱼！它冲时松手，歇时再收线。"
			game.sound.cue("splash")

func _cast() -> void:
	phase = Phase.CAST
	elapsed = 0
	bite_at = random.randf_range(2.5, 4.4) - selected * 0.22
	nibbles = [random.randf_range(0.73, 1.18), bite_at - random.randf_range(0.58, 1.1)]
	catch_id = TABLES[selected][random.randi_range(0, TABLES[selected].size() - 1)]
	bite_kind = random.randi_range(0, 1)
	note = "浅浅一点是试探，整颗漂顿下或顶起再提。"
	game.sound.cue("fish_cast")

func tick(delta: float) -> void:
	age += delta
	flash = maxf(0, flash - delta)
	if book:
		return
	if phase == Phase.CAST:
		elapsed += delta
		if elapsed > bite_at + 1.10:
			_reset("漂复位了。这口过去了，还能再抛。")
	elif phase == Phase.FIGHT:
		var left := delta
		while left > 0.0001 and phase == Phase.FIGHT:
			var step := minf(left, 1.0 / 60.0)
			_fight(step)
			left -= step

func _fight(dt: float) -> void:
	bite_time += dt
	var power: float = CATCHES[catch_id][2]
	var fatigue := maxf(0.37, 1.0 - bite_time * 0.036)
	surge = pow(maxf(0, sin(bite_time * (2.45 + selected * 0.28) + 0.34)), 2.15) * fatigue
	if surge > 0.70 and flash <= 0:
		flash = 0.68
		game.sound.cue("rope_strain", 0.07, 550)
	var reeling := reel_mouse or reel_key
	var pull := surge * (0.63 + power * 0.55) + selected * 0.045
	tension = clampf(tension + dt * (pull * (1.22 if reeling else 0.40) + (0.04 if reeling else -0.86)), 0.06, 1.12)
	line_length = clampf(line_length + dt * ((0.09 + pull * 0.14) if not reeling else (pull * 0.33 - 0.45)), 0, 1.0)
	if tension >= 1.0:
		game.sound.cue("rope_strain")
		_reset("线绷断了。下一竿，水花一炸就松手。")
	elif line_length <= 0.015:
		_land()

func _land() -> void:
	var info: Array = CATCHES[catch_id]
	var cm := int(round(float(info[3]) * random.randf_range(0.57, 1.0)))
	if catch_id not in collection:
		collection.append(catch_id)
	records[catch_id] = maxi(cm, int(records.get(catch_id, 0)))
	save_trace("ancient", "fishing_collection", collection)
	save_trace("ancient", "fishing_records_cm", records)
	update_result("ancient.catch", info[0], "fish")
	note = "%s · %d 厘米" % [info[4], cm]
	phase = Phase.READY
	game.sound.cue("splash")

func _reset(message: String) -> void:
	phase = Phase.READY
	reel_key = false
	reel_mouse = false
	note = message

func draw_stage(view: Stage) -> void:
	view.tex(ART, "fishing_pier_stage_bg", view.ART)
	view.hint = "A/D 或 1–3 换钓点　 Space / 左键 抛竿提竿　 遛鱼按住收、松手卸力　 Tab 图鉴　 R 收竿"
	for i in range(3):
		view.button(Rect2(60 + i * 232, 72, 178, 28), "%d · %s" % [i + 1, SITES[i]], selected == i)
	var tip := Vector2(172, 270)
	if phase != Phase.READY:
		var float_pos: Vector2 = MOOR[selected] + Vector2(sin(age * 2.9) * (2 + selected * 5), 0)
		var bite := phase == Phase.CAST and elapsed >= bite_at and elapsed <= bite_at + 0.85
		var kind := 0.0
		if phase == Phase.CAST:
			for mark in nibbles:
				kind += maxf(0, 1.0 - absf(elapsed - mark) * 6.0)
		if bite:
			float_pos.y += 20 if bite_kind == 0 else -19
		elif kind > 0:
			float_pos.y += sin(age * 36) * 3 * kind
		if phase == Phase.FIGHT:
			float_pos += Vector2(86 * sin(bite_time * 2.1) * surge, lerpf(97, -8, line_length))
			tip += Vector2(22, -34 + tension * 30)
			view.part(ART, CATCHES[catch_id][1], box(float_pos + Vector2(3, 17), Vector2(87, 44)), sin(age * 11) * 15, Color(1, 1, 1, 0.73))
		var line := PackedVector2Array()
		for i in range(21):
			var fraction := i / 20.0
			line.append(tip.lerp(float_pos, fraction) + Vector2(0, sin(fraction * PI) * (5 + (1.0 - tension) * 20)))
		view.draw_polyline(line, Color("c7b695").lerp(Color("f17460"), smoothstep(0.50, 0.96, tension) if phase == Phase.FIGHT else 0.0), 1.7, true)
		var wave := (4 + absf(sin(age * 4.2)) * 14) * (2.15 if bite or surge > 0.65 else 0.86 + kind)
		view.draw_arc(float_pos, wave, 0, TAU, 38, Color(0.71, 0.86, 0.79, 0.63), 1.5, true)
		view.part(ART, "red_white_bobber", box(float_pos, Vector2(26, 35)), 14 * kind, Color.WHITE if not bite or bite_kind == 1 else Color(0.49, 0.71, 0.74, 0.46))
	view.part(ART, "bamboo_fishing_rod", Rect2(38, 225, 157, 97), tension * 16 if phase == Phase.FIGHT else 0)
	var line_note := note
	if phase == Phase.FIGHT:
		line_note = "炸水 · 松线" if surge > 0.49 or tension > 0.76 else "鱼歇气 · 趁机收线"
	view.bubble(line_note, Vector2(390, 300), phase == Phase.FIGHT)
	view.button(BUTTON, "抛竿" if phase == Phase.READY else ("提竿" if phase == Phase.CAST else "按住收线"))
	view.button(TROPHY, "河鲜图鉴 %d/%d" % [collection.size(), CATCHES.size()], book)
	if book:
		view.draw_rect(Rect2(142, 108, 492, 173), Color("243331"))
		view.draw_rect(Rect2(142, 108, 492, 173), Color("c6a468"), false, 1)
		for i in range(CATCHES.size()):
			var id: String = CATCHES.keys()[i]
			var info: Array = CATCHES[id]
			var at := Vector2(220 + (i % 3) * 161, 149 + (i / 3) * 73)
			view.part(ART, info[1], box(at, Vector2(75, 40)), 0, Color.WHITE if id in collection else Color(0.12, 0.15, 0.14, 0.65))
			view.center("%s · %s 厘米" % [info[0], str(records[id])] if records.has(id) else "未收录", at + Vector2(0, 33), 13)
