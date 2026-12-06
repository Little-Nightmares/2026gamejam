extends "res://scripts/ancient/minigames/resident_activity.gd"

const Future = preload("res://scripts/ancient/future_puzzle_data.gd")
const Echoes = preload("res://scripts/ancient/three_era_echoes.gd")
const Modern = preload("res://scripts/ancient/modern_puzzle_data.gd")
const Watch = preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const MANIFEST := Rect2(86,269,231,37)
const ARCHIVE := Rect2(431,269,229,37)
const FishCatalog = preload("res://scripts/ancient/minigames/river_fish_catalog.gd")
const ART := "puzzle_b1"
const LOCATIONS := ["官道古碑", "水门值房", "陈家工坊"]
const FRAGMENTS := ["第二刻 · 前浪才去，退浪只留三息。", "第三刻 · 云闷水急，今夜须防漫线。", "第一刻 · 后巷西口，穿堂阴风先至。"]
const ORDER := ["workshop", "road", "guard"]
const IDS := ["road", "guard", "workshop"]
const CONCLUSION := ["今夜洪峰会漫过旧年三号刻线。", "后巷西口多穿堂阴风。", "低埠头退浪间隙仅三息。"]
const TABS := ["现场推理板", "拓片与灯语", "四百年刻痕", "风物图鉴", "水门守夜"]
const SIGNAL_CODES := ["长亮　平安", "两短　涨水", "一长两短　民船未归，暂缓落闸", "三短　急落闸"]
const INK := Color("303c34")
const DIM := Color("65563d")
const RED := Color("844838")
const SUBMIT := Rect2(450,322,197,28)
var tab := 0
var cursor := 0
var modern_focus := 0
var slots: Array = []
var note := "按水位从低到高依次排入拓片。"
var collected: Dictionary

func _init(chapter) -> void:
	open(chapter, "永昌刻痕簿", "线装手记", "ancient")
	collected = game.state.ancient_trace("hydrology_rubbings", {})
	if game.state.ancient_trace("hydrology_deduced", false):
		slots = ORDER.duplicate()

func card(index: int) -> Rect2:
	return Rect2(82, 154 + index * 50, 247, 40)

func _pick(index: int) -> void:
	cursor = index
	var id: String = IDS[index]
	if game.state.ancient_trace("hydrology_deduced", false):
		return
	if not collected.has(id):
		note = "这一页还空着，去现场提灯拓印。"
	elif id in slots:
		slots.remove_at(slots.find(id))
		note = "已抽出拓片，可以重新排位。"
	else:
		slots.append(id)
		note = "三片到齐就核验。" if slots.size() == 3 else "选下一张拓片。"

func _submit() -> void:
	if game.state.ancient_trace("hydrology_deduced", false):
		return
	if slots.size() != 3:
		note = "先把三处暗记放进低、中、高三个槽位。"
	elif slots != ORDER:
		note = "刻号对不上水位。取出拓片后按刻号重排。"
	else:
		save_trace("ancient", "hydrology_deduced", true)
		save_trace("ancient", "hydrology_order", slots)
		game.sound.cue("future_chime",0.02)
		note = "三处暗记已对上。护送时可提前看风浪。"

func modern_page() -> bool:
	return game.state.map_id in ["modern","ferry_deck"]

func future_page() -> bool:
	return game.state.map_id == "future"

func _open_modern(index: int) -> void:
	modern_focus = index
	if future_page():
		if index==0 and game.state.facts.get("future.alarm",false):
			game.open_future_puzzle("topology",1,true)
		elif index==1 and game.state.facts.get("future.archive_seen",false):
			game.open_future_puzzle("quiet",0,true)
		return
	if index == 0 and game.state.facts.get("modern.crisis",false):
		game.open_modern_puzzle("manifest",true)
	elif index == 1 and Modern.can_archive(game.state):
		game.open_modern_puzzle("archive",true)

