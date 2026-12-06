extends RefCounted

const Motion=preload("res://scripts/ancient/night_watch/nw_motion.gd")
const RAIN=preload("res://shaders/cinematic/watch_rain_filament.gdshader")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const HALO=preload("res://shaders/cinematic/lantern_halo_3d.gdshader")
const SEA_MIST=preload("res://shaders/cinematic/watch_bay_sea_mist.gdshader")
const SeaView=preload("res://scripts/ancient/night_watch/nw_sea_view.gd")
const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const BAY=preload("res://scenes/ancient/night_watch_bay.tscn")
const FILM=preload("res://shaders/cinematic/film_grade.gdshader")
const BAY_SIZE:=Vector2i(960,480)
const GATE:=Vector3(8.90,1.50,0.30)
const WATERLINE:=Vector3(8.55,0.06,0.52)
const FISH_TEX=preload("res://art/cosart/prop_01_fish_lantern/fish_lit.png")
const STREET_LANTERN=preload("res://art/cosart/pack_street_ancient/xs_decals/anc_decal_hanging_lantern_v04.png")
const FIRE_FRAMES=preload("res://art/cosart/night_watch_bay/vfx_pixel_explosion.png")
const PIXEL_FLAME=preload("res://shaders/cinematic/watch_pixel_flame.gdshader")
var pointer_offset:=Vector2.ZERO
var parallax:=Vector2.ZERO
var searchlight:SpotLight3D
var damage_plumes:Array[Dictionary]=[]
var ruin_heat:=0.0
var game
var bay
var viewport:SubViewport
var reflection:SubViewport
var mirror:Camera3D
var canvas:TextureRect
var grade:ShaderMaterial
var river:MeshInstance3D
var leaf:Node3D
var sea:SeaView
var leaf_home:Vector3
var camera_home:Vector3
var flames:Array[OmniLight3D]=[]
var fish:Array[OmniLight3D]=[]
const RackPattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
var age:=0.0
var shake:=0.0
var camera_shake:=0.0
var lowering:=0.0
var gate_sealed:=false
var dawn:=0.0
var mist:=0.0
var gale:=0.0
var crossing:=0.0
var dim_time:=0.0
var night_fx:Node3D
var weather_light:OmniLight3D
var battle_light:OmniLight3D
var strike:MeshInstance3D
var strike_mesh:ImmediateMesh
var strike_ink:ShaderMaterial
var strike_core:ShaderMaterial
var weather:=""
var lightning_energy:=0.0
var sheet_timer:=1.65
var bolt_timer:=2.80
var sheet_age:=1.0
var sheet_x:=0.30
var sheet_energy:=0.0
var bolt_age:=1.0
var bolt_point:=Vector3.ZERO
var bolt_style:="mid"
var bolt_strength:=1.0
var thunder_at:=0
var thunder_delay:=-1.0
var close_thunder_pending:=false
var pending_thunders:Array[Dictionary]=[]
var storm_audio:AudioStreamPlayer
var ripples:Array=[]
var ripple_clock:=0.0
var wall_warmth:=1.0
var storm_index:=0
var blood_tide:=0.0
var beat_pulse:=0.0
var battle_energy:=0.0
var visual:=DisplayServer.get_name()!="headless"
var lens_age:=1.0
var camera_kick:=Vector2.ZERO
var rain:Array[MultiMeshInstance3D]=[]
var rain_cycles:Dictionary={}
var rain_splashes:Array=[]
var splash_pool:Array[Sprite3D]=[]
var spray:MultiMeshInstance3D
var mist_slices:Array[ShaderMaterial]=[]
var mist_planes:Array[MeshInstance3D]=[]
var halos:Array[MeshInstance3D]=[]
var pools:Array[OmniLight3D]=[]
var surface_lights:Array[OmniLight3D]=[]
var storm_key:DirectionalLight3D
var emitter_positions:=PackedVector4Array()
var emitter_colors:=PackedVector4Array()
var sparks:MultiMeshInstance3D
var gun_flashes:Array[OmniLight3D]=[]
var lantern_home:Array[Vector3]=[]
var street_update:int
var street_mirror_update:int

func _init(chapter,stage:Control) -> void:
 game=chapter
 viewport=SubViewport.new()
 viewport.name="NightWatchBayViewport"
 viewport.size=BAY_SIZE
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if visual else SubViewport.UPDATE_DISABLED
 stage.add_child(viewport)
 bay=BAY.instantiate()
 viewport.add_child(bay)
 river=bay.water
 river.material_override=river.material_override.duplicate()
 bay.horizon.material_override=bay.horizon.material_override.duplicate()
 var surroundings:WorldEnvironment=bay.get_node("WorldEnvironment")
 surroundings.environment=surroundings.environment.duplicate()
 leaf=bay.gate_leaf
 leaf_home=leaf.position
 camera_home=bay.camera.position
 flames.assign(bay.lamps)
 for sprite in bay.lantern_sprites:lantern_home.append(sprite.position)
 sea=SeaView.new(bay)
 canvas=TextureRect.new()
 canvas.name="BayFilm"
 canvas.texture=viewport.get_texture()
 canvas.show_behind_parent=true
 canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
 canvas.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 canvas.size=Vector2(BAY_SIZE)
 canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 stage.add_child(canvas)
 if visual:
  street_update=game.renderer.viewport.render_target_update_mode
  street_mirror_update=game.renderer.mirror.render_target_update_mode
  game.renderer.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  game.renderer.mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
  _make_reflection(stage)
  grade=ShaderMaterial.new()
  grade.shader=FILM
  grade.set_shader_parameter("grade_strength",0.58)
  grade.set_shader_parameter("contrast_boost",0.20)
  grade.set_shader_parameter("halation_strength",0.27)
  grade.set_shader_parameter("shadow_tint",Color("14223e"))
  grade.set_shader_parameter("vignette_strength",0.19)
  grade.set_shader_parameter("anamorphic_strength",0.10)
  canvas.material=grade
  _make_effects()
  _make_crisis_props()
  storm_audio=AudioStreamPlayer.new()
  storm_audio.stream=load("res://audio/sfx/rain_storm_loop.wav")
  storm_audio.bus=&"Ambience" if AudioServer.get_bus_index(&"Ambience")>=0 else &"Master"
  storm_audio.volume_db=-13.5
  stage.add_child(storm_audio)
  storm_audio.play()
 for i in Sea.ROWS:
  var lamp:=OmniLight3D.new()
  lamp.light_color=Color("ffbe66")
  lamp.light_energy=0.0
  lamp.omni_range=6.5
  bay.add_child(lamp)
  fish.append(lamp)

