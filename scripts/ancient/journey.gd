extends RefCounted

const Landmark=preload("res://scripts/ancient/landmark.gd")
const Act=preload("res://scripts/ancient/activities.gd")
const MODERN="modern"
const FUTURE="future"
const FERRY="ferry_deck"
const HEIGHTS=[0.0,3.85,7.35]
const EVENTS={
 "modern.watergate":["古水门 · 看文保牌",""],
 "modern.pier":["阿诚 · 停运告示","modern.watergate"],
 "modern.market":["周阿婆 · 老市集","modern.watergate"],
 "modern.foodhall":["周阿婆 · 新食集","modern.watergate"],
 "modern.community":["林岚 · 志愿者船票","modern.pier"],
 "modern.crisis":["旧渡码头 · 候船名单","modern.started"],
 "modern.motion":["候船的同学","modern.crisis"],
 "modern.photos":["想给末班船拍照的夫妻","modern.crisis"],
 "modern.patient":["拿挂号单的老大爷","modern.crisis"],
 "modern.push":["把长桌推到河边","modern.crisis"],
 "modern.lamp1":["摆第一盏灯","modern.push"],
 "modern.lamp2":["摆第二盏灯","modern.push"],
 "modern.lamp3":["摆第三盏灯","modern.push"],
 "modern.board":["阿诚 · 核对登船人数","modern.crisis_resolved"],
 "modern.shore_lamps":["周师傅 · 修灯脚","modern.crisis_resolved"],
 "modern.shore_kitchen":["周阿婆 · 岸边灶台","modern.shore_lamps"],
 "modern.dinner":["河岸 · 长桌晚饭","modern.branch_done"],
 "modern.dawn":["小舟 · 清晨告别","modern.dinner"],
 "modern.cross":["沿河岸继续走","modern.dawn"],
 "ferry.helm":["阿诚 · 驾驶舱","modern.crisis_resolved"],
 "ferry.bench":["长凳 · 乘客","ferry.helm"],
 "ferry.stern":["小舟 · 船尾","ferry.bench"],
 "ferry.arrive":["渡船靠岸","ferry.stern"],
 "future.restaurant":["老吴 · 来尝麦饼","modern.complete"],
 "future.street":["街区代表 · 灯景模板","future.restaurant"],
 "future.console":["周舟 · 公共调试台","future.visited_street"],
 "future.cabinet":["古水门 · 鱼灯展柜","future.console"],
 "future.alarm":["调试台 · 18:50","future.archive_seen"],
 "future.template":["调试台 · 标准灯景","future.alarm"],
 "future.box":["搬开物料箱","future.archive_seen"],
 "future.speaker":["把音箱转向东侧","future.archive_seen"],
 "future.chair":["把椅子挪进背风处","future.archive_seen"],
 "future.dim1":["调节 1 段路灯","future.archive_seen"],
 "future.dim2":["调节 2 段路灯","future.archive_seen"],
 "future.dim3":["调节 3 段路灯","future.archive_seen"],
 "future.breaker1":["1 号灯组 · 接线盒","future.alarm"],
 "future.breaker2":["2 号灯组 · 接线盒","future.alarm"],
 "future.breaker3":["3 号灯组 · 接线盒","future.alarm"],
 "future.breaker4":["4 号灯组 · 接线盒","future.alarm"],
 "future.breaker5":["5 号灯组 · 接线盒","future.alarm"],
 "future.main_switch":["河湾灯景 · 主闸","future.alarm"],
 "future.farewell":["周舟 · 河岸栏杆","future.power_on"],
 "future.late_table":["老吴与郑伯 · 长桌","future.power_on"],
 "future.late_pool":["小满 · 试航湾","future.power_on"],
 "future.late_walk":["夜班维护员","future.power_on"],
 "ending.gaze":["驻足观看","future.lantern_lit"],
}
const RESULT_FACT={
 "modern.community":"modern.started",
 "modern.shore_kitchen":"modern.branch_done",
 "future.street":"future.visited_street",
 "future.cabinet":"future.archive_seen",
 "future.farewell":"future.lantern_lit",
}
const MODERN_EVENTS=[
 ["modern.watergate",3580],["modern.pier",340],["modern.market",1020],
 ["modern.foodhall",1280],["modern.community",2100],["modern.crisis",340],
 ["modern.motion",490],["modern.photos",640],["modern.patient",220],
 ["modern.push",2290],["modern.lamp1",2465],["modern.lamp2",2540],["modern.lamp3",2615],
 ["modern.board",340],
 ["modern.shore_lamps",2460],["modern.shore_kitchen",2600],["modern.dinner",2530],
 ["modern.dawn",2690],["modern.cross",3740],
]
const FERRY_EVENTS=[
 ["ferry.helm",180],["ferry.bench",430],["ferry.stern",648],["ferry.arrive",780],
]
const FUTURE_EVENTS=[
 ["future.restaurant",488,2],["future.street",690,2],
 ["future.console",3040,2],["future.cabinet",2980],
 ["future.alarm",3040,2],["future.template",3170,2],
 ["future.box",1488],["future.speaker",1400],["future.chair",1260],
 ["future.dim1",1360,2],["future.dim2",2000,2],["future.dim3",2640,2],
 ["future.breaker1",3551],["future.breaker2",3771],["future.breaker3",3931],
 ["future.breaker4",4051],["future.breaker5",4171],["future.main_switch",3460],
 ["future.farewell",3240],["future.late_table",560,2],["future.late_pool",2060],
 ["future.late_walk",3180,2],["ending.gaze",2980],
]

