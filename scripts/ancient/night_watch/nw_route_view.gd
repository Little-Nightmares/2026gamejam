extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Map=preload("res://scripts/ancient/night_watch/nw_map.gd")
const BOARD:=Rect2(34,25,892,430)
const MAP_MENU:=Rect2(809,76,90,26)
const COLORS:={"battle":"e9dfc7","elite":"e8aa48","workshop":"cfc09e","market":"f5cc74","camp":"e9dfc7","unknown":"cfc09e","boss":"f5cc74"}
const NODE_HINT:={"battle":"战胜后领赏钱与新牌","elite":"胜赏精良遗物、附魔牌和高额守夜钱","workshop":"拓印、附魔、折扣刻碑或删牌","market":"买牌、遗物和器物，也可付费删牌","camp":"补城灯、抢修印章或淬炼卡牌","unknown":"街头奇遇、沉箱赌注或伏击","boss":"首领守住全城驰援的下一段"}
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
 if map.stars()>0:stage._fit("军令 %d 星"%map.stars(),Vector2(641,435),139,11,Color("f5cc74"))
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
 return Rect2(108+index*187,121,177,173)

static func pact_box(index:int) -> Rect2:
 return Rect2(108+index%3*250,316+index/3*45,240,40)

static func starters(stage,choice:int,mouse:Vector2) -> void:
 var gold:=Color("f5cc74")
 var paper:=Color("e9dfc7")
 stage._notice(Rect2(90,43,780,406))
 stage._lacquer(Rect2(105,53,750,33),true)
 stage.text("水门主将 · 永昌军令状",Vector2(120,77),23,gold)
 var local:Array=Map.MUTATORS[stage.rules.route.mutator]
 stage._fit("夜局变数 · "+local[0]+"  "+local[1],Vector2(112,107),578,12,paper)
 stage.text("军令险度  %d ★"%stage.rules.pact_stars(),Vector2(734,107),13,gold)
 for i in range(D.STARTERS.size()):
  var r:=starter_box(i)
  var row:Array=D.STARTERS[i]
  var hot:bool=(not stage.pact_focus and choice==i) or r.has_point(mouse)
  if hot:r.position.y-=3
  stage._prop("card_scroll_frame",r)
  if hot:stage.draw_rect(r.grow(1),gold,false,1)
  stage._lacquer(Rect2(r.position+Vector2(20,8),Vector2(144,23)),hot)
  stage._fit("%d  %s"%[i+1,D.COMMANDERS[i][0]],r.position+Vector2(26,25),132,15,gold)
  var card:=D.card(row[1])
  var art:Array=stage.P.card_art(card)
  stage._fit_art(art[0],art[1],Rect2(r.position+Vector2(44,33),Vector2(92,53)))
  if stage.rules.commander_bond(i):
   stage._chip(Rect2(r.position+Vector2(13,85),Vector2(151,16)),"白日结缘 · 驰援",gold,9)
  else:stage._fit(row[0],r.position+Vector2(13,101),151,12,Color("3b2b20"))
  stage._wrap(D.COMMANDERS[i][1],r.position+Vector2(13,120),151,11,Color("3b2b20"),3)
  stage._fit(card.name+" · "+row[3],r.position+Vector2(12,159),152,10,Color("5a4230"))
 stage.text("自选军令 · 每星结算多 5% 守夜钱 · 2 / 5 / 8 星解锁传承",Vector2(112,309),12,gold)
 var pacts:=D.PACTS.keys()
 for i in range(pacts.size()):
  var r:=pact_box(i)
  var id:String=pacts[i]
  var row:Array=D.PACTS[id]
  var checked:bool=id in stage.rules.route.pacts
  var hot:bool=(stage.pact_focus and stage.pact_choice==i) or r.has_point(mouse)
  stage._lacquer(r,hot or checked)
  stage._fit(("[%s] "%("√" if checked else " "))+row[0]+"   +%d ★"%row[1],r.position+Vector2(8,16),221,12,gold if checked or hot else paper)
  stage._fit(row[2],r.position+Vector2(8,31),221,10,paper)
 stage.center("Tab / LB 切换主将与军令　·　方向键选择　·　Enter / A 确认　·　点主将出发",Vector2(480,432),11,paper)

static func graft_box(index:int) -> Rect2:
 return Rect2(124+(index%6)*119,155,109,172)

static func graft_draw(stage) -> void:
 var paper:=Color("e9dfc7")
 var gold:=Color("f5cc74")
 var menu=stage.menus
 stage._notice(Rect2(99,76,762,333))
 stage._lacquer(Rect2(116,89,728,30),true)
 stage.text("水门拓印台",Vector2(133,111),22,gold)
 var rules=stage.rules
 if stage.graft_receiver>=0:
  var original:Dictionary=rules.s.cards[stage.graft_donor]
  var final:Dictionary=rules.s.cards[stage.graft_receiver].duplicate(true)
  var mark:Dictionary=rules.Depth.graft(original)
  final.grafts=final.get("grafts",[])+[mark]
  menu._paper(stage,original,Rect2(204,144,145,199),false)
  menu._paper(stage,final,Rect2(589,144,145,199),true)
  stage.center("供体将移出牌库",Vector2(277,139),12,paper)
  stage.center("永久写入受体",Vector2(662,139),12,gold)
  stage.center("拓印",Vector2(480,207),27,gold)
  stage._wrap(rules.Depth.caption(mark),Vector2(390,238),179,15,paper,3)
  stage.button(Rect2(391,349,178,32),"确认合印 · Enter / A",true)
  stage.button(Rect2(684,365,139,24),"返回 · Esc / B")
  return
 var donor:int=stage.graft_donor
 var headline:String="① 选择供体 · 提取一条词条" if donor<0 else "② 选择受体 · "+rules.Depth.caption(rules.Depth.graft(rules.s.cards[donor]))
 stage.text(headline,Vector2(132,140),14,gold)
 for i in range(mini(6,rules.s.cards.size()-stage.graft_page*6)):
  var index:int=stage.graft_page*6+i
  var card:Dictionary=rules.s.cards[index]
  var r:=graft_box(i)
  var legal:bool=not rules.Depth.graft(card).is_empty() if donor<0 else rules.can_graft_target(donor,index)
  menu._paper(stage,card,r,legal and (stage.graft_choice==i or r.has_point(stage.mouse_at)))
  if not legal:stage.draw_rect(r,Color(0.07,0.07,0.10,0.55))
  var label:String=rules.Depth.caption(rules.Depth.graft(card)) if donor<0 else ("可拓印" if legal else "不可受印")
  stage._fit(label,r.position+Vector2(2,191),105,10,gold if legal else paper)
 stage.button(Rect2(126,364,119,27),"翻页 · Tab / Y")
 stage.text("第 %d 页 · 每张受体最多两印"%(stage.graft_page+1),Vector2(267,384),12,paper)
 stage.button(Rect2(684,365,139,24),"返回 · Esc / B")
