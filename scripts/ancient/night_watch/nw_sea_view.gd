extends RefCounted

const Enemy=preload("res://scripts/ancient/night_watch/nw_enemy.gd")
const Motion=preload("res://scripts/ancient/night_watch/nw_motion.gd")

const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const ArtStage=preload("res://scripts/ancient/minigames/closeup_stage.gd")
const P=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const GOLD:=Color("f5cc74")
const PAPER:=Color("e9dfc7")
const WATER:=Color("8ccbc7")
const RED:=Color("ee876c")
const WRECK=preload("res://art/cosart/night_watch_bay/wreck_fragment.png")
const REEF=preload("res://art/cosart/night_watch_bay/sea_reef_rock.png")
const CURRENT=preload("res://art/cosart/night_watch_bay/sea_current_ribbon.png")
const FISH=preload("res://art/cosart/night_watch_bay/sea_lantern_lotus.png")
const WAVE=preload("res://art/cosart/mg_15_stone_skipping/ripple_01.png")
const FLAME=preload("res://art/cosart/night_watch_bay/vfx_pixel_explosion.png")
const BOARD_TOP:=66.0
const BOARD_BOTTOM:=362.0

var bay
var carrier:Node3D
var river:Node3D
var devices:Dictionary={}
var sprites:Dictionary={}
var locations:Dictionary={}
var visible_cells:Dictionary={}
var age:=0.0
var chain:MultiMeshInstance3D
var iron:StandardMaterial3D
var shot_surface:StandardMaterial3D
var shot_mesh:BoxMesh
var shot_embers:Array[Dictionary]=[]
var shots:Array[Dictionary]=[]
var rest_corners:Array[Vector3]=[]
var travel:Dictionary={}
var recoil:Dictionary={}
var sinks:Array[Dictionary]=[]
var wakes:Array[Dictionary]=[]
var arrows:Dictionary={}
var charge:Dictionary={}
var final_waves:Array[Vector3]=[]
var device_kick:Dictionary={}
var spot_origin:=Vector3.ZERO
var spot_heading:=Vector3.LEFT

func spotlight_weight(point:Vector3) -> float:
 var offset:=point-spot_origin
 var along:=offset.dot(spot_heading)
 if along<=0.0:return 0.0
 var across:=(offset-spot_heading*along).length()
 return (1.0-smoothstep(0.1,0.75+along*0.12,across))*(1.0-smoothstep(6.0,16.0,along))

func _init(scene) -> void:
 bay=scene
 river=bay.water
 carrier=bay.fleet
 if DisplayServer.get_name()!="headless":
  for pixel in [Vector2(168,BOARD_TOP),Vector2(686,BOARD_TOP),Vector2(108,BOARD_BOTTOM),Vector2(748,BOARD_BOTTOM)]:
   var origin:Vector3=bay.camera.project_ray_origin(pixel)
   var ray:Vector3=bay.camera.project_ray_normal(pixel)
   rest_corners.append(origin+ray*((0.026-origin.y)/ray.y))
  _install_chain()
  shot_surface=StandardMaterial3D.new()
  shot_surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  shot_surface.albedo_color=Color("ffb85a")
  shot_mesh=BoxMesh.new()
  shot_mesh.size=Vector3.ONE*0.17
  shot_mesh.material=shot_surface

func point(col:float,lane:float) -> Vector3:
 var depth:=lane/float(Sea.ROWS)
 if rest_corners.is_empty():return Vector3.ZERO
 var across:=col/float(Sea.COLS)
 return rest_corners[0].lerp(rest_corners[1],across).lerp(
  rest_corners[2].lerp(rest_corners[3],across),depth)+Vector3.UP*river.position.y

func anchor(cell:Vector2i) -> Vector3:
 return point(float(cell.x)+0.5,float(cell.y)+0.5)

func center(stage,cell:Vector2i) -> Vector2:
 return stage._world_point(anchor(cell))

func polygon(stage,cell:Vector2i) -> PackedVector2Array:
 var result:=PackedVector2Array()
 for v in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
  result.append(stage._world_point(point(cell.x+v.x,cell.y+v.y)))
 return result

func hit(stage,at:Vector2) -> Vector2i:
 # Ship flags protrude above their cell. Empty tiles also remain selectable.
 var board:Array=stage.rules.s.intent
 for index in range(board.size()-1,-1,-1):
  var card:Dictionary=board[index]
  var cell:Vector2i=card.get("sea_cell",Sea.NONE)
  if Sea.inside(cell) and ship_box(stage,card).has_point(at):return cell
 for y in range(Sea.ROWS-1,-1,-1):
  for x in range(Sea.COLS):
   var cell:=Vector2i(x,y)
   if Geometry2D.is_point_in_polygon(at,polygon(stage,cell)):return cell
 return Sea.NONE

func _id(card:Dictionary) -> int:
 return int(card.get("serial",-1))

func _art(id:String) -> Texture2D:
 var art:=P.threat_art(id)
 return load(ArtStage.ASSET_ROOT.path_join(art[0]).path_join(str(art[1])+".png"))

func _spawn(card:Dictionary,origin:Vector3) -> Sprite3D:
 var sprite:=Sprite3D.new()
 var appearance:String="T09" if card.get("disguised",false) else card.id
 sprite.set_meta("threat_id",appearance)
 sprite.texture=_art(appearance)
 sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
 sprite.alpha_scissor_threshold=0.2
 sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
 sprite.pixel_size=(6.63 if card.id=="T35" else 2.60)/maxf(sprite.texture.get_width(),sprite.texture.get_height())
 sprite.shaded=false
 if card.id=="T35":sprite.scale.y=0.74
 var art_stem:String=str(P.threat_art(appearance)[1])
 sprite.flip_h=(not art_stem.begins_with("v13_enemy_")) and (card.id in ["T03","T07","T13","T14","T15","T16","T18","T25","T26","T27","T30"])
 sprite.modulate=Color("c5dce6") if D.THREATS[card.id][1]=="水" else Color("f2eadc")
 sprite.position=origin
 carrier.add_child(sprite)
 return sprite

