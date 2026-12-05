extends Node3D

const ARCH=preload("res://shaders/cinematic/ancient_pixel_arch.gdshader")
const LANTERN=preload("res://art/cosart/pack_street_ancient/xs_decals/anc_decal_hanging_lantern_v04.png")
const SHEN=preload("res://art/cosart/chr_a04_shenan/patrol_with_tally.png")
const GUARD=preload("res://art/cosart/chr_npc_citizens/ancient_canal_guard_idle.png")
const TRAVELER=preload("res://art/cosart/chr_player_traveler/traveler_idle.png")
const BOAT=preload("res://art/cosart/night_watch/threat_refugee_boat.png")
const FRONT:=9.15
const GATE_Z:=-0.35
const LANES:=[-6.10,GATE_Z,5.60]

@onready var camera:Camera3D=$BayCamera
@onready var water:MeshInstance3D=$Water
@onready var horizon:MeshInstance3D=$Horizon
@onready var fortress:Node3D=$Fortress
@onready var fleet:Node3D=$Fleet
var gate_leaf:Node3D
var passage_boat:Sprite3D
var lamps:Array[OmniLight3D]=[]
var lantern_sprites:Array[Sprite3D]=[]
var guns:Array[Marker3D]=[]
var braziers:Array[Marker3D]=[]
var sentries:Array[Sprite3D]=[]
var sentry_homes:Array[Vector3]=[]
var tassels:Array[MeshInstance3D]=[]
var windows:Array[StandardMaterial3D]=[]
var banners:Array[MeshInstance3D]=[]
var banner_material:ShaderMaterial
var stone:ShaderMaterial
var capstone:ShaderMaterial
var timber:ShaderMaterial
var lacquer:ShaderMaterial
var tile:ShaderMaterial
var ridge:ShaderMaterial
var iron:StandardMaterial3D

func _ready() -> void:
 # Keep the backdrop inside the orthographic frustum. It sits beyond the island silhouettes.
 horizon.global_transform=Transform3D(camera.global_basis,camera.global_position-camera.global_basis.z*79.0)
 stone=_material(0,Color("687780"),Color("293e47"))
 capstone=_material(0,Color("8a9090"),Color("3b4f53"))
 timber=_material(2,Color("524334"),Color("2e2423"))
 lacquer=_material(2,Color("795043"),Color("44282c"))
 tile=_material(3,Color("394752"),Color("252f43"))
 ridge=_material(3,Color("6b6d66"),Color("3c4d54"))
 iron=StandardMaterial3D.new()
 iron.albedo_color=Color("48555a")
 iron.metallic=0.48
 iron.roughness=0.58
 banner_material=ShaderMaterial.new()
 banner_material.shader=preload("res://shaders/cinematic/watch_bay_banner.gdshader")
 _distance()
 _walls()
 _water_gate()
 _inner_windows()
 for i in range(LANES.size()):_bastion(i,LANES[i])
 passage_boat=_sprite(fleet,BOAT,Vector3(6,0.64,0),1.56)
 passage_boat.hide()

func _distance() -> void:
 for layer in range(2):
  var shape:=SurfaceTool.new()
  shape.begin(Mesh.PRIMITIVE_TRIANGLES)
  var material:=StandardMaterial3D.new()
  material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  material.cull_mode=BaseMaterial3D.CULL_DISABLED
  material.albedo_color=Color("2c4257") if layer==0 else Color("1e3042")
  shape.set_material(material)
  var z:float=-11.15+layer*0.92
  for i in range(60):
   var x:float=-27.0+i*0.72
   var crest:=0.5+0.61*sin(i*0.32+layer*2.3)+0.21*sin(i*0.86)
   var next:=0.5+0.61*sin((i+1)*0.32+layer*2.3)+0.21*sin((i+1)*0.86)
   var a:=Vector3(x,-1.0,z)
   var b:=Vector3(x,crest,z)
   var c:=Vector3(x+0.72,next,z)
   var d:=Vector3(x+0.72,-1.0,z)
   for point in [a,b,c,a,c,d]:shape.add_vertex(point)
  shape.generate_normals()
  var mesh:=MeshInstance3D.new()
  mesh.layers=2
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mesh.mesh=shape.commit()
  add_child(mesh)

