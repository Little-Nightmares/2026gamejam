extends "res://scripts/ancient/minigames/closeup_stage.gd"

const Juice=preload("res://scripts/ancient/night_watch/nw_juice.gd")
const RouteView=preload("res://scripts/ancient/night_watch/nw_route_view.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const P=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const EngineRules=preload("res://scripts/ancient/night_watch/nw_engine.gd")
const World=preload("res://scripts/ancient/night_watch/nw_world.gd")
const Store=preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const EXTENT:=Vector2(960,480)
const BANK:=Rect2(174,54,565,264)
const MENU:=Rect2(866,17,78,27)
const END_TURN:=Rect2(799,426,148,50)
const BOOK:=Rect2(19,404,122,21)
const CARVE:=Rect2(251,289,127,23)
const FLIP:=Rect2(389,289,118,23)
const BACK:=Rect2(536,289,170,23)
const BURN:=Rect2(19,430,122,21)
const MOB:=Rect2(15,165,48,47)
const ESCORT:=Rect2(753,335,191,20)
const DARK:=Color("121a23")
const INDIGO:=Color("1c2834")
const WOOD:=Color("5a4230")
const OLD_PAPER:=Color("cfc09e")
const CINNABAR:=Color("b94838")
const UI_DIR:="night_watch_ui"
const ACCENT:=Color("f5cc74")
const INK:=Color("3b2b20")
const ART_DIR:="night_watch"
const CITY_AID_CONTINUE:=Rect2(355,275,250,26)
const TIDE_HIT:=Rect2(578,17,127,40)
const RELIC_HIT:=Rect2(578,61,128,18)
const GREEN:=Color("b9edac")
const RED:=Color("fbb297")
const BLUE:=Color("a5dadf")
const PAPER:=Color("e9dfc7")
const STATUS_STELE:=Vector2(107,319)
var hand_lift:Array[float]=[]
var preview_data:Dictionary={}
var preview_index:=-1
var incoming:Dictionary={}
var defense_signature:=-1
var rules:EngineRules
var world:World
var overlay:=""
var choose_page:=0
var mouse_at:=Vector2(-1,-1)
var hover:=-1
var hovered_for:=0.0
var intent_hover:=-1
var target:=-1
var selected:=-1
var dragging:=false
var press_at:=Vector2.ZERO
var release_at:=Vector2.INF
var resolving:=0.0
var juice:=Juice.new()
var frame_intents:Array=[]
var display_intents:=false
var shown_lamp:=-1.0
var shown_progress:=-1.0
var progress_goal:=-1.0
var recent_relic:=""
var notice_frame:StyleBoxTexture
var charge_slots:Dictionary={}
var observed_hand_slot:=-1
var observed_opening:=Vector2i(-1,-1)
var message:=""
var summary_time:=0.0
var ending_cued:=false
var lamp_cell:=-1
var lamp_source:=-1
var pad_choice:=0
var pad_gadget:=-1
var pad_in_grid:=false
var start_held:=-1.0
var show_controls:=false

static func start(chapter,difficulty:int,story:bool,seed_value:int):
 var view=new()
 view.game=chapter
 var carry:=Store.carry(chapter.watch_checkpoint if chapter.startup_mode=="watch" and chapter.watch_checkpoint!=null else chapter.state)
 carry.route=not story
 view.rules=EngineRules.new(difficulty,story,seed_value,carry)
 view.world=World.new(chapter)
 view.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 view.mouse_filter=Control.MOUSE_FILTER_IGNORE
 chapter.hud.add_child(view)
 view.font=chapter.hud.get_theme_default_font()
 if view.rules.unlocked_legacy.is_empty():view.rules.start()
 view._process(0.0)
 return view

func _process(_delta:float) -> void:
 var span:=get_viewport_rect().size
 var ratio:=minf(span.x/EXTENT.x,span.y/EXTENT.y)
 scale=Vector2.ONE*ratio
 size=EXTENT
 position=(span-EXTENT*ratio)*0.5
 queue_redraw()

func close_watch() -> void:
 world.close()
 hide()
 queue_free()

func tick(delta:float) -> void:
 if start_held>=0:
  start_held+=delta
  if start_held>=0.60 and start_held-delta<0.60 and rules.mode!="ending":
   _toggle_menu()
 hovered_for+=delta
 _update_view_data()
 for i in range(hand_lift.size()):
  var hot:=(i==hover and hovered_for>=0.12) or i==selected
  hand_lift[i]=lerpf(hand_lift[i],1.0 if hot else 0.0,1-exp(-delta*17))
 if hover>=0 and hovered_for>=0.13 and hover!=observed_hand_slot and not dragging and not juice.busy():
  observed_hand_slot=hover
  game.sound.cue("paper_fold",0.02,125,1.2,-10)
 if not juice.busy() and rules.mode=="play":
  var stamp:=Vector2i(rules.route.floor if rules.route else int(rules.s.watch),int(rules.s.round))
  if stamp!=observed_opening:
   observed_opening=stamp
   if not rules.opening.is_empty() and not juice.silent:
    juice.begin()
    juice.beats(0.04,P.round_beats(rules.opening))
 if rules.mode=="ending" and not juice.busy():summary_time+=delta
 var visual_state:Dictionary=rules.s
 var showing_battle:=rules.mode=="play" or juice.busy()
 if shown_lamp>=0 or not showing_battle:
  visual_state=rules.s.duplicate()
  if shown_lamp>=0:visual_state.lamp=shown_lamp
  if not showing_battle:visual_state.weather=""
 world.tick(delta,visual_state,rules.outcome.get("result",""))
 juice.tick(self,delta)
 if shown_progress>=0 and juice.hit_stop<=0:
  shown_progress=lerpf(shown_progress,progress_goal,1.0-exp(-delta*27.0*juice.speed))
 resolving=maxf(0.01,juice.span-juice.time) if juice.busy() else 0.0
 if not juice.busy():
  display_intents=false
  shown_lamp=-1.0
  shown_progress=-1.0
 if rules.mode=="ending" and not juice.busy() and not ending_cued:
  ending_cued=true
  game.sound.cue("gate_lift" if rules.outcome.result=="retreat" else ("future_chime" if rules.outcome.result=="won" else "stove_blow"),0.04)
  if rules.outcome.result=="won":
   _grand_burst(_world_point(Vector3(108,3.0,2.8)))

func _row(i:int) -> Rect2:
 var cards:Array=frame_intents if display_intents else rules.s.intent
 return Rect2(763,85+i*62,181,60) if cards.size()>3 else Rect2(763,85+i*78,181,72)

func _stamp_box(i:int) -> Rect2:
 return Rect2(20+i*39,254,34,26)

func _hand_rect(i:int) -> Rect2:
 var n:int=rules.s.hand.size()
 var card_width:=floorf(minf(112.0,612.0/maxi(1,n)-6))
 var spread:=(card_width+6)*n
 var left:=480.0-spread*0.5
 var arc:=pow(absf(i-(n-1)*0.5)/maxf(1.0,(n-1)*0.5),1.7)*8
 return Rect2(floorf(left+i*(card_width+6)),337+roundf(arc),card_width,122)

func _drawn_hand_rect(i:int) -> Rect2:
 var r:=_hand_rect(i)
 var lift:float=hand_lift[i] if i<hand_lift.size() else 0.0
 r=r.grow(roundf(4.0*lift))
 r.position.y-=roundf(13*lift)
 if dragging and i==selected:r.position=juice.held_at-r.size*0.5
 return r

func _card_bend(index:int) -> float:
 if dragging and index==selected:return juice.tilt
 var size:int=rules.s.hand.size()
 var spread:=(index-(size-1)*0.5)/maxf(1.0,(size-1)*0.5)
 var lift:float=hand_lift[index] if index<hand_lift.size() else 0.0
 return deg_to_rad(3.5)*spread*(1.0-lift)

func _card_contains(index:int,at:Vector2) -> bool:
 var card:=_drawn_hand_rect(index)
 var local:=(at-card.get_center()).rotated(-_card_bend(index))+card.get_center()
 return card.has_point(local)

func _hand_at(at:Vector2) -> int:
 var raised:=selected if selected>=0 else hover
 if raised>=0 and raised<rules.s.hand.size() and (_card_contains(raised,at) or _hand_rect(raised).has_point(at)):return raised
 for i in range(rules.s.hand.size()-1,-1,-1):
  if _card_contains(i,at):return i
 return -1

func _threat_at(point:Vector2) -> int:
 for i in range(rules.s.intent.size()):
  var row:=_row(i)
  if row.has_point(point) or _intent_medal_rect(row).has_point(point):return i
 return -1

func _choose_box(i:int) -> Rect2:
 return Rect2(255,172+i*39,450,35)

func _lacquer(rect:Rect2,lit:=false,tint:=Color.WHITE) -> void:
 var mesh:=asset(UI_DIR,"ui_npc_seal")
 draw_texture_rect_region(mesh,rect,Rect2(0,37,84,24),tint)
 if lit:
  draw_line(rect.position+Vector2(8,2),Vector2(rect.end.x-8,rect.position.y+2),ACCENT)
  draw_line(Vector2(rect.position.x+12,rect.end.y-4),rect.end-Vector2(12,4),Color(ACCENT,0.42))

func button(box:Rect2,label:String,selected:=false,enabled:=true) -> void:
 var lit:=enabled and (selected or box.has_point(mouse_at))
 _lacquer(box,lit,Color.WHITE if enabled else Color(PAPER,0.63))
 center(label,box.get_center()+Vector2(0,4),13,ACCENT if lit else (PAPER if enabled else OLD_PAPER))

func _prop(stem:String,rect:Rect2,tint:=Color.WHITE) -> void:
 tex(UI_DIR,"ui_"+stem,rect,tint)

func _seal(rect:Rect2,tint:=Color.WHITE) -> void:
 draw_texture_rect_region(asset(UI_DIR,"ui_npc_seal"),rect,Rect2(0,0,42,34),tint)

func _coin(rect:Rect2,tint:=Color.WHITE) -> void:
 draw_texture_rect_region(asset(UI_DIR,"ui_npc_seal"),rect,Rect2(0,61,29,29),tint)

func _notice(rect:Rect2,tint:=Color.WHITE) -> void:
 if notice_frame==null:
  notice_frame=StyleBoxTexture.new()
  notice_frame.texture=asset(UI_DIR,"ui_threat_slip_frame")
  notice_frame.set_texture_margin(SIDE_LEFT,15)
  notice_frame.set_texture_margin(SIDE_RIGHT,15)
  notice_frame.set_texture_margin(SIDE_TOP,12)
  notice_frame.set_texture_margin(SIDE_BOTTOM,12)
 notice_frame.modulate_color=tint
 draw_style_box(notice_frame,rect)

func _update_view_data() -> void:
 var s:Dictionary=rules.s
 hand_lift.resize(s.hand.size())
 var new_signature:=hash([s.watch,s.round,s.gate,s.lamp,s.tide,s.leak_guard,s.lights,s.gate_penalty,s.intent,s.relics,s.get("weather",""),s.get("prayer",false),s.hand,s.get("weak_guard",0)])
 if rules.mode=="play" and new_signature!=defense_signature:
  incoming=P.incoming(rules)
  defense_signature=new_signature
 preview_data={}
 preview_index=-1
 if rules.mode!="play" or not overlay.is_empty() or resolving>0:return
 var index:=selected if selected>=0 else hover
 if index<0 or index>=s.hand.size() or (selected<0 and hovered_for<0.20):return
 var card:Dictionary=s.hand[index]
 preview_index=index
 preview_data=rules.simulate_play(index,target,lamp_cell if rules.requires_lamp(card) else -1,lamp_source)

func _draw() -> void:
 if not is_instance_valid(game) or rules==null or font==null:return
 if overlay=="city_support":
  _draw_city_support()
  return
 if rules.mode=="map" and overlay.is_empty() and resolving<=0:
  RouteView.map_draw(self,rules.route,_route_focus(),mouse_at)
  return
 if rules.mode in ["setup","starter"] and overlay.is_empty():
  _modal()
  return
 var s:Dictionary=rules.s
 if rules.outcome.get("result","")=="lost":
  draw_rect(Rect2(Vector2.ZERO,EXTENT),Color(0.02,0.04,0.06,smoothstep(0.0,2.15,summary_time)*0.26))
 _top(s)
 _status(s)
 _intents(s)
 if _can_escort():button(ESCORT,"扑灭船火 · G" if rules.s.intent[target].id=="T20" else "护送民船 · G")
 _hand(s)
 if rules.mode=="play" and not juice.busy() and overlay.is_empty():
  if not dragging:_tooltips(s)
  _aim()
 juice.draw(self)
 _draw_flying_card()
 if juice.busy():
  _ribbon(Rect2(375,314,210,20),"演出 ×2" if juice.speed>1 else "单击 / Space · 2×",ACCENT,10)
 elif rules.mode=="ending":
  if summary_time>2.2 or rules.outcome.result=="exit":_ending()
  elif rules.outcome.result=="lost":center("城灯一盏盏熄去",Vector2(463,216),24,ACCENT)
  elif rules.outcome.result=="retreat":center("门关了。人都还在。",Vector2(466,215),29,ACCENT)
 elif not overlay.is_empty() or rules.mode!="play":_modal()

func _icon(id:int,r:Rect2,tint:=Color.WHITE) -> void:
 draw_texture_rect_region(asset(ART_DIR,"ui_icons"),r,Rect2(id*32,0,32,32),tint)

func _rail(rect:Rect2,edge:=ACCENT,tint:=Color.WHITE) -> void:
 _notice(rect,Color.WHITE.lerp(tint,0.18))
 draw_line(rect.position+Vector2(16,3),Vector2(rect.end.x-16,rect.position.y+3),Color(edge,0.58))

func _chip(rect:Rect2,label:String,hue:=ACCENT,font_size:=10) -> void:
 _lacquer(rect,false,OLD_PAPER)
 center(label,rect.get_center()+Vector2(0,3),font_size,hue)

func _ribbon(rect:Rect2,words:String,tint:=PAPER,font_size:=12) -> void:
 _rail(rect,Color("927352"),Color(0.10,0.15,0.16,0.98))
 _fit(words,rect.position+Vector2(9,rect.size.y*0.5+4),rect.size.x-18,font_size,tint)

func _fit(words:String,at:Vector2,max_width:float,font_size:int,tint:Color) -> void:
 var trial:=font_size
 while width(words,trial)>max_width and trial>9:trial-=1
 var label:=words
 while width(label,trial)>max_width and label.length()>2:
  label=label.substr(0,label.length()-2)+"…"
 text(label,at,trial,tint)

func _delta_readout(field:String,at:Vector2,tint:Color) -> void:
 if not preview_data.get("ok",false):return
 var amount:=roundi(float(preview_data.get(field,0)))
 if amount==0:return
 var label:="%+d"%amount
 var r:=Rect2(at-Vector2(5,12),Vector2(width(label,11)+12,16))
 _chip(r,label,tint if amount>0 else RED,11)

func _top(s:Dictionary) -> void:
 _prop("top_water_ruler",Rect2(242,7,476,56))
 var watch:=rules.table_watch()
 var title:String=(("剧情 "+D.NUMERALS[s.watch]+"更") if rules.story else (D.NUMERALS[s.watch]+"更"))+" · "+D.WATCHES[watch]
 _fit(title,Vector2(270,35),139,16,PAPER)
 text("更漏 %d / %d"%[s.round,rules.budget()+int(s.grace)],Vector2(272,46),9,OLD_PAPER)
 _icon(P.Icon.BOAT,Rect2(429,23,20,20),ACCENT)
 var visible_progress:int=s.progress if shown_progress<0 else roundi(shown_progress)
 text("过门  %d / %d"%[visible_progress,rules.goal()],Vector2(455,31),14,PAPER)
 _oil_bar(Rect2(454,42,69,5),float(visible_progress)/rules.goal(),Color("e8aa48"))
 _delta_readout("progress",Vector2(531,45),GREEN)
 draw_texture_rect_region(asset(ART_DIR,"seal_emblems"),Rect2(588,23,13,19),Rect2(128,0,32,32),ACCENT)
 text("潮位  %d / 5"%s.tide,Vector2(610,32),12,PAPER)
 for i in range(6):
  var at:=Vector2(611+i*10,38)
  draw_rect(Rect2(at,Vector2(7,4)),ACCENT if i<=s.tide else WOOD)
  if i<=s.tide:draw_line(at,at+Vector2(6,0),PAPER)
 if not rules.node.is_empty() and rules.node.get("weather","")!="":
  var hue:=BLUE if rules.node.weather=="storm" else RED
  _chip(Rect2(252,61,75,18),rules.DefenseMap.WEATHER[rules.node.weather],hue)
 if rules.route:
  var tune:Array=rules.DefenseMap.MUTATORS[rules.route.mutator]
  _chip(Rect2(407,60,146,18),"夜局 · "+tune[0],ACCENT)
 _pulsed_icon(P.Icon.STELE,Rect2(581,62,16,16),"relic",ACCENT)
 var relic:=D.name_of(s.legacy) if not s.legacy.is_empty() else ""
 if not s.relics.is_empty():relic=D.name_of(s.relics[-1])+" +%d"%s.relics.size()
 if juice.badge_amount("relic")>0 and not recent_relic.is_empty():relic=recent_relic
 if not relic.is_empty():_fit(relic,Vector2(600,74),106,10,OLD_PAPER)
 button(MENU,"菜单 · Esc")

func _oil_bar(rect:Rect2,value:float,hue:Color) -> void:
 draw_rect(rect.grow(1),INK)
 draw_rect(rect,INDIGO)
 var length:=floorf(clampf(value,0.0,1.0)*rect.size.x)
 if length<1:return
 draw_rect(Rect2(rect.position,Vector2(length,rect.size.y)),hue)
 draw_line(rect.position,rect.position+Vector2(length-1,0),Color(PAPER,0.8))
 for x in range(6,int(rect.size.x),6):
  draw_line(rect.position+Vector2(x,rect.size.y-2),rect.position+Vector2(x,rect.size.y-1),Color(INK,0.33))

func _status(s:Dictionary) -> void:
 _prop("ink_wash_left",Rect2(0,48,207,352))
 var loss:=juice.vignette
 var lp:=Vector2(12+roundf(sin(juice.time*104)*loss*5),57)
 _prop("lantern_hp_badge",Rect2(lp,Vector2(49,49)),Color.WHITE.lerp(Juice.RED,loss))
 if loss>0.12:text("−%d"%juice.lamp_loss,Vector2(143,76),15,Color(Juice.RED,loss))
 text("城灯",Vector2(66,72),13,OLD_PAPER)
 text("%d / %d"%[maxi(1,roundi(_hud_lamp(s))) if _hud_lamp(s)>0 else 0,s.max_lamp],Vector2(66,96),25,PAPER)
 _delta_readout("lamp",Vector2(140,93),ACCENT)
 _oil_bar(Rect2(67,103,110,7),_hud_lamp(s)/float(s.max_lamp),Color("e8aa48"))
 var shield_tint:=Color.WHITE if s.gate>0 else Color(PAPER,0.49)
 _prop("shield_gate_badge",Rect2(14,116,45,44),shield_tint)
 text("闸防护盾",Vector2(66,123),12,Color(OLD_PAPER,shield_tint.a))
 text("%d / %d"%[roundi(s.gate),rules.gate_cap(s)],Vector2(66,147),21,Color(BLUE,shield_tint.a))
 _delta_readout("gate",Vector2(140,145),BLUE)
 _oil_bar(Rect2(67,154,110,5),s.gate/float(rules.gate_cap(s)),Color(BLUE,0.8))
 var active:bool=s.morale>=rules.mobilize_cost() and not s.mobilized
 var pulse:=juice.badge_amount("morale")
 var jade:=MOB.grow(roundf(pulse*4))
 _prop("morale_jade_seal",jade,ACCENT if active and MOB.has_point(mouse_at) else (Color.WHITE if active else Color(OLD_PAPER,0.76)))
 text("街坊民心",Vector2(66,176),12,OLD_PAPER)
 text("×%.1f"%rules.morale_mult(s),Vector2(64,201),25,ACCENT)
 if active:text("动员 · M",Vector2(129,197),10,OLD_PAPER)
 _delta_readout("morale",Vector2(140,186),ACCENT)
 var stance:="蓄势" if s.get("prepared",false) else ("弱防%d"%s.get("weak_guard",0) if s.get("weak_guard",0)>0 else "")
 if stance!="":_chip(Rect2(134,58,43,15),stance,ACCENT if s.get("prepared",false) else RED)
 _warning()
 for i in range(4):
  var r:=_stamp_box(i)
  var spent:bool=i not in s.seals
  _seal(r,Color(OLD_PAPER,0.49) if spent else Color.WHITE)
  center(D.STAMPS[i],r.get_center()+Vector2(0,3),10,Color(PAPER,0.60) if spent else PAPER)
 _draw_pattern(s)

func _warning() -> void:
 var leak:int=incoming.get("leak",0)
 var forecast:=rules.mode=="play"
 var unsafe:=leak>0 and forecast
 var tint:=RED if unsafe else GREEN
 var r:=Rect2(17,218,164,28)
 _lacquer(r,false,Color("d58d74") if unsafe else Color("a7b895"))
 _icon(P.Icon.PIERCE if unsafe else P.Icon.SHIELD,Rect2(24,225,15,15),tint)
 var header:="漏伤 −%d 城灯"%leak if unsafe else "本回合可全挡"
 if not forecast:header="留灯待下一更"
 text(header,Vector2(43,231),11,tint)
 if forecast:text("挡下 %d　·　城灯 −%d"%[incoming.get("blocked",0),leak],Vector2(43,241),8,PAPER)

func _lamp_box(cell:int) -> Rect2:
 return Rect2(21+(cell%4)*18,310+(cell/4)*15,15,13)

func _draw_pattern(s:Dictionary) -> void:
 var diagram:=rules.pattern(s)
 var cols:=rules.columns(s)
 draw_line(Vector2(20,289),Vector2(178,289),Color(OLD_PAPER,0.43))
 text("鱼灯阵 %d/%d"%[diagram.lit,cols*2],Vector2(20,304),10,PAPER)
 text("刻痕 %d/%d"%[s.steles.size(),rules.stele_capacity()],Vector2(105,304),10,PAPER)
 for cell in Pattern.slots(cols):
  var r:=_lamp_box(cell)
  var is_lit:bool=s.grid[cell]
  var connected:bool=is_lit and (diagram.full or (cell/4) in diagram.rows or (cell%4) in diagram.pairs)
  _lacquer(r,connected,ACCENT if is_lit else Color(Color.WHITE,0.49))
  _pulsed_icon(P.Icon.LANTERN,r.grow(-1),"pattern",Color.WHITE if is_lit else Color(0.47,0.53,0.51,0.75))
  if cell in [lamp_cell,lamp_source]:draw_line(r.position,r.position+Vector2(r.size.x,0),ACCENT)
 for i in range(rules.stele_capacity()):
  _pulsed_icon(P.Icon.STELE,Rect2(STATUS_STELE+Vector2(i*17,-8),Vector2(15,18)),"stele_%d"%i if i<s.steles.size() else "",Color.WHITE if i<s.steles.size() else Color("687778"))
 var caption:=Pattern.caption(diagram)
 if not caption.is_empty():_fit(caption,Vector2(20,351),154,10,ACCENT)

func _intents(s:Dictionary) -> void:
 text("河口急报",Vector2(775,74),16,ACCENT)
 text("本回行动 ↓",Vector2(879,73),10,OLD_PAPER)
 var cards:Array=frame_intents if display_intents else s.intent
 for i in range(maxi(3,cards.size())):
  var r:=_row(i)
  var compact:=r.size.y<70
  var charge:float=charge_slots.get(i,-9.0)
  var t:=clampf((juice.time-charge)/0.20,0,1)
  if t<1:r.position.x-=roundf(sin(t*PI)*22)
  r.position+=juice.row_offset(i).round()
  if i>=cards.size() or cards[i].is_empty():
   if i==0 and cards.is_empty():_chip(Rect2(797,101,111,20),"河面暂无动静",OLD_PAPER,11)
   continue
  var threat:Dictionary=cards[i]
  var row:Array=D.THREATS[threat.id]
  var resident:bool=row[1]=="民"
  var action:=rules.threat_intent(threat)
  var charging:bool=(threat.id=="T26" or threat.get("shifted",false)) and action.action=="wait"
  var danger:bool=action.force>0 or action.snuff>0 or charging
  var focus:=i==_aim_target() or i==intent_hover or i==target or t<1.0
  _notice(r,Color.WHITE if focus else Color(OLD_PAPER,0.98))
  if focus:
   draw_line(r.position+Vector2(15,5),r.position+Vector2(r.size.x-16,5),ACCENT)
   draw_line(r.position+Vector2(18,r.size.y-10),r.position+Vector2(r.size.x-19,r.size.y-10),Color(ACCENT,0.63))
  _fit_art(ART_DIR,P.THREAT_ART[threat.id],Rect2(r.position+Vector2(9,10 if compact else 14),Vector2(40,35)))
  _fit(row[0],r.position+Vector2(52,16 if compact else 20),117,14,PAPER)
  _fit(action.label,r.position+Vector2(52,30 if compact else 36),120,11 if compact else 12,RED if danger else OLD_PAPER)
  _intent_medal(r,action,resident,charging)
  if threat.force>0:_threat_health(r,threat,row[2],s.p3)
  _threat_status(r,threat,cards,i)
  if preview_data.get("ok",false):
   var retired:bool=not preview_data.state.intent.any(func(item):return item.get("serial",-1)==threat.get("serial",-1))
   var amount:=P.target_delta(s.intent,preview_data.state.intent,i,retired)
   if amount>0:_threat_stamp(r,amount,retired)
  var flash:=juice.row_flash(i)
  if flash>0.0:_notice(r,Color(PAPER,flash))
  if threat.id==D.PIRATE and not s.pirate_hold.is_empty():_draw_hostages(s.pirate_hold)

func _intent_medal_rect(r:Rect2) -> Rect2:
 return Rect2(r.position+Vector2(-17,21),Vector2(32,32))

func _intent_medal(r:Rect2,action:Dictionary,resident:bool,charging:bool) -> void:
 var medal:=_intent_medal_rect(r)
 _coin(medal)
 if charging:
  draw_texture_rect_region(asset(UI_DIR,"ui_npc_seal"),medal.grow(-6),Rect2(34,64,26,21))
  return
 var glyph:=P.Icon.SHIELD
 if resident:glyph=P.Icon.LANTERN
 elif action.snuff>0 or action.action=="oil":glyph=P.Icon.FIRE
 elif action.force>0:glyph=P.Icon.SWORD
 elif action.action=="skip":glyph=P.Icon.WIND
 _icon(glyph,medal.grow(-6),ACCENT if resident else (RED if action.force>0 or action.snuff>0 else OLD_PAPER))

func _threat_health(r:Rect2,threat:Dictionary,maximum:float,phase:int) -> void:
 var armor:int=threat.get("armor",0)
 var y:=r.size.y-28 if r.size.y>=70 else r.size.y-24
 var track:=Rect2(r.position+Vector2(53,y),Vector2(63 if armor>0 else 82,5))
 if armor>0:
  var armor_frame:=track.grow(2)
  draw_rect(armor_frame,Color("435467"))
  draw_rect(armor_frame,Color("b5c5cd"),false,1)
  for corner in [armor_frame.position,armor_frame.end-Vector2(2,2),Vector2(armor_frame.end.x-2,armor_frame.position.y),Vector2(armor_frame.position.x,armor_frame.end.y-2)]:
   draw_rect(Rect2(corner,Vector2(2,2)),Color("dce7e8"))
  _fit("甲 %d"%armor,r.position+Vector2(120,y+5),25,9,Color("dce7e8"))
 _oil_bar(track if armor<=0 else track.grow(-1),float(threat.force)/maximum,CINNABAR)
 text(str(threat.force),r.position+Vector2(151,y+5),11,PAPER)
 if threat.id=="T12":text("%d阶"%phase,r.position+Vector2(151,y+14),8,ACCENT)

func _threat_status(r:Rect2,foe:Dictionary,cards:Array,index:int) -> void:
 var x:=r.position.x+17
 var tags:Array=[]
 var enemy=EngineRules.Enemy
 var tactical:Dictionary={"T27":"号令","T29":"潜行","T30":"殉爆"}
 if enemy.covered({"intent":cards},index):tags.append(["受掩护",OLD_PAPER])
 if foe.id=="T28" and foe.get("stun",0)==0:tags.append(["掩护",OLD_PAPER])
 if tactical.has(foe.id):tags.append([tactical[foe.id],ACCENT])
 for item in [["vulnerable","破绽",PAPER],["scorch","灼烧",ACCENT],["weak","迟滞",OLD_PAPER],["stun","已眩晕",ACCENT]]:
  var count:int=foe.get(item[0],0)
  if count<=0:continue
  var label:String=item[1]+(str(count) if item[0]!="stun" else "！")
  tags.append([label,item[2]])
 for tag in tags:
  var chip:=Rect2(x,r.end.y-(14 if r.size.y<70 else 18),width(tag[0],9)+8,11)
  if chip.end.x>r.end.x-6:break
  _chip(chip,tag[0],tag[1],9)
  x=chip.end.x+3

func _threat_stamp(r:Rect2,amount:int,retired:bool) -> void:
 var stamp:=Rect2(r.position+Vector2(3,39),Vector2(51,12))
 _lacquer(stamp,false,Color("ecaa96"))
 center("击退！" if retired else "−%d 敌势"%amount,stamp.get_center()+Vector2(0,3),9,Color("ffd0a7"))

func _draw_hostages(cards:Array) -> void:
 var r:=Rect2(753,320,191,20)
 _rail(r,Color("ad7562"),Color("392d2b"))
 _fit("扣押 %d · "%cards.size()+"、".join(cards.map(func(card):return card.name)),r.position+Vector2(7,14),179,10,Color("ecc7a4"))

func _wrap(label:String,at:Vector2,bound:float,font_size:int,tint:Color,max_lines:=4) -> void:
 var line:=""
 var count:=0
 for letter in label:
  if not line.is_empty() and width(line+letter,font_size)>bound:
   text(line,at+Vector2(0,count*(font_size+3)),font_size,tint)
   count+=1
   if count>=max_lines:return
   line=""
  line+=letter
 if not line.is_empty():text(line,at+Vector2(0,count*(font_size+3)),font_size,tint)

func _hand(s:Dictionary) -> void:
 _prop("hourglass_ap_badge",Rect2(16,359,112,44))
 text("更漏",Vector2(64,373),8,OLD_PAPER)
 center("%d/5"%s.ap,Vector2(96,390),22,ACCENT)
 button(BOOK,"牌库 · Tab")
 button(BURN,"燃灯 · F",false,not s.burn)
 text("抽牌 %d   弃牌 %d"%[s.deck.size(),s.discard.size()],Vector2(20,465),10,Color(PAPER,0.74))
 var active:=selected if selected>=0 else hover
 for i in range(s.hand.size()):
  if i!=active:_render_hand_card(s.hand[i],i,false)
 if active>=0 and active<s.hand.size():_render_hand_card(s.hand[active],active,true)
 text("守夜钱  %d"%s.bank,Vector2(805,366),11,ACCENT)
 for i in range(3):
  var rect:=_gadget_box(i)
  var label:String=D.GADGETS[s.gadgets[i]] if i<s.gadgets.size() else "空器物槽"
  button(rect,label+" · "+"ZXC"[i],pad_gadget==i,i<s.gadgets.size())
  _seal(Rect2(rect.position+Vector2(6,4),Vector2(10,10)),Color(OLD_PAPER,0.62))
 if _has_whale():text("W · 深思",Vector2(884,366),10,ACCENT)
 var ready:=resolving<=0
 var over:=ready and END_TURN.has_point(mouse_at)
 _prop("gong_end_turn",END_TURN,Color(1.16,1.10,0.81) if over else (Color.WHITE if ready else Color(OLD_PAPER,0.66)))
 text("结束回合",Vector2(851,447),13,ACCENT if over else PAPER)
 text("Space / Start",Vector2(852,461),9,OLD_PAPER)
 var tip:=message if not message.is_empty() else "1–9 选牌    Q/E 选威胁    拖入拱门或急报牌    Space 出牌 / 过回合"
 if rules.mode=="play" and rules.table_watch()==0 and s.round<=2 and message.is_empty():
  tip="先用石墙护墩，为撞来的浮木留一点护盾。" if s.round==1 else "流民小舟不伤城灯，可付出资源送人过门。"
 if message.is_empty() and show_controls:
  tip="十字键选牌 / 灯位　A 确认　LB/RB 选威胁　X 器物　Y 牌库　Start 过回合"
 center(tip,Vector2(481,476),11,Color(DARK,0.80))
 center(tip,Vector2(480,475),11,Color(PAPER,0.62))

func _gadget_box(index:int) -> Rect2:
 return Rect2(806,372+index*17,137,17)

func _use_gadget(index:int) -> void:
 if index<0 or index>=rules.s.gadgets.size():return
 var item:int=rules.s.gadgets[index]
 if rules.gadget(index,target,selected if selected>=0 else hover):
  if item==8:selected=-1;hover=-1
  if item==7:target=mini(target,rules.s.intent.size()-1)
  pad_gadget=-1
  game.sound.cue("interact",0.03,80,1.14)
  _ambient_beats()
 else:message=D.GADGET_NOTES[item]


func _fit_art(folder:String,stem:String,r:Rect2) -> void:
 var texture:=asset(folder,stem)
 var dim:=texture.get_size()
 var scale_to:=minf(r.size.x/dim.x,r.size.y/dim.y)
 var drawn:=dim*scale_to
 draw_texture_rect(texture,Rect2(r.get_center()-drawn*0.5,drawn),false)

func _render_hand_card(card:Dictionary,index:int,active:bool) -> void:
 var rect:=_drawn_hand_rect(index)
 var shadow:=rect.position+Vector2(rect.size.x*0.5,rect.size.y-1)
 var lift:float=hand_lift[index] if index<hand_lift.size() else 0.0
 if dragging and index==selected:shadow.y+=8
 var at:=shadow.round()
 for j in range(5):
  var spread:=floorf(rect.size.x*(0.52-0.052*j))
  draw_rect(Rect2(at+Vector2(-spread,j),Vector2(spread*2,2)),Color(DARK,(0.54-float(j)*0.067)*(1.0-lift*0.22)))
 _pose_card(card,rect.get_center().round(),rect.size,_card_bend(index),index,-1,active and (lift>0.13 or dragging))

func _card(card:Dictionary,r:Rect2,i:int,hot:bool,transform:Transform2D,cost_override:=-1) -> void:
 _prop("card_scroll_frame",r)
 if r.size.y<70:return
 var tone:Color=[CINNABAR,WOOD,INDIGO,Color("e8aa48"),INK][card.school]
 var tab:=Rect2(r.position+Vector2(24,7),Vector2(r.size.x-33,14))
 draw_rect(tab,tone)
 draw_line(tab.position,tab.position+Vector2(tab.size.x,0),OLD_PAPER)
 var price:=rules.card_cost(rules.s,card) if cost_override<0 else cost_override
 center(str(price),r.position+Vector2(r.size.x*(12.0/112),17),15,INK)
 text(D.SCHOOLS[card.school],r.position+Vector2(27,18),9,PAPER if card.school!=3 else INK)

 var name:String=card.name+("+" if card.upgraded else "")
 _fit(name,r.position+Vector2(10,36),r.size.x-19,14,INK)
 var portrait:=Rect2(r.position+Vector2(12,41),Vector2(r.size.x-24,maxf(10,r.size.y-83)))
 draw_rect(portrait,Color(OLD_PAPER,0.52))
 draw_line(portrait.position,portrait.position+Vector2(portrait.size.x,0),Color(WOOD,0.28))
 var picture:=P.card_art(card)
 _fit_art(picture[0],picture[1],portrait.grow(-1))
 var enchant:String=card.get("enchant","")
 var tag:String=D.ENCHANTS[enchant][0] if D.ENCHANTS.has(enchant) else ("零费衍生" if card.id in D.DERIVED else "")
 if card.effects.get("exhaust",false):tag+=" · 消耗" if not tag.is_empty() else "消耗"
 if not tag.is_empty():
  var tag_width:=width(tag,9)+9
  var y:=r.position.y+8 if tag_width<=34 else portrait.position.y+3
  var seal:=Rect2(Vector2(r.end.x-tag_width-8,y),Vector2(tag_width,12))
  _lacquer(seal,false,Color.WHITE)
  center(tag,seal.get_center()+Vector2(0,3),9,ACCENT)
 elif r.size.x>=91:text(str(i+1),Vector2(r.end.x-17,r.position.y+18),8,PAPER if card.school!=3 else INK)
 var lines:=P.card_lines(card)
 for line in range(lines.size()):
  var phrase:String=lines[line]
  var size:=clampi(roundi(r.size.x/7.5),13,15)
  var squeeze:=minf(1.0,(r.size.x-17)/maxf(1.0,width(phrase,size)))
  var baseline:=Vector2(r.get_center().x,r.end.y-26+line*15)
  draw_set_transform_matrix(transform*Transform2D(0.0,Vector2(squeeze,1.0),0.0,baseline))
  center(phrase,Vector2.ZERO,size,INK)
 draw_set_transform_matrix(transform)
 if hot:
  for corner in [r.position+Vector2(4,6),Vector2(r.end.x-8,r.position.y+6),Vector2(r.position.x+5,r.end.y-12),r.end-Vector2(9,12)]:
   draw_rect(Rect2(corner,Vector2(4,2)),ACCENT)
   draw_rect(Rect2(corner+Vector2(1,2),Vector2(2,3)),Color(ACCENT,0.58))

func _card_effect(card:Dictionary) -> String:
 return P.plain(card,{})

func _tooltips(s:Dictionary) -> void:
 if preview_index>=0 and preview_index<s.hand.size():
  var card:Dictionary=s.hand[preview_index]
  var words:=P.plain(card,preview_data)
  if not preview_data.get("ok",false) and not preview_data.get("reason","").is_empty():
   words+=" · "+str(preview_data.reason)
  if rules.requires_lamp(card) and preview_data.get("ok",false):
   var shape:=Pattern.caption(preview_data.patterns)
   if not shape.is_empty():words+=" · 落灯后 "+shape
  var label_width:=minf(538,width(words,12)+20)
  var r:=Rect2(clampf(_hand_rect(preview_index).get_center().x-label_width*0.5,197,749-label_width),291,label_width,23)
  _ribbon(r,words,PAPER)
 if intent_hover>=0 and intent_hover<s.intent.size():
  var threat:Dictionary=s.intent[intent_hover]
  var words:String=D.THREATS[threat.id][7]
  words=words.replace("民船安渡 ×0.7","民船慢三成").replace("民船 ×0.8","民船慢两成").replace("−6 闸防","撞门").replace("敌势","船势")
  _help(words,Rect2(548,232,195,57))
  return
 if TIDE_HIT.has_point(mouse_at):
  var tide_words:="涨潮时船走得快，落潮会让敌船搁浅。"
  if "R21" in s.relics:
   var levels:PackedStringArray=[]
   for level in rules.tide_forecast():levels.append(str(level))
   tide_words+=" 接下来 "+" → ".join(levels)
  _help(tide_words,Rect2(755,53,190,44))
  return
 if RELIC_HIT.has_point(mouse_at):
  var id:String=s.relics[-1] if not s.relics.is_empty() else str(s.legacy)
  var explain:="遗物和传承会自动帮你。按 I 查看。"
  if not id.is_empty():explain=D.legacy_description(id)
  _help(explain,Rect2(747,53,195,45))
  return
 var words:=""
 for i in range(s.steles.size()):
  if Rect2(STATUS_STELE+Vector2(i*17,-8),Vector2(15,18)).has_point(mouse_at):
   _help(s.steles[i].name+" · 回合初触发六成。"+_card_effect(s.steles[i]),Rect2(198,274,248,60))
   return
 if MOB.has_point(mouse_at):words="点击火苗烧 %d 层民心动员 · M。每更一次。"%rules.mobilize_cost()
 elif BURN.has_point(mouse_at):words="弃掉选中的一张牌，换 1 点体力。每回合一次。"
 elif BOOK.has_point(mouse_at):words="翻看本局所有卡牌、抽牌堆和弃牌堆。"
 elif Rect2(12,58,169,54).has_point(mouse_at):words="城灯是生命，归零就守不住水门。"
 elif Rect2(12,116,169,44).has_point(mouse_at):words="护盾挡普通撞击，回合结束通常会消失。"
 elif Rect2(63,165,115,37).has_point(mouse_at):words="民心越高，同一张牌送过门的人越多。"
 for i in range(4):
  if _stamp_box(i).has_point(mouse_at):
   words=["阿秀送汤：回 3 城灯，加 2 民心。","沈安帮守：削掉目标 12 敌势。","陈伯扎灯：立即点亮两盏鱼灯。","老周通队：抽 3 张牌，回 1 点体力。"][i]
 if not words.is_empty():
  _help(words,Rect2(12,348,178,36))
  return
 for i in range(3):
  if not _gadget_box(i).has_point(mouse_at) and pad_gadget!=i:continue
  var note:String=D.GADGET_NOTES[s.gadgets[i]] if i<s.gadgets.size() else "空器物槽。可在更间商铺购买。"
  _help(note,Rect2(756,298,189,41))
  return

func _help(words:String,r:Rect2) -> void:
 _rail(r,Color("977b57"),Color(0.09,0.14,0.15,0.99))
 _wrap(words,r.position+Vector2(8,15),r.size.x-16,11,PAPER,2 if r.size.y<47 else 3)

func _modal_head(title:String,detail:String) -> void:
 var r:=Rect2(230,112,500,204)
 _notice(r)
 _lacquer(Rect2(r.position+Vector2(13,8),Vector2(r.size.x-26,24)))
 text(title,r.position+Vector2(23,26),22,ACCENT)
 _wrap(detail,r.position+Vector2(23,49),r.size.x-46,12,IVORY,2)

func _draw_city_support() -> void:
 _modal_head("今夜城内驰援","白日里奔走过的街巷，到了夜里都有人替你照应。")
 var lines:Array=rules.city_support.get("lines",[])
 for i in range(lines.size()):
  var at:=Vector2(258+244*(i/3),180+30*(i%3))
  var phrase:String=lines[i]
  text(phrase.get_slice(" · ",0),at,13,ACCENT)
  _fit(phrase.get_slice(" · ",1),at+Vector2(0,13),217,11,PAPER)
 button(CITY_AID_CONTINUE,"查看全城沙盘 · Enter / A",true)

func _modal() -> void:
 var s:Dictionary=rules.s
 var modal:=overlay if not overlay.is_empty() else rules.mode
 var options:Array=[]
 var title:=""
 var desc:=""
 if modal=="starter":
  RouteView.starters(self,pad_choice,mouse_at)
  return
 if modal in ["workshop","camp","market"] and not rules.node_task.is_empty():
  _draw_service_cards()
  return
 if modal=="carve":
  _draw_carve()
  return
 match modal:
  "setup":
   title="水门旧物 · 传承"
   desc="随身带一件旧物，再去听今晚的更鼓。"
   for id in rules.unlocked_legacy.slice(choose_page*3,choose_page*3+3):options.append(D.name_of(id)+" · "+D.legacy_description(id))
  "menu":
   title="水门更鼓暂歇"
   desc="可回到牌桌，也可准备撤往内城。"
   options=["继续守夜","弃守水门，全员撤入内城" if rules.can_retreat() or rules.story else "结束试守（首更未达半程，无奖励）","查看牌库"]
  "confirm":
   title="让所有人撤入内城？"
   desc="确认后结束本局。灯与城门，都可以留在身后。"
   options=["留在水门","确认撤离"]
  "mobilize":
   title="民心动员 · 消耗 %d 层"%rules.mobilize_cost()
   desc="每更一次，随即生效。"
   options=["挑灯助威 · 本回合安渡 ×1.4","全城搬石 · 闸防 +15","送汤上城 · 灯火 +5"]
  "workshop":
   title=rules.node.title+" · 夜巡锻造"
   desc="本处只择一项。现有 %d 守夜钱，碑位 %d / %d。"%[s.bank,s.steles.size(),rules.stele_capacity()]
   options=["贴一枚随机金标附魔","折扣刻墙碑 · %d 钱"%rules.stele_price(),"删一张基础牌或湿寒"]
  "camp":
   title=rules.node.title+" · 添灯歇脚"
   desc="此处可疗伤，或把一张牌淬炼至本局结束。"
   options=["歇脚 · 恢复 %d 城灯"%(12 if "R42" in s.relics else 8),"淬炼一张牌"]
  "market":
   title=rules.node.title+" · 船具行"
   desc="守夜钱 %d。器物槽 %d / 3。"%[s.bank,s.gadgets.size()]
   options=["买新牌　%d 钱"%rules.market_price(35),"买主动器物","买遗物　%d 钱"%rules.market_price(65),"删一张基础牌或湿寒　%d 钱"%rules.market_price(25)].slice(choose_page*3,choose_page*3+3)
  "reward","shop":
   title="更间领赏" if modal=="reward" else "老周私房船具摊"
   desc="选一项带走。守夜钱 %d 文。"%s.bank
   if rules.route and modal=="reward" and rules.node.kind=="elite":
    var drop:Dictionary=s.cards[-1]
    desc="精英赏已入库 · %s / 【%s】%s · 再择一张牌。"%[D.name_of(s.relics[-1]),D.ENCHANTS[drop.enchant][0],drop.name]
   for prize in rules.rewards.slice(choose_page*3,choose_page*3+3):options.append(_reward_name(prize))
  "ransom":
   title="黑帆远去 · 赎回手牌"
   desc="每张 30 守夜钱。选择离去后，留下的牌从本局牌库移除。现有 %d 钱。"%s.bank
   for card in s.ransom:options.append(card.name+"　赎回 30 钱")
  "tools":
   title="守城手边"
   desc="十字键选择，左右翻页，A 执行，B 合上。"
   options=["民心动员","燃灯换更漏","护送选中的民船","解除漩涡","深思蓝鲸","阿秀印章","沈安印章","陈伯印章","老周印章"].slice(choose_page*3,choose_page*3+3)
  "event":
   var row:Array=D.EVENTS[rules.event_id]
   title=row[0]
   desc=row[1]
   options=row[2]
  "deck","relics":
   title="本局牌库" if modal=="deck" else "随身遗物"
   desc="牌库 %d 张，抽牌 %d 张，弃牌 %d 张。"%[s.cards.size(),s.deck.size(),s.discard.size()] if modal=="deck" else "本局携带的传承与遗物。"
   _modal_head(title,desc)
   var content:PackedStringArray=[]
   if modal=="deck":
    for card in s.cards:content.append(card.name+("+" if card.upgraded else ""))
   else:
    if not s.legacy.is_empty():content.append(D.name_of(s.legacy))
    for id in s.relics:content.append(D.name_of(id))
   _wrap("　".join(content) if not content.is_empty() else "暂无遗物",Vector2(252,194),450,14,IVORY,5)
   button(Rect2(546,282,159,23),"合上 · Esc")
   return
  _:
   return
 _modal_head(title,desc)
 for i in range(options.size()):
  _lacquer(_choose_box(i),(show_controls and i==pad_choice) or _choose_box(i).has_point(mouse_at))
  _fit("%d   "%(i+1)+options[i],_choose_box(i).position+Vector2(12,22),426,13,PAPER)
 if modal in ["setup","event","shop","ransom","tools","workshop","camp","market"]:
  var exit_title: String={"setup":"空手入更 · 0","event":"向前走 · 0","shop":"离摊 · 0","ransom":"放弃余牌 · 0","tools":"合上 · B","workshop":"离开工坊 · 0","camp":"继续巡夜 · 0","market":"离摊 · 0"}[modal]
  if modal=="shop" and rules.market_stall:exit_title="返回柜台 · 0"
  button(BACK,exit_title,show_controls and pad_choice>=options.size())
 if modal in ["reward","shop","event","ransom"]:
  button(CARVE,"刻碑 · K",show_controls and pad_choice==options.size()+int(_has_back(modal)))
 if modal=="tools":button(CARVE,"翻页 · Y")
 if (modal=="setup" and rules.unlocked_legacy.size()>3) or (modal=="shop" and rules.rewards.size()>3) or modal=="market":
  button(FLIP,"翻页 · Tab")
 if not message.is_empty():text(message,Vector2(251,309),11,Color("f5bb9b"))

func _draw_carve() -> void:
 var price:=rules.stele_price()
 _modal_head("刻痕 · 选择牌库中的牌","本局碑位 %d / %d。牌移出牌库，每回合自动触发约六成效果。"%[rules.s.steles.size(),rules.stele_capacity()])
 var page_cards:Array=rules.s.cards.slice(choose_page*3,choose_page*3+3)
 for i in range(page_cards.size()):
  _lacquer(_choose_box(i),(show_controls and i==pad_choice) or _choose_box(i).has_point(mouse_at))
  _fit(page_cards[i].name+"　"+_card_effect(page_cards[i]),_choose_box(i).position+Vector2(12,22),426,13,PAPER)
 button(CARVE,"翻页 · Tab")
 button(BACK,"返回 · Esc / B")
 text("每块 %d 钱　现有 %d 钱"%[price,rules.s.bank],Vector2(388,303),12,ACCENT)
 if not message.is_empty():text(message,Vector2(249,329),12,ACCENT)

func _reward_name(prize:Dictionary) -> String:
 match prize.kind:
  "card":
   var card:=D.card(prize.id,prize.get("upgraded",false))
   var charm:String=prize.get("enchant","")
   return ("【"+D.ENCHANTS[charm][0]+"】" if D.ENCHANTS.has(charm) else "")+("%d 钱　"%prize.price if prize.has("price") else "")+card.name+(" · 淬炼" if card.upgraded else "")+"　"+_card_effect(card)
  "relic":return ("%d 钱　"%prize.price if prize.has("price") else "")+D.name_of(prize.id)+" · "+D.RELICS[prize.id][1]
  "gadget":
   var i:int=prize.id
   return "%s  %s · %s"%[D.GADGETS[i],"已付" if rules.shop_prepaid else "%d 钱"%int(prize.get("price",D.GADGET_PRICES[i])),D.GADGET_NOTES[i]]
  _:return prize.id

func _ending() -> void:
 var o:Dictionary=rules.outcome
 var r:=Rect2(232,121,496,204)
 glow(r.get_center(),193,Color(1.0,0.61,0.26,0.17))
 tex(ART_DIR,"stele_victory_banner",r)
 var title:String={"won":"五更破晓","retreat":"弃城 · 守成","lost":"灯灭失守","exit":"更鼓未远"}[o.result]
 if o.story and o.result=="won":title="三更报晓"
 center("永昌水门    守夜勋记",Vector2(480,145),11,Color("bcbdab"))
 center(title,Vector2(480,179),33,PAPER)
 center(o.reason,Vector2(480,201),15,Color("e2cba2"))
 _ending_stat(Vector2(307,214),P.Icon.STELE,"勋记 · "+str(o.grade),str(o.score))
 _ending_stat(Vector2(424,214),P.Icon.BOAT,"平安过门",str(o.total))
 _ending_stat(Vector2(541,214),P.Icon.BEAD,"河街铜钱","+%d"%o.coins)
 if o.result=="won" and not o.story:
  center("确认后勋记入簿，六盏暖灯留在古街。",Vector2(480,277),13)
 elif o.result=="lost":center("下次试着先加护盾，或动员街坊送汤回城灯。",Vector2(480,277),13)
 elif not o.reward_relic.is_empty():center("带回 "+D.name_of(o.reward_relic)+" · 确认后入簿",Vector2(480,277),13)
 button(Rect2(380,287,200,27),"收下勋记 · Enter / A" if o.result=="won" else "返回 · Enter / A")

func _ending_stat(at:Vector2,icon:int,label:String,value:String) -> void:
 _lacquer(Rect2(at,Vector2(112,46)))
 _icon(icon,Rect2(at+Vector2(7,12),Vector2(22,23)))
 text(label,at+Vector2(37,17),10,Color("dac8a0"))
 text(value,at+Vector2(37,37),18,PAPER)

func _select_option(i:int) -> void:
 var modal:=overlay if not overlay.is_empty() else rules.mode
 message=""
 match modal:
  "starter":
   if rules.pick_starter(i):
    pad_choice=0
    if not rules.city_support.get("lines",[]).is_empty():overlay="city_support"
  "city_support":_back()
  "map":_route_pick(i)
  "workshop","camp","market":
   if not rules.node_task.is_empty():
    if i<0:rules.node_task="";choose_page=0;pad_choice=0
    elif not rules.service_card(i+choose_page*3):message="这张牌不能用于此项服务，或条件尚未满足。"
    else:choose_page=0
   elif rules.choose_service(i+choose_page*3 if i>=0 else i):choose_page=0;pad_choice=0
   else:message="请选择可用的服务。"
  "setup":
   if i<0:rules.start()
   elif choose_page*3+i<rules.unlocked_legacy.size():rules.start(rules.unlocked_legacy[choose_page*3+i])
  "menu":
   if i==0:overlay=""
   if i==1:overlay="confirm"
   if i==2:overlay="deck"
  "confirm":
   overlay=""
   if i==1:rules.retreat(rules.story)
  "mobilize":
   if rules.mobilize(i):
    overlay=""
    game.sound.cue("future_chime",0.04)
  "carve":
   if i<0:overlay="";choose_page=0;return
   if rules.carve(i+choose_page*3):
    game.sound.cue("chisel",0.04,100,0.95)
    juice.pulse("stele_%d"%(rules.s.steles.size()-1),Vector2(154,317))
    message="刻痕已落在城墙上。"
    choose_page=mini(choose_page,maxi(0,ceili(rules.s.cards.size()/3.0)-1))
   else:message="须有空碑位、足够守夜钱与可刻的牌。"
  "ransom":
   if i<0:rules.leave_ransom()
   elif not rules.redeem(i):message="守夜钱不足，或这张牌已赎回。"
  "tools":
   var command:=i+choose_page*3
   _back()
   if i>=0:_run_utility(command)
  "reward","shop":
   if i<0 and rules.mode=="shop":rules.skip_event();choose_page=0;pad_choice=0
   elif rules.pick_reward(i+choose_page*3):choose_page=0
   elif i>=0:message="暂时不能领取这一项。"
  "event":
   if i<0:rules.skip_event()
   elif not rules.choose_event(i):message="暂时缺少条件，可换一个选择。"
  "deck","relics":overlay=""

func _act_card(index:int,goal_index:int) -> void:
 if index<0 or index>=rules.s.hand.size() or juice.busy():return
 var before:=rules.s
 var card:Dictionary=before.hand[index]
 var rect:=_drawn_hand_rect(index)
 if release_at.is_finite():rect.position=release_at-rect.size*0.5
 var result:=rules.play(index,goal_index,lamp_cell,lamp_source)
 if not result.ok:
  message=result.reason
  return
 _card_timeline(before,card,index,rect,result,goal_index)
 selected=-1
 lamp_cell=-1
 lamp_source=-1
 hover=-1
 target=mini(target,rules.s.intent.size()-1)
 message=""
 game.sound.cue("paper_fold",0.02,90,1.28,-1)

func _present_round(before:Dictionary) -> void:
 _round_timeline(before,rules.last)
 selected=-1
 lamp_cell=-1
 lamp_source=-1
 hover=-1
 target=-1
 message=""

func _end_turn() -> void:
 if rules.mode!="play" or juice.busy():return
 var before:=rules.s.duplicate(true)
 rules.end_round()
 _present_round(before)

func _choose_target(i:int) -> void:
 if i<0 or i>=rules.s.intent.size():return
 target=i
 if selected>=0 and not _lamp_selected():_act_card(selected,target)

func _can_escort() -> bool:
 return rules.mode=="play" and target>=0 and target<rules.s.intent.size() and rules.s.intent[target].id in ["T09","T20"]

func _escort() -> void:
 var on_fire:bool=rules.s.intent[target].id=="T20"
 if rules.rescue_fire() if on_fire else rules.escort_ship(target):
  target=-1
  world.send_boat()
  game.sound.cue("future_chime",0.04)
  message="扑灭船火 · 过门 +45 · 守夜钱 +30" if on_fire else "民船已过白线，岸上有人接住了缆绳。"
 else:message="扑火需要 6 护盾或 1 体力。" if on_fire else "护送需要 8 安渡或足够灯火。"

func _select_hand(index:int) -> void:
 var old:=selected
 selected=index if index>=0 and index<rules.s.hand.size() else -1
 if selected>=0 and selected!=old:game.sound.cue("ui_hover",0.02,85,1.04,-2)
 lamp_cell=-1
 lamp_source=-1
 pad_in_grid=false
 if not _lamp_selected():return
 var moving:=_moving_lamp()
 _pick_first_cell(moving)

func _lamp_selected() -> bool:
 return selected>=0 and selected<rules.s.hand.size() and rules.requires_lamp(rules.s.hand[selected])

func _moving_lamp() -> bool:
 return _lamp_selected() and rules.s.hand[selected].effects.has("move_light")

func _pick_first_cell(occupied:bool) -> void:
 lamp_cell=-1
 for cell in Pattern.slots(rules.columns(rules.s)):
  if rules.steerable_cell(cell,occupied):
   lamp_cell=cell
   return

func _lamp_action() -> void:
 if _moving_lamp() and lamp_source<0:
  if not rules.steerable_cell(lamp_cell,true):return
  lamp_source=lamp_cell
  _pick_first_cell(false)
  return
 _act_card(selected,target)

func _play_selected() -> void:
 if selected<0:_end_turn()
 elif _lamp_selected():_lamp_action()
 else:_act_card(selected,target)

func _step_cell(dx:int,dy:int) -> void:
 if lamp_cell<0:return
 var cols:=rules.columns(rules.s)
 var row:=int(lamp_cell/4)
 lamp_cell=posmod(row+dy,2)*4+posmod(lamp_cell%4+dx,cols)

func _toggle_menu() -> void:
 if juice.busy():
  juice.accelerate()
  return
 overlay="" if not overlay.is_empty() else "menu"
 choose_page=0
 pad_choice=0

func _open_mobilize() -> void:
 if rules.s.morale>=rules.mobilize_cost() and not rules.s.mobilized:
  overlay="mobilize"
  pad_choice=0

func _turn_target(direction:int) -> void:
 if not rules.s.intent.is_empty():target=0 if target<0 else posmod(target+direction,rules.s.intent.size())

func _carving_allowed(which:String) -> bool:
 return which in ["reward","shop","event","ransom"]

func _has_back(which:String) -> bool:
 return which in ["setup","event","shop","ransom","carve","tools","workshop","camp","market"]

func _option_count(which:String) -> int:
 match which:
  "workshop","camp","market":
   return rules.s.cards.size() if not rules.node_task.is_empty() else {"workshop":3,"camp":2,"market":4}[which]
  "setup":return rules.unlocked_legacy.size()
  "reward","shop":return rules.rewards.size()
  "carve":return rules.s.cards.size()
  "ransom":return rules.s.ransom.size()
  "city_support":return 1
  "confirm":return 2
  "menu","mobilize","event":return 3
  "tools":return 9
 return 0

func _visible_options(which:String) -> int:
 return clampi(_option_count(which)-choose_page*3,0,3)

func _open_carve() -> void:
 overlay="carve"
 choose_page=0
 pad_choice=0
 message=""

func _open_tools() -> void:
 overlay="tools"
 choose_page=0
 pad_choice=0
 message=""

func _run_utility(command:int) -> void:
 match command:
  0:_open_mobilize()
  1:
   _burn_card(selected if selected>=0 else 0)
  2:
   if _can_escort():_escort()
  3:rules.clear_vortex()
  4:_whale_round()
  _:_use_seal(command-5)

func _next_page(which:String,step:=1) -> void:
 choose_page=posmod(choose_page+step,maxi(1,ceili(_option_count(which)/3.0)))
 pad_choice=0

func _finish_if_ready() -> void:
 if summary_time>2.2 or rules.outcome.result=="exit":game.close_night_watch()

func _back() -> void:
 overlay=""
 choose_page=0
 pad_choice=0
 message=""

func _joypad(event:InputEventJoypadButton) -> void:
 show_controls=true
 var key:=event.button_index
 if key==JOY_BUTTON_START:
  if event.pressed:start_held=0.0
  else:
   var held:=start_held
   start_held=-1.0
   if held<0 or held>=0.60:return
   if juice.busy():juice.accelerate()
   elif rules.mode=="ending":_finish_if_ready()
   elif rules.mode=="play" and overlay.is_empty():_end_turn()
  return
 if not event.pressed:return
 if juice.busy():
  if key==JOY_BUTTON_A:juice.accelerate()
  return
 if rules.mode=="ending":
  if key in [JOY_BUTTON_A,JOY_BUTTON_B]:_finish_if_ready()
  return
 var which:=overlay if not overlay.is_empty() else rules.mode
 if key==JOY_BUTTON_GUIDE:
  _toggle_menu()
  return
 if key==JOY_BUTTON_B:
  if not overlay.is_empty():_back()
  elif pad_gadget>=0:pad_gadget=-1
  elif pad_in_grid:pad_in_grid=false;lamp_source=-1;_pick_first_cell(_moving_lamp())
  else:_select_hand(-1)
  return
 if which in ["starter","map"]:
  if key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]:
   _route_focus_step(which,-1 if key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP] else 1)
  if key==JOY_BUTTON_A:_select_option(_route_focus() if which=="map" else pad_choice)
  return
 if which!="play":
  if which in ["deck","relics"]:
   if key in [JOY_BUTTON_A,JOY_BUTTON_Y,JOY_BUTTON_BACK]:_back()
   return
  var visible:=_visible_options(which)
  if key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
   var options:=visible+int(_has_back(which))+int(_carving_allowed(which))
   pad_choice=posmod(pad_choice+(1 if key==JOY_BUTTON_DPAD_DOWN else -1),maxi(1,options))
  elif key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_Y]:
   _next_page(which,-1 if key==JOY_BUTTON_DPAD_LEFT else 1)
  elif key==JOY_BUTTON_A:
   if pad_choice<visible:
    _select_option(pad_choice)
    pad_choice=mini(pad_choice,maxi(0,_visible_options(overlay if not overlay.is_empty() else rules.mode)-1))
   elif _carving_allowed(which) and pad_choice==visible+int(_has_back(which)):_open_carve()
   elif _has_back(which):_select_option(-1)
  return
 match key:
  JOY_BUTTON_LEFT_SHOULDER:_turn_target(-1)
  JOY_BUTTON_RIGHT_SHOULDER:_turn_target(1)
  JOY_BUTTON_X:
   if not rules.s.gadgets.is_empty():pad_gadget=(pad_gadget+1)%rules.s.gadgets.size()
  JOY_BUTTON_Y:overlay="deck"
  JOY_BUTTON_BACK:overlay="relics"
  JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN:
   if pad_in_grid:_step_cell(0,1 if key==JOY_BUTTON_DPAD_DOWN else -1)
   else:_open_tools()
  JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
   var direction:=1 if key==JOY_BUTTON_DPAD_RIGHT else -1
   if pad_in_grid:_step_cell(direction,0)
   elif not rules.s.hand.is_empty():_select_hand(0 if selected<0 else posmod(selected+direction,rules.s.hand.size()))
  JOY_BUTTON_A:
   if pad_gadget>=0:_use_gadget(pad_gadget)
   elif _lamp_selected() and not pad_in_grid:pad_in_grid=true
   elif selected>=0:_play_selected()

