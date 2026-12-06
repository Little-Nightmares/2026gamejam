extends "res://scripts/ancient/minigames/resident_activity.gd"

const Data = preload("res://scripts/ancient/modern_puzzle_data.gd")
const WATERLINE := 202.0
const FREQ := 642.0
const ANGLE := -18.0
const FREQ_LIMITS := Vector2(380,880)
const ANGLE_LIMITS := Vector2(-45,45)
const KNOBS := [Vector2(130,289),Vector2(346,289)]
const SCOPE := Rect2(73,116,355,115)
const CLOSE := Rect2(496,307,207,30)
const Echoes = preload("res://scripts/ancient/three_era_echoes.gd")

var kind: String
var carving: Dictionary
var freq := 480.0
var angle := 10.0
var age := 0.0
var held := 0.0
var since_ping := 0.44
var locked := false
var axes: Dictionary = {}
var grab := -1
var previous := Vector2.ZERO
var monitor: AudioStreamPlayer
var selected := -1
var focus := 0
var cursor := [0,0]
var dragging := false
var pointer := Vector2.ZERO
var links: Dictionary = {}
var note := ""

func _init(chapter, puzzle: String) -> void:
	kind = puzzle
	match kind:
		"heritage":
			open(chapter,"古水门 · 文保牌","","modern")
			carving = game.state.ancient_trace("waterline_carving",{})
			_record_heritage()
		"echo":
			open(chapter,"古水门回声调频","","modern")
			locked = game.state.trace("modern","echo_relic_found",false)
			var saved: Dictionary = game.state.trace("modern","echo_tuning",{})
			if locked:
				freq = float(saved.get("frequency_hz",FREQ))
				angle = float(saved.get("reflection_angle",ANGLE))
				held = 1.0
			monitor = AudioStreamPlayer.new()
			monitor.bus = &"SFX"
			monitor.stream = game.sound.soft_pulse(560.0,0.27)
			stage.add_child(monitor)
		"archive":
			open(chapter,"四百年失载悬案","","modern")
			links = game.state.trace("modern","archive_links",{}).duplicate()
			locked = game.state.trace("modern","archive_solved",false)
			note = "把左边的证物与右边的历史疑点相互印证。"

func cancel() -> void:
	if is_instance_valid(monitor):monitor.stop()
	super.cancel()

func _record_heritage() -> void:
	game.journey.set_fact("modern.watergate")
	if Data.collect(game,"archive_evidence","rubbing"):
		game.hud.notify("新线索入簿 · 水线下的失载联署")
		game.sound.cue("ui_save")

func groove_y() -> float:
	return WATERLINE + float(carving.get("height_offset",0.0))

func resonance() -> float:
	var tuning := (freq-FREQ)/105.0
	var bounce := (angle-ANGLE)/25.0
	return exp(-0.92*(tuning*tuning+bounce*bounce))

func aligned() -> bool:
	return absf(freq-FREQ) <= 18.0 and absf(angle-ANGLE) <= 6.0

func tick(delta: float) -> void:
	age += delta
	if kind != "echo" or locked:
		return
	freq = clampf(freq + _direction(KEY_D,KEY_A,KEY_RIGHT,KEY_LEFT)*101.0*delta,FREQ_LIMITS.x,FREQ_LIMITS.y)
	angle = clampf(angle + _direction(KEY_W,KEY_S,KEY_UP,KEY_DOWN)*28.0*delta,ANGLE_LIMITS.x,ANGLE_LIMITS.y)
	held = minf(1.0,held+delta) if aligned() else 0.0
	var strength := resonance()
	since_ping += delta
	if since_ping >= lerpf(0.84,0.33,strength):
		since_ping = 0.0
		monitor.volume_db = lerpf(-31.0,-12.0,strength)
		monitor.pitch_scale = freq / 560.0
		monitor.play()
	if held >= 1.0:
		locked = true
		monitor.stop()
		game.sound.cue("future_chime",0.025)
		save_trace("modern","echo_tuning",{"frequency_hz":freq,"reflection_angle":angle})
		save_trace("modern","echo_relic_found",true)
		Data.collect(game,"archive_evidence","relic")
		game.hud.notify("新线索入簿 · 明代铜牌残号")

