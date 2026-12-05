extends "res://scripts/ancient/minigames/resident_activity.gd"

const Catalog = preload("res://scripts/ancient/minigames/river_fish_catalog.gd")
const Life = preload("res://scripts/ancient/life_loop.gd")
const ART := "mg_11_fishing_kit"
const SITES := ["浅水草边","深水洄湾","桥墩急流"]
const POOLS := [
	["river_shrimp","crucian","crucian","silver_carp","reed_sandal"],
	["grass_carp","silver_carp","snakehead","river_eel","bamboo_strip"],
	["mandarin","mandarin","gold_carp","river_eel","snakehead"],
]
const TRACK := Rect2(571,111,58,204)
const BOOK := Rect2(565,327,149,31)
const BAR_HEIGHT := [0.33,0.27,0.23,0.25]
enum Phase { READY, CAST, FIGHT }
const BAITS := ["面团饵", "活虾饵", "秘制奇饵"]
const BAIT_BOX := Rect2(43,76,230,26)
const SHOP := Rect2(285,76,236,25)
const STAGES := ["慢游入门", "折返中鱼", "急流大物", "河面异象"]
var bait := 0
var tier := 0
var landed := 0
var points := 0
var casts := 0
var event_wait := 3
var anomaly := 0
var anomaly_left := 0
var widening := false
var magnetic := false
var long_rod := false
var permanent_float := false
var permanent_magnet := false
var gift_bait := false
var oddities: Dictionary
var odd_page := false
var flight := 0.0
var flight_id := ""
var flight_from := Vector2.ZERO
var jackpot := false
var freeze := 0.0
var whale_start := 0.6
var whale_thinking := false
var phase := Phase.READY
var selected := 0
var age := 0.0
var charge := 0.0
var held := false
var pointer := Vector2(145,206)
var aim := Vector2(145,206)
var hook := Vector2.ZERO
var cast_origin := Vector2(75,305)
var cast_age := 0.0
var bite_delay := 0.0
var target := -1
var schools: Array[Dictionary] = []
var catch_id := ""
var struggle := 0.0
var bar := 0.47
var bar_velocity := 0.0
var fish_y := 0.5
var fish_velocity := 0.0
var catch_meter := 0.0
var chest_y := 0.0
var chest_meter := 0.0
var chest_active := false
var chest_ready := false
var left_fish := false
var clock_out := 0.0
var tone_delay := 0.0
var collect_flash := 0.0
var impact := 0.0
var hit_stop := 0.0
var splash_at := Vector2.ZERO
var rolled_size := 0
var book := false
var movement: Dictionary = {}
var note := "瞄住鱼影，蓄力松手抛竿"
var collection: Array
var records: Dictionary
var stats: Dictionary
var rng := RandomNumberGenerator.new()

func _init(chapter) -> void:
	open(chapter,"埠头垂钓","","ancient")
	rng.randomize()
	long_rod=Life.owned(game.state,"rod")
	permanent_float=Life.owned(game.state,"float")
	permanent_magnet=Life.owned(game.state,"magnet")
	widening=permanent_float
	magnetic=permanent_magnet
	oddities=game.state.ancient_trace("fishing_oddities",{}).duplicate()
	collection = game.state.ancient_trace("fishing_collection",[]).duplicate()
	records = game.state.ancient_trace("fishing_records_cm",{}).duplicate()
	stats = game.state.ancient_trace("fishing_story",{"caught":{},"treasures":{},"perfect":0,"records":0,"orders":0,"goal":0,"progress":0}).duplicate(true)
	for zone in range(3):
		for i in range(5):
			_spawn(zone,i)

func _spawn(zone:int, i:int) -> void:
	var pool: Array = POOLS[zone]
	var id: String = pool[i]
	schools.append({"id":id,"zone":zone,"lane":i,"seed":rng.randf_range(0,TAU),"point":Vector2(120+zone*234,145+i*36)})

func _swim(delta:float) -> void:
	for i in range(schools.size()):
		var item := schools[i]
		var seed:float=item.seed
		var lane:int=item.lane
		var zone:int=item.zone
		var pace := 0.80+0.21*lane+0.12*zone
		var want := Vector2(142+zone*234+sin(age*pace+seed)*(51+lane*8),139+lane*35+sin(age*0.71+seed)*16)
		if phase==Phase.CAST and i==target:
			want=hook
		item.point = Vector2(item.point).move_toward(want,delta*(185 if phase==Phase.CAST and i==target else 115))

