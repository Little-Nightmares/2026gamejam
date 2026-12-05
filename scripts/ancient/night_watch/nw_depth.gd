extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const KEEP:=["lay_stake","lay_mine","lay_net","lay_raft"]
const WRECKS:=["T16","T25","T28","T35","T15","T24"]
const POWER_GRAFTS:={"lay_mine":["blast",14],"ricochet":["diagonal",6],"lane_shift":["push",1],"iron_hawser":["push",1],"line_spear":["stun",1],"powder_keg":["stun",1],"burn_row":["scorch",4]}

static func graft(card:Dictionary) -> Dictionary:
 if card.get("temporary",false) or card.id in ["chill","oil"]:return {}
 var f:Dictionary=card.effects
 var pair:Array=POWER_GRAFTS.get(card.id,[])
 if pair.is_empty():
  for key in ["stun","scorch","draw","gate","disperse","light","warm","base"]:
   if int(f.get(key,0))<=0:continue
   pair=[key,mini(int(f[key]),{"stun":1,"scorch":4,"draw":1,"gate":6,"disperse":6,"light":1,"warm":2,"base":5}[key])]
   break
 if pair.is_empty():return {}
 return {"kind":pair[0],"value":pair[1],"donor":card.name}

static func caption(mark:Dictionary) -> String:
 if mark.is_empty():return "没有可拓印词条"
 return {"blast":"九宫爆破 %d 真伤","diagonal":"斜线跳弹 %d","push":"向外海击退 %d 格","stun":"眩晕 %d","scorch":"灼烧 %d","draw":"抽 %d 张","gate":"护盾 +%d","disperse":"追加驱离 %d","light":"点亮 %d 灯","warm":"恢复 %d 城灯","base":"安渡 +%d"}[mark.kind]%mark.value

static func text(card:Dictionary) -> String:
 var lines:PackedStringArray=[]
 for mark in card.get("grafts",[]):lines.append(caption(mark))
 return " · ".join(lines)

static func apply_grafts(rules,state:Dictionary,card:Dictionary,at:Vector2i,target:Dictionary,strength:=1.0) -> void:
 for mark in card.get("grafts",[]):
  var value:=maxi(1,floori(float(mark.value)*strength))
  var foe:=target
  if not Grid.hostile(foe) or not state.intent.has(foe):
   foe=Grid.ship(state,at)
  if not Grid.hostile(foe):
   var fronts:=Sea.ordered(state.intent).filter(func(unit):return Grid.hostile(unit))
   if not fronts.is_empty():foe=fronts[0]
  var point:Vector2i=at if Sea.inside(at) else foe.get("sea_cell",Sea.NONE)
  match mark.kind:
   "draw":rules._draw(state,value)
   "gate":rules._gate(state,value)
   "light":rules._light(state,value)
   "warm":rules._lamp(state,value)
   "base":rules._progress(state,value)
   "disperse":
    if Grid.hostile(foe):Grid.hit(rules,state,foe,value,"secondary")
   "blast":blast(rules,state,point,value)
   "diagonal":
    if Sea.inside(point):
     var targets:={}
     for step in range(3):
      var tile:=point+Vector2i(step,-step if point.y>0 else step)
      if Sea.inside(tile):targets[tile]=maxi(1,value-step*2)
     Grid.hit_area(rules,state,targets)
   "push":
    if Grid.hostile(foe):rules._sea_push(state,foe,Vector2i.LEFT)
   "stun":
    if Grid.hostile(foe):foe.stun=maxi(value,int(foe.get("stun",0)))
   "scorch":
    if Grid.hostile(foe):foe.scorch=int(foe.get("scorch",0))+value

static func blast(rules,state:Dictionary,point:Vector2i,power:int) -> void:
 if not Sea.inside(point):return
 var area:=Sea.cells(point,"blast")
 state.sea_events.append({"kind":"blast","cell":point,"area":area,"visual":"mine"})
 for foe in state.intent.duplicate():
  if Grid.hostile(foe) and Sea.occupied(foe).any(func(tile):return tile in area):rules._sea_damage(state,foe,power)

static func occupy(state:Dictionary) -> void:
 for point in state.get("carry_wrecks",{}):
  state.terrain[point]={"kind":"reef","wreck":state.carry_wrecks[point]}
 for point in state.get("carry_devices",{}):
  if not state.terrain.get(point,{}).has("wreck"):
   state.terrain.erase(point)
   state.devices[point]=state.carry_devices[point].duplicate(true)
   state.devices[point].carried=true
 state.wreck_log={}

static func pack(state:Dictionary) -> void:
 state.carry_devices={}
 var sites:Array=state.devices.keys()
 sites.sort_custom(func(a,b):return a.x>b.x if a.x!=b.x else a.y<b.y)
 for point in sites:
  var item:Dictionary=state.devices[point]
  if item.id in KEEP and item.hp>0:state.carry_devices[point]=item.duplicate(true)
  if state.carry_devices.size()>=2:break
 state.carry_wrecks=state.get("wreck_log",{}).duplicate()
