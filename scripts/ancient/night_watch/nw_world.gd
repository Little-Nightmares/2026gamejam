extends RefCounted

const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const LAMP_ROOT:="Scenery/WatergateStone/DoubleEavedTower/"
const FISH_TEX=preload("res://art/cosart/prop_01_fish_lantern/fish_lit.png")
const STREET_LANTERN=preload("res://art/cosart/pack_street_ancient/xs_decals/anc_decal_hanging_lantern_v04.png")
var game
var river:MeshInstance3D
var leaf:Node3D
var river_y:float
var leaf_home:Vector3
var leaf_visible:bool
var flames:Array[OmniLight3D]=[]
var energy:Array[float]=[]
var display:Node3D
var permanent:Node3D
var fish:Array[Sprite3D]=[]
var glows:Array[OmniLight3D]=[]
var age:=0.0
var shake:=0.0
var lowering:=0.0
var previous_tide:=-1
var boat
var boat_home:Vector3
var crossing:=0.0
var dim_time:=0.0
var night_fx:Node3D
var weather_light:OmniLight3D
var battle_light:OmniLight3D
var strike:MeshInstance3D
var motes:MultiMeshInstance3D
var strike_mesh:ImmediateMesh
var strike_ink:StandardMaterial3D
var strike_core:StandardMaterial3D
var moon:MeshInstance3D
var weather:=""
var lightning_energy:=0.0
var strike_timer:=0.85
var storm_index:=0
var blood_tide:=0.0
var warmth_burst:=0.0
var battle_energy:=0.0
var visual:=DisplayServer.get_name()!="headless"

func _init(chapter) -> void:
 game=chapter
 river=game.renderer.rig.get_node("River")
 river_y=river.position.y
 leaf=game.level.get_node("Mechanics/GateLeaf")
 boat=game.level.get_node("Mechanics/RescueBoat0")
 boat_home=boat.position
 leaf_home=leaf.position
 leaf_visible=leaf.visible
 for side in ["West","East"]:
  var flame:OmniLight3D=game.level.get_node(LAMP_ROOT+"TowerLanternGlow"+side)
  flames.append(flame)
  energy.append(flame.light_energy)
 permanent=game.level.get_node_or_null("NightWatchLanterns")
 if permanent:permanent.hide()
 display=lantern_row(game.level,0,"WatchSessionLanterns",8)
 for n in display.get_children():
  if n is Sprite3D:fish.append(n);glows.append(n.get_child(0))
 if visual:_make_effects()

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
 game.renderer.add_shake(0.63 if dawn else 0.42)
 if dawn:bloom(1.4)
 else:flash(Color("f5cc74"),12.0,Vector3(108,4.0,2.6))

func block() -> void:
 shake=0.47
 game.renderer.add_shake(0.66)
 game.river_ripples(5,108.0,1.0,true)
 game.sound.cue("rope_strain",0.05,130,0.85)
 flash(Color("84e5ff"),13.0,Vector3(108,1.7,2.98))

func wound() -> void:
 game.renderer.add_shake(1.6)
 flash(Color("ff432c"),9.0,Vector3(108,2.6,2.5))

func bloom(power:float) -> void:
 warmth_burst=maxf(warmth_burst,power)
 if visual:
  flash(Color("ffb347"),7.0*power,Vector3(108,2.1,3.5))
  game.river_ripples(2,108.0,1.0)

func flash(color:Color,power:float,at:Vector3) -> void:
 if not visual:return
 battle_light.position=at
 battle_light.light_color=color
 battle_energy=maxf(battle_energy,power)

func send_boat() -> void:
 crossing=0.72

