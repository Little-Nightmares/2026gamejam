extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Map=preload("res://scripts/ancient/night_watch/nw_map.gd")
const BOARD:=Rect2(34,25,892,430)
const MAP_MENU:=Rect2(809,76,90,26)
const COLORS:={"battle":"e9dfc7","elite":"e8aa48","workshop":"cfc09e","market":"f5cc74","camp":"e9dfc7","unknown":"cfc09e","boss":"f5cc74"}
const NODE_HINT:={"battle":"战胜后领赏钱与新牌","elite":"胜赏精良遗物、附魔牌和高额守夜钱","workshop":"附魔、折扣刻碑或删牌","market":"买牌、遗物和器物，也可付费删牌","camp":"补城灯或淬炼一张牌","unknown":"街头奇遇、沉箱赌注或伏击","boss":"首领守住全城驰援的下一段"}
const GLYPHS:={"battle":"防","elite":"险","workshop":"锻","market":"市","camp":"休","unknown":"？","boss":"首"}

static func point(map:Map,depth:int,lane:int) -> Vector2:
 var count:int=map.layers[depth].size()
 return Vector2(93+86*depth,clampf(236+(lane-(count-1)*0.5)*75+sin(depth*1.41)*15,155,326))

static func map_hit(map:Map,at:Vector2) -> int:
 var depth:=map.floor+1
 for lane in map.available():
  if Rect2(point(map,depth,lane)-Vector2(37,27),Vector2(74,55)).has_point(at):return lane
 return -1

static func map_draw(stage,map:Map,choice:int,mouse:Vector2) -> void:
 var paper:=Color("e9dfc7")
 stage._notice(BOARD.grow(6))
 var chart:=BOARD.grow(-7)
 stage.draw_texture_rect(stage.asset("night_watch","fortress_defense_map_bg"),chart,false,Color("cfc09e"))
 stage._lacquer(Rect2(49,39,861,39),false,Color("e9dfc7"))
 stage._lacquer(Rect2(51,419,858,26),false,Color("cfc09e"))
 stage.text("永昌堡 · 全城夜防布点",Vector2(61,66),26,paper)
 var local:Array=Map.MUTATORS[map.mutator]
 stage._fit("夜局变数 · "+local[0]+"　"+local[1],Vector2(62,94),532,13,Color("f5d298"))
 if stage.rules.s.has("surprises") and map.floor<0:
  stage._fit("惊喜起手　"+" / ".join(stage.rules.s.surprises),Vector2(62,111),580,11,Color("d9d5b8"))
 stage._fit("已赴 %d / 10　·　守夜钱 %d　·　城灯 %d / %d"%[map.floor+1,stage.rules.s.bank,roundi(stage.rules.s.lamp),stage.rules.s.max_lamp],Vector2(632,65),268,12,paper)
 var available:=map.available()
 var hovered:=map_hit(map,mouse)
 var focus_lane:=hovered if hovered>=0 else choice
 if focus_lane in available:
  var selected:Dictionary=map.layers[map.floor+1][focus_lane]
  var info:String=selected.title+" · "+NODE_HINT[selected.kind]
  if selected.weather!="":info+=" · "+Map.WEATHER[selected.weather]
  if selected.get("modifier","")!="":
   var twist:Array=Map.MODIFIERS[selected.modifier]
   stage._fit(twist[0]+" · "+twist[1],Vector2(592,94),307,12,Color("f5cc74"))
  stage._fit(info,Vector2(592,111),307,11,Color("f3cc8f"))
 for depth in range(1,map.layers.size()):
  for lane in range(map.layers[depth-1].size()):
   var origin:=point(map,depth-1,lane)
   var active:=depth-1==map.floor and lane==map.lane
   for link in map.layers[depth-1][lane].links:
    var destination:=point(map,depth,link)
    var visited:bool=map.layers[depth-1][lane].visited and map.layers[depth][link].visited
    stage.draw_line(origin,destination,Color("f5cc74") if active or visited else Color("cfc09e88"),2.0 if active or visited else 1.0,false)
 for depth in range(map.layers.size()):
  stage.center("%s更 · %02d"%[D.NUMERALS[Map.WATCH[depth]],depth+1],Vector2(93+86*depth,127),11,paper)
  for lane in range(map.layers[depth].size()):
   var node:Dictionary=map.layers[depth][lane]
   var at:=point(map,depth,lane)
   var hue:=Color(COLORS[node.kind])
   var reachable:=depth==map.floor+1 and lane in available
   var focus:=reachable and lane==focus_lane
   var point_at:=at.round()
   var badge:=Rect2(point_at-Vector2(17,17),Vector2(34,34))
   if node.kind in ["boss","elite"]:stage._seal(badge,Color.WHITE if reachable else Color("cfc09e"))
   else:stage._coin(badge,Color.WHITE if reachable else Color("cfc09e"))
   if reachable:
    var shine:=0.60+0.32*sin(Time.get_ticks_msec()*0.005)
    var gap:float=19 if focus else 17
    for sign in [-1,1]:
     var corner:=point_at+Vector2(sign*gap,-gap)
     stage.draw_line(corner,corner+Vector2(0,6),Color(Color("f5cc74"),shine),2)
     stage.draw_line(corner,corner+Vector2(-sign*5,0),Color(Color("f5cc74"),shine),2)
   stage.center("✓" if node.visited else GLYPHS[node.kind],point_at+Vector2(0,4),13,hue)
   stage.center(node.title,at+Vector2(0,28),11,paper if reachable or node.visited else hue)
   if node.weather!="":stage.center(Map.WEATHER[node.weather],at+Vector2(0,42),10,Color("eeb784"))
   if node.get("modifier","")!="":
    var twist:Array=Map.MODIFIERS[node.modifier]
    stage.center(twist[0],at+Vector2(0,54 if node.weather!="" else 42),9,Color("f5cc74"))
 stage.button(MAP_MENU,"菜单 · Esc")
 var labels:=["battle","elite","workshop","market","camp","unknown","boss"]
 for i in range(labels.size()):
  var kind:String=labels[i]
  stage.text(GLYPHS[kind]+"  "+Map.LABELS[kind],Vector2(67+121*i,405),12,Color(COLORS[kind]))
 stage.text("鼠标选点　·　方向键或十字键换点　·　 Enter / A 驰援",Vector2(66,437),12,paper)

