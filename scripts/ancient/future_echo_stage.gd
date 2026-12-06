extends "res://scripts/ancient/minigames/resident_activity.gd"

const Data = preload("res://scripts/ancient/future_puzzle_data.gd")
const Echoes = preload("res://scripts/ancient/three_era_echoes.gd")
const Sticker = preload("res://scripts/ancient/minigames/lantern_sticker_game.gd")
const Watch = preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const CONTINUE := Rect2(527,326,184,28)
const CABINET_CLOSE := Rect2(510,326,188,28)
var kind: String
var page := 0
var age := 0.0
var mask: Texture2D

func _init(chapter, panel: String) -> void:
	kind = panel
	open(chapter,"四百年个人刻痕总回响" if kind=="echoes" else "古水门鱼灯展柜","", "future")
	if kind=="echoes":
		var layout: Array = game.state.trace("future","lantern_stickers",[])
		if not layout.is_empty():
			mask = Sticker.projection_mask(layout)

func tab(index: int) -> Rect2:
	return Rect2(56+index*160,79,151,29)

func advance() -> void:
	game.close_puzzle()
	if kind=="echoes":
		game.journey.ending_choice()

func tick(delta: float) -> void:
	age += delta

func input(event: InputEvent) -> void:
	if tap(event):
		var key: int = event.physical_keycode
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:
			advance()
		elif kind=="echoes":
			if key in [KEY_RIGHT,KEY_D,KEY_TAB]: page=(page+1)%4
			if key in [KEY_LEFT,KEY_A]: page=posmod(page-1,4)
			if key in [KEY_1,KEY_2,KEY_3,KEY_4]: page=key-KEY_1
	elif press(event):
		var at := stage.local_point(event)
		if kind=="cabinet":
			if CABINET_CLOSE.has_point(at):advance()
			return
		if CONTINUE.has_point(at):
			advance()
			return
		for i in range(4):
			if tab(i).has_point(at):
				page=i

func draw_stage(view: Stage) -> void:
	view.tex(Data.ART,"ending_echo_scroll_bg",view.ART)
	var history:=Watch.history(game.state)
	if kind=="echoes" and history.get("result","")=="won" and history.burnt_districts.is_empty():
		view.draw_rect(view.ART,Color(0.94,0.67,0.29,0.08+0.025*sin(age*1.6)))
	_draw_water(view)
	view.button(Data.BACK,"返回")
	if kind=="cabinet":
		_cabinet(view)
	else:
		_scroll(view)

func _draw_water(view: Stage) -> void:
	for i in range(26):
		var x := 85+fposmod(i*62.7+age*(i%3+1)*11.0,592)
		var y := 89.0+fposmod(i*37.0,257)
		view.draw_line(Vector2(x,y),Vector2(x+8+(i%6)*4,y),Color(0.91,0.74,0.40,0.17+0.07*sin(age*2+i)),1)