func input(event: InputEvent) -> void:
	if tap(event):
		match event.physical_keycode:
			KEY_TAB, KEY_RIGHT: tab = (tab + 1) % TABS.size()
			KEY_LEFT: tab = posmod(tab - 1, TABS.size())
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				tab = event.physical_keycode - KEY_1
			KEY_W, KEY_UP:
				if modern_page() or future_page(): modern_focus = 0
				else: cursor = posmod(cursor - 1, 3)
			KEY_S, KEY_DOWN:
				if modern_page() or future_page(): modern_focus = 1
				else: cursor = (cursor + 1) % 3
			KEY_SPACE:
				if tab == 0:
					if modern_page() or future_page(): _open_modern(modern_focus)
					else: _pick(cursor)
			KEY_BACKSPACE:
				if tab == 0 and not slots.is_empty() and not game.state.ancient_trace("hydrology_deduced", false):
					slots.pop_back()
			KEY_ENTER:
				if tab == 0:
					if modern_page() or future_page(): _open_modern(modern_focus)
					else: _submit()
	elif press(event):
		var at := stage.local_point(event)
		for i in range(TABS.size()):
			if watch_tab(i).has_point(at):
				tab = i
				return
		if tab == 0 and (modern_page() or future_page()):
			if MANIFEST.has_point(at): _open_modern(0)
			if ARCHIVE.has_point(at): _open_modern(1)
			return
		if tab == 0:
			for i in range(3):
				if card(i).has_point(at):
					_pick(i)
					return
				if Rect2(409, 151 + i * 37, 268, 31).has_point(at) and i < slots.size() and not game.state.ancient_trace("hydrology_deduced", false):
					slots.remove_at(i)
					return
			if SUBMIT.has_point(at):
				_submit()

func tick(_delta: float) -> void:
	pass

func _line(view: Stage, value: String, x: float, y: float, color := INK, size := 15) -> void:
	view.text(value, Vector2(x, y), size, color)

func _panel_row(view: Stage, area: Rect2, content: String, selected := false) -> void:
	view.draw_rect(area, Color("cbb38a") if selected else Color(0.32, 0.25, 0.16, 0.07))
	view.draw_rect(area, Color("8b7755"), false, 1)
	_line(view, content, area.position.x + 10, area.position.y + 22, RED if selected else INK, 14)

func watch_tab(index:int) -> Rect2:
	const LEFTS:=[52,190,328,480,614]
	const WIDTHS:=[132,132,146,128,110]
	return Rect2(LEFTS[index],72,WIDTHS[index],31)

func watch_records() -> Array[String]:
	return Echoes.watch_lines(game.state)

func draw_stage(view: Stage) -> void:
	view.tex(ART, "journal_book_bg", view.ART)
	for i in range(TABS.size()):
		view.button(watch_tab(i), TABS[i], tab == i)
	match tab:
		0:
			if future_page(): _draw_future_tasks(view)
			elif modern_page(): _draw_modern_tasks(view)
			else: _draw_deduction(view)
		1: _draw_rubbings(view)
		2: _draw_traces(view)
		3: _draw_records(view)
		4: _draw_watch(view)
	if tab!=0:
		view.hint = "1–5 / Tab 换页　 J / Esc 合簿"
		return
	view.hint = "1–5 / Tab 换页　 ↑↓ 选推理板　 Space / Enter 打开　 J / Esc 合簿" if modern_page() or future_page() else "1–5 / Tab 换页　 ↑↓ 选拓片　 Space 入槽　 Enter 核验　 Backspace 撤回　 J / Esc 合簿"

func _draw_future_tasks(view: Stage) -> void:
	var state = game.state
	var alarm: bool = state.facts.get("future.alarm",false)
	var archived: bool = state.facts.get("future.archive_seen",false)
	_line(view,"18:50 · 河湾配电",84,142,INK,20)
	_line(view,"已实测 %d / 5 组"%Future.power(state).measured.size(),84,184)
	_line(view,"看拓扑后到一楼确认端子",84,222,DIM,15)
	view.button(MANIFEST,"打开配电拓扑",modern_focus==0,alarm)
	_line(view,"郑伯听水静角",425,142,INK,20)
	_line(view,"在岸边调风、光与声",425,184)
	_line(view,"东侧与静角已同时达标" if state.trace("future","quiet_corner_tuned",false) else "两处都要照顾到",425,222,DIM,15)
	view.button(ARCHIVE,"打开静角调优台",modern_focus==1,archived)

func _draw_modern_tasks(view: Stage) -> void:
	var state = game.state
	var crisis: bool = state.facts.get("modern.crisis",false)
	var archival: bool = Modern.can_archive(state)
	_line(view,"旧渡分流",84,141,INK,21)
	_line(view,"核载 %d / 40" % int(Modern.board(state).boarding) if crisis else "名单尚未张贴。",84,176,INK,17)
	_line(view,"已问询 %d / 5 组人" % Modern.recorded(state,"crisis_requests").size(),84,206)
	_line(view,"已收集 %d / 4 项筹码" % Modern.recorded(state,"crisis_options").size(),84,231)
	view.button(MANIFEST,"打开人情分流板",modern_focus==0,crisis)
	_line(view,"四百年失载悬案",425,141,INK,21)
	_line(view,"水线之下，半枚印记。",425,175,INK,16)
	_line(view,"证物 %d / 3" % Modern.recorded(state,"archive_evidence").size(),425,206)
	var solved: bool = state.trace("modern","archive_solved",false)
	_line(view,"已还原街坊的传承" if solved else ("已展开调查" if archival else "去古水门阅读文保牌"),425,231)
	view.button(ARCHIVE,"打开档案拼图桌",modern_focus==1,archival)

