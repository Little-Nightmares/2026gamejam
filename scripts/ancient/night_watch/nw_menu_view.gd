extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const P=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
const Preferences=preload("res://scripts/ui/player_settings.gd")
const PAPER:=Color("e9dfc7")
const GOLD:=Color("f5cc74")
const OLD:=Color("cfc09e")
const INK:=Color("121a23")
const WOOD:=Color("5a4230")
const RED:=Color("b94838")
const PANEL:=Rect2(100,60,760,356)
const PREV:=Rect2(133,376,112,25)
const NEXT:=Rect2(255,376,112,25)
const CLOSE:=Rect2(699,376,128,25)
const PAGE_SIZE:=10
const MODES:=["difficulty","setup","menu","confirm","deck","relics","reward","mobilize","workshop","camp","market","shop"]
var current:=""
var tab:=0
var page:=0
var focus:=0
var lift:Dictionary={}
var previous_focus:=-1
var return_to_menu:=false
var preferences
var restore_levels:Dictionary={}
var volume_drag:=-1

const ENGRAVE:=Rect2(439,376,125,25)

func sync(stage,mode:String) -> void:
 if current==mode:return
 current=mode
 focus=stage.pad_choice if mode=="difficulty" else 0
 page=0
 tab=0
 lift.clear()
 previous_focus=-1
 volume_drag=-1

func tick(stage,delta:float) -> void:
 var mode:String=stage.overlay if not stage.overlay.is_empty() else stage.rules.mode
 sync(stage,mode)
 if mode not in MODES:return
 if stage._presentation_locked() or stage.intro_left>0:return
 if volume_drag>=0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):_slider_pointer(stage,volume_drag,false)
 var active:=_active(stage,mode)
 if active!=previous_focus and active>=0:
  stage.game.sound.cue("ui_hover",0.008,85,1.08,-8)
 previous_focus=active
 for i in range(PAGE_SIZE):
  lift[i]=lerpf(float(lift.get(i,0.0)),1.0 if i==active else 0.0,1.0-exp(-delta*15.0))

func option_box(index:int) -> Rect2:
 return Rect2(177+index*207,135,192,221)

func _grid_box(index:int) -> Rect2:
 return Rect2(130+(index%5)*98,145+(index/5)*108,90,101)

func _tab_box(index:int) -> Rect2:
 return Rect2(133+index*150,104,142,26)

func _menu_box(index:int) -> Rect2:
 if index<4:return Rect2(165+(index%2)*322,134+(index/2)*48,308,38)
 return Rect2(165,264+(index-4)*49,630,36)

func _slider(index:int) -> Rect2:
 return Rect2(345,273+index*49,338,17)

func _mute_box(index:int) -> Rect2:
 return Rect2(744,266+index*49,42,30)

func _confirm_box(index:int) -> Rect2:
 return Rect2(190+index*310,258,270,51)

func _active(stage,mode:String) -> int:
 var count:=_count(stage,mode)
 if stage.show_controls:return mini(focus,count-1)
 for i in range(count):
  var rect:=_item_box(mode,i)
  if rect.has_point(stage.mouse_at):return i
 return -1 if mode in ["menu","confirm"] else mini(focus,count-1)

func _item_box(mode:String,index:int) -> Rect2:
 if mode=="menu":return _menu_box(index)
 if mode=="confirm":return _confirm_box(index)
 if mode in ["deck","relics"]:return _grid_box(index)
 return option_box(index)

func _count(stage,mode:String) -> int:
 match mode:
  "menu":return 6
  "confirm":return 2
  "deck","relics":return clampi(_collection(stage,mode).size()-page*PAGE_SIZE,0,PAGE_SIZE)
  _:return stage._visible_options(mode)

func _head(stage,title:String,detail:String) -> void:
 stage._notice(PANEL)
 stage._lacquer(Rect2(122,72,716,30))
 stage.text(title,Vector2(137,94),22,GOLD)
 if not detail.is_empty():stage._fit(detail,Vector2(137,122),686,12,PAPER)

func draw(stage,mode:String) -> void:
 sync(stage,mode)
 match mode:
  "menu":_draw_menu(stage)
  "confirm":_draw_confirm(stage)
  "deck","relics":_draw_collection(stage,mode)
  _: _draw_options(stage,mode)

