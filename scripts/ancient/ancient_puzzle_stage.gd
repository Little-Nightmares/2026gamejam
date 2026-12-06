extends "res://scripts/ancient/minigames/resident_activity.gd"

const Journal = preload("res://scripts/ancient/journal_panel.gd")
const ART := "puzzle_b1"
const MARKS := [Vector2(295,181), Vector2(511,247), Vector2(450,155)]
const MUD := 199.0
const CHISEL_X := [163.0,255.0,347.0,439.0,531.0]
const INSCRIPTIONS := ["己未水记", "永昌守门", "鱼灯同渡"]
const CONFIRM := Rect2(550,320,143,32)
const SIGNAL := ["—","·","·"]
const LINE_X := 376.0
const BOAT := "ancient_rescue_lantern_boat"

var kind: String
var clue := 0
var lamp := Vector2(100, 270)
var keys: Dictionary = {}
var mouse_down := false
var key_down := false
var held := 0.0
var age := 0.0
var moving := false
var code: Array[String] = []
var response := 0.0
var echo_good := false
var boats := [0.0, 0.0]
var winch := [108.0, 66.0]
var tension := 0.15
var slip := 0.0
var beat := -1
var phase := 0
var height := 249.0
var points := 0
var signature := 0
var chip := 0.0
var dragging := false
var done := false
var note := ""
var result: Dictionary = {}

func _init(chapter, activity: String, index := 0) -> void:
	kind = activity
	clue = index
	match kind:
		"rubbing":
			open(chapter, "提灯显影", Journal.LOCATIONS[clue], "ancient")
			note = "灯慢些移，暗刻会浮出金色。"
		"white":
			open(chapter, "望台白灯", "水门夜援 · 传讯", "ancient")
			note = "夜水上还有民船，告诉望台暂缓落闸。"
		"rescue":
			open(chapter, "高埠拉索救船", "水门夜援 · 齐力号子", "ancient")
			note = "见回水再拉，红索绷紧时松手。"
		"report":
			open(chapter, "盯白线 · 落闸", "水门夜援 · 两船入门", "ancient")
			note = "沿着白线数灯。等两盏都进门。"
			for i in range(2):
				var boat: Node3D = game.level.get_node("Mechanics/RescueBoat%d" % i)
				var entered := clampf((boat.position.x - 91.0) / 17.8, 0.0, 1.1)
				winch[i] = lerpf(95.0-i*25, LINE_X + 11.0 + i*18, entered)
		"waterline":
			open(chapter, "亲手凿刻 · 永昌水线", "雨后清晨", "ancient")
			note = "先对齐青石上的湿泥退水痕。"

func input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventKey and not event.echo:
		var k: int = event.physical_keycode
		if kind=="white" and event.pressed and k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and finish_on_exit():return
		keys[k] = event.pressed
		if k == KEY_SPACE and kind in ["white", "rescue"]:
			_hold(false, event.pressed)
		elif event.pressed:
			match kind:
				"rubbing":
					if k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _rub()
				"report":
					if k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _drop_gate()
				"waterline":
					if phase == 2 and k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
						signature = posmod(signature + (1 if k in [KEY_D,KEY_RIGHT] else -1), 3)
					elif phase == 2 and k in [KEY_1,KEY_2,KEY_3]:
						signature = k - KEY_1
					elif k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
						_carve()
	elif event is InputEventMouseMotion:
		var at := stage.local_point(event)
		if kind == "rubbing":
			lamp = _stone_point(at)
		elif kind == "waterline" and phase == 0 and dragging:
			height = clampf(at.y, 110.0, 292.0)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		if kind in ["white", "rescue"]:
			if not event.pressed or Stage.ART.has_point(at):
				_hold(true,event.pressed)
		elif not event.pressed:
			dragging = false
		elif Stage.ART.has_point(at):
			match kind:
				"rubbing":
					if not CONFIRM.has_point(at): lamp = _stone_point(at)
					_rub()
				"report":
					if CONFIRM.has_point(at): _drop_gate()
				"waterline":
					_touch_wall(at)

func finish_on_exit() -> bool:
	if kind!="white" or not echo_good:return false
	response=0.0
	done=true
	return true

func _stone_point(at: Vector2) -> Vector2:
	return at.clamp(Vector2(78,104),Vector2(696,309))

func _hold(mouse: bool, down: bool) -> void:
	var before := mouse_down or key_down
	if mouse:
		mouse_down = down
	else:
		key_down = down
	if kind != "white" or before == (mouse_down or key_down) or response > 0:
		return
	if down:
		held = 0.0
	else:
		_send_flash()

const LONG_FLASH := 0.38

