extends RefCounted

const Data = preload("res://scripts/ancient/future_puzzle_data.gd")
const Watch = preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const LABELS := ["嘉靖水门","最后一渡","河岸未完"]
const SCENES := ["青石高岸","末班旧渡","夜灯水湾"]
const THEMES := ["有人举灯过险滩。","有人在岸上等一盏灯。","有人在灯下听见河水。"]

const EIGHT_STAR_INSCRIPTION := "孤城顶八星险令而全歼倭舟，后世立碑永记。"

static func watch_lines(state) -> Array[String]:
	var watch:=Watch.history(state)
	var lines:Array[String]=[]
	if watch.is_empty():return lines
	var result:String={"retreat":"撤入内城","lost":"灯灭失守","won":"守至破晓"}[watch.result]
	if watch.closure=="cleared" and watch.result=="won":result="海面肃清"
	if watch.closure=="evacuated" and watch.result=="won":result="落闸护渡"
	lines.append("%s · %s"%[watch.commander_name,result])
	var lamps:String="%d / %d"%[watch.lamps_kept,watch.lamps_max] if watch.lamps_max>0 else ("留灯 %d"%watch.lamps_kept if watch.lamps_kept>0 else "灯数未详")
	lines.append("城灯 %s · 击沉 %d 艘"%[lamps,watch.ships_sunk])
	for district in watch.burnt_districts:lines.append("焦痕 · "+district)
	if not watch.grafted_cards.is_empty():lines.append("拓印 · "+watch.grafted_cards[0])
	return lines

static func wall_inscription(state) -> String:
	var watch:=Watch.history(state)
	if watch.is_empty():return ""
	var lamps:String="城灯 %d 盏未绝"%watch.lamps_kept
	if watch.lamps_kept==0:lamps="灯火尽暗" if watch.lamps_max>0 else "灯数失载"
	var closing:String={"won":"合城安渡","retreat":"护民撤入内城","lost":"水门失守"}[watch.result]
	return "嘉靖三十八年冬夜，%s守水门，%s，%s。"%[watch.commander_name,lamps,closing]

static func fire_inscription(state) -> String:
	var districts:Array=Watch.history(state).get("burnt_districts",[])
	return "" if districts.is_empty() else "史载是夜%s遭火，石基焦痕犹存。"%("、".join(districts))

static func secret_inscription(state) -> String:
	var oath:=Watch.eight_star_history(state)
	if oath.is_empty():return ""
	if oath.closure=="evacuated":return "孤城顶八星险令而落闸护渡，后世立碑永记。"
	return EIGHT_STAR_INSCRIPTION

static func secret_monologue(state) -> Array[String]:
	var oath:=Watch.eight_star_history(state)
	if oath.is_empty():return []
	var grafts:Array=oath.grafted_cards
	var mark:String="那张「%s」仍留在拓本上。"%grafts[0] if not grafts.is_empty() else "碑上还留着你落手时的刀纹。"
	var districts:Array=oath.burnt_districts
	var coda:="如今沿河望去，晚归的人仍能循着这些灯走回家。"
	if not districts.is_empty() and state.facts.get("future.power_on",false):
		coda="四百年前遭火的%s，如今又有灯照着归人。"%districts[0]
	return ["四百年前，%s守过八星军令之夜。"%oath.commander_name,mark,coda]

static func transition_text(state,destination:int) -> String:
	var watch:=Watch.history(state)
	var burnt:Array=watch.get("burnt_districts",[])
	if destination==1:
		if not burnt.is_empty():return "四百年后，%s的焦石旁，新搭起了渡口。"%burnt[0]
		if watch.get("result","")=="won":return "四百年后，那道被你守住的水门仍在潮声里。"
		if watch.get("result","")=="retreat":return "门关了。四百年后，撤进内城的人留下的街仍在。"
		if watch.get("result","")=="lost":return "四百年后，熄灯的旧水门边又有了归船。"
		return "约四百年后 · 现代永昌"
	match state.choices.get("modern.ferry",""):
		"boat":return "三十年后，末班船驶过的水道旁，又有人点灯。"
		"shore":return "三十年后，那夜你在岸上送船的地方，又亮起了灯。"
	return "三十年后 · 近未来河岸"

static func fit(view, words:String, at:Vector2, extent:float, size:int, color:Color) -> void:
	while size>9 and view.width(words,size)>extent:size-=1
	view.text(words,at,size,color)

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
	var notes:Array[String]=[
		"拓片 %d / 3　%s"%[rubbings.size(),"水文已拼合" if state.ancient_trace("hydrology_deduced",false) else "待考"],
		"护送　"+{"alley":"后巷避风","dock":"低埠观潮"}.get(route,"往事未录"),
		"落款　"+String(carving.get("inscription","字迹漫漶")),
		"水线　"+("%+.1f 格 · %d 錾"%[float(carving.height_offset),int(carving.points)] if not carving.is_empty() else "旧槽仍在"),
		"阿秀的麦饼　"+_bread(bread),
		"鱼灯竹骨　"+("%d%% 稳度"%roundi(float(frame.stability)*100) if not frame.is_empty() else "灯影犹在"),
	]
	var watch:=Watch.history(state)
	if not watch.is_empty():
		var records:=watch_lines(state)
		notes.append(records[0])
		notes.append(records[1])
		if watch.burnt_districts.is_empty() and watch.result=="won":
			notes.append("合城灯火未绝")
		elif not watch.burnt_districts.is_empty():
			notes.append("受火 · "+"、".join(watch.burnt_districts))
		if not watch.grafted_cards.is_empty():notes.append("拓印 · "+watch.grafted_cards[0])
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
		var watch_rows:=i==0 and summary.size()>6
		if watch_rows:
			summary=summary.slice(6)+summary.slice(0,4)
		var leading:=minf(24.0,(region.size.y-57)/maxi(1,summary.size()))
		for j in range(summary.size()):
			var tint:=header if watch_rows and j<summary.size()-4 else ink
			fit(view,summary[j],at+Vector2(10,55+j*leading),width-20,12,tint)