func _material(mode:int,base:Color,accent:Color) -> ShaderMaterial:
 var material:=ShaderMaterial.new()
 material.shader=ARCH
 material.set_shader_parameter("mat_mode",mode)
 material.set_shader_parameter("base_color",base)
 material.set_shader_parameter("accent_color",accent)
 material.set_shader_parameter("wet_origin",0.0)
 if mode==0:material.set_shader_parameter("bay_wet_sheen",0.82)
 return material

func _box(parent:Node3D,at:Vector3,extent:Vector3,material:Material) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 var mesh:=BoxMesh.new()
 mesh.size=extent
 part.mesh=mesh
 part.material_override=material
 part.position=at
 parent.add_child(part)
 return part

func _walls() -> void:
 for segment in [Vector2(-15.2,-2.22),Vector2(1.52,13.4)]:
  var length:float=segment.y-segment.x
  var midpoint:float=(segment.x+segment.y)*0.5
  _box(fortress,Vector3(FRONT+2.80,1.30,midpoint),Vector3(5.1,4.0,length),stone)
  _box(fortress,Vector3(FRONT+2.24,0.15,midpoint),Vector3(6.30,0.62,length+0.14),capstone)
  _box(fortress,Vector3(FRONT+2.65,0.82,midpoint),Vector3(5.84,0.32,length+0.05),stone)
  _box(fortress,Vector3(FRONT+2.67,3.27,midpoint),Vector3(5.8,0.31,length),capstone)
  _box(fortress,Vector3(FRONT+0.20,3.52,midpoint),Vector3(0.53,0.33,length),stone)
  for i in range(int(length/0.82)):
   var z:float=segment.x+0.42+i*0.82
   _box(fortress,Vector3(FRONT+0.22,3.86,z),Vector3(0.68,0.59,0.51),stone)
   _box(fortress,Vector3(FRONT+0.22,4.16,z),Vector3(0.72,0.10,0.55),capstone)
  for i in range(int(length/1.9)):
   var z:float=segment.x+0.72+i*1.9
   _box(fortress,Vector3(FRONT+0.18,1.47,z),Vector3(0.45,2.22,0.42),stone)
   _box(fortress,Vector3(FRONT+0.14,0.43,z),Vector3(0.87,0.20,0.73),capstone)
 for z in [-7.8,-4.0,3.6,7.5,10.3]:
  _bracket_lamp(Vector3(FRONT-0.14,2.78,z),0.85)
 # Distant curtain walls on the city side let the strong silhouette fall behind the waterfront.
 _box(fortress,Vector3(15.52,1.35,-0.38),Vector3(2.1,2.95,30),stone)
 _box(fortress,Vector3(15.52,2.90,-0.38),Vector3(2.36,0.25,30),capstone)
 for z in [-9.4,-4.2,3.8,7.4,10.8]:
  _box(fortress,Vector3(13.23,3.45,z),Vector3(0.24,0.23,0.83),timber)
  _box(fortress,Vector3(13.37,3.61,z+0.26),Vector3(0.53,0.52,0.42),timber)
  _box(fortress,Vector3(13.37,3.77,z+0.26),Vector3(0.56,0.048,0.44),iron)
 for z in [-9.3,3.36,7.67]:
  var pole:=Vector3(FRONT+0.58,4.16,z)
  _box(fortress,pole+Vector3(0,0.61,0),Vector3(0.10,1.25,0.12),timber)
  _box(fortress,pole+Vector3(0.025,0.83,0.25),Vector3(0.055,0.53,0.62),lacquer)
  _box(fortress,pole+Vector3(-0.005,1.08,0.27),Vector3(0.07,0.04,0.60),ridge)

