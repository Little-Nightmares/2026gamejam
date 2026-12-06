extends Node
const Save=preload("res://scripts/ancient/save_state.gd")
const Catalog=preload("res://scripts/ancient/catalog.gd")
const Level=preload("res://scripts/ancient/level.gd")
const Story=preload("res://scripts/ancient/story.gd")
const Journey=preload("res://scripts/ancient/journey.gd")
const JourneyVisuals=preload("res://scripts/ancient/journey_visuals.gd")
const CitizenMotion=preload("res://scripts/world/city_life.gd")
const BoatMooringGame=preload("res://scripts/ancient/minigames/boat_mooring_game.gd")
const PuzzleStage=preload("res://scripts/ancient/ancient_puzzle_stage.gd")
const ModernPuzzleData=preload("res://scripts/ancient/modern_puzzle_data.gd")
const FuturePuzzleData=preload("res://scripts/ancient/future_puzzle_data.gd")
const FuturePower=preload("res://scripts/ancient/future_power_stage.gd")
const FutureQuiet=preload("res://scripts/ancient/future_quiet_stage.gd")
const FutureEcho=preload("res://scripts/ancient/future_echo_stage.gd")
const Manifest=preload("res://scripts/ancient/ferry_manifest_board.gd")
const Investigation=preload("res://scripts/ancient/watergate_investigation.gd")
const Journal=preload("res://scripts/ancient/journal_panel.gd")
const Satchel=preload("res://scripts/ancient/satchel_panel.gd")
const RiverShop=preload("res://scripts/ancient/river_shop_panel.gd")
const Life=preload("res://scripts/ancient/life_loop.gd")
const WatchStage=preload("res://scripts/ancient/night_watch/nw_stage.gd")
const WatchStore=preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const WatchWorld=preload("res://scripts/ancient/night_watch/nw_world.gd")
const EraEchoes=preload("res://scripts/ancient/three_era_echoes.gd")
const AFTERMATH_SMOKE=preload("res://art/cosart/night_watch_bay/enemy_smoke.png")
var watch_stage:WatchStage
var watch_return:Callable
var watch_checkpoint
const GIFT_LOCATIONS:={"ancient":[["axiu","market","Axiu"],["zhou","rope","Zhou"],["shen","guard","Shen"]],"workshop":[["anan","bamboo","Anan"]]}
const Escort=preload("res://scripts/ancient/ancient_escort.gd")
const Cosart=preload("res://scripts/world/cosart_kit.gd")
const CHAPTER_TITLES={
 "road":["永昌刻痕","水门将启 · 早船未开"],
 "ancient":["第一幕 · 嘉靖水门","灯火初上 · 潮声暗涌"],
 "modern":["第二幕 · 最后一渡","老埠将迁 · 灯火相聚"],
 "future":["第三幕 · 河岸未完","百年灯火 · 余音尚在"],
}
enum Mode { EXPLORE,DIALOGUE,ACTIVITY,TRANSITION,PAUSE }
var mode=Mode.EXPLORE
var startup_mode="continue"
# The title shell can hand its already opaque ink to the first chapter card.
var startup_intro_managed := false
var road_opened:=false
var road_shot_age:=-1.0
var road_walk_time:=-1.0
var state=Save.new()
var level:Level
var gate_closing=false
var preview
var pages:Array=[]
var page_index=0
var dialogue_done:Callable
var bubble_pages:Array=[]
var bubble_index=0
var bubble_time=0.0
var bubble_done:Callable
var current_action: String=""
var puzzle: RefCounted
var puzzle_back_to_journal:=false
var escort: RefCounted
var journal_button: Button
var satchel_button: Button
var gift_button: Button
var deduction_before := false
var mooring: BoatMooringGame
var follower_x=180.0
var followers:Array=[]
var escort_distance:=0.0
var escort_direction:=1.0
var save_pending=false
var names_visible=true
var bubble_at=0.0
var bubble_height:=2.35
var display_names:Array=[]
var source:Dictionary
var journey=Journey.new(self)
var journey_visuals=JourneyVisuals.new(self)
var gaze_active=false
var playing_river_recording=false
var debug_panel:PanelContainer
var chapter_intro_running := false
var dialogue_actor: Node3D
var _talk_tween: Tween
var _talk_base := Vector3.ONE
var gate_impact_remaining := 0.0
var _road_echo_played := false
var _crisis_thunder_timer := 3.2
var _last_objective_toast := ""
const GUIDE_RANGE := 10.5
const NEAR_RANGE := 2.0
var ambient_cooldown := 0.0
var ambient_bubble := false
# Reuse short excerpts from the approved script; never advance a quest here.
const AMBIENT_LINES={
 "ancient":[[1325,1,"market",0],[4450,1,"daily.guard",0]],
 "modern":[[340,1,"modern.pier",2],[1030,1,"modern.market",1],[2100,1,"modern.community",2]],
 "future":[[488,2,"future.restaurant",4],[690,2,"future.street",2]],
}
@onready var player=$Viewport/Player
@onready var renderer=$Renderer
@onready var hud=$HUDLayer/HUD
@onready var sound=$Audio
func _ready() -> void:
 configure_inputs()
 journal_button=Button.new()
 journal_button.text="J · 刻痕簿"
 journal_button.add_theme_font_size_override("font_size",14)
 hud.add_child(journal_button)
 journal_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 journal_button.offset_left=-150
 journal_button.offset_right=-23
 journal_button.offset_top=-44
 journal_button.offset_bottom=-12
 journal_button.focus_mode=Control.FOCUS_NONE
 journal_button.pressed.connect(open_journal)
 satchel_button=life_button("I · 行囊",-282,-157,-44,open_satchel)
 gift_button=life_button("G · 顺手赠礼",-282,-23,-82,open_gift)

 hud.voice_blip.connect(sound.blip)
 hud.ui_cue_requested.connect(sound.cue)
 journey.setup()
 source=JSON.parse_string(FileAccess.get_file_as_string("res://data/ancient/story.json"))
 renderer.setup($Viewport,$Reflection,player,$Presentation/World)
 player.use_riverbank_visuals(true);player.hide();player.footstep.connect(sound.footstep);player.footstep.connect(renderer.spawn_footstep)
 if startup_mode=="watch":
  watch_checkpoint=Save.new()
  watch_checkpoint.path=state.path
  watch_checkpoint.load_save()
  state.load_save()
  state.map_id="ancient"
  state.floor_id=1
  state.x=4180.0
  state.step=10
  state.facts["alarm"]=true
  state.facts["gate_closed"]=false
  state.facts["chapter.seen.ancient"]=true
 elif startup_mode!="new":state.load_save()
 if not load_level(state.map_id,"entry",state.x,Callable(),state.floor_id):
  var checkpoint_path=state.path
  state=Save.new();state.path=checkpoint_path
  if not load_level(state.map_id,"entry",state.x):
   set_process(false)
   hud.notify("无法载入旅程场景。")
  else:
   save_pending=false
   hud.notify("检查点场景无法载入，已回到官道。")
 _build_debug_teleport()
 if startup_mode=="new" and not startup_intro_managed:begin_road_opening()

func life_button(label:String,left:float,right:float,top:float,action:Callable) -> Button:
 var button:=Button.new()
 button.text=label
 button.focus_mode=Control.FOCUS_NONE
 button.add_theme_font_size_override("font_size",14)
 hud.add_child(button)
 button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 button.offset_left=left
 button.offset_right=right
 button.offset_top=top
 button.offset_bottom=top+32.0
 button.pressed.connect(action)
 button.hide()
 return button