func _cell_at(where:Vector2) -> int:
 for cell in Pattern.slots(rules.columns(rules.s)):
  if _lamp_box(cell).has_point(where):return cell
 return -1

func _move_pointer(at:Vector2) -> void:
 mouse_at=at
 var next:=-1
 intent_hover=-1
 if overlay.is_empty() and rules.mode=="play" and resolving<=0:
  if dragging or _lamp_selected():
   var cell:=_cell_at(at)
   if cell>=0:lamp_cell=cell
  if not dragging:next=_hand_at(at)
  var foe:=_threat_at(at)
  if foe>=0:
   if dragging:target=foe
   else:intent_hover=foe
 if next!=hover:
  observed_hand_slot=-1
  hover=next
  hovered_for=0

func input(event:InputEvent) -> void:
 if event is InputEventJoypadButton:
  _joypad(event)
  return
 if event is InputEventMouseMotion:
  show_controls=false
  _move_pointer(local_point(event))
  return
 var key:=0
 var click:=false
 if event is InputEventKey and event.pressed and not event.echo:key=event.physical_keycode
 if event is InputEventMouseButton:
  mouse_at=local_point(event)
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
   _select_hand(-1)
   dragging=false
   return
  if event.button_index==MOUSE_BUTTON_LEFT:click=event.pressed
  if not click and dragging and event.button_index==MOUSE_BUTTON_LEFT:
   _drop_at_pointer()
   return
 if key==0 and not click:return
 show_controls=false
 if juice.busy():
  if click or key in [KEY_SPACE,KEY_ENTER]:juice.accelerate()
  return
 if rules.mode=="ending":
  if click or key in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:_finish_if_ready()
  return
 if key==KEY_ESCAPE or (click and (RouteView.MAP_MENU if rules.mode=="map" and overlay.is_empty() else MENU).has_point(mouse_at)):
  _toggle_menu()
  return
 var which:=overlay if not overlay.is_empty() else rules.mode
 if which in ["starter","map"]:
  show_controls=not click
  if key in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:_route_focus_step(which,-1 if key in [KEY_LEFT,KEY_UP] else 1)
  if key in [KEY_ENTER,KEY_SPACE]:_select_option(_route_focus() if which=="map" else pad_choice)
  if which=="starter" and key>=KEY_1 and key<=KEY_4:_select_option(key-KEY_1)
  if click and which=="map":_route_pick(RouteView.map_hit(rules.route,mouse_at))
  if click and which=="starter":
   for i in range(4):
    if RouteView.starter_box(i).has_point(mouse_at):_select_option(i);return
  return
 if which!="play":
  if key in [KEY_UP,KEY_DOWN]:
   show_controls=true
   pad_choice=posmod(pad_choice+(1 if key==KEY_DOWN else -1),maxi(1,_visible_options(which)))
  if key in [KEY_ENTER,KEY_SPACE]:_select_option(pad_choice)
  if key>=KEY_1 and key<=KEY_3:_select_option(key-KEY_1)
  if key==KEY_0 and _has_back(which):_select_option(-1)
  if key==KEY_K and _carving_allowed(which):_open_carve()
  if key in [KEY_TAB,KEY_LEFT,KEY_RIGHT]:_next_page(which,-1 if key==KEY_LEFT else 1)
  if click:
   if which=="city_support" and CITY_AID_CONTINUE.has_point(mouse_at):_back();return
   if overlay in ["deck","relics"]:_back();return
   if BACK.has_point(mouse_at) and _has_back(which):_select_option(-1);return
   if CARVE.has_point(mouse_at):
    if _carving_allowed(which):_open_carve();return
    if which in ["carve","tools"]:_next_page(which);return
   if FLIP.has_point(mouse_at) and which in ["setup","shop","workshop","camp","market"]:_next_page(which);return
   for i in range(_visible_options(which)):
    if _choose_box(i).has_point(mouse_at):_select_option(i);return
  return
 match key:
  KEY_TAB:overlay="deck"
  KEY_I:overlay="relics"
  KEY_M:_open_mobilize()
  KEY_SPACE,KEY_ENTER:_play_selected()
  KEY_Q,KEY_E:_turn_target(1 if key==KEY_E else -1)
  KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
   if _lamp_selected():_step_cell(int(key==KEY_RIGHT)-int(key==KEY_LEFT),int(key==KEY_DOWN)-int(key==KEY_UP))
  KEY_F:
   _burn_card(selected if selected>=0 else hover)
  KEY_V:rules.clear_vortex()
  KEY_G:
   if _can_escort():_escort()
  KEY_W:_whale_round()
  KEY_Z,KEY_X,KEY_C:_use_gadget([KEY_Z,KEY_X,KEY_C].find(key))
  KEY_U,KEY_J,KEY_K,KEY_L:_use_seal([KEY_U,KEY_J,KEY_K,KEY_L].find(key))
 if key>=KEY_1 and key<=KEY_9:_select_hand(key-KEY_1)
 if not click:return
 if END_TURN.has_point(mouse_at):_end_turn();return
 if ESCORT.has_point(mouse_at) and _can_escort():_escort();return
 if BOOK.has_point(mouse_at):overlay="deck";return
 if BURN.has_point(mouse_at):
  _burn_card(selected if selected>=0 else hover)
  return
 if MOB.has_point(mouse_at):_open_mobilize();return
 if Rect2(875,361,65,17).has_point(mouse_at) and _has_whale():_whale_round();return
 for i in range(3):
  if _gadget_box(i).has_point(mouse_at):_use_gadget(i);return
 var cell:=_cell_at(mouse_at)
 if cell>=0 and _lamp_selected():
  lamp_cell=cell
  _lamp_action()
  return
 for i in range(4):
  if _stamp_box(i).has_point(mouse_at):_use_seal(i);return
 var foe:=_threat_at(mouse_at)
 if foe>=0:_choose_target(foe);return
 var card:=_hand_at(mouse_at)
 if card>=0:
  if selected==card and not rules.requires_target(rules.s.hand[card]) and not _lamp_selected():_act_card(card,target)
  else:
   _select_hand(card)
   press_at=mouse_at
   dragging=true
   juice.grip(mouse_at)
   game.sound.cue("paper_fold",0.02,95,0.91,-3)