func _direction(positive: int, negative: int, other_positive: int, other_negative: int) -> float:
	return float(axes.get(positive,false) or axes.get(other_positive,false))-float(axes.get(negative,false) or axes.get(other_negative,false))

func input(event: InputEvent) -> void:
	match kind:
		"heritage":
			if (tap(event) and event.physical_keycode in [KEY_SPACE,KEY_ENTER]) or (press(event) and CLOSE.has_point(stage.local_point(event))):
				game.close_puzzle()
		"echo":
			_echo_input(event)
		"archive":
			_archive_input(event)

func _echo_input(event: InputEvent) -> void:
	if locked:
		if tap(event) and event.physical_keycode in [KEY_SPACE,KEY_ENTER]:
			game.close_puzzle()
		return
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode
		axes[key] = event.pressed
		if event.pressed:
			match key:
				KEY_A,KEY_LEFT: freq = maxf(FREQ_LIMITS.x,freq-6.0)
				KEY_D,KEY_RIGHT: freq = minf(FREQ_LIMITS.y,freq+6.0)
				KEY_W,KEY_UP: angle = minf(ANGLE_LIMITS.y,angle+2.0)
				KEY_S,KEY_DOWN: angle = maxf(ANGLE_LIMITS.x,angle-2.0)
	elif event is InputEventMouseMotion and grab >= 0:
		var at := stage.local_point(event)
		var motion := at-previous
		var change := motion.x-motion.y
		previous = at
		if grab == 0:
			freq = clampf(freq+change*2.1,FREQ_LIMITS.x,FREQ_LIMITS.y)
		else:
			angle = clampf(angle+change*0.42,ANGLE_LIMITS.x,ANGLE_LIMITS.y)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		grab = -1
		if event.pressed:
			previous = stage.local_point(event)
			for i in range(KNOBS.size()):
				if previous.distance_to(KNOBS[i]) <= 49.0:
					grab = i

func evidence_card(index: int) -> Rect2:
	return Rect2(70,124+index*66,218,50)

func question_card(index: int) -> Rect2:
	return Rect2(444,124+index*66,247,50)

func _select(index: int) -> void:
	cursor[0] = index
	var id: String = Data.EVIDENCE[index][0]
	if id in links:
		return
	if id not in Data.recorded(game.state,"archive_evidence"):
		note = ["先读古水门文保牌。","去老市集翻周阿婆的旧物箱。","到古水门拱洞调频找铜牌。"][index]
		return
	selected = index
	focus = 1
	note = "为这份证物找它能回答的历史疑点。"

func _connect(index: int) -> void:
	cursor[1] = index
	if selected < 0:
		note = "先从左栏挑一份证物。"
		return
	var id: String = Data.EVIDENCE[selected][0]
	var question: String = Data.QUESTIONS[index][0]
	if Data.ARCHIVE_LINKS[id] != question:
		note = ["半印要靠残号对人，细看哪件证物带名字。","找一处四百年后仍在重复的习惯。","找留在石壁上的证据，看看是谁亲手刻的。"][index]
		return
	links[id] = question
	save_trace("modern","archive_links",links)
	selected = -1
	focus = 0
	note = "这组印证成立。"
	game.sound.cue("paper_fold",0.025)
	if links.size() == 3:
		locked = true
		save_trace("modern","archive_solved",true)
		game.sound.cue("future_chime",0.025)
		game.hud.notify("四百年悬案已解 · 传承脉络收入刻痕簿")

