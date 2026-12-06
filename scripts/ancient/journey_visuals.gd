extends RefCounted

const FuturePuzzle = preload("res://scripts/ancient/future_puzzle_data.gd")
const ModernPuzzle = preload("res://scripts/ancient/modern_puzzle_data.gd")

const StickerGame=preload("res://scripts/ancient/minigames/lantern_sticker_game.gd")

const PaperFoldGame=preload("res://scripts/ancient/minigames/paper_fold_game.gd")

const Cosart=preload("res://scripts/world/cosart_kit.gd")
const CityLife=preload("res://scripts/world/city_life.gd")
const CROWD_POSES=["modern_commuter_idle","modern_commuter_idle_dye_02","modern_waiting_patient_idle","modern_schoolchild_idle"]
const MONUMENTS=["MonumentFish","MonumentWave","MonumentDiamond","MonumentRib","MonumentTail"]
const FERRY_PERIOD:=100.0
const FERRY_LAYERS={"FarShore_":0.56,"BridgeLights_":1.45,"RiverGlints_":2.20}
var game
var scenery:Node3D
var crowd:Array[Node3D]=[]
var ferry_cards:Array[Node3D]=[]
var path_stickers:Array[Node3D]=[]
var paper:MeshInstance3D
var elapsed:=0.0
var sticker_key:=""
var capacity_board:Label3D
var circuit_on:Texture2D
var circuit_off:Texture2D
var power_age:=0.0
var power_note_stage:=-1
var applause_played:=false

func _init(chapter) -> void:
 game=chapter

func enter(level) -> void:
 scenery=level.get_node("Scenery")
 elapsed=0.0
 crowd.clear()
 ferry_cards.clear()
 path_stickers.clear()
 sticker_key=""
 paper=null
 power_age=2.5 if game.state.facts.get("future.power_on",false) else 0.0
 power_note_stage=4 if game.state.facts.get("future.power_on",false) else -1
 applause_played=game.state.facts.get("future.power_on",false)
 match level.map_id:
  "modern":
   prepare_crowd()
   capacity_board=Label3D.new()
   capacity_board.font_size=34
   capacity_board.pixel_size=0.015
   capacity_board.outline_size=8
   capacity_board.modulate=Color("ffd691")
   capacity_board.outline_modulate=Color("293536")
   capacity_board.no_depth_test=false
   scenery.add_child(capacity_board)
   capacity_board.position=Vector3(6.8,2.08,-0.26)
  "ferry_deck":
   for prefix in FERRY_LAYERS:
    var cards:Array=scenery.get_children().filter(func(node):return String(node.name).begins_with(prefix))
    if cards.is_empty():continue
    for center in [-30.0,50.0]:
     var flank:Node3D=cards[0].duplicate()
     flank.name=prefix+"Outer%d"%int(center)
     flank.position.x=center
     scenery.add_child(flank)
     cards.append(flank)
    for node in cards:
     node.set_meta("parallax_speed",FERRY_LAYERS[prefix])
     node.set_meta("initial_x",node.position.x)
     ferry_cards.append(node)
  "future":
   circuit_on=load("res://art/cosart/prop_03_breaker_boxes/breaker_on.png")
   circuit_off=load("res://art/cosart/prop_03_breaker_boxes/breaker_off.png")
   paper=Cosart.card(scenery,"RepairedPaperBoat","prop_02_paper_boat_prop","boat_lettered",
    Vector3(75.58,4.57,-0.24),Color("c9bca2"),0.13,0.0,false)

func prepare_crowd() -> void:
 var rng:=RandomNumberGenerator.new()
 rng.seed=6740
 var prototypes:Array[MeshInstance3D]=[]
 for pose in CROWD_POSES:
  var prototype:=Cosart.npc(scenery,"CrowdPrototype","chr_npc_citizens",pose,Vector3.ZERO,"",1.93)
  prototype.hide()
  prototypes.append(prototype)
 for index in range(67):
  var row:=floori(index/17.0)
  var column:=index%17
  var slot:=rng.randf_range(-0.38,0.38)
  var actor:=prototypes[index%CROWD_POSES.size()].duplicate() as MeshInstance3D
  actor.name="WaitingPassenger%d"%(index+1)
  actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var height:=rng.randf_range(0.88,1.04)
  actor.scale=Vector3(height*(-1 if index%3==0 else 1),height,1)
  actor.position=Vector3(0.8+column*0.93+slot,prototypes[index%CROWD_POSES.size()].position.y*height,-1.22+row*0.72)
  actor.set_meta("start",actor.position)
  actor.set_meta("rest_direction",signf(actor.scale.x))
  scenery.add_child(actor,true)
  var stem:String=CROWD_POSES[index%CROWD_POSES.size()]
  var base:="res://art/cosart/chr_npc_citizens/"
  actor.set_meta("gait",CityLife.prepare_gait(actor,base+stem+".png",base+stem.replace("_idle","_move")+".png"))
  crowd.append(actor)
 for prototype in prototypes:prototype.queue_free()

