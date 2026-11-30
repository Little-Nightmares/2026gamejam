extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Life=preload("res://scripts/ancient/life_loop.gd")
const World=preload("res://scripts/ancient/night_watch/nw_world.gd")
const KEY:="night_watch"

static func carry(state) -> Dictionary:
 var life:Dictionary=state.life_loop()
 var memory:Dictionary=state.ancient_trace(KEY,{})
 var eligible:Array=state.ancient_trace("fishing_oddities",{}).keys()
 for id in life.items:
  if id.begins_with("egg_") and not id in eligible:eligible.append(id)
 var seals:Array=[]
 for gift in life.gifts_given:
  var name:String=gift.get_slice(":",0)
  var index:=["axiu","shen","anan","zhou"].find(name)
  if index>=0 and not index in seals:seals.append(index)
 if not 2 in seals and state.ancient_trace("bamboo_frame",{})!={}:seals.append(2)
 if seals.is_empty() and int(life.goodwill)>=2:seals.append(0)
 if seals.size()<2 and int(life.goodwill)>=6 and not 3 in seals:seals.append(3)
 return {"city_support":World.city_support(state),"first":memory.is_empty(),"legacy":D.legacy_options(state),"oddities":eligible,"morale":mini(2,int(life.goodwill)/4),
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
 if outcome.result=="retreat" and not "全员撤入内城" in previous.inscriptions:previous.inscriptions.append("全员撤入内城")
 if (outcome.peak or outcome.grade in ["乙","甲","传世"]) and not "嘉靖三十七年水门记" in previous.inscriptions:
  previous.inscriptions.append("嘉靖三十七年水门记")
 if outcome.wind and not "风门碎作三盏灯" in previous.inscriptions:previous.inscriptions.append("风门碎作三盏灯")
 if outcome.has("world_effects"):
  var effects:Dictionary=outcome.world_effects.duplicate(true)
  var older:Dictionary=previous.get("world_effects",{})
  effects["last_cleared_layer"]=effects.highest_cleared_layer
  effects["highest_cleared_layer"]=maxi(effects.highest_cleared_layer,older.get("highest_cleared_layer",0))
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
   if field=="inscriptions" and name not in ["全员撤入内城","嘉靖三十七年水门记","风门碎作三盏灯"]:return false
   if field=="oddities" and (not D.RELICS.has(name) or not name.begins_with("egg_")):return false
   if field=="earned" and not D.RELICS.has(name):return false
 var best:Variant=data.get("best",{})
 if not best is Dictionary:return false
 for rank in best:
  if rank not in ["0","1","2"] or not _summary(best[rank]):return false
 for field in ["last","story","victory"]:
  if data.has(field) and not _summary(data[field]):return false
 if data.has("world_effects") and not _effects(data.world_effects):return false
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
 return true

static func _count(value:Variant) -> bool:
 return (value is int or value is float) and is_finite(float(value)) and value>=0 and value<=Life.LIMIT and floorf(float(value))==float(value)
