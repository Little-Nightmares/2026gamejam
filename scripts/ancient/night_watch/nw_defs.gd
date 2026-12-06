extends RefCounted

const WATCHES := ["暮市初灯","暗潮涌埠","穿巷阴风","浊浪暗袭","洪峰决战"]
const NUMERALS := ["一","二","三","四","五"]
const ROUNDS := [4,4,5,5,6]
const GOALS := [60,120,220,340,700]
const RECOVERY := [4,4,5,5,6]
const DIFFICULTY := ["巡夜","标准","硬守"]
const GOAL_SCALE := [0.85,1.0,1.25]
const STORY_MAP := [1,2,4]
const STORY_ROUNDS := [3,3,4]
const STORY_GOALS := [54,104,185]
const TIDE := [1,1,-1,-1]
const SCHOOLS := ["军防","烟火","鱼灯","舟楫","通用"]
const COLORS := ["824d49","957041","526f69","4c6987","77705e"]
const BASIC := ["stone","signal","bread","ribs","rope","shout"]
const START := BASIC + ["lay_stake","lane_shift"]
const STAMPS := ["阿秀","沈安","陈伯","老周"]
const WATCH_PACKS := [[],["T02","T01","T05","T03"],["T04","T03","T26","T09"],["T03","T26","T08","T09"],["T10","T09","T01","T05"]]
const THREAT_SLOTS := 6
const PIRATE := "T15"
const GRID_CARDS := ["lay_stake", "lay_mine", "lay_raft", "lay_net", "lay_straw", "mine_link", "repair_grid", "push_deploy", "ricochet", "column_barrage", "fork_net", "sniper", "shotgun", "cannon_chain", "pierce_line", "burn_row", "lane_shift", "vortex_pull", "swap_wind", "surge_push", "raise_reef", "reroute_current", "lure_fleet", "lone_charge"]
const GRID_ART := {
 "lay_stake":"deploy_stake",
 "lay_mine":"deploy_mine",
 "lay_raft":"deploy_raft",
 "lay_net":"deploy_net",
 "lay_straw":"deploy_straw_boat",
 "mine_link":"deploy_mine",
 "repair_grid":"deploy_stake",
 "push_deploy":"deploy_raft",
 "ricochet":"vfx_pixel_explosion",
 "column_barrage":"vfx_pixel_explosion",
 "fork_net":"deploy_net",
 "sniper":"enemy_carrier",
 "shotgun":"vfx_pixel_explosion",
 "cannon_chain":"vfx_pixel_explosion",
 "pierce_line":"enemy_warship",
 "burn_row":"vfx_pixel_explosion",
 "lane_shift":"sea_current_ribbon",
 "vortex_pull":"enemy_maelstrom",
 "swap_wind":"enemy_zigzag",
 "surge_push":"sea_current_ribbon",
 "raise_reef":"sea_reef_rock",
 "reroute_current":"sea_current_ribbon",
 "lure_fleet":"sea_lantern_lotus",
 "lone_charge":"enemy_raid",
}
const GRID_LINES := {
 "lay_stake":["空格布拒马 · 耐久16", "阻航 · 撞船反伤6"],
 "lay_mine":["空格埋雷", "九宫真伤14 · 灼烧4"],
 "lay_raft":["空格放灯筏", "同航道驱离6 · 照路"],
 "lay_net":["空格沉铁网", "踏入定身1 · 破绽2"],
 "lay_straw":["耐久18 · 吸引远炮", "每受击抽1 · 生飞火矢"],
 "mine_link":["引爆全场水雷", "每颗扩至 5×5"],
 "repair_grid":["装置全回满", "护盾 +6"],
 "push_deploy":["所有装置左移1", "撞舰8 · 陷阱也触发"],
 "ricochet":["三格斜线跳弹", "驱离 12 / 8 / 4"],
 "column_barrage":["整列三格", "各驱离10"],
 "fork_net":["前方三格 · 迟滞1", "向右拉扯1格"],
 "sniper":["单体驱离10", "0–1列双倍"],
 "shotgun":["随近门距离增伤", "门前驱离20"],
 "cannon_chain":["单体驱离9", "击沉向右续击"],
 "pierce_line":["前舰驱离6", "右邻穿甲12"],
 "burn_row":["整行火海2回合", "入列灼烧4"],
 "lane_shift":["上下推1格", "触发互撞与海格"],
 "vortex_pull":["邻近八格聚向中心", "互撞双方真伤8"],
 "swap_wind":["依次选两艘船", "互换各自船位"],
 "surge_push":["向左连退两格", "沿途每撞追加伤害"],
 "raise_reef":["指定空白海格", "永久生成暗礁"],
 "reroute_current":["选暗流再指方向", "永久改变漂移方向"],
 "lure_fleet":["全敌前移1", "每艘体力+1、抽1"],
 "lone_charge":["选敌撞同航道后排", "每撞双方真伤8"],
}
const GRID_FOES := {
 "T31":"enemy_zigzag",
 "T32":"enemy_boarder",
 "T33":"enemy_carrier",
 "T34":"enemy_trebuchet",
 "T35":"enemy_warship",
 "T36":"enemy_diver",
 "T37":"enemy_smoke",
 "T38":"enemy_raid",
 "T39":"enemy_maelstrom",
 "T40":"enemy_merchant",
 "T41":"enemy_boarder","T42":"enemy_warship","T43":"enemy_merchant","T44":"enemy_raid",
}
const Catalog=preload("res://scripts/ancient/night_watch/nw_card_catalog.gd")
static var SPEC:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/ancient/night_watch/card_spec_v13.json"))
static var CARDS:Dictionary=_all_cards()
static func _all_cards() -> Dictionary:
 var all:Dictionary=LEGACY_CARDS.duplicate(true)
 for id in Catalog.ROWS:
  var row:Array=Catalog.ROWS[id]
  all[id]=[SPEC[id].name,row[0],row[1],row[2].duplicate(true)]
 return all

