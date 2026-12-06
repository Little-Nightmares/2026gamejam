extends "res://scripts/ancient/minigames/closeup_stage.gd"

const Tutorial=preload("res://scripts/ancient/night_watch/nw_tutorial.gd")
const TUTORIAL_REPLAY:=Rect2(675,354,121,30)
const TUTORIAL_SKIP:=Rect2(780,12,170,24)
const TUTORIAL_YES:=Rect2(241,207,478,44)
const TUTORIAL_NO:=Rect2(241,261,478,39)
var tutorial:Tutorial
var tutorial_return:EngineRules
var tutorial_overlay:=""
var tutorial_wait:=0.0
var tutorial_clock:=0.0
var tutorial_offer:=false
const MenuView=preload("res://scripts/ancient/night_watch/nw_menu_view.gd")
const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const Motion=preload("res://scripts/ancient/night_watch/nw_motion.gd")
const Juice=preload("res://scripts/ancient/night_watch/nw_juice.gd")
const RouteView=preload("res://scripts/ancient/night_watch/nw_route_view.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const P=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const EngineRules=preload("res://scripts/ancient/night_watch/nw_engine.gd")
const World=preload("res://scripts/ancient/night_watch/nw_world.gd")
const Store=preload("res://scripts/ancient/night_watch/nw_rewards.gd")
enum TurnPhase { PLAYER_INPUT, CARD_ANIM, ENEMY_ANIM, TRANSITION_POPUP }

const INTRO_DURATION:=1.4
const SUMMARY_BUTTONS:=[Rect2(217,355,166,32),Rect2(397,355,166,32),Rect2(577,355,166,32)]
const EXTENT:=Vector2(960,480)
const STATUS_WIDTH:=1.0
const BANK:=Rect2(174,54,565,264)
const MENU:=Rect2(866,17,78,27)
const END_TURN:=Rect2(799,426,148,50)
const SEAL_GATE:=Rect2(799,325,148,27)
const CHAMBER_HIT:=Rect2(248,80,380,18)
const WAGER:=Rect2(19,336,122,21)
const REDRAW:=Rect2(19,452,122,21)
const BOOK:=Rect2(19,404,122,21)
const CARVE:=Rect2(251,289,127,23)
const FLIP:=Rect2(389,289,118,23)
const BACK:=Rect2(536,289,170,23)
const BURN:=Rect2(19,430,122,21)
const MOB:=Rect2(10,154,36,36)
const MORALE_HIT:=Rect2(10,151,132,43)
const PLAY_CARD:=Rect2(661,321,118,25)
const DARK:=Color("121a23")
const INDIGO:=Color("1c2834")
const WOOD:=Color("5a4230")
const OLD_PAPER:=Color("cfc09e")
const CINNABAR:=Color("b94838")
const UI_DIR:="night_watch_ui"
const ACCENT:=Color("f5cc74")
const INK:=Color("3b2b20")
const ART_DIR:="night_watch"
const CITY_AID_CONTINUE:=Rect2(355,341,250,26)
const FIRST_SINK_SECONDS:=0.85
var first_sink_left:=0.0
const GUIDE_COPY:=[
 "保住城灯、护送民船过门即可取胜 · 单击或拖牌到海格出牌",
 "盯紧左侧来袭预警 · 漏伤 ≥4 会烧毁街坊印章",
 "过门已达标！可按 G 落闸稳赢，或全歼敌舰赢大捷赏金",
]
var guide_enabled:=false
var guide_seen:=false
var guide_step:=-1
const TIDE_HIT:=Rect2(578,17,127,40)
const RELIC_HIT:=Rect2(578,61,128,18)
const GREEN:=Color("b9edac")
const RED:=Color("fbb297")
const BLUE:=Color("a5dadf")
const PAPER:=Color("e9dfc7")
const STATUS_STELE:=Vector2(86,304)
var menus:=MenuView.new()
var aim_signature:int=-1
var legal_aim:Dictionary={}
var crisis_caption:=""
var crisis_queue:Array[Dictionary]=[]
var crisis_left:=0.0
var battle_age:=0.0
var pact_focus:=false
var pact_choice:=0
var graft_donor:=-1
var graft_receiver:=-1
var graft_page:=0
var graft_choice:=0
var beat_phase:=0.0
var beat_pulse:=0.0
var trailing_lamp:=20.0
var trailing_hold:=0.0
var last_seen_lamp:=20.0
var turn_phase:=TurnPhase.PLAYER_INPUT
var intro_left:=0.0
var redraw_index:=-1
var wall_mother:=-1
var opening_seed:=0
var opening_carry:Dictionary={}
var run_seconds:=0.0
var end_confirm:=0.0
var summary_choice:=0
var frame_state:Dictionary={}
var closure_caption:=""
var closure_started:=0.0
var gate_notice_seen:=false
var gate_notice_left:=0.0
var combo_banner:=""
var combo_left:=0.0
var combo_second_left:=0.0
var turn_banner_text:=""
var turn_banner_left:=0.0
var last_card_click_ms:=0
var last_card_click_idx:=-1
var hand_lift:Array[float]=[]
var hand_velocity:Array[float]=[]
var preview_data:Dictionary={}
var preview_index:=-1
var incoming:Dictionary={}
var baseline_incoming:Dictionary={}
var defense_signature:=-1
var rules:EngineRules
var world:World
var card_choice:Dictionary={}
var choice_picks:Array=[]
var pending_choices:Dictionary={}
var overlay:=""
var choose_page:=0
var mouse_at:=Vector2(-1,-1)
var hover:=-1
var hovered_for:=0.0
var intent_hover:=-1
var sea_cursor:=Sea.NONE
var sea_origin:=Sea.NONE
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
 view.summary_choice=1 if story else 0
 var carry:=Store.carry(chapter.watch_checkpoint if chapter.startup_mode=="watch" and chapter.watch_checkpoint!=null else chapter.state)
 carry.route=not story
 view.opening_carry=carry
 view.opening_seed=seed_value
 view.rules=EngineRules.new(difficulty,story,seed_value,carry)
 view.guide_enabled=not view.juice.silent and not chapter.nw_guide_done()
 view.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 view.mouse_filter=Control.MOUSE_FILTER_IGNORE
 chapter.hud.add_child(view)
 view.world=World.new(chapter,view)
 view.font=chapter.hud.get_theme_default_font()
 if not view.juice.silent:
  view.intro_left=INTRO_DURATION
  if not story:
   view.overlay="difficulty"
   view.pad_choice=difficulty
   view.tutorial_offer=not chapter.nw_guide_done()
  view.world.opening_cloud_flash()
  chapter.sound.cue("crisis_clapper",0.0,160,0.87,0.0)
 if view.rules.unlocked_legacy.is_empty() and (story or view.juice.silent):view.rules.start()
 view._process(0.0)
 return view

func _process(_delta:float) -> void:
 if rules!=null:
  menus.tick(self,_delta)
  if tutorial==null:_tick_micro_guide()
  if tutorial!=null and tutorial_wait>0.0 and not _presentation_locked():
   tutorial_wait=maxf(0.0,tutorial_wait-_delta)
   if tutorial_wait==0.0:
    if tutorial.finished:_leave_tutorial(false)
    else:
     tutorial.advance()
     _tutorial_board()
  if not rules.s.get("gate_announced",false):gate_notice_seen=false;gate_notice_left=0.0
  elif not gate_notice_seen and not _presentation_locked():
   gate_notice_seen=true
   gate_notice_left=4.0
 gate_notice_left=maxf(0.0,gate_notice_left-_delta)
 first_sink_left=maxf(0.0,first_sink_left-_delta)
 combo_left=maxf(0.0,combo_left-_delta)
 combo_second_left=maxf(0.0,combo_second_left-_delta)
 var span:=get_viewport_rect().size
 var ratio:=minf(span.x/EXTENT.x,span.y/EXTENT.y)
 scale=Vector2.ONE*ratio
 size=EXTENT
 position=(span-EXTENT*ratio)*0.5
 queue_redraw()

func close_watch() -> void:
 if guide_seen:_finish_micro_guide()
 game.sound.end_watch_rhythm()
 world.close()
 hide()
 queue_free()

func tick(delta:float) -> void:
 battle_age+=delta
 crisis_left=maxf(0.0,crisis_left-delta)
 if crisis_left<=0.0 and not crisis_queue.is_empty() and overlay.is_empty():
  var dispatch:Dictionary=crisis_queue.pop_front()
  crisis_caption=dispatch.text
  crisis_left=2.65 if dispatch.seal>=0 else 1.60
 world.pointer_offset=(mouse_at/EXTENT-Vector2(0.5,0.5)).clamp(Vector2(-0.5,-0.5),Vector2(0.5,0.5)) if overlay.is_empty() else Vector2.ZERO
 var in_battle:bool=rules.mode=="play" or _presentation_locked()
 var ducked:bool=not overlay.is_empty() or intro_left>0.0
 var beat:Vector2=game.sound.tick_watch_rhythm(delta,in_battle,int(rules.s.watch),ducked)
 beat_phase=beat.x
 beat_pulse=beat.y
 world.beat_pulse=beat_pulse
 var hp:=_hud_lamp(_hand_state())
 if hp<last_seen_lamp:trailing_hold=0.38
 last_seen_lamp=hp
 trailing_hold=maxf(0.0,trailing_hold-delta)
 if hp>=trailing_lamp:trailing_lamp=hp
 elif trailing_hold<=0:trailing_lamp=lerpf(trailing_lamp,hp,1.0-exp(-delta*5.5))
 intro_left=maxf(0.0,intro_left-delta)
 if rules.mode!="ending" and intro_left<=0.0:run_seconds+=delta
 if end_confirm>0.0:
  end_confirm=maxf(0.0,end_confirm-delta)
  if end_confirm<=0.0 and message.begins_with("尚有余力"):message=""
 if start_held>=0:
  start_held+=delta
  if start_held>=0.60 and start_held-delta<0.60 and rules.mode!="ending":
   _toggle_menu()
 hovered_for+=delta
 _update_view_data()
 for i in range(hand_lift.size()):
  var hot:=(i==hover and hovered_for>=0.12) or i==selected
  var remaining:=minf(delta,0.10)
  while remaining>0.0:
   var dt:=minf(remaining,0.008)
   hand_velocity[i]+=((1.0 if hot else 0.0)-hand_lift[i])*310.0*dt-hand_velocity[i]*25.0*dt
   hand_lift[i]+=hand_velocity[i]*dt
   remaining-=dt
 if hover>=0 and hovered_for>=0.13 and hover!=observed_hand_slot and not dragging and not juice.busy():
  observed_hand_slot=hover
  game.sound.cue("paper_fold",0.02,125,0.95,-12)
 turn_banner_left=maxf(0.0,turn_banner_left-delta)
 if not juice.busy() and rules.mode=="play":
  var stamp:=Vector2i(rules.route.floor if rules.route else int(rules.s.watch),int(rules.s.round))
  if stamp!=observed_opening:
   var watch_changed:bool=observed_opening.x!=stamp.x
   observed_opening=stamp
   if not juice.silent and tutorial==null:
    var w_idx:int=clampi(int(rules.s.watch),0,D.NUMERALS.size()-1)
    var tw:int=rules.table_watch()
    if watch_changed or int(rules.s.round)==1:
     turn_banner_text="%s更 · %s · 第 %d 回合"%[D.NUMERALS[w_idx],D.WATCHES[tw],int(rules.s.round)]
    else:
     turn_banner_text="第 %d 回合 · 我方出牌阶段"%int(rules.s.round)
    turn_banner_left=1.25
   if not rules.opening.is_empty() and not juice.silent:
    juice.begin()
    juice.beats(0.04,P.round_beats(rules.opening))
 if rules.mode=="ending" and not _presentation_locked():summary_time+=delta
 _sync_turn_phase()
 var visual_state:Dictionary=rules.s
 var showing_battle:=rules.mode=="play" or _presentation_locked()
 if shown_lamp>=0 or not showing_battle:
  visual_state=rules.s.duplicate()
  if shown_lamp>=0:visual_state.lamp=shown_lamp
  if not showing_battle:visual_state.weather=""
 var motion_dt:=0.0 if juice.hit_stop>0.0 else delta*(juice.speed if _presentation_locked() else 1.0)
 world.tick(motion_dt,visual_state,"" if _presentation_locked() else rules.outcome.get("result",""))
 if not juice.silent:
  world.sea.tick(motion_dt,frame_intents if display_intents else rules.s.intent,showing_battle,float(rules.s.gate),visual_state)
  world.sea.sink_motion(self)
 juice.tick(self,delta)
 if shown_progress>=0 and juice.hit_stop<=0:
  shown_progress=lerpf(shown_progress,progress_goal,1.0-exp(-delta*27.0*juice.speed))
 _sync_turn_phase()
 resolving=maxf(0.01,juice.span-juice.time) if _presentation_locked() else 0.0
 if not _presentation_locked():
  display_intents=false
  shown_lamp=-1.0
  shown_progress=-1.0
 if rules.mode=="ending" and not _presentation_locked() and not ending_cued:
  ending_cued=true
  rules.outcome["seconds"]=floori(run_seconds)
  game.sound.cue("gate_lift" if rules.outcome.result=="retreat" else ("future_chime" if rules.outcome.result=="won" else "stove_blow"),0.04)
  if rules.outcome.result=="won":
   _grand_burst(_world_point(World.GATE))

func _presentation_locked() -> bool:
 if juice.silent:return false
 if juice.busy():return true
 if turn_phase not in [TurnPhase.CARD_ANIM,TurnPhase.ENEMY_ANIM]:return false
 return not juice.fireballs.is_empty() or not juice.water_columns.is_empty() or world.sea.in_motion() or world.crossing>0.0

func _sync_turn_phase() -> void:
 if _presentation_locked():return
 turn_phase=TurnPhase.PLAYER_INPUT if rules.mode=="play" else TurnPhase.TRANSITION_POPUP
 frame_state.clear()
 closure_caption=""

func _closure_banner(banner:Rect2) -> void:
 var elapsed:=juice.time-closure_started
 var alpha:=smoothstep(0.0,0.15,elapsed)*(1.0-smoothstep(0.97,Motion.CLOSURE_DURATION,elapsed))
 var ink:=asset(UI_DIR,"ui_ink_wash_left")
 var revealed:=banner.grow(-2.0)
 revealed.size.x*=smoothstep(0.0,0.21,elapsed)
 if revealed.size.x<1.0:return
 draw_texture_rect_region(ink,revealed,Rect2(Vector2.ZERO,ink.get_size()*Vector2(revealed.size.x/(banner.size.x-4.0),1)),Color(DARK,alpha*0.94))
 draw_line(Vector2(revealed.position.x,145),Vector2(revealed.end.x,145),Color(ACCENT,alpha*0.55),1)
 draw_line(Vector2(revealed.position.x,169),Vector2(revealed.end.x,169),Color(ACCENT,alpha*0.55),1)
 center(closure_caption,Vector2(480,163),22,Color(ACCENT,alpha))

func _free_target_card() -> bool:
 if selected<0 or selected>=rules.s.hand.size():return false
 return not _lamp_selected() and not _area_selected() and not rules.requires_target(rules.s.hand[selected])

func _hand_state() -> Dictionary:
 return frame_state if turn_phase==TurnPhase.ENEMY_ANIM and not frame_state.is_empty() else rules.s

func _skip_intro() -> bool:
 if intro_left<=0.0:return false
 intro_left=0.0
 return true

func _row(i:int) -> Rect2:
 var cards:Array=frame_intents if display_intents else rules.s.intent
 return world.sea.ship_box(self,cards[i]) if i>=0 and i<cards.size() else Rect2()

func _stamp_box(i:int) -> Rect2:
 return Rect2(10+i*33,242,30,24)

func _hand_rect(i:int) -> Rect2:
 var n:int=_hand_state().hand.size()
 var card_width:=floorf(minf(112.0,612.0/maxi(1,n)-6))
 var spread:=(card_width+6)*n
 var left:=480.0-spread*0.5
 var arc:=pow(absf(i-(n-1)*0.5)/maxf(1.0,(n-1)*0.5),1.7)*8
 return Rect2(floorf(left+i*(card_width+6)),349+roundf(arc),card_width,113)

func _drawn_hand_rect(i:int) -> Rect2:
 var r:=_hand_rect(i)
 var lift:float=hand_lift[i] if i<hand_lift.size() else 0.0
 r=r.grow(roundf(4.0*lift))
 r.position.y-=roundf(13*lift)
 if rules.mode=="play" and overlay.is_empty() and not dragging:r.position.y+=sin(battle_age*1.85+i*0.84)*(1.8-1.1*lift)
 if dragging and i==selected:
  if Sea.inside(sea_cursor):r.position.y-=9
  else:r.position=juice.held_at-r.size*0.5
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
 return Sea.at(rules.s.intent,world.sea.hit(self,point))

func _aim_sea(cell:Vector2i) -> void:
 if cell!=sea_cursor and Sea.inside(cell) and not _presentation_locked():
  var spot:=world.sea.center(self,cell)
  juice.ring(spot,Juice.GOLD,22,0.42,0.48)
  world.water_ring(world.sea.anchor(cell),0.16)
  var slot:=Sea.at(rules.s.intent,cell)
  if slot>=0:world.sea.knock(int(rules.s.intent[slot].serial),Vector3(0.08,0,0.04))
  game.sound.cue("ui_hover",0.01,90,0.88,-5)
 sea_cursor=cell
 target=Sea.at(rules.s.intent,cell)

func _step_sea(dx:int,dy:int) -> void:
 var current:=sea_cursor if Sea.inside(sea_cursor) else Vector2i(1,1)
 _aim_sea(Vector2i(clampi(current.x+dx,0,Sea.GATE_COL),clampi(current.y+dy,0,Sea.ROWS-1)))

func _area_selected() -> bool:
 return selected>=0 and selected<rules.s.hand.size() and (Sea.CARD_RANGES.get(rules.s.hand[selected].id,"") in ["cross","lane"] or (rules.s.hand[selected].effects.has("grid") and rules.s.hand[selected].effects.grid!="global"))

func _choose_box(i:int) -> Rect2:
 return Rect2(255,172+i*39,450,35)

func _lacquer(rect:Rect2,lit:=false,tint:=Color.WHITE) -> void:
 var mesh:=asset(UI_DIR,"ui_npc_seal")
 var draw_tint:=tint if lit else Color(tint.r*0.76,tint.g*0.79,tint.b*0.86,tint.a*0.84)
 draw_texture_rect_region(mesh,rect,Rect2(0,37,84,24),draw_tint)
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
 hand_velocity.resize(s.hand.size())
 var new_signature:=hash([s.watch,s.round,s.gate,s.lamp,s.tide,s.leak_guard,s.lights,s.gate_penalty,s.intent,s.relics,s.get("weather",""),s.get("prayer",false),s.hand,s.get("weak_guard",0),s.devices,s.fire,s.fog])
 if rules.mode=="play" and new_signature!=defense_signature:
  baseline_incoming=P.incoming(rules)
  defense_signature=new_signature
 incoming=baseline_incoming.duplicate()
 preview_data={}
 preview_index=-1
 if rules.mode!="play" or not overlay.is_empty() or resolving>0:return
 var index:=selected if selected>=0 else hover
 if index<0 or index>=s.hand.size() or (selected<0 and hovered_for<0.20):return
 var card:Dictionary=s.hand[index]
 preview_index=index
 var retarget:=Sea.inside(sea_origin)
 preview_data=rules.simulate_play(index,target,lamp_cell if rules.requires_lamp(card) else -1,lamp_source,sea_origin if retarget else sea_cursor,sea_cursor if retarget else Sea.NONE)
 if preview_data.get("ok",false):
  var preview_rules=EngineRules.new(rules.difficulty,rules.story,int(rules.s.seed))
  preview_rules.route=rules.route
  preview_rules.node=rules.node
  preview_rules.s=preview_data.state.duplicate(true)
  incoming=P.incoming(preview_rules)
 else:incoming=P.incoming(rules)

func _draw() -> void:
 if not is_instance_valid(game) or rules==null or font==null:return
 if intro_left>0.0:
  _intro()
  return
 if tutorial_offer and tutorial==null:_draw_tutorial_offer();return
 if rules.mode=="ending" and _summary_ready() and tutorial==null:
  _ending()
  return
 if rules.mode=="ending" and not _presentation_locked() and tutorial==null:
  var end_result:String=rules.outcome.get("result","")
  if end_result=="lost":
   _draw_defeat_cg(smoothstep(0.0,0.85,summary_time),0.0)
   return
  if end_result=="won":
   _draw_victory_cg(smoothstep(0.0,0.85,summary_time),0.0)
   return
 if overlay=="city_support":
  _draw_city_support()
  return
 if rules.mode=="map" and overlay.is_empty() and not _presentation_locked():
  RouteView.map_draw(self,rules.route,_route_focus(),mouse_at)
  return
 if rules.mode in ["setup","starter"] and overlay.is_empty():
  _modal()
  return
 var s:Dictionary=_hand_state()
 if rules.outcome.get("result","")=="lost":
  draw_rect(Rect2(Vector2.ZERO,EXTENT),Color(0.02,0.04,0.06,smoothstep(0.0,2.15,summary_time)*0.26))
 _top(s)
 draw_set_transform(Vector2.ZERO,0,Vector2(STATUS_WIDTH,1))
 _status(s)
 draw_set_transform(Vector2.ZERO)
 if rules.mode=="play" or _presentation_locked():
  _intents(rules.s)
  _chamber(s)
  world.sea.draw_lantern_racks(self,s,_lamp_selected(),lamp_cell,lamp_source)
 _hand(s)
 if rules.mode=="play" and not _presentation_locked() and overlay.is_empty():
  if not dragging:_tooltips(s)
  _aim()
  _draw_micro_guide()
  if _free_target_card():_lacquer(PLAY_CARD,true,ACCENT);center("确认出牌",PLAY_CARD.get_center()+Vector2(0,5),14,ACCENT)
 juice.draw(self)
 _draw_flying_card()
 if tutorial!=null:_draw_tutorial_hints()
 if crisis_left>0.0 and overlay.is_empty() and rules.mode in ["play","ending","reward","ransom"]:
  var banner:=Rect2(532,101,411,29)
  _lacquer(banner,false,Color("dba086"))
  _fit("城内急报 · "+crisis_caption,banner.position+Vector2(12,19),388,12,Color("ffceae"))
 if first_sink_left>0.0 and overlay.is_empty():_draw_first_sink()
 if combo_left>0.0:
  _lacquer(Rect2(328,106,304,28),true)
  center(combo_banner,Vector2(480,125),16,ACCENT)
  if combo_second_left>0.0 and combo_banner.begins_with("连沉 ×3"):
   _chip(Rect2(386,135,188,18),"连沉 ×2 · 更漏 +1",ACCENT,11)
 elif turn_banner_left>0.0 and rules.mode=="play" and overlay.is_empty() and not _presentation_locked():
  var alpha:=smoothstep(0.0,0.18,turn_banner_left)*smoothstep(0.0,0.16,1.25-turn_banner_left)
  var tb:=Rect2(318,104,324,24)
  _lacquer(tb,true,Color(ACCENT,alpha*0.85))
  center(turn_banner_text,Vector2(480,120),13,Color(ACCENT,alpha))
 elif gate_notice_left>0.0 and rules.mode=="play" and overlay.is_empty() and not _presentation_locked():
  var caption:="民船已达标！可落闸收官，或全歼敌舰赢大捷"
  if not rules.can_seal_gate():caption="民船已达标！再挡一波，或击溃旗舰后落闸"
  _lacquer(Rect2(264,104,432,22),true)
  center(caption,Vector2(480,119),13,ACCENT)
 if _presentation_locked():
  if not closure_caption.is_empty():
   var banner:=Rect2(288,124,384,64)
   _closure_banner(banner)
  _ribbon(Rect2(381,324,194,18),"演出 ×2" if juice.speed>1 else "单击 / Space · 2×",ACCENT,10)
 elif rules.mode=="ending":
  if rules.outcome.result=="lost":center("城灯一盏盏熄去",Vector2(463,216),24,ACCENT)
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
 _prop("top_water_ruler",Rect2(242,7,476,56),Color(0.86,0.89,0.94,0.92))
 var watch:=rules.table_watch()
 var title:String=(("剧情 "+D.NUMERALS[s.watch]+"更") if rules.story else (D.NUMERALS[s.watch]+"更"))+" · "+D.WATCHES[watch]
 _fit(title if tutorial==null else "水门演练",Vector2(270,35),139,16,PAPER)
 text("第 %d / %d 回合"%[s.round,rules.budget()+int(s.grace)],Vector2(272,46),9,OLD_PAPER)
 if rules.mode=="play" and overlay.is_empty() and not s.get("revealed_waves",[]).is_empty():
  _draw_dock_forecast(s)
 if tutorial==null and not s.wave_schedule.is_empty():
  _fit("第 %d / %d 波%s"%[s.wave_index,s.wave_schedule.size()," · 旗舰压境" if rules.node.get("kind","")=="boss" else ""],Vector2(334,46),92,9,ACCENT)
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
 var relic:=D.name_of(s.legacy) if not s.legacy.is_empty() else ""
 if not s.relics.is_empty():relic=D.name_of(s.relics[-1])+" +%d"%s.relics.size()
 if juice.badge_amount("relic")>0 and not recent_relic.is_empty():relic=recent_relic
 var breakers:Array=s.relics.filter(func(id):return D.BREAKERS.has(id))
 if not breakers.is_empty():relic="破局 · "+D.name_of(breakers[-1])
 if not relic.is_empty():
  _pulsed_icon(P.Icon.STELE,Rect2(581,62,16,16),"relic",ACCENT)
  _fit(relic,Vector2(600,74),106,10,OLD_PAPER)
 if tutorial==null:button(MENU,"菜单 · Esc")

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
 _prop("ink_wash_left",Rect2(0,48,152,232 if s.steles.is_empty() else 286),Color(0.80,0.84,0.92,0.94))
 var loss:=juice.vignette
 var lp:=Vector2(10+roundf(sin(juice.time*104)*loss*5),56)
 _prop("lantern_hp_badge",Rect2(lp,Vector2(36,36)),Color.WHITE.lerp(Juice.RED,loss))
 if loss>0.12:text("−%d"%juice.lamp_loss,Vector2(108,70),13,Color(Juice.RED,loss))
 text("城灯",Vector2(50,67),11,OLD_PAPER)
 text("%d / %d"%[maxi(1,roundi(_hud_lamp(s))) if _hud_lamp(s)>0 else 0,s.max_lamp],Vector2(50,87),19,PAPER)
 _delta_readout("lamp",Vector2(114,85),ACCENT)
 _oil_bar(Rect2(50,94,88,6),trailing_lamp/float(s.max_lamp),Color("e9dfc7"))
 var health:=_hud_lamp(s)
 draw_rect(Rect2(50,94,88*health/float(s.max_lamp),6),Color("e8aa48"))
 var leak:int=incoming.get("leak",0)
 if leak>0 and rules.mode=="play":
  var a:=50+88*maxf(0,health-leak)/float(s.max_lamp)
  var b:=50+88*health/float(s.max_lamp)
  draw_rect(Rect2(a,94,b-a,6),Color(0.72,0.17,0.12,0.5+beat_pulse*0.3))
  for x in range(ceili(a),floori(b),4):draw_line(Vector2(x,99),Vector2(minf(x+4,b),94),Color(PAPER,0.6),1)

 var shield_tint:=Color.WHITE if s.gate>0 else Color(PAPER,0.49)
 _prop("shield_gate_badge",Rect2(11,108,34,34),shield_tint)
 text("闸防护盾",Vector2(50,118),11,Color(OLD_PAPER,shield_tint.a))
 text("%d / %d"%[roundi(s.gate),rules.gate_cap(s)],Vector2(50,136),17,Color(BLUE,shield_tint.a))
 _delta_readout("gate",Vector2(114,134),BLUE)
 _oil_bar(Rect2(50,142,88,5),s.gate/float(rules.gate_cap(s)),Color(BLUE,0.8))
 var active:bool=s.morale>=rules.mobilize_cost() and not s.mobilized
 var pulse:=juice.badge_amount("morale")
 var jade:=MOB.grow(roundf(pulse*3))
 _prop("morale_jade_seal",jade,ACCENT if active and MOB.has_point(_status_pointer(mouse_at)) else (Color.WHITE if active else Color(OLD_PAPER,0.76)))
 text("街坊民心",Vector2(50,165),11,OLD_PAPER)
 text("×%.1f"%rules.morale_mult(s),Vector2(50,185),19,ACCENT)
 if active:text("动员·M",Vector2(102,184),9,OLD_PAPER)
 _delta_readout("morale",Vector2(114,174),ACCENT)
 var stance:="蓄势" if s.get("prepared",false) else ("弱防%d"%s.get("weak_guard",0) if s.get("weak_guard",0)>0 else "")
 if stance!="":_chip(Rect2(100,54,40,14),stance,ACCENT if s.get("prepared",false) else RED,9)
 _warning()
 if s.lamp<=5 or incoming.get("leak",0)>=s.lamp:
  juice.vignette=maxf(juice.vignette,beat_pulse*0.15)
 for i in range(4):
  var r:=_stamp_box(i)
  var ruined:bool=i in s.get("ruined_seals",[])
  var spent:bool=i not in s.seals or ruined
  _seal(r,Color("382c2a") if ruined else (Color(OLD_PAPER,0.49) if spent else Color.WHITE))
  center(D.STAMPS[i],r.get_center()+Vector2(0,3),10,Color(PAPER,0.60) if spent else PAPER)
  if ruined:
   draw_polyline(PackedVector2Array([r.position+Vector2(5,2),r.position+Vector2(12,8),r.position+Vector2(10,13),r.position+Vector2(19,21)]),Color("0f1013"),2)
   draw_line(r.position+Vector2(7,5),r.end-Vector2(7,5),Color("e66d55"),2)
   draw_line(Vector2(r.end.x-7,r.position.y+5),Vector2(r.position.x+7,r.end.y-5),Color("e66d55"),2)
 _draw_pattern(s)

func _warning() -> void:
 var leak:int=incoming.get("leak",0)
 var forecast:=rules.mode=="play"
 var unsafe:=leak>0 and forecast
 var tint:=RED if unsafe else GREEN
 var r:=Rect2(10,198,132,36)
 _lacquer(r,false,Color("d58d74") if unsafe else Color("a7b895"))
 _icon(P.Icon.PIERCE if unsafe else P.Icon.SHIELD,Rect2(15,209,14,14),tint)
 var header:="危！回合末将失守" if leak>=rules.s.lamp else ("漏伤 −%d 城灯"%leak if unsafe else "本回合可全挡")
 if not forecast:header="留灯待下一更"
 _fit(header,Vector2(33,213),104,10,tint)
 if forecast:
  var detail:String="全数可挡 · 护盾 %d"%roundi(rules.s.gate) if not unsafe else "撞%d 火%d 盾%d→−%d"%[incoming.get("force",0),incoming.get("snuff",0),roundi(rules.s.gate),leak]
  _fit(detail,Vector2(33,227),104,8,PAPER)

func _lamp_box(cell:int) -> Rect2:
 return world.sea.lantern_box(self,cell)

func _draw_pattern(s:Dictionary) -> void:
 if s.steles.is_empty():return
 draw_line(Vector2(10,274),Vector2(142,274),Color(OLD_PAPER,0.43))
 text("城墙刻痕 %d/%d"%[s.steles.size(),rules.stele_capacity()],Vector2(12,290),10,PAPER)
 for i in range(rules.stele_capacity()):
  _pulsed_icon(P.Icon.STELE,Rect2(Vector2(12+i*22,299),Vector2(17,21)),"stele_%d"%i if i<s.steles.size() else "",Color.WHITE if i<s.steles.size() else Color("687778"))

func tactical_tint() -> Color:
 if selected<0 or selected>=rules.s.hand.size():return BLUE
 var card:Dictionary=rules.s.hand[selected]
 if card.effects.get("grid","") in ["deploy","empty","adjacent"]:return ACCENT
 if card.id in Grid.RETARGET or card.effects.get("grid","") in ["push","shift","device_move","current","vortex"] or Sea.CARD_RANGES.get(card.id,"")=="lane":return Color("7ed7bf")
 return Color("e67d64")

func tactical_cells(cursor:Vector2i) -> Dictionary:
 if _presentation_locked() or not overlay.is_empty():return {}
 if selected<0 or selected>=rules.s.hand.size():return {cursor:BLUE} if Sea.inside(cursor) else {}
 var card:Dictionary=rules.s.hand[selected]
 if rules.unavailable_reason(card)!="" or rules.requires_lamp(card):return {}
 var area:String=card.effects.get("grid",Sea.CARD_RANGES.get(card.id,""))
 if area in ["all","global"] or (area.is_empty() and not rules.requires_target(card)):return {}
 var signature:=hash([rules.s,selected,sea_origin])
 if signature==aim_signature:return legal_aim
 aim_signature=signature
 legal_aim={}
 var cells:=Sea.cells(Vector2i.ZERO,"all")
 for tile in cells:
  var valid:=false
  if card.id in Grid.RETARGET:
   if Sea.inside(sea_origin):valid=tile!=sea_origin and Grid.placement_error(rules.s,card,sea_origin,tile).is_empty()
   else:
    for other in cells:
     if tile!=other and Grid.placement_error(rules.s,card,tile,other).is_empty():valid=true;break
  else:
   var test:Dictionary=rules.simulate_play(selected,Sea.at(rules.s.intent,tile),-1,-1,tile)
   valid=test.get("ok",false) or test.has("choice")
  if valid:legal_aim[tile]=tactical_tint()
 return legal_aim

func _intents(state:Dictionary) -> void:
 var board:Array=frame_intents if display_intents else state.intent
 var highlight:=Sea.NONE
 if not _presentation_locked() and overlay.is_empty():highlight=sea_cursor
 var water_state:=state
 if turn_phase==TurnPhase.ENEMY_ANIM and not frame_state.is_empty():
  water_state=state.duplicate()
  water_state["lightning_cell"]=frame_state.get("lightning_cell",Sea.NONE)
 world.sea.draw_board(self,water_state,board,highlight,preview_data if selected>=0 and Sea.inside(highlight) else {})
 if overlay.is_empty() and not _presentation_locked():world.sea.draw_wave_preview(self,state,mouse_at)
 if not _presentation_locked() and Sea.inside(sea_origin) and selected>=0 and selected<rules.s.hand.size():
  var card:Dictionary=rules.s.hand[selected]
  world.sea.draw_target_steps(self,sea_origin,card,state)

var kill_round:=""
var kill_chain:=0

func _layered_explosion(tile:Vector2i,scale:=1.0,delay:=0.0) -> void:
 for entry in [[0.0,"blast_flash"],[0.03,"blast_fire"],[0.05,"blast_ring"],[0.06,"blast_debris"],[0.14,"blast_smoke"]]:
  juice.queue(juice.time+delay+entry[0],entry[1],{"tile":tile,"scale":scale})
 juice.span=maxf(juice.span,juice.time+delay+0.60)

func _sea_effect(data:Dictionary) -> void:
 var tile:Vector2i=data.cell
 if not Sea.inside(tile):return
 var at:=world.sea.center(self,tile)
 world.water_ring(world.sea.anchor(tile),0.9 if data.kind in ["blast","lightning_cell","collision"] else 0.35)
 match data.kind:
  "cross","blast","ignite":
   var cells:Array=data.area
   if data.kind=="blast":
    world.climax(Vector2(-1,0.28),0.98)
    juice.flash_edge=1.0
    game.sound.cue("boat_crash",0.02,115,0.92)
   var burst_index:=0
   for point in cells:
    var site:=world.sea.center(self,point)
    juice.ring(site,Juice.ICE,45 if data.kind=="blast" else 26,0.63,0.62)
    juice.impact(site,Juice.FIRE if data.kind=="blast" else Juice.ICE,22 if tile==point else 10,112,-130)
    if data.kind=="blast":
     _layered_explosion(point,1.13 if tile==point else 0.70,burst_index*0.09)
     burst_index+=1
  "collision","reef":
   juice.ring(at,Juice.ICE,46,0.58,0.76)
   var direction:=tile-(data.get("from",tile) as Vector2i)
   var source:Vector2i=data.get("from",tile)
   var ray:=world.sea.anchor(tile)-world.sea.anchor(source)
   for target in [source,tile]:
    var slot:=Sea.at(frame_intents,target)
    if slot>=0:
     var serial:int=frame_intents[slot].get("serial",-1)
     world.sea.knock(serial,-ray if target==source else ray)
   juice.impact(at,Color("bd8859"),23,125,87)
   juice.impact(at,Juice.FIRE,17,125,-110)
   juice.impact(at,Juice.ICE,29,143,80)
   juice.hit_stop=Motion.HIT_PAUSE
   world.climax(Vector2(direction),0.58)
   game.sound.cue("boat_crash",0.01,115,0.94)
  "lightning_cell":
   world.lightning(world.sea.anchor(tile))
   juice.queue(juice.time+0.24,"electric_aftershock",{"at":at})
   var slot:=Sea.at(frame_intents,tile)
   if slot>=0:
    var serial:int=frame_intents[slot].serial
    var remaining:int=rules.s.intent.find_custom(func(foe):return foe.serial==serial)
    if remaining>=0:frame_intents[slot].force=rules.s.intent[remaining].force
   juice.flash_edge=0.48
   world.climax(Vector2(0,1),0.76)
  "escort":
   var rescued:=Sea.at(frame_intents,tile)
   if rescued>=0:frame_intents[rescued]={}
   juice.ring(at,Juice.GOLD,39,0.64,0.66)
   juice.impact(at,Juice.GOLD,17,79,-63)
   game.sound.cue("future_chime",0.0,150,1.16)
  "deploy","net":
   juice.ring(at,Juice.ICE,31,0.55,0.54)
  "grid_shot":
   var start:=world.sea.center(self,data.from)
   if data.get("visual","")=="straw":
    juice.flight(start+Vector2(0,-16),at-Vector2(0,12),0.24,Color("e8bd87"),-11,"arrow")
    juice.queue(juice.time+0.24,"straw_land",data)
   else:
    juice.pulse("raft_%s"%data.from,start)
    juice.ring(start,Juice.GOLD,31,0.50,0.50)
    juice.flight(start-Vector2(0,10),at,0.28,Juice.GOLD,12,"fish")
    juice.queue(juice.time+0.28,"raft_land",data)
  "advance","push":
   var serial:int=data.get("serial",-1)
   var index:=frame_intents.find_custom(func(foe):return foe.get("serial",-2)==serial) if serial>=0 else Sea.at(frame_intents,data.from)
   if index>=0:frame_intents[index].sea_cell=tile
   juice.ring(at,Juice.ICE,26,0.72,0.42)
   juice.impact(at,Juice.ICE,9,43,-26)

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
 _prop("hourglass_ap_badge",Rect2(16,359,112,44).grow(beat_pulse*0.6))
 text("更漏",Vector2(62,377),8,OLD_PAPER)
 center("%d/%d"%[s.ap,rules.ap_cap(s)],Vector2(96,392),21,ACCENT)
 button(BOOK,"牌库 · Tab")
 button(BURN,"燃灯 · F",false,not s.burn)
 if rules.mode=="play":
  button(REDRAW,"调度 · T",false,not s.get("redraw_used",false))
  if tutorial==null:button(WAGER,"挑灯加注 · B",false,not s.get("bet_used",false) and s.lamp>2)
  if not _presentation_locked() and rules.can_seal_gate():
   var pulse:=0.83+0.17*sin(beat_phase*TAU)
   _lacquer(SEAL_GATE,true,Color(1.0,0.92,pulse))
   center("落闸收官 · G / A",SEAL_GATE.get_center()+Vector2(0,4),14,ACCENT)
 var pile_txt:String="抽牌 %d   弃牌 %d"%[s.deck.size(),s.discard.size()]
 draw_rect(Rect2(144,457,width(pile_txt,9)+8,13),Color(0.05,0.08,0.12,0.55))
 text(pile_txt,Vector2(148,467),9,Color(PAPER,0.84))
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
 var ready:=not _presentation_locked() and rules.mode=="play"
 var over:=ready and END_TURN.has_point(mouse_at)
 _prop("gong_end_turn",END_TURN,Color(1.16,1.10,0.81) if over else (Color.WHITE if ready else Color(OLD_PAPER,0.66)))
 text("结束回合",Vector2(851,447),13,ACCENT if over else PAPER)
 text("End / Start",Vector2(852,461),9,OLD_PAPER)
 var unavailable:=""
 if active>=0 and active<s.hand.size():unavailable=rules.unavailable_reason(s.hand[active])
 var tip:=unavailable if not unavailable.is_empty() else (message if not message.is_empty() else "1–9 选牌    方向键瞄准 / 鼠标拖入海格    Space 出牌    End 过回合")
 if rules.mode=="play" and rules.table_watch()==0 and s.round<=2 and message.is_empty() and unavailable.is_empty():
  if guide_step<0:tip="先用石墙护墩，为撞来的浮木留一点护盾。" if s.round==1 else "流民小舟不伤城灯，可付出资源送人过门。"
 if message.is_empty() and show_controls and unavailable.is_empty():
  tip="十字键选牌 / 海格 / 灯位　A 确认　LB/RB 选船　X 器物　Start 过回合"
 if tutorial!=null and unavailable.is_empty() and message.is_empty():tip="按 1 选牌 · 方向键瞄准 · 空格出牌 · Esc 跳过"
 center(tip,Vector2(481,476),11,Color(DARK,0.80))
 center(tip,Vector2(480,475),11,Color(PAPER,0.62))

func _gadget_box(index:int) -> Rect2:
 return Rect2(806,372+index*17,137,17)

func _use_gadget(index:int) -> void:
 if index<0 or index>=rules.s.gadgets.size():return
 var item:int=rules.s.gadgets[index]
 var before:=rules.s.duplicate(true)
 if rules.gadget(index,target,selected if selected>=0 else hover):
  if item==8:selected=-1;hover=-1
  if item==7:target=mini(target,rules.s.intent.size()-1)
  pad_gadget=-1
  game.sound.cue("interact",0.03,80,1.14)
  _ambient_beats(before)
 else:message=D.GADGET_NOTES[item]


func _fit_art(folder:String,stem:String,r:Rect2,tint:=Color.WHITE) -> void:
 var texture:=asset(folder,stem)
 var is_sheet:=stem=="vfx_pixel_explosion"
 var dim:=Vector2(64,72) if is_sheet else texture.get_size()
 var scale_to:=minf(r.size.x/dim.x,r.size.y/dim.y)
 var drawn:=dim*scale_to
 var painted:=Rect2(r.get_center()-drawn*0.5,drawn)
 if is_sheet:draw_texture_rect_region(texture,painted,Rect2(64,0,64,72),tint)
 else:draw_texture_rect(texture,painted,false,tint)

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
 if rules.mode=="play" and not dragging and (card.upgraded or card.has("enchant")):
  var sweep:=fposmod(battle_age+index*0.32,5.2)
  if sweep<0.54:
   var across:=smoothstep(0.0,0.54,sweep)
   var ink:=Color("ed7650") if card.has("enchant") else ACCENT
   var x:=lerpf(rect.position.x+11,rect.end.x-15,across)
   draw_line(Vector2(x,rect.position.y+9),Vector2(x-7,rect.position.y+26),Color(ink,sin(across*PI)*0.65),2)

func _card(card:Dictionary,r:Rect2,i:int,hot:bool,transform:Transform2D,cost_override:=-1) -> void:
 var price:=rules.card_cost(rules.s,card) if cost_override<0 else cost_override
 var low_ap:bool=cost_override<0 and rules.mode=="play" and price>int(rules.s.ap)
 var blocked:bool=cost_override<0 and rules.mode=="play" and (low_ap or not rules.unavailable_reason(card).is_empty())
 _prop("card_scroll_frame",r,Color(0.56,0.57,0.60,0.82) if blocked else Color.WHITE)
 if r.size.y<70:return
 var tone:Color=Color(0.34,0.35,0.38) if blocked else [CINNABAR,WOOD,INDIGO,Color("e8aa48"),INK][card.school]
 var tab:=Rect2(r.position+Vector2(24,7),Vector2(r.size.x-33,14))
 draw_rect(tab,tone)
 draw_line(tab.position,tab.position+Vector2(tab.size.x,0),Color(0.58,0.58,0.60) if blocked else OLD_PAPER)
 var cost_color:Color=RED if low_ap else (Color(0.42,0.43,0.46) if blocked else INK)
 center(str(price),r.position+Vector2(r.size.x*(12.0/112),17),15,cost_color)
 text(D.SCHOOLS[card.school],r.position+Vector2(27,18),9,Color(0.76,0.77,0.79) if blocked else (PAPER if card.school!=3 else INK))

 var name:String=card.name+("+" if card.upgraded else "")+(" · 拓" if card.has("grafts") else "")
 var ink_color:Color=Color(0.32,0.33,0.36) if blocked else INK
 _fit(name,r.position+Vector2(13,36),r.size.x-25,14,ink_color)
 var portrait:=Rect2(r.position+Vector2(12,41),Vector2(r.size.x-24,maxf(10,r.size.y-83)))
 draw_rect(portrait,Color(0.30,0.31,0.34,0.65) if blocked else Color(OLD_PAPER,0.52))
 draw_line(portrait.position,portrait.position+Vector2(portrait.size.x,0),Color(WOOD,0.28))
 var picture:=P.card_art(card)
 _fit_art(picture[0],picture[1],portrait.grow(-1),Color(0.52,0.53,0.56,0.78) if blocked else Color.WHITE)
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
 if blocked:draw_rect(r.grow(-2),Color(0.11,0.12,0.14,0.32))
 var lines:=P.card_lines(card)
 var wrapped:Array[String]=[]
 var box_w:float=maxf(40.0,r.size.x-22.0)
 var fsize:int=11 if lines.size()<=2 else 10
 for raw_line in lines:
  var cur:String=""
  for ch in str(raw_line):
   if not cur.is_empty() and width(cur+ch,fsize)>box_w:
    wrapped.append(cur)
    cur=ch
   else:cur+=ch
  if not cur.is_empty():wrapped.append(cur)
 if wrapped.size()>3:
  fsize=9
  wrapped.clear()
  for raw_line in lines:
   var cur:String=""
   for ch in str(raw_line):
    if not cur.is_empty() and width(cur+ch,fsize)>box_w:
     wrapped.append(cur)
     cur=ch
    else:cur+=ch
   if not cur.is_empty():wrapped.append(cur)
  if wrapped.size()>3:
   wrapped=wrapped.slice(0,3)
   if wrapped[2].length()>1:wrapped[2]=wrapped[2].substr(0,wrapped[2].length()-1)+"…"
 var step_y:float=float(fsize+2)
 var start_y:float=r.end.y-(29.0 if wrapped.size()<=2 else 34.0)
 for idx in range(wrapped.size()):
  center(wrapped[idx],Vector2(r.get_center().x,start_y+float(idx)*step_y),fsize,ink_color)
 draw_set_transform_matrix(transform)
 if hot:
  for corner in [r.position+Vector2(4,6),Vector2(r.end.x-8,r.position.y+6),Vector2(r.position.x+5,r.end.y-12),r.end-Vector2(9,12)]:
   draw_rect(Rect2(corner,Vector2(4,2)),ACCENT)
   draw_rect(Rect2(corner+Vector2(1,2),Vector2(2,3)),Color(ACCENT,0.58))
 if card.has("grafts"):_chip(Rect2(r.position+Vector2(13,44),Vector2(17,14)),"拓",CINNABAR,9)
 if card.get("manual_retain",false):
  _chip(Rect2(r.end.x-28,r.position.y+5,18,15),"留",ACCENT)

func _chamber(s:Dictionary) -> void:
 var chamber:Array=s.get("chamber",[])
 if chamber.is_empty():return
 var labels:Dictionary=rules.Tactics.LABELS
 var totals:=PackedStringArray()
 for id in labels:
  if chamber.count(id)>0:totals.append("%s×%d"%[labels[id],chamber.count(id)])
 var seen:int=mini(chamber.size(),int(s.get("chamber_seen",0)))
 var next_text:String="下格：未窥（剩 %d）"%chamber.size()
 if seen>0:
  var known:=PackedStringArray()
  for i in range(seen):known.append(labels[chamber[i]])
  var left:int=chamber.size()-seen
  next_text="下格："+"→".join(known)+("（余%d未知）"%left if left>0 else "")
 _chip(CHAMBER_HIT,"潮信筒  "+" · ".join(totals)+"  ｜  "+next_text,ACCENT,10)

func _card_effect(card:Dictionary) -> String:
 var mark:String=rules.Depth.text(card)
 var engraving:String=rules.Tactics.INSCRIPTIONS.get(card.get("wall_trait",""),[""])[0]
 return P.plain(card,{})+(" · 拓印 "+mark if not mark.is_empty() else "")+(" · "+engraving if not engraving.is_empty() else "")

func _tooltips(s:Dictionary) -> void:
 if MORALE_HIT.has_point(_status_pointer(mouse_at)):
  var panel:=Rect2(149,151,330,94)
  _rail(panel,Color("977b57"),Color(0.09,0.14,0.15,0.99))
  text("街坊民心 %d · 过门倍率 ×%.1f"%[s.morale,rules.morale_mult(s)],Vector2(159,171),14,ACCENT)
  text("民心越高，所有过门牌与民船收益按此倍增。",Vector2(159,188),11,PAPER)
  text("动员（解放民心）每更一次，消耗 %d 点。"%rules.mobilize_cost(),Vector2(159,203),11,PAPER)
  text("三选一 · 本回合安渡再 ×1.4 / 护盾 +15 / 城灯 +5",Vector2(159,218),11,PAPER)
  text("直接驱离伤害按牌面和敌舰状态结算。",Vector2(159,233),11,PAPER)
  return
 if preview_index>=0 and preview_index<s.hand.size():
  var card:Dictionary=s.hand[preview_index]
  var words:=P.plain(card,preview_data)
  if card.has("grafts"):words+=" · 拓印 "+rules.Depth.text(card)
  if not preview_data.get("ok",false) and not preview_data.get("reason","").is_empty():
   words+=" · "+str(preview_data.reason)
  if rules.requires_lamp(card) and preview_data.get("ok",false):
   var shape:=Pattern.caption(preview_data.patterns)
   if not shape.is_empty():words+=" · 落灯后 "+shape
  var label_width:=minf(538,width(words,12)+20)
  var r:=Rect2(clampf(_hand_rect(preview_index).get_center().x-label_width*0.5,197,749-label_width),291,label_width,23)
  _ribbon(r,words,PAPER)
 if Sea.inside(sea_cursor) and (intent_hover>=0 or selected<0 or show_controls):
  var index:=Sea.at(s.intent,sea_cursor)
  var land:Dictionary=s.terrain.get(sea_cursor,{})
  var words:=""
  if index>=0:
   var vessel:Dictionary=s.intent[index]
   var disguised:bool=vessel.get("disguised",false)
   var info:Array=D.THREATS["T09" if disguised else vessel.id]
   var intent:=rules.threat_intent(vessel)
   words=info[0]+" · "+intent.label+"\n"+str(info[7])
   if disguised or vessel.id in ["T09","T20"]:words+="　点击 / G / A 救援。"
  elif s.devices.has(sea_cursor):
   var device:Dictionary=s.devices[sea_cursor]
   var lines:Array=D.GRID_LINES.get(device.id,["敌舰踏入真伤16 · 眩晕1"] if device.id=="powder_keg" else (["回合末射击同航道前排敌舰"] if device.id=="guard_post" else []))
   words="%s · 耐久 %d / %d　%s"%[Grid.DEVICES[device.id][0],device.hp,device.max_hp,"，".join(lines)]
  elif s.fire.has(sea_cursor):words="火海 · 剩 %d 回合，敌舰进入会灼烧。"%s.fire[sea_cursor]
  elif s.fog.has(sea_cursor):words="海雾 · 雾中单体炮伤减半。"
  elif land.get("kind")=="reef":words="暗礁 · 被推入时先拆 6 铁甲，再受 14 真伤并眩晕。"
  elif land.get("kind")=="current":words="暗流 · 回合末沿水纹箭头顺流推移 1 格。"
  elif sea_cursor in Sea.lit_cells(s):words="鱼灯航道 · 民船免费过门，伪装暗哨现形。敌舰在此受伤 ×1.5，双灯 ×2。"
  if not words.is_empty():
   _help(words.replace("\n","　"),Rect2(734,265,212,62))
   return
 for cell in Pattern.slots(rules.columns(s)):
  if _lamp_box(cell).grow(4).has_point(mouse_at):
   var lane_name:String=Sea.LANES[Pattern.lane(cell)]
   var slot_name:String=["前哨","城头","外墩"][Pattern.side(cell)]
   var rack_words:="%s航道 · %s鱼灯（%s）　点亮后照亮整条航道：民船免费过门，暗哨现形。炮伤单灯 ×1.5、双灯 ×2。同排双灯成「航道通明」，同列四灯抽二减费，四灯方阵聚光清雾。"%[lane_name,slot_name,"已点亮" if s.grid[cell] else "空架"]
   _help(rack_words,Rect2(676,265,270,66))
   return
 if Rect2(424,18,152,36).has_point(mouse_at):
  var gate_note:="过门进度 · 护送百姓与船只通过水门。攒满目标可落闸稳赢，或全歼敌舰赢大捷。"
  if rules.has_pact(s,"stand"):gate_note="残灯死守军令 · 不可提前落闸，须全歼所有敌舰方可取胜。"
  elif rules.can_seal_gate():gate_note="过门已达标！可点击落闸或按 G 稳赢收官，也可全歼敌舰赢大捷。"
  elif int(s.progress)>=rules.goal():gate_note="过门已达标 · 尚需等待后续首领波次抵近后方可落闸，或直接全歼敌舰。"
  _help(gate_note,Rect2(414,56,248,58))
  return
 if CHAMBER_HIT.has_point(mouse_at):
  _help("每回合结束触发首格：急潮推敌、平水抽牌并过门 +4、天雷真伤 8、退潮推敌离闸。问号表示顺序未知。",Rect2(249,101,321,55))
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
  var breakers:Array=s.relics.filter(func(key):return D.BREAKERS.has(key))
  if not breakers.is_empty():id=breakers[-1]
  if not id.is_empty():explain=D.legacy_description(id)
  _help(explain,Rect2(747,53,195,45))
  return
 var words:=""
 for i in range(s.steles.size()):
  if Rect2(STATUS_STELE+Vector2(i*16,-8),Vector2(14,17)).has_point(_status_pointer(mouse_at)):
   _help(s.steles[i].name+" · 回合初触发六成。"+_card_effect(s.steles[i]),Rect2(162,274,248,60))
   return
 if MOB.has_point(_status_pointer(mouse_at)):words="点击火苗烧 %d 层民心动员 · M。每更一次。"%rules.mobilize_cost()
 elif BURN.has_point(mouse_at):words="弃掉选中的一张牌，换 1 点体力。每回合一次。"
 elif BOOK.has_point(mouse_at):words="翻看本局所有卡牌、抽牌堆和弃牌堆。"
 elif Rect2(10,56,132,46).has_point(_status_pointer(mouse_at)):words="城灯是生命，归零就守不住水门。"
 elif Rect2(10,108,132,42).has_point(_status_pointer(mouse_at)):words="护盾挡普通撞击，回合结束通常会消失。"
 elif Rect2(48,154,94,38).has_point(_status_pointer(mouse_at)):words="民心越高，同一张牌送过门的人越多。"
 for i in range(4):
  if _stamp_box(i).has_point(_status_pointer(mouse_at)):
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

func _tick_micro_guide() -> void:
 if not guide_enabled:return
 var s:Dictionary=rules.s
 if guide_seen and rules.mode!="play":
  _finish_micro_guide()
  return
 if not guide_seen:
  if intro_left>0.0 or rules.mode!="play" or s.watch!=0 or s.round!=1:return
  guide_seen=true
 guide_step=2 if s.round>1 or s.get("gate_ready",false) else int(s.played>0)

func _finish_micro_guide() -> void:
 if not guide_enabled:return
 guide_enabled=false
 guide_step=-1
 game.mark_nw_guide_done()

func _guide_rect() -> Rect2:
 match guide_step:
  0:return Rect2(307,308,346,24)
  1:return Rect2(159,153,301,24)
  _:return Rect2(609,292,338,24)

func _draw_micro_guide() -> void:
 if guide_step<0:return
 var rect:=_guide_rect()
 var caption:String=GUIDE_COPY[guide_step]
 if guide_step==2 and not rules.can_seal_gate():
  caption="过门达标后，按 G 落闸 · 也可全歼敌舰赢大捷"
 _lacquer(rect,false,ACCENT)
 _fit(caption,rect.position+Vector2(8,16),rect.size.x-31,11,PAPER)
 center("×",rect.end+Vector2(-11,-8),13,ACCENT)

func _draw_dock_forecast(s:Dictionary) -> void:
 var x:=160.0
 for wave in range(int(s.wave_index),s.revealed_waves.size()):
  var entries:Array=s.revealed_waves[wave]
  var brief:Array=entries.map(func(entry):return "%s·%s"%[Sea.LANES[clampi(int(entry.row),0,Sea.LANES.size()-1)],D.THREATS[entry.id][0]])
  var label:="低埠望潮 · %d 波  %s"%[wave+1,"／".join(brief)]
  var chip:=Rect2(x,68,width(label,9)+17,17)
  _chip(chip,label,BLUE,9)
  x=chip.end.x+5
  if chip.has_point(mouse_at):
   var detail:=Rect2(chip.position+Vector2(0,19),Vector2(230,10+entries.size()*15))
   _notice(detail)
   for j in range(entries.size()):
    _fit(brief[j]+" · "+entries[j].intent,detail.position+Vector2(8,14+j*15),214,10,PAPER)

func _draw_city_support() -> void:
 _notice(Rect2(153,92,654,285))
 text("今夜城内驰援",Vector2(174,125),24,ACCENT)
 var index:int=rules.s.get("commander",-1)
 var caption:="白日里帮过的人，今夜也来守这座城。"
 if rules.commander_bond(index):caption=D.COMMANDERS[index][0]+"　【白日结缘 · 驰援】"
 text(caption,Vector2(175,150),13,PAPER)
 var cards:Array=rules.city_support.get("cards",[])
 for i in range(cards.size()):
  var info:Array=cards[i]
  var rect:=Rect2(175+204*(i%3),162+79*(i/3),198,72)
  _lacquer(rect,info[2],ACCENT if info[2] else Color("706655"))
  var art:Array=P.card_art(D.card(info[1]))
  draw_set_transform(rect.position+Vector2(7,8))
  _fit_art(art[0],art[1],Rect2(0,0,32,34))
  draw_set_transform(Vector2.ZERO)
  _fit(info[0],rect.position+Vector2(44,23),145,14,ACCENT if info[2] else PAPER)
  _wrap(info[3] if info[2] else info[4],rect.position+Vector2(43,44),146,11,PAPER if info[2] else Color("b3a58a"),2)
 button(CITY_AID_CONTINUE,"查看全城沙盘 · Enter / A",true)

func _modal() -> void:
 var s:Dictionary=rules.s
 var modal:=overlay if not overlay.is_empty() else rules.mode
 if modal=="graft":
  RouteView.graft_draw(self)
  return
 if modal in MenuView.MODES:
  menus.draw(self,modal)
  return
 var options:Array=[]
 var title:=""
 var desc:=""
 if modal=="card_choice":
  _modal_head(card_choice.get("label","选择手牌"),"已选 %d / %d · Tab / 左右翻页 · Esc / B 整张取消返费"%[choice_picks.size(),card_choice.get("count",0)])
  var cards:Array=card_choice.get("cards",[])
  for i in range(mini(3,cards.size()-choose_page*3)):
   var index:=choose_page*3+i
   var card:Dictionary=cards[index]
   _lacquer(_choose_box(i),i==pad_choice or index in choice_picks)
   _fit(("第%d位 · "%[choice_picks.find(index)+1] if index in choice_picks else "")+str(card.name)+"　"+_card_effect(card),_choose_box(i).position+Vector2(12,22),426,13,PAPER)
  button(FLIP,"翻页 · Tab")
  button(BACK,"取消整张 · Esc / B")
  return
 if modal=="starter":
  RouteView.starters(self,pad_choice,mouse_at)
  return
 if modal=="carve":
  _draw_carve()
  return
 match modal:
  "tide_bet":
   title="挑灯加注"
   desc="本回合限一次。加注先付 2 城灯，吉为平水、天雷、退潮，凶为急潮。"
   options=["稳胆续费 · 1 更漏、抽 1、下张牌 ×1.5","豪赌猜吉 · 中则回 3 城灯、得 2 更漏，吉潮收益翻倍","豪赌猜凶 · 中则回 3 城灯、得 2 更漏，猜错也抽 1"]
  "redraw_offer":
   title="水门调度"
   desc="选 1 张入手，余牌置底。每回合可调度一次。"
   for offer in rules.redraw_options(redraw_index):
    options.append("%d 更漏 · %s　%s"%[rules.card_cost(rules.s,offer.card),offer.card.name,_card_effect(offer.card)])
  "wall_mother":
   title="城墙拓印 · 选母牌"
   desc="每战可刻一次。选择母牌后，再从三个词条中选一个。"
   for card in rules.s.cards.slice(choose_page*3,choose_page*3+3):
    options.append(str(card.name)+"　"+_card_effect(card))
  "wall_inscription":
   title="城墙拓印 · 选词条"
   desc="刻到「%s」，新词条会覆盖该牌已有的城墙拓印。"%rules.s.cards[wall_mother].name
   for id in rules.engraving_options():
    var entry:Array=rules.Tactics.INSCRIPTIONS[id]
    options.append(entry[0]+"　"+entry[1])
  "ransom":
   title="黑帆远去 · 赎回手牌"
   desc="每张 30 守夜钱。选择离去后，留下的牌从本局牌库移除。现有 %d 钱。"%s.bank
   for card in s.ransom:options.append(card.name+"　赎回 30 钱")
  "tools":
   title="守城手边"
   desc="十字键选择，左右翻页，A 执行，B 合上。"
   options=["民心动员","燃灯换更漏","护送选中的民船","解除漩涡","深思蓝鲸","阿秀印章","沈安印章","陈伯印章","老周印章","落闸收官"].slice(choose_page*3,choose_page*3+3)
  "event":
   var row:Array=D.EVENTS[rules.event_id]
   title=row[0]
   desc=row[1]
   options=row[2]
  _:
   return
 _modal_head(title,desc)
 for i in range(options.size()):
  _lacquer(_choose_box(i),(show_controls and i==pad_choice) or _choose_box(i).has_point(mouse_at))
  _fit("%d   "%(i+1)+options[i],_choose_box(i).position+Vector2(12,22),426,13,PAPER)
 if modal in ["event","ransom","tools"]:
  var exit_title: String={"event":"向前走 · 0","ransom":"放弃余牌 · 0","tools":"合上 · B"}[modal]
  button(BACK,exit_title,show_controls and pad_choice>=options.size())
 if modal in ["event","ransom"]:
  button(CARVE,"刻碑 · K",show_controls and pad_choice==options.size()+int(_has_back(modal)))
 if modal=="tools":button(CARVE,"翻页 · Y")
 if modal in ["tide_bet","redraw_offer","wall_mother","wall_inscription"]:button(BACK,"返回 · Esc / 0")
 if modal=="wall_mother":button(FLIP,"翻页 · Tab")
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
   var school:String=("【"+D.SCHOOLS[card.school]+"】") if rules.mode=="reward" else ""
   return school+("【"+D.ENCHANTS[charm][0]+"】" if D.ENCHANTS.has(charm) else "")+("%d 钱　"%prize.price if prize.has("price") else "")+card.name+(" +" if card.upgraded else "")+"　"+_card_effect(card)
  "relic":return ("%d 钱　"%prize.price if prize.has("price") else "")+D.name_of(prize.id)+" · "+D.RELICS[prize.id][1]
  "gadget":
   var i:int=prize.id
   return "%s  %s · %s"%[D.GADGETS[i],"已付" if rules.shop_prepaid else "%d 钱"%int(prize.get("price",D.GADGET_PRICES[i])),D.GADGET_NOTES[i]]
  _:return prize.id

func _draw_first_sink() -> void:
 var age:=FIRST_SINK_SECONDS-first_sink_left
 var rise:=float(Tween.interpolate_value(0.0,1.0,minf(age,0.25),0.25,Tween.TRANS_BACK,Tween.EASE_OUT))
 var fade:=1.0-smoothstep(0.49,FIRST_SINK_SECONDS,age)
 var center_at:=Vector2(480,171)
 draw_set_transform(center_at,0.0,Vector2.ONE*lerpf(0.77,1.0,rise))
 draw_texture_rect(asset(UI_DIR,"ui_ink_wash_left"),Rect2(-100,-20,221,40),false,Color(DARK,0.88*fade))
 draw_texture_rect_region(asset(UI_DIR,"ui_npc_seal"),Rect2(-86,-13,30,24),Rect2(0,0,42,32),Color(1.0,0.83,0.64,fade))
 center("壹",Vector2(-71,5),14,Color(PAPER,fade))
 center("首破敌舟！",Vector2(14,6),21,Color(ACCENT,fade))
 draw_line(Vector2(-44,13),Vector2(77,13),Color(ACCENT,fade*0.61))
 draw_set_transform(Vector2.ZERO)

func _intro() -> void:
 var elapsed:=INTRO_DURATION-intro_left
 var reveal:=smoothstep(0.02,0.74,elapsed)
 var fade:=1.0-smoothstep(1.16,INTRO_DURATION,elapsed)
 draw_rect(Rect2(Vector2.ZERO,EXTENT),Color(DARK,0.74*fade))
 var wash:=Rect2(480-346*reveal,136,692*reveal,208)
 if wash.size.x>1.0:
  draw_texture_rect(asset(UI_DIR,"ui_ink_wash_left"),wash,false,Color(DARK,0.92*fade))
  draw_line(Vector2(480-218*reveal,178),Vector2(480+218*reveal,178),Color(OLD_PAPER,0.65*fade),1.0)
  draw_line(Vector2(480-218*reveal,285),Vector2(480+218*reveal,285),Color(OLD_PAPER,0.65*fade),1.0)
 var ink_alpha:=reveal*fade
 center("明 嘉 靖    ·    永 昌 堡 水 门",Vector2(480,204),20,Color(PAPER,ink_alpha))
 center("五 更 守 城" if not rules.story else "水 门 守 夜",Vector2(480,250),41,Color(ACCENT,ink_alpha))
 if rules.route:
  var mutator:Array=rules.DefenseMap.MUTATORS[rules.route.mutator]
  center("今夜 · "+mutator[0]+"　"+mutator[1],Vector2(480,270),12,Color(PAPER,ink_alpha))
 else:center("暴雨将至，民船仍在水上。",Vector2(480,270),12,Color(PAPER,ink_alpha))
 center("点击 / Enter / A 跳过",Vector2(480,328),11,Color(OLD_PAPER,ink_alpha))

func _draw_defeat_cg(reveal:float,dim_for_summary:float) -> void:
 var full:=Rect2(Vector2.ZERO,EXTENT)
 draw_rect(full,Color(0.02,0.03,0.05,clampf(reveal*1.15,0.0,1.0)))
 var zoom:=1.0+0.042*smoothstep(0.0,4.2,summary_time)
 var cg_size:=EXTENT*zoom
 var cg_rect:=Rect2((EXTENT-cg_size)*0.5,cg_size)
 var art:Texture2D=asset(ART_DIR,"defeat_cg_watergate_dark")
 if art:
  draw_texture_rect(art,cg_rect,false,Color(1.0,1.0,1.0,reveal))
 # Subtle drifting rain & dying fish-lantern embers
 var t:=summary_time
 for i in range(26):
  var phase:=fposmod(t*1.65+float(i)*0.37,1.0)
  var rx:=fposmod(float(i)*97.0-phase*140.0,EXTENT.x+120.0)-40.0
  var ry:=phase*(EXTENT.y+60.0)-30.0
  draw_line(Vector2(rx,ry),Vector2(rx-8.0,ry+22.0),Color(0.68,0.78,0.86,0.16*reveal),1.0)
 for j in range(10):
  var ep:=fposmod(t*0.42+float(j)*0.29,1.0)
  var ex:=185.0+float(j)*14.0+sin(t*2.1+float(j))*10.0
  var ey:=392.0-ep*150.0
  var ea:=(1.0-ep)*smoothstep(0.0,0.18,ep)*0.72*reveal
  draw_rect(Rect2(Vector2(ex,ey),Vector2(2,2)),Color(1.0,0.56,0.22,ea))
 # Cinematic letterbox & dark vignette
 draw_rect(Rect2(0,0,EXTENT.x,34),Color(0.02,0.03,0.05,0.72*reveal))
 draw_rect(Rect2(0,EXTENT.y-92,EXTENT.x,92),Color(0.02,0.03,0.05,0.78*reveal))
 if dim_for_summary>0.0:
  draw_rect(full,Color(0.02,0.03,0.05,dim_for_summary))
  return
 var title_a:=smoothstep(0.40,1.10,summary_time)
 var sub_a:=smoothstep(0.95,1.55,summary_time)
 draw_line(Vector2(304,394),Vector2(656,394),Color(0.84,0.42,0.26,0.52*title_a),1.0)
 center("城 灯 一 盏 盏 熄 去",Vector2(480,425),24,Color(1.0,0.82,0.62,title_a))
 var reason:String=str(rules.outcome.get("reason",""))
 var sub:String="永昌水门失守 · "+reason if not reason.is_empty() else "永昌水门失守，黑帆压境……"
 center(sub,Vector2(480,450),13,Color(0.86,0.81,0.72,sub_a))
 if summary_time>=1.10:
  center("点击 / Enter / Space 查看战报",Vector2(480,470),10,Color(OLD_PAPER,0.68*smoothstep(1.10,1.45,summary_time)))

func _draw_victory_cg(reveal:float,dim_for_summary:float) -> void:
 var full:=Rect2(Vector2.ZERO,EXTENT)
 draw_rect(full,Color(0.04,0.05,0.07,clampf(reveal*1.15,0.0,1.0)))
 var zoom:=1.0+0.042*smoothstep(0.0,4.2,summary_time)
 var cg_size:=EXTENT*zoom
 var cg_rect:=Rect2((EXTENT-cg_size)*0.5,cg_size)
 var art:Texture2D=asset(ART_DIR,"victory_cg_watergate_dawn")
 if art:
  draw_texture_rect(art,cg_rect,false,Color(1.0,1.0,1.0,reveal))
 # Warm dawn sunbeams & rising golden lantern sparkles
 var t:=summary_time
 for j in range(16):
  var gp:=fposmod(t*0.34+float(j)*0.23,1.0)
  var gx:=140.0+fposmod(float(j)*61.0,680.0)+sin(t*1.6+float(j))*12.0
  var gy:=410.0-gp*220.0
  var ga:=(1.0-gp)*smoothstep(0.0,0.22,gp)*0.78*reveal
  draw_rect(Rect2(Vector2(gx,gy),Vector2(2,2)),Color(1.0,0.84,0.44,ga))
 draw_rect(Rect2(0,0,EXTENT.x,32),Color(0.03,0.04,0.06,0.58*reveal))
 draw_rect(Rect2(0,EXTENT.y-92,EXTENT.x,92),Color(0.03,0.04,0.06,0.74*reveal))
 if dim_for_summary>0.0:
  draw_rect(full,Color(0.03,0.04,0.06,dim_for_summary))
  return
 var title_a:=smoothstep(0.40,1.10,summary_time)
 var sub_a:=smoothstep(0.95,1.55,summary_time)
 draw_line(Vector2(304,394),Vector2(656,394),Color(0.95,0.74,0.40,0.62*title_a),1.0)
 var heading:String="水 门 报 晓" if rules.outcome.get("story",false) else "五 更 破 晓"
 center(heading,Vector2(480,425),24,Color(1.0,0.92,0.72,title_a))
 var sub:String="海面肃清 · 民船齐渡，守望灯长明" if rules.outcome.get("closure","")=="cleared" else "天亮了，民船安渡 · 永昌水门完好如初"
 center(sub,Vector2(480,450),13,Color(0.92,0.87,0.76,sub_a))
 if summary_time>=1.10:
  center("点击 / Enter / Space 查看战报",Vector2(480,470),10,Color(OLD_PAPER,0.72*smoothstep(1.10,1.45,summary_time)))

func _ending() -> void:
 var outcome:Dictionary=rules.outcome
 if outcome.result=="lost":
  _draw_defeat_cg(1.0,0.46)
 elif outcome.result=="won":
  _draw_victory_cg(1.0,0.40)
 var page:=Rect2(195,84,570,318)
 var glow_tint:=Color(0.82,0.28,0.18,0.22) if outcome.result=="lost" else Color(1.0,0.63,0.26,0.21)
 glow(page.get_center(),208,glow_tint)
 tex(ART_DIR,"stele_victory_banner",page)
 var title:String={"won":"五更破晓","retreat":"弃城 · 守成","lost":"灯灭失守","exit":"更鼓未远"}[outcome.result]
 if outcome.story and outcome.result=="won":title="水门报晓"
 center("永昌水门 · 本局战报",Vector2(480,108),12,OLD_PAPER)
 center(title,Vector2(480,146),36,PAPER)
 center(outcome.reason,Vector2(480,169),14,ACCENT)
 _ending_stat(Vector2(233,182),P.Icon.STELE,"勋记 · "+str(outcome.grade),str(outcome.score))
 _ending_stat(Vector2(357,182),P.Icon.BOAT,"累计安渡",str(outcome.total))
 _ending_stat(Vector2(481,182),P.Icon.BEAD,"河街铜钱","+%d"%outcome.coins)
 _ending_stat(Vector2(605,182),P.Icon.SWORD,"击沉敌舰",str(outcome.get("ships_sunk",0)))
 var duration:int=rules.outcome.get("seconds",floori(run_seconds))
 center("%02d:%02d  ·  %d 回合　　牌库 %d 张　遗物 %d 件"%[duration/60,duration%60,outcome.get("rounds",0),rules.s.cards.size(),rules.s.relics.size()],Vector2(480,249),13,PAPER)
 var carry_cards:Array=rules.s.cards.duplicate()
 carry_cards.reverse()
 var picks:Array=carry_cards.filter(func(card):return not card.id in D.START)
 for card in carry_cards:
  if picks.size()>=5:break
  if card not in picks:picks.append(card)
 text("核心牌组",Vector2(228,270),11,ACCENT)
 var index:=0
 for card in picks.slice(0,5):
  var art:=P.card_art(card)
  var at:=Vector2(231+index*49,277)
  _fit_art(art[0],art[1],Rect2(at,Vector2(33,26)))
  _fit(card.name,at+Vector2(-1,40),48,9,PAPER)
  index+=1
 text("遗物",Vector2(496,270),11,ACCENT)
 var names:=PackedStringArray(rules.s.relics.slice(-6).map(func(id):return D.name_of(id)))
 _wrap("　".join(names) if not names.is_empty() else "本局尚无遗物",Vector2(496,284),230,11,PAPER,3)
 if outcome.result=="lost":
  var cause:String=outcome.get("loss_cause","")
  _fit("主要失血于 "+(cause if not cause.is_empty() else outcome.reason),Vector2(224,335),285,11,RED)
  var advice:="下次优先驱离熄灯船，留暖食补城灯。"
  if "撞" in cause or "冲" in cause:advice="留护盾给重撞，先用推牌打乱撞船。"
  elif "雷暴" in cause:advice="把敌舰推入落雷格，留暖食补回震灯。"
  _fit(advice,Vector2(515,335),224,11,ACCENT)
 elif outcome.result=="won":
  var finish:="海面肃清 · 民船齐渡" if outcome.get("closure","")=="cleared" else "全员入闸 · 落闸收官"
  center(finish+"　｜　勋记入簿，守望灯照回古街。",Vector2(480,336),12,ACCENT)
 if outcome.get("true_ending",false):
  _fit("永昌不灭 · 五更真结局  /  军令 %d 星"%outcome.pact_stars,Vector2(515,350),224,11,ACCENT)
 var crisis:Dictionary=outcome.get("city_crisis",{})
 if not crisis.is_empty():
  var districts:String="、".join(crisis.districts)
  _fit("石碑留记 · 守下 %d 盏城灯"%crisis.lamps_saved+("　受毁 "+districts if not districts.is_empty() else ""),Vector2(227,350),280,11,ACCENT)
 var options:=["即刻重来" if outcome.result=="lost" else "再守一局","返回永昌城","回主菜单"]
 for i in range(options.size()):button(SUMMARY_BUTTONS[i],options[i],i==summary_choice or SUMMARY_BUTTONS[i].has_point(mouse_at))

func _ending_stat(at:Vector2,icon:int,label:String,value:String) -> void:
 _lacquer(Rect2(at,Vector2(112,46)))
 _icon(icon,Rect2(at+Vector2(7,12),Vector2(22,23)))
 text(label,at+Vector2(37,17),10,Color("dac8a0"))
 text(value,at+Vector2(37,37),18,PAPER)

func _select_option(i:int) -> void:
 if overlay=="card_choice":
  if i<0:_back();return
  var index:=choose_page*3+i
  if index>=card_choice.cards.size():return
  if index in choice_picks:choice_picks.erase(index)
  else:choice_picks.append(index)
  if choice_picks.size()==int(card_choice.count):
   pending_choices["order" if card_choice.kind=="order" else "discard"]=choice_picks.duplicate()
   overlay=""
   choose_page=0
   _act_card(selected,target)
  return
 var modal:=overlay if not overlay.is_empty() else rules.mode
 message=""
 match modal:
  "tide_bet":
   if i>=0 and i<3:
    var before:=rules.s.duplicate(true)
    if rules.wager(i):
     _cancel_aim()
     _ambient_beats(before)
   _back()
  "redraw_offer":
   if i>=0 and i<rules.redraw_options(redraw_index).size() and rules.redraw_card(redraw_index,i):
    _select_hand(-1)
    game.sound.cue("interact",0.03,80,1.22)
   _back()
  "wall_mother":
   if i<0:_back();return
   wall_mother=choose_page*3+i
   if wall_mother>=rules.s.cards.size():return
   overlay="wall_inscription"
   choose_page=0
   pad_choice=0
  "wall_inscription":
   if i>=0 and rules.engrave(wall_mother,i):_back()
   else:overlay="wall_mother";pad_choice=0
  "difficulty":
   if i<0 or i>2:return
   rules=EngineRules.new(i,false,opening_seed,opening_carry)
   overlay=""
   pad_choice=0
   if rules.unlocked_legacy.is_empty():rules.start()
  "starter":
   if rules.pick_starter(i):
    pad_choice=0
    if not juice.silent or not rules.city_support.get("lines",[]).is_empty():overlay="city_support"
  "city_support":_back()
  "map":_route_pick(i)
  "workshop","camp","market":
   if not rules.node_task.is_empty():
    if i<0:rules.node_task="";choose_page=0;pad_choice=0
    elif not rules.service_card(i+choose_page*3):message="这张牌不能用于此项服务，或条件尚未满足。"
    else:choose_page=0
   elif modal=="workshop" and i>=0 and i+choose_page*3==4:
    graft_donor=-1;graft_receiver=-1;graft_page=0;graft_choice=0
    overlay="graft"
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
 if index<0 or index>=rules.s.hand.size() or _presentation_locked():return
 if tutorial!=null and (tutorial_wait>0.0 or tutorial.step>=3):return
 var before:=rules.s.duplicate(true)
 var card:Dictionary=before.hand[index]
 if tutorial!=null:
  if tutorial.step in [0,2] and goal_index!=0:
   message="瞄准有暖金标记的敌舰。"
   return
 var rect:=_drawn_hand_rect(index)
 if release_at.is_finite():rect.position=release_at-rect.size*0.5
 var retarget:bool=card.id in Grid.RETARGET
 if retarget and not Sea.inside(sea_origin):
  var valid:=Sea.inside(sea_cursor)
  if card.id in ["swap_wind","lane_shift"]:valid=valid and Sea.at(rules.s.intent,sea_cursor)>=0
  if card.id=="chain_link":valid=valid and Grid.hostile(Grid.ship(rules.s,sea_cursor))
  if card.id=="stake_wall":valid=Grid.empty_water(rules.s,sea_cursor)
  if card.id=="island_hop":valid=rules.s.devices.has(sea_cursor)
  if card.id=="reroute_current":valid=valid and rules.s.terrain.get(sea_cursor,{}).get("kind")=="current"
  if not valid:
   message="请选择起始海格。"
   return
  sea_origin=sea_cursor
  match card.id:
   "chain_link":message="再选一艘相邻或同列敌舰。"
   "swap_wind":message="再选另一艘船。"
   "lane_shift":message="再选相邻的上方或下方航道。"
   "ricochet":message="再选相邻斜角海格定弹道。"
   "reroute_current":message="再选相邻一格标定暗流方向。"
   "island_hop":message="再选一格空白海面移置装置。"
   "stake_wall":message="再选同航道相邻空格连建木桩。"
   _:message="再选一格标定方向。"
  return
 var result:=rules.play(index,goal_index,lamp_cell,lamp_source,sea_origin if retarget else sea_cursor,sea_cursor if retarget else Sea.NONE,pending_choices)
 if not result.ok:
  if result.has("choice"):
   card_choice=result.choice
   choice_picks=[]
   choose_page=0
   pad_choice=0
   overlay="card_choice"
   return
  message=result.reason
  juice.pulse("ap",Vector2(72,421))
  juice.impact(rect.get_center(),Juice.RED,7,32,-12)
  game.sound.cue("ui_pause",0.01,140,0.79,-2)
  return
 pending_choices.clear()
 if card.id in ["watch_bell","flare"]:
  var details:PackedStringArray=[]
  for foe in rules.s.intent:
   var future:Dictionary=foe.duplicate(true)
   future.phase=int(future.get("phase",0))+1
   var action:Dictionary=rules.Enemy.intent(future,rules.s)
   details.append(str(D.THREATS[foe.id][0])+"："+str(action.get("label",action.get("name","待机"))))
  if card.id=="watch_bell" and int(rules.s.wave_index)<rules.s.wave_schedule.size():
   details.append("下波："+"、".join(rules.s.wave_schedule[rules.s.wave_index].map(func(id):return D.THREATS[id][0])))
  message="情报 · "+" / ".join(details)
 card_choice.clear()
 choice_picks.clear()
 _card_timeline(before,card,index,rect,result,goal_index)
 if tutorial!=null and tutorial.card_done(rules):tutorial_wait=1.5
 sea_cursor=Sea.NONE
 sea_origin=Sea.NONE
 pad_in_grid=false
 selected=-1
 lamp_cell=-1
 lamp_source=-1
 hover=-1
 target=mini(target,rules.s.intent.size()-1)
 if card.id not in ["watch_bell","flare"]:message=""
 game.sound.cue("paper_fold",0.02,90,0.98,-5)

func _present_round(before:Dictionary) -> void:
 _round_timeline(before,rules.last)
 sea_cursor=Sea.NONE
 sea_origin=Sea.NONE
 pad_in_grid=false
 selected=-1
 lamp_cell=-1
 lamp_source=-1
 hover=-1
 target=-1
 message=""

func _seal_gate() -> void:
 if _presentation_locked() or not overlay.is_empty():return
 var before:=rules.s.duplicate(true)
 if tutorial!=null:
  if tutorial.seal(rules):
   _ambient_beats(before)
   rules.mode="play"
   tutorial_wait=1.25
  return
 if rules.seal_gate_now():_ambient_beats(before)

func _reroll_reward() -> void:
 if rules.reroll_reward():
  pad_choice=0
  choose_page=0
  game.sound.cue("interact",0.03,80,1.16)

func _retain_hand(index:int) -> void:
 if _presentation_locked() or not overlay.is_empty():return
 if rules.retain_card(index):game.sound.cue("interact",0.03,80,1.12)

func _redraw_hand(index:int) -> void:
 if _presentation_locked() or not overlay.is_empty():return
 if rules.redraw_options(index).is_empty():
  message="先选一张手牌。每回合免费换一次，需有不同可抽牌。"
  return
 redraw_index=index
 overlay="redraw_offer"
 choose_page=0
 pad_choice=0

func _open_wager() -> void:
 if _presentation_locked() or tutorial!=null or not overlay.is_empty() or rules.s.get("bet_used",false) or rules.s.lamp<=2:return
 overlay="tide_bet"
 choose_page=0
 pad_choice=0

func _open_engraving() -> void:
 if not rules.can_engrave():return
 overlay="wall_mother"
 choose_page=0
 pad_choice=0

func _end_turn() -> void:
 if rules.mode!="play" or _presentation_locked() or tutorial!=null:return
 end_confirm=0.0
 var before:=rules.s.duplicate(true)
 rules.end_round()
 _present_round(before)

func _choose_target(i:int) -> void:
 if i<0 or i>=rules.s.intent.size():return
 target=i
 sea_cursor=rules.s.intent[i].get("sea_cell",Sea.NONE)
 if selected>=0 and not _lamp_selected():_act_card(selected,target)

func _can_escort() -> bool:
 return rules.mode=="play" and target>=0 and target<rules.s.intent.size() and (rules.s.intent[target].id in ["T09","T20"] or rules.s.intent[target].get("disguised",false))

func _escort() -> void:
 var before:=rules.s.duplicate(true)
 var on_fire:bool=rules.s.intent[target].id=="T20"
 if rules.rescue_fire() if on_fire else rules.escort_ship(target):
  target=-1
  world.send_boat()
  game.sound.cue("future_chime",0.04)
  message="扑灭船火 · 过门 +45 · 守夜钱 +30" if on_fire else "民船已过白线，岸上有人接住了缆绳。"
  _ambient_beats(before)
 else:message="扑火需要 6 护盾或 1 体力。" if on_fire else "护送需要 8 安渡或足够灯火。"

func _select_hand(index:int) -> void:
 var old:=selected
 selected=index if index>=0 and index<rules.s.hand.size() else -1
 if selected>=0 and selected!=old:game.sound.cue("ui_hover",0.02,85,1.04,-2)
 if selected!=old:
  sea_origin=Sea.NONE
  pending_choices.clear()
 if show_controls and selected!=old:_aim_sea(Sea.NONE)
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
 if selected>=0 and selected<rules.s.hand.size() and rules.s.hand[selected].id=="mirror_lamp":occupied=true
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

func _request_end_turn() -> void:
 if selected>=0 or Sea.inside(sea_origin):return
 if rules.s.ap>=2 and end_confirm<=0.0:
  end_confirm=1.2
  message="尚有余力，再按 End / Start 确认过回合。"
  return
 _end_turn()

func _cancel_aim() -> void:
 if overlay=="card_choice":_back()
 game.sound.cue("ui_pause",0.01,110,1.08,-7)
 _select_hand(-1)
 sea_origin=Sea.NONE
 _aim_sea(Sea.NONE)
 dragging=false
 message=""

func _play_selected() -> void:
 if selected<0:return
 if _lamp_selected():_lamp_action()
 elif _area_selected() and not Sea.inside(sea_cursor):_step_sea(0,0)
 else:_act_card(selected,target)

func _step_cell(dx:int,dy:int) -> void:
 if lamp_cell<0:return
 var count:=3 if rules.columns(rules.s)>=4 else 2
 var side:=posmod(Pattern.side(lamp_cell)+dx,count)
 var row:=posmod(Pattern.lane(lamp_cell)+dy,Sea.ROWS)
 lamp_cell=Pattern.COLUMNS[side][row]

func _toggle_menu() -> void:
 if tutorial!=null or overlay=="difficulty":return
 if juice.busy():
  juice.accelerate()
  return
 if overlay.is_empty() and dragging:_cancel_aim()
 menus.return_to_menu=false
 overlay="" if not overlay.is_empty() else "menu"
 choose_page=0
 pad_choice=0

func _open_mobilize() -> void:
 if rules.s.morale>=rules.mobilize_cost() and not rules.s.mobilized:
  overlay="mobilize"
  pad_choice=0

func _turn_target(direction:int) -> void:
 if not rules.s.intent.is_empty():
  var index:=0 if target<0 else posmod(target+direction,rules.s.intent.size())
  _aim_sea(rules.s.intent[index].get("sea_cell",Sea.NONE))

func _carving_allowed(which:String) -> bool:
 return which in ["reward","shop","event","ransom"]

func _has_back(which:String) -> bool:
 return which in ["tide_bet","redraw_offer","wall_mother","wall_inscription","card_choice","setup","event","shop","ransom","carve","tools","workshop","camp","market"]

func _option_count(which:String) -> int:
 match which:
  "card_choice":return card_choice.get("cards",[]).size()
  "workshop","camp","market":
   return rules.s.cards.size() if not rules.node_task.is_empty() else {"workshop":5,"camp":4,"market":5}[which]
  "setup":return rules.unlocked_legacy.size()
  "reward","shop":return rules.rewards.size()
  "wall_mother","carve":return rules.s.cards.size()
  "redraw_offer":return rules.redraw_options(redraw_index).size()
  "tide_bet","wall_inscription":return 3
  "ransom":return rules.s.ransom.size()
  "city_support":return 1
  "confirm":return 2
  "menu","mobilize","event","difficulty":return 3
  "tools":return 10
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
  3:_clear_vortex()
  4:_whale_round()
  9:_seal_gate()
  _:_use_seal(command-5)

func _next_page(which:String,step:=1) -> void:
 choose_page=posmod(choose_page+step,maxi(1,ceili(_option_count(which)/3.0)))
 pad_choice=0

func _summary_ready() -> bool:
 var wait:=2.8 if rules.outcome.get("result","") in ["lost","won"] else 2.0
 return not _presentation_locked() and (summary_time>=wait or rules.outcome.get("result","")=="exit")

func _finish_if_ready(action:=1) -> void:
 if _summary_ready():game.close_night_watch(action)

func _back() -> void:
 if overlay=="card_choice":
  card_choice.clear()
  pending_choices.clear()
  choice_picks.clear()
  _select_hand(-1)
  sea_origin=Sea.NONE
 overlay=""
 choose_page=0
 pad_choice=0
 message=""

func _joypad(event:InputEventJoypadButton) -> void:
 show_controls=true
 var key:=event.button_index
 if key==JOY_BUTTON_START:
  if event.pressed:
   if _skip_intro():return
   start_held=0.0
  else:
   var held:=start_held
   start_held=-1.0
   if held<0 or held>=0.60:return
   if _presentation_locked():juice.accelerate()
   elif rules.mode=="ending":_finish_if_ready()
   elif rules.mode=="play" and overlay.is_empty():_request_end_turn()
  return
 if not event.pressed:return
 if _skip_intro():return
 if _presentation_locked():
  if key==JOY_BUTTON_A:juice.accelerate()
  return
 if rules.mode=="ending":
  if key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:summary_choice=posmod(summary_choice+(1 if key==JOY_BUTTON_DPAD_RIGHT else -1),3)
  if key==JOY_BUTTON_A:_finish_if_ready(summary_choice)
  if key==JOY_BUTTON_B:_finish_if_ready(1)
  return
 var which:=overlay if not overlay.is_empty() else rules.mode
 if key==JOY_BUTTON_GUIDE:
  _toggle_menu()
  return
 if which=="graft":
  _graft_key(key,true)
  return
 if which=="starter":
  _starter_key(key,true)
  return
 if which in MenuView.MODES:
  menus.key_input(self,which,key,true)
  return
 if key==JOY_BUTTON_B:
  if not overlay.is_empty():_back()
  elif pad_gadget>=0:pad_gadget=-1
  elif pad_in_grid:pad_in_grid=false;lamp_source=-1;_pick_first_cell(_moving_lamp())
  elif Sea.inside(sea_origin):_cancel_aim()
  elif Sea.inside(sea_cursor):_aim_sea(Sea.NONE)
  else:_select_hand(-1)
  return
 if which in ["starter","map"]:
  if key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]:
   _route_focus_step(which,-1 if key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP] else 1)
  if key==JOY_BUTTON_A:_select_option(_route_focus() if which=="map" else pad_choice)
  return
 if which!="play":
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
  JOY_BUTTON_RIGHT_STICK:_retain_hand(selected)
  JOY_BUTTON_LEFT_STICK:_redraw_hand(selected)
  JOY_BUTTON_Y:overlay="deck"
  JOY_BUTTON_BACK:overlay="relics"
  JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN:
   var step:=1 if key==JOY_BUTTON_DPAD_DOWN else -1
   if pad_in_grid:_step_cell(0,step)
   elif selected>=0:_step_sea(0,step)
   else:_open_tools()
  JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
   var direction:=1 if key==JOY_BUTTON_DPAD_RIGHT else -1
   if pad_in_grid:_step_cell(direction,0)
   elif selected>=0 and Sea.inside(sea_cursor):_step_sea(direction,0)
   elif not rules.s.hand.is_empty():_select_hand(0 if selected<0 else posmod(selected+direction,rules.s.hand.size()))
  JOY_BUTTON_A:
   if pad_gadget>=0:_use_gadget(pad_gadget)
   elif _lamp_selected() and not pad_in_grid:pad_in_grid=true
   elif selected>=0:_play_selected()
   elif rules.can_seal_gate():_seal_gate()
   elif _can_escort():_escort()

