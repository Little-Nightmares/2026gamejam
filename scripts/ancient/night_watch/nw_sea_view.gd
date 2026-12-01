extends RefCounted

const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const ArtStage=preload("res://scripts/ancient/minigames/closeup_stage.gd")
const P=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const GOLD:=Color("f5cc74")
const PAPER:=Color("e9dfc7")
const WATER:=Color("8ccbc7")
const RED:=Color("ee876c")
const REEF=preload("res://art/cosart/night_watch_bay/sea_reef_rock.png")
const CURRENT=preload("res://art/cosart/night_watch_bay/sea_current_ribbon.png")
const FISH=preload("res://art/cosart/night_watch_bay/sea_lantern_lotus.png")
const WAVE=preload("res://art/cosart/mg_15_stone_skipping/ripple_01.png")
const FLAME=preload("res://art/cosart/night_watch_bay/vfx_pixel_explosion.png")
const BOARD_TOP:=81.0
const BOARD_BOTTOM:=341.0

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
func _init(scene) -> void:
 bay=scene
 river=bay.water
 carrier=bay.fleet
 if DisplayServer.get_name()!="headless":
  for pixel in [Vector2(149,BOARD_TOP),Vector2(703,BOARD_TOP),Vector2(135,BOARD_BOTTOM),Vector2(722,BOARD_BOTTOM)]:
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
 sprite.set_meta("threat_id",card.id)
 sprite.texture=_art(card.id)
 sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
 sprite.alpha_scissor_threshold=0.2
 sprite.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
 sprite.pixel_size=(6.63 if card.id=="T35" else 2.60)/maxf(sprite.texture.get_width(),sprite.texture.get_height())
 sprite.shaded=true
 if card.id=="T35":sprite.scale.y=0.74
 sprite.flip_h=card.id in ["T03","T07","T13","T14","T15","T16","T18","T25","T26","T27","T30"]
 sprite.modulate=Color("cfc09e") if D.THREATS[card.id][1]=="水" else Color("f3debd")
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
  if sprites.has(id) and sprites[id].get_meta("threat_id")!=card.id:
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
  moving.age=minf(0.37,float(moving.age)+delta)
  var phase:=float(moving.age)/0.37
  var after:Vector3=(moving.start as Vector3).lerp(destination,smoothstep(0.0,1.0,phase))
  after.y=destination.y
  locations[id]=after
  var bob:=sin(age*3.7+id*1.9)
  var stride:=sin(phase*PI) if before.distance_to(after)>0.01 else 0.0
  if stride>0.12 and age>=float(moving.wake):
   moving.wake=age+0.043
   var stern:=after-(destination-(moving.start as Vector3)).normalized()*0.58
   wakes.append({"at":stern,"age":0.0})
  var kick:Dictionary=recoil.get(id,{})
  var offset:=Vector3.ZERO
  var roll:=0.0
  if not kick.is_empty():
   var u:=float(kick.age)/0.30
   offset=_recoil_offset(kick)
   roll=sin(u*TAU)*(1.0-u)*0.21
  sprite.position=after+Vector3(0.0,sprite.texture.get_height()*sprite.pixel_size*0.39*sprite.scale.y+0.07+bob*0.086+stride*0.15,0.0)+offset
  sprite.rotation.z=bob*0.037+stride*0.095+roll
  sprite.modulate=Color.WHITE if not kick.is_empty() and not kick.lunge and kick.age<0.075 else (Color("cfc09e") if D.THREATS[card.id][1]=="水" else Color("f3debd"))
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
 return travel.values().any(func(move):return float(move.age)<0.37 and (move.start as Vector3).distance_squared_to(move.goal)>0.025)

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
  var t:=clampf(float(shot.time)/0.28,0,1)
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
 var lit:=Sea.lit_cells(state)
 var area:Array=preview.get("sea_area",[])
 var effects:Array=preview.get("sea_events",[])
 var danger:Array=[]
 for event in effects:
  if event.kind=="blast":
   for tile in event.area:
    if not tile in danger:danger.append(tile)
 for y in range(Sea.ROWS):
  for x in range(Sea.COLS):
   var cell:=Vector2i(x,y)
   var corners:=polygon(stage,cell)
   var outline:=corners.duplicate()
   outline.append(corners[0])
   if state.fire.has(cell):stage.draw_colored_polygon(corners,Color("b749263e"))
   if state.fog.has(cell):stage.draw_colored_polygon(corners,Color("9cbdbe26"))
   var strong:=cell==cursor
   var tint:=RED if cell in danger else GOLD
   if strong or cell in area or cell in danger:
    stage.draw_colored_polygon(corners,Color(tint,0.25 if strong else 0.13))
    stage.draw_polyline(outline,Color(tint,0.94 if strong else 0.64),2.0 if strong else 1.0)
    if cell in area and cell in danger:
     var cross:=PackedVector2Array()
     var focus:=center(stage,cell)
     for corner in outline:cross.append(focus+(corner-focus)*0.91)
     stage.draw_polyline(cross,Color(GOLD,0.72),1.0)
   else:
    stage.draw_polyline(outline,Color("a9b29943"),1.0)
    for corner in corners:
     var precise:=corner.round()
     stage.draw_line(precise+Vector2(-2,0),precise+Vector2(2,0),Color("d2af737d"),1.0)
     stage.draw_line(precise+Vector2(0,-2),precise+Vector2(0,2),Color("d2af737d"),1.0)
   _terrain(stage,state,cell,cell in lit)
 for y in range(Sea.ROWS):
  var at:Vector2=stage._world_point(point(-0.07,y+0.5))
  stage.text(["北","中","南"][y],at+Vector2(-16,3),11,PAPER)
 for x in range(Sea.COLS):
  var at:Vector2=stage._world_point(point(x+0.5,3.0))
  stage.center(["外海","远水","中湾","近礁","门前"][x],at+Vector2(0,12),10,PAPER)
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
 for wake in wakes:
  var at:Vector2=stage._world_point(wake.at)
  var u:=float(wake.age)/0.48
  stage.draw_texture_rect(WAVE,Rect2(at-Vector2(12+u*14,3),Vector2(24+u*28,6+u*7)),false,Color("dcf6ed",0.67*(1-u)))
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
   stage._chip(Rect2(at-Vector2(42,5),Vector2(84,15)),"互撞 −8" if event.kind=="collision" else "触礁破甲 −8",RED,10)

