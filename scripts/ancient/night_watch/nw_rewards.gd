extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Life=preload("res://scripts/ancient/life_loop.gd")
const World=preload("res://scripts/ancient/night_watch/nw_world.gd")
const KEY:="night_watch"
const COMMANDER_IDS:=["general","axiu","chen","zhou"]
const DISTRICTS:=["阿秀麦饼摊","水门值房","南街竹灯铺","西埠船行"]

static func carry(state) -> Dictionary:
 var life:Dictionary=state.life_loop()
 var memory:Dictionary=state.ancient_trace(KEY,{})
 var eligible:Array=state.ancient_trace("fishing_oddities",{}).keys()
 for id in life.items:
  if id.begins_with("egg_") and not id in eligible:eligible.append(id)
 var support:=World.city_support(state)
 var seals:Array=[]
 for name in support.gifts:
  var index:=["axiu","shen","anan","zhou"].find(name)
  if index>=0 and not index in seals:seals.append(index)
 if not 2 in seals and state.ancient_trace("bamboo_frame",{})!={}:seals.append(2)
 if seals.is_empty() and int(life.goodwill)>=2:seals.append(0)
 if seals.size()<2 and int(life.goodwill)>=6 and not 3 in seals:seals.append(3)
 return {"city_support":support,"first":memory.is_empty(),"legacy":D.legacy_options(state),"oddities":eligible,"morale":mini(2,int(life.goodwill)/4),
  "seals":seals.slice(0,2),"inscriptions":memory.get("inscriptions",[]).size(),"upgrade":{
   "bread":state.ancient_trace("hearth_fire_lit",false) or life.upgrades.has("spatula"),
   "ribs":not state.ancient_trace("bamboo_frame",{}).is_empty(),
   "rope":state.facts.get("rope",false) or life.upgrades.has("rod"),
   "signal":state.facts.get("guard",false)}}

static func settle(state,outcome:Dictionary,used:Array) -> bool:
 if outcome.result=="exit":return true
 var previous:Dictionary=state.ancient_trace(KEY,{"runs":0,"wins":0,"inscriptions":[],"oddities":[],"earned":[]}).duplicate(true)
 var life:Dictionary=state.life_loop().duplicate(true)
 var original:Dictionary=state.traces.duplicate(true)
 var summary:=outcome.duplicate(true)
 var effects:Dictionary=summary.get("world_effects",{"abandoned":outcome.result=="retreat"})
 effects.merge(_battle_fields(summary),true)
 summary["world_effects"]=effects
 previous["runs"]=mini(Life.LIMIT,int(previous.runs)+1)
 previous["last"]=summary
 var category:=str(outcome.difficulty)
 if outcome.story:
  previous["story"]=summary.duplicate(true)
  if outcome.result=="lost":previous["story"]["result"]="retreat"
 else:
  var records:Dictionary=previous.get("best",{})
  if not records.has(category) or records[category].score<summary.score:records[category]=summary.duplicate(true)
  previous["best"]=records
  if outcome.result=="won":
   previous["wins"]=mini(Life.LIMIT,int(previous.wins)+1)
   if summary.score>previous.get("victory",{}).get("score",-1):
    previous["victory"]=summary.duplicate(true)
 var normalized_ins:Array=[]
 for item in previous.inscriptions:
  var mapped:String="嘉靖三十八年守夜记" if str(item)=="嘉靖三十七年水门记" else str(item)
  if mapped not in normalized_ins:normalized_ins.append(mapped)
 previous.inscriptions=normalized_ins
 if outcome.result=="retreat" and not "全员撤入内城" in previous.inscriptions:previous.inscriptions.append("全员撤入内城")
 if (outcome.peak or outcome.grade in ["乙","甲","传世"]) and not "嘉靖三十八年守夜记" in previous.inscriptions:
  previous.inscriptions.append("嘉靖三十八年守夜记")
 if outcome.wind and not "风门碎作三盏灯" in previous.inscriptions:previous.inscriptions.append("风门碎作三盏灯")
 if outcome.result=="won" and not outcome.story:
  var stars:int=outcome.get("pact_stars",0)
  for tier in [[2,"X02","雾开千帆"],[5,"X08","孤潮共守"],[8,"X12","永昌不灭 · 五更真结局"]]:
   if stars<tier[0]:continue
   if tier[1] not in previous.earned:previous.earned.append(tier[1])
   if tier[2] not in previous.inscriptions:previous.inscriptions.append(tier[2])
  if outcome.get("true_ending",false):
   previous["true_ending"]=summary.duplicate(true)
 effects=effects.duplicate(true)
 var older:Dictionary=previous.get("world_effects",{})
 effects["last_cleared_layer"]=effects.get("highest_cleared_layer",0)
 effects["highest_cleared_layer"]=maxi(effects.last_cleared_layer,older.get("highest_cleared_layer",0))
 effects["inscriptions"]=previous.inscriptions.duplicate()
 effects["honors"]=older.get("honors",[]).duplicate()
 if outcome.result=="won" and not outcome.story and not "守夜勋记" in effects.honors:effects.honors.append("守夜勋记")
 previous["world_effects"]=effects
 if not outcome.reward_relic.is_empty() and not outcome.reward_relic in previous.earned:previous.earned.append(outcome.reward_relic)
 for id in used:
  if not id in previous.oddities:previous.oddities.append(id)
 life["coins"]=mini(Life.LIMIT,int(life.coins)+int(outcome.coins))
 life["goodwill"]=mini(Life.LIMIT,int(life.goodwill)+int(outcome.goodwill))
 if state.set_ancient_trace(KEY,previous) and state.set_ancient_trace(Life.KEY,life):return true
 state.traces=original
 return false

