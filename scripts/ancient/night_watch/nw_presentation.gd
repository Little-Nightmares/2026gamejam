extends RefCounted

const Rules=preload("res://scripts/ancient/night_watch/nw_engine.gd")

const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")

enum Icon { FIRE, SHIELD, HEART, BOAT, BEAD, SWORD, PIERCE, LANTERN, WIND, DRAW, STELE }
const FOLDER:="night_watch"
const FISH_DIR:="mg_11_fishing_kit"
const LAMP_ART:=["prop_01_fish_lantern","fish_lit"]
const CARD_ART:={
 "signal":[FOLDER,"art_card_cannon"],"watch":[FOLDER,"art_card_cannon"],"formation":[FOLDER,"art_card_cannon"],
 "bread":["mg_01_pancake_griddle","pancake_golden"],"rice":[FOLDER,"art_card_tea"],
 "ribs":[FISH_DIR,"catch_bamboo_strip"],"torch":LAMP_ART,
 "rope":[FISH_DIR,"bamboo_fishing_rod"],"nets":[FISH_DIR,"bamboo_fishing_rod"],
 "salvage":[FOLDER,"threat_driftwood"],"shortcut":[FOLDER,"art_card_tide"],
 "release":[FOLDER,"art_card_tide"],"chill":[FOLDER,"threat_wind_gate"],
 "shout":[FOLDER,"art_card_cannon"],"step":[FOLDER,"threat_refugee_boat"],
 "horn_shot":[FOLDER,"threat_horn_skiff"],"powder_fuse":[FOLDER,"threat_boss_flagship"],
 "borrow_plate":[FOLDER,"threat_turtle_ironclad"],"purify_embers":[FOLDER,"threat_powder_boat"],
 "line_spear":[FOLDER,"art_card_cannon"],"iron_hawser":[FOLDER,"threat_driftwood"],
 "rescue_flare":[FOLDER,"threat_refugee_boat"],"hot_rivet":[FOLDER,"threat_powder_boat"],
}
const THREAT_ART:={
 "T01":"threat_driftwood","T02":"threat_wind_gate","T03":"threat_pirate_boat","T04":"threat_wind_gate",
 "T05":"art_card_tide","T06":"threat_flood_wave","T07":"threat_pirate_boat","T08":"threat_powder_boat",
 "T09":"threat_refugee_boat","T10":"threat_flood_wave","T11":"threat_wind_gate","T12":"threat_flood_wave",
 "T13":"threat_pirate_boat","T14":"threat_pirate_boat","T15":"threat_pirate_boat",
 "T16":"threat_armored_flagship","T17":"threat_splitting_logs","T18":"threat_raider_squad",
 "T19":"threat_oil_spirit","T20":"threat_burning_ferry","T21":"threat_reef_eddy",
 "T22":"threat_ghost_ship","T23":"threat_tidal_surge","T24":"threat_burning_ferry","T25":"threat_armored_flagship","T26":"threat_raider_squad",
 "T27":"threat_horn_skiff","T28":"threat_turtle_ironclad","T29":"threat_water_ghost","T30":"threat_boss_flagship",
}
const ROLE_ART := {"T03": "swift", "T07": "ram", "T08": "fire", "T09": "merchant", "T13": "swift", "T14": "horn", "T15": "flagship", "T16": "flagship", "T18": "swift", "T19": "ghost", "T20": "fire", "T22": "smoke", "T24": "fire", "T25": "flagship", "T26": "ram", "T27": "horn", "T28": "turtle", "T29": "ghost", "T30": "fire", "T31": "swift", "T32": "ram", "T33": "carrier", "T34": "trebuchet", "T35": "warship", "T36": "ghost", "T37": "smoke", "T38": "swift", "T40": "merchant"}
static func threat_art(id:String) -> Array:
 if ROLE_ART.has(id):return ["night_watch_bay","v13_enemy_"+ROLE_ART[id]]
 if D.GRID_FOES.has(id):return ["night_watch_bay",D.GRID_FOES[id]]
 return [FOLDER,THREAT_ART[id]]