func _archive_input(event: InputEvent) -> void:
	if locked:
		return
	if tap(event):
		match event.physical_keycode:
			KEY_TAB,KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT: focus = 1-focus
			KEY_W,KEY_UP: cursor[focus] = posmod(cursor[focus]-1,3)
			KEY_S,KEY_DOWN: cursor[focus] = (cursor[focus]+1)%3
			KEY_BACKSPACE: selected = -1
			KEY_ENTER,KEY_SPACE:
				if focus==0: _select(cursor[0])
				else: _connect(cursor[1])
	elif event is InputEventMouseMotion and dragging:
		pointer = stage.local_point(event)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		if event.pressed:
			for i in range(3):
				if evidence_card(i).has_point(at):
					_select(i)
					dragging = selected == i
					pointer = at
					return
				if question_card(i).has_point(at):
					_connect(i)
					return
		elif dragging:
			dragging = false
			for i in range(3):
				if question_card(i).has_point(at):
					_connect(i)
					return

func draw_stage(view: Stage) -> void:
	match kind:
		"heritage": _draw_heritage(view)
		"echo": _draw_echo(view)
		"archive": _draw_archive(view)
	view.button(Data.BACK,"返回")

func _draw_heritage(view: Stage) -> void:
	view.tex(Data.ART,"heritage_plaque_closeup",view.ART)
	var inscriptions:=Data.watch_epigraphy(game.state)
	var y := groove_y()
	var groove := PackedVector2Array()
	for i in range(32):
		groove.append(Vector2(71+i*10.4+sin(i*0.7)*2,y+sin(i*1.7)*1.25))
	view.draw_polyline(groove,Color("424e48"),5.5,true)
	var bevel := PackedVector2Array()
	for mark in groove:
		bevel.append(mark+Vector2(0,3.3))
	view.draw_polyline(bevel,Color("afb29b"),1.5,true)
	var inscription: String = carving.get("inscription","□　□　□")
	view.text(inscription,Vector2(249,y+27),25,Color("394840"))
	for i in range(5):
		var mark := Vector2(89+i*40,y+15)
		view.draw_line(mark,mark+Vector2(-4,7),Color("566353"),2)
	view.draw_arc(Vector2(357,y+65),15,PI*0.25,PI*1.35,21,Color("814f40"),2,true)
	view.draw_line(Vector2(349,y+54),Vector2(351,y+71),Color("814f40"),2)
	view.bubble("风化刻面 · 高度与落款无完整记录" if carving.is_empty() else "旧水线 · 玩家所凿刻槽与原落款",Vector2(231,115))
	var ink := Color("263e39")
	view.center("古水门保护说明",Vector2(590,124),22,ink)
	var precision := "旧槽可辨，原高度与落款失载。"
	if not carving.is_empty():
		var deviation: float = float(carving.height_offset)
		precision = "水线与湿泥带基本齐平。" if absf(deviation)<=3.0 else ("水线略%s于旧潮痕。" % ("低" if deviation>0 else "高"))
		view.text("%+.1f 刻尺格 · %s" % [deviation,inscription],Vector2(479,169),14,ink)
	view.text(precision,Vector2(479,151),14,ink)
	var lines := ["明代水线下方原有守门人联署。","四百年风化，文献失载，","墙上只剩半截印记。","可到近旁拱洞勘察回声。"]
	for i in range(lines.size()):
		view.text(lines[i],Vector2(479,205+i*23),14,ink)
	if not inscriptions.is_empty():
		var plate:=Rect2(59,280,418,76)
		view.draw_rect(plate,Color("d6c9a4"))
		view.draw_rect(plate,Color("77664f"),false,1)
		view.text("水门守夜 · 补刻",plate.position+Vector2(10,17),14,ink)
		for i in range(inscriptions.size()):
			var tint:=Color("813f2f") if inscriptions[i].begins_with("史载") else (Color("885d22") if inscriptions[i].begins_with("孤城") else ink)
			Echoes.fit(view,inscriptions[i],plate.position+Vector2(10,33+i*16),397,11,tint)
	view.button(CLOSE,"收起拓本 · Enter")
	view.hint = "已记录文保牌拓本　 Enter / 点击收起　 Esc 返回"