func _audio(stage):
 if preferences==null:
  var parent:Node=stage.game.get_parent()
  if parent!=null:preferences=parent.get("preferences")
  if preferences==null:
   preferences=Preferences.new()
   preferences.read()
 return preferences

func _volume(stage,index:int) -> float:
 return float(_audio(stage).volumes["Music" if index==0 else "SFX"])

func set_volume(stage,index:int,value:float,persist:=true) -> void:
 var audio=_audio(stage)
 var buses:=["Music"] if index==0 else ["SFX","Ambience"]
 for bus in buses:
  audio.volumes[bus]=clampf(value,0.0,1.0)
  audio.apply_bus(bus)
 # Persist through the shell's existing settings object, including subsequent opens.
 if persist and audio.write()!=OK:stage.message="音量已调整，设置暂未写入。"

func _mute(stage,index:int) -> void:
 var value:=_volume(stage,index)
 if value>0.0001:
  restore_levels[index]=value
  set_volume(stage,index,0.0)
 else:set_volume(stage,index,float(restore_levels.get(index,1.0)))

func _slider_pointer(stage,index:int,persist:=true) -> void:
 var track:=_slider(index)
 var level:=roundf(clampf((stage.mouse_at.x-track.position.x)/track.size.x,0.0,1.0)*100.0)/100.0
 if not is_equal_approx(level,_volume(stage,index)):set_volume(stage,index,level,persist)

func _draw_menu(stage) -> void:
 _head(stage,"水门更鼓暂歇","战局已暂歇，可翻看牌库或调整音乐与雨声。")
 var hot:=_active(stage,"menu")
 var labels:=["继续守夜","本局牌库","随身遗物","弃守水门" if _eligible(stage) else "结束试守"]
 for i in range(4):
  var rect:=_menu_box(i)
  stage._lacquer(rect,hot==i or i==0,Color("db9787") if i==3 else (GOLD if i==0 else Color.WHITE))
  stage.center("%d  %s"%[i+1,labels[i]],rect.get_center()+Vector2(0,6),16,GOLD if i==0 or hot==i else PAPER)
 stage.text("快捷音量",Vector2(175,249),14,GOLD)
 for i in range(2):
  var frame:=_menu_box(4+i)
  stage._lacquer(frame,hot==4+i)
  stage.text(["音乐 Music","音效 / 雷雨 SFX"][i],frame.position+Vector2(14,23),13,PAPER)
  var track:=_slider(i)
  var value:=_volume(stage,i)
  stage._oil_bar(track,value,GOLD)
  stage._coin(Rect2(track.position+Vector2(value*track.size.x-8,-1),Vector2(17,19)))
  stage.text("%d%%"%roundi(value*100),Vector2(697,frame.position.y+23),12,GOLD)
  stage.button(_mute_box(i),"声" if value>0.0 else "静",hot==4+i)
  stage.draw_circle(_mute_box(i).position+Vector2(7,15),2.0,GOLD if value>0.0 else RED)
 if not stage.juice.silent:stage.button(stage.TUTORIAL_REPLAY,"重练 · T",stage.TUTORIAL_REPLAY.has_point(stage.mouse_at))
 stage.center("方向键选项 / 调音量   ·   Enter / A 确认或静音   ·   Esc / B 返回",Vector2(480,394),12,OLD)

func _eligible(stage) -> bool:
 return stage.rules.story or stage.rules.can_retreat()

func _draw_confirm(stage) -> void:
 _head(stage,"全员撤入内城？","%s更 · 已守 %d 处 · 已安渡 %d"%[D.NUMERALS[stage.rules.s.watch],stage.rules.s.get("cleared_depth",0),stage.rules.s.total+(stage.rules.s.progress if stage.rules.mode=="play" else 0)])
 var note:="守成奖励：按战果结算河街铜钱，可获人情和传承遗物。" if stage.rules.can_retreat() else ("护送居民撤离后接回原剧情。" if stage.rules.story else "首更未到半程，离开没有本局奖励。")
 stage._wrap(note,Vector2(190,187),555,17,PAPER,2)
 stage.text("确认后将结束本局。",Vector2(190,227),13,OLD)
 for i in range(2):
  var rect:=_confirm_box(i)
  stage._lacquer(rect,_active(stage,"confirm")==i or i==0,GOLD if i==0 else Color("db9787"))
  stage.center(["留在水门","确认撤离"][i],rect.get_center()+Vector2(0,6),18,PAPER)