func _send_flash() -> void:
	code.append("—" if held >= LONG_FLASH else "·")
	held = 0.0
	if code.size() < 3:
		return
	echo_good = code == SIGNAL
	response = 0.95
	note = "望台回闪。守军看见了，暂缓落闸。" if echo_good else "望台没有应答。再照灯语牌试一遍。"
	if echo_good:
		game.sound.cue("on")

func _rub() -> void:
	if lamp.distance_to(MARKS[clue]) > 46.0:
		note = "这里是雨蚀，不是刻记。继续扫一段。"
		return
	result = {"source":Journal.IDS[clue]}
	done = true

func _falling_wave() -> bool:
	return fposmod(age, 5.2) < 3.35

func _drop_gate() -> void:
	if not (winch[0] > LINE_X and winch[1] > LINE_X):
		note = "沈安：再等等，还有一船未进门。"
	else:
		done = true

func _touch_wall(at: Vector2) -> void:
	if CONFIRM.has_point(at):
		if phase != 1: _carve()
	elif phase == 0:
		dragging = true
		height = clampf(at.y, 110.0, 292.0)
	elif phase == 1:
		if absf(at.x - CHISEL_X[points]) < 31 and absf(at.y - height) < 22:
			_carve()
		else:
			note = "手稳些，凿尖落到下一点。"
	else:
		for i in range(3):
			if Rect2(89+i*152, 318, 141, 36).has_point(at):
				signature = i

func _carve() -> void:
	match phase:
		0:
			if absf(height - MUD) > 15:
				note = "标尺偏高了，往下移。" if height < MUD else "标尺偏低了，往上移。"
			else:
				phase = 1
				note = "顺着标线，逐一凿下五个落点。"
		1:
			if chip > 0.12:
				return
			game.sound.cue("chisel", 0.02)
			chip = 0.28
			points += 1
			if points == CHISEL_X.size():
				phase = 2
				note = "水线有了，给它留一个落款。"
		2:
			result = {"height_offset":height - MUD,"completion":float(points)/CHISEL_X.size(),"points":points,"inscription":INSCRIPTIONS[signature]}
			done = true

func _axis(positive: Array, negative: Array) -> float:
	return float(positive.any(func(k): return keys.get(k,false))) - float(negative.any(func(k): return keys.get(k,false)))

func tick(delta: float) -> void:
	age += delta
	match kind:
		"rubbing":
			var wish := Vector2(_axis([KEY_D,KEY_RIGHT],[KEY_A,KEY_LEFT]),_axis([KEY_S,KEY_DOWN],[KEY_W,KEY_UP]))
			lamp = _stone_point(lamp + wish.limit_length() * delta * 184.0)
		"white":
			if response > 0.0:
				response = maxf(0.0,response-delta)
				if response == 0.0:
					if echo_good:
						done = true
					else:
						code.clear()
			elif mouse_down or key_down:
				held += delta
		"rescue":
			_pull(delta)
		"report":
			for i in range(2):
				var speed := (66.0 if i == 0 else 57.0) + sin(age*3-i)*12
				winch[i] = move_toward(winch[i],540.0 + i*52.0,delta*speed)
		"waterline":
			chip = maxf(0.0,chip-delta)
			if phase == 0 and not dragging:
				height = clampf(height + _axis([KEY_S,KEY_DOWN],[KEY_W,KEY_UP])*delta*80.0,110.0,292.0)

func _pull(delta: float) -> void:
	var safe := _falling_wave()
	var pulling := mouse_down or key_down
	var rhythm := 0.68 + 0.32 * pow(maxf(0.0, sin(age * 7.2)), 2)
	tension = move_toward(tension, (0.51 if pulling else 0.11) if safe else (1.0 if pulling else 0.39), delta*1.6)
	slip = maxf(0, slip-delta)
	if pulling and not safe and tension > 0.76:
		slip = 0.19
		game.sound.cue("rope_strain", 0.08, 850)
	if safe and pulling and int(age*1.14) != beat:
		beat = int(age*1.14)
		game.sound.cue("rope_strain",0.05,100)
	for i in range(2):
		if boats[i] >= 1.0:
			continue
		var push := (0.23-i*0.04)*rhythm if safe and pulling else (-0.17 if not safe and pulling else 0.0)
		boats[i] = clampf(boats[i]+push*delta,0.0,1.0)
	if boats[0] >= 1.0 and boats[1] >= 1.0:
		done = true

func draw_stage(view: Stage) -> void:
	match kind:
		"rubbing": _draw_rubbing(view)
		"white": _draw_signal(view)
		"rescue": _draw_rescue(view)
		"report": _draw_gate(view)
		"waterline": _draw_wall(view)