func _build_debug_teleport() -> void:
 debug_panel=PanelContainer.new()
 debug_panel.name="DebugTeleportPanel"
 debug_panel.visible=false
 debug_panel.anchor_left=1.0;debug_panel.anchor_right=1.0;debug_panel.anchor_top=0.0;debug_panel.anchor_bottom=0.0
 debug_panel.offset_left=-360.0;debug_panel.offset_right=-12.0;debug_panel.offset_top=12.0;debug_panel.offset_bottom=116.0
 var style:=StyleBoxFlat.new()
 style.bg_color=Color(0.06,0.08,0.11,0.88)
 style.border_color=Color(0.75,0.65,0.45,0.65)
 style.set_border_width_all(1)
 style.set_corner_radius_all(4)
 style.set_content_margin_all(8)
 debug_panel.add_theme_stylebox_override("panel",style)
 var col:=VBoxContainer.new()
 col.add_theme_constant_override("separation",5)
 debug_panel.add_child(col)
 var title:=Label.new()
 title.text="调试传送 (F9 隐藏)"
 title.add_theme_font_size_override("font_size",12)
 title.add_theme_color_override("font_color",Color("e6d09c"))
 col.add_child(title)
 var row1:=HFlowContainer.new()
 row1.add_theme_constant_override("h_separation",4);row1.add_theme_constant_override("v_separation",4)
 col.add_child(row1)
 for item in [["官道","road",0],["古代","ancient",2],["工坊","workshop",3],["后巷","alley",6],["低埠头","dock",6],["现代","modern",17],["甲板","ferry_deck",21],["未来","future",25]]:
  var btn:=Button.new()
  btn.text=str(item[0])
  btn.focus_mode=Control.FOCUS_NONE
  btn.add_theme_font_size_override("font_size",11)
  var map_id:String=str(item[1])
  var step_val:int=int(item[2])
  btn.pressed.connect(func():
   if is_instance_valid(preview):toggle_preview()
   hud.close_dialogue();mode=Mode.EXPLORE;player.controllable=true
   state.step=step_val
   load_level(map_id,"entry",-1,Callable(),1)
   hud.notify("已传送至：%s"%str(item[0]))
  )
  row1.add_child(btn)
 var row2:=HBoxContainer.new()
 row2.add_theme_constant_override("separation",4)
 col.add_child(row2)
 for j in [["西段",0.12],["中段",0.50],["东段",0.86]]:
  var jb:=Button.new()
  jb.text=str(j[0]);jb.focus_mode=Control.FOCUS_NONE;jb.add_theme_font_size_override("font_size",11)
  var ratio:float=float(j[1])
  jb.pressed.connect(func():
   if is_instance_valid(level):
    place_player(level.width*ratio,state.floor_id)
  )
  row2.add_child(jb)
 for fl in [1,2,3]:
  var fb:=Button.new()
  fb.text="%dF"%fl;fb.focus_mode=Control.FOCUS_NONE;fb.add_theme_font_size_override("font_size",11)
  var floor_num:int=fl
  fb.pressed.connect(func():
   if is_instance_valid(level) and state.map_id in [Journey.MODERN,Journey.FUTURE]:
    place_player(state.x,floor_num)
  )
  row2.add_child(fb)
 var replay_row:=HFlowContainer.new()
 col.add_child(replay_row)
 for id in CHAPTER_TITLES:
  var replay:=Button.new()
  replay.text="重播片头 · "+str({"road":"序章","ancient":"古代","modern":"现代","future":"未来"}[id])
  replay.focus_mode=Control.FOCUS_NONE
  replay.add_theme_font_size_override("font_size",11)
  replay.pressed.connect(replay_chapter_intro.bind(id))
  replay_row.add_child(replay)
 $HUDLayer.add_child(debug_panel)

func replay_chapter_intro(id:String) -> void:
 if mode!=Mode.EXPLORE or not CHAPTER_TITLES.has(id):return
 mode=Mode.TRANSITION
 player.controllable=false
 play_chapter_intro(id,true)

func play_chapter_intro(id:String,replay:bool=false,covered:bool=false,transition_line:="") -> void:
 if chapter_intro_running:return
 if not CHAPTER_TITLES.has(id) or (not replay and state.facts.get("chapter.seen."+id,false)):return
 chapter_intro_running=true
 mode=Mode.TRANSITION
 player.controllable=false
 if is_instance_valid(debug_panel):debug_panel.hide()
 hud.close_dialogue();hud.hide_bubble();hud.prompt.text=""
 if not covered:await hud.cover_with_ink()
 sound.chapter_note()
 await hud.show_chapter_title(CHAPTER_TITLES[id][0],transition_line if not transition_line.is_empty() else CHAPTER_TITLES[id][1])
 # Fade the title concurrently with the existing photographed ink reveal.
 hud.fade_chapter_title()
 await hud.reveal_from_ink()
 if hud.title_active:
  while hud.title_active:await get_tree().process_frame
 if not replay:
  state.facts["chapter.seen."+id]=true
  save_pending=true
 hud.clear_chapter_skip()
 chapter_intro_running=false
 if not covered:
  mode=Mode.EXPLORE
  player.controllable=true

func _input(event:InputEvent) -> void:
 var opening_press:=event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton)
 if opening_press and road_shot_age>=0.0:end_road_shot()
 if opening_press and chapter_intro_running and state.map_id in ["road","ancient"]:
  hud.skip_chapter_opening()
 if is_instance_valid(watch_stage) and event is InputEventJoypadButton:
  watch_stage.input(event)
  get_viewport().set_input_as_handled()
  return
 if mode==Mode.TRANSITION:
  if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
   get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F9:
  if is_instance_valid(debug_panel):
   debug_panel.visible=not debug_panel.visible
   get_viewport().set_input_as_handled()