const LEGACY_CARDS := {
 "chain_link":["铁索连环",0,1,{"grid":"tactic_pair"}],
 "deflect_bow":["借刀偏舵",0,1,{"grid":"tactic_unit"}],
 "sluice_flush":["开闸泄洪",3,2,{"grid":"tactic_lane"}],
 "lure_dark":["灭灯诱礁",2,0,{"grid":"tactic_lane"}],
 "ignite_barrel":["引线点爆",1,1,{"grid":"tactic_blast"}],
 "meld_card":["拆木熔铸",4,1,{"overhaul":"meld"}],
 "peek_tide":["观潮镜",2,0,{"overhaul":"peek","draw":1}],
 "invert_tide":["逆潮令",3,1,{"overhaul":"invert"}],
 "force_tide":["催潮鼓",4,1,{"overhaul":"advance"}],
 "lay_stake":["布设拒马", 0, 1, {"grid": "deploy"}],
 "lay_mine":["埋设浮水火雷", 1, 1, {"grid": "deploy"}],
 "lay_raft":["放流鱼灯筏", 2, 1, {"grid": "deploy"}],
 "lay_net":["沉放铁索拦网", 3, 0, {"grid": "deploy"}],
 "lay_straw":["草船借箭", 3, 2, {"grid": "deploy"}],
 "mine_link":["水雷连环引", 1, 1, {"grid": "global"}],
 "repair_grid":["木桩修缮", 0, 1, {"grid": "global"}],
 "push_deploy":["潮推木筏", 2, 1, {"grid": "global"}],
 "ricochet":["斜线跳弹炮", 0, 2, {"grid": "diagonal"}],
 "column_barrage":["列阵齐轰", 0, 2, {"grid": "column"}],
 "fork_net":["三叉渔网", 3, 1, {"grid": "fan"}],
 "sniper":["远海重狙", 0, 2, {"grid": "unit"}],
 "shotgun":["近门散弹", 1, 2, {"grid": "unit"}],
 "cannon_chain":["炮火连珠", 0, 1, {"grid": "unit"}],
 "pierce_line":["隔山打牛", 0, 2, {"grid": "pierce"}],
 "burn_row":["火油封道", 1, 1, {"grid": "lane"}],
 "lane_shift":["横浪换道", 3, 1, {"grid": "shift"}],
 "vortex_pull":["回水大漩涡", 3, 2, {"grid": "blast"}],
 "swap_wind":["借风换位", 2, 1, {"grid": "swap"}],
 "surge_push":["顺流急推", 3, 1, {"grid": "push"}],
 "raise_reef":["暗礁隆起", 0, 1, {"grid": "empty"}],
 "reroute_current":["急流改道", 3, 0, {"grid": "current"}],
 "lure_fleet":["空城诱敌", 2, 0, {"grid": "global"}],
 "lone_charge":["孤舟冲阵", 3, 2, {"grid": "lane_unit"}],
 "stone": ["石墙护墩", 0, 1, {"base": 5, "gate": 8}],
 "winch": ["铁索绞盘", 0, 2, {"base": 6, "gate": 13, "fortify": 12}],
 "drum": ["横闸反鼓", 0, 2, {"base": 6, "gate": 10, "riposte": 0.8}],
 "signal": ["望台火铳", 0, 1, {"base": 5, "disperse": 8}],
 "watch": ["斥候望台", 0, 1, {"base": 5, "delay": 1}],
 "bastion": ["水门石鼓", 0, 3, {"base": 9, "gate": 21, "fortify": 25}],
 "formation": ["封水成阵", 0, 2, {"base": 6, "disperse": 14, "chain": 3}],
 "bread": ["双锅热麦饼", 1, 1, {"base": 6, "warm": 2, "morale": 2}],
 "ginger": ["药铺姜汤", 1, 1, {"base": 5, "warm": 3}],
 "kitchen": ["街坊煮粥", 1, 2, {"base": 6, "warm": 3, "morale": 4}],
 "rice": ["义仓分粮", 1, 2, {"base": 8, "morale": 5}],
 "feast": ["河街长桌", 1, 3, {"base": 9, "morale": 7, "chain": 4}],
 "neighbors": ["喊邻共守", 1, 1, {"base": 5, "morale": 3}],
 "herbs": ["温粥驱寒", 1, 0, {"base": 2, "warm": 1}],
 "ribs": ["扎稳竹骨", 2, 1, {"base": 5, "light": 1}],
 "fish_lamp": ["鱼灯引渡", 2, 2, {"base": 8, "light": 1, "light_bonus": 2}],
 "echo": ["水镜回响", 2, 1, {"base": 5, "echo": 3}],
 "paired": ["两岸对灯", 2, 2, {"base": 6, "light": 2, "echo": 4}],
 "court": ["满城鱼灯", 2, 3, {"base": 12, "light": 2, "light_bonus": 3}],
 "star": ["碎雨提灯", 2, 0, {"base": 2, "light_bonus": 1}],
 "shrine": ["祠灯遥应", 2, 2, {"base": 8, "morale": 2, "echo": 6}],
 "rope": ["借浪收绳", 3, 1, {"base": 5, "draw": 2}],
 "salvage": ["捞起浮木", 3, 1, {"base": 5, "salvage": 1}],
 "shortcut": ["抄近穿涡", 3, 0, {"base": 2, "shortcut": 1}],
 "escorts": ["逐舟护送", 3, 1, {"base": 5, "escort": 1}],
 "sails": ["顺潮放船", 3, 2, {"base": 8, "ship_mult": 2}],
 "nets": ["横江张网", 3, 2, {"base": 6, "disperse": 13, "draw": 1}],
 "ferry": ["合舟进闸", 3, 3, {"base": 12, "draw": 2, "chain": 3}],
 "step": ["稳步安渡", 4, 1, {"base": 6}],
 "shout": ["河上喊号", 4, 0, {"base": 2, "morale": 2}],
 "release": ["开闸泄洪", 4, 0, {"tide": -2, "flat": -4}],
 "chill": ["湿寒", 4, 0, {"chill": 1}],
 "oil": ["火油污", 4, 1, {"oil":1}],
 "torch": ["递火把", 2, 0, {"base":2,"move_light":1}],
 "gate_cannon": ["以闸代炮", 0, 2, {"special": "gate_cannon"}],
 "grow": ["吞浪成长", 0, 1, {"special": "grow"}],
 "counter": ["铁壁反攻", 0, 1, {"special": "counter"}],
 "lure": ["诱敌入闸", 0, 0, {"special": "lure"}],
 "jack": ["千斤顶闸", 0, 2, {"special": "jack"}],
 "salvo": ["望台齐射", 0, 2, {"special": "salvo"}],
 "red_river": ["孤注一掷·满江红", 1, 1, {"special": "red_river"}],
 "united": ["万众同心", 1, 2, {"special": "united"}],
 "double_wok": ["热锅翻倍", 1, 1, {"special": "double_wok"}],
 "market_lights": ["夜市通明", 1, 0, {"special": "market_lights"}],
 "hearths": ["百家灶火", 1, 2, {"special": "hearths"}],
 "warm_city": ["借火暖城", 1, 1, {"special": "warm_city"}],
 "triple": ["水门三响", 2, 2, {"special": "triple"}],
 "borrow_lamps": ["全城借灯", 2, 1, {"special": "borrow_lamps"}],
 "burn_lamps": ["灯海爆燃", 2, 2, {"special": "burn_lamps"}],
 "swim": ["灵鱼游阵", 2, 0, {"special": "swim"}],
 "tang": ["奉汤公灯", 2, 2, {"special": "tang"}],
 "prayer": ["祈愿长明", 2, 1, {"special": "prayer"}],
 "fire_chain": ["连环借火", 3, 1, {"special": "fire_chain"}],
 "steal": ["顺手牵羊", 3, 0, {"special": "steal"}],
 "reverse": ["逆流狂澜", 3, 1, {"special": "reverse"}],
 "recall": ["赌船满载", 3, 1, {"special": "recall"}],
 "rapid": ["急流连桨", 3, 0, {"special": "rapid"}],
 "blind": ["漂流盲盒", 3, 1, {"special": "blind"}],
 "horn_shot": ["狙击号角", 0, 1, {"special": "horn_shot"}],
 "powder_fuse": ["引火殉爆", 1, 1, {"special": "powder_fuse"}],
 "borrow_plate": ["借甲还盾", 0, 1, {"special": "borrow_plate"}],
 "purify_embers": ["净油成焰", 1, 1, {"special": "purify_embers"}],
 "line_spear": ["破阵长枪", 0, 2, {"special": "line_spear"}],
 "paired_watch": ["双灯照影", 2, 1, {"special": "paired_watch", "light": 1}],
 "iron_hawser": ["铁索锁船", 3, 1, {"special": "iron_hawser"}],
 "common_shout": ["义民齐呼", 1, 0, {"special": "common_shout", "morale": 2}],
 "rescue_flare": ["引灯救舟", 2, 1, {"special": "rescue_flare", "light": 1}],
 "hot_rivet": ["灼甲钉", 1, 1, {"special": "hot_rivet"}],
 "lamp_screen": ["灯阵屏障", 2, 1, {"special": "lamp_screen"}],
 "tailwind_sails": ["护航顺帆", 3, 1, {"special": "tailwind_sails", "flat": 6}],
}
const THREATS := {
 "T41":["火药连环桶船","敌",8,0,0,0,99,"近门造成 10 城灯损失；沉没或撞击引爆九宫 16 真伤。",12,7],
 "T42":["铁首重冲船","敌",26,0,0,0,99,"正面直伤减免八成；碰撞、眩晕、火海和偏舵可破局。",18,13],
 "T43":["伪装暗哨船","敌",12,0,0,0,99,"暗航道伪装民船；亮灯即现形眩晕，放行损失 4 城灯。",12,8],
 "T44":["飞钩夺牌艇","敌",14,0,0,0,99,"挂走最贵手牌；击沉或打断后原牌 0 费归还。",13,8],
 "T31":["斜行风帆艇", "敌", 16, 0, 0, 0, 99, "斜行换道；抵达门前撞闸。", 13, 7],
 "T32":["跳帮轻舟", "敌", 15, 0, 0, 0, 99, "跳过拒马和铁网；抵达门前撞闸。", 13, 7],
 "T33":["载舟大船", "敌", 26, 0, 0, 0, 99, "停在远海，从上下空格放出抢滩快船。", 13, 7],
 "T34":["投石楼船", "敌", 20, 0, 0, 0, 99, "隔海砸掉 4 城灯；拉到近礁或门前暴露破绽。", 13, 7],
 "T35":["双格巨型福船", "敌", 44, 0, 0, 0, 99, "占同航道两格，碾碎拒马，范围攻击与火海加倍。", 13, 7],
 "T36":["潜水暗蛙", "敌", 14, 0, 0, 0, 99, "偶数回合潜水躲单体；水雷、十字炮和暗流会震出水面。", 13, 7],
 "T37":["迷雾烟船", "敌", 18, 0, 0, 0, 99, "经过留下两回合海雾，雾内单体伤害减半。", 13, 7],
 "T38":["抢滩快船", "敌", 12, 0, 0, 0, 99, "每回合推进两格；到门前夺 15 钱，钱不足就熄一盏鱼灯。", 13, 7],
 "T39":["涡流巨浪", "水", 22, 0, 0, 0, 99, "前进时把同列邻航道船只卷向本行。", 13, 7],
 "T40":["护航商船", "民", 12, 0, 0, 0, 99, "慢速前进，会被碰撞与范围波及；进门奖励 65 过门与随机遗物。", 0, 0],
 "T01": ["漂流木排", "水", 10, 12, 0, 0, 1, "本回撞闸 12 后碎裂。驱离 10 或捞起都能阻止。", 6, 0],
 "T02": ["暗流湿寒", "水", 0, 0, 0, 0, 99, "每回合向抽牌堆塞 1 张湿寒，两次暖食解除。", 0, 0],
 "T03": ["哨探小舟", "敌", 14, 0, 0, 0, 3, "照灯标记 → 快攻撞闸 9 → 吹哨呼援。", 10, 6],
 "T04": ["浓雾", "水", 0, 0, 0, 0, 2, "民船安渡 ×0.7，手牌上限 −1。两盏灯驱雾。", 8, 0],
 "T05": ["急流漩涡", "水", 0, 0, 0, 0, 2, "首牌多耗 1 体力。抄近穿涡或按 V 花 1 体力解围。", 0, 0],
 "T06": ["险堤缺口", "水", 16, 6, 0, 0, 3, "先松动再冲击，决口撞闸 12。", 14, 0],
 "T07": ["水匪快桨", "敌", 16, 0, 0, 0, 3, "先掠进，再从侧面撞闸 6，其中一半穿盾。", 12, 0],
 "T08": ["火油掷弹船", "敌", 18, 0, 0, 0, 4, "泼油塞入两张火油污，再投火罐烧 4 城灯；每张手中火油污再烧 1。", 20, 7],
 "T09": ["流民小舟", "民", 0, 0, 0, 0, 2, "花 6 城灯或 8 过门救人，获得 25 过门、8 钱并抽 1 张。", 25, 8],
 "T10": ["雨幕", "水", 0, 0, 0, 1, 99, "天象 · 不可击沉。民船 ×0.8、每回合城灯 −1；点亮 3 盏鱼灯自动抵消。", 0, 0],
 "T11": ["穿巷风门", "主", 32, 0, 0, 0, 99, "起风减民心，急风熄灯，风眼吹散鱼灯但会露出破绽。", 28, 12],
 "T12": ["百年洪峰", "主", 40, 0, 0, 0, 99, "三阶段逐步升高撞闸压力。回水时露出破绽。", 40, 16],
 "T13": ["倭寇突袭", "敌", 25, 0, 0, 0, 3, "抢潮突进，随后撞闸 12，三成穿盾。", 21, 10],
 "T14": ["船影疑云", "水", 0, 0, 0, 0, 1, "驱离值 −2。军防破疑，恢复 1 更漏。", 0, 0],
 "T15": ["黑帆倭酋", "主", 44, 0, 0, 0, 5, "夺牌 → 撞闸 10 并烧 3 灯 → 补甲 12。击退归还扣牌；撤退后可赎回。", 18, 14],
 "T16": ["护舷号令船", "敌", 32, 0, 0, 0, 4, "初始铁甲 10。号令敌舰加甲 6、下回伤害 +3；再开炮、修甲。", 20, 18],
 "T17": ["分裂浮木群", "水", 15, 0, 0, 0, 3, "漂浮分裂出小木排，下一回合撞闸 10。", 16, 12],
 "T18": ["快桨夹击", "敌", 24, 0, 0, 0, 4, "包抄准备；下一回合撞闸两次，每次 7。", 18, 14],
 "T19": ["窃油水鬼", "水", 16, 0, 0, 0, 3, "伺机后偷 3 城灯，三盏鱼灯可吓退。", 12, 9],
 "T20": ["着火民船", "民", 0, 0, 0, 0, 2, "6 护盾或 1 体力扑火，奖 45 过门、30 钱并抽 1 张。", 45, 30],
 "T21": ["暗礁旋流", "水", 14, 0, 0, 0, 3, "卷流扰乱一张牌的费用；下一回合拍岸 5。", 12, 8],
 "T22": ["迷雾幽船", "敌", 23, 0, 0, 0, 4, "先藏踪再撞闸 8；每次至多受 10 驱离。", 18, 12],
 "T23": ["潮汐巨浪", "水", 18, 0, 0, 0, 3, "浪头蓄起再拍岸 6；满潮升至 10，枯潮退散。", 16, 10],
 "T24": ["火油连环船阵", "主", 40, 0, 0, 0, 99, "先塞三张火油污，再纵火并自受灼烧、暴露破绽。", 30, 16],
 "T25": ["重护舷领船", "主", 42, 0, 0, 0, 99, "初始铁甲 14。指挥加甲、开重炮，转舵时露出破绽。", 30, 16],
 "T26": ["冲角撞船", "敌", 22, 0, 0, 0, 4, "先蓄力，下回合撞闸 18。趁上膛先驱离或迟滞。", 17, 11],
 "T27": ["倭寇号角艇", "敌", 14, 0, 0, 0, 5, "其他敌船每次伤害 +2。击退后敌舰全队迟滞一回合。", 11, 7],
 "T28": ["覆棚护卫船", "敌", 26, 0, 0, 0, 5, "带 12 铁甲。上下左右相邻敌舰所受驱离减半；眩晕时失效。", 18, 12],
 "T29": ["潜行水鬼", "水", 15, 0, 0, 0, 5, "不撞闸。轮流熄一盏鱼灯、削两层民心。", 13, 7],
 "T30": ["火攻连环船", "敌", 16, 0, 0, 0, 4, "投火罐。击退时九宫殉爆，周围八格敌舰各受 10 无视铁甲的驱离。", 14, 9],
}
const INTENTS := {
 "T41":[["ram","近门爆桶",0,10]],
 "T42":[["ram","铁首冲撞",13,0]],
 "T43":[["ram","暗哨突袭",8,0]],
 "T44":[["ram","飞钩撞闸",7,0]],
 "T31":[["ram", "斜帆逼近", 7, 0]],
 "T32":[["ram", "越桩跳帮", 8, 0]],
 "T33":[["resupply", "邻格放出快艇", 0, 0]],
 "T34":[["stone_projectile", "隔海抛石", 0, 4]],
 "T35":[["ram", "巨舰碾压", 18, 0]],
 "T36":[["ram", "蛙艇潜袭", 6, 0]],
 "T37":[["ram", "烟幕逼近", 7, 0]],
 "T38":[["raid", "抢滩夺钱", 0, 0]],
 "T39":[["ram", "巨浪冲闸", 12, 0]],
 "T40":[["sail", "护航商船", 0, 0]],
 "T01": [["crash", "撞闸后碎裂", 12, 0]],
 "T02": [["chill", "寒浪 · 塞湿寒", 0, 0]],
 "T03": [["mark", "照灯 · 弱防 +1", 0, 0], ["ram", "快攻撞闸", 9, 0], ["summon", "吹哨 · 召哨探小舟", 0, 0]],
 "T04": [["wait", "照亮两灯即可驱雾", 0, 0]],
 "T05": [["wait", "首牌加费 · V 解围", 0, 0]],
 "T06": [["wait", "水桩松动 · 下回撞闸", 0, 0], ["ram", "决口撞闸", 12, 0]],
 "T07": [["wait", "快桨贴岸 · 准备侧撞", 0, 0], ["pierce", "侧撞 · 半数穿盾", 6, 0]],
 "T08": [["oil", "泼火油 · 塞污牌 2", 0, 0, 2], ["ignite", "投火罐", 0, 4]],
 "T09": [["wait", "等待护送 · G 救人", 0, 0], ["refugee", "冲散 · 民心 −2", 0, 0]],
 "T10": [["rain", "雨幕遮灯", 0, 1]],
 "T11": [["gust", "穿堂风 · 民心 −2", 0, 0], ["gust", "急风熄灯", 0, 3], ["squall", "风眼 · 吹灭两鱼灯", 0, 0]],
 "T13": [["wait", "抢潮 · 下回突袭", 0, 0], ["pierce", "破围侧撞", 12, 0]],
 "T14": [["wait", "疑云 · 驱离减 2", 0, 0]],
 "T15": [["hook", "抛钩 · 扣押一张牌", 0, 0], ["cannon", "连环火炮", 10, 3], ["armor", "铁壁蓄力 · 铁甲 +12", 0, 0, 12]],
 "T16": [["command", "全军加盾 +6", 0, 0], ["cannon", "重炮轰闸", 14, 0], ["armor", "修整 · 铁甲 +10", 0, 0, 10]],
 "T17": [["split", "分裂 · 召一张木排", 0, 0], ["ram", "浮木齐撞", 10, 0]],
 "T18": [["wait", "两翼包抄 · 下回连撞", 0, 0], ["double", "连撞两次", 7, 0]],
 "T19": [["wait", "伺机 · 三灯驱鬼", 0, 0], ["ignite_ghost", "窃油", 0, 3]],
 "T20": [["wait", "着火 · G 扑火", 0, 0], ["wait", "最后一回 · G 扑火", 0, 0]],
 "T21": [["eddy", "暗礁乱流 · 扰乱牌费", 0, 0], ["ram", "回流拍岸", 5, 0]],
 "T22": [["wait", "藏入雾中 · 单击上限 10", 0, 0], ["ram", "船影撞闸", 8, 0]],
 "T23": [["wait", "卷浪 · 满潮增强", 0, 0], ["ram", "浪头拍岸", 6, 0]],
 "T24": [["oil", "连环泼油 · 塞污牌 3", 0, 0, 3], ["inferno", "全面纵火 · 自灼破绽", 0, 6]],
 "T25": [["command", "舰队号令 · 铁甲 +6", 0, 0], ["cannon", "旗舰炮击", 16, 0], ["recede", "转舵 · 露出破绽", 0, 0]],
 "T26": [["wait", "蓄力：下回猛撞 −18", 0, 0], ["ram", "冲角猛撞", 18, 0]],
 "T27": [["wait", "号角 · 友舰伤害 +2", 0, 0], ["ram", "护号轻撞", 5, 0]],
 "T28": [["wait", "并船掩护 · 邻舰获掩护", 0, 0], ["ram", "挤闸", 8, 0]],
 "T29": [["snuff_fish", "灭灯 · 熄 1 盏鱼灯", 0, 0], ["demoralize", "扰心 · 民心 −2", 0, 0]],
 "T30": [["ignite", "投掷火罐", 0, 3]],
}
const FLOOD_INTENTS := [[["wait", "暗涌 · 下回撞闸 −8", 0, 0], ["ram", "第一浪撞闸", 8, 0]], [["undertow", "暗流削弱护盾上限", 0, 0], ["ram", "第二浪撞闸", 11, 0]], [["recede", "回水 · 露出破绽", 0, 0], ["ram", "洪峰撞闸", 13, 0], ["ram", "最后一浪", 10, 0]]]
const COMMANDERS:=[
 ["水门旗手","装置遭毁或挡船：向同航道最前敌舰补一发 4 点补铳。"],
 ["灶主阿秀","敌舰击沉时，将剩余灼烧传给正交相邻敌舰。"],
 ["灯匠陈伯","首次凑成任一灯阵图样，本回合手牌费用 −1。"],
 ["水师老周","双船互撞或触礁抽 1 张，每回合最多 2 次。"],
]
const PACTS:={
 "fog":["浓雾封外海",2,"外海两列起雾，鱼灯、鱼灯筏或信号可照亮。"],
 "march":["倭寇急行军",2,"每战首波多一艘快桨船，推进额外一格。"],
 "fire":["赤潮火海",1,"中道开战即燃，进入或泊于其中会灼烧。"],
 "whirl":["潮涌乱流",2,"每回合海面暗流顺时针转向。"],
 "stand":["残灯死守",3,"开局少 4 城灯，全歼所有波次方可取胜。"],
 "isolate":["孤城断援",2,"开局随机一枚支援印章损毁。"],
}
const BREAKERS:={
 "X01":["断盾铜更","更漏上限 6，每回合多 1 更漏；无法获得护盾。",3],
 "X02":["瓮底余火","友方装置被毁时九宫真伤 10；拒马每次挡船多损 2 耐久。",3],
 "X03":["八格船匣","手牌上限至少 8；每打两牌，最左敌舰立即向城推进一格。",3],
 "X04":["退潮铳膛","单体驱离 −2，命中幸存敌舰后向外海击退一格。",3],
 "X05":["裂釉汤碗","每回合首次有城灯恢复时抽 1 张；每次恢复少 1 城灯。",3],
 "X06":["逆潮鱼尺","刻灯点亮额外给过门；每次点亮实际新增鱼灯时潮位 +1。",3],
 "X07":["薄底连筏","新部署装置 +4 耐久；每次部署使最前敌舰获得 2 铁甲。",3],
 "X08":["朱绳暗扣","双船互撞双方额外 4 真伤；每次互撞消耗 1 护盾。",3],
 "X09":["借火印","敌舰击沉多得 3 过门；每次击沉潮位 +1。",3],
 "X10":["回风阵灯","纵列灯桥在回合末额外 +3 过门，失去 1 民心。",3],
 "X11":["急汛舵图","每回合首次抽牌额外抽 1 张；从第二更起每战首手少 1 张。",3],
 "X12":["湿石碑衣","每次破甲多回 1 更漏；破甲后护盾损耗 3。",3],
}
const BASE_RELICS := {
 "R55":["水雷工坊", "开战预埋两枚随机落点的水雷。", 3],
 "R56":["草船借箭谱", "草船每次受击另获一点体力。", 3],
 "R57":["跳弹炮膛", "单体炮击沿右邻格追加一半炮伤。", 3],
 "R58":["暗礁海图", "增生两块暗礁，触礁真伤翻倍。", 3],
 "R59":["连环铁索", "双船互撞真伤由八升到十四。", 3],
 "R60":["火海助燃", "火海多留一回合，施加的灼烧翻倍。", 3],
 "R61":["桩工铁槌", "拒马额外增加六点耐久。", 1],
 "R62":["鱼灯筏灯油", "灯筏每回驱离伤害加三。", 1],
 "R63":["商路文牒", "护航商船另外奖励二十过门。", 3],
 "R64":["藏网重铅", "铁网定身延长至两回合。", 1],
 "R01": ["英桥青灯", "本回合首牌少 1 费。", 1],
 "R02": ["古水门铜锁", "保留 50% 剩余闸防。", 3],
 "R03": ["汤公祈安锣", "累计获得 5 层民心抽 1 张。", 3],
 "R04": ["望台铜镜", "驱离 +3。", 1],
 "R05": ["铁索绞盘", "每回合开场 +4 闸防。", 1],
 "R06": ["阿秀的铜锅", "暖食额外 +1 灯火。", 1],
 "R07": ["陈伯竹骨刀", "每点亮一盏灯额外 +2 安渡。", 1],
 "R08": ["老周的旧蓑衣", "每回合首张舟楫牌免费。", 3],
 "R09": ["义仓钥匙", "每更开始 +8 固定安渡。", 1],
 "R10": ["药铺百子柜", "每更开始 +2 灯火。", 1],
 "R11": ["宗族祠堂灯", "民心不再自然冷却。", 6],
 "R12": ["白灯令旗", "同流派第三张牌额外 +15 安渡。", 3],
 "R21": ["潮信图","提前看到本更的潮位循环。",1],
 "R22": ["铁尺","碑位上限增至三块。",3],
 "R23": ["宗祠灯笼","民心动员只消耗四层。",3],
 "R24": ["望台铜钟","每回合首次驱离 ×1.5。",3],
 "R25": ["老周的系缆木楔","免去满潮两点闸防损耗。",1],
 "R26": ["灯油桶","每条航道多一盏备用鱼灯；四条航道各有至少两盏灯时可巡江。",3],
 "R27": ["倭刀残片","击破敌船额外得十枚守夜钱。",1],
 "R28": ["一坛老酒","更间额外恢复两点灯火。",1],
 "R29": ["刻碑匠的凿子","刻碑免守夜钱。",3],
 "R30": ["军中文书","每更首张军防牌的效果 ×1.5。",3],
 "R31": ["汤和神像","达到守成条件后撤离，保留全额铜钱。",6],
 "R32": ["十三家牌位","每更首轮复制一张手牌，本轮复制牌免费。",6],
 "egg_deepseek_whale": ["深思大蓝鲸", "提前结束回合，保留手牌。下回合牌效 ×2。", 6],
 "egg_doubao": ["河里捞出的豆包", "每回合生成一张随机零费临时牌。", 6],
 "egg_meme_naiwa": ["抽象奶娃", "每更首张湿寒变成 +15 安渡。", 6],
 "egg_meme_yellow_dino": ["叉腰黄胖龙", "开场 +6 闸防，民心冷却改为 −2。", 6],
 "R33": ["燕尾风佩", "每回合第三张零费牌使本回合后续过门倍率增加五成。", 3],
 "R34": ["双字石模", "额外一个碑位，最多四块。", 3],
 "R35": ["朱砂砚", "锻造或领赏时，暴击附魔出现概率翻倍。", 3],
 "R36": ["余烬令", "每弃一张牌，对最左可驱离威胁造成 2 驱离。", 3],
 "R37": ["潮汛铜铃", "满潮开场回复 1 体力。", 3],
 "R38": ["赏船金牌", "险水精英的守夜钱赏金翻倍。", 6],
 "R39": ["归舟签", "救下燃烧民船后再得 15 守夜钱。", 3],
 "R40": ["晴雨斗笠", "雷暴不再扣城灯，天雷仍会驱离敌船。", 3],
 "R41": ["拨浪鱼灯", "每场战斗开场点亮一盏鱼灯。", 3],
 "R42": ["义仓药碗", "休整多恢复 4 城灯。", 1],
 "R43": ["铸铁商印", "船具铺每件货便宜 10 守夜钱。", 3],
 "R44": ["补闸木楔", "每场战斗第一回合加 8 护盾。", 3],
 "R45": ["连环火药引", "击退爆破船的连环溅射翻倍。", 6],
 "R46": ["破甲重锤", "每次破盾额外抽两张牌。", 3],
 "R47": ["缴获号角", "击退号角艇多获三层民心。", 3],
 "R48": ["水门暗桩", "新入场敌舰自带两层破绽。", 3],
 "R49": ["防潮松脂", "每场战斗抵消首次水鬼熄灯。", 3],
 "R50": ["民舟缆印", "每次拯救民船额外得十二过门。", 3],
 "R51": ["暖炉油盏", "每次净化污牌额外得两过门。", 1],
 "R52": ["水纹护符", "每场战斗开局带六点护盾。", 1],
 "R53": ["铜铃鱼阵", "敌方半血变招时点亮一盏鱼灯。", 3],
 "R54": ["渡口米券", "每次民心动员另得十二守夜钱。", 1],
}

