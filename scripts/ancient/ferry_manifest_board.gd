extends "res://scripts/ancient/minigames/resident_activity.gd"

const Data = preload("res://scripts/ancient/modern_puzzle_data.gd")
var data: Dictionary
var selected := -1
var focus := 1
var guest := 0
var option := 0
var drag := false
var pointer := Vector2.ZERO
var headcount := 67.0
var feedback := 0.0
var good := false
var note := "走访候船人，找齐筹码，再为他们配对。"

func _init(chapter) -> void:
	open(chapter,"人情分流推理板","","modern")
	game.journey.set_fact("modern.manifest_seen")
	Data.ensure_board(game)
	data = Data.board(game.state)
	headcount = data.boarding
	if data.all_settled:
		note = "阿诚：四拨人都有人照应。林岚：这个晚上的灯，谁也没落下。"
	elif data.boarding <= Data.LIMIT:
		note = "已符合核载。可以去验票，也能继续安顿街坊。"

func guest_card(index: int) -> Rect2:
	return Rect2(57,135 + index*39,296,35)

func option_card(index: int) -> Rect2:
	return Rect2(398,135 + index*45,314,39)

func activate() -> void:
	if focus == 1:
		select_option(option)
	else:
		match_guest(guest)

func select_option(index: int) -> void:
	option = index
	var id: String = Data.OPTIONS[index][0]
	if id in data.matches.values():
		note = "这项筹码已有人用上了。"
	elif id in Data.recorded(game.state,"crisis_options"):
		selected = index
		focus = 0
		note = "去左栏选择这项筹码最能帮到的人。"
	else:
		note = ["到二楼露台看看离港全景。","到老市集找周师傅，问手推车和早班货船。","去社区小屋问林岚还有什么安排。","先推长桌，再点齐三盏灯。"][index]

func match_guest(index: int) -> void:
	guest = index
	var id: String = Data.GUESTS[index][0]
	if selected < 0:
		note = "先从右栏选一项已经收集的筹码。"
		return
	if id == "patient":
		note = "林岚：他是过江看病的，必须优先上船。"
		good = false
		feedback = 1.45
		return
	if data.matches.has(id):
		note = "这组街坊已经有安排。"
		return
	if id not in Data.recorded(game.state,"crisis_requests"):
		note = "先到现场问清这组人的难处。"
		return
	var token: String = Data.OPTIONS[selected][0]
	if Data.GROUP_OPTION[id] != token:
		note = Data.FAIL[id]
		good = false
		feedback = 1.45
		return
	var matches: Dictionary = data.matches.duplicate()
	matches[id] = token
	data = Data.make_board(matches)
	save_trace("modern","crisis_board", data)
	if id in ["motion","photos"]:
		game.journey.set_fact("modern."+id)
	good = true
	feedback = 2.5
	selected = -1
	focus = 1
	note = Data.MATCH[id]
	game.sound.cue("suitcase_roll",0.02)
	if data.boarding <= Data.LIMIT:
		game.journey.set_fact("modern.crisis_resolved")
	if data.all_settled:
		note = "阿诚：四拨人都有人照应。林岚：这盏灯，谁也没落下。"
		save_trace("modern","crisis_comment","every_group_cared_for")
		game.sound.cue("future_chime",0.025)

func input(event: InputEvent) -> void:
	if tap(event):
		match event.physical_keycode:
			KEY_TAB,KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
				focus = 1-focus
			KEY_UP,KEY_W:
				if focus == 0: guest = posmod(guest-1,5)
				else: option = posmod(option-1,4)
			KEY_DOWN,KEY_S:
				if focus == 0: guest = (guest+1)%5
				else: option = (option+1)%4
			KEY_SPACE,KEY_ENTER: activate()
			KEY_BACKSPACE: selected = -1
	elif event is InputEventMouseMotion and drag:
		pointer = stage.local_point(event)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := stage.local_point(event)
		if event.pressed:
			for i in range(4):
				if option_card(i).has_point(at):
					focus = 1
					select_option(i)
					drag = selected == i
					pointer = at
					return
			for i in range(5):
				if guest_card(i).has_point(at):
					focus = 0
					match_guest(i)
					return
		elif drag:
			drag = false
			for i in range(5):
				if guest_card(i).has_point(at):
					match_guest(i)
					return