func _has_whale() -> bool:
 return "egg_deepseek_whale" in rules.s.relics and rules.s.whale_charges>0

func _route_focus() -> int:
 var open:=rules.route.available()
 return -1 if open.is_empty() else open[posmod(pad_choice,open.size())]

func _route_focus_step(which:String,step:int) -> void:
 var size_down:=4 if which=="starter" else rules.route.available().size()
 pad_choice=posmod(pad_choice+step,maxi(1,size_down))

func _route_pick(i:int) -> void:
 if not rules.choose_node(i):return
 choose_page=0
 pad_choice=0
 target=-1
 selected=-1
 preview_index=-1
 game.sound.cue("interact",0.05)

func _draw_service_cards() -> void:
 var task:=rules.node_task
 var names:={"enchant":"挑一张牌贴随机附魔","carve":"挑一张牌刻上墙","remove":"挑一张基础牌或湿寒删去","upgrade":"挑一张牌淬炼"}
 _modal_head(rules.node.title+" · "+names[task],"守夜钱 %d　·　刻碑 %d 钱　·　神速 / 双响 / 暴击 / 固守"%[rules.s.bank,rules.stele_price()])
 var page:Array=rules.s.cards.slice(choose_page*3,choose_page*3+3)
 for i in range(page.size()):
  var card:Dictionary=page[i]
  var r:=_choose_box(i)
  _lacquer(r,(show_controls and i==pad_choice) or r.has_point(mouse_at))
  var art:=P.card_art(card)
  _fit_art(art[0],art[1],Rect2(r.position+Vector2(6,3),Vector2(29,24)))
  _fit(card.name+"　"+_card_effect(card),r.position+Vector2(42,21),406,12,PAPER)
 button(FLIP,"翻页 · Tab")
 button(BACK,"返回 · 0")
 if message!="":text(message,Vector2(249,332),12,ACCENT)

