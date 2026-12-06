extends RefCounted
## v13 domain effects. Mutates only the transaction copy supplied by the engine.
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const Builds=preload("res://scripts/ancient/night_watch/nw_builds.gd")
const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const Catalog=preload("res://scripts/ancient/night_watch/nw_card_catalog.gd")
const TURN_KEYS:=["no_advance","ram_bounce","plate_left","signal_fire","good_cook","smoke_screen","long_lamp","echo_chain","glow_net","no_draw","no_decay","extra_pattern","oar_double","fog_ignore","all_discount","mil_discount","boat_discount","next_discount","gate_extra","clear_gate","inspect_wave"]
static func begin_battle(s:Dictionary) -> void:
 s.anchor_lanes={};s.permanent_fortify=0;s.pierce_guard=0;s.battle_blocks=0;s.battle_escorts=int(s.escorts)
 s.lamp_traits={};s.fire_strength={};s.delayed_warm=0
static func begin_round(r,s:Dictionary) -> void:
 for key in TURN_KEYS:s[key]=0
 r._lamp(s,int(s.get("delayed_warm",0)))
 s.delayed_warm=0
 for foe in s.intent:foe.erase("oil_bonus")
static func validate(r,s:Dictionary,c:Dictionary,t:Dictionary,tile:Vector2i,lamp:int) -> String:
 if c.id=="last_light" and s.lamp>5:return "需灯火 ≤5。"
 if c.id=="stone_drop" and t.get("sea_cell",Sea.NONE).x==Sea.GATE_COL:return "落石不能瞄准门前列。"
 if c.id=="salvage_crew" and t.get("id","") not in ["T01","T17"]:return "需要漂流浮木。"
 if c.id=="rescue_hook" and (t.is_empty() or r.D.THREATS[t.id][1]!="民"):return "请选择中立民船。"
 if c.id in ["armor_pick","borrow_plate"] and t.get("siphon_round",-1)==s.round:return "此目标本回合已削甲转盾。"
 if c.id in Catalog.LAMPS:
  if lamp not in Pattern.slots(r.columns(s)):return "请选择灯阵格。"
  if c.id=="mirror_lamp" and (Pattern.opposite(lamp)<0 or not s.grid[lamp] or s.grid[Pattern.opposite(lamp)]):return "请选择镜像位为空的亮灯。"
  if c.id in ["beacon","fire_fish","heritage_lamp"] and s.grid[lamp]:return "请选择空灯位。"
 return ""
static func gain(r,s:Dictionary,n:int) -> void:
 r._progress(s,floori(n*r.morale_mult(s)*float(s.boost)))
static func damage(r,s:Dictionary,t:Dictionary,n:int,truth:=false,kind:="single") -> void:
 if not Grid.hostile(t) or not s.intent.has(t):return
 r._disperse(s,s.intent.find(t),n,true,truth,false,kind)
static func front(s:Dictionary,lane:int) -> Dictionary:
 for foe in Sea.ordered(s.intent):
  if Grid.hostile(foe) and foe.get("sea_cell",Sea.NONE).y==lane:return foe
 return {}
static func siphon(r,s:Dictionary,t:Dictionary,n:int) -> void:
 if t.is_empty() or t.get("siphon_round",-1)==s.round:return
 t.siphon_round=s.round
 r._gate(s,r._strip_enemy_armor(s,t,n))
static func before(r,s:Dictionary,c:Dictionary) -> void:
 match c.effects.get("v13",""):
  "signal_fire":s.signal_fire=1
  "fog_runner":s.fog_ignore=1
