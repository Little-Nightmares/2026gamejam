extends RefCounted

const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Builds=preload("res://scripts/ancient/night_watch/nw_builds.gd")
const DEVICES:={"powder_keg":["火药瓮",1,"deploy_powder_keg"],"guard_post":["哨卒",6,"deploy_guard_post"],"lay_stake":["拒马木桩",16,"deploy_stake"],"lay_mine":["浮水火雷",1,"deploy_mine"],
 "lay_raft":["巡海鱼灯筏",10,"deploy_raft"],"lay_net":["铁索拦网",1,"deploy_net"],"lay_straw":["草船借箭",18,"deploy_straw_boat"]}
const RETARGET:=["chain_link","ricochet","lane_shift","swap_wind","reroute_current","stake_wall","island_hop"]

static func hostile(foe:Dictionary) -> bool:
 return not foe.is_empty() and foe.force>0 and D.THREATS[foe.id][1]!="民"

static func ship(state:Dictionary,tile:Vector2i) -> Dictionary:
 var index:=Sea.at(state.intent,tile)
 return state.intent[index] if index>=0 else {}

static func submerged(state:Dictionary,foe:Dictionary) -> bool:
 return foe.id=="T36" and state.round%2==0 and foe.get("surfaced_round",-1)!=state.round

static func empty_water(state:Dictionary,tile:Vector2i) -> bool:
 return Sea.inside(tile) and Sea.at(state.intent,tile)<0 and not state.devices.has(tile) and not state.terrain.has(tile) and not state.fire.has(tile)

static func placement_error(state:Dictionary,card:Dictionary,tile:Vector2i,other:Vector2i) -> String:
 var kind:String=card.effects.grid
 if kind=="global":
  if card.id=="mine_link" and not state.devices.values().any(func(d):return d.get("id","")=="lay_mine"):
   return "场上没有浮水火雷。"
  return ""
 if not Sea.inside(tile):return "请选择海面格。"
 if kind.begins_with("tactic_"):
  var tactics=load("res://scripts/ancient/night_watch/nw_tactics.gd")
  return tactics.validate(state,card.id,tile,other)
 var first:=ship(state,tile)
 match kind:
  "adjacent":
   if not empty_water(state,tile) or not empty_water(state,other) or tile.y!=other.y or absi(tile.x-other.x)!=1:return "选择同航道相邻的两个空格。"
  "device_move":
   if not state.devices.has(tile) or not empty_water(state,other):return "先选装置，再选完全空白海格。"
  "deploy","empty":
   if not empty_water(state,tile):return "此处需要一格空白海面。"
   if kind=="empty" and (state.terrain.has(tile) or state.fire.has(tile)):return "请选择没有暗流或火海的海格。"
  "unit","push","shift","pierce","lane_unit":
   if not hostile(first):return "请选择一艘敌舰。"
   if kind=="shift" and Sea.inside(other) and (other.x!=tile.x or absi(other.y-tile.y)!=1):return "请选择相邻的上方或下方航道。"
  "diagonal":
   if Sea.inside(other) and (absi(other.x-tile.x)!=1 or absi(other.y-tile.y)!=1):return "请选择相邻的斜角海格。"
  "current":
   if state.terrain.get(tile,{}).get("kind","")!="current":return "请选择暗流格。"
   if not Sea.inside(other) or not (other-tile).length_squared()==1:return "再选相邻的一格标定流向。"
  "swap":
   var second:=ship(state,other)
   if first.is_empty() or second.is_empty() or first==second:return "依次选择两艘不同的船。"
   if not Sea.fits(state.intent,first,second.sea_cell,second) or not Sea.fits(state.intent,second,first.sea_cell,first):return "交换后船身会重叠或越界。"
   for point in Sea.occupied(first,second.sea_cell):
    if point in Sea.occupied(second,first.sea_cell):return "交换后船身会重叠。"
 return ""

static func deploy(state:Dictionary,id:String,tile:Vector2i) -> void:
 var cap:int=DEVICES[id][1]+(6 if id=="lay_stake" and "R61" in state.relics else 0)
 if "X07" in state.relics:
  cap+=4
  for unit in Sea.ordered(state.intent):
   if hostile(unit):
    unit.armor=int(unit.get("armor",0))+2
    break
 state.devices[tile]={"id":id,"hp":cap,"max_hp":cap}
 state.sea_events.append({"kind":"deploy","cell":tile})

static func setup(rules,state:Dictionary) -> void:
 if "R58" in state.relics:
  var options:=Sea.cells(Vector2i(0,0),"all").filter(func(tile):return tile.x>0 and tile.x<Sea.GATE_COL and not state.terrain.has(tile))
  for i in range(2):state.terrain[options.pop_at(rules._rand(state,options.size()))]={"kind":"reef"}
 if "R55" in state.relics:
  var options:=Sea.cells(Vector2i(0,0),"all").filter(func(tile):return tile.x>0 and empty_water(state,tile))
  for i in range(2):deploy(state,"lay_mine",options.pop_at(rules._rand(state,options.size())))