func _status_pointer(where:Vector2) -> Vector2:
 return Vector2(where.x/STATUS_WIDTH,where.y)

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
  var location:=world.sea.hit(self,at)
  if Sea.inside(location):
   _aim_sea(location)
   intent_hover=target
  elif dragging or selected<0:_aim_sea(Sea.NONE)
 if next!=hover:
  observed_hand_slot=-1
  hover=next
  if next>=0:game.sound.cue("ui_hover",0.01,85,1.05,-3)
  hovered_for=0

func input(event:InputEvent) -> void:
 if tutorial_offer and intro_left<=0.0:
  if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   var at:Vector2=local_point(event)
   if TUTORIAL_YES.has_point(at):begin_tutorial()
   elif TUTORIAL_NO.has_point(at) or TUTORIAL_SKIP.has_point(at):_leave_tutorial(true)
  elif event is InputEventKey and event.pressed and not event.echo:
   if event.physical_keycode in [KEY_ENTER,KEY_SPACE,KEY_1]:begin_tutorial()
   elif event.physical_keycode in [KEY_ESCAPE,KEY_2]:_leave_tutorial(true)
  elif event is InputEventJoypadButton and event.pressed:
   if event.button_index==JOY_BUTTON_A:begin_tutorial()
   elif event.button_index==JOY_BUTTON_B:_leave_tutorial(true)
  return
 if tutorial!=null:
  if (event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and TUTORIAL_SKIP.has_point(local_point(event))):
   _leave_tutorial(true)
   return
  if event is InputEventKey and event.physical_keycode in [KEY_H,KEY_T,KEY_F,KEY_M,KEY_Z,KEY_X,KEY_C,KEY_U,KEY_J,KEY_K,KEY_L,KEY_W,KEY_V,KEY_I,KEY_TAB]:return
  if event is InputEventMouseButton and event.pressed:
   var at:Vector2=local_point(event)
   if MENU.has_point(at) or at.x<166 or BOOK.has_point(at) or BURN.has_point(at):return
 if overlay=="menu" and not juice.silent and ((event is InputEventKey and event.pressed and event.physical_keycode==KEY_T) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and TUTORIAL_REPLAY.has_point(local_point(event)))):
  begin_tutorial()
  return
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
 var modal:=overlay if not overlay.is_empty() else rules.mode
 if event is InputEventMouseButton:
  mouse_at=local_point(event)
  if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and dragging:
   if modal=="play" and not _presentation_locked():_drop_at_pointer()
   else:
    dragging=false
    release_at=Vector2.INF
    sea_origin=Sea.NONE
   return
  if modal in MenuView.MODES and intro_left<=0.0 and not _presentation_locked() and not (event.button_index==MOUSE_BUTTON_LEFT and MENU.has_point(mouse_at)):
   show_controls=false
   menus.pointer(self,modal,event)
   return
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
   var index:=_hand_at(mouse_at)
   if index>=0 and not Sea.inside(sea_origin) and not dragging:_retain_hand(index)
   else:_cancel_aim()
   return
  if event.button_index==MOUSE_BUTTON_LEFT:click=event.pressed
  if not click and dragging and event.button_index==MOUSE_BUTTON_LEFT:
   _drop_at_pointer()
   return
 if key==0 and not click:return
 if click and guide_step>=0 and overlay.is_empty() and not _presentation_locked():
  var rect:=_guide_rect()
  if Rect2(rect.end-Vector2(22,24),Vector2(22,24)).has_point(mouse_at):
   _finish_micro_guide()
   return
 game.sound.cue("interact",0.01,65,1.0,-9)
 show_controls=false
 if _skip_intro():return
 if _presentation_locked():
  if click or key in [KEY_SPACE,KEY_ENTER,KEY_END]:juice.accelerate()
  return
 if rules.mode=="ending":
  if not _summary_ready():
   if rules.outcome.get("result","") in ["lost","won"] and summary_time>=1.10 and (click or key in [KEY_ENTER,KEY_SPACE]):
    summary_time=2.8
   return
  if key in [KEY_LEFT,KEY_RIGHT]:summary_choice=posmod(summary_choice+(1 if key==KEY_RIGHT else -1),3)
  if click:
   for i in range(SUMMARY_BUTTONS.size()):
    if SUMMARY_BUTTONS[i].has_point(mouse_at):_finish_if_ready(i);return
  if key in [KEY_ENTER,KEY_SPACE]:_finish_if_ready(summary_choice)
  if key==KEY_ESCAPE:_finish_if_ready(1)
  return
 if modal=="graft":
  if key!=0:_graft_key(key,false)
  elif click:_graft_pointer(mouse_at)
  return
 if modal=="starter":
  if key!=0:_starter_key(key,false)
  elif click:
   for i in range(D.PACTS.size()):
    if RouteView.pact_box(i).has_point(mouse_at):rules.set_pact(D.PACTS.keys()[i]);return
   for i in range(4):
    if RouteView.starter_box(i).has_point(mouse_at):_select_option(i);return
  return
 if key!=0 and modal in MenuView.MODES:
  menus.key_input(self,modal,key)
  return
 if key==KEY_ESCAPE and overlay.is_empty() and Sea.inside(sea_origin):
  _cancel_aim()
  return
 if key==KEY_ESCAPE and overlay=="card_choice":_back();return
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
  if key==KEY_I and rules.can_engrave() and overlay.is_empty():_open_engraving()
  if key in [KEY_TAB,KEY_LEFT,KEY_RIGHT]:_next_page(which,-1 if key==KEY_LEFT else 1)
  if click:
   if which=="city_support" and CITY_AID_CONTINUE.has_point(mouse_at):_back();return
   if overlay in ["deck","relics"]:_back();return
   if BACK.has_point(mouse_at) and _has_back(which):_select_option(-1);return
   if CARVE.has_point(mouse_at):
    if _carving_allowed(which):_open_carve();return
    if which in ["carve","tools"]:_next_page(which);return
   if FLIP.has_point(mouse_at) and which in ["wall_mother","card_choice","setup","shop","workshop","camp","market"]:_next_page(which);return
   for i in range(_visible_options(which)):
    if _choose_box(i).has_point(mouse_at):_select_option(i);return
  return
 match key:
  KEY_TAB:
   dragging=false;release_at=Vector2.INF;overlay="deck"
  KEY_I:
   dragging=false;release_at=Vector2.INF;overlay="relics"
  KEY_M:
   dragging=false;release_at=Vector2.INF;_open_mobilize()
  KEY_SPACE,KEY_ENTER:_play_selected()
  KEY_END:_request_end_turn()
  KEY_Q,KEY_E:_turn_target(1 if key==KEY_E else -1)
  KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
   var dx:=int(key==KEY_RIGHT)-int(key==KEY_LEFT)
   var dy:=int(key==KEY_DOWN)-int(key==KEY_UP)
   if _lamp_selected():_step_cell(dx,dy)
   else:_step_sea(dx,dy)
  KEY_F:
   _burn_card(selected if selected>=0 else hover)
  KEY_V:_clear_vortex()
  KEY_G:
   if _can_escort():_escort()
   elif rules.can_seal_gate():_seal_gate()
  KEY_H:_retain_hand(selected if selected>=0 else hover)
  KEY_T:_redraw_hand(selected if selected>=0 else hover)
  KEY_B:_open_wager()
  KEY_W:_whale_round()
  KEY_Z,KEY_X,KEY_C:_use_gadget([KEY_Z,KEY_X,KEY_C].find(key))
  KEY_U,KEY_J,KEY_K,KEY_L:_use_seal([KEY_U,KEY_J,KEY_K,KEY_L].find(key))
 if key>=KEY_1 and key<=KEY_9:_select_hand(key-KEY_1)
 if not click:return
 if SEAL_GATE.has_point(mouse_at) and rules.can_seal_gate():_seal_gate();return
 if WAGER.has_point(mouse_at):_open_wager();return
 if REDRAW.has_point(mouse_at):_redraw_hand(selected if selected>=0 else hover);return
 if END_TURN.has_point(mouse_at):_end_turn();return
 if BOOK.has_point(mouse_at):overlay="deck";return
 if BURN.has_point(mouse_at):
  _burn_card(selected if selected>=0 else hover)
  return
 if MORALE_HIT.has_point(_status_pointer(mouse_at)):_open_mobilize();return
 if PLAY_CARD.has_point(mouse_at) and _free_target_card():_play_selected();return
 if Rect2(875,361,65,17).has_point(mouse_at) and _has_whale():_whale_round();return
 for i in range(3):
  if _gadget_box(i).has_point(mouse_at):_use_gadget(i);return
 var cell:=_cell_at(mouse_at)
 if cell>=0 and _lamp_selected():
  lamp_cell=cell
  _lamp_action()
  return
 for i in range(4):
  if _stamp_box(i).has_point(_status_pointer(mouse_at)):_use_seal(i);return
 var location:=world.sea.hit(self,mouse_at)
 if Sea.inside(location):
  _aim_sea(location)
  if selected<0 and _can_escort():_escort()
  elif _free_target_card() or _area_selected():_act_card(selected,target)
  elif target>=0:
   if selected<0:
    intent_hover=target
    message="快开闸，大家都在！" if view_neutral(target) else "桅杆在风里作响，留神它的下一招。"
   _choose_target(target)
  elif rules.s.devices.has(location):message="草船沙沙作响，箭来得越多，回礼越多。" if rules.s.devices[location].id=="lay_straw" else "器物随波轻摇，正在守住这一程。"
  return
 var card:=_hand_at(mouse_at)
 if card>=0:
  var hand_card:Dictionary=rules.s.hand[card]
  var card_price:int=rules.card_cost(rules.s,hand_card)
  var block_reason:String=rules.unavailable_reason(hand_card)
  if card_price>int(rules.s.ap) or not block_reason.is_empty():
   message="更漏不足！需要 %d 点，当前剩余 %d 点"%[card_price,int(rules.s.ap)] if card_price>int(rules.s.ap) else block_reason
   juice.pulse("ap",Vector2(72,421))
   juice.impact(_drawn_hand_rect(card).get_center(),Juice.RED,6,26,-10)
   game.sound.cue("ui_pause",0.01,100,0.72,-1)
   return
  var now_ms:=Time.get_ticks_msec()
  var is_double_click:bool=(card==last_card_click_idx and now_ms-last_card_click_ms<=350)
  last_card_click_ms=now_ms
  last_card_click_idx=card
  if is_double_click and selected==card:
   last_card_click_idx=-1
   if _free_target_card():
    _play_selected()
    return
   if not _area_selected() and not _lamp_selected():
    var foes:Array[int]=[]
    for fi in range(rules.s.intent.size()):
     var foe:Dictionary=rules.s.intent[fi]
     if not view_neutral(fi) and int(foe.get("force",0))>0:foes.append(fi)
    if foes.size()==1:
     _act_card(selected,foes[0])
     return
   message="请点击海面上的敌船或目标格释放"
  elif selected!=card:
   _select_hand(card)
  press_at=mouse_at
  dragging=true
  juice.grip(mouse_at)
  game.sound.cue("paper_fold",0.01,90,0.94,-8)