func frame(delta:float) -> void:
 elapsed+=delta
 var facts:Dictionary=game.state.facts
 var map_id:String=game.state.map_id
 var hour:="base"
 match map_id:
  "road":hour="dawn"
  "ancient","dock","alley":
   if game.state.step>=13:hour="dawn"
   elif game.state.step>=7:hour="crisis"
  "workshop":
   if game.state.step>=13:hour="dawn"
  "modern":
   hour=modern_hour(facts)
   modern(facts,delta)
  "ferry_deck":
   ferry(delta)
  "future":
   if facts.get("future.lantern_lit",false):hour="late"
   future(facts,delta)
 game.renderer.set_hour(hour)
 if map_id=="ancient":
  var steam:=scenery.get_node_or_null("PancakeStall/Steam") as MeshInstance3D
  if steam:
   steam.position.x=0.05+sin(elapsed*1.5)*0.11
   steam.position.y=1.24+fmod(elapsed*0.19,0.22)
  set_workshop_damage("ChenWorkshopExt/Intact","ChenWorkshopExt/Damaged")
 elif map_id=="workshop":
  set_workshop_damage("WorkshopIntact","WorkshopDamaged")

func set_workshop_damage(before:String,after:String) -> void:
 var damaged:bool=game.state.step>=13
 var intact_node:=scenery.get_node_or_null(before) as Node3D
 var damaged_node:=scenery.get_node_or_null(after) as Node3D
 if intact_node and damaged_node:
  intact_node.visible=not damaged
  damaged_node.visible=damaged

func modern_hour(facts:Dictionary) -> String:
 if facts.get("modern.dinner",false):return "dawn"
 if facts.get("modern.crisis",false):return "late"
 return "day"

func modern(facts:Dictionary,delta:float) -> void:
 var crisis:bool=facts.get("modern.crisis",false)
 var manifests:Dictionary=ModernPuzzle.board(game.state).matches if crisis else {}
 var disburse:bool=crisis and not game.state.choices.has("modern.ferry")
 var remaining:int=game.journey.capacity() if crisis else 67
 capacity_board.visible=disburse
 capacity_board.text="%d / 40"%remaining
 var laid:=0
 for index in range(1,4):
  laid+=int(facts.get("modern.lamp%d"%index,false))
 var before_x:=57.5
 var after_x:=63.5
 var weight:=1.0 if facts.get("modern.push",false) else 0.0
 if game.journey.activities.id=="modern.push":weight=game.journey.activities.progress
 var table_x:=lerpf(before_x,after_x,weight)
 var table:=scenery.get_node_or_null("LongTable") as Node3D
 if table:table.position.x=table_x
 var boat_prop:=scenery.get_node_or_null("PaperBoat") as Node3D
 if boat_prop:
  boat_prop.position.x=table_x+0.5
  boat_prop.visible=facts.get("modern.branch_done",false)
  PaperFoldGame.apply_pose(boat_prop,game.state.trace("modern","paper_boat",{}),float(game.state.results.get("modern.paper_angle",10)))
 for index in range(1,4):
  var lamp:=scenery.get_node_or_null("TableLamp%d"%index) as Node3D
  if lamp:
   lamp.visible=facts.get("modern.lamp%d"%index,false)
   lamp.position.x=table_x+(index-2)*1.3
 var glow:=scenery.get_node_or_null("LongTableGlow") as OmniLight3D
 if glow:
  glow.position.x=table_x
  glow.light_energy=float(laid)*0.39
 var actors:=scenery.get_parent().get_node("Actors")
 var child:=actors.get_node_or_null("XiaoZhou") as Node3D
 if child:
  child.position.x=65.5 if facts.get("modern.crisis",false) else (54.5 if facts.get("modern.started",false) else 9.7)
 var lan:=actors.get_node_or_null("LinLan") as Node3D
 if lan and facts.get("modern.branch_done",false):lan.position.x=63.0
 var cook:=actors.get_node_or_null("ZhouApo") as Node3D
 if cook and facts.get("modern.crisis_resolved",false):cook.position.x=65.0
 for index in range(crowd.size()):
  var actor:=crowd[index]
  var departed:=false
  var photo_group:=false
  var destination_x:=0.0
  if index==10 and facts.get("modern.motion",false):
   departed=true
   destination_x=-6.0
  elif index>=29 and index<37 and facts.get("modern.photos",false):
   departed=true
   photo_group=true
   destination_x=82.0
  elif index>=38 and index<42 and manifests.has("movers"):
   departed=true
   destination_x=26.0+(index-38)*0.35
  elif index>=47 and manifests.has("neighbors"):
   departed=true
   destination_x=62.5+(index-47)*0.32
  var start:Vector3=actor.get_meta("start")
  var walking:=departed and absf(actor.position.x-destination_x)>0.02
  if walking:
   actor.position.x=move_toward(actor.position.x,destination_x,(1.3+float(index%5)*0.11)*delta)
   actor.position.z=move_toward(actor.position.z,start.z-0.38,delta*0.5)
  actor.visible=disburse and (not departed or walking)
  if actor.visible:
   var ground:=clampf((actor.position.x-71.0)/10.5,0.0,1.0)*2.45 if photo_group else 0.0
   var direction:=signf(destination_x-start.x) if departed else float(actor.get_meta("rest_direction"))
   CityLife.place_gait(actor,actor.get_meta("gait"),ground,absf(actor.position.x-start.x),direction,walking)
 if game.journey.activities.id=="record":return
 if game.playing_river_recording:
  var soundscape:Dictionary=game.state.trace("modern","river_soundscape",{})
  if not soundscape.is_empty():
   game.sound.play_soundscape(soundscape)
   return
  game.sound.play_collected(game.state.results.get("modern.recorded",[]))
 else:
  game.sound.play_collected([])