static func hit(rules,state:Dictionary,foe:Dictionary,damage:int,kind:="single") -> bool:
 if foe.is_empty() or not state.intent.has(foe):return false
 return rules._disperse(state,state.intent.find(foe),damage,true,false,false,kind)

static func hit_area(rules,state:Dictionary,damage_by_tile:Dictionary,kind:="area") -> int:
 var sunk:=0
 for foe in state.intent.duplicate():
  var damage:=0
  for tile in Sea.occupied(foe):damage=maxi(damage,int(damage_by_tile.get(tile,0)))
  if damage<=0 or not state.intent.has(foe):continue
  if foe.id=="T40":rules._sea_damage(state,foe,damage)
  else:sunk+=int(hit(rules,state,foe,damage,kind))
 return sunk

static func mine(rules,state:Dictionary,tile:Vector2i,extended:=false) -> void:
 if state.devices.get(tile,{}).get("id")!="lay_mine":return
 var strength:int=state.devices[tile].get("damage",14)
 state.devices.erase(tile)
 rules.device_destroyed(state,tile)
 var area:=Sea.cells(tile,"blast")
 if extended:area=Sea.cells(tile,"all").filter(func(point):return absi(point.x-tile.x)<=2 and absi(point.y-tile.y)<=2)
 state.sea_events.append({"kind":"blast","cell":tile,"area":area,"visual":"mine"})
 for foe in state.intent.duplicate():
  if not state.intent.has(foe) or not Sea.occupied(foe).any(func(point):return point in area):continue
  if hostile(foe):
   foe.scorch=int(foe.get("scorch",0))+4
   foe.surfaced_round=state.round
   rules._sea_damage(state,foe,strength)
  elif foe.id=="T40":rules._sea_damage(state,foe,strength)
 for neighbor in area:
  if state.devices.get(neighbor,{}).get("id")=="lay_mine":mine(rules,state,neighbor,extended)

static func fire_arrival(state:Dictionary,foe:Dictionary) -> void:
 if not hostile(foe) or not Sea.occupied(foe).any(func(tile):return state.fire.has(tile)):return
 if "fire" in state.get("pacts",[]):
  if foe.get("pact_fire_round",-1)==state.round:return
  foe.pact_fire_round=state.round
 var intensity:=4
 for tile in Sea.occupied(foe):intensity=maxi(intensity,int(state.get("fire_strength",{}).get(tile,4)))
 var burn:=intensity*(2 if "R60" in state.relics else 1)*(2 if foe.id=="T35" else 1)
 foe.scorch=int(foe.get("scorch",0))+burn

static func arrivals(rules,state:Dictionary,foe:Dictionary,entered:Array) -> void:
 var triggered_fire:=false
 for tile in entered:
  if not state.intent.has(foe):return
  if state.fire.has(tile):triggered_fire=true
  if not hostile(foe):continue
  match state.devices.get(tile,{}).get("id",""):
   "powder_keg":
    state.devices.erase(tile)
    rules.device_destroyed(state,tile)
    foe.stun=maxi(int(foe.get("stun",0)),1)
    rules._sea_damage(state,foe,16)
    state.sea_events.append({"kind":"blast","cell":tile,"area":[tile],"visual":"keg"})
   "lay_mine":mine(rules,state,tile)
   "lay_net":
    state.devices.erase(tile)
    rules.device_destroyed(state,tile)
    foe.delay=maxi(int(foe.get("delay",0)),1+int(state.get("grid_end_move",false))+int("R64" in state.relics))
    foe.vulnerable=int(foe.get("vulnerable",0))+2
    foe.lantern_round=state.round
    state.sea_events.append({"kind":"net","cell":tile})
 if triggered_fire and state.intent.has(foe):fire_arrival(state,foe)

static func stake(rules,state:Dictionary,foe:Dictionary,goal:Vector2i) -> bool:
 if not hostile(foe):return false
 for tile in Sea.occupied(foe,goal):
  var device:Dictionary=state.devices.get(tile,{})
  if device.get("id")!="lay_stake":continue
  if foe.id=="T35":
   state.devices.erase(tile)
   rules.device_destroyed(state,tile)
   continue
  device.hp-=int(device.get("wear",8))+2*int("X02" in state.relics)
  if device.hp<=0:
   state.devices.erase(tile)
   rules.device_destroyed(state,tile)
  else:rules.device_blocked(state,tile)
  rules.Tactics.collision(rules,state,foe)
  rules._sea_damage(state,foe,int(device.get("reflect",6)))
  state.sea_events.append({"kind":"reef","cell":tile,"from":foe.sea_cell,"visual":"stake"})
  return true
 return false

