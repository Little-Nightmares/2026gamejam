extends "res://scripts/ancient/minigames/resident_activity.gd"

const Data = preload("res://scripts/ancient/future_puzzle_data.gd")
const MEASURE := Rect2(482,264,210,34)
const OFF := Rect2(79,319,153,34)
const ON := Rect2(247,319,153,34)
const PUSH := Rect2(516,312,190,38)
var kind: String
var branch := 1
var data: Dictionary
var age := 0.0
var measuring := 0.0
var readout := false
var focus := 0
var held_slider := -1
var outputs := [0.92,0.92,0.92]
var note := ""

func _init(chapter, panel: String, number := 1) -> void:
	kind = panel
	branch = clampi(number,1,5)
	data = Data.power(chapter.state).duplicate(true)
	for key in ["measured","isolated"]:
		data[key] = data[key].map(func(n):return int(n))
	match kind:
		"topology":
			open(chapter,"18:50 · 河湾配电拓扑","", "future")
		"meter":
			open(chapter,"%02d 号接线盒 · 万用表实测"%branch,"","future")
			note = "先把表笔搭上端子，测通断、绝缘与潮气。"
		"balance":
			open(chapter,"19:00 · 河湾主闸","", "future")
			note = "先让三段照明都够亮，再把总电流降进额定范围。"

func tick(delta: float) -> void:
	age += delta
	if measuring<=0.0:
		return
	measuring = maxf(0.0,measuring-delta)
	if measuring>0.0:
		return
	readout = true
	if branch not in data.measured:
		data.measured.append(branch)
		_save()
	note = "表读数已记录。参照绝缘与负载，再决定闸刀。"
	if branch>=4 and branch not in data.isolated:
		game.sound.cue("electric_spark",0.035)

func _save() -> void:
	save_trace("future","power_diagnosis",data)

func _measure() -> void:
	if measuring>0.0:
		return
	measuring = 0.38
	readout = false
	game.sound.cue("interact")

func _switch(cut: bool) -> void:
	if game.state.facts.get("future.power_on",false):
		note = "已并入夜间运行，只保留实测记录。"
		return
	if not readout:
		note = "周舟：接上万用表，读完再动开关。"
		return
	var old: bool = branch in data.isolated
	if old==cut:
		return
	if cut:
		data.isolated.append(branch)
		data.isolated.sort()
	else:
		data.isolated.erase(branch)
	game.state.facts["future.breaker%d"%branch] = cut
	data.zero_mistake = false
	if (branch<=3 and cut) or (branch>=4 and not cut):
		data.mistakes = int(data.mistakes)+1
		note = "周舟：绝缘是好的。受下游牵连而已，先合回去。" if cut else "周舟：绝缘没恢复。先把这一支重新隔离。"
	elif Data.exact_isolation(data.isolated):
		note = "两支故障已隔离，三支健康在位。可去主闸。"
	else:
		note = "已隔离这一支。" if cut else "合回健康支路，留给河湾照明。"
	game.sound.cue("breaker_switch",0.025)
	_save()

func slider(index: int) -> Rect2:
	return Rect2(143,167+index*62,297,19)

func _slider_at(index: int, x: float) -> void:
	var track := slider(index)
	outputs[index] = lerpf(0.55,1.0,clampf(inverse_lerp(track.position.x,track.end.x,x),0,1))

func _confirm() -> void:
	var readings := Data.balanced(outputs)
	if not Data.exact_isolation(data.isolated):
		note = "隔离状态正在复核。先回接线盒处理支路。"
	elif not readings.safe:
		note = "总电流仍超过额定值。回调过亮的那一段。"
	elif not readings.uniform:
		note = "总电流安全了，再照顾过亮或过暗的河段。"
	else:
		data.power_balance = outputs.duplicate()
		data.zero_mistake = int(data.mistakes)==0 and 4 in data.measured and 5 in data.measured
		game.close_puzzle()
		game.journey.energize_bay(data)