func _collection(stage,mode:String) -> Array:
 var s:Dictionary=stage.rules.s
 if mode=="deck":return [s.cards,s.deck,s.discard][tab]
 var items:Array=[]
 if not s.legacy.is_empty():items.append({"id":s.legacy,"legacy":true})
 for id in s.relics:
  if id!=s.legacy:items.append({"id":id,"legacy":false})
 return items

func _draw_collection(stage,mode:String) -> void:
 var is_deck:=mode=="deck"
 _head(stage,"本局牌库" if is_deck else "随身遗物","" if is_deck else "水门传承与局内遗物")
 var items:=_collection(stage,mode)
 if is_deck:
  var s:Dictionary=stage.rules.s
  var stats:=[s.cards.size(),s.deck.size(),s.discard.size()]
  for i in range(3):stage.button(_tab_box(i),"%s  %d"%[["全部牌库","抽牌堆","弃牌堆"][i],stats[i]],tab==i)
 var high:=_active(stage,mode)
 var shown:=items.slice(page*PAGE_SIZE,(page+1)*PAGE_SIZE)
 for i in range(shown.size()):
  var r:=_grid_box(i)
  r.position.y-=roundf(float(lift.get(i,0.0))*4.0)
  if is_deck:_paper(stage,shown[i],r,i==high,true)
  else:_item_face(stage,shown[i].id,r,i==high,shown[i].legacy)
 if shown.is_empty():stage.center("这里暂时没有%s"%("卡牌" if is_deck else "遗物"),Vector2(385,245),15,OLD)
 if high>=0 and high<shown.size():
  var item:Dictionary=shown[high]
  var detail:=Rect2(633,145,193,209)
  stage._notice(detail)
  stage._lacquer(Rect2(642,152,175,25),true)
  if is_deck:
   var art:=P.card_art(item)
   stage._fit_art(art[0],art[1],Rect2(651,179,156,73))
   stage._fit(item.name+(" +" if item.upgraded else ""),Vector2(648,170),163,17,GOLD)
   stage._wrap(stage._card_effect(item),Vector2(648,274),163,12,PAPER,5)
  else:
   stage._fit(D.name_of(item.id),Vector2(648,170),163,17,GOLD)
   _relic_icon(stage,item.id,Rect2(695,182,64,57))
   stage._wrap(D.legacy_description(item.id),Vector2(648,262),163,12,PAPER,4)
   var progress:=_relic_progress(stage,item.id)
   if not progress.is_empty():stage._fit(progress,Vector2(648,338),163,10,GOLD)
 stage.button(PREV,"上一页 · Q",false,page>0)
 stage.button(NEXT,"下一页 · Tab",false,page+1<_pages(items.size(),PAGE_SIZE))
 stage.text("%d / %d  ·  滚轮翻页%s"%[page+1,_pages(items.size(),PAGE_SIZE),"  ·  1–3 切换牌堆" if is_deck else ""],Vector2(380,393),11,OLD)
 stage.button(CLOSE,"合上 · Esc / B")

func _relic_progress(stage,id:String) -> String:
 var state:Dictionary=stage.rules.s
 match id:
  "R02":return "当前护盾 %d · 可留一半"%int(state.gate)
  "R03":return "民心 %d · 距下一档 %d"%[state.morale,5-posmod(state.morale,5)]
  "R07":return "当前已点亮 %d 盏鱼灯"%state.lights
  "R22","R29","R34":return "已刻 %d / %d 碑"%[state.steles.size(),stage.rules.stele_capacity()]
  "R46":return "本战破甲 %d 次"%state.get("armor_breaks",0)
  "egg_deepseek_whale":return "深思剩余 %d 次"%state.whale_charges
 return ""

