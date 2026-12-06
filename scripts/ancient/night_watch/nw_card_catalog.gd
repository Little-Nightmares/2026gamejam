extends RefCounted

const DIRECT_ATTACKS := ["gate_cannon","salvo","lure","steal","burn_lamps","lamp_wave","dark_pact","ram_prow","fire_wall","ash_field","oil_splash","horn_shot","powder_fuse","line_spear","iron_hawser","ricochet","column_barrage"]

static func pool_roles(card:Dictionary) -> Array[String]:
 var effects:Dictionary=card.effects
 var roles:Array[String]=[]
 if int(effects.get("disperse",0))>0 or int(effects.get("damage",0))>0 or int(effects.get("scorch",0))>0 or card.id in DIRECT_ATTACKS:
  roles.append("attack")
 if effects.has("gate") or effects.has("fortify") or card.id in ["iron_wedge","wall_repair","bulwark","morale_wall","last_stand","lamp_shield"]:
  roles.append("shield")
 if card.id in ["harpoon","tow_line","ram_prow","formation","vortex_pull","lane_shift","swap_wind","surge_push","push_deploy","reroute_current","island_hop"] or effects.has("push") or effects.has("pull"):
  roles.append("move")
 if effects.has("light") or effects.has("move_light") or card.id in LAMPS:
  roles.append("lantern")
 if effects.get("grid","")=="deploy" or card.id in ["stake_wall","stake_line"]:
  roles.append("device")
 return roles
static func tactical_roles(card:Dictionary) -> Array[String]:
 var effects:Dictionary=card.effects
 var existing:=pool_roles(card)
 var roles:Array[String]=[]
 if "attack" in existing or card.id in ["emergency_shot","ignite_barrel","deflect_bow","force_tide"]:roles.append("offense")
 if "move" in existing or effects.has("delay") or effects.has("stun") or card.id in ["chain_link","deflect_bow","sluice_flush","lure_dark","fork_net","lay_net","lure_fleet","iron_hawser"]:roles.append("control")
 if "shield" in existing or effects.has("warm") or card.id in ["lay_stake","lay_net","lay_straw","stake_line","stake_wall","smoke_screen","emergency_fence"]:roles.append("defense")
 if effects.has("base") or effects.has("draw") or effects.has("morale") or "lantern" in existing or roles.is_empty() or card.id in ["peek_tide","force_tide","invert_tide"]:roles.append("utility")
 return roles