func _make_reflection(stage:Control) -> void:
 reflection=SubViewport.new()
 reflection.name="NightWatchBayReflection"
 reflection.size=Vector2i(480,240)
 reflection.world_3d=viewport.find_world_3d()
 reflection.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 stage.add_child(reflection)
 mirror=Camera3D.new()
 mirror.projection=Camera3D.PROJECTION_ORTHOGONAL
 mirror.size=bay.camera.size
 mirror.cull_mask=1|16
 var atmosphere:=Environment.new()
 atmosphere.background_mode=Environment.BG_COLOR
 atmosphere.background_color=Color("0d1c2b")
 atmosphere.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 atmosphere.ambient_light_color=Color("607da6")
 atmosphere.ambient_light_energy=0.22
 mirror.environment=atmosphere
 reflection.add_child(mirror)
 mirror.make_current()
 river.material_override=river.material_override.duplicate()
 river.material_override.set_shader_parameter("mirror_frame",reflection.get_texture())
 bay.horizon.material_override=bay.horizon.material_override.duplicate()

func project(point:Vector3) -> Vector2:
 return bay.camera.unproject_position(point)

func add_shake(strength:float) -> void:
 camera_shake=maxf(camera_shake,strength)

func climax(direction:Vector2,strength:=1.0) -> void:
 if not visual:return
 lens_age=0.0
 camera_kick=direction.normalized()*strength
 add_shake(strength)

func _weather_mesh(name:String,count:int,size:Vector3,color:Color) -> MultiMeshInstance3D:
 var node:=MultiMeshInstance3D.new()
 node.name=name
 node.layers=8
 node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 var box:=BoxMesh.new()
 box.size=size
 var surface:=_emissive(color,0.40)
 surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 surface.albedo_color=color
 box.material=surface
 var buffer:=MultiMesh.new()
 buffer.transform_format=MultiMesh.TRANSFORM_3D
 buffer.mesh=box
 buffer.instance_count=count
 node.multimesh=buffer
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 night_fx.add_child(node)
 return node

func _living_bay(watch:int,state:Dictionary) -> void:
 var severity:=clampf(watch/4.0,0.0,1.0)
 for layer in range(rain.size()):
  var tilt:=0.18+layer*0.14+severity*0.23+gale*0.13
  var angle:=Basis(Vector3.FORWARD,-tilt)
  var ribbon:=rain[layer]
  var rain_count:=roundi(ribbon.multimesh.instance_count*(0.42+severity*0.45+gale*0.13)*(1.0-dawn))
  ribbon.multimesh.visible_instance_count=rain_count
  var surface:ShaderMaterial=ribbon.material_override
  surface.set_shader_parameter("flash",clampf(sheet_energy*0.35+lightning_energy,0,1))
  surface.set_shader_parameter("watch_emitters",emitter_positions)
  surface.set_shader_parameter("watch_tints",emitter_colors)
  var speed:=0.52+layer*0.34+severity*0.19+gale*0.24
  for i in range(rain_count):
   var salt:=float(i)+layer*89.0
   var t:=fposmod(age*speed+salt*0.6180339,1.0)
   var x:=fposmod(salt*0.724989+t*tilt*0.23,1.0)*32.0-18.0
   var z:=fposmod(salt*0.43845,1.0)*9.5-11.0+layer*7.7
   var roof:=x>9.7 and absf(z+0.35)>2.2
   var floor_y:=3.43 if roof else river.position.y
   ribbon.multimesh.set_instance_transform(i,Transform3D(angle,Vector3(x,floor_y+(13.0-floor_y)*(1.0-t),z)))
   var key:=layer*1000+i
   var cycle:=floori(age*speed+salt*0.6180339)
   if rain_cycles.has(key) and cycle!=rain_cycles[key]:
    var contact:=Vector3(x,floor_y+0.025,z)
    rain_splashes.append({"at":contact,"born":age,"roof":roof})
    if not roof and i%9==0:water_ring(contact,0.05)
   rain_cycles[key]=cycle
 rain_splashes=rain_splashes.filter(func(drop):return age-drop.born<0.26)
 if rain_splashes.size()>64:rain_splashes=rain_splashes.slice(-64)
 for i in range(splash_pool.size()):
  var drop_sprite:=splash_pool[i]
  drop_sprite.visible=i<rain_splashes.size()
  if not drop_sprite.visible:continue
  var drop:Dictionary=rain_splashes[i]
  var u:=clampf((age-float(drop.born))/0.26,0,1)
  drop_sprite.position=drop.at+Vector3.UP*sin(u*PI)*0.055
  drop_sprite.scale=Vector3.ONE*(0.20+0.80*(1.0-pow(1.0-u,3)))
  drop_sprite.modulate=Color(Color("f4cd8e") if drop.roof else Color("b8dceb"),(1.0-u)*0.65)

 var spray_sources:Array[Vector3]=[]
 for tile in state.get("terrain",{}):
  if state.terrain[tile].get("kind")=="reef":spray_sources.append(sea.anchor(tile))
 for lane in [-5.6,-1.2,3.0,7.8]:
  spray_sources.append(bay.fortress.to_global(Vector3(bay.FRONT-1.1,river.position.y,lane)))
 for i in range(spray.multimesh.instance_count):
  var t:=fposmod(age*(1.2+(i%4)*0.18)+i*0.265,1.0)
  var base:=spray_sources[i%spray_sources.size()]
  var offset:=Vector3(sin(i*6.43)*t*0.80,sin(t*PI)*(0.10+float(i%6)*0.078),cos(i*12.94)*t*0.86)
  spray.multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*(1.0-t*0.93)),base+offset))
 for i in range(sparks.multimesh.instance_count):
  var point:Vector3=bay.braziers[i%3].global_position
  var u:=fposmod(age*(0.40+(i%4)*0.08)+i*0.237,1.0)
  point+=Vector3(-u*0.47+sin(i*4.2)*0.19,u*1.4,cos(i*2.4+u)*0.33)
  sparks.multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*(1.0-u*0.81)*wall_warmth),point))
 for i in range(lantern_home.size()):
  var sprite:Sprite3D=bay.lantern_sprites[i]
  var swing:=sin(age*2.9+i*0.63)*lerpf(0.044,0.11,severity)
  sprite.rotation.z=swing
  sprite.position=lantern_home[i]+Vector3(swing*0.8,absf(swing)*0.16,0)