func _draw_echo(view: Stage) -> void:
	view.tex(Data.ART,"echo_recorder_scope_bg",view.ART)
	var strength := resonance()
	var noise := 1.0-strength
	var wave := PackedVector2Array()
	var reply := PackedVector2Array()
	for i in range(166):
		var fraction := i/165.0
		var x := SCOPE.position.x + SCOPE.size.x*fraction
		var carrier := sin(fraction*TAU*(freq/102.0)-5.5*age)
		var remnant := sin(fraction*TAU*15.5+7.0*age)*noise*8.0 + sin(i*3.5+age*4)*noise*4.0
		wave.append(Vector2(x,171+carrier*(18+strength*9)+remnant))
		reply.append(Vector2(x,172+sin(fraction*TAU*(FREQ/102.0)-5.5*age+deg_to_rad((angle-ANGLE)*5.0))*(9+strength*19)))
	view.draw_polyline(reply,Color(0.97,0.67,0.39,0.52+strength*0.42),1.8,true)
	view.draw_polyline(wave,Color("a5ebbd").lerp(Color("a2bdab"),noise),2.0,true)
	view.text("直达声 / 石壁反射",Vector2(74,108),14)
	view.text("共振 %d%% · 稳住 %.1f / 1.0 秒" % [int(round(strength * 100.0)), held],Vector2(75,226),13,Color("bdeac7"))
	var turn := [lerpf(-2.2,2.2,inverse_lerp(FREQ_LIMITS.x,FREQ_LIMITS.y,freq)),lerpf(-2.2,2.2,inverse_lerp(ANGLE_LIMITS.x,ANGLE_LIMITS.y,angle))]
	for i in range(2):
		var knot: Vector2 = KNOBS[i]
		view.draw_line(knot,knot+Vector2.UP.rotated(turn[i])*27.0,Color("eed28f"),3.0,true)
		view.center(("拾音 %d Hz" % roundi(freq)) if i==0 else ("反射 %+d°" % roundi(angle)),knot+Vector2(0,62),15)
	var probe := Vector2(576,267)
	var ray := Vector2(573+angle*1.58,163+absf(angle)*0.37)
	view.draw_circle(probe,4,Color("cddbd0"))
	view.draw_line(probe,ray,Color("a3dbc5"),2,true)
	view.draw_dashed_line(ray,Vector2(ray.x-33-angle*0.75,251),Color("ecc38b"),1.8,5,true)
	if locked:
		var marker := Vector2(545,166)
		view.glow(marker,47,Color(1,0.70,0.30,0.83))
		view.draw_arc(marker,10,0,TAU,24,Color("eed58e"),2,true)
		view.center("锁定 · 明代铜牌残号",Vector2(600,315),16,Color("ffe3a0"))
		view.center("「沈」「安」与半印相合",Vector2(600,337),13)
	else:
		var f_hint := "✓ 频率已对准" if absf(freq - FREQ) <= 18.0 else ("频率偏低 → 按 D 升高" if freq < FREQ else "频率偏高 → 按 A 降低")
		var a_hint := "✓ 角度已对准" if absf(angle - ANGLE) <= 6.0 else ("角度偏小 → 按 W 调大" if angle < ANGLE else "角度偏大 → 按 S 调小")
		view.center(f_hint,Vector2(598,311),13,Color("a5ebbd") if absf(freq - FREQ) <= 18.0 else Color("ffe3a0"))
		view.center(a_hint,Vector2(598,334),13,Color("a5ebbd") if absf(angle - ANGLE) <= 6.0 else Color("ffe3a0"))
	view.hint = "A/D 调频　 W/S 调反射角　 或拖动旋钮　 共振稳住 1 秒　 Esc 返回"

