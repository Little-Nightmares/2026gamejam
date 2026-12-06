extends RefCounted

const Landmark=preload("res://scripts/ancient/landmark.gd")
const Cosart=preload("res://scripts/world/cosart_kit.gd")
const FutureData=preload("res://scripts/ancient/future_puzzle_data.gd")
const PuzzleData=preload("res://scripts/ancient/modern_puzzle_data.gd")
const Act=preload("res://scripts/ancient/activities.gd")
const EraEchoes=preload("res://scripts/ancient/three_era_echoes.gd")
const MODERN="modern"
const FUTURE="future"
const FERRY="ferry_deck"
const HEIGHTS=[0.0,3.85,7.35]
const EVENTS={
 "modern.watergate":["古水门 · 看文保牌",""],
 "modern.echo_probe":["拱洞 · 调频勘察","modern.watergate"],
 "modern.archive_box":["周阿婆 · 旧物箱","modern.watergate"],
 "modern.archive_desk":["古水门 · 档案拼图","modern.watergate"],
 "modern.pier":["阿诚 · 停运告示","modern.watergate"],
 "modern.market":["周阿婆 · 老市集","modern.watergate"],
 "modern.foodhall":["周阿婆 · 新食集","modern.watergate"],
 "modern.community":["林岚 · 志愿者船票","modern.pier"],
 "modern.crisis":["旧渡码头 · 候船名单","modern.started"],
 "modern.motion":["候船的同学","modern.crisis"],
 "modern.photos":["想给末班船拍照的夫妻","modern.crisis"],
 "modern.patient":["拿挂号单的老大爷","modern.crisis"],
 "modern.neighbors":["舍不得老埠头的街坊","modern.crisis"],
 "modern.movers":["怕没人搬木箱的老邻居","modern.crisis"],
 "modern.ginger":["社区小屋 · 姜茶与候车座","modern.crisis"],
 "modern.panorama":["二楼观景台 · 离港全景","modern.crisis"],
 "modern.cart":["周师傅 · 手推车与货船","modern.crisis"],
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
 "future.template":["调试台 · 配电拓扑","future.alarm"],
 "future.box":["物料箱 · 听水静角","future.archive_seen"],
 "future.speaker":["音箱 · 听水静角","future.archive_seen"],
 "future.chair":["郑伯座椅 · 听水静角","future.archive_seen"],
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
 ["modern.watergate",3580],["modern.echo_probe",3450],["modern.archive_desk",3710],["modern.archive_box",1115],["modern.pier",340],["modern.market",1020],
 ["modern.foodhall",1280],["modern.community",2100],["modern.crisis",401],
 ["modern.motion",490],["modern.photos",640],["modern.patient",220],
 ["modern.neighbors",755],["modern.movers",860],["modern.ginger",2190],["modern.panorama",3380,2],["modern.cart",960],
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
 ["future.console",3040,2],["future.cabinet",2870],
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
   Cosart.card(level.get_node("Scenery"),"ArchiveKeepsakeBox","prop_03_speaker_crates","material_crates",Vector3(27.9,0,-0.65),Color("bbb1a0"),0.64,1.0,false)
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
  return facts.get(id,false) or (game.state.results.has("activity.saw") and (facts.get("modern.fold",false) or facts.get("modern.record",false)))
 if id in ["modern.watergate","modern.echo_probe","modern.archive_desk"]:return true
 if id=="modern.archive_box":return "album" not in PuzzleData.recorded(game.state,"archive_evidence")
 if id.begins_with("modern.shore") and game.state.choices.get("modern.ferry","")!="shore":return false
 if id=="modern.board":return not game.state.choices.has("modern.ferry") and (facts.get("modern.ticket",false) or game.state.results.has("activity.ticket"))
 if id.get_slice(".",1) in ["motion","photos","patient","neighbors","movers"] and id.begins_with("modern."):
  return id.get_slice(".",1) not in PuzzleData.recorded(game.state,"crisis_requests")
 if id in ["modern.ginger","modern.panorama","modern.cart"]:
  return id.get_slice(".",1) not in PuzzleData.recorded(game.state,"crisis_options")
 if id in ["modern.push","modern.lamp1","modern.lamp2","modern.lamp3"]:
  return not facts.get(id,false)
 if id.begins_with("future.dim") or id in ["future.template","future.cabinet","future.box","future.speaker","future.chair"]:return true
 if id=="future.main_switch":return not facts.get("future.power_on",false) and FutureData.exact_isolation(FutureData.power(game.state).isolated)
 if id.begins_with("future.breaker"):return true
 return not facts.get(RESULT_FACT.get(id,id),false)

var crisis_intro:=""

func sync_crisis_music() -> void:
 var facts:Dictionary=game.state.facts
 var map_id:String=game.state.map_id
 var flags:Array={MODERN:["modern.crisis","modern.crisis_resolved"],FUTURE:["future.alarm","future.power_on"]}.get(map_id,[])
 if flags.is_empty():
  game.sound.set_journey_suspense(false)
  return
 var resolved:bool=facts.get(flags[1],false)
 var entered:bool=facts.get(flags[0],false) or crisis_intro==flags[0]
 game.sound.set_journey_suspense(entered and not resolved,resolved)

func goal_marker() -> String:
 var facts:Dictionary=game.state.facts
 match game.state.map_id:
  MODERN:
   if facts.get("modern.dawn",false):return "modern.cross"
   if facts.get("modern.dinner",false):return "modern.dawn"
   if facts.get("modern.branch_done",false):return "modern.dinner"
   if game.state.choices.get("modern.ferry","")=="shore":
    return "modern.shore_kitchen" if facts.get("modern.shore_lamps",false) else "modern.shore_lamps"
   if facts.get("modern.crisis_resolved",false):
    return "modern.board" if facts.get("modern.ticket",false) or game.state.results.has("activity.ticket") else "activity.ticket"
   if facts.get("modern.crisis",false):
    if facts.get("modern.manifest_seen",false):
     var owned:Array=PuzzleData.recorded(game.state,"crisis_options")
     for pair in [["panorama","modern.panorama"],["table","modern.push"],["ginger","modern.ginger"],["cart","modern.cart"]]:
      if pair[0] not in owned:return pair[1]
    return "modern.crisis"
   if facts.get("modern.started",false):
    if not game.state.results.has("activity.saw"):return "activity.saw"
    if facts.get("modern.fold",false) or facts.get("modern.record",false):return "modern.crisis"
    return "activity.record" if game.state.floor_id==2 else "activity.fold"
   if facts.get("modern.pier",false):return "modern.community"
   if facts.get("modern.watergate",false):return "modern.pier"
   return "modern.watergate"
  FERRY:
   if facts.get("ferry.stern",false):return "ferry.arrive"
   if facts.get("ferry.bench",false):return "ferry.stern"
   return "ferry.bench" if facts.get("ferry.helm",false) else "ferry.helm"
  FUTURE:
   if facts.get("future.lantern_lit",false):return "ending.gaze"
   if facts.get("future.power_on",false):return "future.farewell"
   if facts.get("future.alarm",false):
    var power:=FutureData.power(game.state)
    if FutureData.exact_isolation(power.isolated):return "future.main_switch"
    if game.state.floor_id!=1 and not facts.get("future.template_seen",false):return "future.template"
    for branch in range(1,6):
     if not power.measured.any(func(number):return int(number)==branch):
      return "future.breaker%d"%branch
    for fault in [4,5]:
     if not power.isolated.any(func(number):return int(number)==fault):
      return "future.breaker%d"%fault
    for healthy in [1,2,3]:
     if power.isolated.any(func(number):return int(number)==healthy):
      return "future.breaker%d"%healthy
    return "future.template"
   if facts.get("future.archive_seen",false):return "future.alarm"
   if facts.get("future.console",false):return "future.cabinet"
   if facts.get("future.visited_street",false):return "future.console"
   if facts.get("future.restaurant",false):return "future.street"
   return "future.restaurant"
 return ""

func objective_location(target:Marker3D) -> Dictionary:
 if target==null:return {}
 var level_id:String=game.state.map_id
 var floor_id:=floor_at(level_id,target)
 var level_label: String=["一楼","二楼","三楼"][clampi(floor_id-1,0,2)]
 var delta:int=floor_id-game.state.floor_id
 return {"floor_delta":delta,"label":(level_label+" · " if delta!=0 else "")+target.label}

func objective_landmark() -> Marker3D:
 var id:=goal_marker()
 if id.is_empty():return null
 var target:Marker3D=game.level.marker(id)
 if target==null or floor_at(game.state.map_id,target)==game.state.floor_id:return target
 var best:Marker3D
 var best_cost:=INF
 for marker in game.level.get_node("Landmarks").get_children():
  if marker.action!="floor" or floor_at(game.state.map_id,marker)!=game.state.floor_id:continue
  var cost:=absf(marker.position.x-game.state.x/40.0)+absf(marker.position.x-target.position.x)
  if cost>=best_cost:continue
  best_cost=cost
  best=marker
 return best if best!=null else target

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
   if f.get("modern.crisis",false):return "将待登船降至 40 人以内：收集筹码并在候船牌配对"
   if f.get("modern.started",false):
    if not game.state.results.has("activity.saw"):return "到新食集旁帮周阿婆锯短旧竹架"
    return "回旧渡码头看候船名单" if f.get("modern.fold",false) or f.get("modern.record",false) else "找 1F 小舟折纸船，或上 2F 帮小陆录河声"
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
    return "回 1F 古水门旁驻足，回看三幕并结束旅程" if game.state.trace("future","dog_feeding")!=null else "去 1F 古水门旁驻足结束旅程（也可顺路去石阶喂胖狗）"
   if f.get("future.power_on",false):
    if not game.state.results.has("future.stickers"):return "给河岸灯架贴纸，或去栏杆边找周舟"
    return "去河岸栏杆边找周舟"
   if f.get("future.alarm",false):
    return "到河湾主闸平衡三段功率" if FutureData.exact_isolation(FutureData.power(game.state).isolated) else "在二楼看拓扑，到一楼实测并隔离故障"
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
   game.travel(FUTURE,"street_entry",set_fact.bind("modern.complete"),Callable(),EraEchoes.transition_text(game.state,2))
  "ferry.arrive":
   game.sound.cue("ferry_dock_bump")
   game.travel(MODERN,"return_from_ferry",set_fact.bind("modern.branch_done"))
  "modern.watergate":
   game.open_modern_puzzle("heritage")
  "modern.echo_probe":
   game.open_modern_puzzle("echo")
  "modern.archive_desk":
   game.open_modern_puzzle("archive")
  "modern.archive_box":
   if PuzzleData.collect(game,"archive_evidence","album"):
    var testimony:=PuzzleData.album_testimony(game.state)
    game.activity_reaction("周阿婆：照片背面夹着旧渡票。你看，岸上那三盏灯，年年都送最后一班船。" if testimony.is_empty() else testimony,marker.position)
    game.hud.notify("新线索入簿 · 老照片与旧渡票")
  "modern.crisis":
   if game.state.facts.get(id,false):
    PuzzleData.ensure_board(game)
    _restore_table_resource()
    game.open_modern_puzzle("manifest")
   else:
    crisis_intro=id
    game.speak(id,func():
     set_fact(id)
     crisis_intro=""
     PuzzleData.ensure_board(game)
     game.open_modern_puzzle("manifest"))
  "modern.motion","modern.photos","modern.patient","modern.neighbors","modern.movers":
   var subject:=id.get_slice(".",1)
   if PuzzleData.collect(game,"crisis_requests",subject):
    var speaker: String = {"motion":"同学","photos":"夫妻俩","patient":"老大爷","neighbors":"街坊","movers":"老邻居"}[subject]
    for item in PuzzleData.GUESTS:
     if item[0]==subject:game.activity_reaction(speaker+"："+item[2],marker.position)
    game.hud.notify("诉求入簿 · 按 J 打开分流板")
  "modern.ginger","modern.panorama","modern.cart":
   var option:=id.get_slice(".",1)
   if PuzzleData.collect(game,"crisis_options",option):
    var reply: String = {"ginger":"林岚：我把姜茶备好了。住这儿歇一会儿，明早大巴有座。","panorama":"从二楼望过去，连船尾划开的水纹也能收进一张照片。","cart":"周师傅：手推车给你留着。明早我搭把手，木箱随货船过江。"}[option]
    game.activity_reaction(reply,marker.position)
    game.hud.notify("筹码入簿 · 按 J 打开分流板")
  "modern.lamp1","modern.lamp2","modern.lamp3":
   PuzzleData.ensure_board(game)
   set_fact(id)
   _restore_table_resource()
   game.sound.cue("on",0.025)
   game.hud.light_pulse(0.035)
  "modern.push":
   activities.start("modern.push")
  "modern.board":
   var praise: Array=[]
   if game.state.trace("modern","crisis_comment","")=="every_group_cared_for":
    praise=["阿诚：名册上三十四位。看病的那位留着船上座位，岸上四组也都有人照应。","林岚：谢谢你一组组去问。今天咱们说出口的话，都有地方落。"]
   game.speak(id,func():choose("阿诚",["使用志愿者票，登船","把票让给候补居民，留在岸上"],[
    func():
     game.sound.cue("horn")
     game.sound.cue("ferry_dock_bump")
     game.travel(FERRY,"embark",func():game.state.choices["modern.ferry"]="boat"),
    func():
     game.state.choices["modern.ferry"]="shore"
     game.save_pending=true
     game.finish_dialogue()]),praise)
  "modern.dinner","modern.dawn":
   if id=="modern.dinner":game.playing_river_recording=true
   var extra: Array=[]
   if game.state.trace("modern","archive_solved",false):
    extra = ["周阿婆：沈安记的是哪儿起了水，刻字的人记的是谁还没回来。","林岚：咱们再留一盏，给晚一步到岸的人。"] if id=="modern.dinner" else ["小舟：我把沈安的名字补进照片背面了。以后有人问，外婆就知道从哪儿讲。","阿诚：记住人就行。船停了，这儿还有灯。"]
   game.speak(id,set_fact.bind(id),extra)
  "future.cabinet":
   set_fact("future.archive_seen")
   game.open_future_puzzle("cabinet")
  "future.box","future.speaker","future.chair":
   game.open_future_puzzle("quiet",["future.box","future.speaker","future.chair"].find(id))
  "future.dim1","future.dim2","future.dim3":
   game.open_future_puzzle("quiet",int(id.right(1))+2)
  "future.template":
   set_fact("future.template_seen")
   game.open_future_puzzle("topology")
  "future.breaker1","future.breaker2","future.breaker3","future.breaker4","future.breaker5":
   game.open_future_puzzle("meter",int(id.right(1)))
  "future.main_switch":
   game.open_future_puzzle("balance")
  "future.alarm":
   crisis_intro=id
   game.sound.cue("future_alarm")
   game.speak(id,func():
    set_fact(id)
    set_fact("future.template_seen")
    crisis_intro=""
    game.open_future_puzzle("topology"))
  "ending.gaze":
   game.sound.cue("gaze")
   game.gaze_active=true
   game.speak(id,func():game.open_future_puzzle("echoes"))
  _:
   if id=="modern.community":game.sound.cue("chair_move")
   game.speak(id,set_fact.bind(RESULT_FACT.get(id,id)))

func energize_bay(diagnosis:Dictionary) -> void:
 var extra: Array=[]
 if diagnosis.zero_mistake:
  extra=["周舟：你没让假警报带偏。两处故障隔离得很准，健康的三段一盏没少。"]
 game.speak("future.safety",func():
  game.state.set_trace("future","power_diagnosis",diagnosis)
  game.sound.cue("breaker_switch")
  set_fact("future.power_on")
  game.renderer.pulse_memory_echo(0.45,2.45)
  game.speak("future.lights",func():pass),extra)

func ending_choice() -> void:
 game.gaze_active=true
 choose("旅人",["再待一会儿","结束旅程"],[
  func():game.gaze_active=false;game.finish_dialogue(),
  func():finish_journey()])

func quiet() -> bool:
 var facts: Dictionary = game.state.facts
 return game.state.trace("future","quiet_corner_tuned",facts.get("future.box",false) and facts.get("future.speaker",false) and facts.get("future.chair",false))

func capacity() -> int:
 return int(PuzzleData.board(game.state).boarding)

func _restore_table_resource() -> void:
 if game.state.facts.get("modern.push",false) and PuzzleData.all_lamps(game.state.facts) and PuzzleData.collect(game,"crisis_options","table"):
  game.hud.notify("三盏灯已齐 · 岸边长桌筹码入簿")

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
 var next_height:float=marker.position.y
 game.player.set_physics_process(false)
 await game.hud.cover_with_ink()
 if game.state.map_id==FUTURE:
  var side:="West" if id.begins_with("future.west") else "East"
  var cabin=game.level.get_node_or_null("Scenery/"+side+"ElevCabin")
  var window=game.level.get_node_or_null("Scenery/"+side+"ElevCabinGlass")
  if cabin and window:
   var cabin_base_y:float=cabin.get_meta("mesh_offset",cabin.position.y-3.85)
   var glass_base_y:float=window.get_meta("mesh_offset",window.position.y-3.85)
   cabin.set_meta("mesh_offset",cabin_base_y)
   window.set_meta("mesh_offset",glass_base_y)
   cabin.position.y=cabin_base_y+next_height
   window.position.y=glass_base_y+next_height
 game.place_player(x,floor_at(game.state.map_id,marker))
 game.player.artwork.play(&"idle")
 await game.hud.reveal_from_ink()
 game.player.set_physics_process(true)
 game.mode=game.Mode.EXPLORE
 game.player.controllable=true
 game.save_pending=true

func finish_journey() -> void:
 set_fact("game.ended")
 game.finish_dialogue()
 var save_err:int=game.state.save()
 if save_err!=OK:game.hud.notify("终局进度保存失败，请检查存储空间。")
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
 else:
  game.mode=game.Mode.EXPLORE
  await game.hud.reveal_from_ink()
  game.player.set_physics_process(true)
  game.player.controllable=true