static func lantern_row(level,lit:int,row_name:="NightWatchLanterns",count:=6) -> Node3D:
 var root:=Node3D.new()
 root.name=row_name
 level.add_child(root)
 var street:=row_name=="NightWatchLanterns"
 for i in range(count):
  var sprite:=Sprite3D.new()
  sprite.name=("DawnLantern%d" if street else "WatchFish%d")%i
  sprite.texture=STREET_LANTERN if street else FISH_TEX
  sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  sprite.pixel_size=0.0080 if street else 0.011
  var distance:=float(i)-float(count-1)*0.5
  sprite.position=Vector3(108.0+distance*(1.10 if street else 1.20),
   4.90+absf(distance)*0.065 if street else 2.25+0.11*cos(i*2.4),2.02 if street else 1.75)
  sprite.visible=i<lit
  sprite.modulate=Color(1.0,0.85,0.57)
  root.add_child(sprite)
  var light:=OmniLight3D.new()
  light.light_color=Color("ffb465")
  light.light_energy=0.93 if street else 0.70
  light.omni_range=3.5
  light.position.z=0.28
  sprite.add_child(light)
 return root

static func city_support(state) -> Dictionary:
 var life:Dictionary=state.life_loop()
 var gifts:Dictionary={}
 for key in life.gifts_given:
  var person:String=key.get_slice(":",0)
  gifts[person]=int(gifts.get(person,0))+int(life.gifts_given[key])
 var rubbings:Dictionary=state.ancient_trace("hydrology_rubbings",{})
 var sites:Dictionary={}
 var lines:Array[String]=[]
 var rules:Array=[
  ["boatyard","西埠头船行","神速借浪收绳",state.facts.get("rope",false) or not state.ancient_trace("boat_mooring",{}).is_empty() or gifts.get("zhou",0)>0],
  ["teahouse","临水茶肆","姜汤包一份",false],
  ["axiu","阿秀麦饼摊","鲜虾饼多回 1 城灯",life.recipes_unlocked.has("shrimp")],
  ["workshop","陈家工坊","开战前点亮 1 盏鱼灯",not state.ancient_trace("bamboo_frame",{}).is_empty() or rubbings.has("workshop") or gifts.get("anan",0)>0],
  ["shop","永昌杂货铺","防风灯罩挡 1 点风门熄灯",life.upgrades.has("shade")],
  ["guard","古水门值房","首战预置 6 护盾",state.facts.get("guard",false) or rubbings.has("guard") or state.ancient_trace("hydrology_deduced",false) or gifts.get("shen",0)>0],
 ]
 for row in rules:
  var visited:bool=state.facts.get("night_watch.site."+row[0],false)
  var ready:bool=row[3] or (visited and row[0] in ["teahouse","workshop","boatyard","guard"])
  sites[row[0]]={"visited":visited,"ready":ready,"name":row[1],"aid":row[2]}
  if ready:lines.append("%s · %s"%[row[1],row[2]])
 var bread:Dictionary=state.ancient_trace("flatbread",{})
 var bamboo:Dictionary=state.ancient_trace("bamboo_frame",{})
 var shrimp:bool=life.recipes_unlocked.has("shrimp")
 var stability:=float(bamboo.get("stability",0))
 var route:String=state.choices.get("route","")
 var axiu:=shrimp or int(bread.get("saved_count",0))>=1
 var chen:=stability>=0.70
 var gift_zhou:=int(gifts.get("zhou",0))>0
 var zhou:=gift_zhou or int(life.coins)>=15
 var shen:bool=state.ancient_trace("hydrology_deduced",false) or gifts.get("shen",0)>0
 var shade:bool=life.upgrades.has("shade")
 var cards:=[
  ["阿秀麦饼摊","bread",axiu,"双锅热麦饼＋"+(" · 守夜钱 +15" if shrimp else ""),"白日帮阿秀烙饼"],
  ["陈家鱼灯工坊","ribs",chen,"每战预点一灯"+(" · 扎稳竹骨＋" if stability>=0.90 else ""),"竹骨稳度达到七成"],
  ["西埠头船行","rope",zhou,"随身药囊" if gift_zhou else "守夜钱 +25","给老周送礼，或攒够 15 文"],
  ["古水门值房","lay_stake",shen,"每战护盾 +6 · 布设拒马＋","拼合水文拓片，或给沈安送饼"],
  ["永昌杂货铺","stone",shade,"城灯上限 +2 · 暴雨中护灯","换购防风琉璃灯罩"],
  ["护送同行人","release",route in ["alley","dock"],"后巷 · 首战民心 +1" if route=="alley" else "低埠 · 首战预知全部波次","后巷避风或低埠观潮"],
 ]
 return {"sites":sites,"lines":lines,"gifts":gifts,"upgrades":life.upgrades.duplicate(true),
  "recipes":life.recipes_unlocked.duplicate(true),"hydrology":state.ancient_trace("hydrology_deduced",false),
  "cards":cards,"commanders":[shen,axiu,chen,zhou],"shrimp":shrimp,"fine_bamboo":stability>=0.90,
  "zhou_gift":gift_zhou,"shade":shade,"escort_route":route}

func phase_shift(dawn:bool) -> void:
 climax(Vector2(-1,0.35),0.75 if dawn else 0.55)
 flash(Color("f5cc74"),10.0 if dawn else 7.0,GATE+Vector3(0,2,0))