static func round_devices(rules,state:Dictionary) -> void:
 for tile in state.devices.keys():
  var object:Dictionary=state.devices.get(tile,{})
  if object.get("id") not in ["lay_raft","guard_post"]:continue
  for foe in Sea.ordered(state.intent):
   if not hostile(foe) or foe.get("sea_cell",Sea.NONE).y!=tile.y:continue
   state.sea_events.append({"kind":"grid_shot","cell":foe.sea_cell,"from":tile,"visual":"raft"})
   hit(rules,state,foe,(3 if object.id=="guard_post" else 6)+(3 if "R62" in state.relics else 0),"support")
   break
 for tile in state.fire.keys():
  state.fire[tile]-=1
  if state.fire[tile]<=0:state.fire.erase(tile)
 for tile in state.fog.keys():
  if state.fog[tile]<=int(state.round):state.fog.erase(tile)

static func intercept(rules,state:Dictionary,card:Dictionary,action:Dictionary) -> bool:
 if action.force+action.snuff<=0:return false
 var remote:bool=action.action in ["cannon","ignite","inferno","stone_projectile","pierce"] or card.id in ["T08","T16","T24","T25","T30","T34"]
 if not remote:return false
 for tile in state.devices:
  var object:Dictionary=state.devices[tile]
  if object.id!="lay_straw":continue
  object.hp-=int(action.force)+int(action.snuff)
  if object.hp<=0:
   state.devices.erase(tile)
   rules.device_destroyed(state,tile)
  var start:int=state.hand.size()
  rules._draw(state,1,true)
  for index in range(start,state.hand.size()):state.hand[index].grid_keep=true
  var arrow:=D.card("ember")
  arrow.grid_keep=true
  state.hand.append(arrow)
  if "R56" in state.relics:
   Builds.energy(state,1)
   state.straw_ap=int(state.get("straw_ap",0))+1
  state.sea_events.append({"kind":"grid_shot","cell":tile,"from":card.get("sea_cell",tile),"visual":"straw"})
  return true
 return false

static func cast(rules,state:Dictionary,card:Dictionary,tile:Vector2i,other:Vector2i,scale:float) -> void:
 var id:String=card.id
 if str(card.effects.grid).begins_with("tactic_"):
  rules.Tactics.cast(rules,state,id,tile,other,scale)
  return
 var area:=Sea.aim_cells(tile,card.effects.grid,other)
 var target:=ship(state,tile)
 if DEVICES.has(id):
  if empty_water(state,tile):
   deploy(state,id,tile)
   if card.upgraded:
    var cap:int={"lay_stake":24,"lay_raft":14,"lay_straw":24}.get(id,0)
    cap=cap+4*int("X07" in state.relics) if cap>0 else state.devices[tile].max_hp
    state.devices[tile].hp=cap;state.devices[tile].max_hp=cap
    if id=="lay_mine":state.devices[tile].damage=18
  return
 match id:
  "mine_link":
   if card.upgraded:
    for point in state.devices.keys():
     if state.devices[point].get("id","")=="lay_mine":state.devices[point].damage=18
   for point in state.devices.keys():
    if state.devices.has(point):mine(rules,state,point,true)
  "repair_grid":
   for device in state.devices.values():device.hp=device.max_hp
   rules._gate(state,roundi((9 if card.upgraded else 6)*scale))
  "push_deploy":
   shift_devices(rules,state)
  "ricochet","column_barrage":
   var strengths:Dictionary={}
   for i in range(area.size()):strengths[area[i]]=roundi(scale*((13 if card.upgraded else 10) if id=="column_barrage" else 12-i*4))
   state.sea_events.append({"kind":"cross","cell":tile,"area":area})
   hit_area(rules,state,strengths)
  "fork_net":
   for point in area:
    var foe:=ship(state,point)
    if not hostile(foe):continue
    foe.weak=maxi(int(foe.get("weak",0)),1)
    rules._sea_push(state,foe,Sea.RIGHT)
  "sniper","shotgun","cannon_chain":
   var amount:float=(12.0 if card.upgraded else 9.0) if id=="cannon_chain" else ((13.0 if card.upgraded else 10.0)*(2 if tile.x<=1 else 1) if id=="sniper" else [8.0,10.0,14.0,17.0,20.0][tile.x]+(4.0 if card.upgraded else 0.0))
   if id=="cannon_chain":
    for jump in range(3):
     var point:=tile+Sea.RIGHT*jump
     var enemy:=ship(state,point)
     if not hostile(enemy) or not hit(rules,state,enemy,roundi(amount*scale),"single" if jump==0 else "secondary"):break
   else:hit(rules,state,target,roundi(amount*scale))
  "pierce_line":
   var behind:=ship(state,tile+Sea.RIGHT)
   hit(rules,state,target,roundi((9 if card.upgraded else 6)*scale))
   if behind!=target and hostile(behind) and not submerged(state,behind):rules._sea_damage(state,behind,roundi(12*scale))
  "burn_row":
   for point in area:state.fire[point]=2+int("R60" in state.relics)
   for foe in state.intent:
    if Sea.occupied(foe).any(func(point):return point in area):fire_arrival(state,foe)
   state.sea_events.append({"kind":"ignite","cell":tile,"area":area})
  "lane_shift":
   if area.size()>1 and hostile(target):rules._sea_push(state,target,area[1]-tile)
  "vortex_pull":
   pull(rules,state,tile)
  "swap_wind":
   swap(rules,state,target,ship(state,other))
  "surge_push":
   var extra:=0
   for i in range(2):
    if not state.intent.has(target):break
    if rules._sea_push(state,target,-Sea.RIGHT,false,extra)=="collision":extra+=4
  "raise_reef":
   if empty_water(state,tile):state.terrain[tile]={"kind":"reef"}
  "reroute_current":
   if state.terrain.get(tile,{}).get("kind")=="current" and Sea.inside(other):state.terrain[tile].dir=other-tile
  "lure_fleet":
   for foe in Sea.ordered(state.intent):
    if hostile(foe) and state.intent.has(foe) and rules._sea_push(state,foe,Sea.RIGHT,true)=="moved":
     Builds.energy(state,1)
     rules._draw(state,1,true)
  "lone_charge":
   var later:Array=state.intent.filter(func(foe):return hostile(foe) and foe.sea_cell.y==tile.y and Sea.front(foe)<tile.x)
   for rival in Sea.ordered(later):
    if not state.intent.has(target) or not state.intent.has(rival):continue
    state.sea_events.append({"kind":"collision","cell":rival.sea_cell,"from":target.sea_cell})
    var impact:=14 if "R59" in state.relics else 8
    rules._sea_damage(state,rival,impact)
    rules._sea_damage(state,target,impact)
   if not later.is_empty():
    var end_column:int=later[-1].sea_cell.x
    while state.intent.has(target) and target.sea_cell.x>end_column:
     var destination:Vector2i=target.sea_cell-Sea.RIGHT
     if not Sea.fits(state.intent,target,destination):break
     if rules._sea_push(state,target,-Sea.RIGHT)!="moved":break