func _water_gate() -> void:
 var root:=Node3D.new()
 root.name="DoubleEavedWatergate"
 root.position=Vector3(FRONT+0.53,0,GATE_Z)
 fortress.add_child(root)
 for side in [-1,1]:
  _box(root,Vector3(0.62,1.40,side*1.57),Vector3(3.0,3.03,0.76),stone)
  _box(root,Vector3(-0.76,0.86,side*1.42),Vector3(0.61,2.12,0.43),capstone)
  for step in range(4):
   _box(root,Vector3(-0.78-step*0.13,0.13+0.13*step,side*(1.23+0.11*step)),Vector3(0.77,0.22,0.39),stone)
 for i in range(15):
  var a:float=PI*i/14.0
  var z:=cos(a)
  var y:=sin(a)
  _box(root,Vector3(-0.73,1.37+y*1.32,z*1.32),Vector3(0.62,0.38,0.39),capstone).rotation.x=-a
 _box(root,Vector3(0.62,3.00,0),Vector3(3.30,0.66,4.18),stone)
 _box(root,Vector3(0.63,3.39,0),Vector3(3.61,0.22,4.46),capstone)
 gate_leaf=_box(root,Vector3(0.72,2.86,0),Vector3(0.18,2.28,2.24),timber)
 gate_leaf.name="SlidingGate"
 for z in [-0.85,-0.43,0.0,0.43,0.85]:
  _box(gate_leaf,Vector3(-0.11,0,z),Vector3(0.07,2.26,0.09),iron)
 _box(root,Vector3(0.53,3.94,0),Vector3(3.23,0.99,3.75),lacquer)
 for z in [-1.72,-1.06,-0.38,0.38,1.06,1.72]:
  _box(root,Vector3(-1.07,4.05,z),Vector3(0.18,1.28,0.15),timber)
  _box(root,Vector3(-1.018,4.17,z+0.18),Vector3(0.06,0.47,0.26),iron)
 _roof(root,Vector3(0.53,4.50,0),2.35,2.51,1.44)
 _box(root,Vector3(0.54,5.26,0),Vector3(2.14,1.12,2.91),lacquer)
 for z in [-1.18,-0.42,0.42,1.18]:
  _box(root,Vector3(-0.60,5.31,z),Vector3(0.12,0.53,0.31),iron)
 _roof(root,Vector3(0.54,5.86,0),1.66,1.91,1.01)
 for z in [-1.81,1.81]:_bracket_lamp(root.position+Vector3(-1.07,3.79,z),1.18)
 var plaque:=Label3D.new()
 plaque.text="永昌水门"
 plaque.font_size=64
 plaque.pixel_size=0.0088
 plaque.outline_size=13
 plaque.outline_modulate=Color("2d2422")
 plaque.modulate=Color("ffe0a0")
 plaque.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 plaque.position=Vector3(-1.20,4.07,1.68)
 root.add_child(plaque)

func _roof(parent:Node3D,at:Vector3,span:float,depth:float,rise:float) -> void:
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 mesh.set_material(tile)
 for flank in [-1,1]:
  for i in range(8):
   var p:=float(i)/8.0
   var q:=float(i+1)/8.0
   var a:=_eave(at,flank,p,-1,span,depth,rise)
   var b:=_eave(at,flank,q,-1,span,depth,rise)
   var c:=_eave(at,flank,q,1,span,depth,rise)
   var d:=_eave(at,flank,p,1,span,depth,rise)
   var vertices:=[c,b,a,d,c,a] if flank<0 else [a,b,c,a,c,d]
   for v in vertices:mesh.add_vertex(v)
  for end in [-1,1]:
   for i in range(8):
    var p:=float(i)/8.0
    var q:=float(i+1)/8.0
    _beam(parent,_eave(at,flank,p,end,span,depth,rise),_eave(at,flank,q,end,span,depth,rise),0.118,ridge)
  _beam(parent,_eave(at,flank,1,-1,span,depth,rise),_eave(at,flank,1,1,span,depth,rise),0.19,ridge)
 mesh.generate_normals()
 var roof:=MeshInstance3D.new()
 roof.mesh=mesh.commit()
 parent.add_child(roof)
 var crown:=at+Vector3(0,rise,0)
 _beam(parent,crown+Vector3(0,0,-depth*0.77),crown+Vector3(0,0,depth*0.77),0.19,ridge)
 for end in [-1,1]:
  _beam(parent,crown+Vector3(0,0,end*depth*0.75),crown+Vector3(0,0.25,end*depth*0.91),0.15,ridge)