func block() -> void:
 shake=0.45
 add_shake(0.58)
 game.sound.cue("rope_strain",0.05,130,0.85)
 flash(Color("84e5ff"),8.5,GATE)

func wound() -> void:
 add_shake(1.25)
 flash(Color("ff432c"),9.0,GATE)

func bloom(power:float) -> void:
 flash(Color("ffb347"),5.0*power,GATE)

func muzzle_flash(lane:int) -> void:
 if gun_flashes.is_empty():return
 gun_flashes[lane].light_energy=13.0

func flash(color:Color,power:float,at:Vector3) -> void:
 if not visual:return
 battle_light.position=at
 battle_light.light_color=color
 battle_energy=maxf(battle_energy,power)
 battle_light.light_energy=battle_energy

func send_boat() -> void:
 crossing=0.72

func seal_gate() -> void:
 gate_sealed=true
 game.sound.cue("gate_lift",0.025,100,0.89,-5)

func open_gate() -> void:
 gate_sealed=false

func tick(delta:float,state:Dictionary,result:String) -> void:
 age+=delta
 var retreat:=result=="retreat"
 lowering=move_toward(lowering,1.0 if retreat or gate_sealed else 0.0,delta*(0.48 if retreat else 1.95))
 dawn=move_toward(dawn,1.0 if result=="won" else 0.0,delta*0.46)
 mist=move_toward(mist,1.0 if state.get("biome","")=="reef" else 0.0,delta*1.9)
 gale=move_toward(gale,1.0 if state.get("weather","")=="storm" else 0.0,delta*2.3)
 camera_shake=maxf(0.0,camera_shake-delta*3.0)
 lens_age+=delta
 var u:=clampf(lens_age/0.35,0.0,1.0)
 var zoom:=sin(PI*pow(u,0.69))
 # Orthographic depth stays stable. About 2.2 degrees on a 45-degree camera.
 bay.camera.size=18.0*(1.0-zoom*0.053)+lowering*1.6*float(retreat)
 var kick:=camera_kick*zoom*0.14
 var trauma:=camera_shake*camera_shake
 parallax=parallax.lerp(pointer_offset,1.0-exp(-delta*3.4))
 var breath:=Vector2(sin(age*1.32)*0.027,cos(age*1.58)*0.026)*(0.4+gale*0.6)
 var drift:=Vector2(parallax.x*0.23,-parallax.y*0.15)+breath
 bay.camera.position=camera_home+bay.camera.basis.x*(drift.x+kick.x+sin(age*52)*trauma*0.064)+bay.camera.basis.y*(drift.y-kick.y+cos(age*61)*trauma*0.045)
 river.position.y=lerpf(river.position.y,(float(state.tide)-2.0)*0.042+0.19*float(state.get("biome","")=="moon"),1.0-exp(-delta*4.0))
 if visual:
  mirror.size=bay.camera.size
  mirror.rotation=Vector3(-bay.camera.rotation.x,bay.camera.rotation.y,-bay.camera.rotation.z)
  mirror.position=Vector3(bay.camera.position.x,2.0*river.position.y-bay.camera.position.y,bay.camera.position.z)
  river.material_override.set_shader_parameter("visual_time",age)
  grade.set_shader_parameter("visual_time",age)
  bay.horizon.material_override.set_shader_parameter("visual_time",age)
  _tick_weather(delta,state,result)
  _living_bay(clampi(int(state.watch),0,4),state)
  _light_water(state)
  _tick_ripples(delta,state)
  if not storm_audio.playing and dawn<0.85:storm_audio.play()
  storm_audio.volume_db=lerpf(storm_audio.volume_db,-13.5+float(state.watch)*0.15-dawn*24.0,1.0-exp(-delta*1.2))
  for i in range(mist_planes.size()):mist_planes[i].position.y=river.position.y+0.24+0.38*i
  var environment:Environment=bay.get_node("WorldEnvironment").environment
  environment.ambient_light_color=Color("3c537e").lerp(Color("7d95a6"),mist*0.48).lerp(Color("b0dfc4"),dawn)
  environment.ambient_light_energy=0.145+mist*0.015+dawn*0.42
  environment.fog_enabled=mist>0.02
  environment.fog_light_color=Color("4b6779")
  environment.fog_density=mist*0.0036
  var moon:DirectionalLight3D=bay.get_node("Moonlight")
  moon.light_color=Color("7aa7dd").lerp(Color("e5a99c"),blood_tide*0.77).lerp(Color("ffe8b1"),dawn)
  moon.light_energy=0.74-mist*0.16-gale*0.24+dawn*0.72
  bay.horizon.material_override.set_shader_parameter("watch_cloud",(float(state.watch)+0.7)/4.7)
  for surface in [river.material_override,bay.horizon.material_override]+mist_slices:
   surface.set_shader_parameter("watch_mist",mist)
   surface.set_shader_parameter("watch_dawn",dawn)
   surface.set_shader_parameter("watch_gale",gale)
  bay.animate_banners(age,gale+float(state.watch)*0.16)
  for light in gun_flashes:light.light_energy=move_toward(light.light_energy,0,delta*94.0)
 shake=maxf(0.0,shake-delta)
 leaf.position=leaf_home+Vector3(sin(age*41.0)*shake*0.21,-lowering*1.58,0)
 if crossing>0:
  crossing=maxf(0.0,crossing-delta)
  bay.passage_boat.position.x=lerpf(5.5,10.8,smoothstep(0.0,1.0,1.0-crossing/0.72))
 bay.passage_boat.visible=crossing>0.0
 var warmth:=clampf(float(state.lamp)/maxf(1.0,float(state.max_lamp)),0.0,1.0)
 var threat_level:=int(warmth<0.70)+int(warmth<0.40)+int(warmth<0.20)
 if visual:_tick_crisis_props(delta,threat_level,result)
 if result=="lost":dim_time=minf(2.25,dim_time+delta)
 wall_warmth=warmth if result!="lost" else 1.0-smoothstep(0.18,1.98,dim_time)
 for i in range(flames.size()):
  var lit:bool=result=="won" or i<ceili(flames.size()*[1.0,0.72,0.43,0.20][threat_level])
  bay.lantern_sprites[i].visible=lit
  bay.tassels[i].visible=lit
  var level:=warmth if result!="lost" else 1.0-smoothstep(i*0.12,0.65+i*0.12,dim_time)
  if not lit:level=0.0
  flames[i].visible=lit
  flames[i].light_energy=1.92*(0.08+0.92*level)*(0.95+sin(age*4.8+i)*0.05+beat_pulse*0.09)
  if visual and i<halos.size():
   halos[i].global_position=bay.lantern_sprites[i].global_position+Vector3(0,0.04,0.15)
   halos[i].material_override.set_shader_parameter("intensity",0.82*level)
 if visual:
  for i in range(pools.size()):
   var pulse:=0.94+sin(age*4.4+i*1.03)*0.065
   pools[i].light_energy=(1.95 if i==0 else 1.32)*wall_warmth*(pulse+beat_pulse*0.07)
 var shape:=RackPattern.scan(state.grid,4 if "R26" in state.relics else 3)
 for i in range(fish.size()):
  fish[i].global_position=sea.point(4.8,float(i)+0.5)+Vector3.UP*1.42
  var lit:bool=i in shape.lanes and result!="lost"
  fish[i].light_energy=(2.40 if i in shape.pairs else 1.30)*(1.0+0.09*sin(age*3.1+i)) if lit else 0.0

