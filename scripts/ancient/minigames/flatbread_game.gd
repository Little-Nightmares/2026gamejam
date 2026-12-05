extends "res://scripts/ancient/minigames/flatbread_cooking_base.gd"

const Life = preload("res://scripts/ancient/life_loop.gd")

const SKILLETS := [Vector2(250,231),Vector2(503,231)]
const TOPPING_ART := ["oil_brush","scallion_dish","sesame_dish","topping_shrimp_bowl"]
const TOPPING_LABEL := ["油","葱","芝麻","鲜虾"]
const TOOL_CENTERS := [Vector2(302,332),Vector2(389,332),Vector2(478,332),Vector2(563,332)]
const BASIN := Rect2(65,255,94,90)
const RECIPE := Rect2(537,318,87,29)
const STOP := Rect2(621,13,120,30)
const AGAIN := Rect2(179,290,193,40)
const EXIT := Rect2(394,290,194,40)
const TOTAL := 5
const SERVINGS := [1,1,1,2,2]
const HEAT_WINDOWS := [Vector2(0.56,0.83),Vector2(0.72,1.05),Vector2(0.90,1.22)]
const HEAT_ICON := ["pancake_raw","pancake_golden","pancake_scorched"]
const HEAT_NAMES := ["软嫩","金黄","焦脆"]

const DOG_HIT := Rect2(633,282,101,78)
const WIND_TIME := 3.8
const ODD_GUESTS := ["", "egg_doubao", "egg_deepseek_whale"]
const ODD_LINES := ["神秘食客：三料都齐，得带去给全船看看。", "豆包客：饼已生成！附赠一首烙饼歌？", "蓝鲸客：想了半天……还是趁热吃吧！"]
var shrimp_recipe := false
var good_spatula := false
var wind_pan := -1
var wind := 0.0
var next_gust := 0.0
var dog := 0.0
var dog_intro := 0.0
var next_dog := 0.0
var hearts := 0.0
var fever := 0.0
var streak := 0
var serve_from := Vector2.ZERO
var sale_special := false
var guests: Array[Dictionary] = [{},{},{}]
var finished_orders := 0
var next_order := 0
var combo := 0
var best_combo := 0
var gold_flips := 0
var matched := 0
var settled := false
var pickup := -1
var flip_flash := 0.0
var serve_flash := 0.0
var particles := 0.0
var burst_at := Vector2.ZERO
var burst_color := Color("f2ce91")
var last_seat := -1
var delivered_heat := [0.0,0.0,0.0]
var hit_pause := 0.0
var rng := RandomNumberGenerator.new()

func _init(chapter) -> void:
	super(chapter,{"title":"阿秀摊 · 烙麦饼"})
	stage.tagline=""
	rng.randomize()
	shrimp_recipe=Life.shrimp_recipe(game.state)
	good_spatula=Life.owned(game.state,"spatula")
	next_gust=rng.randf_range(17,22)
	next_dog=rng.randf_range(16,20)
	pans.clear()
	pans.append(_pan(false))
	pans.append(_pan(false))
	_enqueue(0)

func _pan(loaded:bool) -> Dictionary:
	return {"loaded":loaded,"heat":[0.0,0.0],"side":0,"rest":0.0,"flip":0.0,"toppings":0,"steam":0.0,"sweep":[0.0,0.0,0.0,0.0],"gold":false}

func guest_box(index:int) -> Rect2:
	return Rect2(52+index*226,72,212,77)

func tool_box(index:int) -> Rect2:
	return Closeups.art_box(TOOL_CENTERS[index],Vector2(78,58))

func _enqueue(seat:int) -> void:
	if next_order>=TOTAL:return
	var sequence:=next_order
	next_order+=1
	var flavor:int=[1,0,1,2,1][sequence]
	var toppings: int = [1,3,5,7,3 if rng.randf()<0.5 else 5][sequence]
	if shrimp_recipe and (sequence==1 or (sequence>=2 and rng.randf()<0.4)):
		toppings|=8
	var mystery:=sequence==4 and rng.randf()<0.68
	if mystery:
		flavor=2
		toppings=7
	guests[seat]={"number":sequence+1,"flavor":flavor,"toppings":toppings,"need":SERVINGS[sequence],"served":0,"waiting":0.0,"plate_heat":-1.0,"rush":sequence==3,"mystery":mystery,"odd_guest":rng.randi_range(0,2) if mystery else 0}