func tick(delta:float,board:Array,active:bool,shield:float,state:Dictionary) -> void:
 age+=delta
 carrier.visible=active
 if not active:
  for id in sprites: sprites[id].queue_free()
  for sink in sinks: sink.sprite.queue_free()
  sprites.clear()
  sinks.clear()
  locations.clear()
  travel.clear()
  recoil.clear()
  wakes.clear()
  arrows.clear()
  charge.clear()
  device_kick.clear()
  for shot in shots:shot.mesh.queue_free()
  shots.clear()
  shot_embers.clear()
  return
 if chain!=null:_tension_chain(shield)
 _fly_shots(delta)
 _sync_devices(state.devices)
 _tick_motion(delta)
 visible_cells.clear()
 for card in board:
  var cell:Vector2i=card.get("sea_cell",Sea.NONE)
  if not Sea.inside(cell):continue
  var id:=_id(card)
  var destination:=anchor(cell).lerp(anchor(cell+Sea.RIGHT),0.5) if card.id=="T35" else anchor(cell)
  visible_cells[id]=true
  if sprites.has(id) and sprites[id].get_meta("threat_id")!=("T09" if card.get("disguised",false) else card.id):
   sprites[id].queue_free()
   sprites.erase(id)
  if not sprites.has(id):
   sprites[id]=_spawn(card,destination)
   locations[id]=destination
  var sprite:Sprite3D=sprites[id]
  var before:Vector3=locations[id]
  var moving:Dictionary=travel.get(id,{})
  if moving.is_empty() or (moving.goal as Vector3).slide(Vector3.UP).distance_to(destination.slide(Vector3.UP))>0.04:
   moving={"start":before,"goal":destination,"age":0.0,"wake":0.0}
   travel[id]=moving
  moving.goal=destination
  moving.age=minf(Motion.SAIL_DURATION,float(moving.age)+delta)
  var phase:=float(moving.age)/Motion.SAIL_DURATION
  var after:Vector3=(moving.start as Vector3).lerp(destination,Motion.sail(phase))
  after.y=destination.y
  locations[id]=after
  var intent:=Enemy.intent(card,state)
  var imminent:bool=(card.id=="T26" and intent.action=="wait") or ((intent.force>0 or intent.snuff>0) and (card.id not in Sea.SHORE_RAM or cell.x==Sea.GATE_COL))
  var bob:=0.63*sin(age*2.7+id*1.9)+0.27*sin(age*4.3+id*2.17)+0.10*sin(age*6.1+id*0.79)
  var stride:=sin(phase*PI) if before.distance_to(after)>0.01 else 0.0
  if age>=float(moving.wake):
   moving.wake=age+(0.075 if stride>0.12 or imminent else 0.15)
   var direction:=Vector3.RIGHT if stride<=0.12 else (destination-(moving.start as Vector3)).normalized()
   var stern:=after-direction*0.66+Vector3(0,0,sin(age*11.0+id)*0.17)
   wakes.append({"at":stern,"age":0.0,"force":imminent})
  var kick:Dictionary=recoil.get(id,{})
  var offset:=Vector3.ZERO
  var roll:=0.0
  if not kick.is_empty():
   var u:=float(kick.age)/0.30
   offset=_recoil_offset(kick)
   roll=sin(u*TAU)*(1.0-u)*0.21
  sprite.position=after+Vector3(0.0,sprite.texture.get_height()*sprite.pixel_size*0.39*sprite.scale.y+0.07+bob*0.086+stride*0.15,0.0)+offset
  sprite.rotation.z=bob*0.037+stride*0.095+roll+(sin(age*8.7+id)*0.038 if imminent else 0.0)
  sprite.rotation.x=sin(age*2.13+id*2.31)*0.025
  sprite.rotation.y=sin(phase*TAU)*0.055 if absf(destination.z-(moving.start as Vector3).z)>0.2 else sin(age*1.61+id)*0.012
  sprite.modulate=Color.WHITE if not kick.is_empty() and not kick.lunge and kick.age<0.075 else (Color("cfc09e") if D.THREATS[card.id][1]=="水" else Color("f3debd"))
  sprite.modulate=sprite.modulate.lerp(Color(1.48,1.17,0.77),spotlight_weight(after)*0.38)
  if card.id=="T36":sprite.position.y-=0.54 if Grid.submerged(state,card) else 0.0
 for id in sprites.keys():
  if visible_cells.has(id):continue
  sprites[id].queue_free()
  sprites.erase(id)
  locations.erase(id)
  travel.erase(id)
  recoil.erase(id)

func lunge(serial:int,toward:Vector3) -> void:
 if sprites.has(serial):recoil[serial]={"dir":toward*0.58,"age":0.0,"lunge":true}

func in_motion() -> bool:
 if not shots.is_empty() or not sinks.is_empty():return true
 return travel.values().any(func(move):return float(move.age)<Motion.SAIL_DURATION and (move.start as Vector3).distance_squared_to(move.goal)>0.025)

func knock(serial:int,away:Vector3) -> void:
 if not sprites.has(serial):return
 var lead:=_recoil_offset(recoil.get(serial,{}))
 recoil[serial]={"dir":away.limit_length(2.1),"age":0.0,"start":lead,"lunge":false}

func _recoil_offset(kick:Dictionary) -> Vector3:
 if kick.is_empty():return Vector3.ZERO
 var direction:Vector3=kick.dir
 if kick.lunge:return direction*smoothstep(0.0,0.12,float(kick.age))
 var u:=clampf(float(kick.age)/0.30,0,1)
 var carry:Vector3=kick.start
 return carry*(1.0-smoothstep(0.0,0.53,u))+direction*sin(u*TAU)*pow(1.0-u,2)*0.94

func retire(serial:int) -> void:
 if not sprites.has(serial):return
 var sprite:Sprite3D=sprites[serial]
 sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
 sinks.append({"sprite":sprite,"at":sprite.position,"water":locations[serial],"age":0.0})
 sprites.erase(serial)
 locations.erase(serial)
 travel.erase(serial)
 recoil.erase(serial)

func sink_motion(stage) -> void:
 for point in final_waves:
  var at:Vector2=stage._world_point(point)
  stage.juice.ring(at,Color("ddf4ec"),55.0,0.75,0.32)
  stage.juice.impact(at,Color("ddf4ec"),21,87,-30)
 final_waves.clear()

func _tick_motion(delta:float) -> void:
 for i in range(sinks.size()-1,-1,-1):
  var item:=sinks[i]
  item.age+=delta
  var u:=clampf(float(item.age)/0.55,0.0,1.0)
  var sprite:Sprite3D=item.sprite
  sprite.position=(item.at as Vector3)-Vector3.UP*1.65*pow(u,1.55)
  sprite.rotation.z=-deg_to_rad(22.0)*smoothstep(0.04,0.67,u)
  var light:=Color(1.65,1.57,1.45) if u<0.15 else Color("a3abac")
  sprite.modulate=Color(light,1.0-smoothstep(0.49,0.99,u))
  if u>=1.0:
   final_waves.append(item.water)
   sprite.queue_free()
   sinks.remove_at(i)
 for i in range(wakes.size()-1,-1,-1):
  wakes[i].age+=delta
  if wakes[i].age>=0.48:wakes.remove_at(i)
 for id in recoil.keys():
  recoil[id].age+=delta
  if recoil[id].age>=0.30:recoil.erase(id)
 for cell in charge.keys():
  charge[cell]-=delta
  if charge[cell]<=0:charge.erase(cell)