func _draw_rubbing(view: Stage) -> void:
	view.tex(ART,"stele_rubbing_stone",view.ART)
	var at: Vector2 = MARKS[clue]
	var reveal := 1.0 - smoothstep(38,128,lamp.distance_to(at))
	view.glow(lamp, 123 + sin(age*11.0)*3.0, Color(1,0.63,0.24,0.72))
	view.draw_arc(lamp,44,0,TAU,40,Color(1,0.81,0.42,0.37),1,true)
	var ink := Color("394b50").lerp(Color("ffda90"),reveal)
	var fragment: String = Journal.FRAGMENTS[clue]
	var split := fragment.split(" · ")
	view.center(split[0],at + Vector2(0,-14),25,ink)
	view.center(split[1],at + Vector2(0,17),18,ink)
	if reveal > 0.5:
		view.draw_line(at+Vector2(-106,25),at+Vector2(106,25),Color(ink,0.48),1.3)
	view.bubble(note,Vector2(365,327))
	view.button(CONFIRM,"拓印 · Space",reveal > 0.8)
	view.hint = "鼠标移动或 WASD / 方向键扫照　照亮后点击或 Space/Enter 拓印　 Esc 返回"

func _draw_signal(view: Stage) -> void:
	view.tex(ART,"signal_lantern_tower_bg",view.ART)
	for i in range(36):
		var at := Vector2(54 + (i*67)%668,77 + fposmod(i*31 + age*93,238))
		view.draw_line(at,at+Vector2(-4,10),Color(0.58,0.67,0.71,0.22),1.0)
	view.draw_rect(Rect2(49,86,285,181),Color(0.17,0.13,0.11,0.94))
	view.draw_rect(Rect2(49,86,285,181),Color("ab9269"),false,1)
	view.text("永昌水门灯语",Vector2(69,117),20)
	for i in range(Journal.SIGNAL_CODES.size()):
		view.text(Journal.SIGNAL_CODES[i],Vector2(67,147 + i*31),14,Color("edcc8c") if i == 2 else view.IVORY)
	var lit := (key_down or mouse_down) and response == 0.0
	_white_lamp(view,Vector2(416,220),lit or echo_good,1.0)
	if echo_good:
		_white_lamp(view,Vector2(615,155),fmod(response,0.36)>0.11,0.58)
	view.bubble(note,Vector2(454,370),echo_good)
	for i in range(3):
		var symbol := code[i] if i < code.size() else ("—" if lit and i == code.size() and held >= LONG_FLASH else "·" if lit and i == code.size() else "□")
		var at := Vector2(497 + i*66,270)
		var ink := Color("fff0b9") if i < code.size() else Color("a3b1b5")
		view.draw_rect(box(at,Vector2(50,35)),Color(0.12,0.20,0.25,0.82))
		view.draw_rect(box(at,Vector2(50,35)),ink.darkened(0.32),false,1)
		match symbol:
			"—": view.draw_rect(box(at,Vector2(29,4)),ink)
			"·": view.draw_circle(at,4,ink)
			"？": view.center(symbol,at+Vector2(0,6),21,ink)
	var meter:=Rect2(489,334,210,8)
	view.draw_rect(meter,Color("253742"))
	view.draw_rect(Rect2(meter.position,Vector2(meter.size.x*clampf(held/0.76,0,1),8)),view.ANCIENT if held>=LONG_FLASH else view.MODERN)
	var split:=meter.position+Vector2(meter.size.x*LONG_FLASH/0.76,0)
	view.draw_line(split-Vector2(0,4),split+Vector2(0,12),view.IVORY,2)
	view.text("短 ·",meter.position-Vector2(0,8),12)
	view.text("长 —",split-Vector2(-8,8),12)
	view.hint = "按住 Space/左键点灯 · 过刻度为长拍 · 松手记拍 · Esc 离开"

func _white_lamp(view: Stage, at: Vector2, lit: bool, size: float) -> void:
	view.glow(at,65*size,Color(0.86,0.92,1.0,0.82 if lit else 0.12))
	var area := box(at,Vector2(24,30)*size)
	view.draw_rect(area, Color("fff1cb") if lit else Color("737b73"))
	view.draw_rect(area,Color("564737"),false,2)
	for offset in [-0.25,0.25]:
		view.draw_line(at+Vector2(24*offset,-16)*size,at+Vector2(24*offset,16)*size,Color("a89e79"),1)
	view.draw_line(area.position-Vector2(3,0), Vector2(area.end.x+3,area.position.y),Color("503f32"),3)