static func starter_box(index:int) -> Rect2:
 return Rect2(218+(index%2)*265,161+(index/2)*105,251,94)

static func starters(stage,choice:int,mouse:Vector2) -> void:
 stage._notice(Rect2(187,73,586,349))
 stage._lacquer(Rect2(216,89,528,41),false,Color("e9dfc7"))
 stage.center("开局同行 · 四大流派",Vector2(480,116),24,Color("e9dfc7"))
 var local:Array=Map.MUTATORS[stage.rules.route.mutator]
 stage.center("夜局变数 · "+local[0]+"　"+local[1],Vector2(480,146),12,Color("e0d2b5"))
 for i in range(D.STARTERS.size()):
  var r:=starter_box(i)
  var row:Array=D.STARTERS[i]
  var hot:=choice==i or r.has_point(mouse)
  stage._notice(r,Color.WHITE if hot else Color("cfc09e"))
  stage._lacquer(Rect2(r.position+Vector2(58,9),Vector2(178,24)),hot)
  stage._seal(Rect2(r.position+Vector2(9,57),Vector2(32,26)),Color("f5cc74") if hot else Color("e9dfc7"))
  stage._fit("%d  %s"%[i+1,row[0]],r.position+Vector2(66,26),170,15,Color("f5dcae"))
  var card:=D.card(row[1])
  var names:String=card.name if i!=2 else "百鱼巡街"
  stage._fit(names+" · "+row[3],r.position+Vector2(60,46),182,12,Color("fff0d2"))
  stage._fit("遗物  "+D.name_of(row[4]),r.position+Vector2(60,65),182,12,Color("dcba88"))
  stage._fit(row[5],r.position+Vector2(55,81),183,10,Color("ebdec1"))
  var art:Array=stage.P.card_art(card)
  stage._fit_art(art[0],art[1],Rect2(r.position+Vector2(13,14),Vector2(38,42)))
 stage._lacquer(Rect2(249,380,462,23))
 stage.center("选一套 · 两张招牌牌＋两张随机跨流派附魔牌　｜　1–4 / A",Vector2(480,394),11,Color("e9dfc7"))

