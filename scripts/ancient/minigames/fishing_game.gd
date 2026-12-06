extends "res://scripts/ancient/minigames/resident_activity.gd"

const Catalog = preload("res://scripts/ancient/minigames/river_fish_catalog.gd")
const Life = preload("res://scripts/ancient/life_loop.gd")
const ART := "mg_11_fishing_kit"
const GUIDE := "看准摆动方向，按 Space / 左键 放钩抓鱼 · B 渔获图鉴 · Esc 离开"
const PIVOT := Vector2(384, 100)
const WATER := Rect2(44, 126, 680, 209)
const BOOK := Rect2(552, 339, 170, 25)
const SWEEP := 1.07
const FISH := ["river_shrimp", "crucian", "silver_carp", "grass_carp", "snakehead", "mandarin", "river_eel", "gold_carp"]
const LEFT_FACING := ["river_shrimp", "crucian", "grass_carp", "mandarin"]

enum Phase {SWING, DROP, REEL}
var phase := Phase.SWING
var angle := 0.0
var direction := 1.0
var depth := 24.0
var schools: Array[Dictionary] = []
var haul: Dictionary = {}
var rng := RandomNumberGenerator.new()
var book := false
var odd_page := false
var long_rod := false
var widening := false
var permanent_magnet := false
var bait := 0
var gift_bait := false
var result_time := 0.0
var note := ""
var result_art := ""
var collection: Array
var records: Dictionary
var oddities: Dictionary
var stats: Dictionary

func _init(chapter) -> void:
	open(chapter, "埠头垂钓", "", "ancient")
	rng.randomize()
	long_rod = Life.owned(game.state, "rod")
	widening = Life.owned(game.state, "float")
	permanent_magnet = Life.owned(game.state, "magnet")
	collection = game.state.ancient_trace("fishing_collection", []).duplicate()
	records = game.state.ancient_trace("fishing_records_cm", {}).duplicate()
	oddities = game.state.ancient_trace("fishing_oddities", {}).duplicate()
	stats = game.state.ancient_trace("fishing_story", {"caught":{},"treasures":{},"perfect":0,"records":0,"orders":0,"goal":0,"progress":0}).duplicate(true)
	for band in range(3):
		for i in range(4):
			_spawn_fish(band)
	_spawn_bottom(true)
	_spawn_bottom(false)
	_spawn_bottom(false)

func _spawn_fish(band: int) -> void:
	var pool: Array = [FISH.slice(0, 4), FISH.slice(1, 7), FISH.slice(2)][band]
	var id: String = pool[rng.randi_range(0, pool.size()-1)]
	if rng.randf() < 0.012:
		id = str(Catalog.EGGS.keys()[rng.randi_range(0, Catalog.EGGS.size()-1)])
	var entry := Catalog.entry(id)
	var length := rng.randi_range(entry[2], entry[3])
	var pace := lerpf(96, 26, float(length)/100.0) * rng.randf_range(0.82, 1.18)
	schools.append({"id":id, "size":length, "band":band,
		"point":Vector2(rng.randf_range(79, 689), rng.randf_range(152+band*50, 181+band*50)),
		"speed":pace * (-1 if rng.randf()<0.5 else 1)})

func _spawn_bottom(chest: bool) -> void:
	var id: String = "chest" if chest else Catalog.JUNK[rng.randi_range(0, Catalog.JUNK.size()-1)]
	schools.append({"id":id, "size":20, "band":3, "point":Vector2(rng.randf_range(117,651),rng.randf_range(304,319)), "speed":0.0})

func consume_escape() -> bool:
	if not book:
		return false
	book = false
	return true

func input(event: InputEvent) -> void:
	if tap(event):
		match event.physical_keycode:
			KEY_B, KEY_TAB: book = not book
			KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT:
				if book: odd_page = not odd_page
			KEY_Q, KEY_E:
				if not book:
					bait = posmod(bait + (1 if event.physical_keycode == KEY_E else -1), 2)
			KEY_SPACE:
				if not book: _cast()
	elif press(event):
		var at := stage.local_point(event)
		if BOOK.has_point(at):
			book = not book
		elif book and Rect2(482,77,217,31).has_point(at):
			odd_page = not odd_page
		elif not book and Stage.ART.has_point(at):
			_cast()

func _cast() -> void:
	if phase != Phase.SWING:
		return
	phase = Phase.DROP
	haul.clear()
	gift_bait = bait == 1 and Life.use_gift_bait(game)
	if gift_bait:
		_spawn_fish(2)
		var bonus: Dictionary = schools.back()
		if rng.randf() < 0.25:
			bonus.id = str(Catalog.EGGS.keys()[rng.randi_range(0, Catalog.EGGS.size()-1)])
			var entry := Catalog.entry(bonus.id)
			bonus.size = rng.randi_range(entry[2], entry[3])
	game.sound.cue("fish_cast",0.02,85)