func tick(delta: float) -> void:
	headcount = move_toward(headcount,float(data.boarding),delta*43.0)
	feedback = maxf(0.0,feedback-delta)

func draw_stage(view: Stage) -> void:
	view.tex(Data.ART,"ferry_manifest_board_bg",view.ART)
	view.button(Data.BACK,"返回")
	var safe: bool = data.boarding <= Data.LIMIT
	view.center("待登船  %d / %d" % [ceili(headcount),Data.LIMIT],Vector2(384,96),22,Color("c4e3b4") if safe else Color("efd1a0"))
	view.center("已达核载，可去验票登船" if safe else "降到 40 人以内即可继续（不必集齐全部）",Vector2(384,113),11,Color("c4e3b4") if safe else Color("d8c59e"))
	view.text("原名单 67 人",Vector2(64,101),13,Color("dbc795"))
	view.text("候船人群　%d / 5 份诉求" % Data.recorded(game.state,"crisis_requests").size(),Vector2(59,126),15,Color("f0d7ad"))
	view.text("街区筹码　%d / 4 已取得" % Data.recorded(game.state,"crisis_options").size(),Vector2(400,126),15,Color("f0d7ad"))
	var requests := Data.recorded(game.state,"crisis_requests")
	var resources := Data.recorded(game.state,"crisis_options")
	for i in range(5):
		var row: Array = Data.GUESTS[i]
		var known: bool = row[0] in requests
		var status := " · 保留席位" if i==0 else (" · 已安顿" if data.matches.has(row[0]) else " · %d人" % int(Data.SEATS[row[0]]))
		draw_card(view,guest_card(i),row[1]+status,row[2] if known else "去码头听本人说",focus==0 and guest==i,known or i==0,data.matches.has(row[0]))
	const OPTION_HINTS := {"ginger":"1F 新食集旁姜茶摊", "panorama":"2F 东侧露台观景位（可安顿大组）", "cart":"1F 码头东侧手推车", "table":"1F 河岸推长桌并点齐 3 盏灯（可安顿大组）"}
	for i in range(4):
		var row: Array = Data.OPTIONS[i]
		var known: bool = row[0] in resources
		var matched: String = data.matches.find_key(row[0]) if row[0] in data.matches.values() else ""
		var detail: String = row[2] if known else OPTION_HINTS.get(row[0],"在老街现场取得")
		if not matched.is_empty():
			for person in Data.GUESTS:
				if person[0]==matched:
					detail = "已安顿 %s　−%d" % [person[1],int(Data.SEATS[matched])]
					break
		var card_title: String = row[1] + ("" if known else " · 待收集")
		draw_card(view,option_card(i),card_title,detail,selected==i or (focus==1 and option==i),known,not matched.is_empty(),selected==i)
	if drag and selected>=0 and Stage.ART.has_point(pointer):
		view.bubble(Data.OPTIONS[selected][1],pointer+Vector2(0,-19),true)
	view.bubble(note,Vector2(384,345),good and feedback>0)
	view.hint = "点击筹码和人群或拖放　 Tab / ←→ 切栏　 ↑↓ 选项　 Space 配对　 Esc 返回"

func draw_card(view: Stage, rect: Rect2, title: String, detail: String, active: bool, known: bool, settled: bool, picked := false) -> void:
	var ink := Color("2c3b2b") if settled else (Color("503822") if known else Color("b2a58d"))
	var page := Color("a8b197") if settled else (Color("d5bd93") if known else Color("574b3e"))
	view.draw_rect(Rect2(rect.position+Vector2(2,2),rect.size),Color(0.11,0.10,0.08,0.69))
	view.draw_rect(rect,page)
	var gold_border := active and (known or picked) and not settled
	var border_col := Color("f9d581") if gold_border else (Color("b8a88a") if active else (Color("857351") if known else Color("71624d")))
	view.draw_rect(rect,border_col,false,2 if gold_border else 1)
	view.text(title,rect.position+Vector2(11,15),14,ink)
	view.text(detail,rect.position+Vector2(11,30),11,ink)