static func apply(r,s:Dictionary,c:Dictionary,t:Dictionary,tile:Vector2i,other:Vector2i,lamp:int,power:float) -> void:
 var f:Dictionary=c.effects
 var id:String=f.get("v13","")
 var amount:=floori(float(f.get("amount",0))*power)
 var hit:=floori(float(f.get("damage",0))*power)
 match id:
  "stake_wall","stake_line":
   var points:Array=[tile,other] if id=="stake_wall" else Sea.cells(tile,"column")
   for point in points:
    if not Grid.empty_water(s,point):continue
    Grid.deploy(s,"lay_stake",point)
    var hp:=int(f.hp)
    s.devices[point].merge({"hp":hp,"max_hp":hp,"reflect":5 if id=="stake_wall" else 4,"wear":8 if id=="stake_wall" else 6},true)
  "ram_bounce":s.ram_bounce=6
  "arrow_slit","crossfire","net_cast":
   var zone:=Sea.cells(tile,"lane" if id=="arrow_slit" else "cross")
   var enhanced:bool=s.devices.keys().any(func(p):return p.y==tile.y and s.devices[p].id=="lay_stake") if id=="arrow_slit" else t.get("weak",0)>0
   for foe in s.intent.duplicate():
    if not Grid.hostile(foe):continue
    if not Sea.occupied(foe).any(func(p):return p in zone):continue
    if id=="net_cast":foe.weak=maxi(int(foe.get("weak",0)),1)
    else:damage(r,s,foe,hit+(floori(3*power) if id=="arrow_slit" and enhanced else (floori(2*power) if id=="crossfire" and enhanced and foe!=t else 0)),false,"cross" if id=="crossfire" else "area")
   s.sea_events.append({"kind":"cross","cell":tile,"area":zone})
  "sluice_drop":s.no_advance=1
  "iron_wedge":s.gate_extra=int(s.get("gate_extra",0))+12;s.permanent_fortify=maxi(int(s.get("permanent_fortify",0)),12)
  "wall_repair":r._gate(s,amount+3*mini(5,s.devices.values().filter(func(d):return d.id=="lay_stake").size()))
  "watch_bell":s.inspect_wave=1;s.mil_discount=1
  "bulwark":r._gate(s,amount+mini(15,int(s.get("battle_blocks",0))))
  "anchor_chain":s.anchor_lanes[tile.y]=s.round
  "powder_keg","guard_post","lantern_boat":
   if Grid.empty_water(s,tile):
    Grid.deploy(s,"lay_raft" if id=="lantern_boat" else id,tile)
    if f.has("hp"):s.devices[tile].hp=f.hp;s.devices[tile].max_hp=f.hp
  "riposte_plate":s.plate_left=10
  "double_gate":s.permanent_fortify=maxi(int(s.get("permanent_fortify",0)),20);s.jack=true
  "repair":
   for d in s.devices.values():d.hp=d.max_hp
  "morale_wall":r._gate(s,amount+mini(20,floori(s.morale/5.0)*2))
  "armor_pick":siphon(r,s,t,amount)
  "night_drill":r._draw(s,4 if s.played==0 else 2);Builds.energy(s,int(s.played==0))
  "gate_sheen":s.pierce_guard=maxi(int(s.get("pierce_guard",0)),2)
  "last_stand":r._gate(s,amount*int(s.ap));s.clear_gate=1
  "festival":s.progress_mult=float(s.get("progress_mult",1.0))*1.2
  "good_cook":s.good_cook=5
  "oil_splash":t.oil_bonus=3
  "fire_wall":
   var area:=Sea.cells(tile,"column")
   for p in area:s.fire[p]=2+int("R60" in s.relics);s.fire_strength[p]=5
   for foe in s.intent:
    if Sea.occupied(foe).any(func(p):return p in area):Grid.fire_arrival(s,foe)
   s.sea_events.append({"kind":"ignite","cell":tile,"area":area})
  "ash_field":
   var n:=mini(9,s.fire.size())*3
   s.fire.clear();s.fire_strength.clear()
   for foe in s.intent.duplicate():damage(r,s,foe,floori(n*power),false,"area")
  "calm":s.no_decay=1
  "widow_food":r._lamp(s,amount*(2 if s.lamp<8 else 1));r._cleanse(s,t,1)
  "salt_fish":s.delayed_warm=int(s.get("delayed_warm",0))+1;r._cleanse(s,t,1)
  "burn_boat":
   if not s.intent.has(t) or int(t.get("force",0))<=0:r._morale(s,2)
  "smoke_screen":s.smoke_screen=3
  "hot_wine":s.next_discount=1
  "pot_luck":r._lamp(s,clampi(floori(s.morale*float(f.ratio)*power),2,12))
  "sparks":
   var foes:Array=s.intent.filter(func(foe):return Grid.hostile(foe))
   for i in range(mini(3,foes.size())):damage(r,s,foes.pop_at(r._rand(s,foes.size())),hit,false,"area")
  "oil_feed":s.extra_pattern=1
  "cheer":s.no_draw=1
  "banner":gain(r,s,amount*maxi(0,int(s.escorts)-int(s.get("battle_escorts",0))))
  "lamp_row":
   if lamp<0 or lamp not in Pattern.slots(r.columns(s)):return
   var row:=Pattern.side(lamp)
   var full:=true
   for col in Sea.ROWS:full=full and s.grid[Pattern.COLUMNS[row][col]]
   if full:gain(r,s,15)
   else:
    for col in Sea.ROWS:
     if not s.grid[Pattern.COLUMNS[row][col]]:r._light(s,1,Pattern.COLUMNS[row][col])
  "lamp_column":
   if lamp<0 or lamp not in Pattern.slots(r.columns(s)):return
   for pos in [Pattern.COLUMNS[0][Pattern.lane(lamp)],Pattern.COLUMNS[1][Pattern.lane(lamp)]]:
    if not s.grid[pos]:r._light(s,1,pos)
  "mirror_lamp":
   if lamp<0 or Pattern.opposite(lamp)<0:return
   r._light(s,1,Pattern.opposite(lamp))
  "lamp_wave":
   for pos in Pattern.slots(r.columns(s)):
    if s.grid[pos]:damage(r,s,front(s,Pattern.lane(pos)),hit,false,"support")
  "glow_net":s.glow_net=3
  "fog_burn":
   for point in s.fog:
    damage(r,s,Grid.ship(s,point),floori(2*power),false,"area")
   s.fog.clear()
  "long_lamp":s.long_lamp=1
  "echo_chain":s.echo_chain=4
  "beacon","fire_fish","heritage_lamp":
   if lamp<0 or lamp not in Pattern.slots(r.columns(s)):return
   if not s.grid[lamp]:r._light(s,1,lamp);s.lamp_traits[lamp]=id
  "tide_lamp":gain(r,s,floori(float(f.high)*power) if s.tide>=4 else amount)
  "dark_pact":
   var n:int=s.lights
   r._trim_lamps(s,0,true)
   n-=int(s.lights)
   for foe in s.intent.duplicate():damage(r,s,foe,hit*n,false,"area")
  "moon_lamp":gain(r,s,floori(float(f.high)*power) if s.lights>=6 else amount)
  "lamp_toll":s.bank+=mini(10,int(s.lights)*2)
  "lamp_shield":r._gate(s,amount*int(s.lights))
  "pattern_snap":r._pattern_rewards(s);r._pattern_rewards(s)
  "harpoon","tow_line","ram_prow","storm_sail":
   for i in range(2 if id in ["tow_line","ram_prow"] else 1):
    if not s.intent.has(t):break
    r._sea_push(s,t,Sea.RIGHT if id=="harpoon" else -Sea.RIGHT,false,2 if id=="ram_prow" and not "R59" in s.relics else 0)
  "salvage_crew":
   if not t.is_empty() and s.intent.has(t) and t.get("id","")=="T05":s.intent.erase(t);gain(r,s,amount);r._draw(s,1)
  "current_ride":s.boat_discount=1
  "wave_rider":r._draw(s,3 if s.tide>=4 else 2)
  "ferry_call":
   var opts:Array=[]
   for lane in Sea.ROWS:
    if Sea.at(s.intent,Vector2i(0,lane))<0:opts.append(Vector2i(0,lane))
   if not opts.is_empty():r._new_threat(s,"T09" if r._rand(s,2)==0 else "T40",opts[r._rand(s,opts.size())])
  "oar_double":s.oar_double=3
  "anchor_up":
   var foes:Array=s.intent.filter(func(foe):return Grid.hostile(foe))
   foes.sort_custom(func(a,b):return a.get("sea_cell",Sea.NONE).x<b.get("sea_cell",Sea.NONE).x)
   for i in range(mini(3,foes.size())):damage(r,s,foes[i],hit,false,"area")
  "island_hop":
   if s.devices.has(tile) and Grid.empty_water(s,other):s.devices[other]=s.devices[tile];s.devices.erase(tile);s.sea_events.append({"kind":"deploy","cell":other})
  "trade_wind":s.all_discount=1
  "rescue_hook":
   var tid:String=t.get("id","")
   if tid=="T09":r._escort(s,s.intent.find(t),1.0,true)
   elif tid=="T40":r._sea_arrival(s,t,[Vector2i(Sea.GATE_COL,t.sea_cell.y)]);t.sea_cell.x=Sea.GATE_COL;r._sea_arrival(s,t)
   elif tid=="T20" and s.intent.has(t):s.intent.erase(t);gain(r,s,45);s.bank+=30;s.escorts+=1;r._draw(s,1)
  "deep_dive":damage(r,s,t,hit,true)
  "river_map":
   var cards:Array=[]
   for i in range(mini(5,s.deck.size())):cards.append(s.deck[-1-i])
   var order:Array=s.get("choice_input",{}).get("order",[])
   if order.size()!=cards.size() or order.any(func(i):return not i is int or i<0 or i>=cards.size()) or _unique(order)!=order.size():
    s.choice_request={"kind":"order","cards":cards.duplicate(true),"count":cards.size(),"label":"河图 · 按下次抽取顺序排顶"}
   else:
    for i in range(order.size()):s.deck[s.deck.size()-1-i]=cards[order[i]]
    s.ordered_draws=order.size()
  "long_pole":
   if t.get("id","") in ["T01","T17"]:gain(r,s,10)
  "night_watch":r._draw(s,2 if s.hand.size()<=2 else 1)
  "pray":
   var outcome:int=r._rand(s,4)
   var scale:float=power*(1.5 if c.upgraded else 1.0)
   match outcome:
    0:r._lamp(s,floori(2*scale))
    1:r._morale(s,floori(2*scale))
    2:r._draw(s,maxi(1,floori(scale)))
    3:r._gate(s,floori(6*scale))
  "flare":s.inspect_next=true
  "windfall":s.bank+=amount