func _atlas_sprite(frame:int,at:Vector3,pixel:float) -> Sprite3D:
 var sprite:=Sprite3D.new()
 sprite.texture=FIRE_FRAMES
 sprite.hframes=3
 sprite.frame=frame
 sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 sprite.shaded=false
 sprite.pixel_size=pixel
 sprite.position=at
 night_fx.add_child(sprite)
 return sprite

func _make_crisis_props() -> void:
 searchlight=SpotLight3D.new()
 searchlight.light_color=Color("f6c27a")
 searchlight.spot_angle=24.0
 searchlight.spot_range=18.0
 searchlight.light_energy=0.22
 searchlight.position=Vector3(8.3,4.16,-1.92)
 night_fx.add_child(searchlight)
 for idx in range(6):
  var at:Vector3=[Vector3(8.35,3.10,2.05),Vector3(8.78,3.48,5.7),Vector3(9.05,4.1,-4.73),Vector3(11.4,4.6,2.7),Vector3(9.03,3.6,7.96),Vector3(10.1,4.0,-1.85)][idx]
  var flame_quad:=MeshInstance3D.new()
  var fplane:=QuadMesh.new()
  fplane.size=Vector2(1.05,1.38)
  flame_quad.mesh=fplane
  var fmat:=ShaderMaterial.new()
  fmat.shader=PIXEL_FLAME
  fmat.set_shader_parameter("seed",float(idx)*3.1+0.7)
  fmat.set_shader_parameter("intensity",0.95)
  fmat.set_shader_parameter("pixel_steps",18.0)
  flame_quad.material_override=fmat
  flame_quad.position=at+Vector3(0,0.35,0)
  flame_quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  flame_quad.visible=false
  night_fx.add_child(flame_quad)
  var smoke:Array[Sprite3D]=[]
  for j in range(4):smoke.append(_atlas_sprite(2,at,0.022))
  var lamp:=_light_at(at,2.6)
  lamp.light_color=Color("ff6828")
  damage_plumes.append({"at":at,"flame":flame_quad,"mat":fmat,"smoke":smoke,"lamp":lamp})

func _tick_crisis_props(delta:float,level:int,result:String) -> void:
 var active_level:=0 if result=="won" else level
 ruin_heat=lerpf(ruin_heat,float(active_level)/3.0,1.0-exp(-delta*3.1))
 var watch_angle:=sin(age*0.54)*0.34-0.13
 var heading:=Vector3(-1.0,-0.31,sin(watch_angle)).normalized()
 searchlight.look_at(searchlight.position+heading)
 searchlight.light_energy=(0.24+sin(age*1.9)*0.04)*(1.0-dawn*0.85)*(1.0-ruin_heat*0.35)
 sea.spot_origin=searchlight.position
 sea.spot_heading=heading
 for sheet in mist_slices:
  sheet.set_shader_parameter("search_origin",searchlight.position)
  sheet.set_shader_parameter("search_heading",heading)
  sheet.set_shader_parameter("search_energy",searchlight.light_energy)
  sheet.set_shader_parameter("watch_gale",maxf(gale,0.24))
 grade.set_shader_parameter("watch_crisis",ruin_heat*(0.55+beat_pulse*0.45))
 var fraction:float=[1.0,0.70,0.40,0.16][active_level]
 var homes:int=bay.windows.size()/2
 for i in range(bay.windows.size()):
  var window:StandardMaterial3D=bay.windows[i]
  var lit:=posmod((i/2)*5,homes)<ceili(homes*fraction)
  window.albedo_color=Color("ffc166") if lit else Color("211c20")
  window.emission_enabled=lit
 for i in range(damage_plumes.size()):
  var plume:Dictionary=damage_plumes[i]
  var active:=i<active_level*2
  var at:Vector3=plume.at
  var flame:MeshInstance3D=plume.flame
  flame.visible=active
  plume.lamp.light_energy=(1.15+sin(age*12.4+i)*0.26) if active else 0.0
  if not active:
   for puff in plume.smoke:puff.hide()
   continue
  var fmat:ShaderMaterial=plume.mat
  fmat.set_shader_parameter("flame_time",age)
  fmat.set_shader_parameter("intensity",0.88+sin(age*5.4+i)*0.12)
  for j in range(plume.smoke.size()):
   var puff:Sprite3D=plume.smoke[j]
   var step:=fposmod(age*(0.30+gale*0.10)+j*0.25+i*0.187,1.0)
   puff.show()
   puff.position=at+Vector3(-step*1.55,0.72+step*1.95,step*0.42+sin(j+i)*0.18)
   puff.scale=Vector3.ONE*(0.38+step*1.05)
   puff.modulate=Color(0.11,0.12,0.16,sin(step*PI)*0.42)