func _world_point(at:Vector3) -> Vector2:
 var HUD:Vector2=game.project_to_hud(at)
 return get_global_transform_with_canvas().affine_inverse()*HUD

func _hud_lamp(s:Dictionary) -> float:
 return float(s.lamp) if shown_lamp<0 else shown_lamp


func _pulsed_icon(id:int,r:Rect2,kind:String,tint:=Color.WHITE) -> void:
 var factor:=juice.badge_amount(kind)
 if factor>0:
  r=r.grow(factor*r.size.x*0.25)
  glow(r.get_center(),r.size.x*1.5,Color(Juice.GOLD,factor*0.49))
  draw_rect(r.grow(2),Color(Juice.GOLD,factor),false,1)
 _icon(id,r,tint)

func _pose_card(card:Dictionary,at:Vector2,extent:Vector2,bend:float,index:int,cost:=-1,hot:=true) -> void:
 var transform:=Transform2D(bend,at)
 draw_set_transform_matrix(transform)
 _card(card,Rect2(-extent*0.5,extent),index,hot,transform,cost)
 draw_set_transform(Vector2.ZERO)

func _aim_target() -> int:
 if selected<0 or selected>=rules.s.hand.size() or juice.busy() or not overlay.is_empty() or rules.mode!="play":return -1
 if not rules.requires_target(rules.s.hand[selected]):return -1
 if target<0 or target>=rules.s.intent.size():return -1
 if dragging and _threat_at(mouse_at)!=target:return -1
 var card:Dictionary=rules.s.hand[selected]
 var threat:Dictionary=rules.s.intent[target]
 if preview_index==selected and not preview_data.get("ok",false):return -1
 return target if rules._valid_target(card.effects,threat) and rules.card_cost(rules.s,card)<=rules.s.ap else -1