static func card_art(card:Dictionary) -> Array:
 if card.id.begins_with("odd_"):return [FISH_DIR,"egg_doubao"]
 if card.id in ["powder_keg","guard_post"]:return ["night_watch_bay","deploy_"+card.id]
 if card.id=="odd":
  return [FISH_DIR,"egg_meme_naiwa" if card.name=="奶娃惊喜" else "egg_doubao"]
 if card.id in ["arrow_slit","crossfire","stone_drop","deep_dive","anchor_up","flare"]:return [FOLDER,"art_card_cannon"]
 if card.id=="lantern_boat":return ["night_watch_bay","deploy_raft"]
 if card.id=="stake_wall":return ["night_watch_bay","deploy_stake"]
 if card.id in ["fire_wall","ash_field","burn_boat","sparks","oil_splash"]:return [FOLDER,"threat_powder_boat"]
 if D.GRID_ART.has(card.id):return ["night_watch_bay",D.GRID_ART[card.id]]
 if CARD_ART.has(card.id):return CARD_ART[card.id]
 return [[FOLDER,"art_card_gate"],[FOLDER,"art_card_tea"],LAMP_ART,[FOLDER,"threat_refugee_boat"],[FOLDER,"art_card_tide"]][int(card.school)]

static func plain(card:Dictionary,preview:Dictionary) -> String:
 if card.has("face"):return card.face
 if card.effects.has("overhaul") or str(card.effects.get("grid","")).begins_with("tactic_"):return D.SPEC[card.id].description
 if D.GRID_LINES.has(card.id):return "，".join(D.GRID_LINES[card.id])
 var f:Dictionary=card.effects
 if f.has("chill"):return "湿寒卡手。打出消耗，留到回合结束扣 1 城灯。可净化。"
 if f.has("oil"):return "打出消耗，火罐会引爆手中的油污。可用烟火或暖食净化。"
 var words:PackedStringArray=[]
 if card.id in D.COUNTER_CARDS:words.append(" · ".join(SHORT_RULES[card.id]))
 var spatial:=Sea.range_text(card)
 if card.id=="salvo":words.append("中心驱离 8，相邻四格承受六成；每击退一艘回一点体力")
 elif card.id=="gate_cannon":words.append("清空护盾，中心驱离护盾两倍；相邻四格承受六成")
 elif D.SPECIAL_NOTES.has(card.id):words.append(D.SPECIAL_NOTES[card.id][0])
 if spatial.is_empty() and f.has("disperse"):words.append("单体")
 if not spatial.is_empty():words.append(spatial+" · 双船互撞各受 6 真伤，被撞敌舰眩晕" if spatial in ["整行击退","击退 1 格"] else spatial)
 var enchant:String=card.get("enchant","")
 if D.ENCHANTS.has(enchant):words.append("【"+D.ENCHANTS[enchant][0]+"】"+D.ENCHANTS[enchant][1])
 var shipped:int=preview.get("progress",f.get("base",0))
 if preview.get("ok",false) and not preview.get("retired",false) and shipped!=0:
  words.append("过门 %+d"%shipped)
 elif f.get("base",0)>0 and not preview.get("ok",false):
  words.append("过门基础 +%d"%int(f.base))
 if f.has("gate"):words.append("加 %d 护盾"%int(f.gate))
 if f.has("warm"):words.append("回 %d 城灯"%int(f.warm))
 if f.has("morale"):words.append("民心 +%d"%int(f.morale))
 if f.has("disperse"):words.append("削掉 %d 敌势"%int(f.disperse))
 if f.has("light"):words.append("点亮 %d 盏鱼灯"%int(f.light))
 if f.has("move_light"):words.append("把一盏亮灯挪到空格")
 if f.has("draw"):words.append("再摸 %d 张牌"%int(f.draw))
 if f.has("fortify"):words.append("本回合最多留 %d 护盾"%int(f.fortify))
 if f.has("riposte"):words.append("挡下的冲击折算过门进度")
 if f.has("echo"):words.append("回合末再送一趟船")
 if f.has("escort"):words.append("付出资源，救下民船")
 if f.has("salvage"):words.append("捞掉挡路浮木")
 if f.has("shortcut"):words.append("解除漩涡并抽牌")
 if f.has("delay"):words.append("让一项威胁晚一回合")
 if f.has("tide"):words.append("降低水位，扣过门进度")
 if f.has("ship_mult"):words.append("本回合民船过门翻倍")
 if f.has("chain"):words.append("同流派出牌越多越强")
 if f.has("exhaust"):words.append("打出后本场消耗")
 if f.has("vulnerable"):words.append("施加 %d 层破绽，驱离伤害 ×1.5"%int(f.vulnerable))
 if f.has("weak"):words.append("迟滞：撞闸与熄灯减 35%")
 if f.has("scorch"):words.append("施加 %d 层灼烧，回合末无视铁甲"%int(f.scorch))
 if f.has("prepare"):words.append("下回合首牌减 1 费，效果 ×1.5")
 if f.has("derive"):words.append("生成零费"+D.DERIVED[f.derive][0])
 if f.has("cleanse") or f.has("warm"):words.append("净化污牌：过门 +4；瞄准时油污改为灼烧 +2")
 if f.has("light_bonus"):words.append("亮灯越多，护送收益越高")
 return "，".join(words)