var game
var activities:Node

func _init(chapter) -> void:
 game=chapter

func setup() -> void:
 activities=Act.new()
 activities.journey=self
 game.add_child(activities)

func mark(level, id:String, x:float, floor_id:int, label:String, action:String="", spawn:=false) -> void:
 var marker=Landmark.new()
 marker.name=id.replace(".","_")
 marker.id=id
 marker.label=label
 marker.action=action if action!="" else id
 marker.spawn=spawn
 marker.position=Vector3(x/40.0,height(level.map_id,floor_id,x),0)
 level.get_node("Landmarks").add_child(marker)

func author(level) -> void:
 activities.author(level)
 var events:Array={MODERN:MODERN_EVENTS,FERRY:FERRY_EVENTS,FUTURE:FUTURE_EVENTS}.get(level.map_id,[])
 for event in events:
  var id:String=event[0]
  mark(level,id,event[1],event[2] if event.size()==3 else 1,EVENTS[id][0])
 match level.map_id:
  "ancient":
   mark(level,"ancient.cross",4680,1,"沿河岸继续走")
  MODERN:
   mark(level,"watergate_entry",3640,1,"","",true)
   mark(level,"return_from_ferry",530,1,"","",true)
   mark(level,"modern.stair_ground",1760,1,"上楼 · 新食集与社区","floor")
   mark(level,"modern.stair_upper",1840,2,"下楼 · 河街","floor")
   mark(level,"modern.ramp_ground",2840,1,"沿缓坡上观景台","floor")
   mark(level,"modern.ramp_upper",3260,2,"沿缓坡下河街","floor")
  FERRY:
   mark(level,"embark",110,1,"","",true)
  FUTURE:
   mark(level,"street_entry",320,2,"","",true)
   for side in ["west","east"]:
    var x:=880.0 if side=="west" else 3280.0
    for floor_id in range(1,4):
     mark(level,"future.%s%d"%[side,floor_id],x,floor_id,("西" if side=="west" else "东")+"光梯","floor")

func height(map_id:String,floor_id:int,x:float) -> float:
 if map_id==MODERN and floor_id==2 and x>=2800:return 2.45
 return HEIGHTS[floor_id-1]

func floor_at(map_id:String,marker) -> int:
 if marker.position.y>=7.0:return 3
 if map_id in [MODERN,FUTURE] and marker.position.y>2.0:return 2
 return 1