func _relic_icon(stage,id:String,rect:Rect2) -> void:
 var icon:int={"shade":P.Icon.LANTERN,"rod":P.Icon.BOAT,"spatula":P.Icon.FIRE,"shrimp":P.Icon.HEART,"medicine":P.Icon.HEART,"chart":P.Icon.DRAW,"R22":P.Icon.STELE,"R26":P.Icon.LANTERN,"R45":P.Icon.FIRE,"R46":P.Icon.SHIELD}.get(id,P.Icon.STELE)
 var egg:Dictionary={"egg_doubao":"egg_doubao","egg_deepseek_whale":"egg_deepseek_whale","egg_meme_naiwa":"egg_meme_naiwa","egg_meme_yellow_dino":"egg_meme_yellow_dino"}
 if egg.has(id):stage._fit_art("mg_11_fishing_kit",egg[id],rect)
 else:stage._icon(icon,rect,GOLD)

func _item_face(stage,id:String,r:Rect2,active:bool,legacy:bool) -> void:
 stage._lacquer(r,active)
 _relic_icon(stage,id,Rect2(r.get_center().x-20,r.position.y+13,40,40))
 stage._fit(D.name_of(id),r.position+Vector2(7,71),r.size.x-14,12,PAPER)
 stage.center("水门传承" if legacy else "局内遗物",r.position+Vector2(r.size.x/2,88),9,GOLD)

func _paper(stage,card:Dictionary,r:Rect2,active:bool,small:=false) -> void:
 if active:stage.draw_rect(r.grow(2),Color(GOLD,0.57),false,1)
 stage._prop("card_scroll_frame",r)
 var tint:Color=[RED,WOOD,Color("1c2834"),Color("e8aa48"),INK][card.school]
 var strip:=Rect2(r.position+Vector2(22,7),Vector2(r.size.x-30,16))
 stage.draw_rect(strip,tint)
 stage.center(str(card.cost),r.position+Vector2(r.size.x*(12.0/112.0),r.size.y*(16.0/116.0)),12 if small else 19,INK)
 stage.text(D.SCHOOLS[card.school],r.position+Vector2(26,19),10,INK if card.school==3 else PAPER)
 if not small:
  stage._fit(card.name+(" · 拓" if card.has("grafts") else ""),r.position+Vector2(39,44),r.size.x-54,18,INK)
 else:
  stage._fit(card.name+(" · 拓" if card.has("grafts") else ""),r.position+Vector2(8,37),r.size.x-16,11,INK)
 if card.upgraded:
  stage._chip(Rect2(r.end.x-25,r.position.y+7,17,15),"+",GOLD,11)
  stage.draw_rect(r.grow(-3),Color(GOLD,0.78),false,1)
 var art:=P.card_art(card)
 var picture:=Rect2(r.position+Vector2(13,47),Vector2(r.size.x-26,34 if small else minf(100,r.size.y-113)))
 stage._fit_art(art[0],art[1],picture)
 if not small:
  var lines:=P.card_lines(card)
  for i in range(lines.size()):
   var y:=r.size.y-58+i*(18 if r.size.y>=220 else 15)
   stage._fit(lines[i],r.position+Vector2(12,y),r.size.x-24,14 if r.size.y>=220 else 12,INK)
  if card.has("grafts"):stage._fit(stage.rules.Depth.text(card),r.position+Vector2(9,r.size.y-17),r.size.x-18,11,RED)
 var charm:String=card.get("enchant","")
 if D.ENCHANTS.has(charm):stage._chip(Rect2(r.end.x-47,r.end.y-21,39,15),D.ENCHANTS[charm][0],GOLD,9)