func _has_whale() -> bool:
 return "egg_deepseek_whale" in rules.s.relics and rules.s.whale_charges>0

func _starter_key(key:int,pad:bool) -> void:
 if key==(JOY_BUTTON_LEFT_SHOULDER if pad else KEY_TAB):
  pact_focus=not pact_focus
  return
 var delta:=0
 if key in ([JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP] if pad else [KEY_LEFT,KEY_UP]):delta=-1
 if key in ([JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN] if pad else [KEY_RIGHT,KEY_DOWN]):delta=1
 var commit:bool=key==JOY_BUTTON_A if pad else key in [KEY_ENTER,KEY_SPACE]
 if not pad and key==KEY_ESCAPE:_toggle_menu();return
 var numeric:=key-KEY_1 if not pad and key>=KEY_1 and key<=KEY_6 else -1
 if pact_focus:
  pact_choice=posmod(pact_choice+delta,D.PACTS.size())
  if numeric>=0:pact_choice=numeric
  if commit or numeric>=0:rules.set_pact(D.PACTS.keys()[pact_choice])
 else:
  _route_focus_step("starter",delta)
  if numeric in range(4):_select_option(numeric)
  elif commit:_select_option(pad_choice)

func _graft_pick(index:int) -> void:
 if index<0 or index>=rules.s.cards.size():return
 if graft_donor<0:
  if not rules.Depth.graft(rules.s.cards[index]).is_empty():graft_donor=index
 elif rules.can_graft_target(graft_donor,index):graft_receiver=index