func close() -> void:
 canvas.hide()
 if is_instance_valid(storm_audio):storm_audio.stop()
 if visual:
  game.renderer.viewport.render_target_update_mode=street_update
  game.renderer.mirror.render_target_update_mode=street_mirror_update

func _make_effects() -> void:
 night_fx=Node3D.new()
 night_fx.name="BayWeather"
 bay.add_child(night_fx)
 for layer in range(3):
  var ribbons:=_weather_mesh(["FarRain","MidRain","NearRain"][layer],[180,150,86][layer],Vector3.ONE,Color.WHITE)
  var filament:=QuadMesh.new()
  filament.size=Vector2([0.026,0.035,0.043][layer],[0.40,0.62,0.88][layer])
  ribbons.multimesh.mesh=filament
  var rain_material:=ShaderMaterial.new()
  rain_material.shader=RAIN
  rain_material.set_shader_parameter("opacity",[0.20,0.39,0.46][layer])
  ribbons.material_override=rain_material
  rain.append(ribbons)
 for i in range(64):
  var drop:=Sprite3D.new()
  drop.texture=preload("res://art/cosart/mg_15_stone_skipping/ripple_00.png")
  drop.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  drop.pixel_size=0.32/drop.texture.get_width()
  drop.rotation.x=-PI*0.5
  drop.layers=8
  drop.no_depth_test=false
  night_fx.add_child(drop)
  splash_pool.append(drop)
 spray=_weather_mesh("ReefAndMasonrySpray",62,Vector3(0.055,0.058,0.035),Color("9cb9c7"))
 _make_atmosphere()
 sparks=_weather_mesh("BrazierSparks",42,Vector3.ONE*0.067,Color("ffbd55"))
 weather_light=_light_at(GATE+Vector3(0,4,0),16.0)
 storm_key=DirectionalLight3D.new()
 storm_key.rotation_degrees=Vector3(-43,-37,0)
 storm_key.light_color=Color("b1d9ff")
 storm_key.light_energy=0.0
 storm_key.shadow_enabled=false
 night_fx.add_child(storm_key)
 battle_light=_light_at(GATE,8.0)
 for gun in bay.guns:
  var flash_at:=_light_at(gun.global_position,5.7)
  flash_at.light_color=Color("ff7740")
  gun_flashes.append(flash_at)
 strike_mesh=ImmediateMesh.new()
 strike=MeshInstance3D.new()
 strike.mesh=strike_mesh
 strike.layers=16
 strike.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 strike.hide()
 night_fx.add_child(strike)
 strike_ink=ShaderMaterial.new()
 strike_ink.shader=preload("res://shaders/cinematic/watch_lightning.gdshader")
 strike_ink.set_shader_parameter("softness",1.0)
 strike_core=ShaderMaterial.new()
 strike_core.shader=strike_ink.shader
 strike_core.render_priority=1

func _light_at(at:Vector3,radius:float) -> OmniLight3D:
 var light:=OmniLight3D.new()
 light.light_energy=0.0
 light.omni_range=radius
 light.omni_attenuation=2.1
 light.position=at
 night_fx.add_child(light)
 return light

func _emissive(color:Color,power:float) -> StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=color
 mat.emission_enabled=true
 mat.emission=color
 mat.emission_energy_multiplier=power
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 return mat

func _make_atmosphere() -> void:
 for i in range(2):
  var plane:=PlaneMesh.new()
  plane.size=Vector2(32.0,20.0 if i==0 else 15.0)
  var sheet:=MeshInstance3D.new()
  sheet.name="LitSeaMist%d"%i
  sheet.mesh=plane
  sheet.layers=8
  sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  sheet.position=Vector3(-3.0,0.26+0.36*i,-0.8-i*2.7)
  var shader:=ShaderMaterial.new()
  shader.shader=SEA_MIST
  shader.set_shader_parameter("slice",float(i))
  shader.render_priority=-12+i
  sheet.material_override=shader
  night_fx.add_child(sheet)
  mist_slices.append(shader)
  mist_planes.append(sheet)
 for i in range(flames.size()):
  var halo:=_pool_halo(2.14 if i<6 else 1.7,0.55)
  halo.position=flames[i].global_position
  halos.append(halo)
 var gate_pool:=_light_at(bay.fortress.to_global(Vector3(9.20,1.74,-0.35)),4.5)
 gate_pool.light_color=Color("ffaa4c")
 pools.append(gate_pool)
 var gate_halo:=_pool_halo(2.5,0.48)
 gate_halo.position=gate_pool.position+Vector3(-0.36,0.0,0.15)
 for brazier in bay.braziers:
  var lamp:=_light_at(brazier.global_position+Vector3(-0.10,0.17,0.02),3.8)
  lamp.light_color=Color("ff8c38")
  pools.append(lamp)
  var halo:=_pool_halo(1.73,0.50)
  halo.position=lamp.position+Vector3(0,0.0,0.12)
 for i in range(4):
  surface_lights.append(_light_at(Vector3.ZERO,2.35))
 emitter_positions.resize(12)
 emitter_colors.resize(12)

func _pool_halo(diameter:float,power:float) -> MeshInstance3D:
 var fan:=QuadMesh.new()
 fan.size=Vector2.ONE*diameter
 var material:=ShaderMaterial.new()
 material.shader=HALO
 material.set_shader_parameter("intensity",power)
 material.render_priority=2
 var quad:=MeshInstance3D.new()
 quad.layers=8
 quad.mesh=fan
 quad.material_override=material
 quad.rotation.x=bay.camera.rotation.x
 quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 night_fx.add_child(quad)
 return quad