func _draw_options(stage,mode:String) -> void:
 var s:Dictionary=stage.rules.s
 var node_task:String=stage.rules.node_task
 var service:=mode in ["workshop","camp","market"]
 var title:String={"difficulty":"今夜守防 · 选择难度","setup":"水门旧物 · 传承","reward":"更间领赏","mobilize":"民心动员","workshop":"陈家工坊 · 夜巡锻造","camp":"药铺义仓 · 休整","market":"永昌船具行","shop":"老周私房船具摊"}[mode]
 var description:=""
 if mode=="difficulty":description="选择今晚的安渡目标。巡夜在更间额外恢复两盏城灯。"
 if mode=="setup":description="挑一件水门旧物同行，可随时翻页。"
 if mode=="mobilize":description="消耗 %d 层民心，每更限用一次。"%stage.rules.mobilize_cost()
 if mode=="reward":
  description="" if s.closure=="cleared" else "任选一张加入牌库。　现有 %d 钱"%s.bank
 if service or mode=="shop":
  description="守夜钱 %d　·　器物槽 %d / 3　·　碑位 %d / %d"%[s.bank,s.gadgets.size(),s.steles.size(),stage.rules.stele_capacity()]
  if service and not node_task.is_empty():description+="　·　"+{"enchant":"选牌附魔","carve":"选牌刻碑","remove":"选牌精简","upgrade":"选牌淬炼","transform":"选基础牌蜕变"}[node_task]
 _head(stage,title,description)
 if mode=="reward" and s.closure=="cleared":
  stage._lacquer(Rect2(130,105,520,24),true)
  stage.text("海面肃清大捷 · 额外 +30 守夜钱 & 必出精良牌",Vector2(146,122),13,GOLD)
  stage.text("现有 %d 钱"%s.bank,Vector2(696,122),12,GOLD)
 var hot:=_active(stage,mode)
 for i in range(_count(stage,mode)):
  var r:=option_box(i)
  r.position.y-=roundf(float(lift.get(i,0))*6.0)
  var index:int=stage.choose_page*3+i
  var data:=_offer(stage,mode,index)
  if data.has("card") and data.get("reason","").is_empty():
   _paper(stage,data.card,r,hot==i)
   if data.has("price"):stage._chip(Rect2(r.position+Vector2(12,132),Vector2(63,15)),data.price,GOLD,10)
  else:_decision(stage,r,data,hot==i)
  stage._chip(Rect2(r.position+Vector2(10,r.size.y-20),Vector2(22,14)),str(i+1),OLD,9)
 if mode=="reward":
  stage.button(PREV,"刻碑 · K")
  stage.button(ENGRAVE,"城墙拓印 · I",false,stage.rules.can_engrave())
  stage.button(Rect2(258,376,175,25),"换一批 · 10 钱 / R" if not s.get("reward_rerolled",false) else "本战已重掷",false,stage.rules.can_reroll_reward())
  stage.button(CLOSE,"跳过领赏 · 0")
 elif mode=="setup" or mode=="shop" or service:
  _page_buttons(stage,mode)
 if not stage.message.is_empty():stage._fit(stage.message,Vector2(445,398),245,11,GOLD)

func _decision(stage,r:Rect2,data:Dictionary,active:bool) -> void:
 var reason:String=data.get("reason","")
 stage._prop("card_scroll_frame",r,Color.WHITE if reason.is_empty() else Color("a7a194"))
 if active:stage.draw_rect(r.grow(2),Color(GOLD,0.66),false,1)
 var top:=Rect2(r.position+Vector2(13,12),Vector2(r.size.x-26,26))
 stage._lacquer(top,active)
 stage._fit(data.title,top.position+Vector2(8,19),top.size.x-16,15,GOLD)
 if data.has("relic"):_relic_icon(stage,data.relic,Rect2(r.get_center().x-33,r.position.y+48,66,63))
 elif data.has("metrics"):
  var prop:String=data.prop
  stage._prop(prop,Rect2(r.get_center().x-44,r.position.y+40,88,75))
  if not data.value.is_empty():stage._chip(Rect2(r.end.x-62,r.position.y+45,49,16),data.value,GOLD)
  for i in range(3):
   var metric:Array=data.metrics[i]
   var top_y:=r.position.y+126+i*24
   stage.text(metric[0],Vector2(r.position.x+18,top_y),11,INK)
   stage.text(metric[1],Vector2(r.end.x-60,top_y),11,INK)
   stage._oil_bar(Rect2(r.position.x+18,top_y+5,r.size.x-36,4),metric[2],GOLD)
  stage._fit(data.detail,r.position+Vector2(18,195),r.size.x-36,10,WOOD)
  return
 else:stage._icon(data.get("icon",P.Icon.STELE),Rect2(r.get_center().x-33,r.position.y+48,66,63))
 var big:String=data.get("value","")
 if not big.is_empty():stage.center(big,r.position+Vector2(r.size.x/2,140),21,WOOD)
 stage._wrap(data.get("detail",""),r.position+Vector2(15,155),r.size.x-30,12,INK,3)
 if not reason.is_empty():stage._fit(reason,r.position+Vector2(40,207),r.size.x-53,11,Color("692923"))

