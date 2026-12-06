extends RefCounted

const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const LABELS={"surge":"急潮","calm":"平水","thunder":"天雷","ebb":"退潮"}
const INSCRIPTIONS={
 "collision_draw":["碰撞抽牌","本牌引发位移碰撞时抽 1 张牌并回 1 更漏"],
 "lit_double":["亮灯双响","选定亮灯航道的目标时，本牌额外触发一次"],
 "bet_crit":["押灯暴击","本回合加注后，本牌效果 ×1.8"],
 "splash_kill":["连环溅射","击沉时将溢出伤害溅向上下相邻航道"],
 "tide_read":["引潮","出牌时翻看下一格潮信"],
}
const TRANSFERS=["gate","warm","base","disperse","draw","light","morale","delay","scorch","fortify"]

static func fill_chamber(r,state:Dictionary) -> void:
 state.chamber=["surge","surge","calm","calm","thunder","ebb"]
 var cycle:=int(state.get("chamber_cycle",0))+1
 state.chamber_cycle=cycle
 r._scramble({"seed":int(state.seed)+cycle*31337},state.chamber)
 state.chamber_seen=0

static func reveal(r,state:Dictionary,count:int) -> void:
 if state.get("chamber",[]).is_empty():fill_chamber(r,state)
 state.chamber_seen=mini(state.chamber.size(),maxi(count,int(state.chamber_seen)))

static func pop(r,state:Dictionary,multiplier:=1,end_of_turn:=false) -> String:
 if state.get("chamber",[]).is_empty():fill_chamber(r,state)
 var tide:String=state.chamber.pop_front()
 state.chamber_seen=maxi(0,int(state.chamber_seen)-1)
 state.effects_log.append({"kind":"pattern","label":"潮信 · "+str(LABELS[tide])+("（下回合 +%d 抽）"%multiplier if tide=="calm" and end_of_turn else "")})
 var fleet:=Sea.ordered(state.intent).filter(func(foe):return Grid.hostile(foe))
 match tide:
  "surge":
   state.tide=mini(5,int(state.tide)+1)
   for foe in fleet:r._sea_push(state,foe,Sea.RIGHT,true)
  "calm":
   if end_of_turn:state.next_turn_draw=int(state.get("next_turn_draw",0))+multiplier
   else:r._draw(state,multiplier)
   r._progress(state,4*multiplier)
  "thunder":
   if not fleet.is_empty():
    var target:Dictionary=fleet[0]
    target.stun=maxi(1,int(target.get("stun",0)))
    state.sea_events.append({"kind":"lightning_cell","cell":target.sea_cell})
    r._sea_damage(state,target,8*multiplier)
  "ebb":
   fleet.reverse()
   for foe in fleet:
    for step in multiplier:
     if r._sea_push(state,foe,-Sea.RIGHT,false)!="moved":break
 if state.chamber.is_empty():fill_chamber(r,state)
 return tide

static func bet(r,state:Dictionary,choice:int) -> bool:
 if choice not in [0,1,2] or state.lamp<=2 or state.get("bet_used",false):return false
 state.bet_used=true
 r._lamp(state,-2)
 if choice==0:
  state.ap=mini(r.ap_cap(state),int(state.ap)+1)
  r._draw(state,1)
  state.bet_power=true
 else:
  if state.get("chamber",[]).is_empty():fill_chamber(r,state)
  var correct:bool=(state.chamber[0]=="surge")== (choice==2)
  if correct:
   state.lamp=minf(float(state.max_lamp),float(state.lamp)+3)
   state.ap=mini(r.ap_cap(state),int(state.ap)+2)
  pop(r,state,2 if correct else 1)
  if not correct:r._draw(state,1)
  state.effects_log.append({"kind":"pattern","label":"押中潮信" if correct else "押错 · 补抽一张"})
 return true

static func ship_with_serial(state:Dictionary,serial:int) -> Dictionary:
 for foe in state.intent:
  if int(foe.get("serial",-2))==serial:return foe
 return {}

static func partner(state:Dictionary,foe:Dictionary) -> Dictionary:
 var link:int=foe.get("chained_group",-1)
 if link<0 or int(foe.get("chain_until",0))<int(state.round):return {}
 return ship_with_serial(state,link)

