
extends "res://scripts/ancient/minigames/flatbread_cooking_base.gd"

const FUTURE_PANS := [Vector2(138, 181), Vector2(364, 181)]
const FUTURE_PLATES := [Vector2(138, 318), Vector2(364, 318)]
const FUTURE_ORDERS := [
	{"id":"soft_memory", "quote":"老街坊 · 软嫩", "label":"软嫩", "heat":Vector2(0.34, 0.63)},
	{"id":"crisp_edge", "quote":"脆边焦香", "label":"焦香", "heat":Vector2(0.65, 0.96)},
	{"id":"pale_gold", "quote":"双面微黄", "label":"微黄", "heat":Vector2(0.38, 0.66)},
]
var old_bread: Dictionary
var memory_line := ""

func _init(chapter) -> void:
	super(chapter, {"vendor":"老吴", "orders":FUTURE_ORDERS, "era":"future", "title":"老吴烙麦饼"})
	old_bread = chapter.state.ancient_trace("flatbread", {}).get("best_record", {})
	if old_bread.is_empty():
		memory_line = "老吴：听油响，老法子也这么等。"
	elif old_bread.burn_level >= 0.30:
		memory_line = "老吴：焦边能掰掉，手艺留得住。"
	elif old_bread.doneness >= 0.74:
		memory_line = "老吴：你翻得轻，像阿秀摊那张金黄饼。"
	else:
		memory_line = "老吴：以前也有人爱吃软一点的饼。"

func pan_points() -> Array:
	return FUTURE_PANS

func plate_points() -> Array:
	return FUTURE_PLATES

func _heat_delta(index: int, pan: Dictionary, delta: float, on_heat: bool) -> float:
	if batch.is_empty():
		return super(index, pan, delta, on_heat)
	if index == 0:
		return delta * 0.52 if on_heat else 0.0
	pan.iron_heat = move_toward(float(pan.get("iron_heat", 0.19)), 1.0 if on_heat else 0.0, delta * (0.43 if on_heat else 0.52))
	return delta * float(pan.iron_heat) * (0.31 if on_heat else 0.25)

func draw_stage(view: Stage) -> void:
	view.tex(ASSET, "wu_future_hearth_bg", view.ART)
	view.hint = "A/D 或 1/2 选灶　 Space / 左键 翻面　 W/F / 右键 离火　 Enter / 拖到木盘 装盘　 Esc 离开"
	view.tagline = "电炉急火 · 厚铁板余温" if not batch.is_empty() else "先烙一张，听锅里的油响"
	for i in range(pans.size()):
		var pan := pans[i]
		var at: Vector2 = FUTURE_PANS[i] + Vector2(0, 18 if pan.rest > 0 else 0)
		var color := Color("ada7a9") if i == 0 and not batch.is_empty() else Color("e4c39f")
		view.part(ASSET, "griddle_close", Closeups.art_box(at, Vector2(170, 158)), 0, color)
		view.part(ASSET, "wooden_plate", Closeups.art_box(FUTURE_PLATES[i], Vector2(104, 78)))
		var heat := maxf(pan.heat[1 - pan.side], pan.heat[pan.side] * 0.82)
		if not pan.served and dragging != i:
			var shape := maxf(0.22, absf(cos(float(pan.flip) * PI)))
			Closeups.bread_piece(view, at - Vector2(0, 23 * sin(float(pan.flip) * PI)), heat, shape)
			if heat > 0.28 and (pan.rest <= 0 or i == 1):
				var tint := Color("f4e8d7").lerp(Color("3c3033"), smoothstep(0.73, 1.28, heat))
				tint.a = 0.79
				view.part(ASSET, "steam_0%d" % posmod(int(age * 9) + i * 2, 6),
					Closeups.art_box(at - Vector2(3, 38), Vector2(99, 76)), 0, tint)
		if pan.served:
			Closeups.bread_piece(view, FUTURE_PLATES[i], plated_heat[i], 0.60)
		var label := ["急火电炉", "慢火厚铁板"][i] as String
		if batch.is_empty():
			label = "先试一锅"
		elif pan.rest > 0:
			label = "离火 · 仍有余温" if i == 1 else "离火 · 停止加热"
		view.bubble(label, Vector2(at.x, 263), i == focus)
	view.text("老吴 · 点单屏", Vector2(524, 114), 20, Color("d5e7d1"))
	view.draw_line(Vector2(519, 128), Vector2(692, 128), Color("749486"))
	for i in range(pans.size()):
		var pan := pans[i]
		view.text(orders[pan.order].quote, Vector2(524, 162 + i * 33), 17, Color("e9d398") if i == focus else Color("b8cbb8"))
		view.text("✓" if pan.served else "●", Vector2(669, 162 + i * 33), 15, Color("9cd1ac"))
	if batch.is_empty() and not old_bread.is_empty():
		Closeups.bread_piece(view, Vector2(606, 256), record_heat(old_bread), 0.65)
	elif not batch.is_empty():
		view.part(ASSET, "wooden_plate", Closeups.art_box(Vector2(608, 277), Vector2(96, 72)))
		Closeups.bread_piece(view, Vector2(608, 274), first_heat, 0.57)
	view.bubble(served_note if note_time > 0.0 else memory_line, Vector2(319, 83))
	if dragging >= 0:
		var pan := pans[dragging]
		Closeups.bread_piece(view, pointer, maxf(pan.heat[0], pan.heat[1]), 0.75)
