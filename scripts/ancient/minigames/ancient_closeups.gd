
extends RefCounted

const BREAD := "mg_01_pancake_griddle"
const BAMBOO := "mg_02_bamboo_joint"
const MOOR := "mg_03_mooring_rope"
const STOVE := "mg_04_brick_stove"
const PANS := [Vector2(180, 185), Vector2(462, 185)]
const PLATES := [Vector2(180, 324), Vector2(462, 324)]
const SUPPORTS := [Vector2(245, 218), Vector2(384, 218), Vector2(523, 218)]
const CONFIRM := Rect2(315, 304, 138, 32)
const POSTS := [Vector2(184, 126), Vector2(584, 126)]
const FIRE_ZONES := [Vector2(220, 298), Vector2(382, 326), Vector2(550, 298)]

static func nearest(pointer: Vector2, targets: Array, radius: float) -> int:
	var index := -1
	for i in range(targets.size()):
		var gap: float = pointer.distance_to(targets[i])
		if gap < radius:
			radius = gap
			index = i
	return index

static func art_box(at: Vector2, bounds: Vector2) -> Rect2:
	return Rect2(at - bounds * 0.5, bounds)

static func bread(stage, game) -> void:
	stage.hint = "1/2 或 A/D 选锅　 Space / 左键 翻面　 W/F / 右键 离火　 Enter / 拖到对应木盘 装盘　 Esc 离开"
	stage.tagline = "看饼色，听油响"
	stage.tex(BREAD, "hearth_dual_bg", stage.ART)
	for i in range(game.pans.size()):
		var pan: Dictionary = game.pans[i]
		var at: Vector2 = PANS[i] + Vector2(0, 0 if pan.rest <= 0 else 30)
		stage.part(BREAD, "griddle_close", art_box(at, Vector2(226, 205)), 0.0, Color("e1d4bb"))
		stage.part(BREAD, "wooden_plate", art_box(PLATES[i], Vector2(102, 78)))
		if not pan.served and game.dragging != i:
			var heat: float = maxf(pan.heat[1 - pan.side], pan.heat[pan.side] * 0.82)
			var lift := sin(float(pan.flip) * PI)
			bread_piece(stage, at - Vector2(0, lift * 25.0), heat, maxf(0.21, absf(cos(float(pan.flip) * PI))))
			if pan.rest <= 0 and heat > 0.23:
				var steam := "steam_0%d" % posmod(int(game.age * 9.0) + i * 2, 6)
				var tint := Color("f2e6ce").lerp(Color("413734"), smoothstep(0.63, 1.26, heat))
				tint.a = 0.84
				stage.part(BREAD, steam, art_box(at - Vector2(4, 56), Vector2(112, 86)), 0, tint)
		if pan.served:
			bread_piece(stage, PLATES[i], game.plated_heat[i], 0.65)
		stage.bubble("%d 锅 · %s" % [i + 1, "已装盘" if pan.served else ("离火" if pan.rest > 0 else game.orders[pan.order].label)],
			Vector2(PANS[i].x, 272), i == game.focus)
	if game.batch.size() > 0:
		stage.part(BREAD, "wooden_plate", art_box(Vector2(672, 304), Vector2(100, 80)))
		bread_piece(stage, Vector2(672, 300), game.first_heat, 0.58)
	stage.bubble(game.served_note if game.note_time > 0 else game.orders[game.pans[game.focus].order].quote, Vector2(568, 86), true)
	if game.dragging >= 0:
		var pan: Dictionary = game.pans[game.dragging]
		bread_piece(stage, game.pointer, maxf(pan.heat[0], pan.heat[1]), 0.77)

static func bread_piece(stage, at: Vector2, heat: float, compress: float) -> void:
	var size := Vector2(98, 94 * compress)
	var stem := "pancake_raw" if heat < 0.39 else ("pancake_golden" if heat < 0.84 else "pancake_scorched")
	var tint := Color.WHITE.lerp(Color("dcae64"), smoothstep(0.05, 0.4, heat)) if heat < 0.39 else Color.WHITE
	tint = tint.lerp(Color("312621"), smoothstep(0.93, 1.48, heat))
	stage.part(BREAD, stem, art_box(at, size), 0, tint)

static func bamboo(stage, frame) -> void:
	stage.hint = "A/D 或点击 选支点　 Space/Enter 确认　 按住 A / 左键 压稳　 D / 右键 缠绳　 Esc 离开"
	stage.tagline = "找支点，再缠绳"
	stage.tex(BAMBOO, "workbench", stage.ART)
	var motion := rad_to_deg(frame.left.rotation.z) * 0.65
	stage.part(BAMBOO, "fish_frame_closeup", art_box(Vector2(383, 212), Vector2(569, 247)), motion)
	stage.part(BAMBOO, "bamboo_strip_left", art_box(Vector2(293, 218), Vector2(234, 79)), motion * 0.75)
	stage.part(BAMBOO, "bamboo_strip_right", art_box(Vector2(478, 218), Vector2(234, 79)), -motion * 0.5)
	for i in range(3):
		var at: Vector2 = SUPPORTS[i]
		var chosen: bool = i == frame.selected
		stage.glow(at, 18, Color(1, 0.72, 0.33, 0.53 if chosen else 0.15))
		stage.draw_arc(at, 10, 0, TAU, 32, stage.ANCIENT if chosen else Color("ac9172"), 2, true)
		stage.bubble(["左支点", "中支点", "右支点"][i], at + Vector2(0, 55), chosen)
	for i in range(3):
		var turns: int = frame.bound_counts[i] if i < frame.bound_counts.size() else 0
		if turns > 0:
			var at: Vector2 = SUPPORTS[i]
			var slack: float = (1.0 - float(frame.tightness)) * 10.0 + (sin(frame.elapsed * 22.0) * (1.0 - frame.pressure) * 4.0 if i == frame.selected else 0.0)
			stage.part(BAMBOO, "cord_turn_%d" % turns, art_box(at + Vector2(0, slack), Vector2(99, 104)), motion)
	if frame.choosing:
		stage.button(CONFIRM, "压这里", true)
	else:
		var note := "竹骨贴合 · 点按缠绳" if frame.pressure >= 0.62 else ("绳圈留着，重新压稳" if frame.slips > 0 else "按住竹骨，等它贴合")
		stage.bubble(note, Vector2(384, 359 if frame.run.phase==2 else 324), frame.pressure >= 0.62)