func _graft_confirm() -> void:
 if rules.graft_cards(graft_donor,graft_receiver):
  _back()
  game.sound.cue("chisel",0.03,100,1.08)

func _graft_return() -> void:
 if graft_receiver>=0:graft_receiver=-1
 elif graft_donor>=0:graft_donor=-1
 else:_back()

func _graft_key(key:int,pad:bool) -> void:
 if key==(JOY_BUTTON_B if pad else KEY_ESCAPE):_graft_return();return
 var confirm:bool=key==JOY_BUTTON_A if pad else key in [KEY_ENTER,KEY_SPACE]
 if graft_receiver>=0:
  if confirm:_graft_confirm()
  return
 if key==(JOY_BUTTON_Y if pad else KEY_TAB):
  graft_page=posmod(graft_page+1,maxi(1,ceili(rules.s.cards.size()/6.0)))
  graft_choice=0
 var count:=maxi(1,mini(6,rules.s.cards.size()-graft_page*6))
 if key in ([JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP] if pad else [KEY_LEFT,KEY_UP]):graft_choice=posmod(graft_choice-1,count)
 if key in ([JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN] if pad else [KEY_RIGHT,KEY_DOWN]):graft_choice=posmod(graft_choice+1,count)
 if confirm:_graft_pick(graft_page*6+graft_choice)
 if not pad and key in range(KEY_1,KEY_1+count):_graft_pick(graft_page*6+key-KEY_1)

