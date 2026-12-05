extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const BOSSES := {4:["T11","T25"],7:["T15","T24"],9:["T12"]}
const MUTATORS := {
 "market":["暗市开闸","商铺六折，敌舰初始铁甲 +6"],
 "tide":["东潮急涌","潮汐每次两档，满潮安渡 ×1.6"],
 "fire":["星火燎原","驱离附加灼烧 2，城灯上限 −4"],
 "forge":["神工夜锻","战后必有附魔可选，精英分支加倍"],
 "last_stand":["破釜沉舟","每场首手 +1 张、首回合 +1 体力，无更间自动回血"],
}
const WATCH := [0,0,1,1,2,2,3,3,4,4]
const NAMES := {
 "battle":["东闸口","石桥","水街口","南堤"],
 "elite":["西埠头急流","暗礁渡口","外河拦索"],
 "workshop":["陈家鱼灯工坊","石匠坊"],
 "market":["老周私房摊","坊市船具铺"],
 "camp":["药铺","义仓"],
 "unknown":["后巷","河湾薄雾","临水茶肆"],
}
const SITE_IDS := {
 "东闸口":"gate_east","石桥":"stone_bridge","水街口":"river_street","南堤":"south_dike",
 "西埠头急流":"dock_west","暗礁渡口":"reef_ferry","外河拦索":"outer_river",
 "陈家鱼灯工坊":"chen_workshop","石匠坊":"masonry","老周私房摊":"zhou_stall",
 "坊市船具铺":"boatyard","药铺":"clinic","义仓":"granary","后巷":"alley","河湾薄雾":"fog_bend","临水茶肆":"teahouse",
}
const LABELS := {"battle":"守防","elite":"险水精英","workshop":"工坊","market":"船具铺","camp":"休整","unknown":"未知夜巡","boss":"首领"}
const WEATHER := {"storm":"雷暴夜","moon":"血月大潮"}
const MODIFIERS:={
 "bounty":["双倍赏金急援","本场胜赏翻倍"],
 "black_market":["隐藏黑市船商","船具摊再打七五折"],
 "stele_page":["失落古碑残页","战后附送一张附魔牌"]
}
var layers:Array=[]
var mutator:String
var floor:=-1
var lane:=-1

var pacts:Array=[]

func stars() -> int:
 var total:=0
 for id in pacts:total+=int(D.PACTS[id][1])
 return total

func _init(seed_value:int) -> void:
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 var twists:=RandomNumberGenerator.new()
 twists.seed=seed_value ^ 0x2b147
 mutator=MUTATORS.keys()[rng.randi_range(0,MUTATORS.size()-1)]
 var markets:=["workshop","market","camp","elite","unknown","battle"]
 _shuffle(markets,rng)
 var alternates:=["market","workshop","camp","elite","unknown","battle"]
 _shuffle(alternates,rng)
 var branch:=0
 for depth in range(WATCH.size()):
  var row:Array=[]
  var count:=1 if BOSSES.has(depth) else 2+rng.randi_range(0,1)
  var used:Array=[]
  for i in range(count):
   var boss:=""
   var kind:="battle"
   if BOSSES.has(depth):
    kind="boss"
    var choices:Array=BOSSES[depth]
    boss=choices[rng.randi_range(0,choices.size()-1)]
   elif depth>0:
    if i==0:kind=markets[branch%markets.size()]
    elif i==1:kind=alternates[branch%alternates.size()]
    elif mutator=="forge":kind="elite"
    else:kind=NAMES.keys()[rng.randi_range(0,NAMES.size()-1)]
   var names:Array=NAMES[kind].filter(func(name):return name not in used) if kind!="boss" else [D.THREATS[boss][0]]
   if names.is_empty():names=NAMES[kind]
   var title:String=names[rng.randi_range(0,names.size()-1)]
   used.append(title)
   var weather:=""
   if depth>0 and kind in ["boss","battle","elite","unknown"] and rng.randf()<0.28:
    weather="storm" if rng.randf()<0.5 else "moon"
   var modifier:=""
   if depth>0 and twists.randf()<0.44:
    if kind=="market":modifier="black_market"
    elif kind=="elite":modifier="bounty"
    elif kind in ["battle","boss"]:modifier="bounty" if twists.randf()<0.48 else "stele_page"
   var site_id:String=SITE_IDS[title] if boss.is_empty() else boss
   row.append({"id":site_id,"kind":kind,"title":title,"weather":weather,"links":[],"watch":WATCH[depth],"visited":false,"boss":boss,"modifier":modifier})
  if depth>0 and not BOSSES.has(depth):branch+=1
  layers.append(row)
  if depth==0:continue
  var previous:Array=layers[depth-1]
  for i in range(previous.size()):
   previous[i].links.append(i%count)
   var alternative:=rng.randi_range(0,count-1)
   if alternative not in previous[i].links:previous[i].links.append(alternative)
  for i in range(count):
   if not previous.any(func(node):return i in node.links):
    previous[rng.randi_range(0,previous.size()-1)].links.append(i)

static func biome(site:Dictionary,watch:int) -> String:
 match site.get("weather",""):
  "storm":return "storm"
  "moon":return "moon"
 if watch==4 and site.get("kind","")=="boss":return "moon"
 return "reef" if site.get("kind","")=="elite" else "clear"

func _shuffle(values:Array,rng:RandomNumberGenerator) -> void:
 for i in range(values.size()-1,0,-1):
  var j:=rng.randi_range(0,i)
  var item:Variant=values[i]
  values[i]=values[j]
  values[j]=item

func available() -> Array:
 if floor+1>=layers.size():return []
 return range(layers[0].size()) if floor<0 else layers[floor][lane].links

func select(index:int) -> Dictionary:
 if index not in available():return {}
 floor+=1
 lane=index
 layers[floor][lane].visited=true
 return layers[floor][lane]