func hook_point(distance: float) -> Vector2:
	return PIVOT + Vector2(sin(angle), cos(angle))*distance

func tick(delta: float) -> void:
	if book:
		return
	result_time = maxf(0, result_time-delta)
	for item in schools:
		var at: Vector2 = item.point
		at.x += float(item.speed)*delta
		if at.x < 70 or at.x > 698:
			item.speed = -float(item.speed)
			at.x = clampf(at.x,70,698)
		item.point = at
	match phase:
		Phase.SWING:
			angle += direction * delta * 1.05
			if absf(angle) >= SWEEP:
				angle = signf(angle)*(2.0*SWEEP-absf(angle))
				direction = -direction
		Phase.DROP:
			var from := hook_point(depth)
			depth += 306.0*delta
			var to := hook_point(depth)
			if from.y < WATER.position.y and to.y >= WATER.position.y:
				game.sound.cue("splash",0.02,90,1.18,-5)
			var first := -1
			var closest := INF
			for i in schools.size():
				var item := schools[i]
				var point: Vector2 = item.point
				var radius := 13.0+float(item.size)*0.12+(5.0 if widening else 0.0)
				if item.id == "chest" and permanent_magnet: radius += 12
				var hit := Geometry2D.segment_intersects_circle(from,to,point,radius)
				if hit >= 0 and hit < closest:
					closest = hit
					first = i
			if first >= 0:
				depth = PIVOT.distance_to(from.lerp(to,closest))
				haul = schools.pop_at(first)
				phase = Phase.REEL
				game.sound.cue("interact",0.02,100,1.14)
			elif to.y >= WATER.end.y or to.x < WATER.position.x or to.x > WATER.end.x:
				phase = Phase.REEL
		Phase.REEL:
			var pace := 465.0 if haul.is_empty() else lerpf(338.0,105.0,clampf(float(haul.size)/100.0,0,1))
			if not haul.is_empty() and haul.id == "chest": pace = 120.0
			depth = move_toward(depth,24.0,pace*delta*(1.24 if long_rod else 1.0))
			if depth <= 24:
				if haul.is_empty():
					note = "空钩 · 看准鱼游过来的方向"
					result_art = ""
					result_time = 1.0
				else:
					_land()
				phase = Phase.SWING

func _land() -> void:
	var id: String = haul.id
	var length: int = haul.size
	var relic := ""
	if id == "chest":
		relic = str(Catalog.RELICS.keys()[rng.randi_range(0,Catalog.RELICS.size()-1)])
		stats.treasures[relic] = mini(2147483647,1+int(stats.treasures.get(relic,0)))
		Life.catch_landed(game,"",0,relic)
		note = "水底古箱 · "+str(Catalog.RELICS[relic])
		result_art = "river_relic_chest"
	else:
		var entry := Catalog.entry(id)
		var fresh := id not in collection and id not in oddities
		var record := length > int(records.get(id,0))
		var egg := Catalog.EGGS.has(id)
		if egg:
			oddities[id] = mini(2147483647,1+int(oddities.get(id,0)))
			save_trace("ancient","fishing_oddities",oddities)
		else:
			if fresh: collection.append(id)
			records[id] = maxi(length,int(records.get(id,0)))
			stats.caught[id] = mini(2147483647,1+int(stats.caught.get(id,0)))
			if record: stats.records = mini(2147483647,int(stats.records)+1)
			if not id in Catalog.JUNK:
				stats.perfect = mini(2147483647,int(stats.perfect)+1)
			update_result("ancient.catch",entry[0],"fish")
		Life.catch_landed(game,id,length,"")
		note = "%s · %d cm"%[entry[0],length]
		if fresh: note += " · 图鉴新收录"
		elif record and not egg: note += " · 刷新纪录"
		result_art = entry[1]
	_progress_order(id,length,not relic.is_empty())
	save_trace("ancient","fishing_collection",collection)
	save_trace("ancient","fishing_records_cm",records)
	save_trace("ancient","fishing_story",stats)
	if int(haul.band) < 3: _spawn_fish(haul.band)
	else: _spawn_bottom(id == "chest" or (permanent_magnet and rng.randf()<0.3))
	haul.clear()
	result_time = 2.4
	game.sound.cue("future_chime",0.03,200,1.0,-3)