static var RELICS:Dictionary=BASE_RELICS.merged(BREAKERS)
const LEGACY := {
 "shade": ["防风琉璃灯罩", "免受场地穿堂风的每回合熄灯。"],
 "rod": ["韧竹长竿", "首个可捞浮木多得 6 安渡。"],
 "spatula": ["熟铁好铲", "暖食安渡基数 +2。"],
 "shrimp": ["鲜虾麦饼配方", "双锅麦饼多暖 1 盏灯。"],
 "medicine": ["药铺老方", "开局额外 3 灯火上限与灯火。"],
 "chart": ["船行旧图", "每回合首张舟楫牌额外抽 1。"],
}
const EVENTS := {
 "E01":["药铺连夜煎姜汤","郎中把药炉搬到街口。守夜的人，总得喝口热的。",["姜汤：+4 灯火，清两张湿寒","双份：+7 灯火，下更首回合 −1 更漏","60 钱：+4 灯火，另留一包姜汤"]],
 "E02":["染坊旧布堵风口","染坊老板娘抱来一匹靛蓝旧布，叫大伙先堵风口。",["下更穿堂风失效","自制灯罩：灯火 −3","点亮两盏鱼灯"]],
 "E03":["西埠头无名漂流匣","老周捞起一只没有记号的木匣。",["不拆：+80 守夜钱","开匣：各半机会得传世遗物或损失 6 灯火、塞三张湿寒","借舟楫先掂匣，风险降至三成"]],
 "E04":["王氏旧书院借灯温书","书院几案上还留着半卷未写完的城防策。",["下更 +12 固定安渡","得青灯，下更首手为空","有两篇碑文时得精良遗物"]],
 "E05":["后巷护送迷路孩童","孩子蹲在墙根等娘，远处的灯一直晃。",["耗 2 灯火护送：民心 +4","托人带路：民心 −3，得 40 钱","烟火护送：耗 2 灯，+4 民心与下更 8 安渡"]],
 "E06":["老周私房船具摊","老周把船具摊开，说守夜钱得花在刀刃上。",["60 钱买牌：再三选一","选购器物：按件标价","50 钱：挑一张牌从牌库删去"]],
 "E07":["临水茶肆的赌局","掌柜摆好骰盅，手还护着桌脚的一盏灯。",["下更 +1 更漏","各半机会：钱翻倍或赔光","付 100 钱，任选一件器物"]],
 "E08":["义仓开仓放粮","长老站在义仓门口，把粮袋推到檐下。",["下更 +20 安渡，民心 +2","全放粮：民心 +6，守夜钱清零","换一张强化铁索绞盘"]],
 "E09":["水门望台的火铳","沈安擦去望台器械上的雨水，叫你看顾河心。",["收下望台火铳（驱离 10）","改装：驱离 16，费用 +1","70 钱：驱离 16，费用维持不变"]],
 "E20":["弃城的传闻","街坊议论，若门真守不住，也得先把人带进内城。",["安抚街坊：民心 +2","传开去：本局弃城奖励 +20%","50 钱：民心 +4"]],
 "E10": ["雷打沉船匣", "雷声掀起一口漆黑的箱子。老周拿桨拦在舷边。", ["捞浅处：+22 钱", "撬暗匣：可能获遗物，也可能碰上伏击", "推回河里：回 4 城灯"]],
 "E11": ["河街换灯会", "几家街坊带着没点过的鱼灯来试火。", ["点亮两盏灯", "花 18 钱换一件器物", "把灯送邻人：+5 民心"]],
 "E12": ["石匠临时开炉", "炉沿还留着一窄道红炭。石匠问，你要修什么？", ["进工坊选牌附魔", "补城灯 4", "付 25 钱换精良遗物"]],
 "E13": ["浅水里的灯信", "箬叶叠的小舟顶着雨靠岸，船里藏着一小截灯芯。", ["下场开局 +20 过门", "触发险水伏击，胜出领精英赏", "守住灯芯：下场首回合 +1 体力"]],
 "E14": ["茶棚赊账簿", "掌柜把账本推到面前，城里有些好意还没记。", ["收回旧账：+30 钱", "把钱留给街坊：+6 民心", "买一份热食：付 13 钱，回 8 城灯"]],
 "E15": ["塔铃与夜渡", "水上的铜铃响了两遍。第三遍常有人划船来。", ["接应：得一张附魔牌", "掩门：灯火 +3，下场首手少一张", "押 20 钱：拿到一件精良遗物"]],
 "E21": ["王氏宗门开义仓", "王氏祠门把守夜米袋抬到阶口。领粮有代价，也可以把米留给河街。", ["缴 18 钱领民舟缆印", "耗 2 城灯守米仓 · 得义民齐呼", "让粮给街坊 · 民心 +4"]],
 "E22": ["王氏祠前碑廊", "雨敲碑廊，廊下收着一纸筑堡旧图，记着城门暗桩。守夜人要在墨、铜与灯之间取舍。", ["付 22 钱拓录暗桩图 · 得水门暗桩", "耗 2 城灯赶拓 · 得破阵长枪", "收好旧图 · 下战过门 +12"]],
 "E23": ["宁村客护灯", "从宁村来的街坊带着祈安的灯，在水门帮着照路。鼓声还在，祈安灯火得有人护住。", ["献 3 城灯接铜铃鱼阵", "用鱼灯守夜 · 得双灯照影", "疏导人群 · 民心 +3"]],
 "E24": ["染坊煮松脂", "染坊老板从锅底挑出一团松脂，压低声说急潮里有东西会吹灭鱼灯。", ["付 16 钱领防潮松脂", "耗 2 城灯帮忙收锅 · 得净油成焰", "把干绳送来 · 下战体力 +1"]],
 "E25": ["药铺分姜蜡", "一盅姜汤，一盏油灯。伙计问是留火防潮，还是先给夜里冷透的人。", ["付 14 钱买姜蜡 · 回 8 城灯", "耗 2 城灯调暖炉 · 得暖炉油盏", "给巡河人送汤 · 民心 +3、回 2 城灯"]],
 "E26": ["米行深夜验秤", "米行的旧秤砣压着一纸渡口米券。借去得还钱，街坊也肯用力气换一袋米。", ["付 20 钱得渡口米券", "耗 2 城灯帮搬米 · 得护航顺帆", "替米行放船 · 下战过门 +18"]],
 "E27": ["西埠头锻缆船工", "老周的船工捞起一截铁索。急流里还能再捞一锤，不过得有人打着灯等。", ["付 23 钱得破甲重锤", "耗 3 城灯捞铁索 · 得铁索锁船", "给船工腾泊位 · 回 4 城灯"]],
 "E28": ["水门收缴旧角", "沈安从河面捞上一只湿号角。吹它能传信，也可能招来对岸的眼线。", ["缴 21 钱修整 · 得缴获号角", "耗 3 城灯试吹警讯 · 得狙击号角", "按住不吹 · 下战过门 +15"]],
}
const SPECIAL_NOTES := {"gate_cannon": ["清空护盾，对所有敌船造成双倍护盾的驱离。", 1, "×2"], "grow": ["加 6 护盾。本局每挡住一次冲击，这张牌再加 2 护盾。", 1, "+6"], "counter": ["护盾达到 15 时，抽两张牌，回一点体力。", 9, "+2"], "lure": ["最左威胁的敌势减半，下回合潮位升一级。", 5, "½"], "jack": ["本回合护盾上限翻倍，回合末护盾全部保留。", 1, "×2"], "salvo": ["对所有威胁驱离 8。每击退一个，回一点体力。", 5, "−8"], "red_river": ["消耗 4 城灯，本回合所有过门收益 ×2.5。", 3, "×2.5"], "united": ["每层民心立即换 3 过门。", 3, "×3"], "double_wok": ["民心翻倍，回合末额外扣 4 层。", 2, "×2"], "market_lights": ["本回合每出一张烟火牌，回 1 城灯。", 0, "+1"], "hearths": ["把手中所有暖食牌免费各打一次，原牌仍在手上。", 0, "×1"], "warm_city": ["弃掉其余手牌。每弃一张，+2 民心、+5 过门。", 3, "+5"], "triple": ["你手动打出的下一张牌连续触发三次。", 7, "×3"], "borrow_lamps": ["每盏亮灯抽一张牌，最多四张，并回 1 体力。", 9, "≤4"], "burn_lamps": ["熄灭全部鱼灯。每盏造成全场 12 驱离与 15 过门。", 5, "12"], "swim": ["重排鱼灯，再点亮一盏，立即结算灯阵图样。", 7, "+1"], "tang": ["灯阵已有图样时，得一件随机器物。", 10, "+1"], "prayer": ["本更鱼灯免受熄灯威胁，每回合末多亮一盏。", 7, "+1"], "fire_chain": ["本回合每打一张零费牌，随机让另一张手牌免费。", 4, "0"], "steal": ["夺取目标三分之一敌势，等量转为护盾和过门。", 5, "⅓"], "reverse": ["潮位反转为 5 减当前潮位，抽三张牌。", 9, "+3"], "recall": ["召回两张弃牌，本回合这两张费用各减 1。", 9, "+2"], "rapid": ["过门 +4。回合内额外抽过牌则 +12，并回 1 体力。", 3, "4/12"], "blind": ["手中加入两张其他流派的零费临时强牌。", 9, "+2"]}
const ENCHANTS := {"speed": ["神速", "费用少 1，最低 0。"], "double": ["双响", "打出时额外触发一次。"], "crit": ["暴击", "本牌数值产出 ×1.5，四舍五入。"], "retain": ["固守", "回合结束留在手中。"]}
const STARTERS := [["水门铁闸包", "gate_cannon", "winch", "铁索重闸", "R05", "叠盾筑闸，再把铁闸化作重炮。"], ["坊市烟火包", "red_river", "hearths", "双锅齐鸣", "R06", "热食稳住城灯，攒民心再放手一搏。"], ["百鱼灯阵包", "court", "beacon_run", "阿囡的小灯", "R07", "用小灯铺阵，让百鱼巡街。"], ["急流舟楫包", "fire_chain", "blind", "西埠捞暗匣", "R08", "零费连锁，把暗匣里的奇牌接上。"]]

