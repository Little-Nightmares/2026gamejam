extends RefCounted

const RewardRules=preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const Depth=preload("res://scripts/ancient/night_watch/nw_depth.gd")
const Extended=preload("res://scripts/ancient/night_watch/nw_card_effects.gd")
const D = preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Pattern = preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const DefenseMap=preload("res://scripts/ancient/night_watch/nw_map.gd")
const Enemy=preload("res://scripts/ancient/night_watch/nw_enemy.gd")
const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const Tactics=preload("res://scripts/ancient/night_watch/nw_tactics.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const Builds=preload("res://scripts/ancient/night_watch/nw_builds.gd")
const REPAIR_PRICE:=25
const DISTRICTS:=["阿秀麦饼摊","水门值房","南街竹灯铺","西埠船行"]
const CITY_REPORTS:=["南街竹灯铺火舌卷上檐口，陈伯正在抢灯架。","祠堂避难的灯火暗下去三盏。","水门外一艘逃难小舟翻在暗礁旁。","西埠缆桩被浪掀翻，船工正拉人上岸。"]
var city_support:Dictionary
var route:DefenseMap
var node:Dictionary={}
var node_task:=""
var s:Dictionary
var difficulty:int
var story:bool
var mode:="setup"
var relic_pool:Array[String]=[]
var unlocked_legacy:Array[String]=[]
var eligible_oddities:Array[String]=[]
var max_watches:int
var rewards:Array=[]
var event_id:=""
var outcome:Dictionary={}
var last:Dictionary={}
var opening:Array=[]
var first_run:bool
var upgraded:Dictionary
var seals:Array
var resolving_round:=false
var shop_prepaid:=false
var market_stall:=false
var used_oddities:Array[String]=[]

func _init(tier:=1, narrative:=false, seed_value:=1, carry:Dictionary={}) -> void:
 difficulty=clampi(tier,0,2)
 story=narrative
 if not story and carry.get("route",false):route=DefenseMap.new(seed_value)
 max_watches=3 if story else 5
 city_support=carry.get("city_support",{}).duplicate(true)
 first_run=carry.get("first",true)
 upgraded=carry.get("upgrade",{}).duplicate()
 seals=carry.get("seals",[]).duplicate()
 unlocked_legacy.assign(carry.get("legacy",[]))
 eligible_oddities.assign(carry.get("oddities",[]))
 for id in D.RELICS:
  if story and id.begins_with("R") and int(id.substr(1))>=33:continue
  if not D.BREAKERS.has(id) and (not id.begins_with("egg_") or id in eligible_oddities):relic_pool.append(id)
 s={"watch":0,"round":0,"tide":2,"pulse":0,"lamp":20.0,"max_lamp":20,"gate":0.0,"morale":int(carry.get("morale",0)),
  "ruined_seals":[],"damaged_districts":[],"city_reports":[],"turn_leak":0.0,"seal_burned_this_round":false,
  "ap":3,"progress":0,"total":0,"bank":0,"hand":[],"deck":[],"discard":[],"cards":[],"intent":[],"lights":0,
  "chains":[0,0,0,0,0],"played":0,"fortify":0.0,"riposte":0.0,"echo":[],"ship":1.0,"mobilized":false,"boost":1.0,
  "warm_count":0,"burn":false,"seals":seals,"relics":[],"legacy":"","seed":maxi(1,seed_value&2147483647),
  "grace":0,"p3":0,"fog_ships":false,"gate_penalty":0,"damage":0.0,"escorts":0,"whale_charges":1,"double":false,
  "keep":false,"naiwa":false,"extra_ap":0,"short_hand":0,"windbreak":false,"next_flat":0,
  "event_bonus":false,"gadgets":[],"grid":Pattern.EMPTY.duplicate(),"steles":[],"stele_hits":0,
  "pirate_hold":[],"ransom":[],"pirate_defeated":false,"pirate_left":false,"next_card":0,
  "rounds_total":0,"ships_sunk":0,"loss_sources":{},"closure":"","revealed_waves":[],"wave_schedule":[],"wave_index":0,"effects_log":[],"sea_events":[],"terrain":{},"devices":{},"fire":{},"fog":{},"reserve":[],"boss_ids":[],"cleared_depth":0,"exhausted":[],"first_disperse":true,"first_defense":true,"leak_guard":0,"congee":false,"broke_wind":false,"broke_peak":false,"inscriptions":int(carry.get("inscriptions",0))}
 if route:s.mutator=route.mutator
 for id in D.START:_add_card(s,D.card(id,upgraded.get(id,false)))

func _add_card(state:Dictionary,card:Dictionary) -> void:
 state.next_card+=1
 card["uid"]=state.next_card
 state.cards.append(card)

func stele_capacity() -> int:
 return 2+int(_has(s,"R22"))+int(_has(s,"R34"))

func stele_price() -> int:
 return 0 if _has(s,"R29") else (20 if mode=="workshop" else 40)

func carve(index:int) -> bool:
 if mode not in ["reward","shop","event","ransom","workshop"] or s.steles.size()>=stele_capacity():return false
 if index<0 or index>=s.cards.size() or s.cards.size()<2 or not _pay(stele_price()):return false
 var card:Dictionary=s.cards.pop_at(index)
 s.steles.append(card)
 for i in range(rewards.size()-1,-1,-1):
  if rewards[i].get("uid",-1)==card.uid:rewards.remove_at(i)
 return true

func _scaled(source:Dictionary,factor:float) -> Dictionary:
 var effects:=source.duplicate()
 for key in ["base","gate","fortify","disperse","light","echo","warm","draw","morale","chain","light_bonus","tide","flat","vulnerable","scorch"]:
  if effects.has(key):effects[key]=floori(float(effects[key])*factor+0.00001) if factor>=1.0 else roundi(float(effects[key])*factor)
 if effects.has("riposte"):effects["riposte"]=float(effects.riposte)*factor
 if effects.has("ship_mult"):effects["ship_mult"]=1+(float(effects.ship_mult)-1)*factor
 return effects

func _trigger_steles() -> void:
 if s.steles.is_empty():return
 s.stele_hits+=1
 for slot in range(s.steles.size()):
  var card:Dictionary=s.steles[slot]
  var previous:=_visual_snapshot(s)
  var scale:=0.9 if card.get("enchant","")=="crit" else 0.6
  var f:=_scaled(card.effects,scale)
  var target:Dictionary={}
  for threat in Sea.ordered(s.intent):
   if threat.force>0 and D.THREATS[threat.id][1]!="民":
    target=threat
    break
  var spatial:=_sea_cast(s,card.id,target.get("sea_cell",Sea.NONE),scale,int(f.get("disperse",0)))
  if f.has("grid") and f.grid!="swap" and f.grid!="current":
   var point:Vector2i=target.get("sea_cell",Sea.NONE)
   if f.grid in ["deploy","empty"]:
    for tile in Sea.cells(Vector2i(0,0),"all"):
     if Grid.empty_water(s,tile):point=tile;break
   if Grid.placement_error(s,card,point,Sea.NONE).is_empty():Grid.cast(self,s,card,point,Sea.NONE,scale)
  if f.has("v13"):
   var light_cell:=-1
   for pos in Pattern.slots(columns(s)):
    if not s.grid[pos]:light_cell=pos;break
   var ext_target:Dictionary=target
   if card.id=="salvage_crew":
    ext_target={}
    for threat in Sea.ordered(s.intent):
     if threat.get("id","")=="T05":ext_target=threat;break
   elif card.id=="rescue_hook":
    ext_target={}
    for threat in Sea.ordered(s.intent):
     if threat.get("id","") in ["T09","T20","T40"]:ext_target=threat;break
   var ext_cell:Vector2i=ext_target.get("sea_cell",Vector2i(2,1))
   if (card.id not in D.Catalog.LAMPS or light_cell>=0) and Extended.validate(self,s,card,ext_target,ext_cell,light_cell).is_empty():
    Extended.apply(self,s,card,ext_target,ext_cell,Sea.NONE,light_cell,scale)
  if f.has("special") and not spatial:
   if f.special in D.COUNTER_CARDS:Builds.counterplay(self,s,f.special,target,scale)
   else:Builds.apply(self,s,f.special,target,scale)
  var mult:=morale_mult(s)
  var light_factor:=2 if pattern(s).full else 1
  var value:=int(f.get("base",0))+int(f.get("light_bonus",0))*int(s.lights)*light_factor
  _progress(s,floori(value*mult+0.00001)+int(f.get("flat",0)))
  _gate(s,int(f.get("gate",0)))
  _lamp(s,int(f.get("warm",0)))
  _morale(s,int(f.get("morale",0)))
  s.fortify=maxf(s.fortify,float(f.get("fortify",0)))
  s.riposte=maxf(s.riposte,float(f.get("riposte",0)))
  s.ship=maxf(s.ship,float(f.get("ship_mult",1)))
  s.tide=clampi(s.tide+int(f.get("tide",0)),0,5)
  if f.has("light"):_light(s,int(f.light))
  if f.has("warm"):_clean_chill(s,1)
  if f.has("echo"):s.echo.append(floori(int(f.echo)*mult*light_factor+0.00001))
  if f.has("shortcut") and _active(s,"T05"):
   _remove_effect(s,"T05",false)
   _draw(s,1)
  if f.has("salvage") and _active(s,"T01"):
   _remove_effect(s,"T01",false)
   _progress(s,roundi(6*0.6))
   _draw(s,1)
  if f.has("escort"):_escort(s,_find(s,"T09"),0.6)
  if f.has("move_light"):_align_stele_lamps()
  for i in range(s.intent.size()):
   var threat:Dictionary=s.intent[i]
   if f.has("disperse") and threat.force>0 and not spatial:
    _disperse(s,i,int(f.disperse))
    break
   if f.has("delay") and D.THREATS[threat.id][1]!="主":
    threat.delay=1
    break
  Depth.apply_grafts(self,s,card,target.get("sea_cell",Sea.NONE),target,scale)
  _draw(s,int(f.get("draw",0)))
  var beat:=_visual_beat("stele",card.name,previous,s)
  beat.slot=slot
  opening.append(beat)

func _align_stele_lamps() -> void:
 var active:=pattern(s)
 var best:int=active.rows.size()*2+active.pairs.size()
 var cols:=columns(s)
 var cells:=Pattern.slots(cols)
 var destination:Array=s.grid
 for from_cell in cells:
  if not s.grid[from_cell]:continue
  for to_cell in cells:
   var possible:Array=s.grid.duplicate()
   if not Pattern.move_lamp(possible,cols,from_cell,to_cell):continue
   var shape:=Pattern.scan(possible,cols)
   var score:int=shape.rows.size()*2+shape.pairs.size()
   if score>best:
    best=score
    destination=possible
 s.grid=destination

func _return_pirate(state:Dictionary) -> void:
 state.pirate_defeated=true
 for card in state.pirate_hold:state.hand.append(card)
 state.pirate_hold=[]
 _draw(state,2)

func _pirate_escape() -> void:
 s.pirate_left=true
 for stolen in s.pirate_hold:
  if stolen.get("temporary",false):continue
  var uid:int=stolen.get("uid",-1)
  for i in range(s.cards.size()):
   if s.cards[i].get("uid",0)==uid:
    s.ransom.append(s.cards.pop_at(i))
    break
 s.pirate_hold=[]

func redeem(index:int) -> bool:
 if mode!="ransom" or index<0 or index>=s.ransom.size() or not _pay(30):return false
 s.cards.append(s.ransom.pop_at(index))
 if s.ransom.is_empty():mode="reward"
 return true

func leave_ransom() -> bool:
 if mode!="ransom":return false
 s.ransom=[]
 mode="reward"
 return true

func _rand(state:Dictionary,limit:int) -> int:
 state.seed=(int(state.seed)*48271)%2147483647
 return int(state.seed)%maxi(1,limit)

func _scramble(state:Dictionary, list:Array) -> void:
 for i in range(list.size()-1,0,-1):
  var j:=_rand(state,i+1)
  var item:Variant=list[i]
  list[i]=list[j]
  list[j]=item

func start(legacy:="") -> bool:
 if mode!="setup" or (not legacy.is_empty() and legacy not in unlocked_legacy):return false
 s.legacy=legacy
 if D.RELICS.has(legacy):_gain_relic(legacy)
 if legacy=="medicine":
  s.max_lamp=23
  s.lamp=23.0
 if s.get("mutator","")=="fire":
  s.max_lamp-=4
  _lamp(s,0)
 if route:mode="starter"
 else:
  _apply_city_support()
  _prepare_watch()
 return true

func pick_starter(index:int) -> bool:
 if mode!="starter" or index<0 or index>=D.STARTERS.size():return false
 var row:Array=D.STARTERS[index]
 var first:=D.card(row[1])
 var second:=D.card(row[2],true)
 if index==2:first.name="百鱼巡街"
 second.name=row[3]
 first.starter=true
 second.starter=true
 _add_card(s,first)
 _add_card(s,second)
 for id in [["chain_link","deflect_bow"],["ignite_barrel","force_tide"],["peek_tide","lure_dark"],["sluice_flush","invert_tide","meld_card"]][index]:
  _add_card(s,D.card(id))
 var schools:Array=[0,1,2,3]
 schools.erase(index)
 _scramble(s,schools)
 var charms:Array=D.ENCHANTS.keys()
 _scramble(s,charms)
 s.surprises=[]
 for i in range(2):
  var pool:=D.SPECIAL_NOTES.keys().filter(func(id):return D.CARDS[id][1]==schools[i])
  var extra:=D.card(pool[_rand(s,pool.size())])
  extra.enchant=charms[i]
  extra.starter=true
  _add_card(s,extra)
  s.surprises.append(extra.name+" · "+D.ENCHANTS[extra.enchant][0])
 _gain_relic(row[4])
 _apply_city_support()
 s.starter=index
 s.commander=index
 _opening_pacts()
 mode="map"
 return true

func set_pact(id:String) -> bool:
 if not route or mode not in ["setup","starter"] or not D.PACTS.has(id):return false
 var pacts:Array=route.pacts
 if id in pacts:pacts.erase(id)
 else:pacts.append(id)
 s.pacts=pacts.duplicate()
 return true

func has_pact(state:Dictionary,id:String) -> bool:
 return id in state.get("pacts",[])

func pact_stars() -> int:
 return route.stars() if route else 0

func _opening_pacts() -> void:
 if has_pact(s,"stand"):_lamp(s,-4)
 if not has_pact(s,"isolate"):return
 # Ensure there is an actual usable ally to lose even on a fresh save.
 var available:Array=s.seals.duplicate()
 if available.is_empty():available=[0,1,2,3]
 var seal:int=available[posmod(int(s.seed),available.size())]
 s.ruined_seals.append(seal)
 s.damaged_districts.append(DISTRICTS[seal])
 s.city_reports.append({"text":"断援军令 · "+DISTRICTS[seal]+"暂失联。","seal":seal,"round":0,"loss":0})

func can_graft_target(donor:int,recipient:int) -> bool:
 return donor>=0 and recipient>=0 and donor<s.cards.size() and recipient<s.cards.size() and donor!=recipient and not Depth.graft(s.cards[donor]).is_empty() and s.cards[recipient].id not in ["chill","oil"] and s.cards[recipient].get("grafts",[]).size()<2

func graft_cards(donor:int,recipient:int) -> bool:
 if mode!="workshop" or not can_graft_target(donor,recipient):return false
 var card:Dictionary=s.cards[recipient]
 var mark:=Depth.graft(s.cards[donor])
 card.grafts=card.get("grafts",[])+[mark]
 s.cards.remove_at(donor)
 s.grafts_made=int(s.get("grafts_made",0))+1
 var history:Array=s.get("grafted_cards",[])
 var title:String=card.name+" · 拓"
 if title not in history:history.append(title)
 s.grafted_cards=history
 _next_watch()
 return true

func ap_cap(state:Dictionary) -> int:
 return 6 if _has(state,"X01") else 5

func _pattern_commander(state:Dictionary,before:Dictionary) -> void:
 if state.get("commander",-1)!=2 or state.get("chen_discount",false):return
 var after:=pattern(state)
 if after.rows.size()>before.rows.size() or after.pairs.size()>before.pairs.size() or (after.full and not before.full):
  state.chen_discount=true
  state.effects_log.append({"kind":"pattern","label":"陈伯接灯 · 本回合手牌减费"})

func _impact_commander(state:Dictionary) -> void:
 if state.get("commander",-1)!=3 or int(state.get("zhou_draws",0))>=2:return
 state.zhou_draws=int(state.get("zhou_draws",0))+1
 _draw(state,1)
 state.effects_log.append({"kind":"relic","label":"老周借浪 · 抽一张牌"})

func device_blocked(state:Dictionary,tile:Vector2i) -> void:
 if state.get("commander",-1)!=0:return
 for unit in Sea.ordered(state.intent):
  if Grid.hostile(unit) and unit.sea_cell.y==tile.y:
   Grid.hit(self,state,unit,4,"secondary")
   state.effects_log.append({"kind":"relic","label":"水门旗手 · 补铳 4"})
   return

func device_destroyed(state:Dictionary,tile:Vector2i) -> void:
 device_blocked(state,tile)
 if _has(state,"X02"):Depth.blast(self,state,tile,10)

func _breaker_drop() -> void:
 if not route or node.get("kind","") not in ["elite","boss"]:return
 if s.relics.any(func(id):return D.BREAKERS.has(id)):return
 # The first earned breaker is stable for a given run, without consuming combat RNG.
 var pool:=D.BREAKERS.keys()
 var id:String=pool[posmod(int(s.seed),pool.size())]
 _gain_relic(id)
 s.breaker_gain=id

func storm_shade(state:Dictionary) -> bool:
 return state.get("city_shade",false) and state.get("weather","")=="storm"

func _has_city_aid(site:String) -> bool:
 return city_support.get("sites",{}).get(site,{}).get("ready",false)

func commander_bond(index:int) -> bool:
 var bonds:Array=city_support.get("commanders",[])
 return index>=0 and index<bonds.size() and bonds[index]

func _city_card(id:String) -> void:
 var card:=D.card(id,true)
 card.starter=true
 _add_card(s,card)

func _apply_city_support() -> void:
 s.city_shade=city_support.get("shade",false)
 s.city_shrimp=city_support.get("shrimp",false)
 if s.city_shade:
  s.max_lamp+=2
  _lamp(s,2)
 if commander_bond(1):_city_card("bread")
 if s.city_shrimp:s.bank+=15
 if city_support.get("fine_bamboo",false):_city_card("ribs")
 if commander_bond(3):
  if city_support.get("zhou_gift",false):s.gadgets.append(D.GADGETS.find("药囊"))
  else:s.bank+=25
 if commander_bond(0):
  var upgraded:=false
  for i in range(s.cards.size()):
   if s.cards[i].id!="lay_stake":continue
   var card:Dictionary=D.card("lay_stake",true)
   card.merge(s.cards[i],false)
   card.starter=true
   s.cards[i]=card
   upgraded=true
   break
  if not upgraded:_city_card("lay_stake")
 if _has_city_aid("boatyard"):
  var rope:=D.card("rope")
  rope.enchant="speed"
  rope.starter=true
  _add_card(s,rope)
 if _has_city_aid("teahouse") and s.gadgets.size()<3:s.gadgets.append(0)

func choose_node(index:int) -> bool:
 if not route or mode!="map":return false
 var picked:=route.select(index)
 if picked.is_empty():return false
 node=picked.duplicate(true)
 s.watch=node.watch
 node_task=""
 match node.kind:
  "battle","elite","boss":_prepare_watch()
  "workshop","market","camp":mode=node.kind
  "unknown":
   if _rand(s,7)==0:_ambush()
   else:
    mode="event"
    event_id=D.EVENTS.keys()[_rand(s,D.EVENTS.size())]
 return true

func _ambush() -> void:
 node.kind="elite"
 _prepare_watch()

func _rare_relic() -> String:
 var pool:=relic_pool.filter(func(id):return D.RELICS[id][2]>=3 and not id in s.relics and not id.begins_with("egg_"))
 return "R44" if pool.is_empty() else _relic_choice(pool)

func _roll_enchant() -> String:
 var pool:Array=D.ENCHANTS.keys()
 if _has(s,"R35"):pool.append("crit")
 return pool[_rand(s,pool.size())]

func choose_service(index:int) -> bool:
 if index==-1:return skip_event()
 if index<0:return false
 match mode:
  "workshop":
   if index>=4:return false
   node_task=["enchant","carve","remove","transform"][index]
  "camp":
   if index==3:return repair_seal()
   if index==0:
    _lamp(s,8+int(_has(s,"R42"))*4)
    _next_watch()
   elif index==1:node_task="upgrade"
   elif index==2:node_task="transform"
   else:return false
  "market":
   if index>4:return false
   if index==4:node_task="transform";return true
   if index==3:node_task="remove";return true
   _shop(["card","gadget","relic"][index])
   market_stall=true
   for prize in rewards:
    prize.price=market_price((D.GADGET_PRICES[int(prize.id)] if prize.kind=="gadget" else (65 if prize.kind=="relic" else 35)))
  _:return false
 return true

func repair_seal() -> bool:
 if mode!="camp" or s.ruined_seals.is_empty() or not _pay(REPAIR_PRICE):return false
 var seal:int=s.ruined_seals.pop_front()
 _give_seal(seal)
 _next_watch()
 return true

func market_price(base:int) -> int:
 var price:=maxi(0,base-int(_has(s,"R43"))*10)
 if s.get("mutator","")=="market":price=roundi(price*0.6)
 if node.get("modifier","")=="black_market":price=roundi(price*0.75)
 return price

func service_card(index:int) -> bool:
 if index<0 or index>=s.cards.size():return false
 var card:Dictionary=s.cards[index]
 match node_task:
  "enchant":
   if card.get("enchant","")!="":return false
   card.enchant=_roll_enchant()
  "carve":
   if not carve(index):return false
  "upgrade":
   if card.upgraded:return false
   card.upgraded=true
   card.effects=D.card(card.id,true,card.get("variant",0)).effects
  "transform":
   if card.id not in D.BASIC:return false
   var options:Array=D.CARDS.keys().filter(func(id):return D.CARDS[id][1]==card.school and RewardRules.feature(id))
   if options.is_empty():return false
   var replacement:=D.card(options[_rand(s,options.size())],true)
   replacement.uid=card.uid
   s.cards[index]=replacement
  "remove":
   if s.cards.size()<=5 or (card.id not in D.BASIC and card.id not in ["oil","chill","step","release"]):return false
   if mode=="market" and not _pay(market_price(25)):return false
   s.cards.remove_at(index)
   if mode=="market":node_task="";return true
  _:return false
 _next_watch()
 return true

func _pattern_rewards(state:Dictionary) -> void:
 var diagram:=pattern(state)
 if _has(state,"X10") and not diagram.rows.is_empty():
  _progress(state,3)
  _morale(state,-1)
 var scale:=2 if diagram.full else 1
 var traits:Dictionary=state.get("lamp_traits",{})
 var row_bonus:=1
 var pair_bonus:=1
 var fire_pair:=false
 for pos in traits:
  if not state.grid[pos]:continue
  if traits[pos]=="beacon":
   if Pattern.side(pos) in diagram.rows:row_bonus=2
   if Pattern.lane(pos) in diagram.pairs:pair_bonus=2
  if traits[pos]=="fire_fish" and Pattern.lane(pos) in diagram.pairs:fire_pair=true
 if not diagram.rows.is_empty():_lamp(state,2*scale*row_bonus)
 if not diagram.pairs.is_empty():
  if fire_pair:
   for foe in state.intent.duplicate():Extended.damage(self,state,foe,3*scale*pair_bonus,false,"area")
  _progress(state,6*diagram.pairs.size()*pair_bonus)

func _ward_threats(state:Dictionary) -> void:
 for i in range(state.intent.size()-1,-1,-1):
  var id:String=state.intent[i].id
  if (id=="T23" and state.tide<=1) or (id=="T19" and state.lights>=3):
   _remove_effect(state,id,false)

func _discard_relic(state:Dictionary) -> void:
 if not _has(state,"R36"):return
 for i in range(state.intent.size()):
  if state.intent[i].force>0:
   _disperse(state,i,2)
   return

func rescue_fire() -> bool:
 var index:=_find(s,"T20")
 if mode!="play" or index<0:return false
 if s.gate>=6:_gate(s,-6)
 elif s.ap>=1:s.ap-=1
 else:return false
 s.intent.remove_at(index)
 _progress(s,45+_rescue_bonus(s))
 s.bank+=30+int(_has(s,"R39"))*15
 _draw(s,1)
 _resolve_player_action()
 return true


func table_watch() -> int:
 return D.STORY_MAP[s.watch] if story else int(s.watch)

func goal() -> int:
 if route and not node.is_empty():
  var layer:=route.floor
  var target:int=([108,225,335][[4,7,9].find(layer)] if node.kind=="boss" else 44+layer*12)
  return roundi((target+(32 if node.kind=="elite" else 0))*D.GOAL_SCALE[difficulty])
 return roundi(float(D.STORY_GOALS[s.watch] if story else D.GOALS[s.watch])*D.GOAL_SCALE[difficulty])

func budget() -> int:
 if route and not node.is_empty():return 7 if route.floor==9 else (6 if node.kind=="boss" else 4)
 return D.STORY_ROUNDS[s.watch] if story else D.ROUNDS[s.watch]

func morale_mult(state:Dictionary) -> float:
 return 1.0+int(state.morale)*0.1

func gate_cap(state:Dictionary) -> int:
 return (40-int(state.gate_penalty)-(10 if table_watch()==4 else 0))*(2 if state.get("jack",false) else 1)+int(state.get("gate_extra",0))

func _gate(state:Dictionary,value:float) -> void:
 if value>0 and _has(state,"X01"):return
 state.gate=clampf(float(state.gate)+value,0,gate_cap(state))

func _lamp(state:Dictionary,value:float) -> void:
 var prior:float=state.lamp
 var gain:=maxf(0,value-1) if value>0 and _has(state,"X05") else value
 state.lamp=clampf(prior+gain,0,state.max_lamp)
 if state.lamp>prior and _has(state,"X05") and not state.get("bowl_used",false):
  state.bowl_used=true
  _draw(state,1)

func _has(state:Dictionary,id:String) -> bool:
 return id in state.relics

func _morale(state:Dictionary,value:int) -> void:
 var before:int=state.morale
 state.morale=clampi(before+value,0,40)
 if _has(state,"R03") and int(state.morale)/5>before/5:_draw(state,1)

func _progress(state:Dictionary,value:int) -> void:
 state.progress=maxi(0,int(state.progress)+(roundi(value*float(state.get("progress_mult",1.0))) if value>0 else value))

func columns(state:Dictionary) -> int:
 return 4 if _has(state,"R26") else 3

func pattern(state:Dictionary) -> Dictionary:
 return Pattern.scan(state.grid,columns(state))

func _refresh_lamps(state:Dictionary) -> void:
 state.lights=pattern(state).lit

func _trim_lamps(state:Dictionary,keep:int,forced:=false) -> void:
 if not forced and state.get("prayer",false):return
 var cells:=Pattern.slots(columns(state))
 for i in range(cells.size()-1,-1,-1):
  if state.lights<=keep:break
  if state.grid[cells[i]] and state.get("lamp_traits",{}).get(cells[i],"")!="heritage_lamp":
   state.grid[cells[i]]=false
   state.lights-=1

func _reset_parade(state:Dictionary) -> void:
 if not state.get("parade_pending",false):return
 for cell in Pattern.slots(columns(state)):
  if state.get("lamp_traits",{}).get(cell,"")!="heritage_lamp":state.grid[cell]=false
 for cell in state.get("lamp_traits",{}).keys():
  if not state.grid[cell]:state.lamp_traits.erase(cell)
 state.parade_pending=false
 _refresh_lamps(state)

func _lane_patterns_changed(state:Dictionary,before:Dictionary) -> void:
 var after:=pattern(state)
 for foe in state.intent.duplicate():
  var lane:int=foe.get("sea_cell",Sea.NONE).y
  if lane not in after.lanes or lane in before.lanes:continue
  if foe.id=="T09":_sea_arrival(state,foe)
  else:_wake_lit_lane(state,foe)
 _pattern_commander(state,before)
 for side in after.rows:
  if side not in before.rows and side not in state.get("triggered_bridges",[]):
   state.triggered_bridges=state.get("triggered_bridges",[])+[side]
   if not state.get("bridge_discount",false):
    state.bridge_discount=true
   else:_morale(state,2)
   _draw(state,2)
   state.effects_log.append({"kind":"pattern","label":"纵列灯桥 · 抽二减费"})
 for square in after.squares:
  if square in before.get("squares",[]) or square in state.get("triggered_squares",[]):continue
  state.triggered_squares=state.get("triggered_squares",[])+[square]
  state.fog.clear()
  state.effects_log.append({"kind":"pattern","label":"聚光震敌 · 真伤 6 · 驱雾"})
  for foe in state.intent.duplicate():
   if Grid.hostile(foe):_sea_damage(state,foe,6)
 if not after.full or before.full or state.get("parade_pending",false):return
 state.parade_pending=true
 state.parade_count=int(state.get("parade_count",0))+1
 state.fog.clear()
 _progress(state,24)
 state.effects_log.append({"kind":"pattern","label":"百鱼游江 · 全舰驱离 10 · 安渡 +24"})
 for foe in state.intent.duplicate():
  if Grid.hostile(foe):_disperse(state,state.intent.find(foe),10,false,true,true,"area")

func _light(state:Dictionary,value:int,cell:=-1) -> void:
 var before:=pattern(state)
 var lit:=Pattern.place(state.grid,columns(state),value,cell)
 var diagram:=pattern(state)
 state.lights=diagram.lit
 _lane_patterns_changed(state,before)
 if lit>0 and _has(state,"X06"):
  _progress(state,lit*3)
  state.tide=mini(5,int(state.tide)+1)
 if state.get("echo_chain",0)>0:Extended.gain(self,state,lit*int(state.echo_chain))
 if _has(state,"R07"):_progress(state,lit*2*(2 if diagram.full else 1))
 if state.lights>=3 and _active(state,"T19"):_ward_threats(state)
 if state.lights>=2:_remove_effect(state,"T04",true)

func requires_lamp(card:Dictionary) -> bool:
 return card.effects.has("light") or card.effects.has("move_light") or card.id in D.Catalog.LAMPS

func steerable_cell(cell:int,occupied:bool) -> bool:
 return cell in Pattern.slots(columns(s)) and bool(s.grid[cell])==occupied

func _active(state:Dictionary,id:String) -> bool:
 return _find(state,id)>=0

func _find(state:Dictionary,id:String) -> int:
 for i in range(state.intent.size()):
  if state.intent[i].id==id:return i
 return -1

func _remove_effect(state:Dictionary,id:String,reward:bool) -> void:
 var index:=_find(state,id)
 if index<0:return
 state.intent.remove_at(index)
 if reward:_progress(state,D.THREATS[id][8])

func _draw(state:Dictionary,count:int,extra:=false,spotlight:=false) -> void:
 if state.get("no_draw",0)>0:return
 if state.get("defer_draw",false):
  state.pending_draw=int(state.get("pending_draw",0))+count
  return
 var cap:=99 if extra else hand_cap(state)
 var amount:=count
 if count>0 and _has(state,"X11") and not state.get("chart_used",false):
  state.chart_used=true
  amount+=1
 for i in range(amount):
  if state.deck.is_empty():
   _recycle(state)
  if state.deck.is_empty():return
  var card:Dictionary=state.deck.pop_at(_draw_index(state,spotlight))
  if state.get("battle_meld",{}).has(card.get("uid",-1)):card.effects=state.battle_meld[card.uid].duplicate(true)
  if card.id=="chill" and _has(state,"egg_meme_naiwa") and not state.naiwa:
   state.naiwa=true
   card=D.card("odd")
  if state.hand.size()>=cap:_discard(state,card,false)
  else:state.hand.append(card)
  state.drawn=int(state.get("drawn",0))+1
  if int(state.get("ordered_draws",0))>0:state.ordered_draws-=1

func _recycle(state:Dictionary) -> void:
 state.deck=state.discard
 state.discard=[]
 _scramble(state,state.deck)
 var recent:Array=state.get("recent_basics",[])
 var cooled:Array=state.deck.filter(func(card):return card.id in recent)
 state.deck=cooled+state.deck.filter(func(card):return card.id not in recent)
 state.recent_basics=[]

func _draw_index(state:Dictionary,spotlight:bool) -> int:
 if int(state.get("ordered_draws",0))>0:return state.deck.size()-1
 var held:Array=state.hand.map(func(card):return card.id)
 var feature_count:int=held.filter(func(id):return RewardRules.feature(id)).size()
 var needs_attack:bool=spotlight and state.intent.any(func(foe):return foe.get("force",0)>0 and foe.get("id","") not in ["T09","T20","T40"]) and not state.hand.any(func(card):return _affordable_attack(state,card))
 var zero_count:int=state.hand.filter(func(card):return card_cost(state,card)==0).size()
 var high_count:int=state.hand.filter(func(card):return card_cost(state,card)>=2).size()
 var best:=-1
 var rank:=-1
 for i in range(state.deck.size()-1,-1,-1):
  var id:String=state.deck[i].id
  var score:=int(id not in held)*2+int(spotlight and feature_count<2 and RewardRules.feature(id))
  if needs_attack and _affordable_attack(state,state.deck[i]):score+=4
  var cost:=card_cost(state,state.deck[i])
  if zero_count>=2 and cost>0:score+=4
  if high_count>=2 and cost<=1:score+=4
  if score>rank:best=i;rank=score
 return best

func _affordable_attack(state:Dictionary,card:Dictionary) -> bool:
 return card_cost(state,card)<=int(state.ap) and "attack" in D.Catalog.pool_roles(card)

func _tactical_roles(card:Dictionary) -> Array[String]:
 return D.Catalog.tactical_roles(card)

func _card_playable_now(state:Dictionary,card:Dictionary) -> bool:
 if card_cost(state,card)>int(state.ap):return false
 if card.id=="last_light" and float(state.lamp)>5.0:return false
 if card.id=="mine_link" and not state.devices.values().any(func(d):return d.get("id","")=="lay_mine"):return false
 if card.id=="meld_card" and not Tactics.can_transfer(state.hand).is_empty():return false
 if card.id=="mirror_lamp":
  var ok:=false
  for pos in Pattern.slots(columns(state)):
   if Pattern.opposite(pos)>=0 and state.grid[pos] and not state.grid[Pattern.opposite(pos)]:ok=true;break
  if not ok:return false
 if card.id=="lure_dark":
  var ok:=false
  for lane in range(Sea.ROWS):
   if Tactics.validate(state,"lure_dark",Vector2i(0,lane),Sea.NONE).is_empty():ok=true;break
  if not ok:return false
 if card.id=="ignite_barrel":
  var ok:bool=not state.fire.is_empty() or state.intent.any(func(foe):return foe.get("id","") in ["T30","T41"])
  if not ok:return false
 if card.id=="chain_link":
  var foes:Array=state.intent.filter(func(foe):return Grid.hostile(foe))
  var ok:=false
  for a in foes:
   for b in foes:
    if a!=b and (Sea.adjacent(a,b) or a.sea_cell.x==b.sea_cell.x):ok=true;break
   if ok:break
  if not ok:return false
 return true

func _fits_role(state:Dictionary,card:Dictionary,roles:Array) -> bool:
 return _card_playable_now(state,card) and _tactical_roles(card).any(func(role):return role in roles)

func _take_role(state:Dictionary,roles:Array) -> bool:
 var held:Array=state.hand.map(func(card):return card.id)
 for pile in [state.deck,state.discard]:
  var index:int=pile.rfind_custom(func(card):return card.id not in held and _fits_role(state,card,roles))
  if index<0:index=pile.rfind_custom(func(card):return _fits_role(state,card,roles))
  if index>=0:
   var drawn:Dictionary=pile.pop_at(index)
   if state.get("battle_meld",{}).has(drawn.get("uid",-1)):drawn.effects=state.battle_meld[drawn.uid].duplicate(true)
   state.hand.append(drawn)
   return true
 return false

func _draw_hand(state:Dictionary,count:int) -> void:
 while count>0 and int(state.get("ordered_draws",0))>0:
  var before:int=state.hand.size()
  _draw(state,1)
  if state.hand.size()==before:break
  count-=1
 var offence:=["offense","control"]
 var defence:=["defense","control"]
 var enemy:bool=state.intent.any(func(foe):return Grid.hostile(foe)) or state.wave_schedule.slice(int(state.get("wave_index",0))).any(func(wave):
  return wave.any(func(id):return int(D.THREATS[id][2])>0 and D.THREATS[id][1]!="民"))
 var incoming:bool=state.intent.any(func(foe):
  var forecast:=threat_intent(foe)
  return forecast.force>0 or forecast.snuff>0)
 var wanted:Array=[]
 if enemy:wanted.append(offence)
 if incoming:wanted.append(defence)
 elif enemy:wanted.append(["utility","offense"])
 for roles in wanted:
  if count>0 and not state.hand.any(func(card):return _fits_role(state,card,roles)) and _take_role(state,roles):count-=1
 _draw(state,count,false,true)
 var has_offence:bool=state.hand.any(func(card):return _fits_role(state,card,offence))
 var has_defence:bool=state.hand.any(func(card):return _fits_role(state,card,defence))
 if enemy and not has_offence and int(state.get("no_offense_turns",0))>0:
  state.hand.append(D.card("emergency_shot"))
  has_offence=true
 if not has_defence and (incoming or int(state.get("no_defense_turns",0))>0):
  state.hand.append(D.card("emergency_fence"))
  has_defence=true
 state.no_offense_turns=0 if has_offence or not enemy else int(state.get("no_offense_turns",0))+1
 state.no_defense_turns=0 if has_defence else int(state.get("no_defense_turns",0))+1

func retain_card(index:int) -> bool:
 if mode!="play" or index<0 or index>=s.hand.size() or s.hand[index].get("temporary",false):return false
 var marked:Dictionary=s.hand[index]
 var was_marked:bool=marked.get("manual_retain",false)
 for card in s.hand:card.erase("manual_retain")
 if not was_marked:marked.manual_retain=true
 return true

func redraw_options(index:int) -> Array:
 if mode!="play" or s.get("redraw_used",false) or s.get("no_draw",0)>0 or index<0 or index>=s.hand.size():return []
 var removed:Dictionary=s.hand[index]
 var old_roles:=_tactical_roles(removed)
 var offers:Array=[]
 var different:=false
 for pile in ["deck","discard"]:
  for i in range(s[pile].size()-1,-1,-1):
   var card:Dictionary=s[pile][i]
   if card.id==removed.id:continue
   var adds_role:=_tactical_roles(card).any(func(role):return role not in old_roles)
   if offers.size()>=3:
    if different or not adds_role:continue
    offers.pop_back()
   offers.append({"pile":pile,"index":i,"card":card})
   different=different or adds_role
   if offers.size()==3 and different:return offers
 return offers

func redraw_card(index:int,option:=0) -> bool:
 var offers:=redraw_options(index)
 if option<0 or option>=offers.size():return false
 var chosen:Dictionary=offers[option]
 var bottom:Array=[]
 for pile in ["deck","discard"]:
  var entries:=offers.filter(func(entry):return entry.pile==pile)
  entries.sort_custom(func(a,b):return a.index>b.index)
  for entry in entries:
   if pile=="deck" and entry.index>=s.deck.size()-int(s.ordered_draws):
    s.ordered_draws=maxi(0,int(s.ordered_draws)-1)
   var candidate:Dictionary=s[pile].pop_at(entry.index)
   if entry!=chosen:bottom.push_front(candidate)
 for card in bottom:s.deck.push_front(card)
 _discard(s,s.hand.pop_at(index),false)
 var replacement:Dictionary=chosen.card
 var uid:int=replacement.get("uid",-1)
 if s.get("battle_meld",{}).has(uid):replacement.effects=s.battle_meld[uid].duplicate(true)
 s.hand.insert(index,replacement)
 s.redraw_used=true
 s.drawn=int(s.get("drawn",0))+1
 return true

func hand_cap(state:Dictionary) -> int:
 if _has(state,"X03"):return 8
 return 6 if _active(state,"T04") and not state.get("fog_ignore",false) else 7

func _cleanse(state:Dictionary,target:Dictionary,count:int,scorch_override:=0) -> void:
 for pile in [state.hand,state.discard,state.deck]:
  for i in range(pile.size()-1,-1,-1):
   if count<=0:return
   var id:String=pile[i].id
   if id not in ["chill","oil"]:continue
   state.exhausted.append(pile.pop_at(i))
   count-=1
   if (id=="oil" or scorch_override>0) and not target.is_empty() and target.force>0:
    target.scorch=int(target.get("scorch",0))+(scorch_override if scorch_override>0 else 2)
   else:_progress(state,4)
   if _has(state,"R51"):_progress(state,2)

func _discard(state:Dictionary,card:Dictionary,penalty:bool) -> void:
 if card.has("original_cost"):
  card.cost=card.original_cost
  card.erase("original_cost")
 if card.get("temporary",false):return
 if card.id=="chill" and penalty and not storm_shade(state):_lamp(state,-1)
 card.erase("turn_discount")
 card.erase("chain_free")
 card.erase("manual_retain")
 state.discard.append(card)

func _discard_hand(state:Dictionary) -> void:
 var previous:Array=state.hand
 state.hand=previous.filter(func(card):return card.get("enchant","")=="retain" or card.get("grid_keep",false) or card.get("manual_retain",false))
 for card in previous:
  if card.get("enchant","")=="retain" or card.get("grid_keep",false) or card.get("manual_retain",false):
   card.erase("grid_keep")
   card.erase("manual_retain")
   continue
  _discard(state,card,true)
  _discard_relic(state)

func _clean_chill(state:Dictionary,count:int,include_hand:=true) -> void:
 var piles:Array=[state.deck,state.discard]
 if include_hand:piles.push_front(state.hand)
 for pile in piles:
  for i in range(pile.size()-1,-1,-1):
   if count>0 and pile[i].id=="chill":
    pile.remove_at(i)
    count-=1

func _new_threat(state:Dictionary,id:String,arrival:=Sea.NONE) -> void:
 var data:Array=D.THREATS[id]
 var limit:=int(data[2])
 var copies:=0
 for card in state.intent:
  if card.id==id:copies+=1
 if copies>=(1 if id in ["T02","T04","T08","T10","T11","T12"] or (id=="T06" and table_watch()==4) else 2):return
 if state.reserve.count(id)+copies>=2:return
 var tile:=Sea.entry(state.intent,id) if arrival==Sea.NONE else arrival
 if arrival!=Sea.NONE and (not Sea.fits(state.intent,{"id":id},arrival) or state.intent.size()>=D.THREAT_SLOTS):return
 if tile==Sea.NONE or state.intent.size()>=D.THREAT_SLOTS:
  if D.THREATS[id][1]=="主":
   if state.reserve.size()>=D.THREAT_SLOTS:state.reserve.pop_back()
   state.reserve.push_front(id)
  elif state.reserve.size()<D.THREAT_SLOTS:state.reserve.append(id)
  return
 state.threat_serial=int(state.get("threat_serial",0))+1
 var plates:int=Enemy.ARMOR.get(id,0)
 if state.get("mutator","")=="market" and id in Enemy.FLEET:plates+=6
 state.intent.append({"sea_cell":tile,"hull":12 if id=="T40" else (8 if id in ["T09","T20"] else 0),"id":id,"force":limit,"armor":plates,"phase":0,"age":0,"delay":0,"vulnerable":2 if _has(state,"R48") and id in Enemy.FLEET else 0,"serial":state.threat_serial,"march":has_pact(state,"march") and id=="T31","disguised":id=="T43"})
 var spawned:Dictionary=state.intent.back()
 if id=="T44" and not state.hand.is_empty():Tactics.hook(self,state,spawned)
 if id=="T43" and tile in Sea.lit_cells(state):_wake_lit_lane(state,spawned)

func _deploy_reserve(state:Dictionary) -> void:
 while not state.reserve.is_empty() and state.intent.size()<D.THREAT_SLOTS and Sea.entry(state.intent,state.reserve[0])!=Sea.NONE:
  var queued:String=state.reserve.pop_front()
  _new_threat(state,queued)


func _prepare_watch() -> void:
 s.wall_engraved=false
 Extended.begin_battle(s)
 mode="play"
 s.round=0
 s.battle_meld={}
 Tactics.fill_chamber(self,s)
 s.reserve=[]
 s.sea_events=[]
 s.devices={}
 s.fire={}
 s.fog={}
 s.breaker_gain=""
 s.straw_ap=0
 s.biome=DefenseMap.biome(node,table_watch())
 s.terrain=Sea.terrain(int(s.seed)+int(s.watch)*839+(route.floor if route else 0),s.biome)
 s.lightning_cell=Sea.NONE
 s.closure=""
 s.wave_index=0
 s.flood_break=false
 s.sinks_at_battle_start=s.ships_sunk
 s.wave_schedule=_make_waves()
 if route and table_watch()>=2 and node.get("kind","")!="boss":
  s.wave_schedule[-1].append("T43" if table_watch()==2 else "T44")
  if table_watch()==2:s.wave_schedule[0].append("T41")
  if table_watch()==3:s.wave_schedule[0].append("T42")
 if table_watch()==2 and (not route or node.get("kind","")=="boss"):
  s.wave_schedule[0].append_array(["T43","T41"])
 if has_pact(s,"march"):s.wave_schedule[0].append("T31")
 if has_pact(s,"fog"):
  for lane in range(Sea.ROWS):
   for col in range(2):s.fog[Vector2i(col,lane)]=999
 if has_pact(s,"fire"):
  for col in range(Sea.COLS):s.fire[Vector2i(col,1)]=3
 s.next_wave_preview=[]
 s.gate_ready=false
 s.gate_announced=false
 s.reward_rerolled=false
 s.recent_basics=[]
 s.ordered_draws=0
 s.effects_log=[]
 s.resin_used=false
 s.exhausted=[]
 s.weak_guard=0
 s.weak_guard_next=0
 s.eddy_next=false
 s.prepared=false
 s.prepare_next=false
 s.armor_breaks=0
 s.weather=node.get("weather","")
 if s.weather=="moon":s.tide=5
 s.prayer=false
 s.progress_mult=1.0
 s.jack=false
 s.next_repeat=1
 s.grace=0
 s.progress=s.next_flat+(8 if _has(s,"R09") else 0)
 s.next_flat=0
 s.intent=[]
 Grid.setup(self,s)
 Depth.occupy(s)
 if _has(s,"X01"):s.gate=0.0
 s.mobilized=false
 s.warm_count=0
 s.naiwa=false
 s.fog_ships=false
 s.gate_penalty=0
 s.p3=0
 s.first_defense=true
 s.pirate_left=false
 s.deck=s.cards.duplicate(true)
 s.discard=[]
 s.hand=[]
 _scramble(s,s.deck)
 if s.watch==0 and not story:
  for i in range(s.deck.size()):
   if s.deck[i].id=="stone":
    s.deck.append(s.deck.pop_at(i))
    break
 if s.get("mutator","")!="last_stand":
  var recovery:int=(D.RECOVERY[s.watch-1] if s.watch>0 else 0)
  if route:recovery=0 if route.floor==0 else 7+int(difficulty==0)*2
  _lamp(s,recovery+(2 if _has(s,"R10") else 0)+(2 if s.watch>0 and _has(s,"R28") else 0))
 if not route and table_watch()==1:
  s.deck.insert(0,D.card("chill"))
  s.deck.insert(1,D.card("chill"))
 if route and int(s.get("cleared",0))==0 and not story:
  var starters:Array=s.deck.filter(func(card):return card.get("starter",false))
  for card in starters:
   s.deck.erase(card)
   s.deck.append(card)
 if _has(s,"R41"):_light(s,1)
 var first_city_battle:bool=not s.get("city_aided",false)
 s.city_aided=true
 if commander_bond(2) or (route and first_city_battle and _has_city_aid("workshop")):_light(s,1)
 if commander_bond(0) or (route and first_city_battle and _has_city_aid("guard")):_gate(s,6)
 if first_city_battle and commander_bond(0):
  var stake:int=s.deck.find_custom(func(card):return card.id=="lay_stake" and card.upgraded)
  if stake>=0:s.hand.append(s.deck.pop_at(stake))
 if first_city_battle and city_support.get("escort_route","")=="alley":_morale(s,1)
 s.revealed_waves=[]
 if first_city_battle and city_support.get("escort_route","")=="dock":
  for wave in range(s.wave_schedule.size()):
   s.revealed_waves.append(_wave_entries(wave))
 if _has(s,"R52"):_gate(s,6)
 if route and node.kind=="boss":_gate(s,12 if table_watch()==4 else 6)
 _begin_round()

func _make_waves() -> Array:
 var watch:=table_watch()
 if watch==4 and (not route or node.get("kind","")=="boss"):
  return [["T12","T10"],["T12","T06"],["T12","T09"]]
 if (route and node.get("kind","")=="boss") or (not route and watch in [2,3]):
  var boss:String=node.get("boss","T11" if watch==2 else D.PIRATE)
  return [[boss],["T09"],["T01","T05"]]
 if not route:
  return [["T01"],["T01","T09"]] if watch==0 else [["T02"],["T05","T03"]]
 var depth:=route.floor
 if depth==0:return [["T01" if _rand(s,2)==0 else "T03"],["T09","T01"]]
 var pool:Array=D.FORMATIONS.get(node.kind,D.FORMATIONS.battle)
 var formation:Array=pool[_rand(s,pool.size())].duplicate()
 var reserves:=formation.slice(2)
 var patrols:Array=[["T31","T34"],["T32","T36"],["T33","T38"],["T35","T37"],["T39","T40"]]
 var patrol:Array=patrols[_rand(s,patrols.size())]
 reserves.append(("T09" if reserves.is_empty() else "T01") if depth<=2 else patrol[0])
 var waves:Array=[formation.slice(0,2),reserves]
 if node.kind=="elite":waves.append([patrol[1],"T01"])
 return waves

func _plan_wave() -> void:
 var index:int=s.wave_index
 if index>=s.wave_schedule.size():
  s.next_wave_preview=[]
 elif index<s.revealed_waves.size():
  s.next_wave_preview=s.revealed_waves[index].duplicate(true)
 else:s.next_wave_preview=_wave_entries(index)

func _wave_entries(index:int) -> Array:
 var entries:Array=[]
 var lane_order:=[1,2,0,3]
 if index>0:
  _scramble(s,lane_order)
  if s.wave_schedule[index].has("T12"):
   var active:=_find(s,"T12")
   var row:int=s.intent[active].sea_cell.y if active>=0 else 1
   lane_order.erase(row)
   lane_order.push_front(row)
 var wave:Array=s.wave_schedule[index]
 for i in range(wave.size()):
  var id:String=wave[i]
  var moves:Array=D.FLOOD_INTENTS[index] if id=="T12" else D.INTENTS.get(id,[])
  entries.append({"id":id,"row":lane_order[i%Sea.ROWS],"intent":moves[0][1] if not moves.is_empty() else "等待"})
 return entries

func _arrive_wave() -> void:
 var first:bool=s.wave_index==0
 var flood:bool=s.wave_schedule[0].has("T12")
 if flood:
  s.p3=s.wave_index+1
  s.flood_break=false
  _remove_effect(s,"T12",false)
  s.reserve.erase("T12")
  if s.p3==3:
   _progress(s,10*int(s.lights)*(2 if pattern(s).full else 1))
   _light(s,Pattern.slots(columns(s)).size())
   s.effects_log.append({"kind":"phase","label":"破晓 · 全城鱼灯、刻痕齐鸣"})
 for entry in s.next_wave_preview:
  var cell:=Vector2i(0,entry.row)
  var prior:int=s.intent.size()
  _new_threat(s,entry.id,cell)
  if s.intent.size()==prior:
   # Offshore ships hold their announced lane until its entry clears.
   s.wave_waiting.append(entry)
  else:Grid.arrivals(self,s,s.intent[-1],Sea.occupied(s.intent[-1]))
 s.wave_index+=1
 if not first:s.effects_log.append({"kind":"wave","label":"后继敌舰逼近！"})
 _plan_wave()

func _active_hostiles(state:Dictionary) -> bool:
 return state.intent.any(func(foe):return Grid.hostile(foe)) or state.reserve.any(func(id):return D.THREATS[id][1]!="民") or not state.get("wave_waiting",[]).is_empty()

func _forecast() -> void:
 if s.wave_schedule.is_empty():return
 if s.wave_index==0:
  s.wave_waiting=[]
  _plan_wave()
  _arrive_wave()
  return
 var remaining:Array=[]
 for entry in s.wave_waiting:
  var prior:int=s.intent.size()
  _new_threat(s,entry.id,Vector2i(0,entry.row))
  if s.intent.size()==prior:remaining.append(entry)
  else:
   Grid.arrivals(self,s,s.intent[-1],Sea.occupied(s.intent[-1]))
   if not s.effects_log.any(func(beat):return beat.kind=="wave"):s.effects_log.append({"kind":"wave","label":"后继敌舰逼近！"})
 s.wave_waiting=remaining
 if int(s.wave_index)>=s.wave_schedule.size():return
 var due:=1+int(s.wave_index)*2
 if s.wave_index==2 and table_watch() in [2,3]:due=4
 var flood:bool=s.wave_schedule[0].has("T12")
 if flood and story:due=[1,2,4][s.wave_index]
 if s.wave_waiting.is_empty() and (int(s.round)>=due or s.get("flood_break",false) or not _active_hostiles(s)):_arrive_wave()

func _begin_round() -> void:
 Extended.begin_round(self,s)
 opening=[]
 s.ghost_screen=false
 s.escort_bonus=0
 s.effects_log=[]
 s.round+=1
 s.turn_kills=0
 s.bet_used=false
 s.bet_power=false
 s.triggered_bridges=[]
 s.triggered_squares=[]
 s.zhou_draws=0
 _reset_parade(s)
 s.bridge_discount=false
 s.chen_discount=false
 s.bowl_used=false
 s.chart_used=false
 s.turn_leak=0.0
 s.seal_burned_this_round=false
 s.redraw_used=false
 s.weak_guard=s.get("weak_guard_next",0)
 s.weak_guard_next=0
 var starter_energy:=int((int(s.get("cleared",0))==0 if route else first_run and s.watch==0) and s.round==1)
 var last_stand:=int(s.get("mutator","")=="last_stand" and s.round==1)
 s.ap=clampi(int(s.get("straw_ap",0))+3+(int(s.extra_ap) if s.round==1 else 0)+starter_energy+last_stand+int(_has(s,"X01")),0,ap_cap(s))
 s.straw_ap=0
 s.prepared=s.get("prepare_next",false)
 s.prepare_next=false
 for foe in s.intent:
  foe.attack_bonus=foe.get("command_next",0)
  foe.command_next=0
 s.jack=false
 s.wok=0
 s.fire_chain=false
 s.zero_cards=0
 s.progress_mult=1.0
 s.morale_debt=0
 for card in s.hand:
  if card.has("original_cost"):
   card.cost=card.original_cost
   card.erase("original_cost")
  card.erase("turn_discount")
  card.erase("chain_free")
 if s.get("weather","")=="moon":s.tide=5
 s.chains=[0,0,0,0,0]
 s.played=0
 s.fortify=0.0
 s.riposte=0.0
 s.echo=[]
 s.boost=1.0
 s.ship=1.0
 s.burn=false
 s.first_disperse=true
 s.leak_guard=0
 s.congee=false
 s.double=s.keep
 s.keep=false
 _deploy_reserve(s)
 _forecast()
 if s.get("weather","")=="storm":
  s.lightning_cell=Vector2i(_rand(s,Sea.COLS),_rand(s,Sea.ROWS))
 opening.append_array(s.effects_log)
 s.effects_log=[]
 _ward_threats(s)
 var previous:=_visual_snapshot(s)
 if _has(s,"R37") and s.tide>=4:
  Builds.energy(s,1)
  opening.append(_visual_beat("relic",D.name_of("R37"),previous,s))
 for relic in ["R44","R05","egg_meme_yellow_dino"]:
  if not _has(s,relic) or (relic=="R44" and s.round!=1):continue
  previous=_visual_snapshot(s)
  _gate(s,{"R44":8,"R05":4,"egg_meme_yellow_dino":6}[relic])
  opening.append(_visual_beat("relic",D.name_of(relic),previous,s))
 if s.lights>0:
  previous=_visual_snapshot(s)
  _progress(s,int(s.lights)*(10 if s.p3==3 else 2)*(2 if pattern(s).full else 1))
  opening.append(_visual_beat("pattern","鱼灯引渡",previous,s))
 var carried_draw:int=int(s.get("next_turn_draw",0))
 s.next_turn_draw=0
 _draw_hand(s,maxi(0,5+last_stand+carried_draw+(int(s.short_hand)-int(_has(s,"X11") and s.get("cleared_depth",0)>0) if s.round==1 else 0)-s.hand.size()))
 s.drawn=0
 for foe in s.intent:
  if foe.id=="T44" and foe.age==0:Tactics.hook(self,s,foe)
 _trigger_steles()
 opening.append_array(s.effects_log)
 s.effects_log=[]
 if s.get("eddy_next",false) and not s.hand.is_empty():
  var altered:Dictionary=s.hand[_rand(s,s.hand.size())]
  altered.turn_discount=1 if _rand(s,2)==0 else -1
 s.eddy_next=false
 if _has(s,"egg_doubao"):
  var variant_id:String=D.ODD_VARIANTS[_rand(s,D.ODD_VARIANTS.size())]
  if s.hand.size()<hand_cap(s):s.hand.append(D.card(variant_id))
 if s.round==1 and _has(s,"R32") and not s.hand.is_empty() and s.hand.size()<hand_cap(s):
  var copy:Dictionary=s.hand[_rand(s,s.hand.size())].duplicate(true)
  copy["cost"]=0
  copy["temporary"]=true
  copy["free"]=true
  s.hand.append(copy)
 if s.round==1:
  s.extra_ap=0
  s.short_hand=0

func card_cost(state:Dictionary,card:Dictionary) -> int:
 if card.get("free",false) or card.get("chain_free",false):return 0
 if card.id=="chill":return 0 if state.congee else 1
 var cost:int=card.cost-int(state.get("all_discount",0))-int(state.get("next_discount",0))-int(state.get("chen_discount",false))-int(state.get("bridge_discount",false))
 if card.school==0:cost-=int(state.get("mil_discount",0))
 if card.school==3:cost-=int(state.get("boat_discount",0))
 if state.played==0:
  if _active(state,"T05") or (not route and table_watch()==1):cost+=1
  if _has(state,"R01"):cost-=1
  if state.get("prepared",false):cost-=1
 if card.school==3 and state.chains[3]==0 and _has(state,"R08"):cost=0
 return clampi(cost-int(state.congee)-int(card.get("turn_discount",0))-int(card.get("enchant","")=="speed"),0,5)

func requires_target(card:Dictionary) -> bool:
 var f:Dictionary=card.effects
 return card.id in D.Catalog.TARGETS or f.has("scorch") or f.get("special","") in ["horn_shot","powder_fuse","borrow_plate","purify_embers","line_spear","iron_hawser","hot_rivet"] or f.has("disperse") or f.has("delay") or f.has("escort") or f.has("salvage") or f.get("special","")=="steal"

func _disperse(state:Dictionary,index:int,strength:int,bonuses:=true,ignore_armor:=false,ignore_cover:=false,kind:="single") -> bool:
 if index<0 or index>=state.intent.size():return false
 var target:Dictionary=state.intent[index]
 if target.force<=0:return false
 var linked:=Tactics.partner(state,target)
 var gun:bool=_has(state,"X04") and bonuses and kind=="single" and not ignore_armor
 if gun:strength=maxi(0,strength-2)
 if target.id=="T40":
  if ignore_armor or kind in ["area","cross"]:_sea_damage(state,target,strength)
  return false
 if not ignore_armor and kind in ["single","secondary"]:
  if Grid.submerged(state,target):return false
  if not state.get("fog_ignore",false) and Sea.occupied(target).any(func(tile):return Sea.fogged(state,tile)):strength=floori(strength*0.5)
 if kind in ["area","cross"] and target.id=="T35":strength*=2
 if kind=="cross":target.surfaced_round=state.round
 var rebound:=Grid.ship(state,Vector2i(Sea.front(target)+1,target.get("sea_cell",Sea.NONE).y)) if bonuses and not ignore_armor and not ignore_cover and kind=="single" and _has(state,"R57") else {}
 var rebound_power:=floori(strength*0.5)
 if bonuses:
  strength+=3 if _has(state,"R04") else 0
  if _has(state,"R24") and state.first_disperse:
   strength=roundi(strength*1.5)
   state.first_disperse=false
  strength-=2 if _active(state,"T14") else 0
 if not ignore_armor and strength>0:
  var lamps:=Pattern.lane_lights(state.grid,columns(state),target.get("sea_cell",Sea.NONE).y)
  if lamps>0:strength=roundi(strength*(2.0 if lamps>=2 else 1.5))
  strength+=int(target.get("oil_bonus",0))
  if state.get("glow_net",0)>0 and state.devices.get(target.get("sea_cell",Sea.NONE),{}).get("id")=="lay_raft":strength+=int(state.glow_net)
  if state.get("mutator","")=="fire":
   target.scorch=int(target.get("scorch",0))+2
  if target.id=="T42" and kind in ["single","secondary"] and not target.get("collision_open",false) and int(target.get("stun",0))==0:strength=maxi(1,roundi(strength*0.2))
  if target.get("vulnerable",0)>0:strength=roundi(strength*1.5)
  if target.id=="T22":strength=mini(10,strength)
  if not ignore_cover and Enemy.covered(state,index):strength=floori(float(strength)*0.5)
  strength-=_strip_enemy_armor(state,target,strength)
 var damage:=maxi(0,strength)
 if state.get("capture_overkill",false) and damage>int(target.force):
  state.splash_damage.append({"lane":target.sea_cell.y,"amount":damage-int(target.force)})
 target.force-=damage
 if damage>0 and not linked.is_empty() and not state.get("chain_resolving",false):
  state.chain_resolving=true
  _sea_damage(state,linked,roundi(damage*0.8))
  state.erase("chain_resolving")
 if target.force>0:
  _shift_boss(state,target)
  if gun:_sea_push(state,target,Vector2i.LEFT)
  if rebound!=target and Grid.hostile(rebound):Grid.hit(self,state,rebound,rebound_power,"secondary")
  return false
 if state.get("defer_death",false):
  if not state.pending_deaths.any(func(item):return item.target==target):state.pending_deaths.append({"target":target,"rebound":rebound,"power":rebound_power})
  return true
 return _finish_enemy_death(state,target,rebound,rebound_power)

func _finish_enemy_death(state:Dictionary,target:Dictionary,rebound:Dictionary,rebound_power:int) -> bool:
 var index:int=state.intent.find(target)
 if index<0:return true
 var blast:Array=Sea.protected_neighbors(state.intent,index,"blast") if target.id=="T30" else []
 var row:Array=D.THREATS[target.id]
 state.intent.remove_at(index)
 Tactics.return_hook(state,target)
 Tactics.detonate(self,state,target)
 if target.id in Depth.WRECKS and target.has("sea_cell"):
  if not state.has("wreck_log"):state.wreck_log={}
  for at in Sea.occupied(target):state.wreck_log[at]=target.id
 if state.get("commander",-1)==1 and int(target.get("scorch",0))>0:
  for unit in state.intent:
   if Grid.hostile(unit) and Sea.adjacent(target,unit):unit.scorch=int(unit.get("scorch",0))+int(target.scorch)
 if _has(state,"X09") and row[1] in ["敌","主"]:
  _progress(state,3)
  state.tide=mini(5,int(state.tide)+1)
 if row[1] in ["敌","主"] or target.id in ["T01","T13","T18"]:
  state.ships_sunk=int(state.get("ships_sunk",0))+1
  if state.ships_sunk==int(state.get("sinks_at_battle_start",0))+1:
   state.effects_log.append({"kind":"first_sink","label":"首破敌舟！"})
  state.turn_kills=int(state.get("turn_kills",0))+1
  if state.turn_kills==2:
   Builds.energy(state,1)
   state.effects_log.append({"kind":"combo","count":2,"label":"连沉 ×2 · 更漏 +1"})
  elif state.turn_kills==3:
   _draw(state,1)
   _morale(state,2)
   state.effects_log.append({"kind":"combo","count":3,"label":"连沉 ×3 · 抽 1 民心 +2"})
  if state.get("signal_fire",0)>0:_draw(state,1)
 _progress(state,row[8])
 state.bank+=row[9]
 if row[1]=="敌" or target.id==D.PIRATE:
  if _has(state,"R27"):state.bank+=10
  if state.gadgets.size()<3 and _rand(state,100)<(100 if target.id==D.PIRATE else 30):
   state.gadgets.append(_rand(state,D.GADGETS.size()))
 if target.id==D.PIRATE:_return_pirate(state)
 if target.id=="T27":
  for ally in state.intent:
   if ally.id in Enemy.FLEET:ally.weak=maxi(int(ally.get("weak",0)),1)
  if _has(state,"R47"):_morale(state,3)
 if target.id=="T30":
  var origin:Vector2i=target.get("sea_cell",Sea.NONE)
  state.sea_events.append({"kind":"blast","cell":origin,"area":Sea.cells(origin,"blast")})
  var damage:=int(target.get("blast",10))*(2 if _has(state,"R45") else 1)
  var ships:Array=blast.filter(func(ally):return ally.id in Enemy.FLEET)
  state.effects_log.append({"kind":"detonation","label":"火船殉爆" if ships.is_empty() else "连环殉爆 · 真伤 %d"%damage})
  for ally in ships:_disperse(state,state.intent.find(ally),damage,false,true)
  for ally in blast:
   if ally.id=="T40":_sea_damage(state,ally,damage)
 if (D.BOSS_PHASES.has(target.id) or (target.id=="T12" and state.p3==3)) and target.id not in state.boss_ids:
  state.boss_ids.append(target.id)
 if target.id in ["T11","T25"]:
  state.broke_wind=true
  _light(state,3)
 if target.id=="T12" and state.p3==3:state.broke_peak=true
 if rebound!=target and Grid.hostile(rebound):Grid.hit(self,state,rebound,rebound_power,"secondary")
 return true

func _strip_enemy_armor(state:Dictionary,target:Dictionary,damage:int) -> int:
 var armor:int=target.get("armor",0)
 var blocked:=mini(maxi(0,damage),armor)
 if blocked==0:return 0
 target.armor=armor-blocked
 if target.armor==0:
  target.stun=1
  state.armor_breaks=int(state.get("armor_breaks",0))+1
  Builds.energy(state,1+int(_has(state,"X12")))
  if _has(state,"X12"):_gate(state,-3)
  if _has(state,"R46"):_draw(state,2)
  if target.id=="T28":state.effects_log.append({"kind":"detonation","label":"龟甲破裂 · 邻舰掩护解除"})
 return blocked

func _shift_boss(state:Dictionary,target:Dictionary) -> void:
 var id:String=target.id
 if id=="T12" and not target.get("receded",false) and int(target.force)*2<int(D.THREATS[id][2]):
  target.receded=true
  target.vulnerable=maxi(int(target.get("vulnerable",0)),2)
  if state.p3<3:state.flood_break=true
  state.effects_log.append({"kind":"phase","label":"洪峰退半 · 回水露出破绽"})
  return
 if not D.BOSS_PHASES.has(id) or target.get("shifted",false) or int(target.force)*2>=int(D.THREATS[id][2]):return
 target.shifted=true
 target.phase=0
 target.vulnerable=2
 if id==D.PIRATE:
  target.armor=int(target.get("armor",0))+12
  if not state.pirate_hold.is_empty():state.hand.append(state.pirate_hold.pop_front())
 if _has(state,"R53"):_light(state,1)
 state.effects_log.append({"kind":"phase","label":D.BOSS_PHASES[id][0]})

func _escort(state:Dictionary,index:int,scale:=1.0,free:=false) -> bool:
 var fee:=roundi((6+(2 if _active(state,"T10") and state.lights<3 else 0))*scale)
 var passage_fee:=roundi(8*scale)
 if index<0 or index>=state.intent.size():return false
 if state.intent[index].get("disguised",false):
  _lamp(state,-4)
  state.intent.remove_at(index)
  state.effects_log.append({"kind":"pattern","label":"伪装暗哨 · 误救城灯 −4"})
  return true
 if state.intent[index].id!="T09":return false
 if free:pass
 elif int(state.progress)>=passage_fee:_progress(state,-passage_fee)
 elif float(state.lamp)>fee:_lamp(state,-fee)
 else:return false
 state.intent.remove_at(index)
 _progress(state,roundi(25*scale)+_rescue_bonus(state))
 state.bank+=roundi(4*scale)
 state.escorts+=1
 _draw(state,1)
 return true

func _rescue_bonus(state:Dictionary) -> int:
 return int(state.get("escort_bonus",0))+(12 if _has(state,"R50") else 0)

func escort_ship(index:int) -> bool:
 if mode!="play" or not _escort(s,index):return false
 _resolve_player_action()
 return true

func simulate_play(card_idx:int,target_idx:int,cell:=-1,source:=-1,sea_cell:=Sea.NONE,sea_other:=Sea.NONE,choices:Dictionary={}) -> Dictionary:
 if mode!="play" or card_idx<0 or card_idx>=s.hand.size():return {"ok":false,"reason":"这一张牌不在手中。"}
 var next:=s.duplicate(true)
 next.effects_log=[]
 next.sea_events=[]
 next.choice_input=choices.duplicate(true)
 next.erase("choice_request")
 next.pipeline=[0]
 next.defer_draw=true
 next.pending_draw=0
 next.pending_deaths=[]
 var card:Dictionary=next.hand[card_idx]
 if card.id=="signal" and has_pact(next,"fog"):next.fog_ignore=1
 if card.id in D.BASIC and card.id not in next.get("recent_basics",[]):next.recent_basics=next.get("recent_basics",[])+[card.id]
 var cost:=card_cost(next,card)
 if cost>int(next.ap):return {"ok":false,"reason":"更漏不足，可燃灯换一点。"}
 var f:Dictionary=card.effects
 var beats:Array=[]
 if card.school==0 and _has(next,"R30") and next.first_defense:
  f=_scaled(f,1.5)
  next.first_defense=false
  beats.append({"kind":"relic","label":D.name_of("R30")+" ×1.5"})
 if cell>=0 and f.has("light") and (not cell in Pattern.slots(columns(next)) or next.grid[cell]):
  return {"ok":false,"reason":"请选择一格空灯位。"}
 if f.has("move_light"):
  if not Pattern.move_lamp(next.grid,columns(next),source,cell):return {"ok":false,"reason":"先选亮灯，再选空灯位。"}
  if next.get("lamp_traits",{}).has(source):
   next.lamp_traits[cell]=next.lamp_traits[source]
   next.lamp_traits.erase(source)
  _lane_patterns_changed(next,pattern(s))
 var factor:=2 if next.double else 1
 var target:Dictionary={}
 if target_idx>=0 and target_idx<next.intent.size():target=next.intent[target_idx]
 var area:String=f.get("grid",Sea.CARD_RANGES.get(card.id,""))
 if not Sea.inside(sea_cell):
  sea_cell=target.get("sea_cell",Sea.NONE)
  if not Sea.inside(sea_cell) and not area.is_empty() and not next.intent.is_empty():
   sea_cell=next.intent[0].get("sea_cell",Sea.NONE)
 if f.has("grid"):
  var error:=Grid.placement_error(next,card,sea_cell,sea_other)
  if not error.is_empty():return {"ok":false,"reason":error,"sea_area":Sea.aim_cells(sea_cell,area,sea_other)}
 elif area in ["cross","lane"] and Sea.inside(sea_cell):
  var chosen:=Sea.at(next.intent,sea_cell)
  target=next.intent[chosen] if chosen>=0 else {}
 elif requires_target(card) and not _valid_target(f,target):return {"ok":false,"reason":"请选择可以处理的威胁。"}
 var invalid:=Extended.validate(self,next,card,target,sea_cell,cell)
 if not invalid.is_empty():return {"ok":false,"reason":invalid}
 if card.id=="meld_card":
  var meld_err:=Tactics.can_transfer(next.hand,card_idx)
  if not meld_err.is_empty():return {"ok":false,"reason":meld_err}
 var repeat:=int(next.get("next_repeat",1))+int(card.get("enchant","")=="double")
 if card.id=="triple":repeat=1
 next.next_repeat=1
 var power:=1.5 if card.get("enchant","")=="crit" else 1.0
 if next.get("bet_power",false):
  power*=1.5
  next.bet_power=false
 var inscription:String=card.get("wall_trait","")
 if inscription=="lit_double" and Sea.inside(sea_cell) and sea_cell in Sea.lit_cells(next):repeat+=1
 if inscription=="bet_crit" and next.get("bet_used",false):power*=1.8
 if inscription=="tide_read":Tactics.reveal(self,next,1)
 if next.get("prepared",false) and next.played==0:
  power*=1.5
  beats.append({"kind":"enchant","label":"蓄势 ×1.5"})
  next.prepared=false
 var old_breaks:int=next.get("armor_breaks",0)
 next.hand.remove_at(card_idx)
 next.ap-=cost
 next.pipeline.append_array([1,2])
 if f.has("lamp_cost"):_lamp(next,-int(f.lamp_cost))
 next.next_discount=0
 next.bridge_discount=false
 if card.school==0:next.mil_discount=0
 if card.school==3:next.boat_discount=0
 Extended.before(self,next,card)
 var result:Dictionary={}
 var first:Dictionary={}
 var original_pattern:=pattern(next)
 var first_disperse:bool=next.first_disperse
 for i in range(repeat):
  if i>0 and requires_target(card) and not next.intent.has(target):continue
  var draw_before:int=next.pending_draw
  next.defer_death=true
  var previous:=_visual_snapshot(next)
  var prior_events:int=next.sea_events.size()
  next.splash_damage=[]
  next.capture_overkill=inscription=="splash_kill"
  result=_card_effect(next,card,f,factor,target,cell if i==0 else -1,power,sea_cell,sea_other)
  if inscription=="collision_draw" and next.sea_events.slice(prior_events).any(func(event):return event.kind in ["collision","reef"]):
   _draw(next,1)
   Builds.energy(next,1)
  if i>0:next.pending_draw=draw_before
  if i==0 and card.has("grafts"):
   Depth.apply_grafts(self,next,card,sea_cell,target,power)
   beats.append({"kind":"enchant","label":"拓印 · "+Depth.text(card)})
  next.defer_death=false
  next.pipeline.append(6)
  for casualty in next.pending_deaths:_finish_enemy_death(next,casualty.target,casualty.rebound,casualty.power)
  next.pending_deaths=[]
  next.erase("capture_overkill")
  for splash in next.splash_damage:
   for ship in next.intent.duplicate():
    if Grid.hostile(ship) and absi(ship.sea_cell.y-splash.lane)==1:_sea_damage(next,ship,splash.amount)
  next.erase("splash_damage")
  if result.get("escort_failed",false):return {"ok":false,"reason":"护送需要 8 安渡或足够灯火。"}
  if i==0:first=result
  else:
   var name:="双响" if card.get("enchant","")=="double" and i==repeat-1 else "水门三响"
   beats.append(_visual_beat("enchant",name,previous,next))
 if first_disperse and not next.first_disperse and _has(next,"R24"):
  beats.append({"kind":"relic","label":D.name_of("R24")+" ×1.5"})
 if f.has("warm") and _has(next,"R06"):
  beats.append({"kind":"relic","label":D.name_of("R06")+" · 添灯"})
 _lane_patterns_changed(next,original_pattern)
 var new_pattern:=pattern(next)
 var new_shape:bool=new_pattern.full!=original_pattern.full or new_pattern.rows!=original_pattern.rows or new_pattern.pairs!=original_pattern.pairs
 if new_shape and (new_pattern.full or not new_pattern.rows.is_empty() or not new_pattern.pairs.is_empty()):
  beats.append({"kind":"pattern","label":Pattern.caption(new_pattern)})
 next.defer_draw=false
 next.pipeline.append(7)
 _draw(next,int(next.pending_draw))
 for key in ["defer_draw","pending_draw","defer_death","pending_deaths"]:next.erase(key)
 if f.has("derive") and next.hand.size()<hand_cap(next):next.hand.append(D.card(f.derive))
 if card.id=="meld_card":Tactics.transfer(next)
 else:Extended.choices(self,next,card)
 if next.has("choice_request"):
  return {"ok":false,"reason":"请选择牌序或弃牌。","choice":next.choice_request}
 next.erase("choice_input")
 next.pipeline.append(8)
 next.chains[card.school]+=1
 if _has(next,"R12") and next.chains[card.school]==3:
  var previous:=_visual_snapshot(next)
  _progress(next,15)
  beats.append(_visual_beat("relic",D.name_of("R12"),previous,next))
 next.played+=1
 if _has(next,"X03") and next.played%2==0:
  var ordered:Array=Sea.ordered(next.intent).filter(func(unit):return Grid.hostile(unit))
  if not ordered.is_empty():_sea_push(next,ordered[-1],Sea.RIGHT,true)
 if int(next.get("armor_breaks",0))>old_breaks:
  beats.append({"kind":"enchant","label":"破盾！眩晕 · 体力 +1"})
 if f.get("exhaust",false) or card.id in ["oil","chill"]:
  next.exhausted.append(card)
  beats.append({"kind":"enchant","label":"消耗"})
 else:_discard(next,card,false)
 if cost==0:
  if next.get("oar_double",0)>0:Extended.gain(self,next,int(next.oar_double))
  next.zero_cards=int(next.get("zero_cards",0))+1
  if next.zero_cards==3 and _has(next,"R33"):
   next.progress_mult=float(next.get("progress_mult",1.0))*1.5
   beats.append({"kind":"relic","label":D.name_of("R33")+" ×1.5"})
  if next.get("fire_chain",false):
   var options:Array=next.hand.filter(func(item):return card_cost(next,item)>0)
   if not options.is_empty():options[_rand(next,options.size())].chain_free=true
 _ward_threats(next)
 beats.append_array(next.effects_log)
 next.effects_log=[]
 if next.get("weather","")=="moon":next.tide=5
 var retired:bool=not target.is_empty() and not next.intent.has(target)
 var preview_cells:Array=Sea.aim_cells(sea_cell if Sea.inside(sea_cell) else Vector2i.ZERO,"all" if area=="global" else area,sea_other) if not area.is_empty() or Sea.inside(sea_cell) else []
 if card.has("grafts"):
  for effect in next.sea_events:
   for tile in effect.get("area",[]):
    if tile not in preview_cells:preview_cells.append(tile)
 return {"ok":true,"state":next,"retired":retired,"base":result.base,"mult":result.mult,"value":result.value,"cost":cost,
  "progress":int(next.progress)-int(s.progress),"gate":float(next.gate)-float(s.gate),"lamp":float(next.lamp)-float(s.lamp),
  "morale":int(next.morale)-int(s.morale),"patterns":pattern(next),"beats":beats,"first":first,"sea_events":next.sea_events.duplicate(true),"sea_area":preview_cells}

func _card_effect(state:Dictionary,card:Dictionary,source:Dictionary,factor:int,target:Dictionary,cell:int,power:float,sea_cell:=Sea.NONE,sea_other:=Sea.NONE) -> Dictionary:
 match source.get("overhaul",""):
  "peek":Tactics.reveal(self,state,2)
  "invert":
   Tactics.reveal(self,state,1)
   state.chamber.push_back(state.chamber.pop_front())
   state.chamber_seen=maxi(1,int(state.chamber_seen)-1)
   if state.chamber[0]=="thunder":Tactics.pop(self,state)
  "advance":Tactics.pop(self,state)
 var f:=_scaled(source,power) if power!=1.0 else source
 state.pipeline=state.get("pipeline",[])
 state.pipeline.append(3)
 var mult:=morale_mult(state)*float(state.boost)
 var base:=int(f.get("base",0))+int(f.get("chain",0))*int(state.chains[card.school])+int(f.get("light_bonus",0))*int(state.lights)*(2 if pattern(state).full else 1)
 if f.has("warm") and state.legacy=="spatula":base+=2
 base*=factor
 var value:=floori(base*mult+0.00001)
 _progress(state,value+int(f.get("flat",0))*factor)
 _gate(state,int(f.get("gate",0))*factor)
 state.fortify=maxf(state.fortify,minf(30,int(f.get("fortify",0))*factor))
 state.riposte=maxf(state.riposte,float(f.get("riposte",0))*factor)
 state.ship=maxf(state.ship,float(f.get("ship_mult",1)))
 state.tide=clampi(int(state.tide)+int(f.get("tide",0))*factor,0,5)
 _morale(state,int(f.get("morale",0))*factor)
 if f.has("warm"):
  _lamp(state,int(f.warm)*factor+int(_has(state,"R06"))+int(card.id=="bread" and (state.legacy=="shrimp" or state.get("city_shrimp",false))))
  state.warm_count+=1
  if state.warm_count>=2:_remove_effect(state,"T02",false)
 if card.school==1:_lamp(state,int(state.get("wok",0)))
 if f.has("light"):_light(state,int(f.light)*factor,cell)
 if f.has("echo"):state.echo.append(floori(int(f.echo)*factor*mult*(2 if card.school==2 and pattern(state).full else 1)+0.00001))
 if f.has("shortcut") and _active(state,"T05"):
  _remove_effect(state,"T05",false)
  _draw(state,1)
 if f.has("prepare"):state.prepare_next=true
 if f.has("cleanse") or f.has("warm"):_cleanse(state,target,int(f.get("cleanse",1)))
 var target_index:int=state.intent.find(target)
 if target_index>=0:
  if f.has("delay") and D.THREATS[target.id][1]!="主":target.delay=1
  if f.has("disperse") and (card.id!="formation" or not Sea.inside(sea_cell)):_disperse(state,target_index,int(f.disperse)*factor)
  state.pipeline.append(4)
  if state.intent.has(target):
   if source.has("scorch"):target.scorch=int(target.get("scorch",0))+int(source.scorch)*factor
   if source.has("weak"):target.weak=1
  if source.has("vulnerable") and state.intent.has(target):
   target.vulnerable=int(target.get("vulnerable",0))+int(source.vulnerable)*factor
  if f.has("salvage"):
   state.intent.remove_at(target_index)
   _progress(state,6+(6 if state.legacy=="rod" else 0))
   _draw(state,1)
  if f.has("escort") and not _escort(state,target_index):return {"escort_failed":true}
 if card.school==0 and _active(state,"T14"):
  _remove_effect(state,"T14",false)
  Builds.energy(state,1)
 if f.has("energy"):Builds.energy(state,int(f.energy))
 if card.effects.has("v13"):Extended.apply(self,state,card,target,sea_cell,sea_other,cell,power*factor)
 if f.has("warm") and state.get("good_cook",0)>0:Extended.gain(self,state,int(state.good_cook))
 state.pipeline.append(5)
 var draw_count:=int(f.get("draw",0))*factor
 if card.school==3 and state.chains[3]==0 and state.legacy=="chart":draw_count+=1
 if f.has("derive") and not state.get("defer_draw",false) and state.hand.size()<hand_cap(state):state.hand.append(D.card(f.derive))
 if draw_count>0:_draw(state,draw_count)
 if f.has("grid") and not f.has("v13"):Grid.cast(self,state,card,sea_cell,sea_other,power*factor)
 var spatial:=_sea_cast(state,card.id,sea_cell,power*factor,int(f.get("disperse",0))*factor,card.get("upgraded",false))
 if f.has("special") and not spatial:
  if f.special in D.COUNTER_CARDS:Builds.counterplay(self,state,f.special,target,power*factor,card.get("upgraded",false))
  else:Builds.apply(self,state,f.special,target,power*factor,card.get("upgraded",false))
 return {"base":base,"mult":mult,"value":value}

func _valid_target(f:Dictionary,target:Dictionary) -> bool:
 if target.is_empty():return false
 if f.get("v13","")=="rescue_hook":return D.THREATS[target.id][1]=="民"
 if f.has("escort"):return target.id=="T09"
 if f.has("salvage"):return target.id=="T01"
 if f.has("delay"):return D.THREATS[target.id][1]!="主" or f.has("weak")
 return target.force>0 and target.id!="T40"

func play(card_idx:int,target_idx:int,cell:=-1,source:=-1,sea_cell:=Sea.NONE,sea_other:=Sea.NONE,choices:Dictionary={}) -> Dictionary:
 var result:=simulate_play(card_idx,target_idx,cell,source,sea_cell,sea_other,choices)
 if not result.ok:return result
 s=result.state
 last=result
 if s.lamp<=0:_finish("lost","火药舢板的余焰熄灭了最后一盏灯。")
 else:
  var previous:=_visual_snapshot(s)
  var closure:=_battle_closure()
  if not closure.is_empty():
   result.closure=closure
   if closure=="cleared":
    result.beats.append(_visual_beat("boat","海面肃清 · 民船齐渡",previous,s))
    result.progress=int(result.progress)+int(s.progress)-roundi(previous.x)
 return result

func burn(index:int) -> bool:
 if mode!="play" or s.burn or index<0 or index>=s.hand.size() or s.ap>=ap_cap(s):return false
 _discard(s,s.hand.pop_at(index),false)
 _discard_relic(s)
 s.burn=true
 s.ap+=1
 if s.lamp<=0:_finish("lost","弃掉湿寒时，最后一盏灯熄灭。")
 else:_resolve_player_action()
 return true

func clear_vortex() -> bool:
 if mode!="play" or s.ap<=0 or not _active(s,"T05"):return false
 s.ap-=1
 _remove_effect(s,"T05",false)
 _draw(s,1)
 _resolve_player_action()
 return true

func mobilize_cost() -> int:
 return 4 if _has(s,"R23") else 5

func mobilize(option:int) -> bool:
 if mode!="play" or s.mobilized or s.morale<mobilize_cost() or option<0 or option>2:return false
 s.mobilized=true
 if _has(s,"R54"):s.bank+=12
 _morale(s,-mobilize_cost())
 match option:
  0:s.boost=1.4
  1:_gate(s,15)
  2:_lamp(s,5)
 return true

func stamp(index:int,target:int) -> bool:
 if mode!="play" or index not in s.seals or index in s.ruined_seals:return false
 if index==1 and not _valid_target({"disperse":12},s.intent[target] if target>=0 and target<s.intent.size() else {}):return false
 s.seals.erase(index)
 match index:
  0:_lamp(s,3);_morale(s,2)
  1:_disperse(s,target,12,false)
  2:_light(s,2)
  3:_draw(s,3);s.ap=mini(ap_cap(s),int(s.ap)+1)
 if s.lamp<=0:_finish("lost","驱离舢板时，余焰熄了城灯。")
 else:_resolve_player_action()
 return true

func gadget(index:int,target:=-1,card_index:=-1) -> bool:
 if mode!="play" or index<0 or index>=s.gadgets.size():return false
 var item:int=s.gadgets[index]
 if item==7 and (target<0 or target>=s.intent.size() or s.intent[target].force<=0):return false
 if item==8 and (card_index<0 or card_index>=s.hand.size()):return false
 if item==9 and (s.played>0 or s.congee):return false
 s.gadgets.remove_at(index)
 match item:
  0:
   _lamp(s,2)
   for i in range(s.hand.size()-1,-1,-1):
    if s.hand[i].id=="chill":s.hand.remove_at(i)
  1:s.fortify=maxf(s.fortify,12)
  2:_lamp(s,2);_light(s,1)
  3:_lamp(s,3)
  4:_morale(s,3)
  5:_draw(s,2)
  6:s.leak_guard=3
  7:_disperse(s,target,8)
  8:
   _discard(s,s.hand.pop_at(card_index),true)
   _discard_relic(s)
   _progress(s,floori(12*morale_mult(s)*float(s.boost)+0.00001))
  9:s.congee=true
 if s.lamp<=0:_finish("lost","器物未能护住最后一盏灯。")
 else:_resolve_player_action()
 return true

func whale() -> bool:
 if mode!="play" or not _has(s,"egg_deepseek_whale") or s.whale_charges<=0:return false
 s.whale_charges-=1
 s.keep=true
 end_round()
 return true

func impact(gate:float,force:float,pierce:float,snuff:float,spill:=1.0) -> Dictionary:
 var pass_through:=force*pierce
 var blocked:=minf(gate,force*(1.0-pierce))
 return {"blocked":blocked,"loss":(force-pass_through-blocked)*spill+pass_through+snuff}

func threat_intent(card:Dictionary) -> Dictionary:
 return _sea_intent(card,Sea.advance_plan(s.intent,s.devices,s.round))

func _sea_intent(card:Dictionary,advance:Dictionary) -> Dictionary:
 var action:=Enemy.intent(card,s)
 var cell:Vector2i=card.get("sea_cell",Sea.NONE)
 var destination:Vector2i=advance.get(cell,cell)
 if action.action=="skip":return action
 if card.get("disguised",false):return Enemy._act("sail","流民小舟 · 循灯求渡")
 if card.id=="T41":
  return Enemy._act("sail","火桶逼近水门") if destination.x<Sea.GATE_COL else Enemy._act("crash","近门爆桶",0,10)
 if Sea.inside(cell) and card.id in Sea.SHORE_RAM and action.force>0 and destination.x+int(card.id=="T35")<Sea.GATE_COL:
  return {"action":"sail","label":"逼近水门" if destination!=cell else "前路受阻","force":0,"snuff":0,"amount":0}
 if card.id=="T09" and Sea.inside(cell) and (destination!=cell or not card.get("stalled",false)):
  return {"action":"sail","label":"循灯驶向水门","force":0,"snuff":0,"amount":0}
 if card.id=="T38" and destination.x<Sea.GATE_COL:return Enemy._act("sail","疾行抢滩")
 var oil:=0
 if action.action in ["ignite","inferno"]:
  for item in s.hand:oil+=int(item.id=="oil")
  if oil>0:action.label+=" + 油污 %d"%oil
 return action

func _threat_hit(card:Dictionary,action:Dictionary={}) -> Dictionary:
 if action.is_empty():action=threat_intent(card)
 var pierce:=0.0
 if action.action=="pierce":pierce=0.5 if card.id=="T07" else 0.3
 var force:int=action.force
 var snuff:int=action.snuff
 var through:=roundi(force*pierce)
 var block:=mini(roundi(s.gate),force-through)
 var pierce_guard:int=s.get("pierce_guard",0)
 var direct:=maxi(0,through+snuff-pierce_guard) if through+snuff>0 else 0
 var remote_guard:int=s.get("smoke_screen",0) if action.action in ["cannon","ignite","inferno","stone_projectile","pierce"] else 0
 var loss:=maxi(0,force-through-block+direct-int(s.leak_guard)-remote_guard)
 return {"loss":loss,"blocked":block,"force":force,"snuff":snuff}

func _tide_step(pulse:int) -> int:
 return D.TIDE[pulse%4]*(2 if s.get("mutator","")=="tide" else 1)

func tide_forecast() -> Array[int]:
 var levels:Array[int]=[]
 var level:int=s.tide
 if s.get("weather","")=="moon":
  levels.resize(maxi(0,budget()-int(s.round)+1))
  levels.fill(5)
  return levels
 for i in range(maxi(0,budget()-int(s.round)+1)):
  level=clampi(level+_tide_step(int(s.pulse)+i)+(int(s.get("tide_bonus",0)) if i==0 else 0),0,5)
  levels.append(level)
 return levels

func _resolve_threats(log:Array) -> void:
 var summons:Array=[]
 _ward_threats(s)
 _sail_and_drift(s)
 for card in Sea.ordered(s.intent):
  if not s.intent.has(card):continue
  if has_pact(s,"fire"):Grid.fire_arrival(s,card)
  var id:String=card.id
  var action:=_sea_intent(card,{})
  var position:Vector2i=card.get("sea_cell",Sea.NONE)
  if card.id not in ["T01","T09"] or not Sea.inside(position) or position.x==Sea.GATE_COL or (card.id=="T09" and card.get("stalled",false)):card.age+=1
  card.phase=int(card.get("phase",0))+1
  if card.get("stun",0)>0:card.stun-=1
  if card.get("delay",0)>0:card.delay-=1
  if card.get("weak",0)>0:card.weak-=1
  if action.action=="eddy":s.eddy_next=true
  if Tactics.redirect(self,s,card,action):continue
  Enemy.apply(self,s,card,action,summons)
  if action.action=="resupply":Grid.resupply(self,s,card)
  if action.action=="raid":
   if s.bank>=15:s.bank-=15
   else:_trim_lamps(s,maxi(0,int(s.lights)-1))
   s.intent.erase(card)
   continue
  for swing in range(2 if action.action=="double" else 1):
   if Grid.intercept(self,s,card,action):continue
   var hit:=_threat_hit(card,action)
   var blocked:float=hit.blocked
   var loss:float=hit.loss
   if blocked>0 or loss>0:
    _gate(s,-blocked)
    _lamp(s,-loss)
    s.damage+=loss
    log.append({"id":id,"serial":card.get("serial",-1),"blocked":blocked,"loss":loss,"force":int(action.force),"snuff":int(action.snuff)})
    if loss>0.0:log[-1].crisis=_record_loss(D.THREATS[id][0]+" · "+str(action.label),loss)
    if blocked>0:
     s.blocks=int(s.get("blocks",0))+1
     s.battle_blocks=int(s.get("battle_blocks",0))+1
     if s.get("plate_left",0)>0 and not s.intent.is_empty():
      var reflected:=mini(int(blocked),int(s.plate_left))
      s.plate_left-=reflected
      var foes:Array=s.intent.filter(func(t):return Grid.hostile(t))
      foes.sort_custom(func(a,b):return a.get("sea_cell",Sea.NONE).x<b.get("sea_cell",Sea.NONE).x)
      if not foes.is_empty():Extended.damage(self,s,foes[0],reflected)
    if action.force>0 and s.get("ram_bounce",0)>0:Extended.damage(self,s,card,int(s.ram_bounce),true)
    _progress(s,floori(blocked*float(s.riposte)*morale_mult(s)*float(s.boost)+0.00001))
   if s.lamp<=0:return
  var burning:int=card.get("scorch",0)
  if burning>0:
   card.scorch=burning-1
   log.append({"id":id,"serial":card.get("serial",-1),"blocked":0,"loss":0,"scorch":burning})
   _sea_damage(s,card,burning)
  if s.intent.has(card) and card.get("vulnerable",0)>0 and card.get("lantern_round",-1)!=s.round and action.action not in ["recede","squall","inferno","smolder"]:card.vulnerable-=1
  if s.intent.has(card) and (action.action=="crash" or card.age>=D.THREATS[id][6]):
   Tactics.return_hook(s,card)
   if id==D.PIRATE:_pirate_escape()
   s.intent.erase(card)
 for id in summons:
  if s.intent.size()<D.THREAT_SLOTS:_new_threat(s,id)
 if s.get("weather","")=="storm":
  var mark:Vector2i=s.get("lightning_cell",Sea.NONE)
  if Sea.inside(mark):
   var struck:=Grid.ship(s,mark)
   if Grid.hostile(struck):_disperse(s,s.intent.find(struck),10,false,true)
   s.sea_events.append({"kind":"lightning_cell","cell":mark})
  if not _has(s,"R40"):
   _lamp(s,-1)
   s.damage+=1
   log.append({"id":"storm","source":"雷暴天雷","blocked":0.0,"loss":1.0,"storm":true,"crisis":_record_loss("雷暴夜 · 天雷震灯",1.0)})

 Grid.round_devices(self,s)
 Extended.end_round(self,s)

func _ship_field() -> float:
 return (0.7 if _active(s,"T04") else 1.0)*(0.8 if _active(s,"T10") and s.lights<3 else 1.0)

func ship_value(field:=-1.0) -> int:
 if field<0:field=_ship_field()
 if s.fog_ships:field*=0.8
 var tide_mult:=(1.6 if s.get("mutator","")=="tide" else 1.3) if s.tide>=4 else (0.8 if s.tide<=1 else 1.0)
 return floori((6+table_watch())*morale_mult(s)*field*tide_mult*float(s.ship)*float(s.boost)+0.00001)

func _record_loss(label:String,loss:float) -> Dictionary:
 s.loss_sources[label]=float(s.loss_sources.get(label,0.0))+loss
 s.turn_leak+=loss
 var serial:int=s.get("crisis_serial",0)
 s.crisis_serial=serial+1
 # Presentation and casualty selection use a separate deterministic stream.
 var roll:=absi(hash([s.seed,s.watch,s.round,serial,label]))
 var report:={"text":CITY_REPORTS[roll%CITY_REPORTS.size()],"seal":-1,"round":s.round,"loss":loss}
 if s.turn_leak>=4.0 and not s.seal_burned_this_round:
  var candidates:Array=s.seals.filter(func(id):return id not in s.ruined_seals)
  if not candidates.is_empty():
   var id:int=candidates[roll%candidates.size()]
   s.ruined_seals.append(id)
   if DISTRICTS[id] not in s.damaged_districts:s.damaged_districts.append(DISTRICTS[id])
   s.seal_burned_this_round=true
   report.seal=id
   report.text=DISTRICTS[id]+"受火波及，"+D.STAMPS[id]+"暂无法驰援！"
 s.city_reports.append(report)
 if s.city_reports.size()>24:s.city_reports.pop_front()
 return report

func end_round() -> Dictionary:
 if mode!="play":return {}
 resolving_round=true
 s.rounds_total+=1
 var closure:=""
 var log:Array=[]
 var round_beats:Array=[]
 var old_lamp:float=s.lamp
 var old_morale:int=s.morale
 var before:int=s.progress
 if s.tide>=4 and not _has(s,"R25"):_gate(s,-2)
 for amount in s.echo:
  var previous:=_visual_snapshot(s)
  _progress(s,amount)
  round_beats.append(_visual_beat("pattern","水镜回响",previous,s))
 var field:=_ship_field()
 s.effects_log=[]
 s.sea_events=[]
 _changing_watch(s)
 Tactics.pop(self,s,1,true)
 _resolve_threats(log)
 var movement:Array=s.sea_events.duplicate(true)
 round_beats.append_array(s.effects_log)
 s.effects_log=[]
 var ship:=ship_value(field) if s.lamp>0 else 0
 if s.lamp<=0:
  var cause:String="穿堂风"
  if not log.is_empty():
   cause=str(log[-1].get("source","")) if log[-1].has("source") else (D.THREATS[log[-1].id][0] if D.THREATS.has(log[-1].id) else "雷暴天雷")
  _finish("lost",cause+"熄了最后一盏灯。")
 else:
  var previous:=_visual_snapshot(s)
  _progress(s,ship)
  round_beats.append(_visual_beat("boat","民船过门",previous,s))
  if s.get("prayer",false):
   var dark_cells:=Pattern.slots(columns(s)).filter(func(cell):return not s.grid[cell])
   if not dark_cells.is_empty():_light(s,1,dark_cells[_rand(s,dark_cells.size())])
  previous=_visual_snapshot(s)
  _pattern_rewards(s)
  if _visual_snapshot(s)!=previous:
   round_beats.append(_visual_beat("pattern",Pattern.caption(pattern(s)),previous,s))
  _morale(s,-int(s.get("morale_debt",0)))
  if not _has(s,"R11") and not s.get("no_decay",false):_morale(s,-2 if _has(s,"egg_meme_yellow_dino") else -1)
  var carry_gate:=maxf(maxf(float(s.fortify),float(s.get("permanent_fortify",0))),float(s.gate)*0.5 if _has(s,"R02") else 0)
  if not s.get("jack",false):s.gate=minf(float(s.gate),minf(30,carry_gate))
  if s.get("clear_gate",false):s.gate=0
  s.tide=5 if s.get("weather","")=="moon" else clampi(int(s.tide)+_tide_step(s.pulse)+int(s.get("tide_bonus",0)),0,5)
  s.tide_bonus=0
  s.pulse+=1
  if not s.keep:_discard_hand(s)
  else:
   for card in s.hand:card.erase("manual_retain")
  if s.lamp<=0:
   _finish("lost","湿寒留在手里，熄了最后一盏灯。")
  else:
   var before_closure:=_visual_snapshot(s)
   closure=_battle_closure()
   if closure=="cleared":round_beats.append(_visual_beat("boat","海面肃清 · 民船齐渡",before_closure,s))
  if mode=="play" and s.round>=budget():
   if s.progress>=goal() and _gate_unlocked() and not has_pact(s,"stand"):closure=_complete_battle("evacuated")
   elif s.grace>=2:
    _finish("lost","两次更漏催逼后，仍有民船留在水上。")
   else:
    s.grace+=1
    _lamp(s,-4)
    s.morale=floori(int(s.morale)*0.8)
    if s.lamp<=0:_finish("lost","更漏催逼耗尽余灯。")
  if mode=="play":
   for card in s.hand:card.erase("grid_keep")
   s.sea_events=[]
   _begin_round()
   movement.append_array(s.sea_events)
   round_beats.append_array(opening)
   closure=_battle_closure()
 resolving_round=false
 last={"hits":log,"ship":ship,"lamp_before":old_lamp,"morale_before":old_morale,"progress_before":before,"round":true,"beats":round_beats,"sea_events":movement}
 if not closure.is_empty():last.closure=closure
 return last

func _resolve_player_action() -> void:
 if mode!="play":return
 if s.lamp<=0.0:_finish("lost","最后一盏城灯熄了。")
 else:_battle_closure()

func _gate_unlocked() -> bool:
 if s.wave_schedule.is_empty() or D.THREATS[s.wave_schedule[0][0]][1]!="主":return true
 var boss:String=s.wave_schedule[0][0]
 if boss=="T12" and s.get("broke_peak",false):return true
 if boss!="T12" and boss in s.boss_ids:return true
 return int(s.wave_index)>=s.wave_schedule.size() and not s.get("wave_waiting",[]).any(func(entry):return entry.id==boss)

func can_seal_gate() -> bool:
 return mode=="play" and not has_pact(s,"stand") and not resolving_round and s.get("gate_ready",false) and s.progress>=goal() and _gate_unlocked()

func seal_gate_now() -> bool:
 if not can_seal_gate():return false
 last={"closure":_complete_battle("evacuated")}
 return true

func _battle_closure() -> String:
 if mode!="play" or s.lamp<=0.0:return ""
 s.gate_ready=int(s.progress)>=goal() and not has_pact(s,"stand")
 if s.gate_ready and not s.get("gate_announced",false):
  s.gate_announced=true
 if int(s.wave_index)>=s.wave_schedule.size() and not _active_hostiles(s):
  return _complete_battle("cleared")
 return ""

func _complete_battle(closure:String) -> String:
 var baseline:int=s.bank
 Depth.pack(s)
 if closure=="cleared":
  s.progress=maxi(int(s.progress),goal())
  s.bank+=30
 s.closure=closure
 s.total+=s.progress
 s.bank+=(int(s.progress)-goal())/2
 s.cleared_depth=route.floor+1 if route else int(s.watch)+1
 if route:
  s.cleared=int(s.get("cleared",0))+1
  var award:=55*(2 if _has(s,"R38") else 1) if node.kind=="elite" else 22
  s.bank+=award*(2 if node.get("modifier","")=="bounty" else 1)
 s.bank+=roundi(maxi(0,int(s.bank)-baseline)*pact_stars()*0.05)
 _breaker_drop()
 if (route and route.floor==9) or (not route and s.watch+1==max_watches):_finish("won","鱼灯照过河心，天亮了。",true)
 else:
  mode="reward" if s.ransom.is_empty() else "ransom"
  _offer_rewards()
 return closure

func _offer_rewards() -> void:
 rewards=RewardRules.card_offers(s.cards,s.closure=="cleared",[],func(size):return _rand(s,size))
 if s.get("mutator","")=="forge":rewards[0].enchant=_roll_enchant()
 if route and node.get("modifier","")=="stele_page":
  var keepsake:=D.card(rewards[2].id)
  keepsake.enchant=_roll_enchant()
  _add_card(s,keepsake)
 if route and node.kind=="elite":
  _gain_relic(_rare_relic())
  var prize:=D.card(rewards[2].id,true)
  prize.enchant=_roll_enchant()
  _add_card(s,prize)
 if not route:
  var events:=D.EVENTS.keys().filter(func(id):return not story or int(id.substr(1))<10 or id=="E20")
  event_id=events[_rand(s,events.size())]

func can_reroll_reward() -> bool:
 return mode=="reward" and not s.get("reward_rerolled",false) and s.bank>=10

func reroll_reward() -> bool:
 if not can_reroll_reward():return false
 var prior:Array=rewards.map(func(prize):return prize.id)
 s.bank-=10
 s.reward_rerolled=true
 rewards=RewardRules.card_offers(s.cards,s.closure=="cleared",prior,func(size):return _rand(s,size))
 if s.get("mutator","")=="forge":rewards[0].enchant=_roll_enchant()
 return true

func _relic_choice(pool:Array) -> String:
 var roll:=_rand(s,100)
 var rarity:=1 if roll<60 else (3 if roll<92 else 6)
 var candidates:=pool.filter(func(id):return D.RELICS[id][2]==rarity)
 if candidates.is_empty():candidates=pool
 return candidates[_rand(s,candidates.size())]

func skip_reward() -> bool:
 if mode!="reward":return false
 if route:_next_watch()
 else:mode="event"
 return true

func pick_reward(choice:int) -> bool:
 if mode not in ["reward","shop"] or choice<0 or choice>=rewards.size():return false
 var was_shop:=mode=="shop"
 var prize:Dictionary=rewards[choice]
 if prize.kind=="gadget" and s.gadgets.size()>=3:return false
 if prize.get("price",0)>0 and not _pay(prize.price):return false
 match prize.kind:
  "card":
   var card:=D.card(prize.id,prize.get("upgraded",false))
   if prize.has("enchant"):card.enchant=prize.enchant
   _add_card(s,card)
  "relic":_gain_relic(prize.id)
  "cull":
   var uid:int=prize.get("uid",-1)
   if uid>=0:
    for i in range(s.cards.size()):
     if s.cards[i].get("uid",-2)==uid:
      s.cards.remove_at(i)
      break
   else:
    for i in range(s.cards.size()-1,-1,-1):
     if s.cards[i].id=="chill":s.cards.remove_at(i)
    _lamp(s,4)
  "gadget":
   if s.gadgets.size()>=3:return false
   if was_shop and not prize.has("price") and not shop_prepaid and not _pay(D.GADGET_PRICES[int(prize.id)]):return false
   s.gadgets.append(int(prize.id))
  _:_lamp(s,4)
 if was_shop and market_stall:
  rewards.remove_at(choice)
  if rewards.is_empty():mode="market";market_stall=false
 elif was_shop or route:_next_watch()
 else:mode="event"
 return true

func _gain_relic(id:String) -> void:
 if id not in s.relics:
  s.relics.append(id)
  if id.begins_with("egg_"):used_oddities.append(id)

func _give_seal(id:int) -> void:
 if id not in s.seals and id not in s.ruined_seals:s.seals.append(id)

func _pay(cost:int) -> bool:
 if s.bank<cost:return false
 s.bank-=cost
 return true

func _shop(kind:String,prepaid:=false) -> void:
 rewards=[]
 shop_prepaid=prepaid
 market_stall=false
 match kind:
  "card":
   var cards:Array=D.CARDS.keys().filter(func(id):return id not in ["chill","oil"] and (not story or not D.SPECIAL_NOTES.has(id)))
   for id in RewardRules.shop_cards(cards,func(size):return _rand(s,size)):rewards.append({"kind":"card","id":id})
  "gadget":
   for i in range(D.GADGETS.size()):rewards.append({"kind":"gadget","id":i})
  "relic":
   var pool:=relic_pool.filter(func(id):return id not in s.relics and not id.begins_with("egg_"))
   _scramble(s,pool)
   for id in pool.slice(0,3):rewards.append({"kind":"relic","id":id})
  "cull":
   for card in s.cards:rewards.append({"kind":"cull","id":card.name,"uid":card.uid})
 mode="shop"

func choose_event(choice:int) -> bool:
 if mode!="event" or choice<0 or choice>2:return false
 match event_id:
  "E01":
   if choice==2 and (s.gadgets.size()>=3 or not _pay(60)):return false
   _lamp(s,7 if choice==1 else 4)
   if choice==0:_clean_chill(s,2);_give_seal(0)
   if choice==1:s.extra_ap=-1
   if choice==2:s.gadgets.append(0)
  "E02":
   if choice==0:s.windbreak=true
   if choice==1:s.windbreak=true;_lamp(s,-3)
   if choice==2:_light(s,2);_give_seal(2)
  "E03":
   if choice==0:s.bank+=80
   elif _rand(s,10)<(5 if choice==1 else 3):
    _lamp(s,-6)
    for i in range(3):_add_card(s,D.card("chill"))
   else:
    var rare:=relic_pool.filter(func(id):return D.RELICS[id][2]==6)
    _gain_relic(rare[_rand(s,rare.size())])
  "E04":
   if choice==0:s.next_flat+=12
   if choice==1:_gain_relic("R01");s.short_hand=-5
   if choice==2:
    if s.inscriptions<2:return false
    _gain_relic("R03")
  "E05":
   if choice==1:_morale(s,-3);s.bank+=40
   else:
    _lamp(s,-2)
    _morale(s,4)
    if choice==2:s.next_flat+=8
    _give_seal(0)
  "E06":
   if (choice==1 and s.gadgets.size()>=3) or (choice==2 and s.cards.size()<=5) or not _pay([60,0,50][choice]):return false
   _shop(["card","gadget","cull"][choice])
   return true
  "E07":
   if choice==0:s.extra_ap=1;_give_seal(3)
   if choice==1:s.bank=int(s.bank)*2 if _rand(s,2)==0 else 0
   if choice==2:
    if s.gadgets.size()>=3 or not _pay(100):return false
    _shop("gadget",true)
    return true
  "E08":
   if choice==0:s.next_flat+=20;_morale(s,2)
   if choice==1:_morale(s,6);s.bank=0
   if choice==2:_add_card(s,D.card("winch",true))
  "E09":
   if choice==2 and not _pay(70):return false
   _add_card(s,D.card("signal",false,choice+1))
   if choice==0:_give_seal(1)
  "E10":
   if choice==0:s.bank+=22
   elif choice==2:_lamp(s,4)
   elif _rand(s,2)==0:_gain_relic(_rare_relic())
   else:_ambush();return true
  "E11":
   if choice==0:_light(s,2)
   elif choice==1:
    if s.gadgets.size()>=3 or not _pay(18):return false
    s.gadgets.append(_rand(s,D.GADGETS.size()))
   else:_morale(s,5)
  "E12":
   if choice==0:mode="workshop";node_task="enchant";return true
   if choice==1:_lamp(s,4)
   if choice==2:
    if not _pay(25):return false
    _gain_relic(_rare_relic())
  "E13":
   if choice==0:s.next_flat+=20
   if choice==1:_ambush();return true
   if choice==2:s.extra_ap=1
  "E14":
   if choice==0:s.bank+=30
   if choice==1:_morale(s,6)
   if choice==2:
    if not _pay(13):return false
    _lamp(s,8)
  "E15":
   if choice==0:
    var ids:=D.SPECIAL_NOTES.keys()
    var found:=D.card(ids[_rand(s,ids.size())])
    found.enchant=_roll_enchant()
    _add_card(s,found)
   if choice==1:_lamp(s,3);s.short_hand=-1
   if choice==2:
    if not _pay(20):return false
    _gain_relic(_rare_relic())
  "E20":
   if choice==0:_morale(s,2)
   if choice==1:s.event_bonus=true
   if choice==2:
    if not _pay(50):return false
    _morale(s,4)
  _:
   if not _city_event(choice):return false
 _next_watch()
 return true

func _city_event(choice:int) -> bool:
 var offers:Dictionary={
  "E21":[[18,0,"R50"],[0,2,"common_shout"],["morale",4]],
  "E22":[[22,0,"R48"],[0,2,"line_spear"],["next",12]],
  "E23":[[0,3,"R53"],[0,0,"paired_watch"],["morale",3]],
  "E24":[[16,0,"R49"],[0,2,"purify_embers"],["ap",1]],
  "E25":[["heal",8,14],[0,2,"R51"],["mend",3]],
  "E26":[[20,0,"R54"],[0,2,"tailwind_sails"],["next",18]],
  "E27":[[23,0,"R46"],[0,3,"iron_hawser"],["heal",4]],
  "E28":[[21,0,"R47"],[0,3,"horn_shot"],["next",15]],
 }
 if not offers.has(event_id):return false
 var offer:Array=offers[event_id][choice]
 if offer[0] is int:
  if float(s.lamp)<=offer[1] or (event_id=="E23" and choice==1 and s.lights==0) or not _pay(offer[0]):return false
  _lamp(s,-int(offer[1]))
  if event_id=="E23" and choice==1:_trim_lamps(s,int(s.lights)-1,true)
  if D.RELICS.has(offer[2]):_gain_relic(offer[2])
  else:_add_card(s,D.card(offer[2]))
 else:
  match offer[0]:
   "morale":_morale(s,offer[1])
   "next":s.next_flat+=offer[1]
   "ap":s.extra_ap+=offer[1]
   "heal":
    if offer.size()>2 and not _pay(offer[2]):return false
    _lamp(s,offer[1])
   "mend":_morale(s,offer[1]);_lamp(s,2)
 return true

func skip_event() -> bool:
 if mode not in ["event","shop","workshop","camp","market"]:return false
 if mode=="shop" and market_stall:mode="market";market_stall=false;return true
 _next_watch()
 return true

func _next_watch() -> void:
 if s.lamp<=0:_finish("lost","更间奇遇耗尽了灯火。");return
 if route:
  s.cleared_depth=maxi(s.cleared_depth,route.floor+1)
  mode="map";node_task="";return
 s.watch+=1
 _prepare_watch()

func can_retreat() -> bool:
 if route:return int(s.get("cleared",0))>0 or (mode=="play" and int(s.progress)*2>=goal())
 return s.watch>0 or (mode in ["reward","event","shop","ransom"]) or int(s.progress)*2>=goal()

func retreat(force_story:=false) -> bool:
 if mode=="ending":return false
 if can_retreat() or (force_story and story):
  _finish("retreat","门关了。人都还在。",mode!="play" if route else mode in ["reward","event","shop","ransom"])
 else:
  _finish("exit","这一次，只来得及听一更风声。")
 return true

func _finish(result:String,reason:String,banked:=false) -> void:
 var eligible:=can_retreat()
 mode="ending"
 var cause:=""
 for label in s.loss_sources:
  if cause.is_empty() or s.loss_sources[label]>s.loss_sources[cause]:cause=label
 var saved_total:int=int(s.total)+(0 if banked else int(s.progress))
 var score:=saved_total+floori(float(s.lamp)*5)+maxi(0,budget()-int(s.round))*2
 for id in s.relics:score+=int(D.RELICS[id][2])
 var brave:=float(s.lamp)<=3 and result=="won"
 if brave:score=floori(score*1.15)
 if result=="lost":score=floori(score*0.4)
 if result=="retreat":score=floori(saved_total*1.2)
 var grade:="传世" if score>=2400 else ("甲" if score>=1800 else ("乙" if score>=1200 else "丙"))
 var coins:int={"传世":400,"甲":260,"乙":150,"丙":80}[grade]
 var retreat_relic:=""
 if result=="retreat":
  coins=floori(coins*(1.0 if _has(s,"R31") else (0.4 if s.watch+1==max_watches and not story and s.p3==3 else 0.6))*(1.2 if s.event_bonus else 1.0))
  if eligible:retreat_relic=relic_pool[_rand(s,relic_pool.size())]
  else:coins=0
  grade="守成"
 if result=="exit":
  coins=0
  score=0
  grade="离开"
 outcome={"result":result,"reason":reason,"grade":grade,"score":score,"total":saved_total,"watch":int(s.watch)+1,
  "coins":coins,"goodwill":(6 if result=="won" else (3 if result=="retreat" and eligible else 0)),"difficulty":difficulty,
  "pact_stars":pact_stars(),"pacts":s.get("pacts",[]).duplicate(),"commander":s.get("commander",-1),"grafts_made":s.get("grafts_made",0),"true_ending":result=="won" and not story and pact_stars()>=8,
  "city_crisis":{"districts":s.damaged_districts.duplicate(),"reports":s.city_reports.duplicate(true),"ruined_seals":s.ruined_seals.duplicate(),"lamps_saved":maxi(0,roundi(s.lamp))},
  "lamps_max":s.max_lamp,"grafted_cards":s.get("grafted_cards",[]).duplicate(),
  "rounds":s.rounds_total,"ships_sunk":s.ships_sunk,"loss_cause":cause,"closure":s.closure,
  "steles":s.steles.map(func(card):return card.id),"pirate":s.pirate_defeated,"story":story,"brave":brave,"escorts":s.escorts,"wind":s.broke_wind,"peak":s.broke_peak,"reward_relic":retreat_relic,"world_effects":_world_effects(result=="retreat")}

func _world_effects(abandoned:bool) -> Dictionary:
 var sites:Array=[]
 if route:
  for depth in range(route.layers.size()):
   for point in route.layers[depth]:
    if point.visited:sites.append({"id":point.id,"name":point.title,"layer":depth+1})
 return {"boss_ids":s.boss_ids.duplicate(),"highest_cleared_layer":s.cleared_depth,"abandoned":abandoned,
  "visited_sites":sites,"steles":s.steles.map(func(card):return card.id)}


# Presentation records are separate from simulation state and never influence a rule.
func _visual_snapshot(state:Dictionary) -> Vector4:
 return Vector4(state.progress,state.gate,state.lamp,state.ap)

func _visual_beat(kind:String,label:String,before:Vector4,state:Dictionary) -> Dictionary:
 var diff:=_visual_snapshot(state)-before
 return {"kind":kind,"label":label,"progress":roundi(diff.x),"gate":roundi(diff.y),"lamp":roundi(diff.z),"ap":roundi(diff.w)}


func _sea_cast(state:Dictionary,id:String,center:Vector2i,scale:float,damage:int,upgraded:=false) -> bool:
 if not Sea.inside(center):return false
 match id:
  "gate_cannon":
   var charge:=roundi(float(state.gate)*2*scale)
   state.gate=0
   _sea_cross(state,center,charge)
   return true
  "salvo":
   Builds.energy(state,_sea_cross(state,center,floori((11 if upgraded else 8)*scale),floori(5*scale)))
   return true
  "formation":
   _sea_cross(state,center,damage)
   return true
  "release","reverse","rope","rapid":_sea_lane(state,center.y)
 return false

func _sea_cross(state:Dictionary,center:Vector2i,damage:int,neighbor:=-1) -> int:
 if damage<=0:return 0
 var area:=Sea.cells(center,"cross")
 state.sea_events.append({"kind":"cross","cell":center,"area":area})
 var strengths:Dictionary={}
 for point in area:strengths[point]=damage if point==center else (neighbor if neighbor>=0 else roundi(damage*0.6))
 return Grid.hit_area(self,state,strengths,"cross")

func _sea_lane(state:Dictionary,lane:int) -> void:
 # Resolve from the offshore edge, so a boat moved by the same wave is not hit twice.
 for column in range(Sea.COLS):
  var origin:=Vector2i(column,lane)
  var index:=Sea.at(state.intent,origin)
  if index>=0 and D.THREATS[state.intent[index].id][1]!="民" and state.intent[index].force>0:
   _sea_push(state,state.intent[index],-Sea.RIGHT)

func _sea_push(state:Dictionary,foe:Dictionary,direction:Vector2i,sailing:=false,extra:=0) -> String:
 if not state.intent.has(foe):return "blocked"
 var origin:Vector2i=foe.get("sea_cell",Sea.NONE)
 var goal:=origin+direction
 var old:=Sea.occupied(foe)
 var entered:=Sea.occupied(foe,goal).filter(func(point):return point not in old)
 if not Sea.inside(goal) or Sea.occupied(foe,goal).any(func(point):return not Sea.inside(point)):return "blocked"
 for tile in entered:
  var other:=Grid.ship(state,tile)
  if other.is_empty() or other==foe:continue
  if sailing:return "blocked"
  state.sea_events.append({"kind":"collision","from":origin,"cell":tile})
  _impact_commander(state)
  if _has(state,"X08"):_gate(state,-1)
  Tactics.collision(self,state,other)
  if foe.id=="T41":Tactics.detonate(self,state,foe)
  var damage:=(14 if _has(state,"R59") else 6)+extra+4*int(_has(state,"X08"))
  _sea_damage(state,other,damage)
  _sea_damage(state,foe,damage)
  return "collision"
 if Grid.stake(self,state,foe,goal):return "blocked"
 foe.sea_cell=goal
 state.sea_events.append({"kind":"advance" if sailing else "push","from":origin,"cell":goal,"serial":foe.get("serial",-1)})
 if not sailing and entered.any(func(tile):return state.terrain.get(tile,{}).get("kind")=="reef"):
  _impact_commander(state)
  Tactics.collision(self,state,foe)
  _strip_enemy_armor(state,foe,6)
  state.sea_events.append({"kind":"reef","cell":goal,"from":origin,"serial":foe.get("serial",-1)})
  _sea_damage(state,foe,22 if _has(state,"R58") else 14)
 if state.intent.has(foe):_sea_arrival(state,foe,entered)
 var linked:=Tactics.partner(state,foe)
 if not sailing and not linked.is_empty() and not state.get("chain_resolving",false):
  state.chain_resolving=true
  _sea_push(state,linked,direction)
  state.erase("chain_resolving")
 return "moved"

func _sea_damage(state:Dictionary,foe:Dictionary,amount:int) -> void:
 var index:int=state.intent.find(foe)
 if index<0:return
 if foe.id in ["T09","T20","T40"]:
  var hp:int=foe.get("hull",8)-amount
  foe.hull=maxi(0,hp)
  if foe.id=="T40":foe.force=foe.hull
  if hp<=0:
   _morale(state,-2)
   state.intent.remove_at(index)
 else:_disperse(state,index,amount,false,true)

func _sea_arrival(state:Dictionary,foe:Dictionary,entered:Array=[]) -> void:
 var cell:Vector2i=foe.sea_cell
 if foe.get("disguised",false):
  if cell in Sea.lit_cells(state):_wake_lit_lane(state,foe)
  elif cell.x==Sea.GATE_COL:
   _lamp(state,-4)
   state.intent.erase(foe)
   state.effects_log.append({"kind":"pattern","label":"伪装暗哨入闸 · 城灯 −4"})
   return
 Grid.arrivals(self,state,foe,entered)
 if not state.intent.has(foe):return
 if foe.id=="T40" and cell.x==Sea.GATE_COL:
  var before:=_visual_snapshot(state)
  var stock:=relic_pool.filter(func(id):return not id.begins_with("egg_") and not id in state.relics)
  _progress(state,65+(20 if _has(state,"R63") else 0))
  if not stock.is_empty():state.relics.append(stock[_rand(state,stock.size())])
  state.escorts+=1
  state.intent.erase(foe)
  state.effects_log.append(_visual_beat("boat","商舟安返 · 送上谢礼",before,state))
  state.sea_events.append({"kind":"escort","cell":cell})
  return
 if foe.id=="T34" and cell.x>=3:
  foe.vulnerable=maxi(2,int(foe.get("vulnerable",0)))
  foe.lantern_round=state.round
 var lit:=Sea.occupied(foe).any(func(tile):return tile in Sea.lit_cells(state))
 if foe.id=="T09" and (cell.x==Sea.GATE_COL or lit):
  var before:=_visual_snapshot(state)
  if _escort(state,state.intent.find(foe),1.0,true):
   state.effects_log.append(_visual_beat("boat","灯下民舟过门" if lit else "民舟抵闸",before,state))
   state.sea_events.append({"kind":"escort","cell":cell})


func _wake_lit_lane(state:Dictionary,foe:Dictionary) -> void:
 if not foe.get("disguised",false):return
 foe.disguised=false
 foe.stun=maxi(1,int(foe.get("stun",0)))
 foe.vulnerable=int(foe.get("vulnerable",0))+1
 foe.lantern_round=state.round
 state.effects_log.append({"kind":"pattern","label":"鱼灯照破伪装"})

func can_engrave() -> bool:
 return mode=="reward" and not s.get("wall_engraved",false) and not s.cards.is_empty()

func engraving_options() -> Array:
 var offers:Array=Tactics.INSCRIPTIONS.keys()
 _scramble({"seed":int(s.seed)+int(s.rounds_total)*7919},offers)
 return offers.slice(0,3)

func engrave(index:int,option:int) -> bool:
 if not can_engrave() or index<0 or index>=s.cards.size() or option<0 or option>=3:return false
 s.cards[index].wall_trait=engraving_options()[option]
 s.wall_engraved=true
 return true

func wager(choice:int) -> bool:
 if mode!="play" or not Tactics.bet(self,s,choice):return false
 _resolve_player_action()
 return true

func _changing_watch(state:Dictionary) -> void:
 if table_watch()==1 or (table_watch()==2 and _active(state,"T11")):
  _trim_lamps(state,maxi(0,int(state.lights)-1))
  state.effects_log.append({"kind":"pattern","label":"穿巷风门 · 吹灯、轻舟横漂"})
  for foe in Sea.ordered(state.intent):
   if Grid.hostile(foe) and foe.force<=18:_sea_push(state,foe,Vector2i.DOWN if foe.sea_cell.y<Sea.ROWS-1 else Vector2i.UP,true)
 elif table_watch()==3 and (_active(state,D.PIRATE) or _active(state,"T24")) and int(state.round)%2==0:
  Tactics.reveal(self,state,1)
  if state.chamber.size()>1:state.chamber[1]="surge"
  state.effects_log.append({"kind":"pattern","label":"黑帆篡潮 · 后续潮信改为急潮"})
 elif table_watch()==4:
  state.effects_log.append({"kind":"pattern","label":"百年洪峰 · 海面向水门平移"})
  var reefs:=Tactics.shift_water(state,1)
  if reefs>0:
   var block:=minf(float(state.gate),float(reefs*6))
   _gate(state,-block)
   _lamp(state,-maxf(0.0,float(reefs*6)-block))
  for foe in Sea.ordered(state.intent):
   if foe.has("sea_cell"):_sea_push(state,foe,Sea.RIGHT,true)

func _sail_and_drift(state:Dictionary) -> void:
 state.grid_end_move=true
 for foe in Sea.ordered(state.intent):
  if not foe.has("sea_cell") or not state.intent.has(foe):continue
  var moved:=false
  var steps:=Sea.sail_steps(foe,state.round)
  if Grid.hostile(foe) and (state.get("no_advance",false) or (state.get("anchor_lanes",{}).has(foe.sea_cell.y) and (int(state.round)-int(state.anchor_lanes[foe.sea_cell.y]))%2==0)):steps=0
  for step in range(steps):
   var origin:Vector2i=foe.sea_cell
   var goal:=Sea.sail_target(state.intent,state.devices,foe,state.round)
   if _sea_push(state,foe,goal-origin,true)!="moved":break
   moved=true
   if foe.id=="T37":state.fog[origin]=int(state.round)+2
   if not state.intent.has(foe) or foe.get("delay",0)>0:break
   if foe.id=="T39":
    for neighbor in [Vector2i.UP,Vector2i.DOWN]:
     var adjacent:=Grid.ship(state,foe.sea_cell+neighbor)
     if not adjacent.is_empty():_sea_push(state,adjacent,-neighbor)
  foe.stalled=not moved
  if not moved and foe.id in ["T09","T40"] and state.intent.has(foe):_sea_arrival(state,foe)
 if has_pact(state,"whirl"):
  for tile in state.terrain:
   if state.terrain[tile].kind=="current":
    var vector:Vector2i=state.terrain[tile].dir
    state.terrain[tile].dir=Vector2i(-vector.y,vector.x)
 var drifting:Array=state.intent.filter(func(foe):return Sea.occupied(foe).any(func(point):return state.terrain.get(point,{}).get("kind")=="current"))
 for foe in drifting:
  if not state.intent.has(foe):continue
  for point in Sea.occupied(foe):
   if state.terrain.get(point,{}).get("kind")!="current":continue
   foe.surfaced_round=state.round
   _sea_push(state,foe,state.terrain[point].dir,true)
   break
 state.erase("grid_end_move")

func unavailable_reason(card:Dictionary) -> String:
 if card_cost(s,card)>int(s.ap):return "更漏不足"
 if card.id=="last_light" and s.lamp>5:return "需灯火 ≤5"
 if requires_target(card):
  var found:=false
  for foe in s.intent:
   if _valid_target(card.effects,foe) and Extended.validate(self,s,card,foe,foe.get("sea_cell",Sea.NONE),-1).is_empty():found=true;break
  if not found:return "当前没有合法目标"
 if card.effects.get("grid","") in ["deploy","empty","adjacent","device_move"]:
  var found:=false
  for point in Sea.cells(Vector2i.ZERO,"all"):
   if card.effects.grid=="adjacent":
    if Grid.empty_water(s,point) and Grid.empty_water(s,point+Sea.RIGHT):found=true;break
   elif Grid.empty_water(s,point):found=true;break
  if not found:return "没有合法空格"
  if card.effects.grid=="device_move" and s.devices.is_empty():return "场上没有装置"
 if card.id=="mine_link" and not s.devices.values().any(func(d):return d.get("id","")=="lay_mine"):return "场上没有浮水火雷"
 if card.id=="meld_card":
  var meld_err:=Tactics.can_transfer(s.hand,s.hand.find(card))
  if not meld_err.is_empty():return meld_err
 if card.id=="mirror_lamp":
  for pos in Pattern.slots(columns(s)):
   if Pattern.opposite(pos)>=0 and s.grid[pos] and not s.grid[Pattern.opposite(pos)]:return ""
  return "没有可复制到镜像位的灯"
 return ""