func available(id:String) -> bool:
 var facts:Dictionary=game.state.facts
 if id=="floor":return true
 if activities.knows(id):return activities.available(id)
 if not EVENTS.has(id):return false
 var required:String=EVENTS[id][1]
 if required!="" and not facts.get(required,false):return false
 if id=="modern.crisis":
  return not facts.get(id,false) and game.state.results.has("activity.saw") and (facts.get("modern.fold",false) or facts.get("modern.record",false))
 if id.begins_with("modern.shore") and game.state.choices.get("modern.ferry","")!="shore":return false
 if id=="modern.board":return not game.state.choices.has("modern.ferry") and (facts.get("modern.ticket",false) or game.state.results.has("activity.ticket"))
 if id in ["modern.motion","modern.photos","modern.patient","modern.push","modern.lamp1","modern.lamp2","modern.lamp3"]:
  return not facts.get("modern.crisis_resolved",false) and not facts.get(id,false)
 if id.begins_with("future.dim"):return true
 if id in ["future.template","future.main_switch"]:return not facts.get("future.power_on",false)
 if id.begins_with("future.breaker"):return not facts.get("future.power_on",false) and not facts.get(id,false)
 return not facts.get(RESULT_FACT.get(id,id),false)

func goal() -> String:
 var f:Dictionary=game.state.facts
 match game.state.map_id:
  MODERN:
   if f.get("modern.dawn",false):return "从古水门沿河岸继续走"
   if f.get("modern.dinner",false):return "清晨，在长桌旁与小舟告别"
   if f.get("modern.branch_done",false):return "回河岸长桌吃晚饭"
   if game.state.choices.get("modern.ferry","")=="shore":return "去岸边长桌看看周师傅和周阿婆"
   if f.get("modern.crisis_resolved",false):
    return "回码头决定是否登船" if f.get("modern.ticket",false) or game.state.results.has("activity.ticket") else "去旧渡口帮阿诚核对末班船票"
   if f.get("modern.crisis",false):return "帮阿诚分流候船乘客"
   if f.get("modern.started",false):
    if not game.state.results.has("activity.saw"):return "到新食集帮周阿婆锯短旧竹架"
    return "回旧渡码头看候船名单" if f.get("modern.fold",false) or f.get("modern.record",false) else "陪小舟折纸船，或帮小陆录河声"
   if f.get("modern.pier",false):return "去社区小屋找林岚领志愿者票"
   if f.get("modern.watergate",false):return "向西走，去旧渡码头看停运告示"
   return "看看古水门的文保牌与刻痕"
  FERRY:
   if f.get("ferry.stern",false):return "到船尾等船靠岸"
   if f.get("ferry.bench",false):return "到船尾找小舟"
   if f.get("ferry.helm",false):return "到甲板中段听乘客聊天"
   return "去驾驶舱门边找阿诚"
  FUTURE:
   if f.get("future.lantern_lit",false):
    return "" if game.state.trace("future","dog_feeding")!=null else "去石阶看看胖狗，或到河岸驻足"
   if f.get("future.power_on",false):
    if not game.state.results.has("future.stickers"):return "给河岸灯架贴纸，或去栏杆边找周舟"
    return "去河岸栏杆边找周舟"
   if f.get("future.alarm",false):return "到河湾找出异常灯组，再去主闸"
   if f.get("future.archive_seen",false):
    if not game.state.results.has("future.balance"):return "到试航湾给灯船配重，或回二楼找周舟"
    return "回二楼调试台找周舟"
   if f.get("future.console",false):
    return "去古水门旁看鱼灯展柜" if game.state.floor_id==1 else "乘光梯到一楼看鱼灯展柜"
   if f.get("future.visited_street",false):return "沿二楼街区前往东侧调试台"
   if f.get("future.restaurant",false):
    if not game.state.results.has("activity.wu_bread"):return "帮老吴烙麦饼，或去门口听郑伯说话"
    if not game.state.results.has("activity.meal"):return "用餐柜取餐，或去门口听郑伯说话"
    return "去餐馆门口听郑伯和街区代表说话"
   return "去老吴餐馆看看"
 return ""