func _set_aim(at:Vector2) -> void:
	aim=at.clamp(Vector2(42,112),Vector2(729,321))
	selected=clampi(int((aim.x-24.0)/234.0),0,2)

func _toggle_book() -> void:
	book=not book
	held=false
	charge=0.0

func consume_escape() -> bool:
	if not book:return false
	_toggle_book()
	movement.clear()
	return true

func input(event:InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key:int=event.physical_keycode
		if key in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			movement[key]=event.pressed
		if book and event.pressed and key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_Q,KEY_E]:
			odd_page=not odd_page
			return
		if event.pressed and key in [KEY_TAB,KEY_I,KEY_B]:
			_toggle_book()
			return
		if book:return
		if event.pressed and key in [KEY_Q,KEY_E]:
			_choose_bait(posmod(bait+(1 if key==KEY_E else -1),3))
		if event.pressed and key in [KEY_Z,KEY_X]:_buy(key==KEY_Z)
		if key==KEY_SPACE:_trigger(event.pressed)
		if event.pressed and key in [KEY_1,KEY_2,KEY_3] and phase!=Phase.FIGHT:
			_set_aim(Vector2(142+(key-KEY_1)*234,209))
		if event.pressed and key==KEY_R:_reset()
	elif event is InputEventMouseMotion and not book and phase!=Phase.FIGHT:
		_set_aim(stage.local_point(event))
	elif event is InputEventMouseButton:
		var at:=stage.local_point(event)
		if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			if book:_toggle_book()
			else:_reset()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed and BOOK.has_point(at):
				_toggle_book()
			elif book:
				if event.pressed and Rect2(482,77,217,31).has_point(at):odd_page=not odd_page
			elif BAIT_BOX.has_point(at) and not held:
				if event.pressed:_choose_bait(clampi(int((at.x-BAIT_BOX.position.x)/77),0,2))
			elif SHOP.has_point(at) and not held:
				if event.pressed:_buy(at.x<SHOP.get_center().x)
			else:
				if event.pressed and phase==Phase.READY and not held:_set_aim(at)
				_trigger(event.pressed)

func _trigger(down:bool) -> void:
	if phase==Phase.FIGHT:
		held=down
	elif phase==Phase.READY:
		if down and not held:charge=0
		if not down and held:_cast()
		held=down
	elif phase==Phase.CAST and not down:
		held=false

func _axis(plus:int,also_plus:int,minus:int,also_minus:int) -> float:
	return float(movement.get(plus,false) or movement.get(also_plus,false))-float(movement.get(minus,false) or movement.get(also_minus,false))

func _choose_bait(index:int) -> void:
	bait=index
	game.sound.cue("interact",0.02,100,1.0+0.12*bait,-5)

func _buy(wide:bool) -> void:
	if points<2 or (widening if wide else magnetic):return
	points-=2
	if wide:widening=true
	else:magnetic=true
	note="老周头：网框加宽了。" if wide else "老周头：沉箱现在好捞些。"
	game.sound.cue("future_chime",0.02,160)

func _visible_id(item:Dictionary) -> String:
	if anomaly==1 and int(item.lane)%2==0:return "gold_carp"
	return str(item.id)

func _cast() -> void:
	var reach:=smoothstep(0.0,0.75,charge)
	hook=aim
	gift_bait=bait==2 and Life.use_gift_bait(game)
	casts+=1
	if anomaly_left==0 and tier==3 and casts>=event_wait:
		anomaly=rng.randi_range(1,2)
		anomaly_left=2 if anomaly==1 else 1
		casts=0
		event_wait=rng.randi_range(2,4)
		game.sound.cue("future_chime",0.02,260,0.82)
	flight=0
	freeze=0
	target=-1
	var reach_radius:=lerpf(36,69,reach)
	for i in range(schools.size()):
		var gap:=hook.distance_to(schools[i].point)
		if gap<reach_radius:
			reach_radius=gap
			target=i
	phase=Phase.CAST
	cast_age=0
	if target<0 and anomaly==2:
		for i in range(schools.size()):
			if int(schools[i].zone)==selected:
				target=i
				break
	bite_delay=rng.randf_range(0.63,1.06) if target>=0 else 0.42
	note="鱼影正转向浮漂" if target>=0 else "这竿偏了，已可重新找落点"
	game.sound.cue("fish_cast",0.02,100,0.87+reach*0.26)