func _draw_deduction(view: Stage) -> void:
	if game.state.map_id in ["modern", "future", "ferry"]:
		_line(view, "已有的水文推理仍归在第一幕。", 84, 137)
	else:
		_line(view, "三处水文暗记", 84, 137, INK, 20)
	_line(view, "按刻号自低至高", 422, 137, INK, 19)
	for i in range(3):
		var known := collected.has(IDS[i])
		var area := card(i)
		_panel_row(view, area, LOCATIONS[i] + (" · 已拓" if known else " · 未拓"), cursor == i)
		if known:
			_line(view, FRAGMENTS[i], area.position.x + 10, area.end.y - 4, DIM, 12)
		var value: String = ["低", "中", "高"][i]
		value += "　" + LOCATIONS[IDS.find(slots[i])] if i < slots.size() else "　空槽"
		_panel_row(view, Rect2(409,151+i*37,268,31), value)
	if game.state.ancient_trace("hydrology_deduced", false):
		for i in range(3):
			_line(view, CONCLUSION[i], 421, 278 + i * 21, RED, 14)
	else:
		_line(view, note, 412, 291, RED, 13)
		view.button(SUBMIT, "核验顺序 · Enter", slots.size() == 3)

func _draw_rubbings(view: Stage) -> void:
	_line(view, "已入簿拓片", 83, 138, INK, 22)
	for i in range(3):
		var at := Vector2(83,151+i*53)
		var slip := Rect2(at,Vector2(42,41))
		var known := collected.has(IDS[i])
		if known:
			view.tex(ART,"stele_rubbing_stone",slip)
			view.center(["二","三","一"][i],slip.get_center()+Vector2(0,7),25,Color("eec984"))
		else:
			view.draw_rect(slip,Color("937e58"),false,1)
		_line(view, LOCATIONS[i], 134, at.y+17, INK, 16)
		var inscription: String = FRAGMENTS[i].get_slice(" · ",1)
		_line(view, inscription if known else "尚未拓印", 134, at.y+37, DIM, 12)
	_line(view, "永昌水门灯语牌", 420, 138, INK, 22)
	for i in range(SIGNAL_CODES.size()):
		_line(view, SIGNAL_CODES[i], 420, 175+i*35, RED if i == 2 else INK, 14)

func _draw_traces(view: Stage) -> void:
	var state = game.state
	if future_page():
		Echoes.draw_spread(view,state,Rect2(65,128,636,200),false)
		return
	var carving: Dictionary = state.ancient_trace("waterline_carving", {})
	var route: String = state.choices.get("route", "")
	var ancient: Dictionary = state.ancient_trace("flatbread", {})
	var future: Dictionary = state.trace("future", "flatbread", {})
	var dog: Dictionary = state.trace("future", "dog_feeding", {})
	var ferry: String = state.choices.get("modern.ferry", "")
	_line(view, "嘉靖水门", 83, 140, INK, 21)
	_line(view, "三处拓片　%d / 3" % collected.size(), 83, 175)
	_line(view, "护送　" + {"alley":"后巷","dock":"低埠头"}.get(route,"未选"), 83, 204)
	var carving_label := String(carving.get("inscription","未落款"))
	if carving_label == "丙寅水记": carving_label = "己未水记"
	_line(view, "水线刻痕　" + carving_label, 83, 233)
	if not carving.is_empty():
		_line(view, "凿点 %d / 5　偏差 %+d" % [int(carving.points), int(carving.height_offset)], 83, 259, DIM, 14)
	if not (modern_page() and state.trace("modern","archive_solved",false)):
		_line(view, "古代麦饼　%d 张" % int(ancient.get("saved_count",0)), 83, 291)
	_line(view, "最后一渡", 420, 140, INK, 21)
	_line(view, "河声采集　%d 段" % state.trace("modern", "river_soundscape", {}).get("clips", []).size(), 420, 171)
	_line(view, "纸船　" + ("已折" if state.trace("modern", "paper_boat") != null else "未折"), 420, 195)
	_line(view, "末班渡口　" + {"boat":"登船","shore":"留岸"}.get(ferry,"未选"), 420, 219, INK, 14)
	if modern_page() and state.trace("modern","archive_solved",false):
		var modern_board: Dictionary = Modern.board(state)
		_line(view,"失载联署 · 沈安，与留刻旅人",83,283,RED,16)
		_line(view,"守门者记洪峰，百姓留水线。",83,311,INK,14)
		_line(view,"联署旧案 · 已印证 3 / 3",420,250,RED,16)
		_line(view,"明代照灯护渡 · 今夜暖灯送船",420,281,INK,14)
		_line(view,"候船分流　%d / 40%s" % [int(modern_board.boarding)," · 四组都有人照应" if modern_board.all_settled else ""],420,313,INK,13)
		return
	_line(view, "河岸未完", 420, 252, INK, 21)
	_line(view, "灯面贴纸　%d 张" % state.trace("future", "lantern_stickers", []).size(), 420, 276)
	_line(view, "灯船配重　%d 件" % state.trace("future", "lantern_ballast", {}).get("items", []).size(), 420, 300)
	_line(view, "老吴麦饼　" + ("已留痕" if not future.is_empty() else "未留痕"), 83, 315, INK, 14)
	var watch:Dictionary=state.ancient_trace("night_watch",{})
	var night:Dictionary=watch.get("victory",watch.get("last",{}))
	if not night.is_empty():
		view.tex("night_watch","stele_victory_banner",Rect2(70,325,280,34))
		view.center("守夜勋记　%d · %s"%[int(night.score),night.grade],Vector2(210,347),13,Color("f6d496"))
	_line(view, "石阶胖狗　" + {"sit":"陪坐听风","leave":"道别离开"}.get(dog.get("choice",""),"未相遇"), 420, 323, INK, 14)