func arm_mine(cell:Vector2i) -> void:
 charge[cell]=0.08

func stick_arrow(cell:Vector2i) -> void:
 arrows[cell]=mini(int(arrows.get(cell,0))+1,8)
 device_kick[cell]=age

func _sync_devices(board:Dictionary) -> void:
 for tile in devices.keys():
  if charge.has(tile) or (board.has(tile) and devices[tile].get_meta("device_id")==board[tile].id):continue
  arrows.erase(tile)
  device_kick.erase(tile)
  devices[tile].queue_free()
  devices.erase(tile)
 for tile in board:
  var id:String=board[tile].id
  if not devices.has(tile):
   var sprite:=Sprite3D.new()
   sprite.set_meta("device_id",id)
   sprite.texture=load(ArtStage.ASSET_ROOT.path_join("night_watch_bay").path_join(Grid.DEVICES[id][2]+".png"))
   sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
   sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
   sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
   sprite.alpha_scissor_threshold=0.19
   sprite.pixel_size=(2.57 if id=="lay_straw" else 1.90)/sprite.texture.get_width()
   sprite.modulate=Color("f1dbb2")
   carrier.add_child(sprite)
   devices[tile]=sprite
  var at:=anchor(tile)
  var sprite:Sprite3D=devices[tile]
  sprite.position=at+Vector3(0,0.40+sin(age*4.2+tile.x)*0.065,0)
  var rebound:=clampf((age-float(device_kick.get(tile,-1e6)))/0.28,0,1)
  sprite.rotation.z=sin(age*2.8+tile.y)*0.037+sin(rebound*TAU)*(1.0-rebound)*0.22
  if id=="lay_mine":
   sprite.scale=Vector3.ONE
   sprite.modulate=Color("f1dbb2").lerp(Color("ef6751"),pow(maxf(0.0,sin(age*5.8)),4)*0.82)
 for tile in charge:
  if devices.has(tile):
   devices[tile].scale=Vector3.ONE*(0.45+float(charge[tile])/0.08*0.55)
   devices[tile].modulate=Color("ff8952")

func _install_chain() -> void:
 chain=MultiMeshInstance3D.new()
 chain.name="IronHarborChain"
 chain.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var mesh:=TorusMesh.new()
 mesh.inner_radius=0.090
 mesh.outer_radius=0.155
 mesh.rings=10
 mesh.ring_segments=5
 var links:=MultiMesh.new()
 links.mesh=mesh
 links.transform_format=MultiMesh.TRANSFORM_3D
 links.instance_count=36
 chain.multimesh=links
 iron=StandardMaterial3D.new()
 iron.albedo_color=Color("adc0b9")
 iron.metallic=0.45
 iron.roughness=0.64
 iron.emission_enabled=true
 iron.emission=Color("5fbcb1")
 chain.material_override=iron
 carrier.add_child(chain)

func _tension_chain(shield:float) -> void:
 chain.visible=true
 var tension:=clampf(shield/24.0,0.0,1.0)
 iron.emission_energy_multiplier=0.09+0.26*tension
 for i in range(chain.multimesh.instance_count):
  var share:=float(i%12)/11.0
  var lane:=i/12
  var z:float=bay.LANES[lane]+(1.09 if lane==1 else 0.0)
  var x:float=bay.FRONT-(0.64 if lane==1 else 0.58)-1.24
  var at:Vector3=bay.fortress.to_global(Vector3(x,0.22+0.08*tension-sin(share*PI)*(0.20-0.12*tension),z+lerpf(-1.32,1.32,share)))
  var axis:=Basis(Vector3.FORWARD,PI*0.5 if i%2==0 else 0.0)
  chain.multimesh.set_instance_transform(i,Transform3D(axis,at))

func muzzle(lane:int) -> Vector3:
 return bay.guns[clampi(lane,0,Sea.ROWS-1)].global_position

func fire(cell:Vector2i,origin:Vector3) -> void:
 if shot_mesh==null or not Sea.inside(cell):return
 var bolt:=MeshInstance3D.new()
 bolt.mesh=shot_mesh
 bolt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bolt.position=origin
 bolt.hide()
 carrier.add_child(bolt)
 shots.append({"mesh":bolt,"origin":origin,"goal":anchor(cell),"time":0.0,"trail":0.0})

func _fly_shots(delta:float) -> void:
 for i in range(shot_embers.size()-1,-1,-1):
  if age>=shot_embers[i].until:shot_embers.remove_at(i)
 for i in range(shots.size()-1,-1,-1):
  var shot:=shots[i]
  shot.time+=delta
  var bolt:MeshInstance3D=shot.mesh
  if shot.time<0:continue
  var t:=smoothstep(0.0,1.0,clampf(float(shot.time)/Motion.SHOT_DURATION,0,1))
  bolt.show()
  bolt.position=(shot.origin as Vector3).lerp(shot.goal,t)+Vector3.UP*2.6*4.0*t*(1.0-t)
  if shot.time>=shot.trail and t<0.98 and delta>0:
   shot.trail=shot.time+0.016
   shot_embers.append({"at":bolt.position,"until":age+0.24,"seed":shot.time+t})
  if t>=1.0:
   bolt.queue_free()
   shots.remove_at(i)

func ship_box(stage,card:Dictionary) -> Rect2:
 var cell:Vector2i=card.get("sea_cell",Sea.NONE)
 if not Sea.inside(cell):return Rect2()
 var floor_position:Vector3=locations.get(_id(card),anchor(cell))
 var base:Vector2=stage._world_point(floor_position)
 var top:Vector2=stage._world_point(floor_position+Vector3(0,1.56,0))
 var half:=86.0 if card.id=="T35" else 37.0
 return Rect2(Vector2(base.x-half,minf(top.y-12,base.y-25)),Vector2(half*2,maxf(30,base.y-top.y+19)))