func _draw_archive(view: Stage) -> void:
	view.tex(Data.ART,"archive_desk_collage_bg",view.ART)
	var ink := Color("45372b")
	view.text("跨代证物　%d / 3" % Data.recorded(game.state,"archive_evidence").size(),Vector2(71,112),18,ink)
	view.text("历史疑点",Vector2(451,112),18,ink)
	for i in range(3):
		var row: Array = Data.EVIDENCE[i]
		var from := Vector2(288,evidence_card(i).get_center().y)
		if links.has(row[0]):
			for j in range(3):
				if Data.QUESTIONS[j][0] == links[row[0]]:
					var goal := Vector2(444,question_card(j).get_center().y)
					var middle := Vector2(344+i*23.0,0)
					view.draw_polyline(PackedVector2Array([from,Vector2(middle.x,from.y),Vector2(middle.x,goal.y),goal]),Color("8a4b38"),2.2,true)
		if selected == i and dragging:
			view.draw_dashed_line(from,pointer.clamp(Stage.ART.position,Stage.ART.end),Color("87513b"),1.5,6,true)
	for i in range(3):
		var source: Array = Data.EVIDENCE[i]
		var question: Array = Data.QUESTIONS[i]
		var have: bool = source[0] in Data.recorded(game.state,"archive_evidence")
		_archive_card(view,evidence_card(i),source[1],source[2] if have else "尚未取得",selected==i or (focus==0 and cursor[0]==i),links.has(source[0]),have,i)
		_archive_card(view,question_card(i),question[1],question[2],focus==1 and cursor[1]==i,question[0] in links.values(),true)
	var inscriptions:=Data.watch_epigraphy(game.state)
	if inscriptions.is_empty():
		view.bubble("沈安守门 · 旅人留刻 · 街坊点灯送渡" if locked else note,Vector2(384,337),locked)
	else:
		var strip:=Rect2(70,309,621,56)
		view.draw_rect(strip,Color("dfc599"))
		for i in range(inscriptions.size()):
			Echoes.fit(view,inscriptions[i],strip.position+Vector2(9,12+i*12),599,11,Color("733e30"))
		Echoes.fit(view,"沈安守门 · 旅人留刻 · 街坊点灯送渡" if locked else note,Vector2(79,359),600,11,ink)
	view.hint = "点击或拖放证物连线　 Tab / ←→ 切栏　 ↑↓ 选条目　 Space 印证　 Esc 返回"

func _archive_card(view: Stage, rect: Rect2, title: String, detail: String, focus_now: bool, joined: bool, known: bool, icon := -1) -> void:
	view.draw_rect(rect,Color("c2c2a0") if joined else (Color("e3cba1") if known else Color("aa9e8b")))
	view.draw_rect(rect,Color("a6583e") if focus_now else Color("877354"),false,2 if focus_now else 1)
	var text_x := rect.position.x + (50 if icon>=0 else 9)
	if icon>=0 and known:
		var stamp := Rect2(rect.position+Vector2(9,8),Vector2(34,33))
		match icon:
			0:
				view.tex("puzzle_b1","stele_rubbing_stone",stamp)
				view.draw_line(stamp.position+Vector2(3,13),stamp.position+Vector2(29,13),Color("b3a37a"),1.5)
			1:
				view.draw_rect(stamp,Color("e7d2ae"))
				view.tex("puzzle_b1","signal_lantern_tower_bg",stamp.grow(-3),Color("b9a87f"))
				view.part("mg_08_ticket_punch","ticket_ferry_punched",Rect2(stamp.position+Vector2(8,18),Vector2(25,14)),-9)
			2:
				view.draw_rect(stamp.grow(-3),Color("6d785b"))
				view.draw_rect(stamp.grow(-4),Color("c19f68"),false,1)
				view.center("沈安",stamp.get_center()+Vector2(0,4),11,Color("e6c17e"))
	view.text(title,Vector2(text_x,rect.position.y+19),15,Color("403c30"))
	view.text(detail,Vector2(text_x,rect.position.y+36),11,Color("4f493a"))