func _open_spots() -> void:
	var target:=1 if finished_orders==0 else (2 if finished_orders==1 else 3)
	var count:=0
	for guest in guests:
		if _pending(guest):count+=1
	for i in range(3):
		if count>=target or next_order>=TOTAL:break
		if not _pending(guests[i]):
			_enqueue(i)
			count+=1

func _pending(guest:Dictionary) -> bool:
	return not guest.is_empty() and int(guest.served)<int(guest.need)

func _fresh_round() -> void:
	game.journey.activities.restart_ancient()

func tick(delta:float) -> void:
	if settled:return
	age+=delta
	note_time=maxf(0,note_time-delta)
	flip_flash=maxf(0,flip_flash-delta)
	serve_flash=maxf(0,serve_flash-delta)
	particles=maxf(0,particles-delta)
	fever=maxf(0,fever-delta)
	dog=maxf(0,dog-delta)
	dog_intro=maxf(0,dog_intro-delta)
	hearts=maxf(0,hearts-delta)
	wind=maxf(0,wind-delta)
	if finished_orders>=1 and age>=next_gust and wind<=0:
		wind_pan=rng.randi_range(0,1)
		wind=WIND_TIME
		next_gust=age+rng.randf_range(14,22)
		game.sound.cue("stove_blow",0.08,380,0.8,-8)
	if finished_orders>=1 and age>=next_dog and dog<=0:
		dog=9.5
		dog_intro=0.38
		next_dog=age+rng.randf_range(18,25)
		game.sound.cue("dog_bark",0.06,380,1.33,-12)
	for guest in guests:
		if _pending(guest):
			guest.waiting=float(guest.waiting)+delta
			if not guest.rush and float(guest.waiting)-delta<29.0 and float(guest.waiting)>=29.0:
				combo=0
	if hit_pause>0:
		hit_pause=maxf(0,hit_pause-delta)
		return
	var hot:=0.0
	for i in range(2):
		var pan:=pans[i]
		if not pan.loaded:continue
		pan.rest=maxf(0,float(pan.rest)-delta)
		pan.steam=maxf(0,float(pan.steam)-delta)
		for tool in range(4):pan.sweep[tool]=maxf(0,float(pan.sweep[tool])-delta)
		if float(pan.flip)>0 and float(pan.flip)<=delta*2.1:
			_feedback(SKILLETS[i],Color("ffe0a0") if pan.gold else Color("d2aa7f"))
			game.sound.cue("sack_thud",0.02,140,1.54,-10)
		pan.flip=maxf(0,float(pan.flip)-delta*2.1)
		var surface:int=pan.side
		var oil:=1.10 if int(pan.toppings)&1 else 1.0
		var on_heat:=float(pan.rest)<=0 and float(pan.flip)<0.22
		var rate_now:float=[0.244,0.278][i]
		if wind>0 and wind_pan==i:rate_now*=0.69
		if on_heat:
			hot=maxf(hot,float(pan.heat[surface])+0.18)
			pan.heat[surface]=minf(1.5,float(pan.heat[surface])+delta*rate_now*oil)
		elif float(pan.flip)<0.22:
			pan.heat[surface]=minf(1.5,float(pan.heat[surface])+delta*rate_now*0.07)
	sizzle.pitch_scale=lerpf(0.74,1.52,clampf(hot,0,1))
	sizzle.volume_db=lerpf(-48,-18,clampf(hot,0,1))

func _feedback(at:Vector2,color:Color) -> void:
	burst_at=at
	burst_color=color
	particles=0.48

func _load_dough(index:int) -> void:
	if pans[index].loaded:return
	pans[index]=_pan(true)
	pans[index].steam=0.64
	_feedback(SKILLETS[index],Color("fff1cf"))
	game.sound.cue("sack_thud",0.04,110,1.20,-5)
	game.sound.cue("pancake_flip",0.02,100,0.90,-7)

func _topping(index:int,which:int) -> void:
	var pan:=pans[index]
	if not pan.loaded or float(pan.flip)>0.25 or (which==3 and not shrimp_recipe):return
	var bit:=1<<which
	if int(pan.toppings)&bit:return
	pan.toppings=int(pan.toppings)|bit
	pan.sweep[which]=0.83
	_feedback(SKILLETS[index],[Color("f8d686"),Color("9bc56a"),Color("f0dda7"),Color("f69577")][which])
	game.sound.cue("bamboo_bind" if which==0 else "paper_fold",0.06,100,1.05+which*0.14,-5)