static func _unique(a:Array) -> int:
 var keys:Dictionary={}
 for v in a:keys[v]=true
 return keys.size()
static func choices(r,s:Dictionary,c:Dictionary) -> void:
 var count:=mini(int(c.effects.get("choose_discard",0)),s.hand.size())
 var swap:bool=c.id=="shell_game"
 if swap:count=mini(1,s.hand.size())
 if count==0:return
 var indices:Array=s.get("choice_input",{}).get("discard",[])
 if indices.size()!=count or _unique(indices)!=count or indices.any(func(i):return not i is int or i<0 or i>=s.hand.size()):
  s.choice_request={"kind":"swap" if swap else "discard","cards":s.hand.duplicate(true),"count":count,"label":"选择交换费用的手牌" if swap else "选弃 %d 张 · 主动弃湿寒不扣灯"%count}
  return
 if swap:
  var target:Dictionary=s.hand[indices[0]]
  var old:int=target.cost
  target.original_cost=old;target.cost=c.cost
  c.original_cost=c.cost;c.cost=old
  return
 indices=indices.duplicate();indices.sort();indices.reverse()
 for i in indices:
  var discarded:Dictionary=s.hand.pop_at(i)
  r._discard(s,discarded,false)
  if c.id=="row_swap" and discarded.school==3:r._draw(s,1)
static func end_round(r,s:Dictionary) -> void:
 if s.get("long_lamp",0)>0:r._lamp(s,int(s.lights))
 if s.get("extra_pattern",0)>0:r._pattern_rewards(s)
 for pos in s.get("lamp_traits",{}).keys():
  if not s.grid[pos]:s.lamp_traits.erase(pos);continue
  match s.lamp_traits[pos]:
   "heritage_lamp":r._lamp(s,2)
   "beacon":
    for foe in s.intent.duplicate():damage(r,s,foe,3,false,"area")
   "fire_fish":damage(r,s,front(s,Pattern.lane(pos)),4,false,"support")