func _eave(at:Vector3,flank:int,t:float,end:int,span:float,depth:float,rise:float) -> Vector3:
 return at+Vector3(flank*t*span,rise*(1.0-pow(t,0.68))+0.10*pow(t,5),end*depth*lerpf(0.75,1.0,t))

func _beam(parent:Node3D,a:Vector3,b:Vector3,thickness:float,material:Material) -> void:
 var part:=_box(parent,(a+b)*0.5,Vector3(thickness,thickness,a.distance_to(b)+0.06),material)
 part.look_at(parent.to_global(b),Vector3.UP)

func _bastion(i:int,z:float) -> void:
 var front:=FRONT-0.58 if i!=1 else FRONT-0.64
 var t:=Node3D.new()
 t.name=["NorthBattery","CentralBattery","SouthBattery"][i]
 t.position=Vector3(front,0,z+(1.09 if i==1 else 0.0))
 fortress.add_child(t)
 if i!=1:
  _box(t,Vector3(0.26,1.54,0),Vector3(2.42,3.12,2.39),stone)
  _box(t,Vector3(0.22,0.20,0),Vector3(3.01,0.42,2.80),capstone)
  _box(t,Vector3(0.23,3.07,0),Vector3(2.62,0.25,2.54),capstone)
  for dz in [-1.08,-0.62,0.62,1.08]:
   _box(t,Vector3(-1.00,3.39,dz),Vector3(0.34,0.54,0.33),stone)
  for dz in [-1.03,1.03]:_box(t,Vector3(0.22,3.33,dz),Vector3(2.30,0.35,0.24),stone)
  _bracket_lamp(t.position+Vector3(-1.08,2.24,0.43),0.76)
  for dz in [-0.78,0.78]:
   _box(t,Vector3(0.93,4.04,dz),Vector3(0.15,1.41,0.15),lacquer)
  _roof(t,Vector3(0.91,4.68,0.0),0.91,1.15,0.49)
 var cannon:=Node3D.new()
 cannon.position=Vector3(-0.60,3.43,0)
 t.add_child(cannon)
 _box(cannon,Vector3(0.16,-0.22,0),Vector3(0.87,0.39,0.59),timber)
 var tube:=MeshInstance3D.new()
 var metal:=CylinderMesh.new()
 metal.top_radius=0.135
 metal.bottom_radius=0.20
 metal.height=1.24
 metal.radial_segments=10
 tube.mesh=metal
 tube.material_override=iron
 tube.rotation.z=PI*0.5+0.10
 tube.position=Vector3(-0.21,0.18,0)
 cannon.add_child(tube)
 var mouth:=MeshInstance3D.new()
 var rim:=TorusMesh.new()
 rim.inner_radius=0.11
 rim.outer_radius=0.17
 rim.rings=10
 rim.ring_segments=5
 mouth.mesh=rim
 mouth.material_override=capstone
 mouth.rotation.z=PI*0.5+0.10
 mouth.position=Vector3(-0.84,0.24,0)
 cannon.add_child(mouth)
 var marker:=Marker3D.new()
 marker.name="Muzzle"
 marker.position=Vector3(-0.93,0.24,0)
 cannon.add_child(marker)
 guns.append(marker)
 var coals:=Marker3D.new()
 coals.position=Vector3(-1.10,3.61,0.66)
 t.add_child(coals)
 braziers.append(coals)
 _box(coals,Vector3(0,-0.13,0),Vector3(0.28,0.13,0.28),iron)
 _box(coals,Vector3(0,-0.045,0),Vector3(0.40,0.075,0.32),iron)
 var ember:=StandardMaterial3D.new()
 ember.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ember.albedo_color=Color("ff8c38")
 for ember_index in range(5):
  _box(coals,Vector3(sin(ember_index*4.1)*0.11,0.018+0.035*(ember_index%3),cos(ember_index*4.1)*0.08),Vector3(0.044,0.10,0.047),ember)
 var pole_at:=Vector3(0.22,4.28,0.90 if i!=1 else 1.23)
 _box(t,pole_at,Vector3(0.085,1.55,0.085),timber)
 var flag:=MeshInstance3D.new()
 var cloth:=PlaneMesh.new()
 cloth.orientation=PlaneMesh.FACE_Z
 cloth.size=Vector2(0.93,0.50)
 cloth.subdivide_width=10
 flag.mesh=cloth
 flag.position=pole_at+Vector3(-0.47,0.51,0)
 flag.material_override=banner_material
 flag.extra_cull_margin=0.45
 t.add_child(flag)
 banners.append(flag)
 var actor:=_sprite(t,[GUARD,SHEN,TRAVELER][i],Vector3(0.48,3.86,-0.49),0.93,true)
 actor.name=["Lookout","ShenAn","Traveler"][i]
 sentries.append(actor)
 sentry_homes.append(actor.position)
 if i==2:_bracket_lamp(t.position+Vector3(0.04,3.84,-0.98),0.48)
 for dz in [-1.32,1.32]:
  var post:=_box(t,Vector3(-1.24,0.18,dz),Vector3(0.25,1.28,0.28),timber)
  post.rotation.z=-0.11
  _box(t,Vector3(-1.24,0.64,dz),Vector3(0.30,0.13,0.32),iron)