func _flip(index:int) -> void:
	var pan:=pans[index]
	if not pan.loaded or float(pan.flip)>0:return
	var heat:float=pan.heat[pan.side]
	pan.side=1-int(pan.side)
	pan.flip=1.0
	var favorite:=_candidate(pan)
	var band:Vector2=HEAT_WINDOWS[int(guests[favorite].flavor)] if favorite>=0 else HEAT_WINDOWS[1]
	var allowance:=_gold_allowance()
	var good:=heat>=band.x-allowance and heat<=band.y+allowance
	pan.gold=good
	if good:
		gold_flips+=1
		flip_flash=0.91
		hit_pause=0.065
	game.sound.cue("pancake_flip",0.035,75,1.0+0.035*mini(gold_flips,9),-1.0)
	if good:game.sound.cue("future_chime",0.02,220,1.10,-7)
	_feedback(SKILLETS[index]-Vector2(0,23),Color("f6d47f") if good else Color("cfab85"))

func _gold_allowance() -> float:
	return (0.16 if fever>0 else 0.0)+(0.09 if good_spatula else 0.0)

func _wind_box() -> Rect2:
	return Rect2(SKILLETS[wind_pan].x-84,371,168,16)

func _offer_fish() -> void:
	if shrimp_recipe:return
	var choices:=Life.options(game.state,"axiu")
	if choices.is_empty():return
	var id:="river_shrimp" if "river_shrimp" in choices else choices[0]
	var reply:=Life.give(game,"axiu",id)
	if reply.is_empty():return
	shrimp_recipe=true
	served_note=reply
	note_time=4.2
	game.sound.cue("future_chime",0.03)

func _fan(index:int) -> void:
	if wind<=0 or wind_pan!=index:return
	wind=0
	_feedback(SKILLETS[index]+Vector2(0,43),Color("ffd28b"))
	game.sound.cue("stove_blow",0.04,180,1.17,-4)

func _feed_dog(index:int, raw:=false) -> void:
	if dog<=0 or hearts>0:return
	if not raw:
		if not pans[index].loaded:return
		if maxf(pans[index].heat[0],pans[index].heat[1])<1.12:
			served_note="阿秀：那张还香呢。给它搓点面团吧。"
			note_time=2.4
			return
		pans[index]=_pan(false)
	pickup=-1
	hearts=1.7
	dog=maxf(2.7,dog)
	var fed:int=game.state.ancient_trace("stall_dog_treats",0)
	game.state.set_ancient_trace("stall_dog_treats",mini(fed+1,2147483647))
	game.save_pending=true
	served_note="阿秀：又是你！吃了可别跟客人抢板凳。"
	note_time=2.8
	game.sound.cue("dog_bark",0.05,170,1.28,-3)

func _lift(index:int) -> void:
	if not pans[index].loaded:return
	pans[index].rest=1.1
	game.sound.cue("interact",0.03,100,0.84,-5)

func _candidate(pan:Dictionary) -> int:
	var winner:=-1
	var highest:=-999.0
	for i in range(3):
		var guest:=guests[i]
		if not _pending(guest):continue
		var score:float=0.0
		var mask:int=guest.toppings
		for bit in [1,2,4,8]:
			if (int(pan.toppings)&bit)==(mask&bit):score+=2
		var band:Vector2=HEAT_WINDOWS[guest.flavor]
		var mean:float=(pan.heat[0]+pan.heat[1])*0.5
		score-=absf(mean-(band.x+band.y)*0.5)*5
		score+=minf(1.4,float(guest.waiting)/23.0)
		if score>highest:
			highest=score
			winner=i
	return winner