func _aim() -> void:
 if selected<0 or selected>=rules.s.hand.size() or not rules.requires_target(rules.s.hand[selected]):return
 var lock:=_aim_target()
 if not dragging and lock<0:return
 var at:=_drawn_hand_rect(selected).get_center()
 if dragging:at=_hand_rect(selected).get_center()
 var end:=_row(lock).get_center() if lock>=0 else mouse_at
 if at.distance_to(end)>19:juice.aimer(self,at,end,lock>=0)

func _card_timeline(before:Dictionary,card:Dictionary,index:int,r:Rect2,result:Dictionary,goal_index:int) -> void:
 if juice.silent:return
 juice.begin()
 frame_intents=before.intent.duplicate(true)
 display_intents=true
 shown_progress=float(before.progress)
 progress_goal=shown_progress
 charge_slots.clear()
 var impact_at:=_world_point(Vector3(108.0,2.7,2.45))
 var fires:=P.removals(before.intent,rules.s.intent)
 var is_cannon:bool=card.effects.has("disperse") or card.id in ["gate_cannon","salvo","burn_lamps","steal","horn_shot","powder_fuse","line_spear","iron_hawser"]
 if goal_index>=0 and goal_index<frame_intents.size() and (is_cannon or rules.requires_target(card)):
  impact_at=_row(goal_index).get_center()
 if r.get_center().distance_to(impact_at)<105:r.position=_hand_rect(index).position
 var tone:=Color(D.COLORS[card.school]).lightened(0.40)
 juice.flying_card={"card":card,"start":r.get_center(),"end":impact_at,"size":r.size,"duration":0.26,"tilt":juice.tilt,"index":index,"cost":result.cost}
 juice.queue(0.26,"card_land",{"at":impact_at,"color":tone,"school":card.school})
 var delay:=0.36
 if is_cannon and not fires.is_empty():
  juice.queue(0.08,"launch",{"shots":fires})
  for i in range(fires.size()):
   var hit:Dictionary=fires[i]
   juice.queue(0.35+i*0.035,"cannon_hit",hit)
  delay=0.36
 else:frame_intents=rules.s.intent.duplicate(true)
 var beats:=P.card_beats(card,result)
 juice.beats(delay,beats)
 if int(result.progress)>=40 or P.major_retire(fires,rules.node.get("kind","")):
  juice.queue(delay+(beats.size()-1)*Juice.STEP,"grand",{"at":impact_at})
 juice.queue(delay+maxi(1,beats.size()-1)*Juice.STEP+0.22,"release")
 resolving=juice.span