static func incoming(rules:Rules) -> Dictionary:
 # Resolve on a private state copy so hover never changes the hand, the RNG or the river.
 var model:=Rules.new(rules.difficulty,rules.story)
 model.route=rules.route
 model.node=rules.node
 model.s=rules.s.duplicate(true)
 var hits:Array=[]
 if model.s.tide>=4 and not "R25" in model.s.relics:model._gate(model.s,-2)
 var start:float=model.s.lamp
 model._changing_watch(model.s)
 model._resolve_threats(hits)
 var shield:=0.0
 var hit_loss:=0.0
 var force:=0
 var snuff:=0
 for strike in hits:
  force+=int(strike.get("force",0))
  snuff+=int(strike.get("snuff",0))
  shield+=float(strike.blocked)
  hit_loss+=float(strike.loss)
 var lamp_loss:=maxf(start-float(model.s.lamp),hit_loss)
 return {"force":force,"snuff":snuff,"blocked":roundi(shield),"leak":ceili(maxf(0,lamp_loss-0.00001))}

static func target_delta(original:Array,after:Array,index:int,retired:bool) -> int:
 if index<0 or index>=original.size():return 0
 var before:Dictionary=original[index]
 if retired:return int(before.force)
 if before.has("serial"):
  for threat in after:
   if threat.serial==before.serial:return maxi(0,int(before.force)-int(threat.force))
  return int(before.force)
 var occurrence:=0
 for i in range(index):
  if original[i].id==before.id and original[i].age==before.age:occurrence+=1
 for threat in after:
  if threat.id!=before.id or threat.age!=before.age:continue
  if occurrence==0:return maxi(0,int(before.force)-int(threat.force))
  occurrence-=1
 return 0

static func removals(before:Array,after:Array) -> Array:
 var strikes:Array=[]
 for slot in range(before.size()):
  var threat:Dictionary=before[slot]
  if int(threat.force)<=0:continue
  var survivor:Dictionary={}
  for remaining in after:
   if (remaining.get("serial",-2)==threat.get("serial",-1)) or (not threat.has("serial") and remaining.id==threat.id):
    survivor=remaining
    break
  var force:=int(survivor.get("force",0))
  var armor:=int(survivor.get("armor",0))
  if force<int(threat.force) or armor<int(threat.get("armor",0)):
   strikes.append({"slot":slot,"id":threat.id,"force":force,"armor":armor,"retired":survivor.is_empty(),"after":survivor})
 return strikes

static func attack_slot(intents:Array,hit:Dictionary) -> int:
 for i in range(intents.size()):
  var item:Dictionary=intents[i]
  if item.get("serial",-2)==hit.get("serial",-1) or (not item.has("serial") and item.id==hit.id):return i
 return -1