func _graft_pointer(at:Vector2) -> void:
 if Rect2(684,365,139,24).has_point(at):_graft_return();return
 if graft_receiver>=0:
  if Rect2(391,349,178,32).has_point(at):_graft_confirm()
  return
 if Rect2(126,364,119,27).has_point(at):_graft_key(KEY_TAB,false);return
 for i in range(6):
  if RouteView.graft_box(i).has_point(at):_graft_pick(graft_page*6+i);return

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

func _world_point(at:Vector3) -> Vector2:
 return world.project(at)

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
 if selected<0 or selected>=rules.s.hand.size() or (not rules.requires_target(rules.s.hand[selected]) and not _area_selected()):return
 var lock:=_aim_target()
 if not dragging and lock<0 and not (_area_selected() and Sea.inside(sea_cursor)):return
 var at:=_drawn_hand_rect(selected).get_center()
 if dragging:at=_hand_rect(selected).get_center()
 var end:=world.sea.center(self,sea_cursor) if Sea.inside(sea_cursor) else (_row(lock).get_center() if lock>=0 else mouse_at)
 if at.distance_to(end)>19:juice.aimer(self,at,end,lock>=0 or (_area_selected() and Sea.inside(sea_cursor)))

func _card_timeline(before:Dictionary,card:Dictionary,index:int,r:Rect2,result:Dictionary,goal_index:int) -> void:
 if juice.silent:
  _sync_turn_phase()
  return
 turn_phase=TurnPhase.CARD_ANIM
 closure_caption=""
 juice.begin()
 frame_intents=before.intent.duplicate(true)
 display_intents=true
 shown_progress=float(before.progress)
 progress_goal=shown_progress
 charge_slots.clear()
 var impact_at:=_world_point(World.GATE)
 var fires:=P.removals(before.intent,rules.s.intent)
 var is_cannon:bool=card.id in ["arrow_slit","crossfire","sparks","anchor_up","deep_dive","lamp_wave","ash_field","dark_pact"] or card.effects.has("disperse") or card.id in ["ricochet","column_barrage","sniper","shotgun","cannon_chain","pierce_line"] or card.id in ["gate_cannon","salvo","burn_lamps","steal","horn_shot","powder_fuse","line_spear","iron_hawser"]
 if goal_index>=0 and goal_index<frame_intents.size() and (is_cannon or rules.requires_target(card)):
  impact_at=_row(goal_index).get_center()
 if Sea.inside(sea_cursor):impact_at=world.sea.center(self,sea_cursor)
 if r.get_center().distance_to(impact_at)<105:r.position=_hand_rect(index).position
 var tone:=Color(D.COLORS[card.school]).lightened(0.40)
 juice.flying_card={"card":card,"start":r.get_center(),"end":impact_at,"size":r.size,"duration":0.17,"tilt":juice.tilt,"index":index,"cost":result.cost}
 juice.queue(0.17,"card_land",{"at":impact_at,"color":tone,"school":card.school})
 var delay:=0.25
 var sea_end:=0.26
 if is_cannon:
  var area:Array=result.get("sea_area",[])
  var hits:Array=[]
  var splashes:Array=[]
  if card.id in ["ricochet","column_barrage","salvo","gate_cannon"] and not area.is_empty():
   for tile in area:
    var slot:=Sea.at(frame_intents,tile)
    var hit_index:=fires.find_custom(func(hit):return hit.slot==slot)
    # Multi-cell hulls receive one ship animation. The other impact still gets a splash.
    if hit_index>=0 and not fires[hit_index] in hits:hits.append(fires[hit_index])
    else:splashes.append(tile)
  else:hits.assign(fires)
  var sequence:=area if card.id=="ricochet" else []
  var interval:=0.09 if card.id=="ricochet" else 0.036
  for i in range(hits.size()):
   var hit:Dictionary=hits[i]
   hit.critical=card.get("enchant","")=="crit" or card.id=="deep_dive"
   var tile:Vector2i=frame_intents[hit.slot].sea_cell
   var step:=sequence.find(tile) if not sequence.is_empty() else i
   var gun_time:=0.065+maxi(0,step)*interval
   var previous:Vector2i=sequence[step-1] if step>0 and not sequence.is_empty() else Sea.NONE
   juice.queue(gun_time,"launch",{"tile":tile,"previous":previous})
   juice.queue(gun_time+Motion.SHOT_DURATION,"cannon_hit",hit)
   delay=maxf(delay,gun_time+Motion.SHOT_DURATION)
  for i in range(splashes.size()):
   var tile:Vector2i=splashes[i]
   var step:=sequence.find(tile) if not sequence.is_empty() else hits.size()+i
   var gun_time:=0.065+maxi(0,step)*interval
   var previous:Vector2i=sequence[step-1] if step>0 and not sequence.is_empty() else Sea.NONE
   juice.queue(gun_time,"launch",{"tile":tile,"previous":previous})
   juice.queue(gun_time+Motion.SHOT_DURATION,"splash_only",{"tile":tile})
   delay=maxf(delay,gun_time+Motion.SHOT_DURATION)
  sea_end=_queue_sea_events(result.get("sea_events",[]),maxf(0.26,delay))
  _queue_sinks(fires.filter(func(hit):return not hit in hits),sea_end)
 else:
  sea_end=_queue_sea_events(result.get("sea_events",[]),0.26)
  _queue_sinks(fires,sea_end)
 juice.queue(maxf(sea_end+0.09,delay+0.04),"sea_refresh")
 var beats:=P.card_beats(card,result)
 juice.beats(delay,beats)
 if int(result.progress)>=40 or P.major_retire(fires,rules.node.get("kind","")):
  juice.queue(delay+(beats.size()-1)*Juice.STEP,"grand",{"at":impact_at})
 if result.has("closure"):juice.queue(juice.span+0.08,"battle_close",{"type":result.closure})
 juice.queue(maxf(juice.span+0.12,delay+maxi(1,beats.size()-1)*Juice.STEP+0.22),"release")
 resolving=juice.span

