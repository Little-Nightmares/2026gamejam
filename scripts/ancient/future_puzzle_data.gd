extends RefCounted

const ART := "puzzle_b3"
const BACK := Rect2(653,11,90,27)
# These are the fictional bay's commissioning references, in panel units.
const BRANCH := [
	[4.6,154.0,14,"中继 A"],
	[8.4,122.0,20,"母线 B"],
	[5.2,106.0,56,"中继 A"],
	[9.6,0.36,94,"母线 B · 下游"],
	[14.2,0.18,27,"母线 B · 下游"],
]
const CURRENT_LIMIT := 16.0
const DRIVERS := [7.2,8.1,6.4]
const EFFICIENCY := [1.08,0.93,1.16]
const QUIET_LABELS := [
	["占着引道","西侧挡风位","退到水边"],
	["朝向河面","斜向东侧","朝东公共区"],
	["迎风位","挡风屏后","东侧活动区"],
]
const WATERLINES := ["明代 · 青石手凿水线","现代 · 文保拓片与联署","未来 · 河湾数字水尺"]

static func power(state) -> Dictionary:
	var saved: Variant = state.trace("future","power_diagnosis")
	if saved is Dictionary:
		return saved
	var isolated := []
	for n in range(1,6):
		if state.facts.get("future.breaker%d"%n,false):
			isolated.append(n)
	return {"measured":[],"isolated":isolated,"mistakes":0,"zero_mistake":false,"power_balance":[]}

static func exact_isolation(isolated: Array) -> bool:
	return isolated.size()==2 and isolated.any(func(n):return int(n)==4) and isolated.any(func(n):return int(n)==5)

static func balanced(outputs: Array) -> Dictionary:
	if outputs.size() != 3:
		return {"amps":0.0,"light":[],"safe":false,"uniform":false}
	var levels := []
	var amps := 0.0
	for i in range(3):
		var output := float(outputs[i])
		amps += output*float(DRIVERS[i])
		levels.append(output*float(EFFICIENCY[i]))
	var lowest := float(levels.min())
	var highest := float(levels.max())
	return {"amps":amps,"light":levels,"safe":amps<=CURRENT_LIMIT+0.001,
		"uniform":lowest>=0.64 and highest<=0.89 and highest-lowest<=0.14}

static func quiet_settings(state) -> Dictionary:
	var saved: Variant = state.trace("future","quiet_corner_settings")
	if saved is Dictionary:
		return saved
	var facts: Dictionary = state.facts
	var lamps := []
	for n in range(1,4):
		lamps.append(clampf(float(state.results.get("future.dim%d"%n,1.0)),0.25,1.3))
	return {"box":1 if facts.get("future.box",false) else 0,
		"speaker":2 if facts.get("future.speaker",false) else 0,
		"chair":1 if facts.get("future.chair",false) else 0,"lamps":lamps}

static func comfort(settings: Dictionary) -> Dictionary:
	var box := int(settings.box)
	var speaker := int(settings.speaker)
	var chair := int(settings.chair)
	var lamps: Array = settings.lamps
	var public_sound: float = [50.0,62.0,65.0][speaker]
	var seat_sound: float = 46.0 + [21.0,10.0,3.0][speaker] + [0.0,1.0,12.0][chair]
	var wind: float = [3.8,2.8,2.2][chair] - (1.95 if chair==1 and box==1 else (0.45 if box==2 else 0.0))
	var public_light := float(lamps[2])*0.76 + float(lamps[1])*0.24
	var seat_light := float(lamps[0])*0.64 + float(lamps[1])*0.30 + float(lamps[2])*0.06
	if chair==2:
		seat_light = public_light
	var public_ok := box!=0 and public_light>=0.84 and public_sound>=60.0 and float(lamps[1])>=0.50
	var seat_ok := wind<=1.35 and seat_sound<=55.0 and seat_sound>=46.0 and seat_light>=0.38 and seat_light<=0.68
	return {"public_sound":public_sound,"seat_sound":seat_sound,"wind":wind,"public_light":public_light,
		"seat_light":seat_light,"public_ok":public_ok,"seat_ok":seat_ok}

static func carving_text(state) -> String:
	var carving: Dictionary = state.ancient_trace("waterline_carving",{})
	if carving.is_empty():
		return "旧槽仍在，落款已漫漶。"
	return "%s　偏差 %+.1f 格" % [carving.inscription,float(carving.height_offset)]

static func archive_text(state) -> String:
	return "沈安守门，旅人与街坊留刻。" if state.trace("modern","archive_solved",false) else "旧联署只剩半印，姓名待考。"