static func boat_point(boat) -> Vector2:
	return Vector2(384, 203) + Vector2(-65.0 * boat.yaw, 64.0 * boat.distance)

static func mooring(stage, boat) -> void:
	stage.hint = "1/2 或点绳桩 选端　 E / 长按左键 收绳　 S/Q / 长按右键 放绳　 Esc 离开"
	stage.tagline = "看浪回摆"
	stage.tex(MOOR, "topdown_pier_water", stage.ART)
	for row in range(4):
		var phase := fposmod(float(boat.elapsed) / 3.3 + row * 0.21, 1.0)
		var y := lerpf(358, 164, phase)
		var fade := sin(PI * phase)
		for run in range(7):
			var x := 45.0 + run * 96.0 + sin(row * 3.0 + run) * 11.0
			var wave := PackedVector2Array([Vector2(x, y + 6), Vector2(x + 18, y + 1), Vector2(x + 47, y), Vector2(x + 72, y + 3)])
			stage.draw_polyline(wave, Color(0.49, 0.76, 0.72, fade * (0.72 if row == 0 else 0.40)), 2.1 if row == 0 else 1.0, true)
	var center := boat_point(boat)
	var angle: float = boat.boat.rotation.z * 2.5
	stage.part(MOOR, "topdown_wupeng_boat", art_box(center, Vector2(312, 111)), rad_to_deg(angle))
	for i in range(2):
		var end := center + Vector2(-128 if i == 0 else 113, -4).rotated(angle)
		var points := PackedVector2Array()
		var strain: float = boat.rope.tension[i]
		for j in range(29):
			var t := j / 28.0
			var slack: float = sin(PI * t) * boat.rope.sag[i] * (33.0 if i == 0 else -33.0)
			var shake := sin(j * 2.0 + boat.elapsed * 39.0) * smoothstep(0.60, 1.0, strain) * 3.0
			points.append(POSTS[i].lerp(end, t) + Vector2(slack + shake, 0))
		stage.draw_polyline(points, Color("36302a"), 7, true)
		stage.draw_polyline(points, (Color("efcc90") if boat.selected == i else Color("c1a575")).lerp(Color("d75742"), smoothstep(0.55, 1, strain)), 3.4, true)
		stage.bubble(("船头" if i == 0 else "船尾") + (" · 已调好" if boat.rope.tied[i] else ""), POSTS[i] - Vector2(0, 23), boat.selected == i)
	stage.bubble(boat.advice, Vector2(384, 137), true)

static func stove(stage, fire) -> void:
	stage.hint = "A/D 或移动鼠标 对准　 按住 Space / 左键 吹气　 松开散烟　 Esc 离开"
	stage.tagline = "从底火吹起"
	stage.tex(STOVE, "stove_mouth_closeup", stage.ART)
	for i in range(3):
		var zone: Dictionary = fire.zones[i]
		var at: Vector2 = FIRE_ZONES[i] - Vector2(0, 32)
		var h: float = smoothstep(0.10, 0.93, zone.heat)
		var flicker := 0.91 + sin(fire.elapsed * (11 + i)) * 0.09
		stage.glow(at, 80 * h + 16, Color(0.87, 0.34, 0.10, h * 0.52))
		for j in range(11):
			var lifespan := fposmod(float(fire.elapsed) * 0.88 + j * 0.09 + i * 0.27, 1.0)
			var spot := at + Vector2(sin(j * 7.1) * (7 + lifespan * 45), -lifespan * 75) * h
			stage.draw_rect(Rect2(spot, Vector2(2, 2)), Color(1, 0.69, 0.22, sin(lifespan * PI) * h))
		var stem := "stove_flame_0%d" % clampi(1 + int(h * 4.5), 1, 5)
		stage.part(STOVE, stem, art_box(at - Vector2(0, 31 * h), Vector2(42 + h * 93, 43 + h * 93) * flicker), 0, Color(1, 0.89, 0.72, clampf(zone.heat * 4.0, 0.25, 1)))
		if zone.smoke > 0.08:
			for j in range(3):
				var age := fposmod(float(fire.elapsed) * 0.67 + j * 0.27, 1)
				var offset := Vector2(sin(j * 3.0 + fire.elapsed) * age * 33, -36.0 - 112.0 * age)
				stage.part(STOVE, "thick_smoke_cloud", art_box(at + offset, Vector2(78, 93) * (0.82 + age * 0.55)), sin(j * 2.7) * 19.0,
					Color(1, 0.98, 0.94, sin(age * PI) * zone.smoke))
		stage.bubble(["左", "灶底", "右"][i], FIRE_ZONES[i] + Vector2(0, 18), i == fire.selected)
	var tube: Vector2 = FIRE_ZONES[fire.selected] + Vector2(69.0 - fire.breath * 7.0, -1)
	stage.part(STOVE, "bellows_tube", art_box(tube, Vector2(40, 108)), -50 + sin(fire.elapsed * 18.0) * minf(4.0, fire.breath * 4.0))
	stage.bubble(fire.advice, Vector2(384, 84), true)