func _light_water(state:Dictionary) -> void:
 var sources:Array[Vector4]=[]
 var tints:Array[Vector4]=[]
 _emitter(sources,tints,pools[0].position,3.2,1.12*wall_warmth,Color("ffaa4c"))
 for lane in Sea.ROWS:
  _emitter(sources,tints,pools[lane+1].position,2.45,0.62*wall_warmth,Color("ff8c38"))
 var surface:Array[Dictionary]=[]
 for tile in state.get("fire",{}):
  if surface.size()>=3:break
  var pulse:=0.78+sin(age*11.6+tile.x*2.4+tile.y)*0.16
  surface.append({"p":sea.anchor(tile),"k":pulse,"c":Color("ff843e")})
 for tile in Sea.lit_cells(state):
  if surface.size()>=4:break
  var pulse:=0.46+sin(age*4.0+tile.y)*0.12
  surface.append({"p":sea.anchor(tile),"k":pulse,"c":Color("ffca60")})
 for i in range(surface_lights.size()):
  var lamp:=surface_lights[i]
  if i>=surface.size():
   lamp.light_energy=0.0
   continue
  var glint:=surface[i]
  lamp.position=glint.p+Vector3.UP*0.44
  lamp.light_color=glint.c
  lamp.light_energy=glint.k*0.78
  _emitter(sources,tints,glint.p,2.2,glint.k,glint.c)
 if lightning_energy>0.02:_emitter(sources,tints,bolt_point,5.0,3.6*lightning_energy,Color("a6dbff"))
 elif battle_energy>0.05:_emitter(sources,tints,battle_light.position,3.0,battle_energy*0.22,battle_light.light_color)
 for gun in gun_flashes:
  if gun.light_energy>0.05:_emitter(sources,tints,gun.position,3.25,gun.light_energy*0.25,gun.light_color)
 emitter_positions.fill(Vector4.ZERO)
 emitter_colors.fill(Vector4.ZERO)
 for i in range(mini(12,sources.size())):
  emitter_positions[i]=sources[i]
  emitter_colors[i]=tints[i]
 for material in [river.material_override]+mist_slices:
  material.set_shader_parameter("visual_time",age)
  material.set_shader_parameter("watch_emitters",emitter_positions)
  material.set_shader_parameter("watch_tints",emitter_colors)

func _emitter(sources:Array[Vector4],tints:Array[Vector4],at:Vector3,radius:float,intensity:float,tint:Color) -> void:
 sources.append(Vector4(at.x,at.z,radius,intensity))
 var linear:=tint.srgb_to_linear()
 tints.append(Vector4(linear.r,linear.g,linear.b,1.0))

func opening_cloud_flash() -> void:
 sheet_age=0.0
 sheet_x=0.44

func _tick_weather(delta:float,state:Dictionary,result:String) -> void:
 var condition:String=state.get("weather","") if result.is_empty() or result=="won" else ""
 if condition!=weather:
  weather=condition
  sheet_timer=1.24
 var intense:=weather=="storm" or int(state.watch)>=2
 if result.is_empty():
  sheet_timer-=delta
  if sheet_timer<=0.0:
   sheet_age=0.0
   storm_index+=1
   sheet_x=0.18+0.36*fposmod(float(storm_index)*0.618+age*0.27,1.0)
   sheet_timer=(3.60 if intense else 5.40)+fposmod(age*0.63,2.6)
   var dist_cue:="thunder_distant_rumble_2" if storm_index%2==1 else "thunder_distant_rumble"
   _queue_thunder(1.45+fposmod(age*0.41,0.85),dist_cue,0.92+fposmod(age*0.13,0.16),0.5 if intense else -1.0)
  bolt_timer-=delta
  if bolt_timer<=0.0 and bolt_age>0.85:
   var roll:=fposmod(age*0.73+float(storm_index)*0.37,1.0)
   var pick:="cloud_fork" if roll<0.34 else ("mid" if roll<0.74 else "close")
   lightning(Vector3.INF,pick)
   bolt_timer=(14.0 if intense else 20.0)+fposmod(age*1.37+float(storm_index)*1.9,6.0)
 sheet_age+=delta
 bolt_age+=delta
 sheet_energy=(1.0-smoothstep(0.04,0.34,sheet_age))*(0.62 if weather=="storm" else 0.44)
 lightning_energy=Motion.lightning(bolt_age)*bolt_strength
 blood_tide=move_toward(blood_tide,1.0 if (weather=="moon" or state.get("biome","")=="moon") and result.is_empty() else 0.0,delta)
 battle_energy=maxf(0.0,battle_energy-delta*35.0)
 battle_light.light_energy=battle_energy
 strike.visible=lightning_energy>0.001
 var remnant:=smoothstep(0.24,0.58,bolt_age)
 strike_core.set_shader_parameter("tint",Color("d7f4ff").lerp(Color("7774bd"),remnant))
 strike_core.set_shader_parameter("energy",3.4*lightning_energy)
 strike_ink.set_shader_parameter("tint",Color("6dbafa").lerp(Color("7064bd"),remnant))
 strike_ink.set_shader_parameter("energy",1.7*lightning_energy)
 if close_thunder_pending and bolt_age>=0.04:
  close_thunder_pending=false
  if bolt_style!="cloud_fork":
   water_ring(bolt_point,1.15 if bolt_style=="close" else 0.72)
 storm_key.light_energy=lightning_energy*1.76+sheet_energy*0.48
 weather_light.light_color=Color("a9ddff") if lightning_energy>0.02 else Color("ff583c")
 weather_light.light_energy=lightning_energy*(7.2 if bolt_style=="close" else 4.6)+blood_tide*1.36
 var sky:=maxf(lightning_energy*0.74,sheet_energy*0.38)
 for material in [river.material_override,bay.horizon.material_override]+mist_slices:
  material.set_shader_parameter("watch_blood_tide",blood_tide)
  material.set_shader_parameter("watch_sky_flash",sky)
 bay.horizon.material_override.set_shader_parameter("watch_sheet",sheet_energy)
 bay.horizon.material_override.set_shader_parameter("watch_flash_x",sheet_x)
 _tick_thunders(delta)

func _queue_thunder(delay:float,cue:String,pitch:float=1.0,gain:float=0.0) -> void:
 if pending_thunders.size()>=6:pending_thunders.pop_front()
 pending_thunders.append({"delay":maxf(0.02,delay),"cue":cue,"pitch":pitch,"gain":gain})

func _tick_thunders(delta:float) -> void:
 var i:=pending_thunders.size()-1
 while i>=0:
  pending_thunders[i].delay-=delta
  if float(pending_thunders[i].delay)<=0.0:
   var item:Dictionary=pending_thunders[i]
   pending_thunders.remove_at(i)
   game.sound.cue(str(item.cue),0.02,180,float(item.pitch),float(item.gain))
  i-=1