func ferry(_delta:float) -> void:
 for node in ferry_cards:
  var speed:float=node.get_meta("parallax_speed")
  node.position.x=fposmod(float(node.get_meta("initial_x"))+40.0-elapsed*speed,FERRY_PERIOD)-40.0
 var bridge_shadow:=smoothstep(5,9,elapsed)*(1.0-smoothstep(12,19,elapsed))
 var cabin:=scenery.get_node_or_null("CabinWarmLight") as OmniLight3D
 if cabin:cabin.light_energy=1.4-bridge_shadow*0.48
 game.sound.district.pitch_scale=1.0-bridge_shadow*0.14
 game.renderer.add_vessel_motion(sin(elapsed*1.51)*0.035,sin(elapsed*0.73)*0.0018,bridge_shadow)

func future(facts:Dictionary,delta:float) -> void:
 var signaled:bool=facts.get("future.alarm",false)
 var running:bool=facts.get("future.power_on",false)
 var balance: Array = FuturePuzzle.power(game.state).power_balance if running else []
 if running:power_age+=delta
 if running:
  var stage:=mini(4,int(power_age/0.32))
  if stage>power_note_stage:
   if power_note_stage<0:game.sound.cue("lamp_on")
   power_note_stage=stage
   if not facts.get("future.breaker%d"%(stage+1),false):
    game.hud.light_pulse()
  if power_age>=2.46 and not applause_played:
   applause_played=true
   game.sound.cue("crowd_applause")
 var river_host:=scenery.get_parent().get_node_or_null("Actors/ZhouZhou1F") as Node3D
 if river_host:
  river_host.set_meta("story_visible",running)
  river_host.position.x=81.0
  if facts.get("future.lantern_lit",false):
   river_host.position.x=lerpf(81.0,83.0,smoothstep(2.1,5.1,power_age))
 for index in range(5):
  var prop:=scenery.get_node_or_null(MONUMENTS[index]) as MeshInstance3D
  var cut:bool=facts.get("future.breaker%d"%(index+1),false)
  var fault:bool=signaled and index>=3 and not cut
  var output:=1.0 if index>=balance.size() else float(balance[index])*float(FuturePuzzle.EFFICIENCY[index])
  if prop:
   prop.visible=not cut
   prop.rotation.z=sin(elapsed*19.0+index)*0.064 if fault else 0.0
   var glow:=prop.get_child(0) as MeshInstance3D if prop.get_child_count()>0 else null
   var raised:=smoothstep(float(index)*0.32,0.48+float(index)*0.32,power_age) if running else 0.0
   var base_mat:=prop.material_override as ShaderMaterial
   base_mat.set_shader_parameter("tint",Color("656e70").lerp(Color("e8dec8"),1.0 if fault else raised))
   if glow:
    glow.visible=(running and raised>0.0) or fault
    (glow.material_override as StandardMaterial3D).emission_energy_multiplier=(
     0.78+1.65*absf(sin(elapsed*26+index)) if fault else 1.08*raised*output)
  var circuit:=scenery.get_node_or_null("Circuit%d"%(index+1)) as MeshInstance3D
  if circuit:
   var mat:=circuit.material_override as ShaderMaterial
   mat.set_shader_parameter("painting",circuit_off if cut else circuit_on)
   mat.set_shader_parameter("tint",Color("adebff") if fault and fmod(elapsed,0.42)<0.19 else Color("a4b0b3"))
  if index>=3:
   var sparks:=scenery.get_node_or_null("Fault%d"%(index+1)) as MeshInstance3D
   if sparks:sparks.visible=fault and fmod(elapsed+index*0.19,0.42)<0.19
   var empty:=scenery.get_node_or_null("EmptySlot%d"%(index+1)) as MeshInstance3D
   if empty:empty.visible=cut
 for index in range(1,3):
  var light:=scenery.get_node_or_null("MonumentGlow%d"%index) as OmniLight3D
  if light:light.light_energy=1.40 if running and index==1 else (0.4*absf(sin(elapsed*23)) if signaled and not running else 0.0)
 for index in range(1,4):
  var light:=scenery.get_node_or_null("PoleGlow_%d"%index) as OmniLight3D
  var factor:=float(game.state.results.get("future.dim%d"%index,1.0))
  if light:light.light_energy=1.3*factor
  var pole:=scenery.get_node_or_null("LightPole_%d"%index) as MeshInstance3D
  if pole and pole.get_child_count()>0:
   var emission:=pole.get_child(0) as MeshInstance3D
   if emission and emission.material_override is StandardMaterial3D:
    emission.material_override.emission_energy_multiplier=1.4*factor
 var settings:=FuturePuzzle.quiet_settings(game.state)
 for entry in [["QuietCrates","box"],["QuietSpeaker","speaker"],["QuietBench","chair"]]:
  var item:=scenery.get_node_or_null(entry[0]) as Node3D
  if not item:continue
  if not item.has_meta("quiet_position"):
   item.set_meta("quiet_position",item.position)
   item.set_meta("quiet_angle",item.rotation.y)
  var variant:int=settings[entry[1]]
  if entry[1]=="speaker":
   item.rotation.y=float(item.get_meta("quiet_angle"))-deg_to_rad(float(variant)*25.0)
  else:
   var origin:Vector3=item.get_meta("quiet_position")
   var offsets: Array = [Vector3.ZERO,Vector3(-1.27,0,-0.31),Vector3(0.94,0,0.55)] if entry[1]=="box" else [Vector3.ZERO,Vector3(-1.27,0,-0.31),Vector3(2.65,0,0.23)]
   item.position=origin+Vector3(offsets[variant])
 var quiet_mix:=1.0
 if game.state.floor_id==1 and absf(game.state.x-1310)<320:
  var comfort:=FuturePuzzle.comfort(settings)
  quiet_mix=clampf(float(comfort.seat_sound)/55.0-0.48,0.40,1.0)
 game.sound.quiet_amount=quiet_mix
 if paper:PaperFoldGame.apply_pose(paper,game.state.trace("modern","paper_boat",{}),float(game.state.results.get("modern.paper_angle",10)))
 update_stickers()