func configure_inputs() -> void:
 var bindings={"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"ancient_interact":[KEY_E]}
 for action in bindings:
  if not InputMap.has_action(action):InputMap.add_action(action)
  for code in bindings[action]:
   var event=InputEventKey.new();event.physical_keycode=code
   if not InputMap.action_has_event(action,event):InputMap.action_add_event(action,event)
func travel(id:String,spawn:String="entry",on_arrival:Callable=Callable(),after_reveal:Callable=Callable(),transition_line:="") -> bool:
 if mode==Mode.TRANSITION:return false
 mode=Mode.TRANSITION
 player.controllable=false
 hud.close_dialogue()
 hud.hide_bubble()
 hud.prompt.text=""
 await hud.cover_with_ink()
 var loaded=load_level(id,spawn,-1,on_arrival)
 # Keep both views behind opaque ink for their first rendered frame.
 await get_tree().process_frame
 await get_tree().process_frame
 if loaded and CHAPTER_TITLES.has(id) and not state.facts.get("chapter.seen."+id,false):
  await play_chapter_intro(id,false,true,transition_line)
 else:
  await hud.reveal_from_ink()
 mode=Mode.EXPLORE
 player.controllable=true
 if loaded:
  if after_reveal.is_valid():after_reveal.call()
  if not transition_line.is_empty():hud.notify(transition_line)
 else:
  hud.notify("无法前往该处，仍留在原地。")
 return loaded

func load_level(id:String,spawn:String="entry",exact_x:float=-1,on_arrival:Callable=Callable(),saved_floor:int=1) -> bool:
 if not Catalog.MAPS.has(id):return false
 var path=Catalog.MAPS[id].scene
 if not ResourceLoader.exists(path,"PackedScene"):return false
 var packed=load(path) as PackedScene
 if packed==null:return false
 var next=packed.instantiate()
 if next==null:return false
 if not next is Level or next.get_node_or_null("Landmarks")==null:
  next.free()
  return false
 journey.author(next)
 if id=="ancient":journey.mark(next,"ancient.night_watch",4135,1,"五更守城 · 水门值夜")
 if id=="ancient":journey.mark(next,"ancient.shop",1616,1,"永昌杂货与船具铺")
 if id=="workshop":journey.mark(next,"workshop.rubbing",307,1,"门柱 · 提灯勘察")
 if id=="ancient":journey.mark(next,"guard.rubbing",3268,1,"值房墙角 · 提灯勘察")
 var entry=next.marker(spawn)
 if exact_x<0 and entry==null:
  next.free()
  return false
 if on_arrival.is_valid():on_arrival.call()
 stage_speaker("")
 gate_closing=false
 gate_impact_remaining=0.0
 ambient_bubble=false
 bubble_pages.clear();bubble_done=Callable();hud.hide_bubble(true)
 hud.clear_world_guides()
 hud.clear_opening_landmark()
 for name_label in display_names:name_label.queue_free()
 display_names.clear();followers.clear()
 if is_instance_valid(level):
  if puzzle:
   puzzle.cancel();puzzle=null;current_action="";puzzle_back_to_journal=false
  if escort:
   escort.close();escort=null
  if mooring:
   mooring.cancel()
   mooring=null
  var bamboo=level.get_node_or_null("Mechanics/FishLantern")
  if bamboo:bamboo.cancel()
  $Viewport.remove_child(level);level.queue_free()
 level=next;$Viewport.add_child(level)
 level.prepare_visual_edges()
 level.prepare_riverfront()
 state.map_id=id
 var x=level.spawn_x(spawn) if exact_x<0 else exact_x
 var floor_id=journey.floor_at(id,entry) if exact_x<0 else saved_floor
 place_player(x,floor_id)
 player.set_lantern_available(id in ["road","ancient","alley","dock"])
 if id in [Journey.MODERN,Journey.FUTURE,Journey.FERRY]:
  player.lantern_requested=false
 journey.activities.enter_map(level)
 renderer.enter(level)
 sound.set_scene(id)
 journey_visuals.enter(level)
 journey_visuals.frame(0.0)
 if id=="alley":refresh_alley_props()
 for actor in level.find_children("*","MeshInstance3D",true,false):
  if not actor.has_meta("display_name"):continue
  var raw_name=str(actor.get_meta("display_name","")).replace("〔占位〕","").strip_edges()
  var label=Label.new();label.text=raw_name;label.add_theme_font_size_override("font_size",12);label.add_theme_color_override("font_color",Color(0.92,0.88,0.80,0.92));label.add_theme_color_override("font_shadow_color",Color(0.02,0.03,0.04,0.88));label.add_theme_constant_override("shadow_offset_x",1);label.add_theme_constant_override("shadow_offset_y",2);hud.add_child(label);label.set_meta("actor",actor);display_names.append(label)
 if id=="workshop":
  var bamboo=level.get_node("Mechanics/FishLantern")
  bamboo.completed.connect(bamboo_finished)
  bamboo.apply_trace(state.ancient_trace("bamboo_frame",{}))
 if id=="ancient":
  var line=level.get_node("Mechanics/MooringRope")
  var mooring_trace:Dictionary=state.ancient_trace("boat_mooring",{})
  if not mooring_trace.is_empty() or state.facts.get("rope",false):
   BoatMooringGame.restore(line,mooring_trace,line.boat.transform)
 if id=="ancient" and state.results.has("boats"):
  for i in range(2):level.get_node("Mechanics/RescueBoat"+str(i)).position.x=float(state.results.boats[i])
 if id=="ancient":update_gate(0.0)
 if id=="ancient":
  if int(state.ancient_trace("night_watch",{}).get("wins",0))>0:WatchWorld.lantern_row(level,6)
  refresh_watch_aftermath()
 if state.step==8 and id in ["alley","dock"]:
  follower_x=float(state.results.get("follower_x",x-70))
  escort_distance=0.0
  escort_direction=1.0
  escort=Escort.new(self)
  for i in range(2):
   var child:bool=id=="alley" and i==0
   var asset:="chr_a03_anan" if child else "chr_npc_citizens"
   var idle:="idle" if child else ("ancient_market_neighbour_idle_dye_02" if i==0 else "ancient_market_neighbour_idle_dye_03")
   var move:="run_after_light" if child else idle.replace("_idle","_move")
   var height:=1.76 if id=="alley" else 2.02
   var person:=Cosart.npc(level,"EscortCitizen%d"%i,asset,idle,Vector3((follower_x-i*45)/40,0,0.03-0.28*i),"",height)
   var base:="res://art/cosart/".path_join(asset)
   person.set_meta("escort_gait",CitizenMotion.prepare_gait(person,base.path_join(idle+".png"),base.path_join(move+".png")))
   followers.append(person)
   var label=Label.new();label.text=(["阿囡","邻居娃"] if id=="alley" else ["低埠头老人","街坊"])[i];label.add_theme_font_size_override("font_size",12);label.add_theme_color_override("font_color",Color(0.92,0.88,0.80,0.92));label.add_theme_color_override("font_shadow_color",Color(0.02,0.03,0.04,0.88));label.add_theme_constant_override("shadow_offset_x",1);label.add_theme_constant_override("shadow_offset_y",2);hud.add_child(label);label.set_meta("actor",person);display_names.append(label)
 hud.close_dialogue()
 sound.set_indoors(level.interior)
 save_pending=true
 if CHAPTER_TITLES.has(id) and not state.facts.get("chapter.seen."+id,false) and mode!=Mode.TRANSITION:
  if hud.instant_narrative or id=="road":
   state.facts["chapter.seen."+id]=true
  else:
   mode=Mode.TRANSITION
   player.controllable=false
   if startup_intro_managed:
    startup_intro_managed=false
   else:
    play_chapter_intro.call_deferred(id)
 return true
func place_player(x:float,floor_id:int) -> void:
 var height:=journey.height(state.map_id,floor_id,x)
 var span:=level.walking_span(floor_id,x)
 if state.map_id in [Journey.MODERN,Journey.FERRY,Journey.FUTURE]:
  level.set_walking_floor(height,span)
 # Edge checkpoints can be at the collision wall itself. On load keep the capsule on the path side.
 if state.map_id in ["road","ancient",Journey.MODERN,Journey.FERRY,Journey.FUTURE]:
  x=clampf(x,span.x+32,span.y-32)
 state.floor_id=floor_id
 state.x=x
 player.teleport_to(Vector2(x,364-height*40.0))

func begin_road_opening() -> void:
 if road_opened or hud.instant_narrative or DisplayServer.get_name()=="headless" or state.map_id!="road" or state.step!=0:return
 road_opened=true
 road_shot_age=0.0
 road_walk_time=0.0
 renderer.road_opening_weight=1.0
 hud.show_opening_location()
 sound.cue("splash",0.0,200,0.79,-12.0)

func end_road_shot() -> void:
 road_shot_age=-1.0
 renderer.road_opening_weight=0.0
 hud.hide_opening_location()

func _opening_frame(delta:float) -> void:
 if hud.instant_narrative or DisplayServer.get_name()=="headless":return
 var walking:=absf(Input.get_axis("move_left","move_right"))>0.05
 if road_shot_age>=0.0:
  road_shot_age+=delta
  if walking or road_shot_age>=2.6 or mode!=Mode.EXPLORE or state.map_id!="road":
   end_road_shot()
  else:
   renderer.road_opening_weight=float(Tween.interpolate_value(1.0,-1.0,minf(2.0,road_shot_age),2.0,Tween.TRANS_EXPO,Tween.EASE_OUT))
   hud.update_opening_location(road_shot_age)
 if road_walk_time>=0.0:
  if walking and mode==Mode.EXPLORE:road_walk_time+=delta
  hud.set_opening_controls(state.map_id=="road" and mode==Mode.EXPLORE,road_walk_time,delta)
  if road_walk_time>=1.5 or state.map_id!="road":
   road_walk_time=-1.0
 if mode!=Mode.EXPLORE or road_shot_age>=0.0:return
 for landmark in Story.OPENING_LANDMARKS.get(state.map_id,[]):
  var flag:String="opening.landmark."+state.map_id+"."+str(landmark[0])
  if state.facts.get(flag,false):continue
  var marker:Marker3D=level.marker(landmark[0])
  if marker==null or absf(state.x-marker.position.x*40.0)>116.0:continue
  state.facts[flag]=true
  save_pending=true
  hud.show_opening_landmark(landmark[1])
  break

func advance() -> void:
 state.step=mini(17,state.step+1);save_pending=true
func available_landmark(marker) -> bool:
 if marker.spawn or not marker.enabled:return false
 if marker.action=="ancient.shop":return true
 if marker.action=="ancient.night_watch":return true
 if marker.action=="workshop.rubbing":return true
 if marker.action=="guard.rubbing":return state.step>=5
 if marker.action=="door":return marker.id!="home" or state.step>=3
 if marker.action=="ancient.cross":return state.step>=16
 if journey.activities.knows(marker.action):
  return journey.activities.available(marker.action) and journey.floor_at(state.map_id,marker)==state.floor_id
 if state.map_id in [Journey.MODERN,Journey.FUTURE,Journey.FERRY]:
  return journey.available(marker.action) and journey.floor_at(state.map_id,marker)==state.floor_id
 return Story.available(marker.action,state)

func nearest():
 var best=null
 var primary:=main_objective_marker()
 var distance:=NEAR_RANGE*40.0
 for marker in level.get_node("Landmarks").get_children():
  if not available_landmark(marker):continue
  var d:=absf(marker.position.x*40.0-player.position.x)
  if d>=NEAR_RANGE*40.0:continue
  if marker==primary:return marker
  if d<distance:
   best=marker
   distance=d
 return best

func update_world_guides(target) -> void:
 var guides:Dictionary={}
 var focused_id:=0
 var primary:=main_objective_marker()
 if mode==Mode.EXPLORE and not hud.title_active and not is_instance_valid(preview):
  var safe:Rect2=hud.get_viewport_rect().grow(-24.0)
  safe.position.y+=54.0
  safe.size.y-=54.0
  for marker in level.get_node("Landmarks").get_children():
   if not available_landmark(marker) or journey.floor_at(state.map_id,marker)!=state.floor_id:continue
   var distance:=absf(marker.position.x-player.position.x/40.0)
   var focused:bool=marker==target
   var next_task:bool=marker==primary
   if not focused and not next_task and (distance<NEAR_RANGE or distance>=GUIDE_RANGE):continue
   # Lift the opened caption above the eye-level band used by storefront plaques.
   var height:=2.32+0.76*(1.0-smoothstep(NEAR_RANGE,4.0,distance))
   var anchor:Vector3=marker.global_position+Vector3(0,height,0)
   if renderer.camera.is_position_behind(anchor):continue
   var at:=project_to_hud(anchor)
   if not safe.has_point(at):continue
   var action:String=marker.action
   var route:=action in ["door","floor","ancient.cross","modern.cross","ferry.arrive"]
   var optional:bool=journey.activities.knows(action) or action in ["workshop.rubbing","guard.rubbing","road.stele","road.neighbours","modern.market","modern.foodhall","modern.patient","future.box","future.speaker","future.chair","future.late_table","future.late_pool","future.late_walk"] or action.begins_with("future.dim") or action=="ancient.shop"
   var id:int=marker.get_instance_id()
   var opacity:=1.0 if focused else (0.86 if next_task else 0.78*(1.0-smoothstep(NEAR_RANGE,GUIDE_RANGE,distance)))
   guides[id]={"at":at,"alpha":opacity,"focus":focused,"kind":0 if next_task else (1 if route else (2 if optional else 0)),"label":marker.label}
   if focused:focused_id=id
 if mode==Mode.EXPLORE:
  var gift:=nearby_recipient()
  if not gift.is_empty():
   var gift_at:Vector3=gift.position
   guides[-1]={"at":project_to_hud(gift_at+Vector3(0,1.75,0)),"alpha":0.85,"focus":false,"kind":2,"label":"顺手赠礼"}
 hud.set_world_guides(guides,focused_id)

func main_objective_marker() -> Marker3D:
 if not is_instance_valid(level):return null
 if state.map_id in [Journey.MODERN,Journey.FUTURE,Journey.FERRY]:return journey.objective_landmark()
 var daily:=Story.waiting_destination(state)
 if not daily.is_empty():return level.marker(daily)
 if state.map_id in ["alley","dock"] and state.step==8:return level.marker("exit")
 if state.map_id=="ancient":
  match state.step:
   3,6,13,14:return level.marker("home")
   5:
    var rope:Marker3D=level.marker("rope")
    var guard:Marker3D=level.marker("guard")
    return rope if absf(rope.position.x-state.x/40.0)<=absf(guard.position.x-state.x/40.0) else guard
   8:return level.marker(str(state.choices.get("route","alley")))
   16:return level.marker("ancient.cross")
 if state.map_id=="workshop" and state.step in [5,7,15,16]:return level.marker("exit")
 for marker in level.get_node("Landmarks").get_children():
  if Story.ACTION_STEPS.has(marker.action) and Story.ACTION_STEPS[marker.action]==state.step and available_landmark(marker):return marker
 return null

func road_memory_echo() -> void:
 if state.map_id!="road" or _road_echo_played:return
 _road_echo_played=true
 renderer.pulse_memory_echo(0.76,2.2)
 sound.cue("gaze",0.015)

func _process(delta:float) -> void:
 if is_instance_valid(preview) or not is_instance_valid(level):return
 state.x=player.position.x
 if mode==Mode.EXPLORE and state.step==5 and state.facts.get("rope",false) and state.facts.get("guard",false):daily_check()
 if mode==Mode.EXPLORE and state.map_id=="ancient" and not state.facts.has("night_watch.site.teahouse"):
  var signpost:=level.get_node_or_null("Scenery/PlaqueChasi") as Node3D
  if signpost!=null and absf(state.x-signpost.global_position.x*40.0)<65:
   if state.visit_night_watch_site("teahouse"):save_pending=true
 journey_visuals.frame(delta)
 var is_crisis=state.facts.get("alarm",false) and not state.facts.get("gate_closed",false)
 renderer.set_crisis_mood(is_crisis);sound.set_crisis(is_crisis)
 if is_crisis and not level.interior and not is_instance_valid(watch_stage) and DisplayServer.get_name()!="headless":
  _crisis_thunder_timer-=delta
  if _crisis_thunder_timer<=0.0:
   _crisis_thunder_timer=randf_range(7.0,12.5)
   hud.lightning_flash(0.20)
   sound.cue(["thunder_distant_rumble","thunder_distant_rumble_2","thunder_clap_mid"].pick_random(),0.04,1500,randf_range(0.92,1.05),-2.0)
 var soot:=level.get_node_or_null("WatchAftermath/Embers") as Node3D
 if soot:
  var time:=Time.get_ticks_msec()*0.001
  for puff in soot.get_children():
   var age:=fposmod(time*0.38+float(puff.get_index())/4.0,1.0)
   puff.position=Vector3(age*0.52,age*1.35,float(puff.get_index())*0.04)
   puff.modulate.a=sin(age*PI)*0.43
 var gate_shot=gate_closing or gate_impact_remaining>0.0 or (state.step==12 and state.facts.get("gate_closed",false) and mode==Mode.DIALOGUE)
 var waterline_shot=state.map_id=="ancient" and state.step>=16 and state.x>=4200
 if gaze_active:renderer.frame_scene(84.0,17.0)
 elif state.map_id==Journey.FUTURE and state.floor_id==1 and absf(state.x-2980)<275:
  renderer.frame_scene(-1.0,-1.85)
 else:renderer.frame_scene(108.0 if gate_shot else (111.5 if waterline_shot else -1.0),
  -0.55 if gate_shot else (2.0 if waterline_shot else (3.6 if state.floor_id==3 else 0.0)))
 renderer.set_cinematic_focus(mode==Mode.DIALOGUE or gaze_active or gate_shot)
 renderer.set_gaze_echo(gaze_active)
 renderer.focus_speaker(dialogue_actor if mode==Mode.DIALOGUE and not gate_shot and not gaze_active else null)
 if mode==Mode.DIALOGUE and is_instance_valid(dialogue_actor) and not gate_shot and not gaze_active:
  renderer.frame_scene(lerpf(state.x/40.0,dialogue_actor.global_position.x,0.55),0.0)
 if gate_impact_remaining>0.0:renderer.frame_scene(108.0,3.5)
 if state.map_id==Journey.FERRY and journey_visuals.elapsed<3.0:renderer.frame_scene(-1.0,2.5)
 if state.map_id==Journey.FUTURE and state.facts.get("future.power_on",false) and journey_visuals.power_age<2.5:
  var reveal:=1.0-smoothstep(1.65,2.5,journey_visuals.power_age)
  renderer.frame_scene(lerpf(state.x/40.0,94.0,reveal),4.5*reveal)
 if is_instance_valid(watch_stage):watch_stage.tick(delta)
 _opening_frame(delta)
 renderer.sync(delta);journey.sync_crisis_music();sound.duck(mode in [Mode.DIALOGUE,Mode.TRANSITION],delta)
 var later:bool=state.map_id in [Journey.MODERN,Journey.FUTURE,Journey.FERRY]
 hud.location.text="古代 · 水门清晨" if level.has_node("WatchAftermath") else Catalog.MAPS[state.map_id].title
 if state.map_id in [Journey.MODERN,Journey.FUTURE]:hud.location.text+=" · %dF"%state.floor_id
 if state.map_id==Journey.MODERN and state.facts.get("modern.crisis",false) and not state.choices.has("modern.ferry"):
  hud.location.text+="   待登船 %d / 40"%journey.capacity()
 var next_obj:String=journey.goal() if later else Story.objective(state)
 if mode==Mode.EXPLORE and not next_obj.is_empty() and not _last_objective_toast.is_empty() and next_obj!=_last_objective_toast:
  hud.notify("新目标 · "+next_obj)
 if not next_obj.is_empty():_last_objective_toast=next_obj
 hud.objective.text=next_obj
 journal_button.visible=mode==Mode.EXPLORE and not is_instance_valid(preview)
 satchel_button.visible=journal_button.visible and not later
 var recipient:=nearby_recipient() if satchel_button.visible else {}
 gift_button.visible=not recipient.is_empty()
 if gift_button.visible:gift_button.text="G · 顺手赠礼 · "+Life.PEOPLE[recipient.id]
 if escort:escort.visible(mode==Mode.EXPLORE)
 hud.menu_hint.visible=not (mode==Mode.ACTIVITY and (watch_stage or puzzle or mooring or current_action in ["bamboo","promise"] or journey.activities.handles_pointer()))
 hud.objective.visible=mode==Mode.EXPLORE and not hud.objective.text.is_empty()
 var objective_marker:Marker3D
 if hud.objective.visible:
  objective_marker=main_objective_marker()
 if objective_marker:
  var destination:=journey.goal_marker() if later else ""
  var final_marker:Marker3D=level.marker(destination) if not destination.is_empty() else objective_marker
  var location:Dictionary=journey.objective_location(final_marker)
  hud.point_to_objective(project_to_hud(objective_marker.global_position).x,objective_marker.label,true,roundi(absf(objective_marker.position.x-state.x/40.0)*2.0),int(location.get("floor_delta",0)),location.get("label",""))
 else:hud.point_to_objective(0.0,"")
 var target=nearest() if mode==Mode.EXPLORE else null
 hud.prompt.text="E · "+target.label if target else ""
 update_world_guides(target)
 if mode!=Mode.EXPLORE:
  hud.hide_bubble()
  if hud.quickref_open():hud.toggle_quickref()
 var placed_labels:Array=[]
 for label in display_names:
  var actor=label.get_meta("actor")
  actor.visible=actor.get_meta("story_visible",true) and state.step>=int(actor.get_meta("first_step",0)) and state.step<=int(actor.get_meta("last_step",17))
  label.visible=actor.visible and names_visible and mode==Mode.EXPLORE and absf(actor.global_position.x*40-state.x)<180 and absf(actor.global_position.y-level.floor_height)<2.8
  if not label.visible:continue
  var base_pos=project_to_hud(actor.global_position+Vector3(0,1.15,0))-Vector2(label.size.x/2,16)
  for other in placed_labels:
   if absf(base_pos.x-other.x)<68 and absf(base_pos.y-other.y)<18:
    base_pos.y=other.y-18
  label.position=base_pos
  placed_labels.append(base_pos)
 if mode==Mode.EXPLORE:
  if state.map_id=="road" and state.x>=1880.0:road_memory_echo()
  ambient_cooldown=maxf(0.0,ambient_cooldown-delta)
  update_ambient_lines()
  update_bubbles(delta);update_escort(delta)
  if state.map_id=="road" and absf(state.x-1100)<110 and not state.facts.get("met_neighbours",false):
   state.facts["met_neighbours"]=true;bubbles("road.neighbours",func():pass)
  if save_pending and startup_mode!="watch":
   var error=state.save();save_pending=false
   if error!=OK:hud.notify("检查点保存失败，当前运行中的进度仍保留。")
 if mode==Mode.ACTIVITY:update_activity(delta)
 if not is_instance_valid(watch_stage):update_gate(delta)
func project_to_hud(world_pos:Vector3) -> Vector2:
 var p:Vector2=renderer.camera.unproject_position(world_pos)
 var vp_sz:Vector2=Vector2(renderer.viewport.size)
 var hud_sz:Vector2=hud.get_viewport_rect().size
 return Vector2(p.x*hud_sz.x/maxf(1.0,vp_sz.x),p.y*hud_sz.y/maxf(1.0,vp_sz.y))
func speak(id:String,done:Callable,extra_pages:Array=[]) -> void:
 if id=="arrival" and not state.facts.get("audio.arrival",false):
  sound.cue("sack_thud")
  state.facts["audio.arrival"]=true
 if id=="dinner":sound.cue("paper_fire")
 bubble_pages.clear();hud.hide_bubble()
 pages=[]
 for record in source.get(id,[]):
  var text=str(record.text)
  var first_colon=text.find("：")
  var continuation=text.left(first_colon+1) if first_colon>0 and first_colon<13 else ""
  while text.length()>88:
   var cut=-1
   for i in range(24,88):
    if text[i] in ["。","！","？","；"]:cut=i+1
   if cut<0:
    for i in range(36,88):
     if text[i] in ["，","、","："]:cut=i+1
   if cut<0:cut=86
   if cut<text.length() and text[cut] in ["”","’","」","》"]:cut+=1
   pages.append(text.substr(0,cut));text=continuation+text.substr(cut)
  if text!="":pages.append(text)
 pages.append_array(extra_pages)
 if id=="arrival":pages.append(Story.ARRIVAL_WATCH_HOOK)
 page_index=0;dialogue_done=done;mode=Mode.DIALOGUE;player.controllable=false
 if pages.is_empty():finish_dialogue()
 else:show_page()
func show_page() -> void:
 var text=str(pages[page_index]);var speaker=""
 if text==Story.ARRIVAL_WATCH_HOOK and not hud.instant_narrative:
  sound.cue("thunder_distant_rumble",0.0,350,0.92,-3.0)
 if text.begins_with("小舟：") and text.contains("选后者时") and state.choices.get("return",0)!=1:
  next_page()
  return
 if text.begins_with("[choice:"):
  var choice=text.trim_prefix("[choice:").trim_suffix("]")
  var labels:Dictionary={"identity":["借道去外乡，来找船","顺路进堡歇脚"],"promise":["我会尽量回来","不知道什么时候回来","沉默"],"return":["地方还在，算回来","确实不一样了"]}
  hud.show_page("旅人","");var callbacks=[]
  for i in range(labels[choice].size()):callbacks.append(select_choice.bind(choice,i))
  hud.choose(labels[choice],callbacks);return
 var colon=text.find("：")
 if colon>0 and colon<13:speaker=text.substr(0,colon);text=text.substr(colon+1).strip_edges()
 hud.show_page(speaker,text)
 stage_speaker(speaker)

func stage_speaker(who:String) -> void:
 if _talk_tween:_talk_tween.kill()
 if is_instance_valid(dialogue_actor):dialogue_actor.scale=_talk_base
 dialogue_actor=null
 if who.is_empty():return
 for label in display_names:
  var actor:Node3D=label.get_meta("actor")
  if not is_instance_valid(actor) or not actor.visible:continue
  if not label.text.contains(who) and not who.contains(label.text):continue
  if absf(actor.global_position.y-level.floor_height)>2.8:continue
  dialogue_actor=actor
  _talk_base=actor.scale
  _talk_tween=create_tween()
  _talk_tween.tween_property(actor,"scale",_talk_base*Vector3(1,1.035,1),0.10).set_trans(Tween.TRANS_SINE)
  _talk_tween.tween_property(actor,"scale",_talk_base,0.18).set_trans(Tween.TRANS_SINE)
  break

func advance_dialogue_input() -> void:
 if not hud.complete_text():next_page()
func select_choice(id:String,index:int) -> void:state.choices[id]=index;next_page()
func next_page() -> void:
 page_index+=1
 if page_index>=pages.size():finish_dialogue()
 else:show_page()
func finish_dialogue() -> void:
 stage_speaker("")
 hud.close_dialogue();mode=Mode.EXPLORE;player.controllable=true
 playing_river_recording=false
 var done=dialogue_done;dialogue_done=Callable()
 if done.is_valid():done.call()
func bubbles(id:String,done:Callable,extra_pages:Array=[]) -> void:
 ambient_bubble=false
 bubble_pages=[]
 for record in source.get(id,[]):
  var text=str(record.text)
  if text.begins_with("[choice:"):continue
  while text.length()>88:
   var cut=86
   for i in range(48,88):
    if text[i] in ["。","！","？","；"]:cut=i+1
   bubble_pages.append(text.substr(0,cut));text=text.substr(cut)
  if text!="":bubble_pages.append(text)
 bubble_pages.append_array(extra_pages)
 bubble_index=0;bubble_time=0;bubble_done=done
 bubble_at=state.x
 bubble_height=2.35
 for marker in level.get_node("Landmarks").get_children():
  if marker.action==id:bubble_at=marker.position.x*40;break
 if bubble_pages.is_empty():done.call()
func update_bubbles(delta:float) -> void:
 if bubble_pages.is_empty():hud.hide_bubble();return
 if ambient_bubble and absf(state.x-bubble_at)>220:
  bubble_pages.clear();hud.hide_bubble();ambient_bubble=false;return
 var screen_at=project_to_hud(Vector3(bubble_at/40,bubble_height,0))
 hud.show_bubble(bubble_pages[bubble_index],screen_at)
 bubble_time+=delta
 if bubble_time>(3.4 if ambient_bubble else maxf(3.5,bubble_pages[bubble_index].length()*0.12)):
  bubble_time=0;bubble_index+=1
  if bubble_index>=bubble_pages.size():
   bubble_pages.clear();hud.hide_bubble();var done=bubble_done;bubble_done=Callable()
   if done.is_valid():done.call()

func update_ambient_lines() -> void:
 if ambient_cooldown>0.0 or not bubble_pages.is_empty():return
 if state.map_id=="ancient" and (state.step<2 or state.step>=7):return
 if state.map_id=="modern" and state.facts.get("modern.crisis",false):return
 if state.map_id=="future" and state.facts.get("future.alarm",false):return
 for entry in AMBIENT_LINES.get(state.map_id,[]):
  var flag:="ambient.heard."+str(entry[2])+"."+str(entry[3])
  if state.floor_id!=entry[1] or absf(state.x-float(entry[0]))>100 or state.facts.get(flag,false):continue
  var records:Array=source.get(entry[2],[])
  if records.size()<=int(entry[3]):continue
  var text:String=records[int(entry[3])].text
  var directions:=RegEx.new()
  directions.compile("（[^）]*）")
  text=directions.sub(text,"",true).strip_edges()
  var colon:=text.find("：")
  for index in range(colon+1,text.length()):
   if text[index] in ["。","！","？"]:
    text=text.left(index+1)
    break
  activity_reaction(text,Vector3(float(entry[0])/40.0,level.floor_height,0))
  ambient_bubble=true
  ambient_cooldown=8.0
  state.facts[flag]=true
  save_pending=true
  return
func interact(marker) -> void:
 if mode!=Mode.EXPLORE or marker==null:return
 sound.cue("interact")
 var action=str(marker.action)
 if action.begins_with("alley.") and state.map_id=="alley":
  var already:bool=state.facts.get(action,false)
  if action in ["alley.vendor","alley.lamp"] and not already:
   state.facts[action]=true
   refresh_alley_props()
   sound.cue("on" if action=="alley.lamp" else "sack_thud")
   save_pending=true
  activity_reaction(Story.alley_line(action,state.step==8,already),marker.position)
  return
 if state.map_id in ["ancient","workshop"] and state.visit_night_watch_site(action):save_pending=true
 if action=="ancient.shop":
  open_life_panel("river_shop",RiverShop.new(self))
  return
 if action=="ancient.night_watch":
  open_night_watch(1,false)
  return
 if journey.activities.knows(action):
  if journey.activities.available(action):journey.activities.start(action)
  return
 if action=="ancient.cross":
  travel(Journey.MODERN,"watergate_entry",func():
   advance()
   journey.set_fact("ancient.complete"),
   Callable(),EraEchoes.transition_text(state,1))
  return
 if state.map_id in [Journey.MODERN,Journey.FUTURE,Journey.FERRY]:
  if journey.available(action):journey.interact(marker)
  return
 if action=="door":
  if state.step==8 and marker.id=="exit":
   if escort and not escort.can_leave():hud.notify("先回去接人，一起越过险段。 ");return
   if absf(state.x-follower_x)>180:hud.notify("等后面的人跟上，再一起出巷。 ");return
   sound.cue("door")
   travel("ancient","gate_return",func():
    state.facts["escort_safe"]=true
    advance())
   return
  if state.step==8:hud.notify("先举灯带人到东侧出口。 ");return
  if marker.destination in ["alley","dock"] and state.step<7:hud.notify(marker.label+" · 记住这条去高处的路。")
  sound.cue("door");travel(marker.destination,marker.destination_spawn);return
 if action=="road.stele":
  if not state.facts.get("stele_read",false):
   speak(action,func():
    state.facts["stele_read"]=true
    road_memory_echo()
    save_pending=true
    open_puzzle("rubbing",0))
  else:open_puzzle("rubbing",0)
  return
 if action=="workshop.rubbing":open_puzzle("rubbing",2);return
 if action=="road.neighbours":speak(action,func():pass);return
 if action=="road.ferry":
  speak(action,func():
   sound.cue("boat_pole")
   travel("ancient","entry",advance))
  return
 if action=="bamboo" or action=="promise":
  current_action=action
  if action=="bamboo":speak("bamboo.before",start_bamboo)
  else:start_bamboo()
  return
 if action=="daily.rope":
  if not Story.available(action,state):return
  current_action=action;mode=Mode.ACTIVITY;player.controllable=false
  mooring=BoatMooringGame.new(self)
  return
 if action=="daily.guard":
  if not Story.available(action,state):return
  speak(action,func():
   state.facts["guard"]=true
   daily_check()
   hud.notify("白日助人可强化今夜水门驰援"),Story.WATCH_FORESHADOW[action])
  return
 if action=="guard.rubbing":open_puzzle("rubbing",1);return
 if action=="escape.choice":
  speak(action,func():
   mode=Mode.DIALOGUE;player.controllable=false;hud.show_page("阿秀","")
   hud.choose(["带孩子走后巷","去低埠头接应老人"],[choose_route.bind("alley"),choose_route.bind("dock")]))
  return
 if action=="morning":
  speak(action,advance,watch_morning_lines())
  return
 if action in ["white","rescue","report","waterline"]:
  if action=="report" and state.facts.get("gate_closed",false):
   speak_gate_closure()
  elif action=="waterline" and not WatchStore.history(state).is_empty() and not waterline_watch_echo:
   waterline_watch_echo=true
   var words:Array=Story.watch_salute(WatchStore.eight_star_history(state))
   words.append("沈安："+EraEchoes.wall_inscription(state))
   speak("night_watch.waterline",func():open_puzzle("waterline"),words)
  else:open_puzzle(action)
  return
 if action=="dinner":
  speak(action,func():travel("ancient","home_return",func():
   state.facts["alarm"]=true
   advance(),play_crisis_warning),["沈安：暴雨涨潮，海口倭哨也趁暗摸水门来了。","阿秀：先让船里的人上岸。灯还亮着，街坊就找得着路。"])
  return
 if action=="gate.arrival":
  sound.cue("thunder_distant_rumble")
  flash_watchtower()
 if action=="market":
  speak(action,func():
   advance()
   hud.notify("白日助人可强化今夜水门驰援"),Story.WATCH_FORESHADOW[action])
 else:speak(action,advance,Story.WATCH_FORESHADOW.get(action,[]))

func watch_morning_lines() -> Array[String]:
 return Story.aftermath_lines(WatchStore.history(state))

func refresh_watch_aftermath() -> void:
 if state.map_id!="ancient":return
 var existing:=level.get_node_or_null("WatchAftermath")
 if existing:
  level.remove_child(existing)
  existing.queue_free()
 if state.step<13:return
 var history:=WatchStore.history(state)
 if history.is_empty():return
 var root:=Node3D.new()
 root.name="WatchAftermath"
 level.add_child(root)
 if state.step==15 and not WatchStore.eight_star_history(state).is_empty():
  var gathering:=Node3D.new()
  gathering.name="WaterlineSalute"
  root.add_child(gathering)
  Cosart.card(gathering,"ChenAtWaterline","chr_a01_chenbo","farewell",Vector3(110.7,0,0.53),Color.WHITE,1.02,0.0)
  Cosart.card(gathering,"AxiuAtWaterline","chr_a06_axiu","offer_basket",Vector3(113.35,0,0.41),Color.WHITE,1.02,0.0)
  Cosart.card(gathering,"ZhouAtWaterline","chr_a05_laozhou","idle",Vector3(114.42,0,0.25),Color.WHITE,1.02,0.0)
 if history.result=="won" and history.burnt_districts.is_empty():
  for i in range(2):
   var row:=WatchWorld.lantern_row(root,10,"DawnFishRow%d"%i,10)
   row.position=Vector3(-2.0+i*0.7,0.45+i*0.78,-0.15+i*0.3)
 if not history.burnt_districts.is_empty():
  var scorch:=Sprite3D.new()
  scorch.name="ScorchedStone"
  scorch.position=Vector3(106.2,0.58,2.16)
  scorch.texture=AFTERMATH_SMOKE
  scorch.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  scorch.pixel_size=0.033
  scorch.scale=Vector3(1.75,0.58,1.0)
  scorch.modulate=Color(0.19,0.14,0.11,0.91)
  root.add_child(scorch)
  var embers:=Node3D.new()
  embers.name="Embers"
  embers.position=scorch.position+Vector3(0,0.12,0.09)
  root.add_child(embers)
  for i in range(4):
   var puff:=Sprite3D.new()
   puff.texture=AFTERMATH_SMOKE
   puff.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
   puff.pixel_size=0.027
   puff.modulate=Color(0.34,0.30,0.26,0.35)
   embers.add_child(puff)

func flash_watchtower() -> void:
 var beacon:=level.get_node_or_null("Mechanics/WhiteSignal") as Node3D
 if beacon==null:return
 var light:=OmniLight3D.new()
 light.position=beacon.position
 light.light_color=Color("ffab56")
 light.light_energy=2.8
 light.omni_range=7.0
 light.omni_attenuation=1.5
 beacon.get_parent().add_child(light)
 var flare:=light.create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
 flare.tween_property(light,"light_energy",0.0,0.92)
 flare.tween_callback(light.queue_free)

func nearby_recipient() -> Dictionary:
 if mode!=Mode.EXPLORE or not is_instance_valid(level) or gate_closing or gate_impact_remaining>0.0:return {}
 var best:={}
 var reach:=98.0
 for entry in GIFT_LOCATIONS.get(state.map_id,[]):
  var marker=level.marker(entry[1])
  if not marker:continue
  var actor=marker.get_node_or_null(entry[2])
  if not actor or not actor.get_meta("story_visible",true) or state.step<int(actor.get_meta("first_step",0)) or state.step>int(actor.get_meta("last_step",17)):continue
  var distance:=absf(float(actor.global_position.x)*40.0-player.position.x)
  if distance>=reach or Life.options(state,entry[0]).is_empty():continue
  reach=distance
  best={"id":entry[0],"position":actor.global_position}
 return best

var waterline_watch_echo:=false

func nw_guide_done() -> bool:
 var records=watch_checkpoint if startup_mode=="watch" else state
 if records.facts.get("nw_guide_done",false):return true
 var settings:=ConfigFile.new()
 return settings.load(records.path+".watch_guide.cfg")==OK and settings.get_value("onboarding","done",false)

func mark_nw_guide_done() -> void:
 var records=watch_checkpoint if startup_mode=="watch" else state
 records.facts["nw_guide_done"]=true
 if startup_mode!="watch":
  save_pending=true
 else:
  var settings:=ConfigFile.new()
  settings.set_value("onboarding","done",true)
  settings.save(records.path+".watch_guide.cfg")

func open_night_watch(difficulty:=1,story:=false,after:Callable=Callable()) -> void:
 if is_instance_valid(watch_stage) or state.map_id!="ancient" or gate_closing or gate_impact_remaining>0:return
 watch_return=after
 current_action="night_watch"
 mode=Mode.ACTIVITY
 player.controllable=false
 watch_stage=WatchStage.start(self,difficulty,story,randi())
 hud.location.hide()
 hud.prompt.hide()

func commit_night_watch(outcome:Dictionary,used:Array) -> void:
 var records=watch_checkpoint if startup_mode=="watch" else state
 if WatchStore.settle(records,outcome,used) and outcome.result!="exit":
  var err:int=records.save()
  if startup_mode=="watch":state.traces=records.traces.duplicate(true)
  if err!=OK:hud.notify("勋记已记下，但检查点写入失败。")
  refresh_watch_aftermath()
  if outcome.result=="won" and not outcome.story and level.get_node_or_null("NightWatchLanterns")==null:WatchWorld.lantern_row(level,6)

func close_night_watch(action:=1) -> void:
 if not is_instance_valid(watch_stage) or watch_stage.rules.mode!="ending":return
 var previous_story:=watch_stage.rules.story
 var previous_difficulty:=watch_stage.rules.difficulty
 commit_night_watch(watch_stage.rules.outcome,watch_stage.rules.used_oddities)
 watch_stage.close_watch()
 watch_stage=null
 hud.location.show()
 hud.prompt.show()
 if action==0:
  open_night_watch.call_deferred(previous_difficulty,previous_story,watch_return)
  return
 if action==2 and get_parent().has_method("return_to_title"):
  if previous_story and watch_return.is_valid():watch_return.call()
  get_parent().return_to_title.call_deferred()
  return
 current_action=""
 mode=Mode.EXPLORE
 player.controllable=true
 var callback:=watch_return
 watch_return=Callable()
 if callback.is_valid():callback.call()

func open_life_panel(action:String,panel) -> void:
 current_action=action
 puzzle=panel
 mode=Mode.ACTIVITY
 player.controllable=false

func open_satchel() -> void:
 if mode!=Mode.EXPLORE or is_instance_valid(preview) or state.map_id in [Journey.MODERN,Journey.FERRY,Journey.FUTURE]:return
 open_life_panel("satchel",Satchel.new(self))

func open_gift() -> void:
 if is_instance_valid(preview):return
 var recipient:=nearby_recipient()
 if recipient.is_empty():return
 open_life_panel("gift",Satchel.new(self,recipient.id,recipient.position))

func open_journal() -> void:
 if mode!=Mode.EXPLORE or is_instance_valid(preview):return
 deduction_before=state.ancient_trace("hydrology_deduced",false)
 current_action="journal"
 mode=Mode.ACTIVITY
 player.controllable=false
 puzzle=Journal.new(self)

func open_puzzle(kind:String,index:=0) -> void:
 current_action=kind
 mode=Mode.ACTIVITY
 player.controllable=false
 puzzle=PuzzleStage.new(self,kind,index)

func open_modern_puzzle(kind:String,from_journal:=false) -> void:
 if puzzle:puzzle.cancel()
 puzzle_back_to_journal=from_journal
 current_action="modern_puzzle"
 mode=Mode.ACTIVITY
 player.controllable=false
 puzzle=Manifest.new(self) if kind=="manifest" else Investigation.new(self,kind)

func open_future_puzzle(kind:String,index:=1,from_journal:=false) -> void:
 if puzzle:puzzle.cancel()
 puzzle_back_to_journal=from_journal
 current_action="future_puzzle"
 mode=Mode.ACTIVITY
 player.controllable=false
 match kind:
  "quiet":puzzle=FutureQuiet.new(self,index)
  "cabinet","echoes":puzzle=FutureEcho.new(self,kind)
  _:puzzle=FuturePower.new(self,kind,index)

func close_puzzle() -> void:
 var action:=current_action
 if action=="future_puzzle" and puzzle.kind=="echoes":gaze_active=false
 var quiet_reply:String=puzzle.note if action=="future_puzzle" and puzzle.kind=="quiet" else ""
 puzzle.cancel()
 puzzle=null
 current_action=""
 mode=Mode.EXPLORE
 player.controllable=true
 if not quiet_reply.is_empty():
  if puzzle_back_to_journal:hud.notify(quiet_reply)
  else:activity_reaction(quiet_reply,Vector3(state.x/40.0,level.floor_height,0))
 if puzzle_back_to_journal:
  puzzle_back_to_journal=false
  open_journal()
  return
 if action=="journal" and not deduction_before and state.ancient_trace("hydrology_deduced",false):
  var at:=Vector3(state.x/40.0,level.floor_height,0)
  var speaker:="沈安：就按旧刻备灯，退浪只有三息。" if state.map_id=="ancient" else "阿秀：我记住了，西口等风歇，低埠等浪退。"
  if state.map_id in ["ancient","workshop","alley","dock"]:activity_reaction(speaker,at)
  hud.notify("水文推理已入簿 · 护送可看风浪预警")

func settle_puzzle() -> void:
 var action:=current_action
 var outcome:Dictionary=puzzle.result
 close_puzzle()
 match action:
  "rubbing":
   var id: String=outcome.source
   var found: Dictionary=state.ancient_trace("hydrology_rubbings",{}).duplicate(true)
   if not found.has(id):
    found[id]=true
    state.set_ancient_trace("hydrology_rubbings",found)
    save_pending=true
    hud.notify("新线索入簿 · 按 J 查看")
    sound.cue("ui_save")
   elif id=="guard" and state.ancient_trace("hydrology_deduced",false):
    activity_reaction("沈安：你把旧刻读对了。三号线以上，今夜须多留一盏灯。",Vector3(state.x/40.0,0,0))
   else:hud.notify("这张拓片已经记在簿里。")
  "white":
   state.facts["white"]=true
   state.set_ancient_trace("white_signal",["long","short","short"])
   advance()
   hud.notify("望台已回闪 · 暂缓落闸")
  "rescue":
   state.facts["rope_rescue"]=true
   state.set_ancient_trace("rope_rescue_completed",true)
   renderer.add_shake(0.32)
   advance()
  "report":
   for i in range(2):
    level.get_node("Mechanics/RescueBoat%d"%i).position.x=109.1+i*1.2
   state.set_ancient_trace("gate_lamps_confirmed",true)
   if state.ancient_trace("night_watch",{}).get("story",{}).is_empty():
    open_night_watch(0,true,begin_gate_closure)
   else:begin_gate_closure()
  "waterline":
   state.set_ancient_trace("waterline_carving",outcome)
   save_pending=true
   speak("waterline",advance)

func speak_gate_closure() -> void:
 current_action=""
 speak("gate.closed",func():travel("workshop","entry",advance))
func begin_gate_closure() -> void:
 sound.cue("gate_lift")
 gate_closing=true
 current_action="close_gate"
 mode=Mode.ACTIVITY
 player.controllable=false
 update_gate(0.0)
func daily_check() -> void:
 if state.step==5 and state.facts.get("rope",false) and state.facts.get("guard",false):advance()
 save_pending=true
func choose_route(route:String) -> void:
 travel(route,"entry",func():
  state.choices["route"]=route
  state.results.erase("follower_x")
  state.set_ancient_trace("escort_progress",{"route":route,"saw_stones":false,"crossed":false})
  advance()
  player.lantern_requested=false,
  func():
   sound.cue("boat_crash")
   bubbles("escape."+route,func():
    if state.ancient_trace("hydrology_deduced",false):
     var warning:="阿秀：西口的风先到。进屋檐等这阵风过去。" if route=="alley" else "阿秀：低阶退浪只三息。浪起先上石墩。"
     activity_reaction(warning,Vector3(state.x/40.0,0,0))))

func play_crisis_warning() -> void:
 sound.cue("crisis_clapper")
 # The chapter owns the timer, so returning to the title cancels this warning.
 var timer:=Timer.new()
 timer.one_shot=true
 timer.wait_time=0.5
 add_child(timer)
 timer.timeout.connect(func():
  if state.facts.get("alarm",false) and not state.facts.get("gate_closed",false):sound.cue("alarm")
  timer.queue_free())
 timer.start()
func update_escort(delta:float) -> void:
 if state.step!=8 or not escort:return
 var can_move:bool=escort.tick(delta)
 var lit=player.lantern_requested
 var light_x=state.x+player.carried_lantern.position.x
 var reach=renderer.rig.get_node("PlayerLantern").omni_range*40.0
 var farthest=maxf(absf(light_x-follower_x),absf(light_x-(follower_x-45)))
 var old_x:float=follower_x
 if can_move and lit and farthest<reach and absf(state.x-follower_x)>65:
  follower_x=move_toward(follower_x,state.x-signf(state.x-follower_x)*65,delta*160)
 state.results["follower_x"]=follower_x
 var movement:float=follower_x-old_x
 var moving:=absf(movement)>0.001
 if moving:
  escort_distance+=absf(movement)/40
  escort_direction=signf(movement)
 for i in range(followers.size()):
  var follower:MeshInstance3D=followers[i]
  follower.position.x=(follower_x-i*45)/40
  CitizenMotion.place_gait(follower,follower.get_meta("escort_gait"),0.0,escort_distance+0.12*i,escort_direction,moving)
 if not lit or farthest>=reach:
  var warn_at=project_to_hud(Vector3(follower_x/40,2.2,0))
  hud.show_bubble("等一下！" if lit else "L · 举灯照路",warn_at)
func update_activity(delta:float) -> void:
 if is_instance_valid(watch_stage):return
 if journey.activities.id!="":
  journey.activities.tick(delta)
  return
 if puzzle:
  puzzle.tick(delta)
  if current_action not in ["journal","modern_puzzle","future_puzzle","satchel","river_shop","gift"] and puzzle.done:settle_puzzle()
 elif mooring:
  if mooring.tick(delta):
   var trace:Dictionary=state.ancient_trace("boat_mooring")
   var at:Vector3=mooring.boat.global_position
   mooring=null;current_action=""
   mode=Mode.EXPLORE;player.controllable=true
   state.facts["rope"]=true;daily_check()
   activity_reaction(BoatMooringGame.REACTIONS[trace.laozhou_comment_id],Vector3(at.x,0,0))
   hud.notify("白日助人可强化今夜水门驰援")
 elif current_action in ["bamboo","promise"]:
  var bamboo=level.get_node("Mechanics/FishLantern")
  bamboo.tick(delta)
func bamboo_finished() -> void:
 var next_line:="promise" if current_action=="promise" else "bamboo.after"
 current_action=""
 mode=Mode.EXPLORE;player.controllable=true
 speak(next_line,func():
  advance()
  if next_line=="bamboo.after":hud.notify("白日助人可强化今夜水门驰援"),Story.WATCH_FORESHADOW.get(next_line,[]))
func start_bamboo() -> void:
 mode=Mode.ACTIVITY;player.controllable=false
 level.get_node("Mechanics/FishLantern").start(self)
func update_gate(delta:float) -> void:
 if state.map_id!="ancient":return
 var mechanics=level.get_node("Mechanics")
 var closed=state.facts.get("gate_closed",false)
 var leaf:Node3D=mechanics.get_node("GateLeaf")
 if gate_impact_remaining>0.0:
  gate_impact_remaining=maxf(0.0,gate_impact_remaining-delta)
  if gate_impact_remaining<=0.0:speak_gate_closure()
 leaf.visible=closed or gate_closing
 if gate_closing:
  leaf.position.y=move_toward(leaf.position.y,1.4,delta*3.0)
  if is_equal_approx(leaf.position.y,1.4):
   leaf.position.y=1.4
   gate_closing=false
   state.facts["gate_closed"]=true
   renderer.add_shake(0.85)
   sound.cue("gate_slam")
   river_ripples(5,108.0,1.0,true)
   hud.light_pulse(0.065)
   if hud.instant_narrative:speak_gate_closure()
   else:gate_impact_remaining=1.2
 elif closed:
  leaf.position.y=1.4
 mechanics.get_node("WhiteSignal").visible=state.facts.get("white",false)
 if state.facts.get("rope_rescue",false) and current_action!="report":
  for i in range(2):
   var boat=mechanics.get_node("RescueBoat"+str(i));boat.position.x=move_toward(boat.position.x,110.2+i*2.0,delta*(1.35+i*0.1))
  state.results["boats"]=[mechanics.get_node("RescueBoat0").position.x,mechanics.get_node("RescueBoat1").position.x]
func lamps_crossed() -> bool:
 if state.map_id!="ancient" or not state.facts.get("white",false) or not state.facts.get("rope_rescue",false):return false
 for i in range(2):
  if level.get_node("Mechanics/RescueBoat"+str(i)).position.x-0.8<108.0:return false
 return true
func pause_menu() -> void:
 if get_parent().has_method("open_pause"):
  hud.fade_guides_for_pause()
  get_parent().open_pause()
func _unhandled_input(event:InputEvent) -> void:
 if is_instance_valid(watch_stage):
  watch_stage.input(event)
  get_viewport().set_input_as_handled()
  return
 if mode==Mode.TRANSITION or gate_closing or gate_impact_remaining>0.0:
  get_viewport().set_input_as_handled()
  return
 if mode==Mode.ACTIVITY:
  if puzzle:
   if current_action in ["modern_puzzle","future_puzzle"] and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
    var back:=FuturePuzzleData.BACK if current_action=="future_puzzle" else ModernPuzzleData.BACK
    if back.has_point(puzzle.stage.local_point(event)):
     close_puzzle()
     get_viewport().set_input_as_handled()
     return
   if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_ESCAPE or (event.physical_keycode==KEY_J and current_action=="journal") or (event.physical_keycode==KEY_I and current_action=="satchel")):
    if puzzle.has_method("finish_on_exit") and puzzle.finish_on_exit():
     settle_puzzle()
    else:close_puzzle()
   else:
    puzzle.input(event)
    if current_action=="white" and puzzle.done:settle_puzzle()
   get_viewport().set_input_as_handled()
   return
  if journey.activities.id!="" and (event is InputEventKey or journey.activities.handles_pointer()):
   journey.activities.input(event)
   get_viewport().set_input_as_handled()
   return
  if mooring or current_action in ["bamboo","promise"]:
   if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
    if not mooring and level.get_node("Mechanics/FishLantern").accept_review_on_exit():
     get_viewport().set_input_as_handled()
     return
    if mooring:
     mooring.cancel();mooring=null
    else:level.get_node("Mechanics/FishLantern").cancel()
    current_action="";mode=Mode.EXPLORE;player.controllable=true
   elif mooring:mooring.input(event)
   else:level.get_node("Mechanics/FishLantern").input(event)
   get_viewport().set_input_as_handled()
   return
 if event is InputEventKey and event.pressed and not event.echo:
  var key=event.physical_keycode
  if key==KEY_0:toggle_preview();get_viewport().set_input_as_handled();return
  if is_instance_valid(preview):return
  if mode==Mode.EXPLORE and (key==KEY_H or (key==KEY_ESCAPE and hud.quickref_open())):
   hud.toggle_quickref();get_viewport().set_input_as_handled();return
  if key==KEY_ESCAPE:
   if mode==Mode.EXPLORE:pause_menu()
   elif mode==Mode.DIALOGUE:
    dialogue_done=Callable()
    gaze_active=false
    journey.crisis_intro=""
    finish_dialogue()
   elif mode==Mode.ACTIVITY:
    current_action="";mode=Mode.EXPLORE;player.controllable=true
  elif key==KEY_J and mode==Mode.EXPLORE:open_journal()
  elif key==KEY_I and mode==Mode.EXPLORE:open_satchel()
  elif key==KEY_G and mode==Mode.EXPLORE:open_gift()
  elif key==KEY_E and mode==Mode.EXPLORE:
   var marker=nearest()
   if marker:hud.confirm_world_guide(marker.get_instance_id())
   interact(marker)
  elif key==KEY_L and mode==Mode.EXPLORE:player.toggle_lantern();sound.cue("on" if player.lantern_requested else "off")
  elif key in [KEY_SPACE,KEY_ENTER] and mode==Mode.DIALOGUE and not hud.choices.visible:advance_dialogue_input()
  elif key==KEY_F5 and mode==Mode.EXPLORE:save_pending=true;hud.notify("保存检查点。 ");sound.cue("ui_save")
  elif key==KEY_F2:names_visible=not names_visible
  get_viewport().set_input_as_handled()
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and mode==Mode.DIALOGUE and not hud.choices.visible:advance_dialogue_input()
func notify(text:String) -> void:hud.notify(text)