func _draw_flying_card() -> void:
 var data:=juice.flying_card
 if data.is_empty() or juice.time>=data.duration:return
 var t:=clampf(juice.time/float(data.duration),0,1)
 var size:Vector2=data.size*(1.0-0.68*ease(t,1.30))
 var p:=Juice.arc(data.start,data.end,t,24)
 var tail:=Juice.arc(data.start,data.end,maxf(0,t-0.15),24)
 draw_line(tail,p,Color(Juice.GOLD,0.35),4,true)
 _pose_card(data.card,p,size,float(data.tilt)*(1.0-t)+sin(t*PI)*0.23,data.index,data.cost)

func _whale_round() -> void:
 var before:=rules.s.duplicate(true)
 if rules.whale():_present_round(before)

func _round_timeline(before:Dictionary,settled:Dictionary) -> void:
 if juice.silent:
  resolving=0.0
  return
 juice.begin()
 if rules.mode=="play":
  observed_opening=Vector2i(rules.route.floor if rules.route else int(rules.s.watch),int(rules.s.round))
 frame_intents=before.intent.duplicate(true)
 display_intents=true
 shown_lamp=float(before.lamp)
 shown_progress=float(before.progress)
 progress_goal=shown_progress
 charge_slots.clear()
 var next:=0.07
 for hit in settled.hits:
  var data:Dictionary=hit.duplicate()
  data.slot=P.attack_slot(frame_intents,hit)
  if data.has("scorch"):
   juice.queue(next,"scorch",data)
   next+=0.15
  elif data.get("storm",false):
   juice.queue(next,"guard_hit",data)
   next+=0.20
  else:
   juice.queue(next,"charge",data)
   juice.queue(next+0.20,"incoming_shot",data)
   juice.queue(next+0.42,"guard_hit",data)
   next+=0.42
 var chain:=P.round_beats(settled.get("beats",[]))
 juice.beats(next,chain)
 for i in range(chain.size()):
  if int(chain[i].get("gain",0))<40:continue
  juice.queue(next+i*Juice.STEP,"grand",{"at":_world_point(Vector3(108.0,2.8,2.45))})
  break
 if int(settled.ship)>0:juice.queue(next,"boat")
 juice.queue(next+maxi(1,chain.size()-1)*Juice.STEP+0.28,"release")
 resolving=juice.span