func _progress_order(id: String,length: int,has_relic: bool) -> void:
	var complete := false
	match int(stats.goal):
		0:
			if id == "crucian": stats.progress = int(stats.progress)+1
			complete = int(stats.progress)>=2
		1: complete = id == "mandarin" and length>=70
		2: complete = has_relic
	if complete:
		stats.orders = mini(2147483647,int(stats.orders)+1)
		stats.goal = (int(stats.goal)+1)%3
		stats.progress = 0
		note += " · 委托完成"

func _draw_item(view: Stage,item: Dictionary,at: Vector2,tint := Color.WHITE) -> void:
	var id: String = item.id
	var stem: String = "river_relic_chest" if id == "chest" else Catalog.entry(id)[1]
	var span := lerpf(30,64,float(item.size)/100.0)
	var moving_left := float(item.speed) < 0.0
	var flip := (not moving_left) if id in LEFT_FACING else moving_left
	view.part(ART,stem,box(at,Vector2(span,span*0.72)),0,tint,flip)

func draw_stage(view: Stage) -> void:
	view.tex(ART,"fishing_pier_stage_bg",view.ART)
	view.draw_rect(WATER,Color(0.045,0.18,0.20,0.78))
	for i in range(7):
		var y := 131.0+i*30
		view.draw_line(Vector2(45,y),Vector2(723,y),Color(0.57,0.80,0.70,0.09),1)
	view.draw_rect(Rect2(33,63,702,26),Color("203632"))
	view.center(GUIDE,Vector2(384,81),15)
	for item in schools:
		_draw_item(view,item,item.point,Color(0.77,0.92,0.85,0.90))
	var at := hook_point(depth)
	if phase == Phase.SWING:
		var tip := hook_point(108)
		view.draw_dashed_line(at,tip,Color(0.99,0.82,0.53,0.57),2,6)
	view.draw_line(PIVOT,at,Color("f1d792"),2)
	view.draw_arc(at+Vector2(0,4),6,0,PI*1.35,12,Color("f0e2bc"),2,true)
	view.draw_circle(PIVOT,5,Color("ddac68"))
	if not haul.is_empty(): _draw_item(view,haul,at+Vector2(0,14))
	if result_time>0:
		view.bubble(note,Vector2(384,112),true)
		if not result_art.is_empty(): view.part(ART,result_art,Rect2(60,93,47,33))
	var bait_text := "奇饵 ×%d"%int(game.state.life_loop().bait_uses) if bait == 1 else "面团饵"
	view.text("Q/E 换饵 · "+bait_text,Vector2(47,358),13)
	view.button(BOOK,"B · 渔获图鉴",book)
	if book: _draw_book(view)
	view.hint = "A/D 翻页 · Esc 关闭图鉴" if book else "大鱼收线慢 · 宝箱和杂物在河底"
func _draw_book(view:Stage) -> void:
	view.draw_rect(Rect2(48,75,670,246),Color("1b3130"))
	view.draw_rect(Rect2(48,75,670,246),Color("acaf7b"),false,1)
	view.button(Rect2(482,77,217,31),"← 河鲜  /  奇物彩蛋 →",odd_page)
	if odd_page:
		view.text("奇物彩蛋",Vector2(68,102),21)
		var i:=0
		for id in Catalog.EGGS:
			var at:=Vector2(76+(i%2)*316,118+(i/2)*89)
			view.part(ART,id,Rect2(at,Vector2(70,68)),0,Color.WHITE if oddities.has(id) else Color(0.26,0.35,0.30))
			view.text(Catalog.EGGS[id][0],at+Vector2(82,33),16)
			view.text("%d 件"%oddities[id] if oddities.has(id) else "待发现",at+Vector2(82,55),13)
			i+=1
		return
	view.text("八种河鲜档案",Vector2(68,102),21)
	for i in range(8):
		var id: String = Catalog.IDS[i]
		var entry:Array=Catalog.SPECIES[id]
		var at:=Vector2(74+(i%4)*163,121+(i/4)*75)
		view.part(ART,entry[1],Rect2(at,Vector2(56,40)),0,Color.WHITE if id in collection else Color(0.25,0.35,0.30))
		view.text(entry[0],at+Vector2(60,23),13)
		view.text(("%d cm"%int(records[id])) if records.has(id) else "待发现",at+Vector2(60,42),12)
	view.text("古铜钱 %d　鱼灯坠 %d　青釉珠 %d　　委托完成 %d"%[int(stats.treasures.get("coin",0)),int(stats.treasures.get("pendant",0)),int(stats.treasures.get("glass",0)),int(stats.orders)],Vector2(72,277),14)
	view.text("杂物  破草鞋 %d  旧竹片 %d"%[int(stats.caught.get("reed_sandal",0)),int(stats.caught.get("bamboo_strip",0))],Vector2(72,302),13)