func _hook() -> void:
	catch_id=_visible_id(schools[target])
	var base_id:String=schools[target].id
	if anomaly==2 or (anomaly==0 and bait==2 and catch_id not in Catalog.JUNK and rng.randf()<(0.05+0.07*tier+(0.17 if gift_bait else 0.0))):
		catch_id=Catalog.EGGS.keys()[rng.randi_range(0,3)]
	elif anomaly==0 and bait==1 and tier>=1 and base_id in ["river_shrimp","crucian"] and rng.randf()<0.45:
		catch_id="silver_carp" if tier<2 else "grass_carp"
	elif anomaly==0 and bait==2 and tier>=2 and base_id not in Catalog.JUNK and rng.randf()<0.21:
		catch_id="gold_carp"
	selected=int(schools[target].zone)
	var entry:Array=Catalog.entry(catch_id)
	rolled_size=rng.randi_range(entry[2],entry[3])
	whale_thinking=false
	if catch_id=="egg_deepseek_whale":whale_start=rng.randf_range(0.52,0.91)
	_burst(hook)
	game.sound.cue("splash",0.05,85,1.16)
	if catch_id in Catalog.JUNK:
		_land()
		return
	phase=Phase.FIGHT
	hit_stop=0.095
	struggle=0
	fish_y=0.44
	bar=0.48
	bar_velocity=0
	fish_velocity=0
	catch_meter=0.25
	chest_active=false
	chest_ready=false
	chest_meter=0
	chest_y=-1
	if selected>0 and Catalog.entry(catch_id)[4]>0 and (rng.randf()<(0.88 if permanent_magnet else 0.62) or int(stats.goal)==2):
		chest_y=0.17 if rng.randf()<0.5 else 0.84
	left_fish=false
	clock_out=0
	tone_delay=0
	note="按住升框，松手下坠"

func tick(delta:float) -> void:
	if book:return
	age+=delta
	if freeze>0:
		freeze=maxf(0,freeze-delta)
		return
	flight=maxf(0,flight-delta)
	impact=maxf(0,impact-delta)
	collect_flash=maxf(0,collect_flash-delta)
	_swim(delta)
	if phase!=Phase.FIGHT:
		var move:=Vector2(_axis(KEY_D,KEY_RIGHT,KEY_A,KEY_LEFT),_axis(KEY_S,KEY_DOWN,KEY_W,KEY_UP))
		if move!=Vector2.ZERO:_set_aim(aim+move.limit_length()*delta*214)
	if phase==Phase.READY and held:charge=minf(1,charge+delta)
	if phase==Phase.CAST:
		cast_age+=delta
		if cast_age>=bite_delay:
			if target>=0:_hook()
			else:
				phase=Phase.READY
				_end_event_cast()
	elif phase==Phase.FIGHT:
		if hit_stop>0:
			hit_stop=maxf(0,hit_stop-delta)
			return
		var time:=minf(delta,0.15)
		while time>0.0001 and phase==Phase.FIGHT:
			var step:=minf(time,1.0/120)
			_fight(step)
			time-=step

func _fish_target(style:int) -> float:
	var t:=struggle
	match style:
		0:return 0.49+sin(t*2.35)*0.16
		1:return 0.50+sin(t*1.67)*0.39
		2:return 0.50+0.35*tanh(3.1*sin(t*2.18))+0.045*sin(t*11)
		_:return clampf(0.47+sin(t*2.62)*0.24+sin(t*12.3)*0.09,0.08,0.92)

func _half() -> float:
	var style:int=Catalog.entry(catch_id)[4]
	return float(BAR_HEIGHT[style])*0.5 + [0.063,0.042,0.020,0.0][tier] + (0.045 if widening else 0.0)