func refresh_alley_props() -> void:
 var crates:=level.get_node_or_null("Scenery/AlleyCrates") as Node3D
 if crates:crates.position.z=-1.46 if state.facts.get("alley.vendor",false) else -0.58
 var lamp:=level.get_node_or_null("Scenery/AlleyShelterLamp") as Node3D
 if lamp:lamp.visible=state.facts.get("alley.lamp",false)

func activity_reaction(text:String,at:Vector3) -> void:
 ambient_bubble=false
 bubble_pages=[text]
 bubble_index=0
 bubble_time=0.0
 bubble_done=Callable()
 bubble_at=at.x*40.0
 bubble_height=at.y+2.22

func river_ripples(count:int,origin_x:float=INF,direction:float=1.0,gate_impact:=false) -> void:
 sound.cue("splash")
 for index in range(count):
  var ring:=MeshInstance3D.new()
  var mesh:=QuadMesh.new()
  mesh.size=Vector2(3.4,1.65) if gate_impact else Vector2(1.5,0.8)
  ring.mesh=mesh
  ring.rotation_degrees.x=-90
  ring.layers=2
  ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat:=StandardMaterial3D.new()
  mat.albedo_texture=load("res://art/cosart/mg_15_stone_skipping/ripple_00.png")
  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.albedo_color=Color(1,0.80,0.43,0)
  ring.material_override=mat
  level.add_child(ring)
  var x:float=state.x/40 if is_inf(origin_x) else origin_x
  ring.position=Vector3(x+direction*index*0.94,-0.35,5.3+index*0.33)
  if gate_impact:ring.position=Vector3(x+(index-2)*0.30,-0.35,4.42+index*0.23)
  var tween:=ring.create_tween()
  tween.tween_interval(index*(0.055 if gate_impact else 0.15))
  tween.tween_property(mat,"albedo_color:a",0.82,0.09)
  tween.tween_property(mat,"albedo_color:a",0.0,0.74)
  tween.parallel().tween_property(ring,"scale",Vector3(1.7,1.7,1.7),0.74)
  tween.tween_callback(ring.queue_free)