func tick(delta:float,state:Dictionary,result:String) -> void:
 age+=delta
 var retreat:=result=="retreat"
 game.renderer.frame_scene(108.0,2.8+lowering*6.2,1.18+lowering*0.75,lowering*2.15)
 if retreat:lowering=move_toward(lowering,1,delta*0.46)
 river.position.y=lerpf(river.position.y,river_y+(float(state.tide)-2.0)*0.10,1.0-exp(-delta*3.0))
 if previous_tide>=0 and state.tide!=previous_tide:game.river_ripples(2,108.0,1.0)
 previous_tide=state.tide
 shake=maxf(0.0,shake-delta)
 leaf.visible=retreat or shake>0.0 or leaf_visible
 leaf.position=leaf_home+Vector3(sin(age*41.0)*shake*0.21,0,0)
 if retreat:leaf.position.y=lerpf(maxf(1.4,leaf_home.y),1.4,smoothstep(0.0,1.0,lowering))
 if crossing>0:
  crossing=maxf(0,crossing-delta)
  boat.position.x=lerpf(103.0,113.0,1-crossing/0.72)
 var warmth:=clampf(float(state.lamp)/float(state.max_lamp),0.0,1.0)
 if result=="lost":dim_time=minf(2.25,dim_time+delta)
 for i in range(flames.size()):
  var glow:=warmth
  if result=="lost":glow=1.0-smoothstep(float(i)*0.72,1.2+float(i)*0.72,dim_time)
  flames[i].light_energy=energy[i]*(0.15+0.85*glow)
 for i in range(fish.size()):
  fish[i].visible=(state.grid[i] and (result!="lost" or dim_time<float(i)*0.26+0.25)) or (result=="won" and i<6)
  glows[i].light_energy=0.62+sin(age*5+float(i))*0.16
 if visual:_tick_effects(delta,state,result)

func close() -> void:
 river.position.y=river_y
 leaf.visible=leaf_visible
 leaf.position=leaf_home
 boat.position=boat_home
 for i in range(flames.size()):flames[i].light_energy=energy[i]
 if is_instance_valid(permanent):permanent.show()
 display.queue_free()
 if visual:
  _weather_surface(0.0,0.0)
  night_fx.queue_free()

func _make_effects() -> void:
 night_fx=Node3D.new()
 night_fx.name="WatchBattleEffects"
 game.level.add_child(night_fx)
 weather_light=_light_at(Vector3(108,5,3),15.0)
 battle_light=_light_at(Vector3(108,2,3),8.0)
 strike_mesh=ImmediateMesh.new()
 strike=MeshInstance3D.new()
 strike.mesh=strike_mesh
 strike.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 strike.visible=false
 night_fx.add_child(strike)
 strike_ink=_emissive(Color("6bc9ff"),2.0)
 strike_core=_emissive(Color("defaff"),2.8)
 moon=MeshInstance3D.new()
 moon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var disc:=QuadMesh.new()
 disc.size=Vector2(4.5,4.5)
 moon.mesh=disc
 var moon_surface:=ShaderMaterial.new()
 moon_surface.shader=preload("res://shaders/cinematic/watch_blood_moon.gdshader")
 moon.material_override=moon_surface
 moon.position=Vector3(119.7,10.9,-24)
 moon.hide()
 night_fx.add_child(moon)
 motes=MultiMeshInstance3D.new()
 motes.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var swarm:=MultiMesh.new()
 swarm.transform_format=MultiMesh.TRANSFORM_3D
 swarm.use_colors=true
 var pixel:=QuadMesh.new()
 pixel.size=Vector2(0.075,0.075)
 swarm.mesh=pixel
 swarm.instance_count=67
 motes.multimesh=swarm
 var spark:=_emissive(Color("ffd18a"),1.8)
 spark.vertex_color_use_as_albedo=true
 spark.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 motes.material_override=spark
 night_fx.add_child(motes)

func _light_at(at:Vector3,radius:float) -> OmniLight3D:
 var light:=OmniLight3D.new()
 light.position=at
 light.omni_range=radius
 light.light_energy=0
 light.shadow_enabled=false
 night_fx.add_child(light)
 return light

func _emissive(color:Color,power:float) -> StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.albedo_color=color*power
 return mat