func _serve_seat(index:int,seat:int) -> void:
	if seat<0 or not _pending(guests[seat]):return
	var pan:=pans[index]
	if not pan.loaded or float(pan.flip)>0.22:return
	var a:float=pan.heat[0]
	var b:float=pan.heat[1]
	if minf(a,b)<0.53:
		served_note="双面再烙一会儿，先备下一张或撒料"
		note_time=1.22
		game.sound.cue("interact",0.05,240,0.73,-5)
		return
	var guest:=guests[seat]
	var band:Vector2=HEAT_WINDOWS[guest.flavor]
	var met:=int(pan.toppings)==int(guest.toppings) and minf(a,b)>=band.x and maxf(a,b)<=band.y
	var patience:=float(guest.waiting)<=(16.0 if guest.rush else 29.0)
	var reward:=2 if guest.rush else 1
	combo=combo+reward if met and patience else 0
	streak=streak+1 if met else 0
	if streak==3:
		fever=17.0
		streak=0
		game.sound.cue("future_chime",0.035,255,1.35)
	sale_special=guest.mystery and met
	if sale_special:
		game.sound.cue("crowd_applause",0.035,550)
		var odd_orders:int=game.state.ancient_trace("stall_mystery_orders",0)
		game.state.set_ancient_trace("stall_mystery_orders",mini(odd_orders+1,2147483647))
	best_combo=maxi(best_combo,combo)
	matched+=int(met)
	var id:="stall_%d_%d"%[int(guest.flavor),int(guest.toppings)]
	var done:=clampf(minf(a,b)/0.78,0,1)
	var piece:={"side_a_burn":_burn(a),"side_b_burn":_burn(b),"is_undercooked":false,"doneness":done,"order_id":id,"order_met":met,"toppings":int(pan.toppings)}
	var bread_record:={"doneness":done,"burn_level":maxf(_burn(a),_burn(b)),"visual_seed":rng.randi()}
	batch.append(piece)
	records.append(bread_record)
	guest.served=int(guest.served)+1
	guest.waiting=maxf(0,float(guest.waiting)-8.0)
	delivered_heat[seat]=record_heat(bread_record)
	pans[index]=_pan(false)
	compatibility_score=2 if done>=0.75 and bread_record.burn_level<0.24 else 1
	_save_piece(piece,bread_record)
	Life.bread_served(game,int(pan.toppings),bread_record.burn_level,met,combo)
	served_note="街坊：正合口！　好评 ×%d"%combo if met and patience else ("街坊：是这个味儿。" if met else "街坊：火候各有滋味，这张也香。")
	note_time=2.1
	serve_from=SKILLETS[index]
	serve_flash=0.85
	if sale_special:served_note=ODD_LINES[guest.odd_guest]
	last_seat=seat
	_feedback(guest_box(seat).get_center(),Color("ebce80") if met else Color("b7ab78"))
	game.sound.cue("paper_fold",0.05,100,1.0+0.04*combo,-2)
	if combo>=2:game.sound.cue("future_chime",0.02,235,1.05+0.04*combo,-4)
	if not _pending(guest):
		finished_orders+=1
		if finished_orders==TOTAL:
			_close_shift()
			return
	_open_spots()

func _save_piece(piece:Dictionary,bread_record:Dictionary) -> void:
	var state=game.state
	var legacy:Dictionary=state.ancient_trace("flatbread",{})
	var count:=int(legacy.get("saved_count",0))
	if count>=2147483647:return
	var recent:Array=legacy.get("latest_batch",[]).duplicate()
	recent.append(piece)
	if recent.size()>3:recent.pop_front()
	var best:Dictionary=legacy.get("best_record",bread_record)
	if _quality(bread_record)>_quality(best):best=bread_record
	state.set_ancient_trace("flatbread",{"saved_count":count+1,"best_record":best,"latest_batch":recent})
	var inventory:Dictionary=state.ancient_trace("flatbread_inventory",{})
	var items:Array=inventory.get("pieces",[]).duplicate()
	var first:=int(inventory.get("first_index",count))
	if first+items.size()!=count:
		items=[]
		first=count
	items.append(piece)
	if items.size()>64:
		items.pop_front()
		first+=1
	state.set_ancient_trace("flatbread_inventory",{"first_index":first,"pieces":items})
	game.journey.activities.world.record("bread",compatibility_score)

func _close_shift() -> void:
	if settled or batch.is_empty():return
	settled=true
	sizzle.stop()
	var state=game.state
	var history:Dictionary=state.ancient_trace("bread_stall_records",{}).duplicate()
	state.set_ancient_trace("bread_stall_records",{"shifts":mini(2147483647,int(history.get("shifts",0))+1),
		"best_combo":maxi(best_combo,int(history.get("best_combo",0))),
		"matched":mini(2147483647,matched+int(history.get("matched",0))),
		"full_shifts":mini(2147483647,int(finished_orders==TOTAL)+int(history.get("full_shifts",0)))})
	game.save_pending=true
	reaction="阿秀：饼趁热，手艺也给你留着。"
	game.sound.cue("crowd_applause" if finished_orders==TOTAL else "future_chime",0.03)