func _fight(dt:float) -> void:
	struggle+=dt
	var style:int=Catalog.entry(catch_id)[4]
	var half:=_half()
	bar_velocity=clampf((bar_velocity+(1.47 if not held else -1.91)*dt)*exp(-(2.56 if long_rod else 2.12)*dt),-0.71,0.62)
	bar+=bar_velocity*dt
	if bar>1.0-half:
		bar=1.0-half
		bar_velocity=-absf(bar_velocity)*0.18
	elif bar<half:
		bar=half
		bar_velocity=absf(bar_velocity)*0.14
	var range_factor:float=[0.46,0.64,0.79,0.94][tier]
	var goal:=0.47+(_fish_target(style)-0.47)*range_factor
	var speed_limit:=0.84
	var acceleration:=32.0+style*9
	if catch_id=="egg_deepseek_whale" and struggle>=whale_start:
		var beat:=fposmod(struggle-whale_start,2.9)
		whale_thinking=beat<0.8
		if whale_thinking:
			goal=fish_y
			fish_velocity=0
		elif beat<1.22:
			goal=0.13 if int((struggle-whale_start)/2.9)%2==0 else 0.87
			speed_limit=1.25
			acceleration=80
	elif catch_id=="egg_meme_yellow_dino":
		goal=0.88-0.32*pow(maxf(0,sin(struggle*3.8)),3)
		speed_limit=0.71
	fish_velocity=clampf((fish_velocity+(goal-fish_y)*dt*acceleration)*exp(-4.5*dt),-speed_limit,speed_limit)
	fish_y=clampf(fish_y+fish_velocity*dt,0.07,0.93)
	var covered:=absf(fish_y-bar)<=half
	if chest_y>=0 and struggle>=0.72:chest_active=true
	if chest_active and not chest_ready:
		if absf(chest_y-bar)<=half*(1.26 if magnetic else 0.82):
			chest_meter=minf(1,chest_meter+dt*(2.38 if magnetic else 1.65))
			if chest_meter>=1:
				chest_ready=true
				game.sound.cue("future_chime",0.02,140,1.07)
				_burst(hook)
		else:chest_meter=maxf(0,chest_meter-dt*0.21)
	catch_meter=clampf(catch_meter+dt*((0.435 if long_rod else 0.39) if covered else -[0.107,0.129,0.145,0.156][tier]),0,1)
	if not covered:left_fish=true
	tone_delay-=dt
	if tone_delay<=0:
		if covered:
			game.sound.cue("rope_strain",0.02,0,lerpf(0.88,1.47,catch_meter),-9)
		elif not covered and catch_meter<0.48:
			game.sound.cue("rope_strain",0.03,0,0.79,-5)
		tone_delay=0.24 if covered else 0.62
	if absf(fish_velocity)>0.61 and impact<=0.05:_burst(hook)
	if catch_meter>=1.0:
		_land()
	elif catch_meter<=0.0:
		note="脱钩了 · 古箱随水沉回去" if chest_ready else "鱼一甩尾，下一竿再追"
		phase=Phase.READY
		_end_event_cast()
		held=false
		collect_flash=0.45
		game.sound.cue("splash",0.06,100,0.72)

func _burst(at:Vector2) -> void:
	impact=0.38
	splash_at=at

func _end_event_cast() -> void:
	anomaly_left=maxi(0,anomaly_left-1)
	if anomaly_left==0:anomaly=0

func _reset() -> void:
	if phase!=Phase.READY:_end_event_cast()
	phase=Phase.READY
	held=false
	charge=0
	note="收回钓线 · 再找一条鱼影"