func _queue_sea_events(items:Array,start:float) -> float:
 var next:=start
 for item in items:
  match item.kind:
   "push","advance":
    juice.queue(next,"sea_event",item)
    next+=0.09
   "blast":
    if item.get("visual","")=="mine":
     juice.queue(next,"mine_charge",item)
     next+=0.08
    juice.queue(next,"sea_event",item)
    next+=0.12
   "collision":
    juice.queue(next,"collision_approach",item)
    juice.queue(next+0.08,"sea_event",item)
    next+=0.15
   _:
    juice.queue(next,"sea_event",item)
    if item.kind=="reef": next+=0.09
 return next

func _queue_sinks(strikes:Array,at:float) -> void:
 for hit in strikes:
  if hit.retired and hit.id not in ["T09","T20","T40"]:
   juice.queue(at,"sink_slot",hit)
   at+=0.09

func _sink_slot(slot:int) -> void:
 if slot<0 or slot>=frame_intents.size() or frame_intents[slot].is_empty():return
 var slot_data:Dictionary=frame_intents[slot]
 var tile:Vector2i=slot_data.sea_cell
 var site:=world.sea.center(self,tile)
 if slot_data.id=="T35":
  world.climax(Vector2(-1,0.26),1.45)
  juice.flash_edge=1.0
  juice.flare(site,1.06)
  juice.queue(juice.time+0.09,"sink_second",{"tile":tile+Sea.RIGHT})
 var round_key:="%d:%d"%[rules.s.watch,rules.s.round]
 if kill_round!=round_key:
  kill_round=round_key
  kill_chain=0
 kill_chain+=1
 var chain:=kill_chain
 if chain>=2:
  world.add_shake(minf(0.7,chain*0.16))
  game.sound.cue("gate_slam",0.02,100,0.68,-7)
 game.sound.cue("chisel",0.01,130,[1.0,1.122,1.26,1.498,1.682][mini(4,chain-1)],-4)
 juice.popups.append({"text":"击沉！" if chain==1 else "连破 %d 艘！"%chain,"index":mini(4,chain),"age":0.0,"life":0.7})
 world.sea.retire(int(slot_data.serial))
 frame_intents[slot]={}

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
  _sync_turn_phase()
  return
 turn_phase=TurnPhase.ENEMY_ANIM
 frame_state=before.duplicate(true)
 frame_state.hand=[]
 closure_caption=""
 juice.begin()
 if rules.mode=="play":
  observed_opening=Vector2i(rules.route.floor if rules.route else int(rules.s.watch),int(rules.s.round))
 frame_intents=before.intent.duplicate(true)
 display_intents=true
 shown_lamp=float(before.lamp)
 shown_progress=float(before.progress)
 progress_goal=shown_progress
 charge_slots.clear()
 var sea_events:Array=settled.get("sea_events",[])
 var next:=_queue_sea_events(sea_events,0.05)
 if not sea_events.is_empty():next=maxf(0.35,next+0.02)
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
   juice.queue(next+0.06,"incoming_shot",data)
   juice.queue(next+0.13,"guard_hit",data)
   next+=0.15
 _queue_sinks(P.removals(before.intent,rules.s.intent),next)
 var chain:=P.round_beats(settled.get("beats",[]))
 juice.beats(next,chain)
 for i in range(chain.size()):
  if int(chain[i].get("gain",0))<40:continue
  juice.queue(next+i*Juice.STEP,"grand",{"at":_world_point(World.GATE)})
  break
 if int(settled.ship)>0:juice.queue(next,"boat")
 if settled.has("closure"):juice.queue(juice.span+0.08,"battle_close",{"type":settled.closure})
 juice.queue(maxf(juice.span+0.20,next+maxi(1,chain.size()-1)*Juice.STEP+0.28),"release")
 resolving=juice.span