func _tick_effects(delta:float,state:Dictionary,result:String) -> void:
 var condition:String=state.get("weather","") if result.is_empty() else ""
 if condition!=weather:
  weather=condition
  strike_timer=0.85
  lightning_energy=0.0
 if weather=="storm":
  strike_timer-=delta
  if strike_timer<=0.0:lightning()
 lightning_energy=maxf(0.0,lightning_energy-delta*2.65)
 blood_tide=move_toward(blood_tide,1.0 if weather=="moon" else 0.0,delta*1.8)
 warmth_burst=maxf(0.0,warmth_burst-delta*0.77)
 battle_energy=maxf(0.0,battle_energy-delta*33.0)
 battle_light.light_energy=battle_energy
 strike.visible=lightning_energy>0.13
 weather_light.light_color=Color("a9ddff") if lightning_energy>0 else Color("ff583c")
 weather_light.light_energy=lightning_energy*11.0+blood_tide*2.7
 moon.visible=blood_tide>0.2
 _weather_surface(blood_tide,lightning_energy*0.54)
 var cols:=4 if "R26" in state.relics else 3
 var diagram:=Pattern.scan(state.grid,cols)
 var jubilee:bool=int(state.morale)>=10 or diagram.full or not diagram.pairs.is_empty() or not diagram.rows.is_empty()
 var density:=clampf((0.72 if jubilee else 0.0)+warmth_burst*0.5,0,1)
 motes.visible=density>0.01
 if motes.visible:
  motes.multimesh.visible_instance_count=roundi(density*motes.multimesh.instance_count)
  for i in range(motes.multimesh.visible_instance_count):
   var offset:=float(i)*1.618
   var bob:=fposmod(age*(0.45+fposmod(offset,0.7))+offset,4.9)
   var at:=Vector3(108+sin(offset*5.63)*7.4+cos(age+offset)*0.42,0.12+bob,3.2+cos(offset*2.48)*2.3)
   var size:=0.45+(0.45+0.55*sin(age*4.7+offset))*0.7
   motes.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),at))
   motes.multimesh.set_instance_color(i,Color("fff1bf").lerp(Color("ff8e46"),fposmod(offset,1.0)))
 if jubilee:
  for i in range(flames.size()):flames[i].light_energy*=1.32+sin(age*5.8+i)*0.22

func _weather_surface(red:float,blue:float) -> void:
 var water:ShaderMaterial=river.material_override
 var sky:ShaderMaterial=game.renderer.sky_surface
 for material in [water,sky]:
  material.set_shader_parameter("watch_blood_tide",red)
  material.set_shader_parameter("watch_sky_flash",blue)

func lightning() -> void:
 if not visual:return
 lightning_energy=1.0
 strike_timer=3.6+fposmod(storm_index*0.71,1.7)
 storm_index+=1
 var x:=104.7+sin(storm_index*2.34)*0.8
 var trunk:=PackedVector3Array()
 for i in range(12):
  var u:=i/11.0
  trunk.append(Vector3(x+1.8*u+(sin(i*13.36+storm_index)*0.43 if i>0 else 0.0),5.8-3.71*u,3.75))
 var paths:Array=[trunk]
 for i in [4,7,8]:
  var head:Vector3=trunk[i]
  var side:float=1.0 if i==7 else -1.0
  paths.append(PackedVector3Array([head,head+Vector3(side*0.33,-0.33,0),head+Vector3(side*0.65,-0.47,0),head+Vector3(side*1.01,-0.71,0)]))
 strike_mesh.clear_surfaces()
 _lightning_layer(paths,strike_ink,0.055)
 _lightning_layer(paths,strike_core,0.019)
 strike.show()
 game.sound.cue("electric_spark",0.02,270,0.78,-4)

func _lightning_layer(paths:Array,material:Material,width:float) -> void:
 strike_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
 for path in paths:
  for i in range(path.size()-1):
   var a:Vector3=path[i]
   var b:Vector3=path[i+1]
   var across:=Vector3(-(b-a).y,(b-a).x,0).normalized()*width
   for point in [a-across,a+across,b-across,a+across,b+across,b-across]:
    strike_mesh.surface_add_vertex(point)
 strike_mesh.surface_end()