func finish_on_exit() -> void:
	_close_shift()

func input(event:InputEvent) -> bool:
	if settled:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode==KEY_R:_fresh_round()
			if event.physical_keycode in [KEY_SPACE,KEY_ENTER, KEY_KP_ENTER]:return true
		elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			var at:=stage.local_point(event)
			if AGAIN.has_point(at):_fresh_round()
			return EXIT.has_point(at)
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1,KEY_2:focus=event.physical_keycode-KEY_1
			KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT:focus=1-focus
			KEY_Q:_load_dough(focus)
			KEY_E,KEY_R,KEY_F:_topping(focus,[KEY_E,KEY_R,KEY_F].find(event.physical_keycode))
			KEY_V:_topping(focus,3)
			KEY_H:_offer_fish()
			KEY_SPACE:_flip(focus)
			KEY_W:_lift(focus)
			KEY_G:_fan(wind_pan)
			KEY_B:_feed_dog(focus,not pans[focus].loaded or maxf(pans[focus].heat[0],pans[focus].heat[1])<1.12)
			KEY_ENTER, KEY_KP_ENTER:_serve_seat(focus,_candidate(pans[focus]))
			KEY_T:_close_shift()
	elif event is InputEventMouseMotion:
		pointer=stage.local_point(event)
		if mouse_pan>=0 and pointer.distance_to(press_point)>15:dragging=mouse_pan
	elif event is InputEventMouseButton:
		_mouse(event)
	return false

func _mouse(event:InputEventMouseButton) -> void:
	var at:=stage.local_point(event)
	var pan:=Closeups.nearest(at,SKILLETS,106 if pickup>=0 else 93)
	if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if pan>=0:
			focus=pan
			_lift(pan)
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:return
	if event.pressed:
		pointer=at
		if wind>0 and _wind_box().has_point(at):
			_fan(wind_pan)
			return
		if not shrimp_recipe and RECIPE.has_point(at):
			_offer_fish()
			return
		if STOP.has_point(at):
			_close_shift()
			return
		if BASIN.has_point(at):
			pickup=0
			return
		for i in range(4 if shrimp_recipe else 3):
			if tool_box(i).has_point(at):
				pickup=i+1
				game.sound.cue("interact",0.025,130)
				return
		if pan>=0:
			focus=pan
			if pickup>=0:_apply_pickup(pan)
			else:
				mouse_pan=pan
				press_point=at
	else:
		if dog>0 and DOG_HIT.has_point(at):
			if pickup==0:_feed_dog(focus,true)
			elif dragging>=0:_feed_dog(dragging)
			mouse_pan=-1
			dragging=-1
			return
		if pickup>=0 and pan>=0:_apply_pickup(pan)
		if mouse_pan>=0:
			if dragging>=0:
				for seat in range(3):
					if guest_box(seat).has_point(at):_serve_seat(mouse_pan,seat)
			elif pan==mouse_pan:_flip(pan)
		mouse_pan=-1
		dragging=-1

func _apply_pickup(pan:int) -> void:
	if pickup==0:_load_dough(pan)
	else:_topping(pan,pickup-1)
	pickup=-1