func draw_board(stage,state:Dictionary,board:Array,cursor:Vector2i,preview:Dictionary) -> void:
 for ship in board:
  var tile:Vector2i=ship.get("sea_cell",Sea.NONE)
  if not Sea.inside(tile):continue
  var linked:int=ship.get("chained_group",-1)
  if linked>=0 and int(ship.get("serial",-1))<linked and int(ship.get("chain_until",0))>=int(state.round):
   for other in board:
    if int(other.get("serial",-1))!=linked:continue
    var start:=center(stage,tile)-Vector2(0,10)
    var end:=center(stage,other.sea_cell)-Vector2(0,10)
    var span:=maxi(2,roundi(start.distance_to(end)/8.0))
    for i in range(span):
     var a:=start.lerp(end,float(i)/span)
     var b:=start.lerp(end,float(i+0.65)/span)
     stage.draw_line(a,b,GOLD.darkened(0.32+0.16*sin(age*5.0+i)),2,true)
  if ship.has("hooked_card"):
   stage._chip(Rect2(center(stage,tile)-Vector2(46,39),Vector2(92,15)),str(ship.hooked_card.name),GOLD,10)
 var lit:=Sea.lit_cells(state)
 var area:Array=preview.get("sea_area",[]) if preview.get("ok",false) else []
 var effects:Array=preview.get("sea_events",[]) if preview.get("ok",false) else []
 var danger:Array=[]
 for event in effects:
  if event.kind=="blast":
   for tile in event.area:
    if not tile in danger:danger.append(tile)
 var active:Dictionary=stage.tactical_cells(cursor)
 for y in range(Sea.ROWS):
  for x in range(Sea.COLS):
   var cell:=Vector2i(x,y)
   var corners:=polygon(stage,cell)
   _terrain(stage,state,cell,cell in lit)
   var at:=center(stage,cell)
   if active.has(cell) or cell in area or cell in danger:
    var tint:Color=RED if cell in danger else active.get(cell,stage.tactical_tint())
    _ink_cell(stage,corners,at,tint,cell==cursor,cell in area or cell in danger)
   elif not Sea.inside(cursor) and active.is_empty():
    stage.draw_rect(Rect2(at.round(),Vector2(2,1)),Color(GOLD,0.06))
 if Sea.inside(cursor) and (stage.selected<0 or active.has(cursor) or cursor in area):
  var at:=center(stage,cursor)
  var wave:=fposmod(age*0.9,1.0)
  var size:=Vector2(26,9)*(0.65+wave*0.8)
  stage.draw_texture_rect(WAVE,Rect2(at-size*0.5,size),false,Color(WATER,0.49*(1.0-wave)))
 for y in range(Sea.ROWS):
  var at:Vector2=stage._world_point(point(0.05,y+0.5))
  var lx:float=maxf(at.x+4.0,152.0)
  var ly:float=at.y-(8.0 if y==Sea.ROWS-1 else 0.0)
  var label:String=Sea.LANES[y]
  var lw:float=float(stage.width(label,10))+10.0
  stage.draw_rect(Rect2(lx-4.0,ly-1.0,lw,14.0),Color(0.05,0.08,0.12,0.52))
  stage.text(label,Vector2(lx,ly+10.0),10,Color(PAPER,0.88))
 for x in range(Sea.COLS):
  var at:Vector2=stage._world_point(point(x+0.5,float(Sea.ROWS)))
  var col_y:float=minf(at.y+8.0,342.0)
  var label:String=["外海","远水","中湾","近礁","门前"][x]
  var lw:float=float(stage.width(label,10))+10.0
  stage.draw_rect(Rect2(at.x-lw*0.5,col_y-10.0,lw,13.0),Color(0.05,0.08,0.12,0.48))
  stage.center(label,Vector2(at.x,col_y),10,Color(PAPER,0.86))
 _wake_and_flags(stage,board,state)
 for spark in shot_embers:
  var u:=clampf(1.0-(float(spark.until)-age)/0.24,0,1)
  var at:Vector2=stage._world_point(spark.at)+Vector2(sin(float(spark.seed)*84)*u*12,u*13)
  var tint:=Color("ffe395").lerp(Color("e46b3e"),u)
  stage.draw_rect(Rect2(at.round(),Vector2(5,3)*(1.0-u*0.70)),Color(tint,1.0-u))
 for i in range(16+int(state.watch)*8):
  var drop:=fposmod(age*(1.02+(i%5)*0.10)+i*0.1939,1.0)
  if drop>0.62:continue
  var xy:=Vector2(fposmod(i*0.618034+floorf(age*(1.02+(i%5)*0.10)+i*0.1939)*0.287,1.0),fposmod(i*0.38205+floorf(age)*0.134,1.0))
  var at:Vector2=stage._world_point(point(xy.x*Sea.COLS,xy.y*Sea.ROWS))
  var size:=Vector2(34,12)*(0.20+drop)
  stage.draw_texture_rect(WAVE,Rect2((at-size*0.5).round(),size),false,Color(WATER,(0.62-drop)*0.56))
 for serial in travel:
  var move:Dictionary=travel[serial]
  if move.age>=Motion.SAIL_DURATION or (move.start as Vector3).distance_squared_to(move.goal)<0.05:continue
  var direction:Vector3=(move.goal-move.start).normalized()
  var bow:Vector3=locations[serial]+direction*0.66
  var side:=direction.cross(Vector3.UP)*0.32
  var nose:Vector2=stage._world_point(bow)
  var fade:=sin(PI*clampf(float(move.age)/Motion.SAIL_DURATION,0,1))
  for sign in [-1,1]:
   stage.draw_line(nose,stage._world_point(bow-direction*0.54+side*sign),Color("d5eee7",fade*0.73),1.0)
 for wake in wakes:
  var u:=float(wake.age)/0.48
  var at:Vector2=stage._world_point(wake.at-Vector3.RIGHT*u*0.72)
  stage.draw_texture_rect(WAVE,Rect2(at-Vector2(12+u*14,3),Vector2(24+u*28,6+u*7)),false,Color("dcf6ed",(0.76 if wake.force else 0.48)*(1-u)))
 for cell in arrows:
  if not devices.has(cell):continue
  var at:Vector2=stage._world_point(devices[cell].position)
  for i in range(int(arrows[cell])):
   var tip:=at+Vector2(-14+i*4,sin(i*2.37)*5)
   stage.draw_line(tip.round(),(tip-Vector2(8,10)).round(),Color("efd6a2"),1)
   stage.draw_line((tip-Vector2(8,10)).round(),(tip-Vector2(11,10)).round(),Color("b94838"),2)
 for sink in sinks:
  var at:Vector2=stage._world_point(sink.sprite.position)
  for i in range(5):
   var u:=fposmod(float(sink.age)*2.4+i*0.19,1.0)
   var puff:=at+Vector2(sin(i*7.5)*u*13,-6-u*26)
   stage.draw_texture_rect_region(FLAME,Rect2(puff-Vector2(8,8),Vector2(16,18)*(0.72+u)),Rect2(128,0,64,72),Color("312e33",0.53*(1-u)))
 for event in effects:
  if event.kind in ["push","advance","collision"]:_arrow(stage,center(stage,event.from),center(stage,event.cell),GOLD if event.kind!="collision" else RED)
  if event.kind in ["collision","reef"]:
   var at:=center(stage,event.cell)
   stage._chip(Rect2(at-Vector2(42,5),Vector2(84,15)),"碰撞打断！" if event.kind=="collision" else "撞礁打断 · 破甲",RED,10)

