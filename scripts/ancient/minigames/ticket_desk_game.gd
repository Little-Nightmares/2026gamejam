
extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const ASSET := "mg_08_ticket_punch"
const RULE_BOX := Rect2(466, 144, 252, 145)
const TICKET_BOX := Rect2(60, 156, 355, 126)
const ACTIONS := [Rect2(65, 309, 185, 39), Rect2(291, 309, 185, 39), Rect2(517, 309, 185, 39)]
const CASES := [
	["陈姨", "孙女还等我回去吃饭呢。", "ticket_ferry", "11 月 30 日 · 末班", "永昌 → 东岸", "当日单程 · 18:40", 0, "您帮我把票角顺回来啦，谢谢。", "哦，是今晚这班？劳烦再看一眼。"],
	["老方", "收完摊，我得赶去东岸。", "card_bus", "旧渡公交卡", "永昌 ⇄ 东岸联运", "12 路转乘 · 码头口", 1, "懂了，去码头口转 12 路。", "这张卡得先转 12 路，我去那头问问。"],
	["许师傅", "这月票用了一个秋天，怪舍不得。", "ticket_monthly", "10 月月票 · 工作日", "永昌 → 东岸", "有效至 10 月 31 日", 2, "我给它留个纪念，另外补票。", "原来上个月就过期了，我去补张票。"],
	["小蔚", "最后一次坐，我想带我弟弟来看看。", "ticket_ferry", "11 月 30 日 · 末班", "永昌 → 东岸", "当日单程 · 18:40", 0, "这个孔我留着，回家夹进书里。", "我们就是去东岸的。阿诚，您再看看？"],
	["苏伯", "我从北站坐车来，能搭这趟吗？", "card_bus", "北站公交卡", "北环线 · 非联运", "仅限北站至园区", 2, "行，我先绕去问站务，不耽误大家。", "可能是我记岔了。我去窗口再问问。"],
	["林姐", "厂里正好换班，我赶上末班啦。", "ticket_monthly", "11 月月票 · 工作日", "永昌 ⇄ 东岸", "06:00–19:00 · 末班 18:40", 0, "我下班就坐这一趟。辛苦各位了。", "今天还没过七点呢，我给您指指时段。"],
]
var game
var stage: Stage
var served := 0
var accurate := 0
var response := ""
var decision := -1
var ready := false
var age := 0.0
var focus := 0
var outcome: Dictionary = {}

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "船票打孔", "末班窗口", "modern")

func input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				if ready:next()
				else:choose(0)
			KEY_F: choose(1)
			KEY_R: choose(2)
			KEY_ENTER, KEY_KP_ENTER: next()
			KEY_TAB: focus = 1 - focus
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := stage.local_point(event)
		if ready and Rect2(269, 309, 230, 39).has_point(point):
			next()
		elif RULE_BOX.has_point(point):
			focus = 1
		elif TICKET_BOX.has_point(point):
			focus = 0
		else:
			for i in range(3):
				if ACTIONS[i].has_point(point):
					choose(i)
					break

func choose(which: int) -> void:
	if ready or served >= CASES.size():
		return
	var item: Array = CASES[served]
	decision = which
	var correct: bool = which == item[6]
	accurate += int(correct)
	response = item[7] if correct else item[8]
	game.sound.cue("ticket_punch" if which == 0 else ("future_chime" if which == 1 else "interact"), 0.04)
	ready = true
	age = 0.0

func next() -> void:
	if not ready:
		return
	served += 1
	ready = false
	decision = -1
	if served >= CASES.size():
		outcome = {"passengers_served": served,
			"accuracy_tag": "warm_and_careful" if accurate >= 5 else "patient_window",
			"ending_variant": "last_ferry_sunset" if accurate >= 4 else "last_ferry_lantern"}
		game.sound.cue("horn", 0.02)

func tick(delta: float) -> void:
	age += delta

func draw_stage(view: Stage) -> void:
	view.hint = "Space/Enter/点击 请下一位 · Esc 离开" if ready else "Tab/点击 对照票与规则 · Space 打孔 · F 换乘 · R 不适用 · Esc 离开"
	var item: Array = CASES[mini(served, CASES.size() - 1)]
	view.tagline = "第 %d / %d 位乘客 · 18:40 常规末班"%[mini(served+1,CASES.size()),CASES.size()]
	view.tex(ASSET, "ticket_window_desk", view.ART)
	view.draw_rect(Rect2(24, 59, 720, 74), Color(0.07, 0.14, 0.21, float(served) * 0.09))
	view.glow(Vector2(667, 118), 61, Color(1, 0.68, 0.33, float(served) * 0.045))
	view.bubble("%s：%s" % [item[0], (response if ready else item[1])], Vector2(384, 110), ready)
	var paper: String = item[2]
	if decision == 0 and paper in ["ticket_ferry", "ticket_monthly"]:
		paper += "_punched"
	view.part(ASSET, paper, Rect2(65, 162, 135, 107), -8)
	view.draw_rect(Rect2(216, 164, 192, 113), Color("dbca9f"))
	view.draw_rect(Rect2(220, 167, 184, 106), Color("8e7758"), false, 1)
	for i in range(3):
		view.text(item[i + 3], Vector2(229, 192 + i * 29), 16, Color("372b29"))
	if focus == 0:
		view.draw_rect(TICKET_BOX, Color("f1ce82"), false, 3)
	view.part(ASSET, "rule_sticky_note", RULE_BOX, 0)
	view.text("阿诚留的核票便签", Vector2(486, 172), 16, Color("4a3329"))
	var rules := ["11/30 常规末班 18:40 · 永昌—东岸", "日票须当日、同向", "月票限当月 06:00—19:00", "联运卡走 12 路换乘，北环不通用"]
	for i in range(rules.size()):
		view.text(rules[i], Vector2(486, 196 + i * 23), 13, Color("4a3329"))
	if focus == 1:
		view.draw_rect(RULE_BOX, Color("f1ce82"), false, 3)
	var tool_age := maxf(0, 1.0 - age * 2.8) if decision == 0 else 0.0
	view.part(ASSET, "ticket_punch", Rect2(100 + tool_age * 120, 239 - tool_age * 70, 91, 67), -15 - tool_age * 16)
	if ready:
		view.button(Rect2(269, 309, 230, 39), "收好票据 · 请下一位" if served + 1 < CASES.size() else "收好票据 · 核验完成", true)
	else:
		for i in range(3):
			view.button(ACTIONS[i], ["打孔放行 · Space", "提醒换乘 · F", "告知不适用 · R"][i])

func cancel() -> void:
	stage.close()