func _play_fx(kind:String,data:Dictionary) -> void:
 var target_gate:=_world_point(World.GATE)
 match kind:
  "blast_flash":
   world.flash(Juice.FIRE,9.0*data.scale,world.sea.anchor(data.tile))
   juice.ring(world.sea.center(self,data.tile),Color.WHITE,18*data.scale,0.09,0.65)
  "blast_fire":
   var center:=world.sea.center(self,data.tile)
   juice.flare(center,data.scale)
   juice.flare(center+Vector2(-13,-6)*data.scale,0.43*data.scale)
   juice.flare(center+Vector2(14,4)*data.scale,0.38*data.scale)
  "blast_ring":world.water_ring(world.sea.anchor(data.tile),0.85*data.scale)
  "blast_debris":
   var at:=world.sea.center(self,data.tile)
   juice.impact(at,Color("a47a49"),12,136*data.scale,125)
   juice.impact(at,Juice.FIRE,18,154*data.scale,91)
   juice.impact(at,Juice.ICE,17,113*data.scale,105)
  "blast_smoke":juice.smoulder(world.sea.center(self,data.tile),Color("92765d"),33,13)
  "electric_aftershock":juice.electric_water(data.at)
  "card_land":
   juice.impact(data.at,data.color,19,105.0 if data.school==0 else 89.0,45)
   if data.school in [1,2]:
    world.bloom(1.05)
    juice.impact(target_gate,Juice.GOLD,29,104,-185)
    juice.ring(target_gate+Vector2(0,58),Juice.GOLD,85,0.67,0.31)
    game.sound.cue("on" if data.school==2 else "gas_ignite",0.015,100,1.12,-4)
  "launch":
   var tile:Vector2i=data.tile
   var previous:Vector2i=data.previous
   var muzzle:=world.sea.muzzle(tile.y)
   if Sea.inside(previous):muzzle=world.sea.anchor(previous)+Vector3.UP*0.28
   var origin:=_world_point(muzzle)
   if Sea.inside(previous):world.flash(Juice.FIRE,10.0,muzzle)
   else:world.muzzle_flash(tile.y)
   juice.smoulder(origin,Color("e1ded0"),19,13)
   juice.impact(origin,Juice.FIRE,26,87,63)
   juice.ring(origin,Juice.FIRE,29,0.18,0.75)
   world.sea.fire(tile,muzzle)
   game.sound.cue("gate_slam",0.025,70,1.10,1.0)
  "cannon_hit":
   if data.slot>=frame_intents.size() or frame_intents[data.slot].is_empty():return
   var foe:Dictionary=frame_intents[data.slot]
   var tile:Vector2i=foe.sea_cell
   var at:=world.sea.center(self,tile)
   _layered_explosion(tile,0.91)
   juice.ring(at,Color("fff7e7"),24,0.13,0.66)
   var dealt:=maxi(0,int(foe.force)-int(data.force))
   if dealt>0:juice.popups.append({"text":"驱离 −%d"%dealt,"index":mini(4,dealt/5),"age":0.0,"life":0.65,"final":dealt>=20,"critical":data.get("critical",false)})
   world.water_ring(world.sea.anchor(tile),0.85)
   juice.hit_stop=Motion.HIT_PAUSE
   world.add_shake(0.48)
   world.sea.knock(int(foe.serial),Vector3.LEFT)
   game.sound.cue("boat_crash",0.025,92,1.31,2.0)
   if foe.get("armor",0)>0 and data.after.get("armor",0)==0:juice.impact(at,Color("b5c5cd"),21,90,52)
   if data.retired:_sink_slot(data.slot)
   else:frame_intents[data.slot].merge({"force":data.force,"armor":data.armor},true)
  "sink_slot":_sink_slot(data.slot)
  "sink_second":
   juice.flare(world.sea.center(self,data.tile),1.16)
   juice.impact(world.sea.center(self,data.tile),Juice.FIRE,36,148,95)
   game.sound.cue("boat_crash",0.025,110,0.84,2.0)
  "mine_charge":
   world.sea.arm_mine(data.cell)
   juice.ring(world.sea.center(self,data.cell),Juice.RED,17,0.14,0.59)
  "collision_approach":
   var slot:=Sea.at(frame_intents,data.from)
   if slot>=0:
    var direction:=world.sea.anchor(data.cell)-world.sea.anchor(data.from)
    world.sea.lunge(int(frame_intents[slot].serial),direction)
  "straw_land":
   var site:=world.sea.center(self,data.cell)
   world.sea.stick_arrow(data.cell)
   juice.impact(site,Juice.GOLD,14,52,92)
   juice.flight(site,Vector2(88,397),0.39,Juice.GOLD,9)
  "splash_only":
   juice.flare(world.sea.center(self,data.tile),0.61)
  "raft_land":
   var site:=world.sea.center(self,data.cell)
   juice.ring(site,Juice.GOLD,30,0.56,0.54)
   juice.impact(site,Juice.GOLD,22,79,-34)
  "charge":
   if data.slot>=0 and data.slot<frame_intents.size() and not frame_intents[data.slot].is_empty():
    charge_slots[data.slot]=juice.time
    var foe:Dictionary=frame_intents[data.slot]
    if foe.sea_cell.x==Sea.GATE_COL:
     world.sea.lunge(int(foe.serial),Vector3.RIGHT*0.95)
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
   if int(data.get("slot",-1))>=0 and data.slot<frame_intents.size() and not frame_intents[data.slot].is_empty():
    var attacker:Dictionary=frame_intents[data.slot]
    world.sea.knock(int(attacker.serial),Vector3.LEFT)
    juice.hit_stop=Motion.HIT_PAUSE
   if data.get("storm",false) and not Sea.inside(rules.s.get("lightning_cell",Sea.NONE)):world.lightning()
   if float(data.blocked)>0.0:
    world.block()
    juice.ring(target_gate,Juice.ICE,104,0.72)
    juice.ring(target_gate,Color("d7f7ff"),85,0.58,0.71)
    juice.impact(target_gate,Juice.ICE,43,140,107)
    var wake:=_world_point(World.WATERLINE)
    for i in range(5):
     juice.ring(wake,Color("8ce8f6"),34.0+float(i)*22.0,0.89,0.18,0.13+float(i)*0.037)
    game.sound.cue("gate_lift",0.015,120,1.32,-1)
   if float(data.loss)>0.0:
    var whole:=ceili(float(data.loss)-0.00001)
    shown_lamp=maxf(0.0,shown_lamp-float(data.loss))
    juice.vignette=1.0
    juice.lamp_loss=whole
    juice.popups.append({"text":"城灯 −%d"%whole,"index":mini(4,whole/3),"age":0.0,"life":0.72,"final":whole>=8})
    juice.impact(Vector2(27,83),Juice.FIRE,18,38,65)
    world.wound()
    var report:Dictionary=data.get("crisis",{})
    if not report.is_empty():
     crisis_queue.append(report)
     if report.get("seal",-1)>=0 and not frame_state.is_empty() and report.seal not in frame_state.ruined_seals:frame_state.ruined_seals.append(report.seal)
    game.sound.cue("sack_thud",0.02,140,0.72,1.5)
    game.sound.cue("off",0.01,90,0.92,2.0)
  "beat":_beat(data)
  "grand":_grand_burst(data.at)
  "sea_event":_sea_effect(data)
  "sea_refresh":frame_intents=rules.s.intent.duplicate(true)
  "boat":
   world.send_boat()
   game.sound.cue("splash",0.025,150,0.92,-4)
  "battle_close":
   closure_caption="海面肃清 · 民船齐渡" if data.type=="cleared" else "民船入闸 · 落闸收官"
   closure_started=juice.time
   game.sound.cue("teammate_impact_stinger",0.0,400,1.0,1.0)
   world.send_boat()
   if data.type=="evacuated":juice.queue(juice.time+0.35,"seafront_seal")
   else:
    world.muzzle_flash(1)
    game.sound.cue("gate_slam",0.02,120,1.07,-6)
   juice.queue(juice.time+Motion.CLOSURE_DURATION,"seafront_close_end")
   _grand_burst(_world_point(World.WATERLINE))
  "seafront_seal":world.seal_gate()
  "seafront_close_end":
   if rules.mode!="ending":world.open_gate()
  "release":
   if shown_lamp>=0:game.sound.cue("crisis_clapper",0.02,170,0.95,-5)

