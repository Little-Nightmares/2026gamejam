extends RefCounted

const Data = preload("res://scripts/ancient/future_puzzle_data.gd")
const Watch = preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const LABELS := ["明季水门","最后一渡","河岸未完"]
const SCENES := ["青石高岸","末班旧渡","夜灯水湾"]
const THEMES := ["有人举灯过险滩。","有人在岸上等一盏灯。","有人在灯下听见河水。"]

static func lines(state, era: int) -> Array[String]:
	match era:
		0: return ancient(state)
		1: return modern(state)
		_: return future(state)

static func ancient(state) -> Array[String]:
	var route: String = state.choices.get("route","")
	var frame: Dictionary = state.ancient_trace("bamboo_frame",{})
	var bread: Dictionary = state.ancient_trace("flatbread",{})
	var rubbings: Dictionary = state.ancient_trace("hydrology_rubbings",{})
	var carving: Dictionary = state.ancient_trace("waterline_carving",{})
	var watch_line:=Watch.story_text(state)
	var notes:Array[String]=[
		"拓片 %d / 3　%s"%[rubbings.size(),"水文已拼合" if state.ancient_trace("hydrology_deduced",false) else "待考"],
		"护送　"+{"alley":"后巷避风","dock":"低埠观潮"}.get(route,"往事未录"),
		"落款　"+String(carving.get("inscription","字迹漫漶")),
		"水线　"+("%+.1f 格 · %d 錾"%[float(carving.height_offset),int(carving.points)] if not carving.is_empty() else "旧槽仍在"),
		"阿秀的麦饼　"+_bread(bread),
		"鱼灯竹骨　"+("%d%% 稳度"%roundi(float(frame.stability)*100) if not frame.is_empty() else "灯影犹在"),
	]
	if not watch_line.is_empty():notes.append("守夜　"+watch_line)
	return notes

static func modern(state) -> Array[String]:
	var board: Dictionary = state.trace("modern","crisis_board",{})
	var ferry: String = state.choices.get("modern.ferry","")
	var paper: Dictionary = state.trace("modern","paper_boat",{})
	var soundscape: Dictionary = state.trace("modern","river_soundscape",{})
	var cleared: bool = state.trace("modern","archive_solved",false)
	var boarded := "名册未存"
	if not board.is_empty():
		boarded = "%d / 40%s"%[int(board.boarding)," · 四组安顿" if board.all_settled else ""]
	elif state.facts.get("modern.crisis_resolved",false):
		boarded = "旧档记已合核载"
	return [
		"分流　"+boarded,
		"悬案　"+("沈安与旅人联署" if cleared else "仍待印证"),
		"末班渡口　"+{"boat":"登船","shore":"留岸"}.get(ferry,"行迹未录"),
		"纸船　"+("%+.1f° 折角"%float(paper.skew_angle) if not paper.is_empty() else "纸舟未录"),
		"河声　"+("%d 段 · %s"%[soundscape.clips.size(),"双轨叠播" if not soundscape.get("layered_pairs",[]).is_empty() else "顺序混音"] if not soundscape.is_empty() else "风声未录"),
	]

static func future(state) -> Array[String]:
	var power: Dictionary = state.trace("future","power_diagnosis",{})
	var bread: Dictionary = state.trace("future","flatbread",{})
	var boat: Dictionary = state.trace("future","lantern_ballast",{})
	var layout: Array = state.trace("future","lantern_stickers",[])
	var dog: Dictionary = state.trace("future","dog_feeding",{})
	var routes: Array = state.trace("future","rc_boat_routes_unlocked",[])
	var diagnosis := "排查留档未全"
	if not power.get("power_balance",[]).is_empty():
		diagnosis = "零误判 · 三段平衡" if power.zero_mistake else "修正 %d 次 · 已亮灯"%int(power.mistakes)
	elif state.facts.get("future.power_on",false):
		diagnosis = "旧档记河湾已亮"
	var dog_line := "石阶 · 仍在等候"
	if not dog.is_empty():
		var source: String = {"ancient":"阿秀饼","future":"老吴饼","":"空饼相伴"}.get(dog.get("source_era",""),"曾来相伴")
		dog_line = source+" · "+("陪坐" if dog.choice=="sit" else "道别")
	return [
		"排障　"+diagnosis,
		"郑伯静角　"+("避风 · 柔光 · 听水" if state.trace("future","quiet_corner_tuned",false) else "调优未录"),
		"老吴麦饼　"+_bread(bread),
		"灯船配重　"+("%.2f 重量单位"%float(boat.total_weight) if not boat.is_empty() else "默认配重"),
		"自制灯面　%d 张 · %d / 4 航路"%[layout.size(),routes.size()],
		"胖狗　"+dog_line,
	]

static func _bread(trace: Dictionary) -> String:
	if trace.is_empty():
		return "火候未录"
	var best: Dictionary = trace.get("best_record",{})
	var flavor := "柔嫩"
	if float(best.get("burn_level",0))>0.39:
		flavor = "焦边"
	elif float(best.get("doneness",0))>=0.72:
		flavor = "金黄"
	return "%d 张 · %s"%[int(trace.get("saved_count",0)),flavor]

static func draw_spread(view, state, region: Rect2, night: bool) -> void:
	var gap := 8.0
	var width := (region.size.x-2.0*gap)/3.0
	for i in range(3):
		var at := region.position+Vector2(i*(width+gap),0)
		var panel := Rect2(at,Vector2(width,region.size.y))
		var ink := Color("ecdec0") if night else Color("334139")
		var header := Color("e9c77b") if night else Color("7a5037")
		view.draw_rect(panel,Color(0.09,0.13,0.19,0.91) if night else Color(0.84,0.74,0.55,0.95))
		view.draw_rect(panel,Color("9f865a"),false,1)
		view.text(LABELS[i],at+Vector2(11,25),18,header)
		view.draw_line(at+Vector2(11,37),at+Vector2(width-11,37),Color("9f865a"),1)
		var summary := lines(state,i)
		var leading:=21 if summary.size()>6 else 24
		for j in range(summary.size()):
			view.text(summary[j],at+Vector2(10,58+j*leading),12,ink)