func draw_stage(view:Stage) -> void:
	view.tex(ASSET,"hearth_dual_bg",view.ART)
	view.button(STOP,"收摊 · T",false,not batch.is_empty())
	var level:int=[1,2,2,3,4,4][finished_orders]
	view.text("%d 阶 · %s　好评 ×%d　%d / 5"%[level,["试锅","双锅","赶船","满摊"][level-1],combo,finished_orders],Vector2(259,34),15)
	if fever>0:
		view.button(Rect2(493,14,114,25),"✦ 炉火纯青",true)
	for i in range(3):_draw_guest(view,i)
	for i in range(2):_draw_pan(view,i)
	view.part(ASSET,"dough_basin",BASIN)
	view.center("面盆 · Q",BASIN.get_center()+Vector2(0,49),13)
	if not shrimp_recipe and not Life.options(game.state,"axiu").is_empty():
		view.button(RECIPE,"送鱼 · H",true)
	for i in range(4 if shrimp_recipe else 3):
		if pickup==i+1:view.glow(TOOL_CENTERS[i],38,Color(1,0.79,0.37,0.6))
		view.part("life_loop_b1" if i==3 else ASSET,TOPPING_ART[i],tool_box(i))
		view.center(TOPPING_LABEL[i]+" · "+["E","R","F","V"][i],TOOL_CENTERS[i]+Vector2(0,33),13)
	if dog>0:_draw_dog(view)
	if pickup>=0 and Stage.ART.has_point(pointer):
		var snap:=Closeups.nearest(pointer,SKILLETS,106)
		if snap>=0:
			view.glow(SKILLETS[snap],62,Color(1,0.76,0.24,0.42))
			view.draw_arc(SKILLETS[snap],56,0,TAU,40,Color("ffe194"),2,true)
		var stem: String = "pancake_raw" if pickup==0 else TOPPING_ART[pickup-1]
		view.part("life_loop_b1" if pickup==4 else ASSET,stem,Closeups.art_box(pointer+Vector2(11,-15),Vector2(44,38)),0,Color(1,1,1,0.74))
	if dragging>=0:
		var pan:=pans[dragging]
		_draw_dough(view,pan,pointer,0.69)
	if particles>0:
		for i in range(13):
			var v:=Vector2(cos(i*2.41),sin(i*2.41))*(18+i*3)*(0.50-particles)*3.5
			view.draw_rect(Rect2(burst_at+v,Vector2(3+i%2,3)),Color(burst_color,minf(1,particles*2.7)))
	if flip_flash>0:
		var punch:=sin((1-flip_flash)*PI)*6
		view.glow(Vector2(640,202),51,Color(1,0.71,0.23,flip_flash*0.55))
		view.center("金黄！",Vector2(637,200-punch),30,Color("ffde81"))
		view.center("%d 次漂亮翻面"%gold_flips,Vector2(640,220),12)
	if wind>0 and wind_pan>=0:_draw_wind(view)
	if note_time>0:
		var w:=view.width(served_note,13)+14.0
		var at:=Vector2(minf(544,719-w*0.5),269)
		view.draw_rect(Closeups.art_box(at,Vector2(w,24)),Color("3a2c20"))
		view.center(served_note,at+Vector2(0,4),13)
	view.hint="A/D 选锅 · Q 下锅 · E/R/F/V 加料 · Space 翻 · W 离火 · Enter 递客 · G 扇风 · B 喂狗 · T 收摊 · Esc 离开"
	if settled:_draw_close(view)

func _draw_guest(view:Stage,i:int) -> void:
	var area:=guest_box(i)
	var guest:=guests[i]
	var waiting:=_pending(guest)
	view.draw_rect(area,Color(0.14,0.105,0.085,0.94))
	view.draw_rect(area,Color("d8b574") if waiting else Color("87714d"),false,1)
	var plate:=area.position+Vector2(39,40)
	view.part(ASSET,"wooden_plate",Closeups.art_box(plate,Vector2(62,48)))
	if i==last_seat and serve_flash>0:
		view.glow(plate,39+serve_flash*19,Color(0.9,0.72,0.3,serve_flash*0.55))
		var t:=clampf((0.85-serve_flash)/0.42,0,1)
		var spot:=serve_from.lerp(plate,t)-Vector2(0,sin(t*PI)*71)
		if t>=1:spot.y-=absf(sin(serve_flash*32))*serve_flash*12
		Closeups.bread_piece(view,spot,delivered_heat[i],0.58)
		for j in range(17 if sale_special else 7):
			var v:=Vector2(cos(j*2.4),sin(j*2.4))
			var coin:=plate+v*(26+float(j%6)*13)*(1.0-serve_flash)+Vector2(0,-serve_flash*16)
			view.draw_circle(coin,1.6+float(j%2),Color(1,0.77,0.37,serve_flash))
		if t>=0.6:view.text("♡" if sale_special else "♪",plate+Vector2(22,-14),23,Color("ffd17c"))
	if guest.is_empty():
		view.text("候客",area.position+Vector2(77,37),14,Color("b6a181"))
		return
	var flavor:int=guest.flavor
	var tag:String="赶船 ×2" if guest.rush else ("神秘奇客" if guest.mystery else HEAT_NAMES[flavor])
	if guest.odd_guest>0:
		tag=["","豆包客","深思蓝鲸"][guest.odd_guest]
		if i!=last_seat or serve_flash<=0:
			view.part("mg_11_fishing_kit",ODD_GUESTS[guest.odd_guest],Closeups.art_box(plate-Vector2(0,11),Vector2(53,53)),sin(age*6)*4)
	view.text("%02d  %s   %d/%d"%[int(guest.number),tag,int(guest.served),int(guest.need)],area.position+Vector2(74,21),14,
		Color("ffc27a") if guest.rush or guest.mystery else Color("efdcac"))
	view.part(ASSET,HEAT_ICON[flavor],Rect2(area.position+Vector2(74,29),Vector2(27,26)))
	for k in range(4):
		if int(guest.toppings)&(1<<k):
			view.part("life_loop_b1" if k==3 else ASSET,TOPPING_ART[k],Rect2(area.position+Vector2(100+k*26,30),Vector2(25,23)))
	var patience:=clampf(1-float(guest.waiting)/(16.0 if guest.rush else 29.0),0,1)
	view.draw_rect(Rect2(area.position+Vector2(74,62),Vector2(123,4)),Color("524137"))
	view.draw_rect(Rect2(area.position+Vector2(74,62),Vector2(123*patience,4)),Color("c5ab76") if waiting else Color("839d6b"))