const BOSS_PHASES := {
 "T11": ["风门裂了，护好鱼灯！", [["squall","风缝 · 吹灯露出破绽",0,0],["gust","阴风倒卷",0,5]]],
 "T25": ["列舰回舵，旗舰露舷！", [["recede","回舵 · 露出破绽",0,0],["cannon","旗舰近炮",17,0],["command","重整舰列 · 铁甲 +6",0,0]]],
 "T15": ["扔回扣牌。黑帆准备最后一撞！", [["wait","厚甲蓄势 · 下回猛撞 −16",0,0],["cannon","黑帆猛撞",16,3],["recede","落帆 · 露出破绽",0,0]]],
 "T24": ["火索断了，火船要反烧！", [["smolder","连船自灼 · 露出破绽",0,0],["inferno","回火纵烧",0,5]]],
}
const FORMATIONS := {
 "battle":[["T28","T27"],["T26","T20"],["T30","T16"],["T29","T09"],["T28","T08"]],
 "elite":[["T28","T27","T08"],["T26","T20","T29"],["T30","T16","T09"],["T28","T27","T30","T29"]],
}
const COUNTER_CARDS := ["horn_shot","powder_fuse","borrow_plate","purify_embers","line_spear","paired_watch","iron_hawser","common_shout","rescue_flare","hot_rivet","lamp_screen","tailwind_sails"]
const DERIVED := {
 "emergency_shot":["应急火铳",0,{"disperse":5}],
 "emergency_fence":["应急木栅",0,{"gate":6}],
 "ember":["飞火矢",1,{"disperse":5,"scorch":2}],
 "oar":["急流桨",3,{"base":4,"draw":1}],
 "spark_lamp":["小鱼灯",2,{"light":1}],
 # v13 补充设计：保留旧档 odd，豆包四变体使用独立 ID 与既有数值。
 "odd":["奶娃惊喜",4,{"base":15}],
 "odd_song":["渔歌答复",4,{"base":15}],
 "odd_dispel":["临时驱离",4,{"disperse":10}],
 "odd_soup":["热汤送达",4,{"warm":4}],
 "odd_cheer":["街坊应答",4,{"morale":2}],
}
const ODD_VARIANTS := ["odd_song","odd_dispel","odd_soup","odd_cheer"]
const EXHAUST := ["red_river","burn_lamps","gate_cannon"]
const GADGETS := ["姜汤包","铁楔","鱼灯油","火折子","铜锣","捞网","药囊","爆竹","家书","莲子羹"]
const GADGET_PRICES := [45,50,50,40,55,35,45,40,30,70]
const GADGET_NOTES := ["+2 灯 · 清除手中湿寒","固闸 12","+2 灯 · 点一盏鱼灯","+3 灯火","+3 层民心","抽两张牌","本回合每次漏伤 −3","驱离选中目标 8","弃所选牌 · 安渡 12 × 民心","未出牌时使用 · 本回合牌费 −1"]