static func _battle_fields(summary:Dictionary) -> Dictionary:
 var index:=clampi(int(summary.get("commander",-1)),0,COMMANDER_IDS.size()-1)
 var archive:Dictionary=summary.get("world_effects",{})
 var crisis:Dictionary=summary.get("city_crisis",{})
 var burnt:Array=[]
 # Older results recorded every fire. The remaining seals tell us which were never repaired.
 for seal in crisis.get("ruined_seals",[]):
  if int(seal) in range(DISTRICTS.size()) and not DISTRICTS[int(seal)] in burnt:
   burnt.append(DISTRICTS[int(seal)])
 var kept:=maxi(0,int(crisis.get("lamps_saved",0)))
 var limit:=maxi(kept,int(summary.get("lamps_max",0)))
 if not summary.has("lamps_max"):limit=0
 var fields:={
  "commander_id":COMMANDER_IDS[index],"commander_name":D.COMMANDERS[index][0],
  "result":summary.get("result",""),"closure":summary.get("closure",""),
  "pact_stars":clampi(int(summary.get("pact_stars",0)),0,12),
  "true_ending":summary.get("true_ending",false),
  "lamps_kept":kept,"lamps_max":limit,"burnt_districts":burnt,
  "grafted_cards":summary.get("grafted_cards",[]).duplicate(),"ships_sunk":int(summary.get("ships_sunk",0)),
 }
 for key in fields:
  if archive.has(key) and key!="commander_name":fields[key]=archive[key]
 if fields.commander_id in COMMANDER_IDS:
  fields["commander_name"]=D.COMMANDERS[COMMANDER_IDS.find(fields.commander_id)][0]
 return fields

static func history(state) -> Dictionary:
 var memory:Dictionary=state.ancient_trace(KEY,{})
 var effects:Dictionary=memory.get("world_effects",{}).duplicate(true)
 var summary:Dictionary=memory.get("last",memory.get("story",memory.get("victory",{})))
 if summary.is_empty() and not effects.has("result"):return {}
 effects.merge(_battle_fields(summary))
 return effects

static func eight_star_history(state) -> Dictionary:
 var current:=history(state)
 if current.get("true_ending",false):return current
 var record:Dictionary=state.ancient_trace(KEY,{}).get("true_ending",{})
 return _battle_fields(record) if not record.is_empty() else {}

static func story_text(state) -> String:
 var memory:Dictionary=state.ancient_trace(KEY,{})
 var story:Dictionary=memory.get("story",{})
 if story.get("result","")=="won":return "水门守至破晓，鱼灯引舟入闸。"
 if story.get("result","")=="retreat":return "门关了。人都还在。"
 return ""

static func valid(data:Variant) -> bool:
 if not data is Dictionary:return false
 for counter in ["runs","wins"]:
  if not _count(data.get(counter)):return false
 if data.wins>data.runs:return false
 for field in ["inscriptions","oddities","earned"]:
  if not data.get(field) is Array:return false
  var entries:Array=data[field]
  for name in entries:
   if field=="inscriptions" and name not in ["全员撤入内城","嘉靖三十八年守夜记","嘉靖三十七年水门记","风门碎作三盏灯","雾开千帆","孤潮共守","永昌不灭 · 五更真结局"]:return false
   if field=="oddities" and (not D.RELICS.has(name) or not name.begins_with("egg_")):return false
   if field=="earned" and not D.RELICS.has(name):return false
 var best:Variant=data.get("best",{})
 if not best is Dictionary:return false
 for rank in best:
  if rank not in ["0","1","2"] or not _summary(best[rank]):return false
 for field in ["last","story","victory"]:
  if data.has(field) and not _summary(data[field]):return false
 if data.has("world_effects") and not _effects(data.world_effects):return false
 if data.has("true_ending") and (not _summary(data.true_ending) or not data.true_ending.get("true_ending",false)):return false
 if data.has("victory") and (data.victory.result!="won" or data.victory.story):return false
 return true