static func major_retire(strikes:Array,site:String) -> bool:
 return strikes.any(func(item):return item.retired and (D.THREATS[item.id][1]=="主" or item.id in ["T16","T17","T18"] or (site=="elite" and D.THREATS[item.id][1]=="敌")))

static func card_beats(card:Dictionary,result:Dictionary) -> Array:
 var terms:Array=[]
 var first:Dictionary=result.get("first",{})
 var base:int=first.get("base",result.get("base",0))
 var f:Dictionary=card.effects
 var line:String="基础 +%d"%base if base>0 else card.name
 if base==0 and int(result.gate)>0:line="护盾 +%d"%roundi(result.gate)
 if base==0 and result.progress>0 and f.has("special"):line=card.name
 terms.append({"kind":"base","text":line})
 for beat in result.get("beats",[]):
  if beat.kind!="enchant":terms.append(_beat_text(beat))
 if base>0 and float(result.mult)>1.0:
  terms.append({"kind":"morale","text":"×%.1f"%result.mult})
 if card.get("enchant","")=="crit":terms.append({"kind":"enchant","text":"暴击 ×1.5！"})
 for beat in result.get("beats",[]):
  if beat.kind=="enchant":terms.append(_beat_text(beat))
 if int(result.progress)!=0:
  terms.append({"kind":"total","text":("= +%d  安渡"%result.progress if result.progress>0 else "%d  安渡"%result.progress)+("！" if result.progress>=40 else ""),"final":true,"gain":result.progress})
 return terms

static func round_beats(records:Array) -> Array:
 var result:Array=[]
 for record in records:
   result.append(_beat_text(record))
 return result

static func _beat_text(beat:Dictionary) -> Dictionary:
 var sign:=""
 for item in [["progress",""],["gate","盾 "],["lamp","灯 "],["ap","体力 "]]:
  var amount:int=beat.get(item[0],0)
  if amount!=0:
   sign=" · "+str(item[1])+"%+d"%amount
   break
 return {"kind":beat.kind,"text":str(beat.label)+sign,"source":beat.label,"slot":beat.get("slot",-1),"gain":beat.get("progress",0)}


const SHORT_RULES := {
 "gate_cannon":["清空己方护盾","全体驱离×2"],
 "grow":["护盾 +6","格挡后盾+2"],
 "counter":["护盾≥15时","抽2 · 体力+1"],
 "lure":["最左敌势减半","下回潮位+1"],
 "jack":["护盾上限翻倍","本回保留护盾"],
 "salvo":["全体驱离 8","击退回1体力"],
 "red_river":["耗4城灯","过门×2.5"],
 "united":["每层民心","过门 +3"],
 "double_wok":["民心翻倍","回合末减4"],
 "market_lights":["出烟火回1灯","净化 · 飞火矢"],
 "hearths":["复制手中暖食","并净化一张"],
 "warm_city":["弃余牌","每张过门5心2"],
 "triple":["下一张牌","效果触发三次"],
 "borrow_lamps":["每灯抽一张","最多4 · 体力+1"],
 "burn_lamps":["熄灯 · 每盏","群驱12 过门15"],
 "swim":["重排鱼灯+1","结算鱼灯图样"],
 "tang":["成阵时","随机得一器物"],
 "prayer":["鱼灯免熄","回合末再点1"],
 "fire_chain":["出零费牌","随机手牌免耗"],
 "steal":["夺三分之一敌势","转盾与过门"],
 "reverse":["反转潮位","抽牌 +3"],
 "recall":["召回两张弃牌","本回各减1费"],
 "rapid":["过门 +4","抽过牌改+12"],
 "blind":["随机两张异派","零费临时强牌"],
 "chill":["留手扣1城灯","可净化"],
 "oil":["遇火罐会引爆","可净化"],
 "ember":["驱离 5","灼烧 2"],
 "oar":["过门 +4","抽牌 +1"],
 "spark_lamp":["点亮一盏鱼灯"],
 "horn_shot":["驱离 9", "号角艇加倍"],
 "powder_fuse":["驱离 5", "殉爆伤害改16"],
 "borrow_plate":["拆敌甲 8", "等量变护盾"],
 "purify_embers":["净化两张污牌", "每张烧敌 4"],
 "line_spear":["驱离 12", "无视覆棚掩护"],
 "paired_watch":["点亮 1 盏", "成对灯抽 2"],
 "iron_hawser":["驱离 7", "前邻同受迟滞"],
 "common_shout":["民心 +2", "有民船则抽2"],
 "rescue_flare":["点亮 1 盏", "免费护送流民"],
 "hot_rivet":["拆甲 6", "每拆1甲烧1"],
 "lamp_screen":["每灯 +3 盾", "本回防水鬼"],
 "tailwind_sails":["过门 +6", "本回救人再+12"],
}