func _offer(stage,mode:String,index:int) -> Dictionary:
 var rules=stage.rules
 var s:Dictionary=rules.s
 match mode:
  "difficulty":
   var words:=["河雾轻，先熟悉进退。","风浪如常，守一夜水门。","水势紧，留灯与留牌都要算。"]
   return {"title":["巡夜 · 易","守夜 · 标准","五更 · 硬"][index],"prop":["lantern_hp_badge","shield_gate_badge","morale_jade_seal"][index],
    "value":"推荐" if index==1 else "","metrics":[["初始城灯","20",1.0],["过门目标","%d%%"%roundi(D.GOAL_SCALE[index]*100),D.GOAL_SCALE[index]/1.25],["敌舰强度","标准",0.8]],"detail":words[index]}
  "setup":
   var id:String=rules.unlocked_legacy[index]
   return {"title":D.name_of(id),"relic":id,"value":{"rod":"+6 安渡","spatula":"+2 安渡","shrimp":"+1 城灯","medicine":"+3 城灯","chart":"+1 抽牌","shade":"免受穿堂风"}.get(id,"水门传承"),"detail":D.legacy_description(id)}
  "mobilize":
   return {"title":["挑灯助威","全城搬石","送汤上城"][index],"icon":[P.Icon.LANTERN,P.Icon.SHIELD,P.Icon.FIRE][index],"value":["×1.4","+15","+5"][index],"detail":["本回合民船安渡增加。","立刻加 15 点护盾。","立刻恢复 5 盏城灯。"][index]}
  "reward","shop":
   var prize:Dictionary=rules.rewards[index]
   var price:int=prize.get("price",0)
   var reason:="守夜钱不足" if price>s.bank else ""
   if prize.kind=="card":
    var card:=D.card(prize.id,prize.get("upgraded",false))
    if prize.has("enchant"):card.enchant=prize.enchant
    return {"card":card,"title":card.name,"detail":stage._card_effect(card),"price":"%d 钱"%price,"value":"%d 钱"%price,"reason":reason} if mode=="shop" else {"card":card}
   if prize.kind=="relic":return {"title":D.name_of(prize.id),"relic":prize.id,"detail":D.RELICS[prize.id][1],"value":"%d 钱"%price,"reason":reason}
   if prize.kind=="gadget":
    var gadget:int=prize.id
    if not prize.has("price") and not rules.shop_prepaid:price=D.GADGET_PRICES[gadget]
    return {"title":D.GADGETS[gadget],"icon":P.Icon.BEAD,"detail":D.GADGET_NOTES[gadget],"value":"%d 钱"%price,"reason":"器物槽已满" if s.gadgets.size()>=3 else ("守夜钱不足" if price>s.bank else "")}
   return {"title":stage._reward_name(prize),"detail":"在当前节点结算。","value":"%d 钱"%price,"reason":reason}
 if not rules.node_task.is_empty():
  var card:Dictionary=s.cards[index]
  var why:=_service_reason(stage,card)
  return {"card":card,"title":card.name,"detail":stage._card_effect(card),"reason":why}
 if mode=="workshop" and index==4:
  return {"title":"水门拓印 · 嫁接词条","detail":"消耗一张供体牌，永久将其词条印给另一张牌。","icon":P.Icon.STELE,"value":"免费","reason":"至少需要两张牌" if s.cards.size()<2 else ""}
 if mode=="camp" and index==3:
  var name:String=D.STAMPS[s.ruined_seals[0]] if not s.ruined_seals.is_empty() else ""
  return {"title":"抢修街坊支援","detail":"恢复 "+name+" 的支援印章。本处只能择一项。","icon":P.Icon.HEART,"value":"%d 钱"%rules.REPAIR_PRICE,"reason":"没有损毁印章" if name.is_empty() else ("守夜钱不足" if s.bank<rules.REPAIR_PRICE else "")}
 var options:Dictionary={
  "workshop":[["夜锻附魔","为一张牌贴随机金标",0,P.Icon.FIRE],["折扣刻墙碑","牌变成每回合生效的石碑",rules.stele_price(),P.Icon.STELE],["精简牌库","移除一张基础牌或污牌",0,P.Icon.DRAW],["汰旧换新","换成同流派强化特色牌",0,P.Icon.LANTERN]],
  "camp":[["添灯歇脚","恢复 %d 城灯"%(12 if "R42" in s.relics else 8),0,P.Icon.FIRE],["淬炼一张牌","永久强化一张未强化牌",0,P.Icon.SWORD],["汰旧换新","换成同流派强化特色牌",0,P.Icon.LANTERN]],
  "market":[["买新牌","加入一张守夜牌",rules.market_price(35),P.Icon.DRAW],["买主动器物","进柜台查看每件实价",0,P.Icon.BEAD],["买遗物","领取局内遗物",rules.market_price(65),P.Icon.STELE],["精简牌库","移除一张基础牌或污牌",rules.market_price(25),P.Icon.SWORD],["汰旧换新","换成同流派强化特色牌",0,P.Icon.LANTERN]]}
 var row:Array=options[mode][index]
 var why:="守夜钱不足" if row[2]>s.bank else ""
 if mode=="workshop" and index==1 and s.steles.size()>=rules.stele_capacity():why="碑位已满"
 if mode=="market" and index==1 and s.gadgets.size()>=3:why="器物槽已满"
 return {"title":row[0],"detail":row[1],"icon":row[3],"value":"%d 钱"%row[2] if row[2]>0 else ("按件标价" if mode=="market" and index==1 else "免费"),"reason":why}