func input(event: InputEvent) -> void:
	if tap(event):
		var key: int = event.physical_keycode
		match kind:
			"topology":
				if key in [KEY_W,KEY_UP]: branch = posmod(branch-2,5)+1
				if key in [KEY_S,KEY_DOWN]: branch = branch%5+1
				if key in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]: branch = key-KEY_1+1
			"meter":
				if key==KEY_SPACE: _measure()
				if key in [KEY_A,KEY_LEFT]: focus=0
				if key in [KEY_D,KEY_RIGHT]: focus=1
				if key==KEY_ENTER: _switch(focus==0)
			"balance":
				if key in [KEY_W,KEY_UP]: focus=posmod(focus-1,3)
				if key in [KEY_S,KEY_DOWN]: focus=(focus+1)%3
				if key in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
					var change := 0.025 if key in [KEY_D,KEY_RIGHT] else -0.025
					outputs[focus]=clampf(float(outputs[focus])+change,0.55,1.0)
				if key in [KEY_ENTER,KEY_SPACE]: _confirm()
	elif event is InputEventMouseMotion and held_slider>=0:
		_slider_at(held_slider, stage.local_point(event).x)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		held_slider = -1
		if not event.pressed:
			return
		match kind:
			"topology":
				for i in range(5):
					if branch_card(i+1).has_point(at): branch=i+1
			"meter":
				if MEASURE.has_point(at): _measure()
				if OFF.has_point(at): _switch(true)
				if ON.has_point(at): _switch(false)
			"balance":
				if PUSH.has_point(at):
					_confirm()
				else:
					for i in range(3):
						if slider(i).grow(7).has_point(at):
							held_slider=i
							focus=i
							_slider_at(i,at.x)

func branch_card(number: int) -> Rect2:
	return Rect2(156,111+(number-1)*45,302,38)

func draw_stage(view: Stage) -> void:
	match kind:
		"topology": _draw_topology(view)
		"meter": _draw_meter(view)
		"balance": _draw_balance(view)
	view.button(Data.BACK,"返回")

func _draw_topology(view: Stage) -> void:
	view.tex(Data.ART,"power_topology_console_bg",view.ART)
	view.text("河湾总线",Vector2(61,107),15,Color("b8d5c6"))
	view.text("灯组　　电流 A　　绝缘 MΩ　　潮气 %",Vector2(166,101),14)
	view.draw_line(Vector2(82,122),Vector2(82,310),Color("7fa6a1"),2)
	view.draw_line(Vector2(112,173),Vector2(112,311),Color("d1b782"),2)
	view.draw_line(Vector2(82,175),Vector2(112,175),Color("d1b782"),2)
	for i in range(5):
		var n := i+1
		var card := branch_card(n)
		var y := card.get_center().y
		var shared := n in [2,4,5]
		var color := Color("d1b782") if shared else Color("81bdb0")
		var cut: bool = n in data.isolated
		view.draw_line(Vector2(112 if shared else 82,y),Vector2(card.position.x,y),color.darkened(0.4) if cut else color,2)
		view.draw_circle(Vector2(112 if shared else 82,y),3,color)
		view.draw_rect(card,Color("334b50") if branch==n else Color("20383e"))
		view.draw_rect(card,Color("adcfba") if branch==n else Color("48716f"),false,1)
		var sample: Array = Data.BRANCH[i]
		view.text("%02d"%n,Vector2(166,y+5),17)
		view.text("%.1f"%float(sample[0]),Vector2(230,y+5),15,Color("ffcb8e") if sample[0]>8.0 else Color("c8e5cc"))
		view.text("%.2f"%float(sample[1]),Vector2(315,y+5),15,Color("fa9d89") if sample[1]<1.0 else Color("c8e5cc"))
		view.text("%d"%int(sample[2]),Vector2(407,y+5),15,Color("ffcb8e") if sample[2]>50 else Color("c8e5cc"))
	view.text("排查准则",Vector2(496,116),21,Color("e5d5aa"))
	for i in range(4):
		var rule: String = ["电流 > 8 A　沿共用母线复查","绝缘 < 1 MΩ　需隔离复测","潮气 ≥ 75%　检查封条渗水","轻湿不等于绝缘失效"][i]
		view.text(rule,Vector2(497,148+i*27),14)
	view.draw_line(Vector2(497,246),Vector2(700,246),Color("4d6b6a"),1)
	view.text("选中 %02d · %s"%[branch,Data.BRANCH[branch-1][3]],Vector2(497,271),15)
	view.text(("已在 1F 实测" if branch in data.measured else "到 1F 接线盒复核")+" · "+("已隔离" if branch in data.isolated else "支路合闸"),Vector2(497,298),14)
	view.text("已实测 %d / 5　误判 %d"%[data.measured.size(),int(data.mistakes)],Vector2(497,327),14,Color("b5c8b9"))
	view.hint = "点击灯组、方向键或 1–5 查看　根据数据到 1F 实测　 Esc 返回"