func _play_fx(kind:String,data:Dictionary) -> void:
 var target_gate:=_world_point(Vector3(108,1.7,2.18))
 match kind:
  "card_land":
   juice.impact(data.at,data.color,19,105.0 if data.school==0 else 89.0,45)
   if data.school in [1,2]:
    world.bloom(1.05)
    juice.impact(target_gate,Juice.GOLD,29,104,-185)
    juice.ring(target_gate+Vector2(0,58),Juice.GOLD,85,0.67,0.31)
    game.sound.cue("on" if data.school==2 else "gas_ignite",0.015,100,1.12,-4)
  "launch":
   var from:Vector2=_world_point(Vector3(109.8,4.6,1.87))
   world.flash(Juice.FIRE,13.0,Vector3(109.8,4.6,2.3))
   juice.impact(from,Juice.FIRE,25,93,41)
   game.sound.cue("gate_slam",0.025,135,1.12,-4)
   for i in range(data.shots.size()):
    var shot:Dictionary=data.shots[i]
    juice.flight(from,_row(shot.slot).get_center(),0.27+i*0.035,Juice.FIRE,i*15)
  "cannon_hit":
   var at:=_row(data.slot).get_center()
   juice.flash_row(data.slot,data.retired)
   juice.ring(at,Juice.FIRE,62,0.36)
   juice.impact(at,Juice.FIRE,39,169,85)
   juice.flare(at)
   juice.hit_stop=0.045
   game.renderer.add_shake(0.33)
   game.sound.cue("boat_crash",0.025,92,1.31,-2)
   if data.slot<frame_intents.size() and frame_intents[data.slot].get("armor",0)>0 and data.after.get("armor",0)==0:
    juice.impact(_row(data.slot).position+Vector2(91,46),Color("b5c5cd"),21,90,52)
   if data.retired:
    juice.impact(at+Vector2(0,18),Juice.ICE,31,133,180)
    juice.ring(at+Vector2(0,19),Juice.ICE,61,0.52,0.29)
    juice.shatter(_row(data.slot))
    frame_intents[data.slot]={}
   elif data.slot<frame_intents.size():frame_intents[data.slot]=data.after
  "charge":
   if data.slot>=0:charge_slots[data.slot]=juice.time
   game.sound.cue("rope_strain",0.025,130,0.80,-8)
  "incoming_shot":
   var from:=_row(data.slot).get_center() if data.slot>=0 else Vector2(757,238)
   juice.flight(from,target_gate,0.22,Juice.RED if data.loss>0 else Juice.ICE,-27)
  "scorch":
   if data.slot>=0:
    var ember_at:=_row(data.slot).get_center()
    juice.flare(ember_at)
    juice.popups.append({"text":"灼烧 −%d"%data.scorch,"index":1,"age":0.0,"life":0.4})
    game.sound.cue("gas_ignite",0,130,0.95,-5)
  "guard_hit":
   if data.get("storm",false):world.lightning()
   if float(data.blocked)>0.0:
    world.block()
    juice.ring(target_gate,Juice.ICE,104,0.72)
    juice.ring(target_gate,Color("d7f7ff"),85,0.58,0.71)
    juice.impact(target_gate,Juice.ICE,43,140,107)
    var wake:=_world_point(Vector3(108,-0.32,4.8))
    for i in range(5):
     juice.ring(wake,Color("8ce8f6"),34.0+float(i)*22.0,0.89,0.18,0.13+float(i)*0.037)
    game.sound.cue("gate_lift",0.015,120,1.32,-7)
   if float(data.loss)>0.0:
    var whole:=ceili(float(data.loss)-0.00001)
    shown_lamp=maxf(0.0,shown_lamp-float(data.loss))
    juice.vignette=1.0
    juice.lamp_loss=whole
    world.wound()
    game.sound.cue("future_alarm",0.012,170,0.62,-6)
  "beat":_beat(data)
  "grand":_grand_burst(data.at)
  "boat":
   world.send_boat()
   game.sound.cue("splash",0.025,150,0.92,-4)
  "release":
   shown_progress=-1.0
   if shown_lamp>=0:game.sound.cue("crisis_clapper",0.02,170,0.95,-5)
   shown_lamp=-1.0
   display_intents=false