func _land() -> void:
	var entry:Array=Catalog.entry(catch_id)
	var is_odd:=Catalog.EGGS.has(catch_id)
	jackpot=is_odd or catch_id=="gold_carp"
	flight=1.1 if jackpot else 0.56
	flight_from=Vector2(minf(hook.x,510),hook.y)
	flight_id=catch_id
	freeze=0.25 if jackpot else 0.0
	_burst(flight_from)
	points+=int(catch_id not in Catalog.JUNK)
	landed+=int(catch_id not in Catalog.JUNK)
	if tier<3 and landed==(tier+1)*2:
		tier+=1
		if tier==3:casts=0
	if is_odd:
		oddities[catch_id]=mini(2147483647,1+int(oddities.get(catch_id,0)))
		save_trace("ancient","fishing_oddities",oddities)
	var record:=rolled_size>int(records.get(catch_id,0))
	var perfect:=not left_fish and catch_id not in Catalog.JUNK
	if not is_odd:
		if catch_id not in collection:collection.append(catch_id)
		records[catch_id]=maxi(rolled_size,int(records.get(catch_id,0)))
		stats.caught[catch_id]=mini(2147483647,1+int(stats.caught.get(catch_id,0)))
		if record:stats.records=mini(2147483647,int(stats.records)+1)
	if perfect:stats.perfect=mini(2147483647,int(stats.perfect)+1)
	var treasure:=""
	var relic:=""
	if phase==Phase.FIGHT and chest_ready:
		relic=["coin","coin","pendant","glass"][rng.randi_range(0,3)]
		treasure=Catalog.RELICS[relic]
		points+=2 if relic=="coin" else 1
		stats.treasures[relic]=mini(2147483647,1+int(stats.treasures.get(relic,0)))
	Life.catch_landed(game,catch_id,rolled_size,relic)
	note="%s · %d cm"%[entry[0],rolled_size]
	if record and not is_odd:note+=" · 破纪录"
	if perfect:note+=" · ★ 一气呵成"
	if not treasure.is_empty():note+=" · "+treasure
	_progress_order(not treasure.is_empty())
	save_trace("ancient","fishing_collection",collection)
	save_trace("ancient","fishing_records_cm",records)
	save_trace("ancient","fishing_story",stats)
	if not is_odd:update_result("ancient.catch",entry[0],"fish")
	_end_event_cast()
	game.sound.cue("splash",0.04,95,1.21)
	if jackpot:
		game.sound.cue("crowd_applause",0.04,700,1.03,-5)
	elif record or perfect:
		game.sound.cue("future_chime",0.03,220)
	var old:=schools[target]
	schools.remove_at(target)
	_spawn(old.zone,old.lane)
	phase=Phase.READY
	held=false
	charge=0
	collect_flash=1.4

func _progress_order(has_relic:bool) -> void:
	var complete:=false
	match int(stats.goal):
		0:
			if catch_id=="crucian":stats.progress=int(stats.progress)+1
			complete=int(stats.progress)>=2
		1:complete=catch_id=="mandarin" and selected==2 and rolled_size>=70
		2:complete=has_relic
	if complete:
		stats.orders=mini(2147483647,int(stats.orders)+1)
		stats.goal=(int(stats.goal)+1)%3
		stats.progress=0
		note+=" · 委托完成！"
		game.sound.cue("crowd_applause",0.035,750)

func _draw_schools(view:Stage) -> void:
	for i in range(schools.size()):
		if phase==Phase.FIGHT and i==target:continue
		var item:=schools[i]
		var at:Vector2=item.point
		var entry:Array=Catalog.entry(_visible_id(item))
		var rare:bool=_visible_id(item)=="gold_carp"
		var body:=Vector2(30+float(entry[3])*0.35,13+float(entry[3])*0.13)
		view.part(ART,entry[1],box(at,body),sin(age+float(item.seed))*8,Color(0.95,0.79,0.40,0.88) if rare else Color(0.50,0.77,0.72,0.62),cos(age+float(item.seed))<0)
		if rare:view.glow(at,29,Color(1.0,0.73,0.29,0.22))
		if phase==Phase.CAST and i==target:view.draw_arc(at,body.x*0.53,0,TAU,22,Color("dcdf9a"),1.5)