func _draw_watch(view: Stage) -> void:
	var history:=Watch.history(game.state)
	if history.is_empty():
		view.center("水门守夜",Vector2(382,157),27,INK)
		view.center("守过一夜，便可在此翻看留灯、焦痕与拓印。",Vector2(382,207),15,DIM)
		return
	var plate:=Rect2(75,120,610,221)
	view.tex("night_watch","stele_victory_banner",plate)
	var burnt:Array=history.burnt_districts
	var gold:=Color("f2cb7b")
	if not burnt.is_empty():
		for i in range(22):
			var x:=plate.position.x+i*27
			var h:=5+posmod(i*77+13,15)
			view.draw_rect(Rect2(x,plate.end.y-h,28,h),Color(0.11,0.07,0.06,0.68))
	var honor:=Watch.eight_star_history(game.state)
	if not honor.is_empty():
		var seal:=Rect2(542,136,117,28)
		view.draw_rect(seal,Color("883f36"))
		view.draw_rect(seal.grow(-3),Color("d89274"),false,1)
		view.center("八星破晓",seal.get_center()+Vector2(0,6),17,Color("ffdfb4"))
	view.text("水门守夜碑拓" if burnt.is_empty() else "水门守夜 · 焦痕残拓",Vector2(104,158),23,gold)
	var records:=watch_records().filter(func(line):return not line.begins_with("拓印 · "))
	for i in range(records.size()):
		view.text(records[i],Vector2(105,196+i*19),14,Color("e9b28b") if records[i].begins_with("焦痕") else gold)
	var grafts:Array=(honor if not honor.is_empty() else history).grafted_cards
	if not grafts.is_empty():
		view.text("水门拓印",Vector2(408,197),15,gold)
		for i in range(mini(4,grafts.size())):
			Echoes.fit(view,grafts[i],Vector2(408,221+i*20),250,14,gold)

func _draw_records(view: Stage) -> void:
	var state = game.state
	var fish: Array = state.ancient_trace("fishing_collection", []).filter(func(id): return id not in FishCatalog.JUNK)
	var records: Dictionary = state.ancient_trace("fishing_records_cm", {})
	_line(view, "永昌河鲜　%d / 8" % fish.size(), 83, 141, INK, 20)
	if fish.is_empty():
		_line(view, "到埠头钓鱼，图鉴会逐条添上。", 83, 180, DIM, 14)
	for i in range(fish.size()):
		var id: String = fish[i]
		_line(view, "%s　%d 厘米" % [FishCatalog.SPECIES[id][0], int(records.get(id,0))], 83, 163+i*21)
	_line(view, "三时代活动纪录", 420, 141, INK, 20)
	var lines := [
		"踢毽子　%d 连踢" % int(state.ancient_trace("shuttlecock_records", {}).get("max_combo",0)),
		"跳房子　最高 %d 关" % int(state.trace("modern","hopscotch_best_level",0)),
		"象棋残局　已解 %d / 4" % state.trace("modern","chess_cleared_puzzles",[]).size(),
		"打水漂　最多 %d 跳" % int(state.trace("future","stone_skip_max",0)),
		"遥控灯船　到访 %d / 4" % state.trace("future","rc_boat_routes_unlocked",[]).size(),
	]
	for i in range(lines.size()):
		_line(view, lines[i], 420, 177+i*30)
