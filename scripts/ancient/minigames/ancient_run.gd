extends RefCounted

const DELIVER := Rect2(598,14,145,28)
const REPLAY := Rect2(197,293,168,36)
const LEAVE := Rect2(405,293,168,36)
const STAGES := ["起手","展开","收束"]
const MARKS := [12.0,52.0,70.0]
var phase := 0
var elapsed := 0.0
var seed: int
var rng := RandomNumberGenerator.new()
var flash := 0.0
var reviewing := false
var confirmed := false
var saved := false
var score := 0
var lines: Array = []
var achievement := ""

func _init(value := -1) -> void:
	seed = randi() if value < 0 else value
	rng.seed = seed

func tick(delta: float, game) -> bool:
	if reviewing:
		return false
	flash = maxf(0,flash-delta)
	elapsed = minf(70.0,elapsed+delta)
	if phase<2 and elapsed>=MARKS[phase]:
		phase = 2 if elapsed>=MARKS[1] else 1
		flash = 0.5
		game.sound.cue("paper_fold",0.05)
		return true
	return false

func done() -> bool:
	return elapsed>=70.0

func deliver(view, event: InputEvent) -> bool:
	return phase==2 and ((event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_T) or _click(view,event,DELIVER))

func command(view, event: InputEvent) -> int:
	if not reviewing:
		return 0
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_R:return 2
		if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER,KEY_SPACE]:return 1
	if _click(view,event,REPLAY):return 2
	if _click(view,event,LEAVE):return 1
	return 0

func _click(view,event: InputEvent,area: Rect2) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and area.has_point(view.local_point(event))

func review(game, id: String, points: int, results: Array, goals: Array) -> void:
	if reviewing:return
	reviewing=true
	score=clampi(points,0,100)
	lines=results
	if not goals.is_empty():
		achievement={"orders":"熟客称赞","strong_frame":"试摆稳固","steady_moor":"两端稳靠","steady":"火床平稳","big_catch":"今日大鱼","gust_chain":"风口连段"}.get(goals[0],"")
	if not saved:
		var records: Dictionary = game.state.ancient_trace("minigame_runs",{}).duplicate(true)
		var prior: Dictionary = records.get(id,{})
		var earned: Array = prior.get("goals",[]).duplicate()
		for goal in goals:
			if goal not in earned:earned.append(goal)
		records[id]={"best":maxi(score,int(prior.get("best",0))),"last":{"score":score,"seconds":elapsed,"seed":seed},"goals":earned}
		if game.state.set_ancient_trace("minigame_runs",records):
			saved=true
			game.save_pending=true
	game.sound.cue("future_chime" if score>=75 else "paper_fold",0.03)

func draw(view, target: String, story := true) -> void:
	view.tagline = ""
	if reviewing:
		view.draw_rect(view.ART,Color(0.06,0.09,0.10,0.83))
		view.center("本局回顾 · "+("出色" if score>=85 else ("稳当" if score>=60 else "有收获")),Vector2(384,137),27)
		view.center("%d 分 · %.0f 秒"%[score,elapsed],Vector2(384,171),18)
		for i in range(lines.size()):view.center(lines[i],Vector2(384,204+i*24),16)
		if not achievement.is_empty():view.center("达成 · "+achievement,Vector2(384,264),14,view.ANCIENT)
		view.button(REPLAY,"再来一局 · R")
		view.button(LEAVE,"交付并返回 · Enter" if story else "返回河街 · Enter")
		view.hint="R 再来一局 · Enter/点击结束 · Esc 离开"
		return
	view.text("%s  %d / 3 · %s"%[STAGES[phase],phase+1,target],Vector2(250,34),14,view.ANCIENT)
	if phase==2 and story:view.button(DELIVER,"交付当前 · T")
	if flash>0:
		view.draw_rect(view.ART,Color(1,0.78,0.4,flash*0.12),false,4)
		for i in range(8):
			var x:=54.0+float(i)*91.0
			var y:=84.0+float(i%3)*87.0+(0.5-flash)*36.0
			view.draw_rect(Rect2(Vector2(x,y),Vector2(3,2)),Color(1,0.79,0.48,minf(0.75,flash*2)))