func _draw_rescue(view: Stage) -> void:
	view.tex(ART,"rescue_rope_stage_bg",view.ART)
	var safe := _falling_wave()
	for i in range(8):
		var crest := Vector2(245+fposmod(i*111-age*(74 if safe else 225),466),114+i*28)
		view.draw_line(crest,crest+Vector2(36,-4),Color(0.65,0.81,0.79,0.20 if safe else 0.64),2,true)
	for i in range(2):
		var start := Vector2(110,192+i*88)
		var boat := Vector2(lerpf(645-i*64,194,boats[i]),192+i*88+sin(age*4+i)*(3 if safe else 11))
		var rope := PackedVector2Array()
		for segment in range(15):
			var fraction := segment/14.0
			var sag := sin(PI*fraction)*(1.0-tension)*25
			var jitter := sin(4.0*PI*fraction+age*25)*sin(PI*fraction)*(0.5 if safe else 3.5)
			rope.append(start.lerp(boat-Vector2(39,0),fraction)+Vector2(0,sag+jitter))
		view.draw_polyline(rope,Color("dec58b").lerp(Color("ec8066"),smoothstep(0.46,0.93,tension)),2.2,true)
		view.part("art_gap_batch3",BOAT,box(boat,Vector2(102,48)),sin(age*4+i)*(3 if safe else 11),Color("fff0c3"))
		view.center("已靠岸" if boats[i] >= 1.0 else "民船 %d" % (i+1), boat+Vector2(0,28),13)
	view.bubble("回水稳期 · 齐声拉索" if safe else "急浪涌峰 · 松手稳桩",Vector2(390,90),not safe)
	var action := "硬拉打滑，船被浪带回了半步。" if slip > 0 else ("一、二，稳着拉！" if safe and (key_down or mouse_down) else note)
	view.bubble(action,Vector2(430,330),slip > 0)
	view.hint = "按住 Space / 左键拉　急浪时松开，绳索卸力后再拉　 Esc 返回"

func _draw_gate(view: Stage) -> void:
	view.tex(ART,"gate_winch_view_bg",view.ART)
	view.draw_dashed_line(Vector2(LINE_X,110),Vector2(LINE_X,308),Color("e5e6cd"),2,7,true)
	view.bubble("水门白线",Vector2(LINE_X,91))
	for i in range(2):
		var at := Vector2(winch[i],182+i*73+sin(age*4+i)*4)
		view.part("art_gap_batch3",BOAT,box(at,Vector2(94,42)),0,Color("e6dfbb"),true)
		view.glow(at-Vector2(0,7),44,Color(1,0.70,0.31,0.9))
		view.center(str(i+1),at+Vector2(0,30),13)
	view.bubble(note,Vector2(297,333))
	view.button(CONFIRM,"落闸绞盘 · Space",winch[0] > LINE_X and winch[1] > LINE_X)
	view.hint = "确认两盏灯都过白线后，按 Space 或点击绞盘　 Esc 返回"

func _draw_wall(view: Stage) -> void:
	view.tex(ART,"waterline_chisel_wall",view.ART)
	var echo:=preload("res://scripts/ancient/three_era_echoes.gd").wall_inscription(game.state)
	if not echo.is_empty():view.bubble(echo,Vector2(380,91),true)
	if phase == 0:
		view.draw_line(Vector2(86,height),Vector2(637,height),Color("e5c883"),2,true)
		for i in range(20):
			var at := Vector2(92+i*27,height)
			view.draw_line(at,at+Vector2(0,-7 if i%5 == 0 else -3),Color("e5c883"),1)
		view.draw_rect(box(Vector2(635,height),Vector2(12,18)),Color("554736"))
	else:
		for i in range(CHISEL_X.size()):
			var at := Vector2(CHISEL_X[i],height)
			if i < points:
				view.draw_line(at-Vector2(46,0),at+Vector2(46,0),Color("3f4440"),4)
				view.draw_line(at-Vector2(46,-3),at+Vector2(46,3),Color("b9b098"),1)
			elif i == points:
				view.draw_arc(at,13,0,TAU,26,Color("efd78f"),2,true)
			else:
				view.draw_circle(at,3,Color(0.88,0.79,0.57,0.54))
		if chip > 0 and points > 0:
			var corner := Vector2(CHISEL_X[points-1],height)
			var travel := (0.28-chip)*115
			for i in range(9):
				var spread := Vector2(cos(i*2.3),sin(i*2.3))*travel
				view.draw_rect(Rect2(corner+spread,Vector2(2+i%2,2)),Color(0.95,0.87,0.69,chip*3.4))
	view.bubble(note,Vector2(382,280))
	if phase == 2:
		for i in range(3):
			view.button(Rect2(89+i*152,318,141,36),INSCRIPTIONS[i],i == signature)
		view.center(INSCRIPTIONS[signature],Vector2(609,height+8),20,Color("3e3d36"))
	if phase != 1:
		view.button(CONFIRM,"确认标高" if phase == 0 else "刻下落款 · Enter")
	view.hint = ["W/S 或上下拖动标尺　 Space / 点击确认　 Esc 返回","Space 或依次点击凿点　 Esc 返回","A/D 或 1–3 选落款　 Enter 或点击确认　 Esc 返回"][phase]