func _draw_fight(view:Stage) -> void:
	var half:=_half()
	var spot:=Vector2(TRACK.get_center().x,TRACK.position.y+bar*TRACK.size.y)
	var fish_at:=Vector2(spot.x,TRACK.position.y+fish_y*TRACK.size.y)
	var safe:=absf(fish_y-bar)<=half
	view.draw_rect(Rect2(542,84,168,238),Color(0.10,0.17,0.19,0.94))
	view.draw_rect(TRACK.grow(6),Color("8ec399"),false,2)
	view.draw_rect(TRACK,Color("28403d"))
	for i in range(1,7):
		var y:=TRACK.position.y+float(i)*TRACK.size.y/7.0
		view.draw_line(Vector2(TRACK.position.x,y),Vector2(TRACK.end.x,y),Color("526659"))
	var frame:=box(spot+Vector2(sin(age*43)*(1 if safe else 2),0),Vector2(50,half*TRACK.size.y*2))
	if safe:view.glow(spot,45,Color(1,0.76,0.30,0.15+0.08*sin(age*9)))
	view.draw_rect(frame,Color(0.37,0.73,0.47,0.40))
	view.draw_rect(frame,Color("ecd99c") if safe else Color("f38376").lerp(Color("aacc92"),0.5+sin(age*14)*0.45),false,2)
	view.part(ART,Catalog.entry(catch_id)[1],box(fish_at,Vector2(37,23)))
	if whale_thinking:view.bubble("…",fish_at-Vector2(31,21),true)
	view.text(Catalog.entry(catch_id)[0],Vector2(550,102),13)
	if chest_active:
		var at:=Vector2(spot.x,TRACK.position.y+chest_y*TRACK.size.y)
		view.glow(at,27,Color(0.94,0.68,0.25,0.63))
		view.part(ART,"river_relic_chest",box(at,Vector2(30,24)))
		view.draw_arc(at,18,0,TAU,32,Color("8a713d"),2,true)
		view.draw_arc(at,18,-PI/2,-PI/2+TAU*chest_meter,32,Color("ffde83"),3,true)
	var column:=Rect2(637,112,11,188)
	view.draw_rect(column,Color("3e4c43"))
	view.draw_rect(Rect2(column.position+Vector2(0,column.size.y*(1-catch_meter)),Vector2(column.size.x,column.size.y*catch_meter)),Color("d5be79") if safe else Color("b99070"))
	view.text("收线",Vector2(655,124),13)

func _draw_surface(view:Stage) -> void:
	var tip:=Vector2(163+sin(age*25)*impact*22,278-impact*47)
	var at:=aim
	if phase==Phase.CAST:
		var t:=clampf(cast_age/0.28,0,1)
		at=cast_origin.lerp(hook,t)-Vector2(0,sin(t*PI)*(30+56*charge))
	elif phase==Phase.FIGHT:
		at=Vector2(minf(500,hook.x)+sin(age*11)*15,hook.y+(fish_y-0.5)*70)
		var breach:=sin(clampf(struggle/0.52,0,1)*PI)*69
		view.part(ART,Catalog.entry(catch_id)[1],box(at+Vector2(sin(age*16)*7,8-breach),Vector2(69,42)),sin(age*18)*27)
		for i in range(12):
			var t:=fposmod(age*(1.5+float(i%3)*0.3)+i*0.29,1)
			var spray:=at+Vector2(cos(float(i)*2.4)*t*68,-sin(t*PI)*(19+i%5*8))
			view.draw_circle(spray,2.3*(1-t)+0.5,Color(0.9,0.98,0.91,1-t))
	if phase!=Phase.READY:
		view.draw_polyline(PackedVector2Array([tip,tip.lerp(at,0.49)+Vector2(0,14),at]),Color("e8b685") if phase==Phase.FIGHT else Color("e0ceae"),1.8,true)
		view.part(ART,"red_white_bobber",box(at,Vector2(19,26)))
	view.part(ART,"bamboo_fishing_rod",Rect2(36,259,145,80),-7-impact*34)
	if phase==Phase.READY:
		var ring:=aim
		view.draw_arc(ring,16+charge*15,0,TAU,30,Color("f5d696"),2,true)
		view.draw_line(ring-Vector2(20,0),ring+Vector2(20,0),Color("ddd795"),1)
	if impact>0:
		var p:=splash_at
		view.draw_arc(p,7+(0.38-impact)*99,0,TAU,32,Color(0.84,0.91,0.77,impact*2.4),2,true)
		for i in range(8):
			var streak:=Vector2(cos(i*0.82),sin(i*0.82))*((0.38-impact)*122)
			view.draw_rect(Rect2(p+streak,Vector2(3,2)),Color(0.93,0.96,0.80,impact*2.4))