func interact(marker) -> void:
 var id:String=marker.action
 if activities.knows(id):
  activities.start(id)
  return
 match id:
  "floor":
   change_floor(marker.id)
  "modern.cross":
   game.travel(FUTURE,"street_entry",set_fact.bind("modern.complete"),func():game.hud.notify("三十年后 · 近未来河岸"))
  "ferry.arrive":
   game.sound.cue("ferry_dock_bump")
   game.travel(MODERN,"return_from_ferry",set_fact.bind("modern.branch_done"))
  "modern.motion","modern.photos","modern.lamp1","modern.lamp2","modern.lamp3":
   set_fact(id)
   update_capacity()
   game.hud.light_pulse(0.035)
  "modern.patient":
   game.hud.notify("林岚：他是过江看病的，让他先上。")
  "modern.push":
   activities.start("modern.push")
  "modern.board":
   game.speak(id,func():choose("阿诚",["使用志愿者票，登船","把票让给候补居民，留在岸上"],[
    func():
     game.sound.cue("horn")
     game.sound.cue("ferry_dock_bump")
     game.travel(FERRY,"embark",func():game.state.choices["modern.ferry"]="boat"),
    func():
     game.state.choices["modern.ferry"]="shore"
     game.save_pending=true
     game.finish_dialogue()]))
  "modern.dinner":
   game.playing_river_recording=true
   game.speak(id,set_fact.bind(id))
  "future.box","future.speaker","future.chair":
   game.sound.cue("chair_move")
   set_fact(id)
   if quiet():game.hud.notify("郑伯：别贴什么专座，我就是坐会儿。")
  "future.dim1","future.dim2","future.dim3":
   choose("周舟",["亮一点","暗一点","保持原样"],[
    set_brightness.bind(id,1.28),set_brightness.bind(id,0.62),set_brightness.bind(id,1.0)])
  "future.template":
   game.hud.notify("周舟：先把没通过检测的灯组找出来。")
  "future.breaker1","future.breaker2","future.breaker3":
   game.hud.notify("周舟：这组灯没事，留着。")
  "future.breaker4","future.breaker5":
   game.sound.cue("electric_spark")
   set_fact(id)
   game.renderer.add_shake(0.22)
   game.sound.cue("breaker_switch")
   game.hud.notify(id.right(1)+" 号灯组已断开")
  "future.main_switch":
   if not game.state.facts.get("future.breaker4",false) or not game.state.facts.get("future.breaker5",false):
    game.hud.notify("还有异常灯组没有断开。")
    return
   game.speak("future.safety",func():
    game.sound.cue("breaker_switch")
    set_fact("future.power_on")
    game.renderer.pulse_memory_echo(0.45,2.45)
    game.speak("future.lights",func():pass))
  "future.alarm":
   game.sound.cue("future_alarm")
   game.speak(id,set_fact.bind(id))
  "ending.gaze":
   game.sound.cue("gaze")
   game.gaze_active=true
   game.speak(id,func():
    choose("旅人",["再待一会儿","结束旅程"],[
     func():game.gaze_active=false;game.finish_dialogue(),
     func():finish_journey()]))
  _:
   if id=="modern.community":game.sound.cue("chair_move")
   game.speak(id,set_fact.bind(RESULT_FACT.get(id,id)))

func set_brightness(id:String,value:float) -> void:
 game.state.results[id]=value
 game.save_pending=true
 game.finish_dialogue()

func quiet() -> bool:
 var facts:Dictionary=game.state.facts
 return facts.get("future.box",false) and facts.get("future.speaker",false) and facts.get("future.chair",false)

func capacity() -> int:
 var f:Dictionary=game.state.facts
 var n:=67
 if f.get("modern.motion",false):n-=1
 if f.get("modern.photos",false):n-=8
 if f.get("modern.lamp1",false) and f.get("modern.lamp2",false) and f.get("modern.lamp3",false):n-=20
 return n