func _beat(data:Dictionary) -> void:
 var source:String=data.kind
 if source=="first_sink":
  if not juice.silent:
   first_sink_left=FIRST_SINK_SECONDS
   juice.impact(Vector2(480,171),Juice.GOLD,16,81,-31)
   game.sound.cue("future_chime",0.0,140,1.34,-1.0)
  return
 if source=="wave":
  combo_banner=data.text
  combo_left=1.4
  game.sound.cue("horn",0.02,220,1.0)
  return
 if source=="combo":
  combo_banner=data.text
  combo_left=1.35
  var third:bool=data.text.begins_with("连沉 ×3")
  game.sound.cue("future_chime",0,44,1.42 if third else 1.16,0)
  if third:world.phase_shift(false)
  else:combo_second_left=1.5
  return
 var point:Vector2={"relic":Vector2(589,69),"stele":Vector2(151,319),"pattern":_lamp_box(5).get_center(),"morale":Vector2(39,186),"enchant":Vector2(480,236),"boat":Vector2(367,30),"base":Vector2(367,30),"total":Vector2(367,30)}.get(source,Vector2(480,180))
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
  juice.flash_edge=0.86
  juice.ring(Vector2(480,263),Juice.GOLD,115,0.60,0.58)
 elif source=="detonation":
  juice.impact(Vector2(500,265),Juice.GOLD,45,158,-47)
  world.phase_shift(false)

func _grand_burst(at:Vector2) -> void:
 if juice.silent:return
 juice.impact(at,Juice.GOLD,80,365,70)
 juice.ring(at,Juice.GOLD,139,0.69,0.82)
 world.add_shake(0.67)
 world.bloom(1.4)
 game.sound.cue("gate_slam",0,260,0.63,-1)
 game.sound.cue("crisis_clapper",0,210,0.76,-4)


func _use_seal(index:int) -> void:
 if index in rules.s.ruined_seals:
  message=D.STAMPS[index]+"的印章已损毁，可在休整点抢修。";return
 var before:=rules.s.duplicate(true)
 if rules.stamp(index,target):_ambient_beats(before)

func _burn_card(index:int) -> void:
 var before:=rules.s.duplicate(true)
 if rules.burn(index):
  _select_hand(-1)
  _ambient_beats(before)

func _clear_vortex() -> void:
 var before:=rules.s.duplicate(true)
 if rules.clear_vortex():_ambient_beats(before)

func _ambient_beats(before:Dictionary) -> void:
 var beats:=P.round_beats(rules.s.effects_log)
 rules.s.effects_log=[]
 if juice.silent:
  _sync_turn_phase()
  return
 var closure:String=rules.s.get("closure","")
 var strikes:=P.removals(before.intent,rules.s.intent)
 if beats.is_empty() and closure.is_empty() and strikes.is_empty():return
 turn_phase=TurnPhase.CARD_ANIM
 display_intents=true
 frame_intents=before.intent
 juice.begin()
 _queue_sinks(strikes,0.12)
 juice.beats(0.05,beats)
 if not closure.is_empty():juice.queue(juice.span+0.13,"battle_close",{"type":closure})
 juice.queue(juice.span+0.28,"release")

func _drop_at_pointer() -> void:
 release_at=_drawn_hand_rect(selected).get_center() if selected>=0 else juice.held_at
 dragging=false
 if mouse_at.distance_to(press_at)<10:
  release_at=Vector2.INF
  return
 var cell:=_cell_at(mouse_at)
 if cell>=0 and _lamp_selected():
  lamp_cell=cell
  _lamp_action()
 else:
  var location:=world.sea.hit(self,mouse_at)
  if Sea.inside(location):
   _aim_sea(location)
   if tutorial!=null and tutorial.step==1:_play_selected()
   elif _free_target_card() or _area_selected():_act_card(selected,target)
   elif target>=0:_choose_target(target)
  elif BANK.has_point(mouse_at) and not _area_selected():_play_selected()
  elif _free_target_card() and mouse_at.y<410.0:_play_selected()
  else:_select_hand(-1)
 release_at=Vector2.INF

func view_neutral(slot:int) -> bool:
 return slot>=0 and slot<rules.s.intent.size() and (rules.s.intent[slot].id in ["T09","T20","T40"] or rules.s.intent[slot].get("disguised",false))


func begin_tutorial() -> void:
 if juice.silent or tutorial!=null:return
 tutorial_offer=false
 tutorial_return=rules
 tutorial_clock=run_seconds
 tutorial_overlay=overlay
 tutorial=Tutorial.new()
 guide_enabled=false
 guide_step=-1
 intro_left=0.0
 overlay=""
 _tutorial_board()

func _tutorial_board() -> void:
 juice.begin()
 turn_phase=TurnPhase.PLAYER_INPUT
 display_intents=false
 shown_lamp=-1
 rules=tutorial.make_board()
 _cancel_aim()
 target=-1
 frame_state={}
 frame_intents=[]
 message=""
 preview_data={}

func _leave_tutorial(skipped:bool) -> void:
 tutorial_offer=false
 guide_enabled=false
 guide_step=-1
 game.mark_nw_guide_done()
 if tutorial==null:return
 if skipped:tutorial.skip()
 juice.begin()
 turn_phase=TurnPhase.PLAYER_INPUT
 display_intents=false
 shown_lamp=-1
 rules=tutorial_return
 tutorial_return=null
 run_seconds=tutorial_clock
 tutorial=null
 tutorial_wait=0.0
 overlay=tutorial_overlay if tutorial_overlay!="menu" else ""
 _cancel_aim()
 frame_state={}
 frame_intents=[]
 preview_data={}

func _draw_tutorial_offer() -> void:
 _lacquer(Rect2(218,140,524,185),false,PAPER)
 text("水门演练 · 四步实操",Vector2(243,177),23,PAPER)
 text("亲手击退敌舰、护城与落闸，约一分钟。",Vector2(243,197),12,PAPER)
 _lacquer(TUTORIAL_YES,true,ACCENT)
 text("1  先打一分钟实战教学（推荐）",TUTORIAL_YES.position+Vector2(14,28),17,PAPER)
 _lacquer(TUTORIAL_NO,false,PAPER)
 text("2  直接开战",TUTORIAL_NO.position+Vector2(14,26),15,PAPER)
 _draw_skip_tutorial()

func _draw_skip_tutorial() -> void:
 _lacquer(TUTORIAL_SKIP,false,PAPER)
 text("跳过教程 · Esc",TUTORIAL_SKIP.position+Vector2(13,17),12,PAPER)

func _draw_tutorial_hints() -> void:
 _draw_skip_tutorial()
 var rect:=Rect2(244,59,467,44)
 _lacquer(rect,false,ACCENT)
 text("水门演练  %d / 4    %s"%[tutorial.step+1,Tutorial.TITLES[tutorial.step]],rect.position+Vector2(11,19),14,ACCENT)
 _fit(Tutorial.COPY[tutorial.step],rect.position+Vector2(11,38),445,11,PAPER)
 if tutorial_wait>0.0:return
 if tutorial.step<3 and not rules.s.hand.is_empty():draw_rect(_drawn_hand_rect(0).grow(4),ACCENT,false,2.0)
 if tutorial.step==1:draw_rect(Rect2(6,188,151,48),ACCENT,false,2.0)
 if tutorial.step in [0,2]:
  var cell:=Vector2i(2,1) if tutorial.step==0 else Tutorial.TARGET
  world.sea._ink_cell(self,world.sea.polygon(self,cell),world.sea.center(self,cell),ACCENT,true,true)
 if tutorial.step==3:draw_rect(SEAL_GATE.grow(3),ACCENT,false,2.0)