func _ink_cell(stage,corners:PackedVector2Array,at:Vector2,tint:Color,focused:bool,affected:bool) -> void:
 var breath:=sin(age*2.4+at.x*0.032)*1.8
 var opacity:=(0.73 if focused else (0.50 if affected else 0.28))
 var pool:=PackedVector2Array()
 var bounds:=Rect2(corners[0],Vector2.ZERO)
 for vertex in corners:
  pool.append(at.lerp(vertex,0.89)+Vector2(0,breath))
  bounds=bounds.expand(vertex)
 for layer in [0.43,0.56,0.70,0.84,0.96]:
  var wash:=PackedVector2Array()
  for j in range(18):
   var angle:=TAU*float(j)/18.0
   var ink:=0.86+sin(angle*3.0+at.y*0.05+age*1.2)*0.12
   var offset:Vector2=Vector2(cos(angle),sin(angle))*bounds.size*0.48*layer*ink
   wash.append((at+offset+Vector2(0,breath)).round())
  stage.draw_colored_polygon(wash,Color(tint,opacity*0.09))
 for i in range(pool.size()):
  var tip:Vector2=pool[i]
  var previous:Vector2=pool[posmod(i-1,pool.size())]
  var next:Vector2=pool[(i+1)%pool.size()]
  stage.draw_polyline(PackedVector2Array([tip.lerp(previous,0.17).round(),tip.round(),tip.lerp(next,0.15).round()]),Color(tint,opacity),2 if focused else 1)

func draw_target_steps(stage,origin:Vector2i,card:Dictionary,state:Dictionary) -> void:
 _ink_cell(stage,polygon(stage,origin),center(stage,origin),GOLD,true,true)
 stage.center("起始格已锁定",center(stage,origin)+Vector2(0,-20),11,GOLD)
 var tile:Vector2i=stage.sea_cursor
 if Sea.inside(tile) and tile!=origin and Grid.placement_error(state,card,origin,tile).is_empty():
  _arrow(stage,center(stage,origin),center(stage,tile),Color(WATER,0.66))

func _terrain(stage,state:Dictionary,cell:Vector2i,lit:bool) -> void:
 var at:=center(stage,cell)
 var land:Dictionary=state.terrain.get(cell,{})
 if state.get("weather","")=="storm" and state.get("lightning_cell",Sea.NONE)==cell:
  var shine:=0.50+0.28*sin(age*6.1)
  var mark:=_oval(at,Vector2(38,14),20)
  mark.append(mark[0])
  stage.draw_colored_polygon(mark,Color("132738",0.36))
  stage.draw_polyline(mark,Color("83c4ec",shine*0.78),1.5)
  for i in range(9):
   var phase:=fposmod(age*0.88+float(i)*0.117,1.0)
   var angle:=phase*TAU
   var p:=(at+Vector2(cos(angle)*38.0,sin(angle)*13.0)).round()
   var flicker:=pow(maxf(0.0,sin(age*(13.0+i)+float(i)*2.37)),2.0)
   stage.draw_rect(Rect2(p,Vector2(2,2)),Color("e9fbff",flicker*0.92))
   if flicker>0.64:
    stage.draw_polyline(PackedVector2Array([p,p+Vector2(2,-4),p+Vector2(3,-3),p+Vector2(6,-7)]),Color("87cbfb",flicker),1.0)
  stage.center("落雷 · 本回合末",at+Vector2(0,28),10,Color("c9ecfb"))
 if state.fire.has(cell):
  var frame:=int(age*7.0+cell.x)%2
  for i in range(4):
   var t:=age*3.0+float(i)*1.7+cell.y
   var ember:=fposmod(t*0.50,1.0)
   var source:=at+Vector2(-36+i*21,4+sin(i*2.4)*7)
   stage.draw_texture_rect_region(FLAME,Rect2(source+Vector2(-6,-14+sin(t)*4),Vector2(22,25)),Rect2(((frame+i)%2)*64,0,64,72),Color(1+stage.beat_pulse*0.12,0.85+stage.beat_pulse*0.08,0.7,0.80))
   stage.draw_rect(Rect2((source+Vector2(ember*11,-28*ember)).round(),Vector2.ONE*2),Color("ffb764",1-ember))
   stage.draw_texture_rect_region(FLAME,Rect2(source+Vector2(ember*8,-13-ember*18),Vector2(13,15)),Rect2(128,0,64,72),Color("3a3537",0.44*(1-ember)))
  stage.center("火海 · 灼烧",at+Vector2(0,23),9,Color("ffb764"))
 if Sea.fogged(state,cell):
  stage.draw_texture_rect(CURRENT,Rect2(at+Vector2(-47,-11),Vector2(92,26)),false,Color(0.71,0.91,0.90,0.37))
 if state.devices.has(cell):
  var device:Dictionary=state.devices[cell]
  stage.center(Grid.DEVICES[device.id][0]+(" · 遗留" if device.get("carried",false) else ""),at+Vector2(0,20),9,GOLD)
  if device.max_hp>1:
   stage._oil_bar(Rect2(at+Vector2(-13,24),Vector2(26,3)),float(device.hp)/float(device.max_hp),Color("a3bd9b"))
 if land.get("kind")=="reef":
  if land.has("wreck"):
   stage.draw_texture_rect_region(WRECK,Rect2(at+Vector2(-43,-30),Vector2(86,57)),Rect2((cell.x%2)*72,0,72,48))
   for i in range(4):
    var ember:=fposmod(age*0.5+i*0.26,1.0)
    var offset:=Vector2(8+i*4-ember*18,-5-ember*18)
    stage.draw_rect(Rect2((at+offset).round(),Vector2(2,2)),Color("c48350",0.65*(1-ember)))
  else:stage.draw_texture_rect(REEF,Rect2(at+Vector2(-27,-13),Vector2(54,30)),false,Color.WHITE)
  var lap:=fposmod(age*1.17+cell.x*0.37,1.0)
  stage.draw_texture_rect(WAVE,Rect2(at+Vector2(-26-lap*7,2),Vector2(52+lap*14,10+lap*7)),false,Color(WATER,sin(lap*PI)*0.75))
  stage.center("沉船残骸" if land.has("wreck") else "暗礁",at+Vector2(0,23),10,Color("f2c1aa"))
 elif land.get("kind")=="current":
  var d:Vector2i=land.dir
  var across:Vector2=stage._world_point(point(float(cell.x)+0.5+float(d.x)*0.35,float(cell.y)+0.5+float(d.y)*0.38))-at

  var direction:=across.normalized()
  stage.draw_set_transform(at.round(),direction.angle(),Vector2(1.0,0.73))
  for i in range(3):
   var travel_phase:=fposmod(age*0.52+i/3.0,1.0)
   stage.draw_texture_rect(CURRENT,Rect2(-42+travel_phase*53,-10,31,20),false,Color(WATER,sin(travel_phase*PI)*0.75))
  stage.draw_set_transform(Vector2.ZERO)
  stage.center("暗流",at+Vector2(0,25),10,WATER)
 if lit:
  var shimmer:=0.16+0.07*sin(age*2.8+float(cell.x)*0.9+float(cell.y)*1.4)
  for k in range(3):
   var dy:=-6.0+float(k)*6.0
   var drift:=sin(age*2.0+float(k)*1.7+float(cell.x))*6.0
   var half_w:=20.0-absf(float(k-1))*5.0
   var p0:=(at+Vector2(-half_w+drift,dy)).round()
   var p1:=(at+Vector2(half_w+drift,dy)).round()
   stage.draw_line(p0,p1,Color(1.0,0.80,0.42,shimmer*(1.1-float(k)*0.18)),2.0 if k==1 else 1.0)
  var mote_x:=fposmod(age*14.0+float(cell.x)*19.0+float(cell.y)*11.0,44.0)-22.0
  var mote_y:=sin(age*3.1+float(cell.x)+float(cell.y))*5.0
  stage.draw_rect(Rect2((at+Vector2(mote_x,mote_y)).round(),Vector2(2,2)),Color("ffe6a8",0.45+0.25*sin(age*4.2+float(cell.x))))
  if cell.x==4 and not state.devices.has(cell) and not state.fire.has(cell) and land.is_empty():
   stage.center("鱼灯照道",at+Vector2(0,22),8,Color("ffe2a0",0.78))

