extends RefCounted

const ART := "puzzle_b2"
const BACK := Rect2(653,11,90,27)
const LIMIT := 40
const START := 67
const GUESTS := [
	["patient","复诊老大爷","挂号单上有时辰，今天要过江。"],
	["motion","晕船的同学","一遇横浪就犯晕，又不好意思先走。"],
	["photos","拍照夫妻与同好","八个人都想拍到整艘船离港的样子。"],
	["neighbors","告别的街坊","二十位街坊还想聚在一起，说声再见。"],
	["movers","搬木箱的老邻居","木箱得占四席。担心明早没人搭手。"],
]
const OPTIONS := [
	["panorama","二楼全景机位","桥坡上方露台，可从岸上拍整船。"],
	["cart","手推车与早班货船","周师傅有推车，明早货船有空位。"],
	["ginger","姜茶与候车座","社区有暖座，明早有跨江大巴。"],
	["table","岸边长桌与三盏灯","桌已推到河边，三盏灯都亮了。"],
]
const GROUP_OPTION := {"motion":"ginger","photos":"panorama","neighbors":"table","movers":"cart"}
const SEATS := {"motion":1,"photos":8,"neighbors":20,"movers":4}
const FAIL := {
	"motion":"同学：谢谢，可我一想起浪，腿就软了。",
	"photos":"夫妻俩：我们不晕船，只愁拍不全船身。",
	"neighbors":"街坊：那物件挺好，可我们还想坐一起说说话。",
	"movers":"老邻居：好意领了，可明早谁来帮我搬箱？",
}
const MATCH := {
	"motion":"同学：那就在社区喝杯姜茶，明早坐大巴过江。",
	"photos":"夫妻俩：走，上露台！在岸上才能拍全船。",
	"neighbors":"街坊：灯还亮着，我们就留在岸上慢慢道别。",
	"movers":"老邻居：有人帮推，木箱能跟早班货船走，我放心了。",
}
const EVIDENCE := [
	["rubbing","文保牌刻痕拓本","手凿水线落款旁，尚余半印。"],
	["album","老照片与旧渡票","渡票背记：岸灯三盏送末班。"],
	["relic","明代铜牌残号","残存「沈」「安」，断口合印。"],
]
const QUESTIONS := [
	["keeper","失载的守门人是谁？","哪件证物为半印补出人名？"],
	["lamps","暖灯为何沿用到今天？","旧渡口留下了哪条送船习惯？"],
	["signature","水线为何由百姓落款？","哪份证物保留了刻槽与民间落款？"],
]
const ARCHIVE_LINKS := {"rubbing":"signature","album":"lamps","relic":"keeper"}

static func recorded(state, key: String) -> Array:
	return state.trace("modern",key,[])

static func collect(game, key: String, id: String) -> bool:
	var known := recorded(game.state,key).duplicate()
	if id in known:
		return false
	known.append(id)
	if not game.state.set_trace("modern",key,known):
		return false
	game.save_pending = true
	return true

static func all_lamps(facts: Dictionary) -> bool:
	return facts.get("modern.lamp1",false) and facts.get("modern.lamp2",false) and facts.get("modern.lamp3",false)

static func make_board(matches: Dictionary) -> Dictionary:
	var count := START
	for group in matches:
		count -= int(SEATS.get(group,0))
	return {"matches":matches.duplicate(),"boarding":count,"all_settled":matches.size()==4}

static func board(state) -> Dictionary:
	var stored: Variant = state.trace("modern","crisis_board")
	if stored is Dictionary:
		return stored
	var matches := {}
	var facts: Dictionary = state.facts
	for group in ["motion","photos"]:
		if facts.get("modern."+group,false):
			matches[group] = GROUP_OPTION[group]
	if facts.get("modern.crisis",false) and all_lamps(facts):
		matches["neighbors"] = GROUP_OPTION.neighbors
	return make_board(matches)

static func ensure_board(game) -> void:
	if game.state.trace("modern","crisis_board") == null:
		game.state.set_trace("modern","crisis_board",board(game.state))
		game.save_pending = true

static func can_archive(state) -> bool:
	return state.facts.get("modern.watergate",false)

const Echoes = preload("res://scripts/ancient/three_era_echoes.gd")
const Watch = preload("res://scripts/ancient/night_watch/nw_rewards.gd")

static func watch_epigraphy(state) -> Array[String]:
	var lines:Array[String]=[]
	for inscription in [Echoes.wall_inscription(state),Echoes.fire_inscription(state),Echoes.secret_inscription(state)]:
		if not inscription.is_empty():lines.append(inscription)
	return lines

static func album_testimony(state) -> String:
	var burnt:Array=Watch.history(state).get("burnt_districts",[])
	return "" if burnt.is_empty() else "周阿婆：老相册的背面还记着%s的焦石，就是文保牌上写的那处。"%("、".join(burnt))
