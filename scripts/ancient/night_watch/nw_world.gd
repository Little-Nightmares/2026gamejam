extends RefCounted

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
var fish:Array[Sprite3D]=[]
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
var strike_ink:StandardMaterial3D
var strike_core:StandardMaterial3D
var weather:=""
var lightning_energy:=0.0
var sheet_timer:=1.65
var sheet_age:=1.0
var sheet_x:=0.30
var sheet_energy:=0.0
var bolt_age:=1.0
var bolt_point:=Vector3.ZERO
var thunder_at:=0
var wall_warmth:=1.0
var storm_index:=0
var blood_tide:=0.0
var battle_energy:=0.0
var visual:=DisplayServer.get_name()!="headless"
var lens_age:=1.0
var camera_kick:=Vector2.ZERO
var rain:Array[MultiMeshInstance3D]=[]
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
 for i in range(8):
  var lamp:=Sprite3D.new()
  lamp.texture=FISH_TEX
  lamp.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  lamp.pixel_size=0.010
  lamp.position=Vector3(9.40,3.13,-4.8+i*1.46)
  lamp.modulate=Color("ffd78a")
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
 mirror.cull_mask=1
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
  var surface:StandardMaterial3D=ribbon.material_override
  var base:Color=[Color("4e687e"),Color("7395ad"),Color("a9bfcd")][layer]
  surface.albedo_color=base.lerp(Color("cce9ff"),0.36*sheet_energy+0.64*lightning_energy)
  surface.emission=surface.albedo_color
  var speed:=0.52+layer*0.34+severity*0.19+gale*0.24
  for i in range(rain_count):
   var salt:=float(i)+layer*89.0
   var t:=fposmod(age*speed+salt*0.6180339,1.0)
   var x:=fposmod(salt*0.724989+t*tilt*0.23,1.0)*32.0-18.0
   var z:=fposmod(salt*0.43845,1.0)*9.5-11.0+layer*7.7
   ribbon.multimesh.set_instance_transform(i,Transform3D(angle,Vector3(x,13.0*(1.0-t),z)))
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
 return {"sites":sites,"lines":lines,"gifts":gifts,"upgrades":life.upgrades.duplicate(true),
  "recipes":life.recipes_unlocked.duplicate(true),"hydrology":state.ancient_trace("hydrology_deduced",false)}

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
 bay.camera.position=camera_home+bay.camera.basis.x*(kick.x+sin(age*52)*trauma*0.064)+bay.camera.basis.y*(-kick.y+cos(age*61)*trauma*0.045)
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
  for i in range(mist_planes.size()):mist_planes[i].position.y=river.position.y+0.24+0.38*i
  var environment:Environment=bay.get_node("WorldEnvironment").environment
  environment.ambient_light_color=Color("657ca8").lerp(Color("9baeb7"),mist*0.48).lerp(Color("b0dfc4"),dawn)
  environment.ambient_light_energy=0.21+mist*0.016+dawn*0.39
  environment.fog_enabled=mist>0.02
  environment.fog_light_color=Color("758f91")
  environment.fog_density=mist*0.003
  var moon:DirectionalLight3D=bay.get_node("Moonlight")
  moon.light_color=Color("a1c7ef").lerp(Color("e5b7ab"),blood_tide*0.77).lerp(Color("ffe8b1"),dawn)
  moon.light_energy=1.03-mist*0.19-gale*0.32+dawn*0.56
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
  bay.passage_boat.position.x=lerpf(5.5,10.8,1.0-crossing/0.72)
 bay.passage_boat.visible=crossing>0.0
 var warmth:=clampf(float(state.lamp)/float(state.max_lamp),0.0,1.0)
 if result=="lost":dim_time=minf(2.25,dim_time+delta)
 wall_warmth=warmth if result!="lost" else 1.0-smoothstep(0.18,1.98,dim_time)
 for i in range(flames.size()):
  var level:=warmth if result!="lost" else 1.0-smoothstep(i*0.12,0.65+i*0.12,dim_time)
  flames[i].light_energy=1.46*(0.07+0.93*level)*(0.95+sin(age*4.8+i)*0.05)
  if visual and i<halos.size():
   halos[i].global_position=bay.lantern_sprites[i].global_position+Vector3(0,0.04,0.15)
   halos[i].material_override.set_shader_parameter("intensity",0.62*level)
 if visual:
  for i in range(pools.size()):
   var pulse:=0.94+sin(age*4.4+i*1.03)*0.065
   pools[i].light_energy=(1.42 if i==0 else 0.96)*wall_warmth*pulse
 for i in range(fish.size()):
  fish[i].visible=(state.grid[i] and (result!="lost" or dim_time<i*0.26+0.25)) or (result=="won" and i<6)

func close() -> void:
 canvas.hide()
 if visual:
  game.renderer.viewport.render_target_update_mode=street_update
  game.renderer.mirror.render_target_update_mode=street_mirror_update