func _wake_and_flags(stage,board:Array,state:Dictionary) -> void:
 for card in board:
  var tile:Vector2i=card.get("sea_cell",Sea.NONE)
  if not Sea.inside(tile):continue
  var base:Vector2=stage._world_point(locations.get(_id(card),anchor(tile)))
  for j in range(5):
   var wave:=fposmod(age*26+float(j)*9.2,46.0)
   var p:=(base+Vector2(-wave+7,6+float(j%2)*3.0+sin(wave*0.21)*3.4)).round()
   stage.draw_line(p,p+Vector2(11-wave*0.12,0),Color(WATER,0.65*(1.0-wave/48)),1)
  var r:=ship_box(stage,card)
  var at:=Vector2(r.get_center().x,r.position.y)
  var action:Dictionary=stage.rules.threat_intent(card)
  var charging:bool=card.id=="T26" and action.action=="wait"
  if action.snuff>0 or (action.force>0 and card.id not in Sea.SHORE_RAM) or card.get("scorch",0)>0:
   for j in range(7):
    var phase:=fposmod(age*(1.2+(j%3)*0.3)+j*0.29+float(card.get("serial",0))*0.13,1.0)
    var ember:=base+Vector2(13-phase*27+sin(j*9.3)*5,-12-phase*28)
    stage.draw_rect(Rect2(ember.round(),Vector2(2,2)),Color(Color("ffbc71").lerp(RED,phase),0.84*(1.0-phase)))
    if j<3:
     var smoke_size:=Vector2(14,18)*(0.52+phase)
     stage.draw_texture_rect_region(FLAME,Rect2(ember-smoke_size*0.5,smoke_size),Rect2(128,0,64,72),Color("4c3939",sin(phase*PI)*0.42))
  var glyph:=P.Icon.LANTERN if D.THREATS[card.id][1]=="民" else P.Icon.SHIELD
  if action.force>0:glyph=P.Icon.SWORD
  elif action.snuff>0 or action.action in ["oil","snuff_fish"]:glyph=P.Icon.FIRE
  elif action.action in ["sail","gust","eddy"]:glyph=P.Icon.WIND
  var badge:=Rect2(at+Vector2(-39,-1-stage.beat_pulse*2.0),Vector2(19,19))
  stage._coin(badge)
  stage._icon(P.Icon.SWORD if charging else glyph,badge.grow(-3),RED if charging or action.force>0 or action.snuff>0 else GOLD)
  if action.force>0 or action.snuff>0:stage.text(str(action.force if action.force>0 else action.snuff),badge.position+Vector2(17,15),10,RED)
  if charging:stage.text("蓄",badge.position+Vector2(-11,12),9,RED)
  var armor:int=card.get("armor",0)
  if card.force>0 and not card.get("disguised",false):
   var meter:=Rect2(at+Vector2(-17,5),Vector2(46,5))
   if armor>0:
    stage.draw_rect(meter.grow(2),Color("3a5364"))
    stage.draw_rect(meter.grow(2),Color("b4c9cb"),false,1.0)
   stage._oil_bar(meter,float(card.force)/float(D.THREATS[card.id][2]),RED)
   if stage.preview_data.get("ok",false):
    var remaining:=0
    for foe in stage.preview_data.state.intent:
     if _id(foe)==_id(card):remaining=int(foe.force);break
    var fraction:=clampf(float(remaining)/float(D.THREATS[card.id][2]),0,1)
    var old_fraction:=clampf(float(card.force)/float(D.THREATS[card.id][2]),0,1)
    if remaining<int(card.force):stage.draw_rect(Rect2(meter.position+Vector2(meter.size.x*fraction,0),Vector2(meter.size.x*(old_fraction-fraction),5)),Color(1,0.85,0.48,0.6+stage.beat_pulse*0.3))
   stage.text(str(card.force),meter.end+Vector2(3,0),9,PAPER)
   if armor>0:stage.text("甲%d"%armor,meter.position+Vector2(2,-3),8,Color("e4edf0"))
  if card.get("sea_cell",Sea.NONE)==stage.sea_cursor or Rect2(17,218,164,28).has_point(stage._status_pointer(stage.mouse_at)):
   if action.force>0 or action.snuff>0:
    var destination:Vector2=stage._world_point(stage.World.GATE)
    for device_tile in state.devices:
     if state.devices[device_tile].id=="lay_straw" and action.action in ["cannon","ignite","inferno","stone_projectile","pierce"]:destination=stage._world_point(point(device_tile.x,device_tile.y));break
    _arrow(stage,at+Vector2(0,30),destination,RED)
  var tags:=PackedStringArray()
  var index:=board.find(card)
  if stage.rules.Enemy.covered({"intent":board},index):tags.append("掩护")
  if int(card.get("stun",0))>0:tags.append("眩晕")
  elif int(card.get("vulnerable",0))>0:tags.append("破绽 %d"%card.vulnerable)
  if int(card.get("delay",0))>0:tags.append("定身")
  if Grid.submerged(state,card):tags.append("潜水")
  if card.id=="T35":tags.append("双格")
  if int(card.get("scorch",0))>0:tags.append("灼烧 %d"%card.scorch)
  var aimed:bool=stage.selected>=0 and stage.target==index and not stage.view_neutral(index)
  if aimed and stage.preview_data.get("ok",false):
   var foe_index:int=stage.preview_data.state.intent.find_custom(func(foe):return _id(foe)==_id(card))
   var remaining:int=0 if foe_index<0 else int(stage.preview_data.state.intent[foe_index].force)
   var hit_label:="可击沉" if foe_index<0 else ("预计驱离 %d"%maxi(0,int(card.force)-remaining))
   var aim:=at+Vector2(0,22)
   stage.draw_arc(aim,8,0,TAU,20,RED,2,true)
   stage.draw_line(aim-Vector2(11,0),aim+Vector2(11,0),RED,1.5,true)
   stage.draw_line(aim-Vector2(0,11),aim+Vector2(0,11),RED,1.5,true)
   stage._chip(Rect2(aim+Vector2(-44,12),Vector2(88,16)),hit_label,RED,10)
  elif not tags.is_empty() and (card.get("sea_cell",Sea.NONE)==stage.sea_cursor or "眩晕" in tags or "定身" in tags):
   stage.center(" · ".join(tags),at+Vector2(7,21),9,PAPER)