func _service_reason(stage,card:Dictionary) -> String:
 match stage.rules.node_task:
  "transform":
   if card.id not in D.BASIC:return "仅限基础牌"
  "remove":
   if stage.rules.s.cards.size()<=5:return "至少保留五张牌"
   if card.id not in D.BASIC+["oil","chill","step","release"]:return "仅限基础牌或污牌"
  "enchant":
   if not card.get("enchant","").is_empty():return "已有附魔"
  "upgrade":
   if card.upgraded:return "已强化"
 return ""

func _page_buttons(stage,mode:String) -> void:
 var pages:=_pages(stage._option_count(mode),3)
 stage.button(PREV,"上一页 · Q",false,pages>1)
 stage.button(NEXT,"下一页 · Tab",false,pages>1)
 stage.text("%d / %d"%[stage.choose_page+1,pages],Vector2(387,393),11,OLD)
 stage.button(CLOSE,"空手入更 · 0" if mode=="setup" else "返回 / 离开 · 0")

func _pages(total:int,size:int) -> int:
 return maxi(1,ceili(float(total)/size))

func _flip(stage,mode:String,step:int) -> void:
 if mode in ["deck","relics"]:page=posmod(page+step,_pages(_collection(stage,mode).size(),PAGE_SIZE))
 else:stage._next_page(mode,step)
 focus=0

func _close(stage,mode:String) -> void:
 if mode=="difficulty":return
 elif mode=="confirm" or (mode in ["deck","relics"] and return_to_menu):
  stage.overlay="menu"
  return_to_menu=false
 elif mode in ["menu","deck","relics","mobilize"]:stage._back()
 elif mode=="reward":
  stage.rules.skip_reward()
  stage.choose_page=0
 else:stage._select_option(-1)

func _activate(stage,mode:String,index:int) -> void:
 match mode:
  "menu":
   if index==0:_close(stage,mode)
   elif index in [1,2]:
    return_to_menu=true
    stage.overlay="deck" if index==1 else "relics"
   elif index==3:stage.overlay="confirm"
   else:_mute(stage,index-4)
  "confirm":
   if index==0:_close(stage,mode)
   else:stage._select_option(1)
  "deck","relics":focus=index
  _:
   if index<0 or index>=_count(stage,mode):return
   var reason:String=_offer(stage,mode,stage.choose_page*3+index).get("reason","")
   if not reason.is_empty():stage.message=reason
   else:stage._select_option(index)