static func _summary(summary:Variant) -> bool:
 if not summary is Dictionary or summary.get("result") not in ["won","retreat","lost"]:return false
 if summary.get("grade") not in ["丙","乙","甲","传世","守成"]:return false
 for field in ["score","total","watch","coins","goodwill","difficulty","escorts"]:
  if not _count(summary.get(field)):return false
 if summary.watch<1 or summary.watch>5 or summary.difficulty>2:return false
 for field in ["story","brave","wind","peak"]:
  if not summary.get(field) is bool:return false
 if summary.has("pirate") and not summary.pirate is bool:return false
 if summary.has("steles"):
  var steles:Variant=summary.steles
  if not steles is Array or steles.size()>4:return false
  for id in steles:
   if not D.CARDS.has(id):return false
 if summary.has("world_effects") and not _effects(summary.world_effects):return false
 return summary.get("reason") is String and summary.get("reward_relic") is String

static func _effects(effects:Variant) -> bool:
 if not effects is Dictionary or not effects.get("abandoned") is bool:return false
 for field in ["highest_cleared_layer","last_cleared_layer"]:
  if not _count(effects.get(field,0)) or effects.get(field,0)>10:return false
 for field in ["boss_ids","visited_sites","steles","inscriptions","honors"]:
  if not effects.get(field,[]) is Array:return false
 for boss in effects.get("boss_ids",[]):
  if boss not in ["T11","T25","T15","T24","T12"]:return false
 for item in effects.get("visited_sites",[]):
  if not item is Dictionary or not item.get("id") is String or not item.get("name") is String:return false
  if not _count(item.get("layer")) or item.layer<1 or item.layer>10:return false
 for id in effects.get("steles",[]):
  if not D.CARDS.has(id):return false
 for line in effects.get("inscriptions",[]):
  if not line is String:return false
 for medal in effects.get("honors",[]):
  if medal!="守夜勋记":return false
 if effects.has("commander_id") and effects.commander_id not in COMMANDER_IDS:return false
 if effects.has("commander_name") and not effects.commander_name is String:return false
 if effects.has("result") and effects.result not in ["won","retreat","lost"]:return false
 if effects.has("closure") and effects.closure not in ["cleared","evacuated",""]:return false
 if effects.has("true_ending") and not effects.true_ending is bool:return false
 for field in ["pact_stars","lamps_kept","lamps_max","ships_sunk"]:
  if not _count(effects.get(field,0)):return false
 if effects.get("pact_stars",0)>12:return false
 for field in ["burnt_districts","grafted_cards"]:
  if not effects.get(field,[]) is Array:return false
  for value in effects.get(field,[]):
   if not value is String:return false
 return true

static func _count(value:Variant) -> bool:
 return (value is int or value is float) and is_finite(float(value)) and value>=0 and value<=Life.LIMIT and floorf(float(value))==float(value)

static func feature(id:String) -> bool:
 return id not in D.BASIC and id not in ["chill","oil"]

static func dominant_school(cards:Array) -> int:
 return _schools(cards)[0]

static func _schools(cards:Array) -> Array:
 var weight:=[0,0,0,0]
 for card in cards:
  if card.school in range(4):weight[card.school]+=1
 var schools:=[0,1,2,3]
 schools.sort_custom(func(a,b):return weight[a]>weight[b] if weight[a]!=weight[b] else a<b)
 return schools

static func card_offers(cards:Array,cleared:bool,excluded:Array,roll:Callable) -> Array:
 var schools:=_schools(cards)
 var pool:Array=D.CARDS.keys().filter(func(id):return id not in ["chill","oil"] and id not in excluded)
 var owned:Array=cards.map(func(card):return card.id)
 var result:Array=[]
 for slot in range(3):
  var scope:Array=pool.filter(func(id):
   var school:int=D.CARDS[id][1]
   if slot==0:return school==schools[0]
   if slot==1:return school==schools[1] or (school!=schools[0] and D.SPECIAL_NOTES.has(id))
   return school!=schools[0] and school!=schools[1])
  if scope.is_empty():scope=pool
  if slot==2 and not result.any(func(offer):return "attack" in D.Catalog.pool_roles(D.card(offer.id))):
   var capable:=scope.filter(func(id):return "attack" in D.Catalog.pool_roles(D.card(id)))
   if capable.is_empty():capable=pool.filter(func(id):return "attack" in D.Catalog.pool_roles(D.card(id)))
   if not capable.is_empty():scope=capable
  var weighted:Array=[]
  for id in scope:
   weighted.append(id)
   if feature(id):weighted.append(id)
   if D.card(id).effects.has("grid"):weighted.append(id)
   if id not in owned:weighted.append(id)
  var pick:String=weighted[roll.call(weighted.size())]
  result.append({"kind":"card","id":pick,"upgraded":cleared and slot==0})
  pool.erase(pick)
 return result

static func shop_cards(pool:Array,roll:Callable) -> Array:
 var remaining:=pool.duplicate()
 var result:Array=[]
 for wanted in [["attack"],["shield"],["move","lantern","device"]]:
  var candidates:=remaining.filter(func(id):return D.Catalog.pool_roles(D.card(id)).any(func(role):return role in wanted))
  if candidates.is_empty():candidates=remaining
  if candidates.is_empty():break
  var id:String=candidates[roll.call(candidates.size())]
  result.append(id)
  remaining.erase(id)
 return result