func update_capacity() -> void:
 game.sound.cue("suitcase_roll",0.02,1000)
 var count:=capacity()
 game.hud.notify("待登船 %d / 核载 40"%count)
 if count<=40:set_fact("modern.crisis_resolved")

func set_fact(key:String) -> void:
 game.state.facts[key]=true
 game.save_pending=true

func choose(speaker:String,labels:Array,callbacks:Array) -> void:
 game.mode=game.Mode.DIALOGUE
 game.player.controllable=false
 game.hud.show_page(speaker,"")
 game.hud.choose(labels,callbacks)

func change_floor(id:String) -> void:
 if game.state.map_id==MODERN:
  var peers:={"modern.stair_ground":"modern.stair_upper","modern.stair_upper":"modern.stair_ground",
   "modern.ramp_ground":"modern.ramp_upper","modern.ramp_upper":"modern.ramp_ground"}
  move_to_floor(peers[id])
  return
 var labels:Array=[]
 var callbacks:Array=[]
 for floor_id in range(1,4):
  if floor_id==game.state.floor_id:continue
  labels.append(str(floor_id)+"F")
  callbacks.append(move_to_floor.bind(id.left(-1)+str(floor_id)))
 labels.append("留在本层")
 callbacks.append(game.finish_dialogue)
 choose("光梯",labels,callbacks)

func move_to_floor(id:String) -> void:
 var marker=game.level.marker(id)
 if marker==null:return
 game.sound.cue("maglev_lift" if game.state.map_id==FUTURE else "stairs")
 game.hud.close_dialogue()
 game.mode=game.Mode.TRANSITION
 game.player.controllable=false
 var x:float=marker.position.x*40.0
 var y:float=364-marker.position.y*40.0
 var from:Vector2=game.player.position
 game.player.set_physics_process(false)
 var cabin:Node3D
 var window:Node3D
 var cabin_base_y:=0.0
 var glass_base_y:=0.0
 if game.state.map_id==FUTURE:
  var side:="West" if id.begins_with("future.west") else "East"
  cabin=game.level.get_node_or_null("Scenery/"+side+"ElevCabin")
  window=game.level.get_node_or_null("Scenery/"+side+"ElevCabinGlass")
  if cabin and window:
   cabin_base_y=cabin.get_meta("mesh_offset",cabin.position.y-3.85)
   glass_base_y=window.get_meta("mesh_offset",window.position.y-3.85)
   cabin.set_meta("mesh_offset",cabin_base_y)
   window.set_meta("mesh_offset",glass_base_y)
 var secs:=0.02 if DisplayServer.get_name()=="headless" else (1.25 if game.state.map_id==FUTURE else 1.05)
 var previous_height:float=game.level.floor_height
 var next_height:float=marker.position.y
 var tween=game.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 tween.tween_method(func(weight:float):
  game.player.teleport_to(from.lerp(Vector2(x,y),weight))
  if cabin and window:
   var at:=lerpf(previous_height,next_height,weight)
   cabin.position.y=cabin_base_y+at
   window.position.y=glass_base_y+at,0.0,1.0,secs)
 await tween.finished
 game.place_player(x,floor_at(game.state.map_id,marker))
 game.player.set_physics_process(true)
 game.mode=game.Mode.EXPLORE
 game.player.controllable=true
 game.save_pending=true

func finish_journey() -> void:
 set_fact("game.ended")
 game.finish_dialogue()
 game.state.save()
 game.mode=game.Mode.TRANSITION
 game.player.controllable=false
 game.player.set_physics_process(false)
 game.player.artwork.flip_h=false
 game.player.artwork.play(&"walk")
 var at:Vector2=game.player.position
 var tween=game.create_tween()
 var seconds:=0.08 if DisplayServer.get_name()=="headless" else 6.8
 tween.tween_method(func(p:Vector2):game.player.teleport_to(p),at,Vector2(4500,at.y),seconds)
 await tween.finished
 await game.hud.cover_with_ink()
 if game.get_parent().has_method("show_credits"):
  game.get_parent().show_credits()