func pointer(stage,mode:String,event:InputEventMouseButton) -> bool:
 sync(stage,mode)
 if not event.pressed:
  if volume_drag>=0:_audio(stage).write()
  volume_drag=-1
  return true
 if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  _flip(stage,mode,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
  return true
 if event.button_index==MOUSE_BUTTON_RIGHT:
  _close(stage,mode)
  return true
 if event.button_index!=MOUSE_BUTTON_LEFT:return true
 var at:Vector2=stage.mouse_at
 if mode=="menu":
  for i in range(2):
   if _mute_box(i).has_point(at):_mute(stage,i);return true
   if _slider(i).grow(4).has_point(at):
    volume_drag=i
    _slider_pointer(stage,i)
    return true
 if mode=="deck":
  for i in range(3):
   if _tab_box(i).has_point(at):tab=i;page=0;focus=0;return true
 if CLOSE.has_point(at) and mode not in ["menu","confirm","difficulty","mobilize"]:
  _close(stage,mode)
 elif mode=="reward" and ENGRAVE.has_point(at):stage._open_engraving()
 elif mode=="reward" and PREV.has_point(at):stage._open_carve()
 elif mode=="reward" and Rect2(258,376,175,25).has_point(at):stage._reroll_reward()
 elif mode not in ["menu","confirm","difficulty","mobilize"] and PREV.has_point(at):_flip(stage,mode,-1)
 elif mode not in ["menu","confirm","difficulty","mobilize"] and NEXT.has_point(at):_flip(stage,mode,1)
 else:
  for i in range(_count(stage,mode)):
   if _item_box(mode,i).has_point(at):_activate(stage,mode,i);break
 return true

func key_input(stage,mode:String,key:int,pad:=false) -> bool:
 sync(stage,mode)
 stage.show_controls=true
 var left:bool=key==(JOY_BUTTON_DPAD_LEFT if pad else KEY_LEFT)
 var right:bool=key==(JOY_BUTTON_DPAD_RIGHT if pad else KEY_RIGHT)
 var up:bool=key==(JOY_BUTTON_DPAD_UP if pad else KEY_UP)
 var down:bool=key==(JOY_BUTTON_DPAD_DOWN if pad else KEY_DOWN)
 var confirm:=key==JOY_BUTTON_A if pad else key in [KEY_ENTER,KEY_SPACE]
 if (key==JOY_BUTTON_B if pad else key==KEY_ESCAPE):
  if mode=="difficulty":return true
  if mode in ["setup","reward","shop","workshop","camp","market"]:stage._toggle_menu()
  else:_close(stage,mode)
  return true
 if mode=="reward":
  if not pad and key==KEY_I:stage._open_engraving();return true
  if key==(JOY_BUTTON_X if pad else KEY_R):stage._reroll_reward();return true
  if key==(JOY_BUTTON_Y if pad else KEY_K):stage._open_carve();return true
  if key==(JOY_BUTTON_BACK if pad else KEY_0):_close(stage,mode);return true
 if mode=="deck":
  if not pad and key in [KEY_1,KEY_2,KEY_3]:tab=key-KEY_1;page=0;focus=0;return true
  if pad and key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:tab=posmod(tab+(1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1),3);page=0;focus=0;return true
 if key==(JOY_BUTTON_Y if pad else KEY_TAB) and mode in ["deck","relics","setup","shop","workshop","camp","market"]:_flip(stage,mode,1);return true
 if not pad and key in [KEY_Q,KEY_PAGEUP,KEY_PAGEDOWN]:_flip(stage,mode,1 if key==KEY_PAGEDOWN else -1);return true
 if not pad and key==KEY_0 and mode in ["setup","shop","workshop","camp","market"]:_close(stage,mode);return true
 if pad and key==JOY_BUTTON_BACK and mode in ["setup","shop","workshop","camp","market"]:_close(stage,mode);return true
 if not pad and key>=KEY_1 and key<=KEY_4 and mode not in ["deck","relics"]:
  if key-KEY_1<_count(stage,mode):_activate(stage,mode,key-KEY_1)
  return true
 if mode=="menu" and focus>=4 and (left or right):
  set_volume(stage,focus-4,_volume(stage,focus-4)+(0.05 if right else -0.05))
  return true
 if mode=="menu" and (up or down):
  focus=posmod(focus+(1 if down else -1),6)
 elif left or right or up or down:
  var stride:=5 if mode in ["deck","relics"] and (up or down) else 1
  focus=posmod(focus+stride*(1 if right or down else -1),maxi(1,_count(stage,mode)))
 if confirm:_activate(stage,mode,focus)
 return true