func _draw_pan(view:Stage,i:int) -> void:
	var pan:=pans[i]
	var at:Vector2=SKILLETS[i]+Vector2(sin(age*93)*particles*4.2 if burst_at.distance_to(SKILLETS[i])<44 else 0,17 if float(pan.rest)>0 else 0)
	var tint:=Color("f1d8aa") if focus==i else Color("c4baa2")
	if wind>0 and wind_pan==i:tint=tint.lerp(Color("899393"),0.42)
	view.part(ASSET,"griddle_close",Closeups.art_box(at,Vector2(188,163)),0,tint)
	view.center("%d 锅"%int(i+1),at+Vector2(-77,-58),14)
	if fever>0:
		view.glow(at+Vector2(0,51),76,Color(0.14,0.61,1,0.42))
		for j in range(11):
			var flame:=fposmod(age*(2.0+float(j%4)*0.3)+j*0.197,1)
			var x:=at.x-49+j*10
			view.draw_line(Vector2(x,at.y+50),Vector2(x+sin(age*15+j)*7,at.y+45-flame*20),Color("83dfff").lerp(Color("ffd479"),flame),2.5)
	if not pan.loaded or dragging==i:return
	var lift:=sin(PI*float(pan.flip))*86
	var squash:=1.0
	if float(pan.steam)>0:
		var elastic:=float(pan.steam)/0.64
		squash=1.0+sin((1-elastic)*17-PI/2)*elastic*0.48
	if float(pan.flip)>0:
		for j in range(3):
			var trail:=at-Vector2(0,sin(PI*clampf(float(pan.flip)+j*0.078,0,1))*86)
			view.draw_arc(trail,28+j*5,3.1,6.2,26,Color(1,0.78,0.32,0.61-float(j)*0.15),2.3,true)
	_draw_dough(view,pan,at-Vector2(0,lift),maxf(0.23,absf(cos(PI*float(pan.flip))))*squash)
	if float(pan.flip)<0.22:_draw_seasoning(view,pan,at)
	var hot:float=pan.heat[pan.side]
	if float(pan.steam)>0:
		var puff:=float(pan.steam)
		view.part(ASSET,"steam_0%d"%posmod(int(age*12),6),
			Closeups.art_box(at-Vector2(0,48+(0.64-puff)*38),Vector2(117,78)),0,Color(1,0.98,0.93,puff*1.5))
	if hot>=0.40 and float(pan.flip)<=0.22:
		var steam_tint:=Color("fbe4bf").lerp(Color("292322"),smoothstep(0.95,1.32,hot))
		if hot>1.13:
			for j in range(6):
				var t:=fposmod(age*1.19+j*0.15,1)
				view.part(ASSET,"steam_0%d"%posmod(int(age*11)+j,6),
					Closeups.art_box(at+Vector2(sin(t*3+j)*36,-24-t*63),Vector2(45+t*31,31+t*23)),0,Color(0.22,0.17,0.16,0.54*(1-t)))
		steam_tint.a=0.84
		view.part(ASSET,"steam_0%d"%posmod(int(age*10)+i,6),Closeups.art_box(at-Vector2(0,38),Vector2(94,65)),0,steam_tint)
		if hot<1.1:
			for j in range(5):
				var spot:=at+Vector2(cos(j*4.1),sin(j*4.1))*34
				view.draw_circle(spot,1.3+absf(sin(age*15+j))*1.7,Color(0.95,0.83,0.55,0.8))