static func card_lines(card:Dictionary) -> Array:
 if card.has("face"):
  var chunks:Array=str(card.face).split(" · ")
  if chunks.size()>2:return [chunks[0]," · ".join(chunks.slice(1))]
  return chunks
 if card.effects.has("overhaul") or str(card.effects.get("grid","")).begins_with("tactic_"):return [D.SPEC[card.id].description]
 if D.GRID_LINES.has(card.id):return D.GRID_LINES[card.id]
 var f:Dictionary=card.effects
 match card.id:
  "salvo":return ["十字溅射 8 / 5","击退回 1 体力"]
  "gate_cannon":return ["清盾 · 十字溅射","中心驱离盾×2"]
  "formation":return ["过门 6 · 驱离 14","十字溅射"]
  "rope":return ["过门 %d · 抽 %d"%[f.base,f.draw],"整行击退"]
  "reverse":return ["反转潮位 · 抽 3","整行击退"]
  "rapid":return ["过门 4 或 12","整行击退"]
  "release":return ["潮位 −2 · 过门 −4","整行击退"]
  "iron_hawser":return ["驱离 7 · 迟滞","击退 1 格"]
 if SHORT_RULES.has(card.id):
  var lines:Array=SHORT_RULES[card.id].duplicate()
  return lines
 var operations:Array=[]
 if f.has("disperse"):
  var attack:="单体驱离 %d"%f.disperse
  if f.has("vulnerable"):attack+=" 破绽%d"%f.vulnerable
  if f.has("weak"):attack+=" 迟滞1"
  operations.append(attack)
 if f.has("light"):operations.append("点亮%d盏灯"%f.light)
 if f.has("warm"):operations.append("回灯%d"%f.warm)
 if f.has("gate"):operations.append("护盾 +%d"%f.gate)
 if f.has("fortify") and not f.has("gate"):operations.append("保留%d盾"%f.fortify)
 if f.has("echo"):operations.append("回响 +%d"%f.echo)
 if f.has("riposte"):operations.append("格挡变过门")
 if f.has("draw"):operations.append("抽牌 +%d"%f.draw)
 if f.has("morale"):operations.append("民心 +%d"%f.morale)
 if f.has("prepare"):operations.append("下回蓄势")
 if f.has("escort"):operations.append("护送小舟")
 if f.has("salvage"):operations.append("捞起浮木")
 if f.has("delay"):operations.append("暂缓 / 迟滞")
 if f.has("shortcut"):operations.append("解除漩涡")
 if f.has("move_light"):operations.append("移动一盏灯")
 if f.has("tide"):operations.append("降潮%d · 过门%d"%[-int(f.tide),int(f.get("flat",0))])
 if f.has("ship_mult"):operations.append("民船×%d"%roundi(f.ship_mult))
 if f.has("derive"):operations.append("生"+D.DERIVED[f.derive][0])
 if f.get("base",0)>0:operations.append("过门 +%d"%f.base)
 if operations.size()==3:
  if operations[0].length()+operations[1].length()<=8:
   return [operations[0]+" "+operations[1],operations[2]]
  if operations[1].length()+operations[2].length()<=8:
   return [operations[0],operations[1]+" "+operations[2]]
 return operations.slice(0,2)