static func return_hook(state:Dictionary,foe:Dictionary) -> void:
 if not foe.has("hooked_card"):return
 var card:Dictionary=foe.hooked_card
 card.chain_free=true
 state.hand.append(card)
 foe.erase("hooked_card")
 state.effects_log.append({"kind":"pattern","label":"夺牌艇 · 归还 "+str(card.name)+" · 0 费"})

static func hook(r,state:Dictionary,foe:Dictionary) -> void:
 if state.hand.is_empty() or foe.get("hook_cast",false):return
 foe.hook_cast=true
 var choice:=0
 for i in range(1,state.hand.size()):
  if r.card_cost(state,state.hand[i])>r.card_cost(state,state.hand[choice]):choice=i
 foe.hooked_card=state.hand.pop_at(choice)
 state.effects_log.append({"kind":"pattern","label":"飞钩夺牌 · "+str(foe.hooked_card.name)})

static func blast(r,state:Dictionary,origin:Vector2i,amount:int,skip:Dictionary={}) -> void:
 var area:=Sea.cells(origin,"blast")
 state.sea_events.append({"kind":"blast","cell":origin,"area":area})
 for point in area:state.fire[point]=maxi(int(state.fire.get(point,0)),2)
 for other in state.intent.duplicate():
  if other!=skip and Sea.occupied(other).any(func(point):return point in area):
   r._sea_damage(state,other,amount)

static func detonate(r,state:Dictionary,foe:Dictionary) -> void:
 if foe.id!="T41" or foe.get("detonated",false):return
 foe.detonated=true
 blast(r,state,foe.sea_cell,16,foe)

static func collision(r,state:Dictionary,foe:Dictionary) -> void:
 if not Grid.hostile(foe):return
 foe.stun=maxi(1,int(foe.get("stun",0)))
 foe.collision_open=true
 return_hook(state,foe)
 detonate(r,state,foe)
 state.effects_log.append({"kind":"pattern","label":"碰撞打断！"})

static func redirect(r,state:Dictionary,foe:Dictionary,action:Dictionary) -> bool:
 if int(foe.get("redirect_round",-1))!=int(state.round) or int(action.force)+int(action.snuff)<=0:return false
 var target:=ship_with_serial(state,int(foe.get("redirect_target",-1)))
 if not Grid.hostile(target) or not Sea.adjacent(foe,target):target=foe
 r._sea_damage(state,target,int(action.force)+int(action.snuff) if target!=foe else 8)
 state.effects_log.append({"kind":"pattern","label":"借刀偏舵 · 炮口转向"})
 return true

static func edge(state:Dictionary,tile:Vector2i) -> Vector2i:
 for offset in [Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT]:
  var point:Vector2i=tile+offset
  if Sea.inside(point) and (state.terrain.get(point,{}).get("kind","")=="reef" or state.fire.has(point)):return point
 return Sea.NONE

static func validate(state:Dictionary,id:String,tile:Vector2i,other:Vector2i) -> String:
 if not Sea.inside(tile):return "请选择海格。"
 var foe:=Grid.ship(state,tile)
 match id:
  "chain_link":
   var peer:=Grid.ship(state,other)
   if not Grid.hostile(foe) or not Grid.hostile(peer) or foe==peer or not (Sea.adjacent(foe,peer) or tile.x==other.x):return "选择两艘相邻或同列敌舰。"
  "deflect_bow":
   if not Grid.hostile(foe):return "请选择敌舰。"
  "lure_dark":
   var lamps:=Pattern.lane_lights(state.grid,4 if "R26" in state.relics else 3,tile.y)
   if lamps==0:return "该航道至少要有一盏鱼灯可熄。"
   var lead:=Sea.ordered(state.intent).filter(func(ship):return Grid.hostile(ship) and ship.sea_cell.y==tile.y)
   if lead.is_empty() or edge(state,lead[0].sea_cell)==Sea.NONE:return "最前敌舰附近需要暗礁或火海。"
  "ignite_barrel":
   if not state.fire.has(tile) and foe.get("id","") not in ["T30","T41"]:return "选择火海或火药船。"
 return ""