func set_dog_eating() -> void:
 var dog=level.get_node_or_null("Scenery/ChubbyDog")
 if dog==null:return
 var material:ShaderMaterial=dog.material_override
 if not dog.has_meta("idle_painting"):
  material=material.duplicate() as ShaderMaterial
  dog.material_override=material
  dog.set_meta("idle_painting",material.get_shader_parameter("painting"))
 var active:Tween=dog.get_meta("eating_tween") if dog.has_meta("eating_tween") else null
 if active and active.is_valid():active.kill()
 material.set_shader_parameter("painting",load("res://art/cosart/chr_animal_dog_bird/dog_eat_flatbread.png"))
 var tween:=dog.create_tween()
 dog.set_meta("eating_tween",tween)
 tween.tween_interval(2.5)
 tween.tween_callback(func():
  material.set_shader_parameter("painting",dog.get_meta("idle_painting"))
  dog.remove_meta("eating_tween"))

func toggle_preview() -> void:
 if is_instance_valid(preview):
  remove_child(preview);preview.queue_free();preview=null;$Presentation.show();$HUDLayer.show();$Viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;renderer.set_reflection_enabled(true);player.controllable=true;mode=Mode.EXPLORE
  sound.set_streams_paused(false)
  if get_parent().get("preferences")!=null:get_parent().preferences.apply()
  return
 if mode!=Mode.EXPLORE:return
 mode=Mode.PAUSE;player.controllable=false;$Presentation.hide();$HUDLayer.hide();$Viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED;$Reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
 sound.set_streams_paused(true)
 preview=load("res://scenes/main/main.tscn").instantiate();add_child(preview)