func _cabinet(view: Stage) -> void:
	view.text("四百年三代水尺对照卡",Vector2(62,111),25,Color("f0d6a1"))
	var state = game.state
	var carving: Dictionary = state.ancient_trace("waterline_carving",{})
	var rows := [Data.carving_text(state),Data.archive_text(state),"数字基准 0.0 格 · 旧槽校读 %+.1f 格"%float(carving.height_offset) if not carving.is_empty() else "数字基准 0.0 格 · 旧槽偏差待考"]
	var records:=Echoes.watch_lines(state)
	for i in range(3):
		var area := Rect2(60,127+i*(56 if not records.is_empty() else 62),649,49)
		view.draw_rect(area,Color(0.08,0.13,0.19,0.9))
		view.draw_rect(area,Color("9d8358"),false,1)
		view.text(Data.WATERLINES[i],area.position+Vector2(12,20),16,Color("e6cb90"))
		view.text(rows[i],area.position+Vector2(12,40),13)
		var line_y := area.position.y+31+float(carving.get("height_offset",0))*0.62
		view.draw_line(Vector2(531,line_y),Vector2(682,line_y),Color("baa075"),2)
		for mark in range(7):
			var x := 535+mark*23
			view.draw_line(Vector2(x,line_y),Vector2(x,line_y-(9 if mark%3==0 else 5)),Color("c4b28d"),1)
	if not records.is_empty():
		for i in range(mini(2,records.size())):
			view.text(records[i],Vector2(72,308+i*19),14,Color("ebcb8a"))
		var fire:=Echoes.fire_inscription(state)
		if not fire.is_empty():Echoes.fit(view,fire,Vector2(72,346),416,12,Color("ebb79b"))
		var secret:=Echoes.secret_inscription(state)
		if not secret.is_empty():Echoes.fit(view,secret,Vector2(72,361 if not fire.is_empty() else 346),416,12,Color("ebcb8a"))
	view.button(CABINET_CLOSE,"收起对照卡 · Enter")
	view.hint = "古代槽线、现代拓本与未来水尺的共同基准　 Esc 返回"

func _scroll(view: Stage) -> void:
	var captions: Array = ["三幕一览"] + Echoes.LABELS
	for i in range(4):
		view.button(tab(i),captions[i],page==i)
	if page==0:
		var monologue:=Echoes.secret_monologue(game.state)
		var history:=Watch.history(game.state)
		var scorched:bool=not history.get("burnt_districts",[]).is_empty()
		var tight:=scorched or not monologue.is_empty()
		Echoes.draw_spread(view,game.state,Rect2(53,114,661,185 if tight else 199),true)
		if not monologue.is_empty():
			view.draw_rect(Rect2(55,307,459,57),Color(0.16,0.10,0.07,0.95))
			view.draw_rect(Rect2(55,307,459,57),Color("b58c55"),false,1)
			for i in range(monologue.size()):
				Echoes.fit(view,monologue[i],Vector2(66,321+i*16),436,12,Color("f0d190"))
			view.center("朱砂秘铭 · 八星破晓",Vector2(619,320),13,Color("f3bd79"))
		elif scorched:
			var district:String=history.burnt_districts[0]
			var echo:="四百年前遭火的%s，今夜又映着新的灯。"%district if game.state.facts.get("future.power_on",false) else "四百年过去了，%s的焦痕还留在旧拓本上。"%district
			Echoes.fit(view,echo,Vector2(61,343),454,13,Color("ebc58a"))
	else:
		_detail(view,page-1)
	view.button(CONTINUE,"查看旅程收束 · Enter")
	view.hint = "←→ / Tab / 点击页签翻页　 Enter 接回终局选择　 Esc 返回河岸"

func _detail(view: Stage, era: int) -> void:
	var area := Rect2(55,128,655,181)
	view.draw_rect(area,Color(0.12,0.17,0.21,0.87))
	view.draw_rect(area,Color("ad8f58"),false,1)
	view.text(Echoes.LABELS[era]+" · "+Echoes.SCENES[era],Vector2(70,153),20,Color("ebcc8a"))
	var details := Echoes.lines(game.state,era)
	var leading:=minf(21,126.0/maxi(1,details.size()-1))
	for i in range(details.size()):
		Echoes.fit(view,details[i],Vector2(71,174+i*leading),280,13,Color("ecdfc0"))
	var illustration := Rect2(363,151,318,127)
	match era:
		0: view.tex("puzzle_b1","signal_lantern_tower_bg",illustration)
		1: view.tex("puzzle_b2","archive_desk_collage_bg",illustration)
		2:
			view.tex("mg_16_rc_light_boat","rc_bay_water_bg",illustration)
			if mask:
				view.draw_texture_rect(mask,Rect2(455,169,140,72),false)
	view.center(Echoes.THEMES[era],Vector2(522,296),13,Color("e6ce9c"))