func draw_target_steps(stage,origin:Vector2i,card:Dictionary,state:Dictionary) -> void:
 var source:=polygon(stage,origin)
 source.append(source[0])
 stage.draw_polyline(source,Color(GOLD,0.98),2.0)
 stage.center("起始格已锁定",center(stage,origin)+Vector2(0,-20),11,GOLD)
 for lane in range(Sea.ROWS):
  for col in range(Sea.COLS):
   var tile:=Vector2i(col,lane)
   if tile==origin or not Grid.placement_error(state,card,origin,tile).is_empty():continue
   var corners:=polygon(stage,tile)
   for i in range(corners.size()):
    var a:=corners[i]
    var b:=corners[(i+1)%corners.size()]
    for j in range(8):
     stage.draw_line(a.lerp(b,j/8.0),a.lerp(b,(j+0.54)/8.0),Color(WATER,0.71+sin(age*5)*0.16),1.5)
   _arrow(stage,center(stage,origin),center(stage,tile),Color(GOLD,0.72))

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
   stage.draw_texture_rect_region(FLAME,Rect2(source+Vector2(-6,-14+sin(t)*4),Vector2(22,25)),Rect2(((frame+i)%2)*64,0,64,72),Color(1,0.85,0.7,0.80))
   stage.draw_rect(Rect2((source+Vector2(ember*11,-28*ember)).round(),Vector2.ONE*2),Color("ffb764",1-ember))
   stage.draw_texture_rect_region(FLAME,Rect2(source+Vector2(ember*8,-13-ember*18),Vector2(13,15)),Rect2(128,0,64,72),Color("3a3537",0.44*(1-ember)))
 if state.fog.has(cell):
  stage.draw_texture_rect(CURRENT,Rect2(at+Vector2(-47,-11),Vector2(92,26)),false,Color(0.71,0.91,0.90,0.37))
 if state.devices.has(cell):
  var device:Dictionary=state.devices[cell]
  stage.center(Grid.DEVICES[device.id][0],at+Vector2(0,20),9,GOLD)
  if device.max_hp>1:
   stage._oil_bar(Rect2(at+Vector2(-13,24),Vector2(26,3)),float(device.hp)/float(device.max_hp),Color("a3bd9b"))
 if land.get("kind")=="reef":
  stage.draw_texture_rect(REEF,Rect2(at+Vector2(-27,-13),Vector2(54,30)),false,Color.WHITE)
  var lap:=fposmod(age*1.17+cell.x*0.37,1.0)
  stage.draw_texture_rect(WAVE,Rect2(at+Vector2(-26-lap*7,2),Vector2(52+lap*14,10+lap*7)),false,Color(WATER,sin(lap*PI)*0.75))
  stage.center("暗礁",at+Vector2(0,23),10,Color("f2c1aa"))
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
  var glow:=_oval(at,Vector2(37,12),16)
  stage.draw_colored_polygon(glow,Color(GOLD,0.12+sin(age*3.8)*0.06))
  glow.append(glow[0])
  stage.draw_polyline(glow,Color(GOLD,0.62+sin(age*3.8)*0.15),1)
  stage.draw_texture_rect(FISH,Rect2(at+Vector2(27,6+roundf(sin(age*3.8+cell.y)*2.0)),Vector2(27,23)),false,Color.WHITE)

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
  var glyph:=P.Icon.LANTERN if D.THREATS[card.id][1]=="民" else P.Icon.SHIELD
  if action.force>0:glyph=P.Icon.SWORD
  elif action.snuff>0 or action.action in ["oil","snuff_fish"]:glyph=P.Icon.FIRE
  elif action.action in ["sail","gust","eddy"]:glyph=P.Icon.WIND
  var badge:=Rect2(at+Vector2(-39,-1),Vector2(19,19))
  stage._coin(badge)
  stage._icon(P.Icon.SWORD if charging else glyph,badge.grow(-3),RED if charging or action.force>0 or action.snuff>0 else GOLD)
  if charging:stage.text("蓄",badge.position+Vector2(-11,12),9,RED)
  var armor:int=card.get("armor",0)
  if card.force>0:
   var meter:=Rect2(at+Vector2(-17,5),Vector2(46,5))
   if armor>0:
    stage.draw_rect(meter.grow(2),Color("3a5364"))
    stage.draw_rect(meter.grow(2),Color("b4c9cb"),false,1.0)
   stage._oil_bar(meter,float(card.force)/float(D.THREATS[card.id][2]),RED)
   stage.text(str(card.force),meter.end+Vector2(3,0),9,PAPER)
   if armor>0:stage.text("甲%d"%armor,meter.position+Vector2(2,-3),8,Color("e4edf0"))
  var tags:=PackedStringArray()
  var index:=board.find(card)
  if stage.rules.Enemy.covered({"intent":board},index):tags.append("掩护")
  if int(card.get("stun",0))>0:tags.append("眩晕")
  elif int(card.get("vulnerable",0))>0:tags.append("破绽 %d"%card.vulnerable)
  if int(card.get("delay",0))>0:tags.append("定身")
  if Grid.submerged(state,card):tags.append("潜水")
  if card.id=="T35":tags.append("双格")
  if int(card.get("scorch",0))>0:tags.append("灼烧 %d"%card.scorch)
  if not tags.is_empty():stage.center(" · ".join(tags),at+Vector2(7,21),9,PAPER)
  if stage.preview_data.get("ok",false) and not stage.preview_data.state.intent.any(func(foe):return _id(foe)==_id(card)):
   stage._chip(Rect2(at+Vector2(-24,23),Vector2(48,14)),"击沉！",RED,10)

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