func draw_stage(view:Stage) -> void:
	view.tex(ART,"fishing_pier_stage_bg",view.ART)
	for i in range(3):
		view.center(SITES[i],Vector2(142+i*234,113),15,Color("f3d894") if i==selected else Color("d4d7bb"))
	_draw_schools(view)
	_draw_surface(view)
	if phase==Phase.FIGHT:_draw_fight(view)
	if flight>0:_draw_landing(view)
	for i in range(3):
		view.button(Rect2(43+i*77,76,74,25),BAITS[i],bait==i)
	view.button(Rect2(285,76,115,25),"浮标 · 已装备" if permanent_float else ("已加宽" if widening else "加宽 · Z  2点"),widening,points>=2 or widening)
	view.button(Rect2(406,76,115,25),"磁坠 · 已装备" if permanent_magnet else ("已磁吸" if magnetic else "磁吸 · X  2点"),magnetic,points>=2 or magnetic)
	if long_rod:view.text("韧竹长竿",Vector2(582,98),13,Color("f1cb82"))
	if gift_bait:view.text("老周头的奇饵",Vector2(72,122),12,Color("f1cb82"))
	view.text("%d 阶 · %s  /  %d 点"%[tier+1,STAGES[tier],points],Vector2(540,34),13)
	if anomaly!=0:
		view.bubble("金鳞鱼群涌入" if anomaly==1 else "诡异漩涡浮现",Vector2(366,131),true)
		if anomaly==2:
			for i in range(3):view.draw_arc(aim,18+i*13,age*4+i,age*4+i+4.5,32,Color("e9bdef"),1.7,true)
	view.text("老周头 · "+Catalog.MISSIONS[int(stats.goal)],Vector2(249,34),14)
	if int(stats.goal)==0:view.text("%d / 2"%int(stats.progress),Vector2(444,34),13)
	if view.width(note,15)>490:
		view.draw_rect(Rect2(40,326,503,35),Color(0.14,0.17,0.15,0.93))
		view.text(note,Vector2(50,348),12,Color("f4dc9f"))
	else:
		view.bubble(note,Vector2(296,345),collect_flash>0 or held)
	view.button(BOOK,"渔获图鉴 · Tab",book)
	if book:_draw_book(view)
	view.hint="图鉴 · A/D 翻页 · Esc 关闭" if book else "WASD/鼠标瞄准 · Space/左键抛竿或控鱼 · R/右键收线 · Q/E 换饵 · B 图鉴 · Esc 离开"

func _draw_landing(view:Stage) -> void:
	var t:=1-flight/(1.1 if jackpot else 0.56)
	var catch_at:=flight_from.lerp(Vector2(247,309),minf(1,t*1.28))-Vector2(0,sin(minf(1,t*1.28)*PI)*130)
	if t>0.79:catch_at.y-=absf(sin((t-0.79)*30))*18*(1-t)*4
	var tint:=Color("ffdb80") if jackpot else Color("e8f1ca")
	for i in range(32 if jackpot else 10):
		var v:=Vector2(cos(i*2.399),sin(i*2.399))
		var at:=catch_at+v*(22+float(i%7)*13)*(0.34+t)+Vector2(0,t*20)
		view.draw_line(at-Vector2(4,0),at+Vector2(4,0),Color(tint,1-t),1.6)
		view.draw_line(at-Vector2(0,4),at+Vector2(0,4),Color(tint,1-t),1.6)
	if flight_id=="egg_doubao":
		for i in range(3):
			var talk_at:=catch_at+Vector2(33+i*15,-19-i*9-t*23)
			view.draw_rect(box(talk_at,Vector2(15,9)),Color(0.81,0.93,0.89,1-t))
			for j in range(3):view.draw_circle(talk_at+Vector2(j*3-3,0),0.8,Color(0.2,0.38,0.51,1-t))
	view.part(ART,Catalog.entry(flight_id)[1],box(catch_at,Vector2(88,72) if jackpot else Vector2(68,44)),sin(t*8)*26)
	if jackpot:
		var card:=Rect2(117+sin(age*67)*freeze*9,168,520,79)
		view.draw_rect(card,Color("2b3229"))
		view.draw_rect(card,Color("f0ca78"),false,2)
		view.center(Catalog.entry(flight_id)[0]+"  ✦", card.get_center()-Vector2(0,12),23,Color("ffe5a0"))
		var line:String=Catalog.EGGS[flight_id][1] if Catalog.EGGS.has(flight_id) else "这条鱼穿过水面，河里就像落了一把金子。"
		view.center("老周头："+line,card.get_center()+Vector2(0,19),12)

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