const UPGRADES := {
 "stone":{"base":8,"gate":11},"winch":{"base":9,"gate":17},"drum":{"base":9,"gate":13},
 "signal":{"base":8,"disperse":12},"watch":{"base":8},"bastion":{"base":12,"gate":26},"formation":{"base":9,"disperse":18},
 "bread":{"base":9},"ginger":{"base":8},"kitchen":{"base":9},"rice":{"base":11},"feast":{"base":12},"neighbors":{"base":8},"herbs":{"base":5},
 "ribs":{"base":8,"light":2},"fish_lamp":{"base":11},"echo":{"base":8},"paired":{"base":9},"court":{"base":16},"star":{"base":5},"shrine":{"base":11},
 "rope":{"base":8,"draw":3},"shortcut":{"base":5},"sails":{"base":11},"ferry":{"base":15},"step":{"base":9},"shout":{"base":5},"torch":{"base":5}
}

static func card(id:String, upgraded:=false, variant:=0) -> Dictionary:
 if Catalog.ROWS.has(id):return Catalog.create(id,upgraded,SPEC)
 if DERIVED.has(id):
  var token:Array=DERIVED[id]
  return {"id":id,"name":token[0],"school":token[1],"effects":token[2].duplicate(),"cost":0,"free":true,"temporary":true,"upgraded":false}
 var row:Array=CARDS[id]
 var effects:Dictionary=row[3].duplicate(true)
 if id in EXHAUST:effects.exhaust=true
 match id:
  "signal":effects.vulnerable=2
  "watch":effects.weak=1
  "drum":effects.prepare=1
  "bread":effects.cleanse=1
  "ginger":effects.prepare=1
  "herbs":effects.cleanse=1
  "formation":effects.weak=1
  "market_lights":
   effects.derive="ember"
   effects.cleanse=1
  "rope":effects.derive="oar"
  "fish_lamp":effects.derive="spark_lamp"
  "kitchen","neighbors","hearths","warm_city":effects.cleanse=1
 var cost:int=int(SPEC.get(id,{}).get("cost",row[2]))
 if upgraded:effects.merge(UPGRADES.get(id,{}),true)
 if id=="signal" and variant>0:
  effects["disperse"]=10 if variant==1 else 16
  cost+=int(variant==2)
 return {"id":id,"name":row[0],"school":row[1],"cost":cost,"effects":effects,"upgraded":upgraded,"variant":variant,"type":SPEC.get(id,{}).get("type","守夜牌")}

static func name_of(id:String) -> String:
 if RELICS.has(id):return RELICS[id][0]
 if LEGACY.has(id):return LEGACY[id][0]
 return id

static func legacy_options(save) -> Array[String]:
 var options:Array[String]=[]
 var life:Dictionary=save.life_loop()
 for id in ["shade","rod","spatula"]:
  if life.upgrades.has(id):options.append(id)
 if life.recipes_unlocked.has("shrimp"):options.append("shrimp")
 if save.ancient_trace("hydrology_deduced",false):options.append("chart")
 if save.facts.get("guard",false):options.append("medicine")
 for id in save.ancient_trace("night_watch",{}).get("earned",[]):
  if RELICS.has(id) and not id in options:options.append(id)
 return options

static func legacy_description(id:String) -> String:
 return LEGACY[id][1] if LEGACY.has(id) else RELICS[id][1]