func _arrow(stage,origin:Vector2,goal:Vector2,tint:Color) -> void:
 var v:=(goal-origin).normalized()
 var normal:=v.orthogonal()
 for i in range(7):
  var a:=origin.lerp(goal,float(i)/7.0)
  var b:=origin.lerp(goal,(i+0.64)/7.0)
  stage.draw_line(a.round(),b.round(),Color(tint,0.85),1.0)
 for side in [-1,1]:
  stage.draw_line(goal.round(),(goal-v*7+normal*4*side).round(),tint,1.0)

func _oval(at:Vector2,size:Vector2,steps:int) -> PackedVector2Array:
 var shape:=PackedVector2Array()
 for i in range(steps):
  shape.append((at+Vector2.from_angle(TAU*float(i)/steps)*size).round())
 return shape

func draw_wave_preview(stage,state:Dictionary,pointer:Vector2) -> void:
 var previews:Array=state.get("wave_waiting",[])+state.get("next_wave_preview",[])
 var used:={}
 for item in previews:
  var lane:int=item.row
  var index:int=used.get(lane,0)
  used[lane]=index+1
  var point:=center(stage,Vector2i(0,lane))+Vector2(4+index*82,22)
  var picture:=Rect2(point-Vector2(42,17),Vector2(30,22))
  stage.draw_texture_rect(_art(item.id),picture,false,Color(0.72,0.85,0.89,0.46))
  var label:=Rect2(point-Vector2(13,12),Vector2(90,17))
  stage._chip(label,"下波 · "+str(D.THREATS[item.id][0]),GOLD)
  if label.grow(3).has_point(pointer) or picture.has_point(pointer):
   var hint:=Rect2(label.position+Vector2(0,21),Vector2(286,33))
   stage._notice(hint)
   stage._fit("外海增援 · "+str(D.THREATS[item.id][0])+" · 航道 "+Sea.LANES[clampi(lane,0,Sea.LANES.size()-1)],hint.position+Vector2(8,13),263,10,GOLD)
   stage._fit(str(item.intent)+" · "+str(D.THREATS[item.id][7]),hint.position+Vector2(8,26),263,9,PAPER)

const RackPattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const RACK_FISH=preload("res://art/cosart/prop_01_fish_lantern/fish_lit.png")
const RACK_BONE=preload("res://art/cosart/prop_01_fish_lantern/fish_unfinished.png")

func lantern_box(stage,cell:int) -> Rect2:
 var row:=RackPattern.lane(cell)
 var side:=RackPattern.side(cell)
 var shore:Vector2=stage._world_point(point(5.04,float(row)+0.50))
 return Rect2(Vector2(clampf(shore.x+13.0,700.0,793.0)+side*35.0,shore.y-21.0),Vector2(33,25))