func _beat(data:Dictionary) -> void:
 var source:String=data.kind
 var point:Vector2={"relic":Vector2(589,69),"stele":Vector2(151,319),"pattern":Vector2(64,317),"morale":Vector2(39,186),"enchant":Vector2(480,236),"boat":Vector2(367,30),"base":Vector2(367,30),"total":Vector2(367,30)}.get(source,Vector2(480,180))
 juice.pulse(source,point)
 if source=="stele" and data.get("slot",-1)>=0:juice.pulse("stele_%d"%data.slot,point)
 if source=="relic":recent_relic=data.get("source",data.text)
 if shown_progress>=0 and (source=="total" or shown_lamp>=0):
  progress_goal=maxf(0.0,progress_goal+float(data.get("gain",0)))
 juice.impact(point,Juice.GOLD,9,54,-34)
 juice.popups.append({"text":data.text,"index":data.index,"age":0.0,"life":0.78 if data.get("final",false) else 0.55,"final":data.get("final",false)})
 game.sound.cue("chisel" if source=="stele" else "future_chime",0,44,Juice.PITCH[mini(data.index,5)],-5)
 if source=="pattern":world.bloom(0.72)
 if source=="phase":
  world.phase_shift(data.text.begins_with("破晓"))
  juice.ring(Vector2(480,263),Juice.GOLD,115,0.60,0.58)
 elif source=="detonation":
  juice.impact(Vector2(500,265),Juice.GOLD,45,158,-47)
  world.phase_shift(false)

func _grand_burst(at:Vector2) -> void:
 if juice.silent:return
 juice.impact(at,Juice.GOLD,80,365,70)
 juice.ring(at,Juice.GOLD,139,0.69,0.82)
 game.renderer.add_shake(0.67)
 world.bloom(1.4)
 game.sound.cue("gate_slam",0,260,0.63,-1)
 game.sound.cue("crisis_clapper",0,210,0.76,-4)


func _use_seal(index:int) -> void:
 if rules.stamp(index,target):_ambient_beats()

func _burn_card(index:int) -> void:
 if rules.burn(index):
  _select_hand(-1)
  _ambient_beats()

func _ambient_beats() -> void:
 if rules.s.effects_log.is_empty():return
 var beats:=P.round_beats(rules.s.effects_log)
 rules.s.effects_log=[]
 if juice.silent:return
 juice.begin()
 juice.beats(0.05,beats)
 juice.queue(0.22+beats.size()*Juice.STEP,"release")

func _drop_at_pointer() -> void:
 dragging=false
 if mouse_at.distance_to(press_at)<10:return
 release_at=juice.held_at
 var cell:=_cell_at(mouse_at)
 if cell>=0 and _lamp_selected():
  lamp_cell=cell
  _lamp_action()
 else:
  var foe:=_threat_at(mouse_at)
  if foe>=0:_choose_target(foe)
  elif BANK.has_point(mouse_at):_play_selected()
  else:_select_hand(-1)
 release_at=Vector2.INF