static func cast(r,state:Dictionary,id:String,tile:Vector2i,other:Vector2i,power:float) -> void:
 var foe:=Grid.ship(state,tile)
 match id:
  "chain_link":
   var peer:=Grid.ship(state,other)
   for unit in [foe,peer]:
    var old:=partner(state,unit)
    if not old.is_empty():old.erase("chained_group")
   foe.chained_group=peer.serial
   peer.chained_group=foe.serial
   foe.chain_until=int(state.round)+1
   peer.chain_until=foe.chain_until
  "deflect_bow":
   for step in [Vector2i.UP,Vector2i.DOWN,Sea.RIGHT]:
    var peer:=Grid.ship(state,tile+step)
    if Grid.hostile(peer) and peer!=foe:
     foe.redirect_target=peer.serial
     foe.redirect_round=state.round
     return
   r._sea_damage(state,foe,8)
  "sluice_flush":
   var ordered:=Sea.ordered(state.intent)
   ordered.reverse()
   for unit in ordered:
    if unit.sea_cell.y!=tile.y:continue
    for step in 2:
     if r._sea_push(state,unit,-Sea.RIGHT)!="moved":break
   shift_water(state,-2,tile.y,true)
  "lure_dark":
   for slot in Pattern.slots(r.columns(state)):
    if Pattern.lane(slot)!=tile.y or not state.grid[slot]:continue
    state.grid[slot]=false
    state.get("lamp_traits",{}).erase(slot)
    break
   r._refresh_lamps(state)
   var lead:=Sea.ordered(state.intent).filter(func(ship):return Grid.hostile(ship) and ship.sea_cell.y==tile.y)
   if lead.is_empty():return
   var target:Dictionary=lead[0]
   var origin:Vector2i=target.sea_cell
   r._sea_push(state,target,edge(state,origin)-origin)
   collision(r,state,target)
  "ignite_barrel":
   state.fire.erase(tile)
   if foe.get("id","")=="T41":
    foe.detonated=true
    r._sea_damage(state,foe,maxi(8,int(foe.force)))
   blast(r,state,tile,roundi(14*power))

static func shift_water(state:Dictionary,amount:int,lane:=-1,fire_only:=false) -> int:
 var hit:=0
 var layers:=["fire"] if fire_only else ["terrain","fire"]
 for layer in layers:
  var moved:Dictionary={}
  for tile in state.get(layer,{}):
   var item=state[layer][tile]
   var next:Vector2i=tile+Vector2i(amount,0) if lane<0 or tile.y==lane else tile
   if Sea.inside(next):moved[next]=item
   elif layer=="terrain" and next.x>=Sea.COLS and item.kind=="reef":hit+=1
  state[layer]=moved
 return hit

static func can_transfer(hand:Array,omit_index:=-1) -> String:
 var remaining:Array=[]
 for i in range(hand.size()):
  if i!=omit_index:remaining.append(hand[i])
 if remaining.size()<2:return "需要至少 2 张其他手牌。"
 for card in remaining:
  for candidate in TRANSFERS:
   if card.effects.has(candidate):return ""
 return "手牌中缺少可拆解的数值词条。"

static func transfer(state:Dictionary) -> void:
 var hand:Array=state.hand
 if hand.size()<2:return
 var choices:Array=state.get("choice_input",{}).get("discard",[])
 if choices.size()!=2 or choices[0]==choices[1] or choices.any(func(i):return not i is int or i<0 or i>=hand.size()):
  state.choice_request={"kind":"meld","cards":hand.duplicate(true),"count":2,"label":"依次选供体、母牌 · 供体本场消耗"}
  return
 var donor:Dictionary=hand[choices[0]]
 var mother:Dictionary=hand[choices[1]]
 var key:String=""
 for candidate in TRANSFERS:
  if donor.effects.has(candidate):
   key=candidate
   break
 if key.is_empty():
  state.choice_request={"kind":"meld","cards":hand.duplicate(true),"count":2,"label":"供体需有数值词条；重新选供体、母牌"}
  return
 var amount:int=donor.effects[key]
 mother.effects[key]=int(mother.effects.get(key,0))+amount
 var uid:int=mother.get("uid",-1)
 if uid>=0:
  state.get("battle_meld",{})[uid]=mother.effects.duplicate(true)
 hand.remove_at(choices[0])
 state.exhausted.append(donor)