func draw_lantern_racks(stage,state:Dictionary,aiming:bool,selected:int,source:int) -> void:
 var shape:Dictionary=stage.rules.pattern(state)
 var cols:=3 if stage.rules.columns(state)>=4 else 2
 var cells:=RackPattern.slots(stage.rules.columns(state))
 # Soft golden watergate light cones cast onto lit lanes
 for row in shape.lanes:
  var start:Vector2=stage._world_point(point(0,float(row)+0.50))
  var end:Vector2=lantern_box(stage,RackPattern.COLUMNS[0][row]).get_center()
  var paired:bool=row in shape.pairs
  var outer:=Color(1.0,0.72,0.32,0.10 if paired else 0.05)
  var inner:=Color(1.0,0.82,0.48,0.08 if paired else 0.04)
  stage.draw_colored_polygon(PackedVector2Array([start+Vector2(0,-14),end+Vector2(0,-4),end+Vector2(0,8),start+Vector2(0,16)]),outer)
  stage.draw_colored_polygon(PackedVector2Array([start+Vector2(0,-6),end,end+Vector2(0,4),start+Vector2(0,7)]),inner)
 # Slender dark-timber eaves posts behind each column (transparent, no boxy backdrop)
 for side in range(cols):
  var top_pt:=lantern_box(stage,RackPattern.COLUMNS[side][0]).get_center()+Vector2(0,-14)
  var bot_pt:=lantern_box(stage,RackPattern.COLUMNS[side][Sea.ROWS-1]).get_center()+Vector2(0,14)
  stage.draw_line(top_pt.round(),bot_pt.round(),Color("241711",0.72),3.0)
  stage.draw_line((top_pt+Vector2(1,0)).round(),(bot_pt+Vector2(1,0)).round(),Color("6f523a",0.48),1.0)
 # Glowing golden silk cords for completed vertical columns (纵列灯桥)
 for side in shape.rows:
  var first:=lantern_box(stage,RackPattern.COLUMNS[side][0]).get_center()
  var last:=lantern_box(stage,RackPattern.COLUMNS[side][Sea.ROWS-1]).get_center()
  stage.draw_line(first.round(),last.round(),Color(1.0,0.68,0.24,0.34),5.0)
  stage.draw_line(first.round(),last.round(),Color("ffe9ab",0.88),1.0)
  for k in range(3):
   var bead_t:=fposmod(age*0.42+float(k)/3.0,1.0)
   var bp:=first.lerp(last,bead_t)
   stage.draw_circle(bp,2.2,Color("fff1c2",0.85))
 # Graceful catenary silk cord for completed row pairs (航道通明)
 for row in shape.pairs:
  var a:=lantern_box(stage,RackPattern.COLUMNS[0][row]).get_center()
  var b:=lantern_box(stage,RackPattern.COLUMNS[1][row]).get_center()
  var pts:=PackedVector2Array()
  for s_i in range(9):
   var u:=float(s_i)/8.0
   pts.append(a.lerp(b,u)+Vector2(0,sin(u*PI)*5.0))
  stage.draw_polyline(pts,Color(1.0,0.68,0.24,0.32),3.5)
  stage.draw_polyline(pts,Color("ffe7a3",0.85),1.0)
 # Individual hanging fish lanterns
 for cell in cells:
  var rect:=lantern_box(stage,cell)
  var lit:bool=state.grid[cell]
  var strong:=cell in [selected,source]
  var hovered:bool=rect.grow(4).has_point(stage.mouse_at)
  var legal:bool=aiming and (lit== (stage._moving_lamp() and source<0 or stage.rules.s.hand[stage.selected].id=="mirror_lamp"))
  var hook:=Vector2(rect.get_center().x,rect.position.y+1.0)
  var sway:=sin(age*2.2+float(cell)*1.17)*(1.8 if lit else 0.7)
  var center_pt:=rect.get_center()+Vector2(sway,2.0)
  # Tiny eaves bracket & hanging cord
  stage.draw_line((hook+Vector2(-6,0)).round(),(hook+Vector2(6,0)).round(),Color("4d3626",0.82),2.0)
  stage.draw_line(hook.round(),(center_pt+Vector2(0,-9)).round(),Color("b88b52",0.70 if lit else 0.35),1.0)
  if lit:
   var pulse:=0.92+0.08*sin(age*3.6+float(cell)*0.9)
   stage.draw_circle(center_pt,21.0*pulse,Color(1.0,0.64,0.22,0.08))
   stage.draw_circle(center_pt,14.0*pulse,Color(1.0,0.74,0.32,0.16))
   stage.draw_circle(center_pt,8.0*pulse,Color(1.0,0.88,0.58,0.24))
   # Crimson tassel swaying beneath lit fish lantern
   var tassel_top:=center_pt+Vector2(sway*0.25,9.0)
   stage.draw_line(tassel_top.round(),(tassel_top+Vector2(sway*0.4,5.0)).round(),Color("c84434",0.88),1.5)
   stage.draw_rect(Rect2((tassel_top+Vector2(-1,-1)).round(),Vector2(2,2)),Color("ffe08c"))
  var sprite_rect:=Rect2((center_pt-Vector2(16,10.5)).round(),Vector2(32,21))
  stage.draw_texture_rect(RACK_FISH if lit else RACK_BONE,sprite_rect,false,Color.WHITE if lit else Color("7c9aa2",0.58))
  # Subtle corner brackets ONLY when aiming / hovered / selected (zero opaque boxes!)
  if strong or legal or hovered:
   var b_col:=Color("ffe7a0",0.95 if strong or hovered else 0.65+0.25*sin(age*5.0))
   var br:=rect.grow(1.0 if strong else 0.0)
   var arm:=5.0
   stage.draw_polyline(PackedVector2Array([br.position+Vector2(0,arm),br.position,br.position+Vector2(arm,0)]),b_col,1.5)
   stage.draw_polyline(PackedVector2Array([Vector2(br.end.x-arm,br.position.y),Vector2(br.end.x,br.position.y),Vector2(br.end.x,br.position.y+arm)]),b_col,1.5)
   stage.draw_polyline(PackedVector2Array([Vector2(br.position.x,br.end.y-arm),Vector2(br.position.x,br.end.y),Vector2(br.position.x+arm,br.end.y)]),b_col,1.5)
   stage.draw_polyline(PackedVector2Array([Vector2(br.end.x-arm,br.end.y),br.end,Vector2(br.end.x,br.end.y-arm)]),b_col,1.5)
  if RackPattern.side(cell)==0:
   var lane_tag_col:=Color("ffe5a3") if RackPattern.lane(cell) in shape.lanes else Color("c9d3d6",0.72)
   stage.text(Sea.LANES[RackPattern.lane(cell)],rect.position-Vector2(13,-16),9,lane_tag_col)
 if aiming:
  var label_at:=lantern_box(stage,0).position+Vector2(-2,-9)
  stage.text("城头鱼灯架 · 点击点亮",label_at,9,Color("ffe8a5"))
 if shape.full:
  var t:float=Time.get_ticks_msec()*0.001
  for i in 16:
   var advance:=fposmod(t*0.95+i*0.72,5.6)
   var across:=float(i%3)+0.42+sin(t*2.1+i*1.3)*0.22
   var at:Vector2=stage._world_point(point(5.0-advance,across))
   var scale_f:=0.78+0.34*sin(float(i)*1.9)*0.5+0.17
   var sz:=Vector2(24,16)*scale_f
   stage.draw_circle(at,sz.x*0.55,Color(1.0,0.74,0.30,0.12))
   stage.draw_texture_rect(RACK_FISH,Rect2((at-sz*0.5).round(),sz),false,Color(1.0,0.88,0.58,0.82))
  var banner:=Rect2(372,150,216,34)
  stage.draw_rect(banner,Color("0f1822",0.74))
  stage.draw_line(banner.position+Vector2(10,2),Vector2(banner.end.x-10,banner.position.y+2),Color("e8bd6a",0.72),1.0)
  stage.draw_line(Vector2(banner.position.x+10,banner.end.y-2),banner.end-Vector2(10,2),Color("e8bd6a",0.72),1.0)
  stage.center("百鱼游江 · 全港通明",banner.get_center()+Vector2(0,5),15,Color("ffe8a8"))