func _make_effects() -> void:
 night_fx=Node3D.new()
 night_fx.name="BayWeather"
 bay.add_child(night_fx)
 for layer in range(3):
  var ribbons:=_weather_mesh(["FarRain","MidRain","NearRain"][layer],[96,118,72][layer],Vector3([0.011,0.018,0.028][layer],[0.26,0.40,0.62][layer],0.018),Color("7395ad"))
  ribbons.material_override=ribbons.multimesh.mesh.material
  rain.append(ribbons)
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
 strike.layers=8
 strike.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 strike.hide()
 night_fx.add_child(strike)
 strike_ink=_emissive(Color("4b9ee8"),1.42)
 strike_core=_emissive(Color("d7f4ff"),2.20)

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
 for lane in range(3):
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

func _tick_weather(delta:float,state:Dictionary,result:String) -> void:
 var condition:String=state.get("weather","") if result.is_empty() or result=="won" else ""
 if condition!=weather:
  weather=condition
  sheet_timer=1.24
 var cloudy:=weather=="storm" or int(state.watch)>=2
 if cloudy and result.is_empty():
  sheet_timer-=delta
  if sheet_timer<=0.0:
   sheet_age=0.0
   sheet_x=0.18+0.36*fposmod(float(storm_index)*0.618+age*0.27,1.0)
   sheet_timer=3.45+fposmod(age*0.63,2.0)
 sheet_age+=delta
 bolt_age+=delta
 sheet_energy=(1.0-smoothstep(0.04,0.28,sheet_age))*(0.57 if weather=="storm" else 0.39)
 lightning_energy=maxf((1.0-smoothstep(0.022,0.072,bolt_age)),smoothstep(0.080,0.105,bolt_age)*(1.0-smoothstep(0.121,0.18,bolt_age))*0.85)
 blood_tide=move_toward(blood_tide,1.0 if (weather=="moon" or state.get("biome","")=="moon") and result.is_empty() else 0.0,delta)
 battle_energy=maxf(0.0,battle_energy-delta*35.0)
 battle_light.light_energy=battle_energy
 strike.visible=lightning_energy>0.12
 storm_key.light_energy=lightning_energy*1.76+sheet_energy*0.44
 weather_light.light_color=Color("a9ddff") if lightning_energy>0.02 else Color("ff583c")
 weather_light.light_energy=lightning_energy*7.0+blood_tide*1.36
 var sky:=maxf(lightning_energy*0.74,sheet_energy*0.35)
 for material in [river.material_override,bay.horizon.material_override]+mist_slices:
  material.set_shader_parameter("watch_blood_tide",blood_tide)
  material.set_shader_parameter("watch_sky_flash",sky)
 bay.horizon.material_override.set_shader_parameter("watch_sheet",sheet_energy)
 bay.horizon.material_override.set_shader_parameter("watch_flash_x",sheet_x)
 if thunder_at>0 and Time.get_ticks_msec()>=thunder_at:
  game.sound.cue("gate_slam",0.027,280,0.53,-6)
  thunder_at=0

func lightning(target:=Vector3.INF) -> void:
 if not visual:return
 bolt_age=0.0
 sheet_age=0.0
 storm_index+=1
 bolt_point=Vector3(-7.95+sin(storm_index*2.34)*2.6,0.12,-2.1) if not target.is_finite() else target
 sheet_x=project(bolt_point).x/BAY_SIZE.x
 weather_light.position=bolt_point+Vector3.UP*3.4
 var origin:=bolt_point+Vector3(-1.38,11.7,-3.6)
 var trunk:=PackedVector3Array()
 for i in range(16):
  var u:=i/15.0
  var notch:=roundf(sin(i*13.36+storm_index)*7.0)*0.095*sin(PI*u)
  trunk.append(origin.lerp(bolt_point,u)+Vector3.RIGHT*notch)
 var paths:Array=[trunk]
 for i in [4,6,9,11]:
  var junction:=trunk[i]
  var branch:=PackedVector3Array([junction])
  var side:=1.0 if i in [4,9] else -1.0
  for j in range(1,6):
   var stride:=float(j)*0.22
   branch.append(junction+Vector3(side*(stride+sin(j*8.9+i)*0.12),-float(j)*0.24,-stride*0.18))
  paths.append(branch)
 strike_mesh.clear_surfaces()
 _lightning_layer(paths,strike_ink,0.071)
 _lightning_layer(paths,strike_core,0.024)
 strike.show()
 thunder_at=Time.get_ticks_msec()+340
 game.sound.cue("electric_spark",0.017,190,1.13,-4)

func _lightning_layer(paths:Array,material:Material,width:float) -> void:
 strike_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
 for fork in range(paths.size()):
  var path:PackedVector3Array=paths[fork]
  for i in range(path.size()-1):
   var a:Vector3=path[i]
   var b:Vector3=path[i+1]
   var across:Vector3=(b-a).cross(bay.camera.basis.z).normalized()*width*(1.0 if fork==0 else lerpf(0.62,0.26,float(i)/path.size()))
   for point in [a-across,a+across,b-across,a+across,b+across,b-across]:
    strike_mesh.surface_add_vertex(point)
 strike_mesh.surface_end()