func lightning(target:=Vector3.INF,style:="") -> void:
 if not visual:return
 bolt_age=0.0
 sheet_age=0.0
 storm_index+=1
 var is_targeted:=target.is_finite()
 bolt_style="close" if is_targeted else (style if not style.is_empty() else "mid")
 bolt_strength=1.0 if bolt_style=="close" else (0.82 if bolt_style=="mid" else 0.68)
 bolt_point=target if is_targeted else Vector3(-7.95+sin(storm_index*2.34)*2.8,0.12,-2.1+cos(storm_index*1.71)*1.4)
 sheet_x=project(bolt_point).x/BAY_SIZE.x
 weather_light.position=bolt_point+Vector3.UP*(4.6 if bolt_style=="cloud_fork" else 3.4)
 var paths:Array=[]
 if bolt_style=="cloud_fork":
  # High-altitude horizontal/diagonal cloud-to-cloud crawler fork (does not hit sea)
  var start:=Vector3(-10.5+sin(storm_index*1.9)*2.4,9.2,-4.6)
  var end:=start+Vector3(4.8+cos(storm_index*2.1)*1.6,-1.8+sin(storm_index*3.1)*0.7,1.1)
  var trunk:=PackedVector3Array()
  for i in range(14):
   var u:=i/13.0
   var kink:=roundf(sin(i*11.4+storm_index)*6.0)*0.11*sin(PI*u)
   trunk.append(start.lerp(end,u)+Vector3(0,kink,kink*0.4))
  paths.append(trunk)
  for i in [3,6,9]:
   var junc:=trunk[i]
   var br:=PackedVector3Array([junc])
   var dir:=1.0 if i!=6 else -1.0
   for j in range(1,6):
    br.append(junc+Vector3(float(j)*0.34,dir*float(j)*0.24+sin(j*7.3+i)*0.12,float(j)*0.1))
   paths.append(br)
 else:
  var origin:=bolt_point+Vector3(-1.38 if bolt_style=="close" else -0.92,11.7,-3.6)
  var trunk:=PackedVector3Array()
  for i in range(16):
   var u:=i/15.0
   var notch:=roundf(sin(i*13.36+storm_index)*7.0)*(0.11 if bolt_style=="close" else 0.085)*sin(PI*u)
   trunk.append(origin.lerp(bolt_point,u)+Vector3.RIGHT*notch)
  paths.append(trunk)
  var nodes:Array=[3,5,7,9,11,13] if bolt_style=="close" else [4,7,10]
  for i in nodes:
   var junction:=trunk[i]
   var branch:=PackedVector3Array([junction])
   var side:=1.0 if i%2==0 else -1.0
   for j in range(1,6):
    var stride:=float(j)*(0.24 if bolt_style=="close" else 0.19)
    branch.append(junction+Vector3(side*(stride+sin(j*8.9+i)*0.12),-float(j)*0.24,-stride*0.18))
   paths.append(branch)
 strike_mesh.clear_surfaces()
 var ink_w:=0.16 if bolt_style=="close" else (0.12 if bolt_style=="mid" else 0.10)
 var core_w:=0.028 if bolt_style=="close" else (0.021 if bolt_style=="mid" else 0.017)
 _lightning_layer(paths,strike_ink,ink_w)
 _lightning_layer(paths,strike_core,core_w)
 strike.show()
 close_thunder_pending=true
 # Physically delayed thunder by distance/type — no artificial electronic spark sound
 match bolt_style:
  "close":
   var c_cue:="thunder_crack_close_2" if storm_index%2==1 else "thunder_crack_close"
   _queue_thunder(0.08,c_cue,0.94+fposmod(age*0.11,0.12),0.5)
  "mid":
   var m_cue:="thunder_clap_mid_2" if storm_index%2==1 else "thunder_clap_mid"
   _queue_thunder(0.55+fposmod(age*0.23,0.32),m_cue,0.93+fposmod(age*0.15,0.14),0.5)
  "cloud_fork":
   var r_cue:="thunder_rolling_storm_2" if storm_index%2==1 else "thunder_rolling_storm"
   _queue_thunder(0.95+fposmod(age*0.31,0.50),r_cue,0.92+fposmod(age*0.17,0.15),0.0)

func _lightning_layer(paths:Array,material:Material,width:float) -> void:
 strike_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
 for fork in range(paths.size()):
  var path:PackedVector3Array=paths[fork]
  for i in range(path.size()-1):
   var a:Vector3=path[i]
   var b:Vector3=path[i+1]
   var across:Vector3=(b-a).cross(bay.camera.basis.z).normalized()*width*(1.0 if fork==0 else lerpf(0.62,0.26,float(i)/path.size()))
   var vertices:=[a-across,a+across,b-across,a+across,b+across,b-across]
   var uvs:=[Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
   for v in range(6):
    strike_mesh.surface_set_uv(uvs[v])
    strike_mesh.surface_add_vertex(vertices[v])
 strike_mesh.surface_end()

func water_ring(at:Vector3,power:=0.5) -> void:
 if not visual:return
 ripples.append(Vector4(at.x,at.z,age,power))
 if ripples.size()>24:ripples.pop_front()

func _tick_ripples(delta:float,state:Dictionary) -> void:
 ripple_clock+=delta
 if ripple_clock>0.11:
  ripple_clock=0.0
  var n:=floori(age*9.0)
  water_ring(Vector3(-14.0+fposmod(n*7.319,22.0),0,-8.0+fposmod(n*3.793,17.0)),0.08)
  for id in sea.travel:
   var move:Dictionary=sea.travel[id]
   if move.age<Motion.SAIL_DURATION and (move.start as Vector3).distance_squared_to(move.goal)>0.05:
    water_ring(sea.locations[id],0.15)
 ripples=ripples.filter(func(r):return age-r.z<2.2)
 var waves:=PackedVector4Array()
 waves.resize(24)
 waves.fill(Vector4(0,0,-100,0))
 for i in range(ripples.size()):waves[i]=ripples[i]
 river.material_override.set_shader_parameter("watch_ripples",waves)