func _draw_meter(view: Stage) -> void:
	view.tex(Data.ART,"junction_box_meter_bg",view.ART)
	var cut: bool = branch in data.isolated
	var bad := branch>=4
	var color := Color("ad9b64") if not readout else (Color("f19a74") if bad else Color("b9dab5"))
	var x := 117.0+(branch-1)*60.0
	view.draw_rect(Rect2(x-15,157,30,66),color,false,2)
	view.text("防潮封条",Vector2(85,113),17)
	view.text("渗水压暗" if readout and branch==4 else ("封条完好" if readout else "未检查"),Vector2(85,136),14,color)
	if readout and bad and not cut:
		var strike := PackedVector2Array([Vector2(x,176),Vector2(x+15+sin(age*12)*8,166),Vector2(x+6,192),Vector2(x+27,184),Vector2(x+20,200)])
		view.glow(Vector2(x+13,182),62,Color(0.55,0.8,1.0,0.74))
		view.draw_polyline(strike,Color("e1fbff"),2.8,true)
		for i in range(7):
			var t := age*20.0+i
			var spark := Vector2(x+13,180)+Vector2(cos(t),sin(t*1.7))*float(16+i*4)
			view.draw_line(spark,spark+Vector2(3,-4),Color("f5d285"),1.5)
	view.draw_line(Vector2(471,300),Vector2(x-38,230),Color("302d31"),4,true)
	view.draw_line(Vector2(496,298),Vector2(x+20,190),Color("cc7359"),3,true)
	var breaker := Rect2(305,247,55,47)
	view.draw_rect(breaker,Color("b1aa82"))
	view.draw_rect(breaker.grow(-3),Color("403d36"))
	view.draw_rect(Rect2(breaker.position+Vector2(10,9 if cut else 23),Vector2(35,15)),Color("b4604c") if cut else Color("ada890"))
	view.draw_line(breaker.position+Vector2(10,7 if cut else 21),breaker.position+Vector2(45,7 if cut else 21),Color("e9d1a6"),2)
	view.text("端子状态  "+("已断开" if cut else "保持合闸"),Vector2(88,278),19)
	view.text("万用表",Vector2(496,123),19)
	var row: Array = Data.BRANCH[branch-1]
	var current := "电流　%.1f A"%(0.0 if cut else float(row[0])) if readout else "电流　—"
	var insulation := "绝缘　%.2f MΩ"%float(row[1]) if readout else "绝缘　—"
	var humidity := "潮气　%d %%　%s"%[int(row[2]),"断路" if cut else "导通"] if readout else "通断　待测"
	for i in range(3):
		view.text([current,insulation,humidity][i],Vector2(495,151+i*29),17,color)
	view.button(MEASURE,"采样中…" if measuring>0.0 else "实测 · Space",readout)
	view.button(OFF,"断开此组",focus==0)
	view.button(ON,"保持 / 恢复合闸",focus==1)
	view.hint = note + "　A/D 选闸刀 · Enter 确认"

func _draw_balance(view: Stage) -> void:
	view.tex(Data.ART,"power_topology_console_bg",view.ART)
	var readings := Data.balanced(outputs)
	view.text("三段照明输出",Vector2(79,119),21,Color("d1e3c9"))
	for i in range(3):
		var track := slider(i)
		var output := float(outputs[i])
		var brightness := float(readings.light[i])
		view.text("%02d"%int(i+1),Vector2(80,track.position.y+15),19)
		view.text("驱动输出 %d%%　河段亮度 %d%%"%[roundi(output*100),roundi(brightness*100)],track.position-Vector2(0,7),14)
		view.draw_rect(track,Color("152629"))
		var pin := lerpf(track.position.x,track.end.x,inverse_lerp(0.55,1.0,output))
		view.draw_rect(Rect2(track.position,Vector2(pin-track.position.x,track.size.y)),Color("557e76"))
		view.draw_rect(box(Vector2(pin,track.get_center().y),Vector2(13,27)),Color("ead4a2") if focus==i else Color("acbdab"))
	view.text("额定电流 16.0 A",Vector2(496,129),17)
	view.text("%.1f A"%float(readings.amps),Vector2(496,169),29,Color("c9e3b9") if readings.safe else Color("f5ab83"))
	view.text("各段亮度 64–89%",Vector2(496,218),15)
	view.text("最亮与最暗相差 ≤ 14%",Vector2(496,243),15)
	view.text("均匀度达标" if readings.uniform else "需要调整河段亮度",Vector2(496,270),15,Color("c9e3b9") if readings.uniform else Color("f5ab83"))
	view.text(note,Vector2(69,333),14)
	view.button(PUSH,"确认推闸 · Enter",readings.safe and readings.uniform)
	view.hint = "上下切换滑块　左右 / 拖动调整输出　两项达标后确认推闸　 Esc 返回"
