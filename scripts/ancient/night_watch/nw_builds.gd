extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")

static func apply(rules,state:Dictionary,id:String,target:Dictionary,scale:float,upgraded:=false) -> void:
 match id:
  "gate_cannon":
   var strength:=roundi(float(state.gate)*2*scale)
   state.gate=0
   sweep(rules,state,strength,true)
  "grow":rules._gate(state,roundi(((9 if upgraded else 6)+mini(40,2*int(state.get("blocks",0))))*scale))
  "counter":
   if state.gate>=15:
    rules._draw(state,roundi(2*scale))
    energy(state,roundi(scale))
  "lure":
   if not state.intent.is_empty():state.intent[0].force=ceili(float(state.intent[0].force)/2)
   state.tide_bonus=int(state.get("tide_bonus",0))+1
  "jack":state.jack=true
  "salvo":energy(state,sweep(rules,state,roundi(8*scale),false))
  "red_river":
   rules._lamp(state,-4)
   state.progress_mult=float(state.get("progress_mult",1.0))*(1+1.5*scale)
  "united":rules._progress(state,roundi(3*int(state.morale)*scale))
  "double_wok":
   rules._morale(state,roundi(int(state.morale)*scale))
   state.morale_debt=int(state.get("morale_debt",0))+4
  "market_lights":state.wok=int(state.get("wok",0))+roundi(scale)
  "hearths":
   var copy:Array=state.hand.duplicate()
   for item in copy:
    if not item.effects.has("warm"):continue
    rules._card_effect(state,item,item.effects,1,{},-1,scale)
  "warm_city":
   var old:Array=state.hand
   state.hand=[]
   for item in old:
    rules._discard(state,item,false)
    rules._discard_relic(state)
   rules._morale(state,roundi(2*old.size()*scale))
   rules._progress(state,roundi(5*old.size()*scale))
  "triple":state.next_repeat=3
  "borrow_lamps":
   rules._draw(state,roundi(mini(4,int(state.lights))*scale))
   energy(state,roundi(scale))
  "burn_lamps":
   var lit:int=state.lights
   rules._trim_lamps(state,0,true)
   sweep(rules,state,roundi(12*lit*scale),false)
   rules._progress(state,roundi(15*lit*scale))
  "swim":
   var cells:Array=Pattern.slots(rules.columns(state))
   rules._scramble(state,cells)
   var lit:int=state.lights
   state.grid=Pattern.EMPTY.duplicate()
   for cell in cells.slice(0,lit):state.grid[cell]=true
   rules._light(state,roundi(scale))
   rules._pattern_rewards(state)
  "tang":
   var diagram:Dictionary=rules.pattern(state)
   if diagram.full or not diagram.rows.is_empty() or not diagram.pairs.is_empty():
    if state.gadgets.size()<3:state.gadgets.append(rules._rand(state,D.GADGETS.size()))
  "prayer":state.prayer=true
  "fire_chain":state.fire_chain=true
  "steal":
   var index:int=state.intent.find(target)
   if index>=0 and target.force>0:
    var value:=mini(int(target.force),floori(float(target.force)*scale/3))
    if value>0 and state.get("mutator","")=="fire":target.scorch=int(target.get("scorch",0))+2
    rules._disperse(state,index,value,false,true)
    rules._gate(state,value)
    rules._progress(state,value)
  "reverse":
   state.tide=5-int(state.tide)
   rules._draw(state,roundi(3*scale))
  "recall":
   for i in range(mini(2,state.discard.size())):
    if state.hand.size()>=rules.hand_cap(state):break
    var card:Dictionary=state.discard.pop_back()
    card.turn_discount=int(card.get("turn_discount",0))+roundi(scale)
    state.hand.append(card)
  "rapid":
   var drawn:=int(state.get("drawn",0))>0
   rules._progress(state,roundi((12 if drawn else 4)*scale))
   if drawn:energy(state,roundi(scale))
  "blind":
   var pool:=D.SPECIAL_NOTES.keys().filter(func(key):return D.CARDS[key][1]!=3)
   for i in range(2):
    if state.hand.size()>=rules.hand_cap(state):break
    var card:=D.card(pool[rules._rand(state,pool.size())])
    card.temporary=true
    card.free=true
    state.hand.append(card)

static func sweep(rules,state:Dictionary,strength:int,enemies_only:bool) -> int:
 if strength<=0:return 0
 var retired:=0
 var targets:Array=state.intent.duplicate()
 targets.reverse()
 for threat in targets:
  if enemies_only and D.THREATS[threat.id][1]!="敌" and threat.id!=D.PIRATE:continue
  retired+=int(rules._disperse(state,state.intent.find(threat),strength))
 return retired

static func energy(state:Dictionary,value:int) -> void:
 state.ap=mini(6 if "X01" in state.relics else 5,int(state.ap)+value)


static func counterplay(rules,state:Dictionary,id:String,target:Dictionary,scale:float,upgraded:=false) -> void:
 var index:int=state.intent.find(target)
 match id:
  "horn_shot":
   rules._disperse(state,index,roundi(((24 if upgraded else 18) if target.get("id")=="T27" else (12 if upgraded else 9))*scale))
  "powder_fuse":
   if target.get("id")=="T30":target.blast=maxi(10,roundi(16*scale))
   rules._disperse(state,index,roundi((8 if upgraded else 5)*scale))
  "borrow_plate","hot_rivet":
   if id=="borrow_plate":
    if target.get("siphon_round",-1)==state.round:return
    target.siphon_round=state.round
   if index<0:return
   var amount:int=rules._strip_enemy_armor(state,target,roundi((8 if id=="borrow_plate" else 6)*scale))
   if id=="borrow_plate":rules._gate(state,amount)
   else:target.scorch=int(target.get("scorch",0))+amount
  "purify_embers":
   rules._cleanse(state,target,roundi(2*scale),roundi(4*scale))
  "line_spear":
   rules._disperse(state,index,roundi((16 if upgraded else 12)*scale),true,false,true)
  "paired_watch":
   if not rules.pattern(state).pairs.is_empty():rules._draw(state,roundi(2*scale))
  "iron_hawser":
   if index<0:return
   target.weak=maxi(int(target.get("weak",0)),roundi(scale))
   rules._disperse(state,index,roundi(7*scale))
   if state.intent.has(target):rules._sea_push(state,target,-Sea.RIGHT)
  "common_shout":
   if state.intent.any(func(foe):return D.THREATS[foe.id][1]=="民"):rules._draw(state,roundi(2*scale))
  "rescue_flare":
   for foe in state.intent:
    if foe.id!="T09":continue
    rules._escort(state,state.intent.find(foe),scale,true)
    break
  "lamp_screen":
   rules._gate(state,roundi((4 if upgraded else 3)*int(state.lights)*scale))
   state.ghost_screen=true
  "tailwind_sails":
   state.escort_bonus=int(state.get("escort_bonus",0))+roundi(12*scale)