func _sprite(parent:Node3D,texture:Texture2D,at:Vector3,height:float,first_frame:=false) -> Sprite3D:
 var s:=Sprite3D.new()
 s.texture=texture
 s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 s.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
 s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
 if first_frame and texture.get_width()>texture.get_height()*1.65:
  s.hframes=maxi(1,roundi(float(texture.get_width())/float(texture.get_height())))
 s.pixel_size=height/texture.get_height()
 s.position=at
 parent.add_child(s)
 return s

func animate_banners(at:float,wind:float) -> void:
 banner_material.set_shader_parameter("watch_time",at)
 banner_material.set_shader_parameter("wind",wind)
 for i in range(lantern_sprites.size()):
  lantern_sprites[i].modulate=Color("ffdd9b").lerp(Color(1.34,1.03,0.60),0.35+0.25*sin(at*3.7+i))
  tassels[i].rotation.z=sin(at*4.3+i*0.84)*(0.15+wind*0.22)
  tassels[i].position=lantern_sprites[i].position+Vector3(0,-0.34,0)
 for i in range(sentries.size()):
  var step:=sin(at*(0.98+i*0.09)+i*1.4)
  sentries[i].position=sentry_homes[i]+Vector3(step*0.24,absf(sin(at*3.0+i))*0.045,step*0.42)
  sentries[i].rotation.z=step*0.067
  if sentries[i].hframes>1:sentries[i].frame=posmod(floori(at*4.0)+i,sentries[i].hframes)

func _inner_windows() -> void:
 for i in range(6):
  var point:=Vector3(12.9+(i%2)*0.7,3.96, -8.8+float(i)*3.05)
  _box(fortress,point,Vector3(1.24,1.34,1.82),timber)
  _roof(fortress,point+Vector3(0,0.76,0),0.77,1.02,0.34)
  for dz in [-0.42,0.42]:
   var light:=StandardMaterial3D.new()
   light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   light.albedo_color=Color("ffc166")
   light.emission_enabled=true
   light.emission=Color("ffb34c")
   light.emission_energy_multiplier=0.68
   _box(fortress,point+Vector3(-0.64,-0.10,dz),Vector3(0.064,0.39,0.54),light)
   for rail in [-0.13,0.13]:
    _box(fortress,point+Vector3(-0.69,-0.10,dz+rail),Vector3(0.055,0.41,0.038),timber)
   windows.append(light)


func _bracket_lamp(at:Vector3,height:float) -> void:
 _box(fortress,at+Vector3(0.22,height*0.41,0),Vector3(0.61,0.09,0.11),timber)
 var glow:=_sprite(fortress,LANTERN,at,height)
 glow.modulate=Color("ffdd9b")
 lantern_sprites.append(glow)
 tassels.append(_box(fortress,at+Vector3(0,-0.34,0),Vector3(0.027,0.22,0.027),lacquer))
 var light:=OmniLight3D.new()
 light.position=at+Vector3(-0.16,0.02,0.12)
 light.light_color=Color("ffaa4c")
 light.light_energy=1.72
 light.omni_range=4.1
 light.omni_attenuation=2.15
 fortress.add_child(light)
 lamps.append(light)