## Supplementary effects from the complete specification. No generic +3 upgrade fallback.
const ROWS := {
 "stake_wall":[0,2,{"v13":"stake_wall","grid":"adjacent","hp":8},{"hp":16},"相邻空格各放耐8拒马"],
 "ram_bounce":[0,1,{"gate":7,"v13":"ram_bounce"},{"gate":10},"护盾7 · 撞闸反伤6"],
 "arrow_slit":[0,1,{"v13":"arrow_slit","grid":"lane","damage":5},{"damage":8},"整行驱离5 · 有拒马改8"],
 "sluice_drop":[0,3,{"gate":10,"v13":"sluice_drop"},{"gate":14},"护盾10 · 本回合禁推进"],
 "iron_wedge":[0,1,{"v13":"iron_wedge"},{},"本回合盾限+12 · 固闸12"],
 "wall_repair":[0,2,{"v13":"wall_repair","amount":15},{"amount":19},"护盾15 · 每座拒马再+3"],
 "watch_bell":[0,0,{"draw":1,"v13":"watch_bell"},{},"预览下波 · 抽1 · 首军防-1费"],
 "crossfire":[0,2,{"v13":"crossfire","grid":"cross","damage":7},{"damage":10},"十字驱离7 · 中心迟滞邻格9"],
 "bulwark":[0,1,{"v13":"bulwark","amount":9},{"amount":12},"护盾9 · 本场每挡冲击再+1"],
 "militia_up":[0,2,{"disperse":8,"morale":2},{"disperse":11},"驱离8 · 民心2"],
 "anchor_chain":[0,1,{"gate":5,"v13":"anchor_chain","grid":"lane"},{"gate":8},"护盾5 · 本场此航道隔回推进"],
 "powder_keg":[0,2,{"v13":"powder_keg","grid":"deploy"},{},"空格火药瓮 · 踏入真伤16眩晕1"],
 "riposte_plate":[0,2,{"gate":14,"v13":"riposte_plate"},{"gate":18},"护盾14 · 挡伤反驱离上限10"],
 "signal_fire":[0,1,{"disperse":4,"v13":"signal_fire"},{"disperse":6},"驱离4 · 本回合每击沉抽1"],
 "double_gate":[0,3,{"gate":20,"v13":"double_gate"},{"gate":26},"护盾20固闸20 · 回合末全保留"],
 "repair_crew":[0,1,{"gate":4,"v13":"repair"},{"gate":7},"装置全回满 · 护盾4"],
 "stake_line":[0,2,{"v13":"stake_line","grid":"column","hp":6},{"hp":10},"整列空格放耐6拒马 · 反伤4"],
 "stone_drop":[0,1,{"disperse":11,"v13":"stone_drop"},{"disperse":15},"单体驱离11 · 仅0至3列"],
 "morale_wall":[0,2,{"v13":"morale_wall","amount":12},{"amount":16},"护盾12 · 每5民心再+2"],
 "armor_pick":[0,1,{"v13":"armor_pick","amount":8},{"amount":12},"削甲8转盾 · 同目标每回合1次"],
 "night_drill":[0,0,{"v13":"night_drill"},{},"抽2 · 首牌再抽2体力+1"],
 "gate_sheen":[0,2,{"gate":13,"v13":"gate_sheen"},{"gate":17},"护盾13 · 本场穿甲伤害-2"],
 "guard_post":[0,1,{"v13":"guard_post","grid":"deploy","hp":6},{"hp":9},"空格哨卒耐6 · 回合末同航道打3"],
 "last_stand":[0,3,{"v13":"last_stand","amount":8},{"amount":11},"护盾=8×余体力 · 回合末清盾"],
 "steamed_bun":[1,1,{"base":6,"warm":1,"morale":2},{"base":9},"安渡6 · 灯火1 · 民心2"],
 "pepper_pot":[1,1,{"base":5,"disperse":6},{"base":8,"disperse":9},"安渡5 · 驱离6"],
 "festival":[1,3,{"morale":8,"v13":"festival"},{},"民心8 · 本回合安渡×1.2"],
 "soup_line":[1,2,{"warm":4,"morale":3,"draw":1},{"warm":6},"灯火4 · 民心3 · 抽1"],
 "good_cook":[1,2,{"v13":"good_cook"},{},"本回合暖食额外安渡5"],
 "oil_splash":[1,1,{"v13":"oil_splash","scorch":6},{"scorch":9},"灼烧6 · 本回合受驱离+3"],
 "fire_wall":[1,2,{"v13":"fire_wall","grid":"column"},{},"整列火海2回合 · 入格灼烧5"],
 "ash_field":[1,1,{"v13":"ash_field"},{},"清火海 · 每格全场驱离3至多27"],
 "night_drum":[1,1,{"morale":2,"v13":"calm"},{},"民心2 · 本回合免自然冷却"],
 "street_play":[1,0,{"morale":3,"choose_discard":1},{"morale":4},"民心3 · 选弃1"],
 "widow_food":[1,1,{"morale":2,"v13":"widow_food","amount":2},{"amount":3},"灯火2民心2 · 灯低于8回4"],
 "salt_fish":[1,1,{"base":7,"v13":"salt_fish"},{"base":10},"安渡7 · 下回合灯火1"],
 "troop_meal":[1,2,{"warm":3,"morale":4,"disperse":4},{"warm":5,"disperse":7},"灯火3 · 民心4 · 驱离4"],
 "burn_boat":[1,2,{"disperse":9,"scorch":8,"v13":"burn_boat"},{"disperse":12},"驱离9灼烧8 · 击沉民心2"],
 "smoke_screen":[1,1,{"draw":1,"v13":"smoke_screen"},{},"抽1 · 本回合远程伤害-3"],
 "hot_wine":[1,0,{"draw":1,"warm":1,"v13":"hot_wine"},{},"抽1灯火1 · 下一张-1费"],
 "pot_luck":[1,2,{"v13":"pot_luck","ratio":0.4},{"ratio":0.5},"回灯=民心×0.4 · 最少2最多12"],
 "sparks":[1,1,{"v13":"sparks","damage":5},{"damage":8},"随机3处敌舰各驱离5"],
 "oil_feed":[1,1,{"warm":2,"v13":"oil_feed"},{"warm":3},"灯火2 · 本回合图样多结算1次"],
 "cheer":[1,0,{"morale":4,"v13":"cheer"},{"morale":6},"民心4 · 本回合禁止抽牌"],
 "banner":[1,2,{"morale":5,"v13":"banner","amount":3},{"amount":4},"民心5 · 本场每救1船安渡3"],
 "lamp_row":[2,2,{"v13":"lamp_row"},{},"点亮1排3盏 · 已满安渡15"],
 "lamp_column":[2,1,{"v13":"lamp_column"},{},"点亮同列上下2盏"],
 "move_lamp":[2,0,{"base":2,"move_light":true},{"base":5},"移1灯到空位 · 安渡2"],
 "mirror_lamp":[2,1,{"v13":"mirror_lamp"},{},"复制1灯到上下镜像空位"],
 "lamp_wave":[2,2,{"v13":"lamp_wave","damage":4},{"damage":6},"每灯驱离同航道最前敌舰4"],
 "glow_net":[2,1,{"light":1,"v13":"glow_net"},{},"点灯1 · 灯筏格受驱离+3"],
 "fog_burn":[2,1,{"v13":"fog_burn"},{},"驱散海雾 · 格内敌舰驱离2"],
 "long_lamp":[2,2,{"light":2,"v13":"long_lamp"},{},"点灯2 · 本回合末每灯回灯火1"],
 "echo_chain":[2,2,{"v13":"echo_chain"},{},"本回合每点亮1灯安渡4"],
 "beacon":[2,3,{"v13":"beacon"},{},"灯塔1 · 图样双收益末全敌驱离3"],
 "spirit_fish":[2,2,{"light":1,"draw":2,"echo":4},{},"点灯1 · 抽2 · 回响4"],
 "lantern_boat":[2,2,{"v13":"lantern_boat","grid":"deploy"},{},"布灯筏耐10 · 同航道每回合打6"],
 "tide_lamp":[2,1,{"light":1,"v13":"tide_lamp","amount":4,"high":10},{"amount":6,"high":13},"点灯1 · 满潮安渡10否则4"],
 "lamp_bargain":[2,0,{"light":2,"choose_discard":1},{},"选弃1 · 点亮2灯"],
 "dark_pact":[2,1,{"v13":"dark_pact","damage":5},{"damage":7},"熄全部灯 · 每灯全场驱离5"],
 "moon_lamp":[2,1,{"v13":"moon_lamp","amount":4,"high":18},{"amount":6,"high":24},"6灯安渡18 · 否则安渡4"],
 "lamp_toll":[2,1,{"v13":"lamp_toll"},{},"每灯守夜钱2 · 最多10"],
 "lamp_shield":[2,1,{"v13":"lamp_shield","amount":2},{"amount":3},"每盏灯护盾2"],
 "fire_fish":[2,2,{"v13":"fire_fish"},{},"点亮火鱼1 · 末驱离4替代安渡"],
 "pattern_snap":[2,2,{"v13":"pattern_snap"},{},"立即结算全部灯阵图样2次"],
 "heritage_lamp":[2,3,{"v13":"heritage_lamp"},{},"祖灯1免熄灭 · 回合末灯火2"],
 "harpoon":[3,1,{"disperse":7,"v13":"harpoon"},{"disperse":10},"驱离7 · 向右拉1格"],
 "tow_line":[3,1,{"v13":"tow_line"},{},"向外海拉2格 · 逐格碰撞"],
 "row_swap":[3,0,{"draw":1,"choose_discard":1,"v13":"row_swap"},{},"抽1弃1 · 弃舟楫再抽1"],
 "wave_rider":[3,1,{"v13":"wave_rider"},{},"抽2 · 满潮再抽1"],
 "net_cast":[3,1,{"v13":"net_cast","grid":"cross"},{},"十字范围全部迟滞1"],
 "ram_prow":[3,2,{"v13":"ram_prow"},{},"向左推2格 · 互撞双方真伤10"],
 "salvage_crew":[3,1,{"v13":"salvage_crew","amount":8},{"amount":12},"打捞浮木 · 安渡8抽1"],
 "current_ride":[3,0,{"base":3,"v13":"current_ride"},{"base":6},"安渡3 · 下张舟楫-1费"],
 "ferry_call":[3,1,{"draw":1,"v13":"ferry_call"},{},"外海召唤1民船 · 抽1"],
 "oar_double":[3,1,{"v13":"oar_double"},{},"本回合每出0费安渡3"],
 "cheap_trick":[3,0,{"draw":1,"choose_discard":1},{},"抽1 · 选弃1"],
 "anchor_up":[3,2,{"v13":"anchor_up","damage":5},{"damage":8},"最左3艘敌舰各驱离5"],
 "island_hop":[3,1,{"v13":"island_hop","grid":"device_move"},{},"移动1装置到空格 · 保留耐久"],
 "fog_runner":[3,1,{"draw":2,"v13":"fog_runner"},{},"本回合无视海雾 · 抽2"],
 "trade_wind":[3,2,{"base":8,"v13":"trade_wind"},{"base":11},"安渡8 · 本回合所有牌-1费"],
 "rescue_hook":[3,1,{"v13":"rescue_hook"},{},"免费救下任意1艘民船"],
 "shell_game":[3,1,{"v13":"shell_game"},{},"与手中1牌互换费用 · 本回合"],
 "deep_dive":[3,2,{"v13":"deep_dive","damage":12},{"damage":16},"单体真伤12 · 无视铁甲"],
 "river_map":[3,1,{"v13":"river_map"},{},"查看并重排牌库顶5张"],
 "beacon_run":[3,0,{"draw":3,"choose_discard":2},{},"抽3 · 选弃2"],
 "storm_sail":[3,2,{"v13":"storm_sail","weak":1},{},"向左推1格 · 迟滞1"],
 "bilge":[3,1,{"warm":2,"draw":1},{"warm":3},"灯火2 · 抽1"],
 "long_pole":[3,1,{"disperse":5,"v13":"long_pole"},{"disperse":8},"驱离5 · 浮木额外安渡10"],
 "night_watch":[4,0,{"v13":"night_watch"},{},"抽1 · 手牌至多2时抽2"],
 "gong":[4,0,{"energy":1,"choose_discard":1},{},"体力1 · 选弃1"],
 "pray":[4,1,{"v13":"pray"},{},"随机灯2民心2抽1或护盾6"],
 "flare":[4,1,{"disperse":6,"v13":"flare"},{"disperse":9},"驱离6 · 预览次回合意图"],
 "ration":[4,0,{"warm":1,"draw":1},{"warm":2},"灯火1 · 抽1"],
 "windfall":[4,1,{"base":3,"v13":"windfall","amount":15},{"amount":25},"安渡3 · 守夜钱15"],
 "overhaul":[4,2,{"gate":8,"v13":"repair"},{"gate":12},"装置回满 · 护盾8"],
 "calm_night":[4,1,{"morale":2,"v13":"calm"},{},"民心2 · 本回合免自然冷却"],
 "haste":[4,1,{"energy":1},{},"本回合体力+1 · 上限5"],
 "vice":[4,0,{"draw":2,"lamp_cost":1},{"draw":3},"抽2 · 灯火-1"],
 "rally":[4,2,{"disperse":8,"morale":3},{"disperse":11},"驱离8 · 民心3"],
 "last_light":[4,3,{"base":10,"warm":6,"gate":10,"v13":"last_light"},{},"灯≤5可用 · 回灯6盾10安渡10"],
}
const TARGETS := ["stone_drop","armor_pick","oil_splash","tow_line","ram_prow","salvage_crew","rescue_hook","deep_dive","storm_sail"]
const LAMPS := ["lamp_row","lamp_column","mirror_lamp","beacon","fire_fish","heritage_lamp"]
static func create(id:String,upgraded:bool,metadata:Dictionary) -> Dictionary:
 var row:Array=ROWS[id]
 var f:Dictionary=row[2].duplicate(true)
 if upgraded:f.merge(row[3],true)
 var face:String=row[4]
 if upgraded:
  var replacements:Dictionary={}
  for key in row[3]:
   if row[2].has(key) and row[2][key] is int and row[3][key] is int:replacements[str(row[2][key])]=str(row[3][key])
  var number:=RegEx.new()
  number.compile("[0-9]+")
  var matches:=number.search_all(face)
  matches.reverse()
  for item in matches:
   var old:String=item.get_string()
   if replacements.has(old):face=face.substr(0,item.get_start())+replacements[old]+face.substr(item.get_end())
 if upgraded:
  face={"arrow_slit":"整行驱离8 · 有拒马改11","crossfire":"十字驱离10 · 中心迟滞邻格12","double_gate":"护盾26固闸20 · 回合末全保留","widow_food":"灯火3民心2 · 灯低于8回6","pot_luck":"回灯=民心×0.5 · 最少2最多12"}.get(id,face)
 return {"id":id,"name":metadata[id].name,"school":row[0],"cost":row[1],"effects":f,"upgraded":upgraded,"type":metadata[id].type,"face":face}