func update_stickers() -> void:
 var placements:Array=game.state.results.get("future.stickers",[])
 var layout:Array=game.state.trace("future","lantern_stickers",[])
 var key:=str([placements,layout])
 if sticker_key==key:return
 sticker_key=key
 for node in path_stickers:node.queue_free()
 path_stickers.clear()
 var lamp:=scenery.get_node_or_null("KidTemplateLamp") as MeshInstance3D
 if not lamp:return
 if not layout.is_empty():
  var extent:Vector2=(lamp.mesh as QuadMesh).size
  for item in layout:
   var id:=int(item.sticker_id)
   var offset:=Vector3((float(item.pos[0])-0.5)*extent.x*0.64,(0.5-float(item.pos[1]))*extent.y*0.65,0.05+float(item.layer_order)*0.006)
   var tag:=Cosart.card(scenery,"PlacedSticker%d"%int(item.layer_order),"mg_10_lamp_stickers",StickerGame.STICKERS[id],
    lamp.position+offset,Color("fff1cc"),0.29*float(item.scale),0.0,false)
   if tag:
    tag.rotation_degrees.z=-float(item.rotation)
    path_stickers.append(tag)
  return
 var sticker_names:=["sticker_cat","sticker_fish","sticker_river","sticker_reeds","sticker_moon","sticker_star"]
 for index in range(mini(placements.size(),3)):
  var sticker_index:=int(placements[index])
  if sticker_index<0 or sticker_index>=sticker_names.size():continue
  var tag:=Cosart.card(scenery,"PlacedSticker%d"%index,"mg_10_lamp_stickers",sticker_names[sticker_index],
   Vector3(92.74+index*0.24,0.58+0.21*(index%2),-0.506),Color("fff1cc"),0.22,0.0,false)
  if tag:path_stickers.append(tag)