func _draw_seasoning(view:Stage,pan:Dictionary,at:Vector2) -> void:
	for kind in range(4):
		var effect:=float(pan.sweep[kind])
		if effect<=0:continue
		var t:=1-effect/0.83
		if kind==0:
			var brush:=at+Vector2(lerpf(-40,38,t),sin(t*PI)*-9)
			view.draw_arc(at,18+t*18,3.3,6.0,30,Color(1,0.84,0.42,effect),3.0,true)
			view.part(ASSET,"oil_brush",Closeups.art_box(brush,Vector2(56,42)),-27+t*36,Color(1,1,1,minf(1,effect*2.2)))
		else:
			var tint:Color=[Color("b6db6b"),Color("ffde94"),Color("f6a184")][kind-1]
			for j in range(14):
				var u:=clampf(t*1.62-float(j)*0.042,0,1)
				var offset:=Vector2(cos(j*2.4),sin(j*2.4))*float(15+j%4*7)
				var seed_at:=at+offset*u+Vector2((float(j%3)-1)*(1-u)*38,-71*(1-u)-sin(u*PI)*16)
				view.draw_rect(Rect2(seed_at,Vector2(3,2)),Color(tint,minf(u*8,1.0)))

func _draw_wind(view:Stage) -> void:
	var at:Vector2=SKILLETS[wind_pan]+Vector2(0,58)
	var ribbon:=_wind_box()
	view.draw_rect(ribbon,Color("3c3428"))
	view.draw_rect(ribbon,Color("ac9974"),false)
	view.center("穿堂风 · %d 锅 · G 扇火"%(wind_pan+1),ribbon.get_center()+Vector2(0,4),12)
	for i in range(7):
		var t:=fposmod(age*0.92+i*0.166,1)
		var streak:=at+Vector2(128*(0.5-t),-97+float(i)*12)
		view.draw_arc(streak,11+float(i)*2,3.6,5.65,20,Color(0.67,0.89,0.93,sin(t*PI)*0.78),1.4,true)

func _draw_dog(view:Stage) -> void:
	var rise:=minf(1.0-dog_intro/0.38,dog/0.8)
	var nose:=DOG_HIT.get_center()+Vector2(0,9+(1-rise)*22+sin(age*10)*2)
	view.part("mg_01_flatbread","stall_sneak_dog",Closeups.art_box(nose,Vector2(86,66)),
		sin(age*(17 if hearts>0 else 7))*5,Color(1,1,1,rise))
	if hearts>0:
		for i in range(5):view.text("♥",nose+Vector2(-36+i*16,-29-(1.7-hearts)*36+sin(age*7+i)*5),18,Color(1,0.62,0.51,clampf(hearts,0,1)))
	else:
		view.center("喂饼 · B",nose+Vector2(0,-30),13,Color("ffe1ac"))

func _draw_dough(view:Stage,pan:Dictionary,at:Vector2,shape:float) -> void:
	var heat:float=maxf(float(pan.heat[pan.side]),float(pan.heat[1-pan.side])*0.85)
	Closeups.bread_piece(view,at,heat,shape)
	if int(pan.toppings)&1:
		view.draw_arc(at-Vector2(0,4),30,3.4,5.55,26,Color(1,0.87,0.53,0.71),2,true)
	for kind in [1,2,3]:
		if not (int(pan.toppings)&(1<<kind)):continue
		var tint:Color=[Color("7db34b"),Color("ffde96"),Color("f59679")][kind-1]
		for j in range(15):
			var radius:float=13+j%4*5
			var spot:=at+Vector2(cos(j*2.39+kind),sin(j*2.39+kind)*shape)*radius
			view.draw_rect(Rect2(spot,Vector2(4 if kind==1 else 2,2)),tint)

func _draw_close(view:Stage) -> void:
	view.draw_rect(view.ART,Color(0.12,0.08,0.06,0.88))
	view.center("阿秀摊 · 收摊小记",Vector2(384,145),26)
	view.center("交付 %d / 5 位街坊 · 装盘 %d 张"%[finished_orders,batch.size()],Vector2(384,190),19)
	view.center("合口味 %d 张　漂亮翻面 %d 次　最高好评 ×%d"%[matched,gold_flips,best_combo],Vector2(384,230),16)
	view.button(AGAIN,"继续再烙 · R")
	view.button(EXIT,"收摊离开 · Enter")
	view.hint="R 再烙一轮　 Enter 收摊　 Esc 返回河街"