static func pull(rules,state:Dictionary,tile:Vector2i) -> void:
 var area:=Sea.cells(tile,"blast")
 area.erase(tile)
 for foe in Sea.ordered(state.intent):
  if not state.intent.has(foe) or not hostile(foe) or tile in Sea.occupied(foe):continue
  for point in Sea.occupied(foe):
   if not point in area:continue
   rules._sea_push(state,foe,Sea.direction(point,tile))
   break

static func swap(rules,state:Dictionary,a:Dictionary,b:Dictionary) -> void:
 if a.is_empty() or b.is_empty() or a==b:return
 var left:Vector2i=a.sea_cell
 var right:Vector2i=b.sea_cell
 if not Sea.fits(state.intent,a,right,b) or not Sea.fits(state.intent,b,left,a):return
 a.sea_cell=right
 b.sea_cell=left
 state.sea_events.append({"kind":"push","from":left,"cell":right,"serial":a.serial})
 state.sea_events.append({"kind":"push","from":right,"cell":left,"serial":b.serial})
 rules._sea_arrival(state,a,Sea.occupied(a))
 if state.intent.has(b):rules._sea_arrival(state,b,Sea.occupied(b))

static func shift_devices(rules,state:Dictionary) -> void:
 var positions:Array=state.devices.keys()
 positions.sort_custom(func(a,b):return a.x<b.x)
 for tile in positions:
  if not state.devices.has(tile):continue
  var goal:Vector2i=tile-Sea.RIGHT
  if not Sea.inside(goal) or state.devices.has(goal):continue
  var object:Dictionary=state.devices[tile]
  var target:=ship(state,goal)
  if hostile(target):
   state.sea_events.append({"kind":"collision","from":tile,"cell":goal})
   rules._sea_damage(state,target,14 if "R59" in state.relics else 8)
   if state.intent.has(target) and object.id=="lay_stake":continue
  state.devices.erase(tile)
  state.devices[goal]=object
  state.sea_events.append({"kind":"deploy","cell":goal})
  if state.intent.has(target):arrivals(rules,state,target,[goal])

static func resupply(rules,state:Dictionary,card:Dictionary) -> void:
 for offset in [Vector2i.UP,Vector2i.DOWN]:
  var tile:Vector2i=card.sea_cell+offset
  if empty_water(state,tile):
   rules._new_threat(state,"T38",tile)
   return
