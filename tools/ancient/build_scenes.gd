extends SceneTree
# Formal COSArt-driven scene builder for Prologue (road) + Ancient (ancient, workshop, alley, dock).
# Uses unified 12.1569 px/m pixel density (CosartKit), real normals, HDR emissions, and bespoke NPCs.
const Study=preload("res://scripts/cinematic/lighting_study.gd")
const Street=preload("res://scripts/cinematic/opening_street.gd")
const PropsAtlas=preload("res://scripts/cinematic/street_props_atlas.gd")
const CosartKit=preload("res://scripts/world/cosart_kit.gd")
const CityDressing=preload("res://scripts/world/city_dressing.gd")
const CityLifeScript=preload("res://scripts/world/city_life.gd")
const Landmark=preload("res://scripts/ancient/landmark.gd")
const Level=preload("res://scripts/ancient/level.gd")
const WorkshopPlaster=preload("res://shaders/cinematic/workshop_plaster.gdshader")
const AncientArchitecture=preload("res://scripts/world/ancient_arch_3d.gd")
const PixelArchShader=preload("res://shaders/cinematic/pixel_architecture_pbr.gdshader")

var reference
var kit
var stone_wall_mat:Material
var architecture=AncientArchitecture.new()
var street_assets:Dictionary={}
var street_used:Dictionary={}
var build_failed:=false

func _initialize() -> void:call_deferred("run")

func own(node:Node,owner_node:Node) -> void:
 for child in node.get_children():
  child.owner=owner_node
  if child.scene_file_path=="":own(child,owner_node)

func save_scene(node:Node,path:String) -> void:
 own(node,node)
 var packed=PackedScene.new();var error=packed.pack(node)
 if error==OK:error=ResourceSaver.save(packed,path)
 if error!=OK:
  build_failed=true
  push_error("Cannot save "+path)

func node_at(parent:Node,n:String,at:Vector3=Vector3.ZERO) -> Node3D:
 var node=Node3D.new();node.name=n;node.position=at;parent.add_child(node,true);return node

func copy(parent:Node,source:Node,n:String,at:Vector3) -> Node3D:
 var node=source.duplicate();node.name=n;node.position=at;parent.add_child(node,true);return node

func mark(parent:Node,id:String,x:float,label:String="",action:String="",destination:String="",spawn_id:String="entry",is_spawn:bool=false) -> void:
 var marker=Landmark.new();marker.name=id;marker.id=id;marker.position=Vector3(x/40.0,0,0);marker.label=label;marker.action=action;marker.destination=destination;marker.destination_spawn=spawn_id;marker.spawn=is_spawn;parent.add_child(marker)

func lamp(parent:Node,at:Vector3,energy:float=1.75,with_bracket:bool=false,lamp_name:String="") -> void:
 if with_bracket:
  var bracket=kit.card("LanternBracket",PropsAtlas.lantern_bracket_texture(),null,at+Vector3(-0.14,0.16,-0.08),Vector2(0.52,0.38),Rect2(),Color("988d7c"),0.0)
  bracket.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  bracket.reparent(parent)
 var view=kit.lantern("OilLamp",at,0.36);view.reparent(parent);view.name=lamp_name if not lamp_name.is_empty() else "OilLamp_%03d"%parent.get_child_count()
 var light=OmniLight3D.new();light.name="DoorPractical";light.position=at+Vector3(0,0,0.25);light.light_color=Color("ffca88");light.light_energy=energy;light.omni_range=7.2;light.shadow_enabled=true;light.light_volumetric_fog_energy=1.65;parent.add_child(light,true)

func timber(parent:Node,name:String,at:Vector3,size:Vector3,color:Color) -> MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.name=name
 var mesh:=BoxMesh.new()
 mesh.size=size
 node.mesh=mesh
 var mat:=ShaderMaterial.new()
 mat.shader=PixelArchShader
 mat.set_shader_parameter("base_color",color)
 mat.set_shader_parameter("mat_mode",2.0)
 mat.set_shader_parameter("roughness_base",0.88)
 node.material_override=mat
 node.position=at
 parent.add_child(node,true)
 return node

func prepare_street_pack() -> bool:
 var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://art/cosart/pack_street_manifest.json"))
 if not manifest is Dictionary or not manifest.get("assets") is Array:
  push_error("Street pack manifest is unreadable.")
  return false
 var counts={"common":0,"ancient":0}
 for entry in manifest.assets:
  if not counts.has(entry.era):continue
  var path:String="res://"+entry.path
  var stem:=path.get_file().get_basename()
  var texture:=CosartKit.load_tex(path)
  if street_assets.has(stem) or texture==null or entry.anchor_bottom_px!=4 or texture.get_size()!=Vector2(entry.width,entry.height):
   push_error("Invalid street pack entry: "+path)
   return false
  street_assets[stem]=entry
  counts[entry.era]+=1
 if counts!={"common":26,"ancient":81}:
  push_error("Unexpected ancient street pack counts: "+str(counts))
  return false
 return true

# at is the optical bottom of the art. Nearest selection and surface lighting
# come from CosartKit, with alpha-blended paints for distant sky and halos.
func pack_card(parent:Node3D,stem:String,at:Vector3,width:float,label:String="",tint:=Color("c5c8c0"),
  mirrored:=false) -> MeshInstance3D:
 if not street_assets.has(stem):
  build_failed=true
  push_error("Unknown street pack texture: "+stem)
  return null
 var entry:Dictionary=street_assets[stem]
 var path:String=entry.path
 var asset_dir:=path.get_base_dir().trim_prefix("art/cosart/")
 var name_in_scene:=stem if label.is_empty() else label
 var meters_per_pixel:float=width/maxf(1,entry.width-8)
 var sprite_bottom:=at-Vector3.UP*float(entry.anchor_bottom_px)*meters_per_pixel
 var scale_factor:=meters_per_pixel*CosartKit.PPM
 var category:=asset_dir.get_file()
 var is_atmosphere:=category in ["sky_far","lighting"]
 var card:=CosartKit.card(parent,name_in_scene,asset_dir,stem,sprite_bottom,tint,scale_factor,
  0.0,false,false,Vector4(0,0,1,1),mirrored)
 if card==null:
  build_failed=true
  return null
 if is_atmosphere:
  var blend:=StandardMaterial3D.new()
  blend.albedo_texture=CosartKit.load_tex("res://"+path)
  blend.albedo_color=tint
  blend.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  blend.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  blend.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  blend.cull_mode=BaseMaterial3D.CULL_DISABLED
  if category=="lighting":blend.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
  card.material_override=blend
 else:
  var material:=card.material_override as ShaderMaterial
  material.set_shader_parameter("pom_depth",0.0)
  material.set_shader_parameter("auto_bump",0.24)
  material.set_shader_parameter("warm_emissive_strength",0.82 if entry.has_emissive_parts else 0.0)
  if category=="foliage":material.set_shader_parameter("sway_amount",0.09)
 card.set_meta("street_asset",stem)
 street_used[stem]=true
 return card

func pack_details(parent:Node3D,items:Array) -> void:
 for row:Array in items:
  pack_card(parent,row[0],Vector3(row[1],row[2],row[3]),row[4])

func pack_hall(parent:Node3D,label:String,stem:String,at:Vector3,width:float,depth:float,eave:float,
  bays:Array,upper_gallery:=false,masonry:=false) -> Node3D:
 var building=node_at(parent,label,at)
 pack_card(building,stem,Vector3.ZERO,width,"PaintedFrontage")
 architecture.fronted_hall(building,width,depth,eave,bays,masonry,upper_gallery)
 return building

func legacy_hall(parent:Node3D,label:String,folder:String,stem:String,at:Vector3,tint:Color,
  art_scale:float,depth:float,eave:float,bays:Array,masonry:=false) -> void:
 var building=node_at(parent,label,at)
 var art:=CosartKit.card(building,"PaintedFrontage",folder,stem,Vector3.ZERO,tint,art_scale,1.2,false)
 architecture.fronted_hall(building,(art.mesh as QuadMesh).size.x-0.12,depth,eave,bays,masonry)

func pack_hills(parent:Node3D,stem:String,x:float,width:float,height:float,z:float,tint:Color) -> void:
 pack_card(parent,stem,Vector3(x,height,z),width,"",tint)

func pack_glow(parent:Node3D,stem:String,center:Vector3,width:float,tint:Color) -> void:
 # The source halos are square with four transparent pixels at either edge.
 pack_card(parent,stem,center-Vector3.UP*width*0.5,width,"",tint)

func physics(parent:Node,width:float) -> void:
 var body=StaticBody2D.new();body.name="GroundCollision";parent.add_child(body)
 var shape=CollisionShape2D.new();shape.name="GroundShape";var rect=RectangleShape2D.new();rect.size=Vector2(width,100);shape.shape=rect;shape.position=Vector2(width/2.0,414);body.add_child(shape)
 for x in [0.0,width]:
  var edge=CollisionShape2D.new();edge.name="Boundary";var block=RectangleShape2D.new();block.size=Vector2(20,1000);edge.shape=block;edge.position=Vector2(x,0);body.add_child(edge)

func level(id:String,width:float) -> Node3D:
 var node=Level.new();node.name=id.capitalize();node.map_id=id;node.width=width;node.interior=id=="workshop";root.add_child(node)
 node_at(node,"Landmarks");node_at(node,"Actors");node_at(node,"Scenery");physics(node,width);return node

func backgrounds(parent:Node,width:float) -> void:
 for x in range(-40,int(width/40.0)+75,52):
  copy(parent,kit.get_node("MountainRidge"),"MountainRidge",Vector3(x,7.2,-52))
  copy(parent,kit.get_node("OppositeWoods"),"OppositeWoods",Vector3(x,2.8,-30))
  copy(parent,kit.get_node("OppositeSettlement"),"OppositeSettlement",Vector3(x,0.35,-17))

func place_npc(parent:Node3D,id:String,asset_id:String,pose:String,x_design:float,label_name:String,first_step:int=0,last_step:int=17,y_m:float=0.0,flip_h:bool=false,height_m:float=2.12) -> MeshInstance3D:
 var anchor_map={"ChenShun":"arrival","Axiu":"market","Zhou":"rope","Shen":"guard","Neighbours":"neighbours","Ferryman":"ferry","ChenBo":"home","Anan":"bamboo","GateShen":"gate","NightAxiu":"escape","WaterlineShen":"waterline"}
 var anchor=parent.get_parent().get_node_or_null("Landmarks/"+str(anchor_map.get(id,"")))
 var host:Node3D=anchor if anchor else parent
 var pos:=Vector3(0.0 if anchor else x_design/40.0,y_m,0.08)
 var person=CosartKit.npc(host,id,asset_id,pose,pos,label_name,height_m,flip_h)
 if person:
  person.set_meta("first_step",first_step)
  person.set_meta("last_step",last_step)
 return person

func bake_environment() -> void:
 var env=reference.world
 for child in env.get_children():
  if child in [reference.camera,reference.painted_stage,reference.sprite,reference.contact_shadow] or (child is Light3D and child not in [reference.sun,reference.moon_opening,reference.lantern_light,reference.bounce_light]):
   env.remove_child(child);child.queue_free()
 var atmosphere=WorldEnvironment.new();atmosphere.name="Atmosphere";atmosphere.environment=reference.environment.duplicate()
 atmosphere.environment.ambient_light_energy=0.27
 atmosphere.environment.tonemap_exposure=0.98
 env.add_child(atmosphere)
 for sky_name in ["NightSky","HighCloud","MiddleCloud","LowCloud"]:
  var sky_node=env.get_node_or_null(sky_name)
  if sky_node and sky_node.material_override is ShaderMaterial:
   var mat=(sky_node.material_override as ShaderMaterial).duplicate()
   for param in ["tint","cloud_tint","sky_tint","color","top_color","bottom_color","horizon_color"]:
    var val=mat.get_shader_parameter(param)
    if val is Color:
     mat.set_shader_parameter(param,Color(val.r*0.72,val.g*0.76,val.b*0.82,val.a))
   sky_node.material_override=mat
 var camera=reference.camera.duplicate();camera.name="CinematicCamera";camera.current=true
 if camera.attributes is CameraAttributesPractical:
  camera.attributes=camera.attributes.duplicate()
  camera.attributes.dof_blur_far_distance=38.0
  camera.attributes.dof_blur_far_transition=22.0
  camera.attributes.dof_blur_amount=0.08
 env.add_child(camera)
 var ground=env.get_node("Ground/WalkablePlane");ground.mesh.size.x=260;ground.position.x=80
 for child in env.get_node("Ground").get_children():
  if child!=ground:env.get_node("Ground").remove_child(child);child.queue_free()
 var base=reference.geometry.stone_surface(Color("6f766f"),0.88)
 stone_wall_mat=reference.geometry.stone_surface(Color("5d645e"),0.9)
 for i in range(85):
  var mesh=QuadMesh.new();mesh.size=Vector2(3.2,0.44)
  var face=MeshInstance3D.new();face.name="QuayStone_%03d"%i;face.mesh=mesh;face.material_override=base;face.position=Vector3(-40+i*3.2,-0.214,4.12);env.get_node("Ground").add_child(face)
 reference.water_view.mesh.size.x=260;reference.water_view.position.x=80
 env.get_node("DistantRiver").mesh.size.x=260;env.get_node("DistantRiver").position.x=80
 for child in env.get_children():
  if child is FogVolume:child.position.x=80;child.size.x=260
 for material in [reference.water,reference.geometry.paving_material]:material.set_shader_parameter("mirror_frame",null)
 for child in env.get_node("Ground").get_children():child.set_script(null)
 env.get_node("Ground").set_script(null)
 env.name="EnvironmentRig";save_scene(env,"res://scenes/ancient/prefabs/environment.tscn")

func build_riverbank() -> void:
 # Compact, asset-driven 5-screen ancient riverbank (4800 design units = 120m): zero endless copy-paste!
 var map=level("ancient",4800.0);var scenery=map.get_node("Scenery");backgrounds(scenery,4800.0)

 # Continuous rear dark-roof skyline for depth behind alley gaps
 for rx in [8.0,47.0,65.0,85.0]:
  CosartKit.card(scenery,"RearRoof_%d"%int(rx),"env_01_ancient_shops","frontage",Vector3(rx,0.0,-7.7),Color("566363"),0.88,1.0,false)

 # Screen 1 (0..24m): West Quay (西埠头) — Formal Rice Warehouse + Boat Shop
 var rice=node_at(scenery,"WestRiceWarehouse",Vector3(8.8,0.0,-1.60))
 CosartKit.card(rice,"PaintedFrontage","art_gap_batch1","ancient_rice_warehouse",Vector3.ZERO,Color("d2cab8"),0.72,1.2,false)
 architecture.rice_warehouse(rice)
 architecture.shop(scenery,"WestBoatShop",Vector3(16.6,0.0,-1.85),Color("c8c0b0"),
  Vector4(90.0/186.0,0.0,96.0/186.0,1.0),false,[0.0,0.415,1.0],3.45,Vector3(-1.0,2.760,0.57))
 pack_card(scenery,"com_foliage_weeping_willow_v02",Vector3(2.1,0.0,-2.75),6.4,"WestQuayWillow",Color("acbbb0"))
 kit.prop("WestJars","jars",Vector3(7.5,0.0,-1.05),0.72,Color("cac6b0")).reparent(scenery)
 CityDressing.batch2_prop(scenery,"AncientWheelbarrow","ancient_loaded_wheelbarrow",Vector3(12.6,0.0,-0.88),0.38,false,0.0)
 kit.prop("WestSacks","sacks",Vector3(14.8,0.0,-1.02),0.68,Color("cac6b0")).reparent(scenery)
 CityDressing.batch2_prop(scenery,"AncientFishRack","ancient_fish_drying_rack",Vector3(20.2,0.0,-0.95),0.40,false,0.0)
 CosartKit.card(scenery,"QuayStep","env_00_prologue_ferry","landing_steps",Vector3(18.5,-0.42,3.05),Color("929789"),0.68,1.0,false)
 for at in [Vector3(14.85,0.0,3.15),Vector3(22.6,0.0,3.15)]:
  CityDressing.batch2_prop(scenery,"LionMooring_%d"%int(at.x),"ancient_lion_mooring",at,0.34,false,0.0)

 # Screen 2 (24..48m): Morning Market & 2F Teahouse (早市麦饼摊与临水茶楼) + Stone Arch Bridge
 architecture.shop(scenery,"MarketBayWest",Vector3(28.4,0.0,-1.75),Color("cbbda6"),
  Vector4(13.0/186.0,6.0/69.0,160.0/186.0,63.0/69.0),true,[0.0,0.269,0.769,1.0],3.55)
 pack_hall(scenery,"MarketTeahouse2F","anc_street_teahouse_2f_v01",
  Vector3(41.0,0.0,-2.65),10.35,3.65,4.29,[0.0,0.32,0.66,1.0],true)
 var market_bridge=node_at(scenery,"MarketStoneBridge",Vector3(49.7,0.0,-5.4))
 pack_card(market_bridge,"anc_street_stone_arch_bridge_side_v01",Vector3.ZERO,8.7,"PaintedElevation")
 architecture.stone_bridge(market_bridge,8.55,2.45,1.54,1.78,1.77)
 var stall=node_at(scenery,"PancakeStall",Vector3(31.2,0.0,-0.65))
 CosartKit.card(stall,"StallCounter","prop_01_pancake_stall","stall_counter",Vector3(0,0,0),Color("d4cbb8"),0.38)
 CosartKit.card(stall,"IronGriddle","prop_01_pancake_stall","iron_griddle",Vector3(0.05,0.68,0.08),Color("d4cbb8"),0.34,1.0,false)
 var steam_node=CosartKit.card(stall,"Steam","prop_01_pancake_stall","steam_02",Vector3(0.05,0.92,0.12),Color(0.95,0.92,0.86,0.72),0.36,1.0,false)
 if steam_node:
  var sbase:="res:"+"//art/cosart/prop_01_pancake_stall/"
  steam_node.set_meta("steam_frames",[sbase+"steam_00.png",sbase+"steam_01.png",sbase+"steam_02.png",sbase+"steam_03.png",sbase+"steam_04.png",sbase+"steam_05.png"])
 lamp(scenery,Vector3(31.8,2.03,-0.15),1.36,false,"OilLamp_034")
 var canopy:=timber(stall,"Canopy",Vector3(0.24,2.75,0.27),Vector3(4.2,0.11,1.88),Color("674a36"))
 canopy.rotation_degrees.x=-11.0
 for sx in [-0.55,0.95]:
  timber(stall,"PancakeSignHanger",Vector3(sx,2.72,1.12),Vector3(0.09,0.26,0.12),Color("59483a"))
 for sx in [-1.75,2.1]:
  timber(stall,"CanopyUpright",Vector3(sx,1.35,-0.06),Vector3(0.11,2.70,0.14),Color("59483a"))
 kit.prop("MarketCrates","crates",Vector3(35.8,0.0,-0.98),0.72,Color("cac6b0")).reparent(scenery)
 CityDressing.batch2_prop(scenery,"AncientCasserole","ancient_charcoal_casserole",Vector3(33.4,0.0,-0.72),0.20,false,1.8)
 CityDressing.batch2_prop(scenery,"AncientTeaPennant","ancient_tea_pennant",Vector3(37.4,0.0,-0.92),0.42,false,0.0)
 CosartKit.npc(scenery,"MarketNeighbour1","chr_npc_citizens","ancient_market_neighbour_idle_dye_02",Vector3(26.2,0.0,-0.35),"",2.05,false)
 CosartKit.npc(scenery,"MarketNeighbour2","chr_npc_citizens","ancient_market_neighbour_idle_dye_03",Vector3(34.6,0.0,-0.25),"",2.05,true)

 # Screen 3 (48..72m): Chen Family Courtyard Exterior & Back Alley Entrance (陈家院门与后巷口)
 var chen_ext=node_at(scenery,"ChenWorkshopExt",Vector3(58.0,0.0,-1.75))
 architecture.workshop(chen_ext,false)
 architecture.workshop(chen_ext,true)
 lamp(scenery,Vector3(56.6,2.30,-1.34),1.9,true,"OilLamp_043")
 # Recessed alley side walls & hanging rope at x=53.5m
 CosartKit.card(scenery,"AlleyRope","env_01_ancient_shops","alley_rope",Vector3(52.5,2.75,-1.55),Color("bfb5a2"),1.0,1.0,false)
 CityDressing.batch2_prop(scenery,"AncientFirewoodJar","ancient_firewood_water_jar",Vector3(61.4,0.0,-0.92),0.38,false,0.0)
 # The atlas starts after the workshop's corner instead of overlapping its courtyard.
 architecture.shop(scenery,"MidEastShops",Vector3(68.5,0.0,-1.85),Color("cfc8b6"),
  Vector4(18.0/186.0,0.0,160.0/186.0,1.0),false,[0.0,0.20,0.70,1.0],3.60)
 lamp(scenery,Vector3(70.95,2.42,-1.51),1.22,true,"OilLamp_049")
 timber(scenery,"MidEastLampMount",Vector3(70.82,2.58,-1.72),Vector3(0.16,0.11,0.36),Color("514036"))
 pack_card(scenery,"com_foliage_weeping_willow_v01",Vector3(64.7,1.65,-1.18),5.7,"MidWillow",Color("a6b8ad"),true)
 pack_card(scenery,"com_foliage_banyan_camphor_v02",Vector3(65.0,0.0,-1.26),3.9,"CourtyardCamphor",Color("778779"))
 CosartKit.add_point_light(scenery,"MidWillowFill",Vector3(64.0,3.2,0.85),Color("a8c4d8"),1.35,7.5,false)

 # Screen 4 (72..96m): Watchtower & Pixel Masonry Ramp/Terrace (值房与望台)
 legacy_hall(scenery,"WatchRoom","env_01_ancient_watchtower","watch_room",
  Vector3(79.5,0.0,-1.80),Color("d2cab8"),1.0,3.45,3.82,[0.0,0.5,1.0],true)
 lamp(scenery,Vector3(78.2,2.25,-1.40),1.75,true,"OilLamp_055")
 # Real pixel-art masonry ramp approach & raised terrace (z=+0.95 foreground parapet depth!)
 CosartKit.card(scenery,"RampApproachWest","env_01_ancient_watchtower","ramp_approach",Vector3(84.2,0.0,0.95),Color("c2c4bc"),1.0,1.0,false)
 CosartKit.card(scenery,"RaisedTerrace","env_01_ancient_watchtower","raised_terrace",Vector3(92.0,0.0,0.95),Color("c2c4bc"),1.0,1.0,false)
 CosartKit.card(scenery,"RampApproachEast","env_01_ancient_watchtower","ramp_approach",Vector3(98.2,0.0,0.95),Color("c2c4bc"),1.0,1.0,false,false,Vector4(0.0,0.0,1.0,1.0),true)
 # Smooth 2D collision polygon matching the pixel ramp & terrace
 var hb=node_at(map,"HighBank")
 var hb_body=StaticBody2D.new();hb_body.name="RampCollision";hb.add_child(hb_body)
 var hb_poly=CollisionPolygon2D.new()
 hb_poly.polygon=PackedVector2Array([Vector2(3140,364),Vector2(3420,310),Vector2(3820,310),Vector2(4040,364),Vector2(4040,414),Vector2(3140,414)])
 hb_body.add_child(hb_poly)

 # Screen 5 (96..120m): Formal Arched Stone Watergate & Waterline (古水门高岸)
 var watergate:=architecture.watergate(scenery,Vector3(108.0,0.0,-1.45))
 var tower:=watergate.get_node("DoubleEavedTower") as Node3D
 for side:float in [-1.0,1.0]:
  var end:="West" if side<0 else "East"
  pack_card(tower,"anc_decal_hanging_lantern_v04",Vector3(side*4.04,5.34,-0.21),0.25,
   "TowerLantern"+end,Color("ddae85"))
  CosartKit.add_point_light(tower,"TowerLanternGlow"+end,Vector3(side*3.96,5.60,0.05),Color("f9b779"),0.78,3.3,false)
 CosartKit.add_point_light(tower,"DistantMoonOnRidge",Vector3(-2.4,8.53,0.47),Color("a2bddc"),1.52,8.1,false)
 lamp(scenery,Vector3(105.54,2.46,-0.867),1.52,false,"OilLamp_064")
 lamp(scenery,Vector3(110.46,2.46,-0.867),1.37,false,"OilLamp_067")
 pack_card(scenery,"anc_prop_fire_water_vat_v01",Vector3(102.72,0.0,-1.68),0.87,"GateFireWaterVat")
 pack_card(scenery,"anc_prop_stone_lantern_pillar_v01",Vector3(113.58,0.0,-1.42),0.35,"GateFootLamp")
 for fx in [101.5,114.5]:
  CosartKit.card(scenery,"OuterFence_%d"%int(fx),"env_01_ancient_watergate","outer_fence",Vector3(fx,0.0,0.85),Color("c4bcb0"),1.0,1.0,false)
 var waterline=node_at(scenery,"WaterlineMark",Vector3(110.2,0.58,-1.36))
 CosartKit.card(waterline,"Engraving","prop_01_water_mark","freshly_cut",Vector3(0.46,-0.145,0.29),Color("d8d2c4"),0.49,1.0,false)
 CosartKit.npc(scenery,"CanalGuard","chr_npc_citizens","ancient_canal_guard_idle",Vector3(104.2,0.0,-0.35),"",2.08,true)
 pack_card(scenery,"com_foliage_weeping_willow_v02",Vector3(117.0,0.0,-1.47),6.4,"EastEndWillow",Color("a0b3a9"),true)

 # Living Ancient City: Hand-crafted pixelated Jiangnan courtyards, Far Mountains, Halos, Mist & Volumetric Shafts
 dress_ancient_riverbank(scenery)
 # Chiaroscuro light rhythm: dramatic hero SpotLight3D god rays + soft fill pools
 for gl in [[9.4,2.85,0.55,1.85,7.0,false],[17.8,2.95,0.55,1.15,7.4,false],[23.5,2.95,0.45,1.05,7.0,false],[31.4,3.10,0.45,1.85,6.8,false],[40.5,3.05,0.45,1.95,7.2,false],[57.5,3.05,0.45,1.85,7.0,false],[68.5,3.05,0.45,1.15,8.0,false],[79.5,2.95,0.55,1.65,7.6,false],[86.0,3.20,1.20,1.15,8.4,false],[93.0,3.60,1.20,1.45,9.0,false],[100.0,3.20,1.20,1.15,8.4,false],[108.0,3.40,0.65,1.95,8.8,false]]:
  CosartKit.add_point_light(scenery,"AncientLanternPool_%d"%int(gl[0]),Vector3(gl[0],gl[1],gl[2]),Color("ffbf72"),gl[3],gl[4],gl[5])
 CosartKit.add_hero_spot(scenery,"HeroSpotRice",Vector3(9.4,4.7,0.45),Color("ffba68"),4.2,9.0,40.0,4.8,true)
 CosartKit.add_hero_spot(scenery,"HeroSpotStall",Vector3(31.4,4.3,0.45),Color("ffbe70"),4.4,8.6,42.0,4.6,true)
 CosartKit.add_hero_spot(scenery,"HeroSpotTea",Vector3(40.5,4.7,0.25),Color("ffb866"),4.6,9.2,40.0,5.0,true)
 CosartKit.add_hero_spot(scenery,"HeroSpotBridgeMoon",Vector3(49.5,6.4,-2.0),Color("a4ccf0"),4.8,13.5,38.0,5.6,true,-72.0,-16.0)
 CosartKit.add_hero_spot(scenery,"HeroSpotChen",Vector3(57.5,4.5,0.35),Color("ffba6c"),4.2,8.8,40.0,4.6,true)
 CosartKit.add_hero_spot(scenery,"HeroSpotWatergate",Vector3(108.0,5.3,0.45),Color("ffbe70"),4.8,10.0,44.0,5.2,true)
 CosartKit.add_point_light(scenery,"BridgeMoonFill",Vector3(49.5,3.4,-3.6),Color("94b8d0"),1.65,11.0,false)
 for lc in [[11.6,3.15,-0.55,2.8,3.2],[31.4,2.85,-0.25,3.2,2.9],[40.4,2.75,-0.35,3.0,2.8],[58.0,3.05,-0.55,3.0,3.1],[105.6,2.8,-0.55,2.6,2.8],[110.4,2.8,-0.55,2.6,2.8]]:
  CityDressing.volumetric_light_cone(scenery,"AncCone_%d"%int(lc[0]),Vector3(lc[0],lc[1],lc[2]),lc[3],lc[4],Color(1.0,0.76,0.42,0.12))
 kit.prop("TeaCourtBench","bench",Vector3(40.9,0,-0.85),0.57,Color("b9a793")).reparent(scenery)
 kit.prop("TeaCourtCrocks","crocks",Vector3(42.1,0,-0.78),0.54,Color("b4a08d")).reparent(scenery)
 kit.prop("RiceLandingBaskets","sacks",Vector3(9.1,0,1.3),0.68,Color("aaa58e")).reparent(scenery)
 kit.prop("RiceLandingCrocks","jars",Vector3(11.3,0,1.1),0.60,Color("9c8f76")).reparent(scenery)
 CityDressing.ancient_plaque(scenery,"PlaqueMiHang",Vector3(9.2,3.27,-1.32),"永昌米行",2.3,0.65)
 CityDressing.ancient_plaque(scenery,"PlaqueChuanHang",Vector3(15.6,2.760,-1.28),"老周船行",2.2,0.62)
 CityDressing.ancient_plaque(scenery,"PlaqueMaibing",Vector3(31.4,2.52,0.56),"阿秀麦饼",2.0,0.55)
 CityDressing.ancient_plaque(scenery,"PlaqueChasi",Vector3(40.4,2.62,-2.26),"临水茶肆",2.3,0.60)
 CityDressing.ancient_plaque(scenery,"HangingRice",Vector3(6.3,2.80,-1.45),"米",0.48,0.56)
 CityDressing.ancient_plaque(scenery,"HangingTea",Vector3(43.0,2.14,-2.42),"茶汤",0.49,1.05,true)
 CityDressing.ancient_plaque(scenery,"PlaqueChenji",Vector3(58.0,2.99,-1.056),"陈记竹艺",1.95,0.48)
 CityDressing.ancient_plaque(scenery,"PlaqueZhifang",Vector3(79.5,3.02,-1.45),"水门值房",1.90,0.46)
 CityDressing.ancient_plaque(scenery,"PlaqueShuimen",Vector3(108.0,4.23,-0.82),"永昌水门",2.55,0.63)
 CityDressing.catenary_lanterns(scenery,"LanternStringWest",Vector3(15.0,4.2,-1.2),Vector3(24.5,4.1,-1.2),5,0.68,Color("ff893b"))
 CityDressing.catenary_lanterns(scenery,"LanternStringMarket",Vector3(33.5,4.1,-1.2),Vector3(42.5,3.9,-2.2),5,0.62,Color("ff9445"))
 CityDressing.catenary_lanterns(scenery,"LanternStringAlley",Vector3(50.5,4.0,-1.4),Vector3(60.5,4.0,-1.4),5,0.65,Color("ff7e38"))
 for fx in [25.0,51.0,76.0,101.0]:
  CityDressing.foreground_post(scenery,"AncientFgPost_%d"%int(fx),fx,5.55,"ancient")
 var city_life:=Node3D.new();city_life.name="CityLife";city_life.set_script(CityLifeScript);map.add_child(city_life)
 CityDressing.add_ambient_walker(city_life,"PorterWalk1","ancient_river_porter_idle_dye_02","ancient_river_porter_move_dye_02",4.0,19.0,0.0,-0.45,0.82,0.3,2.04)
 CityDressing.add_ambient_walker(city_life,"MarketWalk1","ancient_market_neighbour_idle","ancient_market_neighbour_move",23.0,38.0,0.0,-0.48,0.75,1.1,2.02)
 CityDressing.add_ambient_walker(city_life,"MarketWalk2","ancient_market_neighbour_idle_dye_02","ancient_market_neighbour_move_dye_02",41.0,55.0,0.0,-0.52,0.68,2.2,2.02)
 CityDressing.add_ambient_walker(city_life,"TeaGuest","ancient_market_neighbour_idle_dye_03","ancient_market_neighbour_move_dye_03",38.9,42.0,0.02,-0.91,0.57,0.72,2.02)
 CityDressing.add_ambient_walker(city_life,"PorterWalk2","ancient_river_porter_idle_dye_03","ancient_river_porter_move_dye_03",63.0,77.0,0.0,-0.48,0.86,0.9,2.04)
 CityDressing.add_ambient_walker(city_life,"GuardWalk1","ancient_canal_guard_idle_dye_02","ancient_canal_guard_move_dye_02",99.0,113.0,0.0,-0.48,0.72,1.8,2.06)
 CityDressing.add_sky_bird(city_life,"RiverBird1",0.0,120.0,5.8,-3.5,3.4,0.4)
 CityDressing.add_sky_bird(city_life,"RiverBird2",0.0,120.0,6.6,-5.2,2.8,2.7)
 if steam_node:
  steam_node.reparent(city_life)
 for mx in [16.0,48.0,80.0,110.0]:
  CityDressing.water_mist_strip(city_life,"AncMist_%d"%int(mx),"water_mist_0" if int(mx)%32==16 else "water_mist_1",Vector3(mx,0.45,3.5),32.0,0.46)

 # Landmarks & spawns cleanly mapped to 0..4800
 var anchors=map.get_node("Landmarks")
 for data in [["entry",160],["home_return",2320],["alley_entry",2160],["dock_entry",2760],["alley_return",3080],["dock_return",3280],["gate_return",4040]]:
  mark(anchors,data[0],data[1],"","","","entry",true)
 for data in [
  ["arrival",400,"陈顺","arrival"],
  ["rope",680,"老周头 · 船绳","daily.rope"],
  ["market",1240,"阿秀 · 饭篮","market"],
  ["escape",2040,"阿秀 · 撤离分流","escape.choice"],
  ["alley",2160,"后巷入口","door"],
  ["home",2320,"陈家院门","door"],
  ["dock",2760,"低埠头石阶","door"],
  ["guard",3160,"沈安 · 值房","daily.guard"],
  ["white",3600,"望台 · 交白灯","white"],
  ["gate",4080,"沈安 · 水门高岸","gate.arrival"],
  ["rescue",4220,"高埠长索","rescue"],
  ["report",4360,"沈安 · 报平安","report"],
  ["waterline",4480,"沈安 · 石壁水线","waterline"]
 ]:
  mark(anchors,data[0],data[1],data[2],data[3])
 anchors.get_node("home").destination="workshop"
 anchors.get_node("alley").destination="alley"
 anchors.get_node("dock").destination="dock"
 anchors.get_node("white").position.y=1.35

 # Formal unique Ancient NPCs (zero clones!)
 var actors=map.get_node("Actors")
 place_npc(actors,"ChenShun","chr_a02_chenshun","carry_rice",400,"陈顺",0,6)
 place_npc(actors,"Zhou","chr_a05_laozhou","pat_gunwale",680,"老周头",0,17)
 var axiu:=place_npc(actors,"Axiu","chr_a06_axiu","flip_flatbread",1240,"阿秀",0,6)
 CityDressing.street_job(axiu,"chr_a06_axiu",["flip_flatbread","offer_basket","flip_flatbread"])
 place_npc(actors,"NightAxiu","chr_a06_axiu","support_elder",2040,"阿秀",7,8)
 place_npc(actors,"Shen","chr_a04_shenan","patrol_with_tally",3160,"沈安",0,8)
 place_npc(actors,"GateShen","chr_a04_shenan","signal_gate_lowering",4080,"沈安",9,12)
 place_npc(actors,"WaterlineShen","chr_a04_shenan","chisel_waterline",4480,"沈安",15,17)

 # Mechanics: real timber_leaf gate, real mooring boat, rescue boats, white signal
 var gate=node_at(map,"Mechanics")
 var leaf=node_at(gate,"GateLeaf",Vector3(108.0,3.8,-1.28))
 leaf.visible=false
 architecture.gate_leaf(leaf)

 var zhou=node_at(gate,"ZhouBoat",Vector3(17.5,-0.36,4.85))
 CosartKit.card(zhou,"BoatSprite","art_gap_batch3","ancient_hero_ferry_boat",Vector3.ZERO,Color("ece6d6"),0.38,2.0,false)
 CosartKit.add_point_light(zhou,"ZhouBoatFill",Vector3(0.0,1.15,1.05),Color("ffd8a4"),1.55,5.8,false)
 var mooring=node_at(gate,"MooringRope");mooring.set_script(load("res://scripts/ancient/mooring_rope.gd"));mooring.set("boat_path",NodePath("../ZhouBoat"))
 node_at(mooring,"Anchor",Vector3(17.0,0.58,3.65))
 var rope_line=MeshInstance3D.new();rope_line.name="Line";var rope_mat=StandardMaterial3D.new();rope_mat.albedo_color=Color("8c7958");rope_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;rope_line.material_override=rope_mat;mooring.add_child(rope_line)

 var white=node_at(gate,"WhiteSignal",Vector3(90.0,2.85,0.22));white.visible=false
 CosartKit.add_point_light(white,"SignalLight",Vector3.ZERO,Color("dcece8"),1.2,5.5,false)
 var signal_mesh=MeshInstance3D.new();var signal_shape=BoxMesh.new();signal_shape.size=Vector3(0.22,0.32,0.20);signal_mesh.mesh=signal_shape
 var paper=StandardMaterial3D.new();paper.albedo_color=Color("e0d8c0");paper.emission_enabled=true;paper.emission=Color("c5dcd6");paper.emission_energy_multiplier=0.9;signal_mesh.material_override=paper;white.add_child(signal_mesh)

 var crossing=MeshInstance3D.new();crossing.name="BoatCrossingLine";var line_mesh=PlaneMesh.new();line_mesh.size=Vector2(0.06,3.2);crossing.mesh=line_mesh
 var water_mark=StandardMaterial3D.new();water_mark.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;water_mark.albedo_color=Color(0.86,0.82,0.72,0.34);water_mark.emission_enabled=true;water_mark.emission=Color(0.75,0.78,0.74);water_mark.emission_energy_multiplier=0.35
 crossing.material_override=water_mark;crossing.position=Vector3(108.0,-0.365,5.2);gate.add_child(crossing)

 for i in range(2):
  var boat=node_at(gate,"RescueBoat"+str(i),Vector3(93.5+i*3.2,-0.36,4.95))
  CosartKit.card(boat,"BoatSprite","art_gap_batch3","ancient_rescue_lantern_boat",Vector3.ZERO,Color("ece6d6"),0.38,2.2,false)
  lamp(boat,Vector3(-0.7,0.42,0.15),0.8,false)
  CosartKit.add_point_light(boat,"RescueBoatFill",Vector3(0.0,1.05,1.0),Color("ffd8a4"),1.35,5.2,false)

 save_scene(map,"res://scenes/ancient/levels/ancient.tscn");map.queue_free()

func dress_ancient_riverbank(scenery:Node3D) -> void:
 # Second row behind the service lane, followed by the two shops at the high bank.
 pack_card(scenery,"anc_street_teahouse_2f_v02",Vector3(44.0,1.95,-11.5),13.0,"TeaCourtRear",Color("84908e"))
 pack_card(scenery,"anc_street_grocery_shop_v01",Vector3(22.7,0.75,-8.5),11.0,"GroceryRear",Color("82918d"))
 pack_hall(scenery,"WestGrocery","anc_street_grocery_shop_v02",Vector3(0.5,0.0,-4.4),3.7,2.9,3.41,[0.0,1.0])
 pack_hall(scenery,"ClothDyer","anc_street_cloth_dyer_house_v01",Vector3(87.1,0.0,-2.9),6.9,3.1,2.58,[0.0,0.47,1.0])
 pack_hall(scenery,"Apothecary","anc_street_apothecaries_shop_v01",Vector3(95.6,0.0,-3.4),9.3,3.4,3.20,[0.0,0.31,0.66,1.0],true)
 for data:Array in [
  ["anc_street_residential_house_v01",17.0,1.1,-10.0,5.4],
  ["anc_street_residential_house_v02",63.2,0.75,-10.1,5.2],
  ["anc_street_residential_house_v03",117.9,0.12,-8.1,7.5],
  ["anc_street_gatehouse_battlement_ext_v01",99.8,0.05,-5.47,7.6],
  ["anc_street_gatehouse_battlement_ext_v01",115.9,0.05,-5.46,7.25]
 ]:
  pack_card(scenery,data[0],Vector3(data[1],data[2],data[3]),data[4],"",Color("8b9d9e"))

 # Haze layers stay far behind the quay silhouette; close plantings are in the gaps.
 pack_hills(scenery,"com_sky_distant_hills_v01",12.0,49.0,0.85,-34.0,Color("6f859d"))
 pack_hills(scenery,"com_sky_distant_hills_v02",57.5,44.0,0.25,-39.0,Color("748aa5"))
 pack_hills(scenery,"com_sky_distant_hills_v03",106.0,52.0,0.6,-40.0,Color("6c839c"))
 pack_hills(scenery,"com_sky_cloud_wisps_v03",14.0,31.0,8.5,-45.0,Color(0.46,0.56,0.70,0.44))
 pack_hills(scenery,"com_sky_cloud_wisps_v02",75.0,35.0,9.7,-45.0,Color(0.42,0.51,0.65,0.35))
 pack_hills(scenery,"com_sky_cloud_wisps_v01",110.0,36.0,10.35,-45.0,Color(0.46,0.56,0.70,0.36))
 pack_glow(scenery,"com_light_glow_halo_v01",Vector3(40.6,2.9,-2.35),1.42,Color(0.69,0.40,0.18,0.37))
 pack_glow(scenery,"com_light_glow_halo_v02",Vector3(48.0,2.9,-5.09),2.0,Color(0.30,0.45,0.58,0.28))
 pack_glow(scenery,"com_light_glow_halo_v03",Vector3(93.2,2.65,-2.95),1.6,Color(0.62,0.24,0.12,0.32))

 # Rice goods at the quayside, market stalls set back from the route, then a dyer's court.
 pack_details(scenery,[
  ["anc_prop_wood_handcart_v01",3.25,0.0,-1.40,2.25],
  ["anc_decal_wooden_plaque_v03",5.03,2.19,-1.44,0.77],
  ["anc_clutter_ceramic_jars_v03",6.45,0.0,-1.14,0.98],
  ["anc_prop_shop_banner_pole_v01",11.4,0.0,-1.12,0.91],
  ["anc_prop_stone_lantern_pillar_v01",17.98,0.0,-0.99,0.44],
  ["anc_clutter_fish_net_hang_v01",19.85,0.34,-1.22,1.29],
  ["anc_prop_pancake_cart_v02",24.7,0.0,-1.17,1.48],
  ["anc_prop_noodle_stall_v01",27.05,0.0,-1.12,2.45],
  ["anc_prop_pancake_cart_v01",34.2,0.0,-0.88,1.38],
  ["anc_prop_noodle_stall_v02",37.15,0.0,-1.79,2.35],
  ["anc_prop_shop_banner_pole_v02",39.05,0.0,-1.39,0.73],
  ["anc_clutter_tea_table_set_v01",42.2,0.0,-1.43,2.05],
  ["anc_prop_lantern_rack_v01",45.3,1.45,-2.39,2.25],
  ["anc_decal_hanging_lantern_v01",38.85,2.77,-2.25,0.35],
  ["anc_decal_hanging_lantern_v04",43.64,2.77,-2.23,0.36],
  ["anc_clutter_wooden_buckets_v01",53.4,0.0,-1.64,0.72],
  ["anc_prop_fire_water_vat_v01",55.25,0.0,-1.32,1.06],
  ["anc_decal_wall_moss_v01",60.0,0.20,-1.58,1.05],
  ["anc_prop_shop_banner_pole_v03",69.5,0.0,-1.16,0.96],
  ["anc_prop_stone_well_v01",74.9,0.0,-1.65,1.94],
  ["anc_prop_shrine_niche_v01",77.0,0.0,-1.18,0.82],
  ["anc_decal_stone_door_drum_v01",80.7,0.0,-1.34,1.05],
  ["anc_prop_stone_lantern_pillar_v02",83.5,0.98,-2.28,0.36],
  ["anc_prop_shop_banner_pole_v04",84.3,0.0,-1.58,0.90],
  ["anc_prop_fabric_drying_frame_v01",87.7,0.0,-2.19,3.06],
  ["anc_prop_stone_railing_seg_v01",89.3,0.95,-2.14,2.65],
  ["anc_decal_wooden_plaque_v01",95.6,2.35,-3.28,1.48],
  ["anc_prop_stone_railing_seg_v02",97.2,0.52,-2.41,2.4],
  ["anc_decal_wall_moss_v02",103.7,0.09,-1.01,0.25],
  ["anc_decal_wall_moss_v03",112.4,0.17,-1.03,1.03],
  ["anc_decal_water_mark_plaque_v01",111.9,0.38,-1.06,0.35],
  ["com_foliage_weeping_willow_v03",18.0,0.05,-11.75,13.2],
  ["com_foliage_banyan_camphor_v01",48.8,0.0,-9.7,11.1],
  ["com_foliage_bamboo_grove_v01",52.8,0.0,-6.1,2.75],
  ["com_foliage_bamboo_grove_v02",72.0,0.16,-7.9,6.6],
  ["com_foliage_shrub_flower_v01",7.7,0.0,-3.3,2.1],
  ["com_foliage_shrub_flower_v03",47.63,0.20,-5.05,2.2],
  ["com_foliage_reeds_cattail_v01",8.4,-0.37,4.16,1.45],
  ["com_foliage_reeds_cattail_v02",25.4,-0.38,4.23,1.12],
  ["com_foliage_reeds_cattail_v03",48.5,-0.39,4.16,1.12],
  ["com_water_stone_embankment_v01",8.0,-0.82,4.14,8.6],
  ["com_water_stone_embankment_v02",40.0,-0.88,4.13,8.1],
  ["com_water_stone_embankment_v03",104.7,-0.83,4.15,7.8],
  ["com_water_lily_pads_lotus_v01",34.0,-0.355,6.11,2.55],
  ["anc_water_wupeng_boat_v02",13.4,-0.43,6.6,4.55],
  ["anc_water_fishing_raft_v01",36.4,-0.43,7.07,4.35],
  ["anc_water_wupeng_boat_v01",73.8,-0.41,7.15,5.35]
 ])
 # Plaque supports join the new walls without changing interaction coordinates.
 timber(scenery,"RiceSignMount",Vector3(9.2,3.27,-1.48),Vector3(2.30,0.36,0.26),Color("514036"))
 timber(scenery,"TeaSignMount",Vector3(40.4,2.62,-2.50),Vector3(2.17,0.33,0.34),Color("514036"))
 timber(scenery,"WatchSignMount",Vector3(79.5,3.02,-1.62),Vector3(1.87,0.33,0.27),Color("514036"))

func build_road() -> void:
 # Compact, atmospheric 2.5-screen dawn prologue road (2400 design units = 60m)
 var map=level("road",2400.0);var scenery=map.get_node("Scenery");var anchors=map.get_node("Landmarks")
 backgrounds(scenery,2400.0)
 pack_hills(scenery,"com_sky_distant_hills_v01",12.0,44.0,0.15,-37.0,Color("8c9ba8"))
 pack_hills(scenery,"com_sky_distant_hills_v02",50.5,48.0,0.22,-43.0,Color("8599a7"))
 pack_hills(scenery,"com_sky_cloud_wisps_v01",19.0,35.0,9.6,-46.0,Color(0.72,0.71,0.68,0.54))
 pack_hills(scenery,"com_sky_cloud_wisps_v02",48.0,34.0,8.6,-46.0,Color(0.63,0.65,0.65,0.48))
 pack_card(scenery,"anc_road_distant_fort_wall_v01",Vector3(19.5,0.68,-14.1),24.5,"DistantWatergate",Color("889ca3"))
 pack_card(scenery,"anc_road_distant_fort_wall_v02",Vector3(46.9,0.62,-13.0),25.5,"DistantCurtainWall",Color("849aa1"))
 var pavilion=node_at(scenery,"MilepostPavilion",Vector3(14.5,0.0,-2.14))
 pack_card(pavilion,"anc_road_milepost_pavilion_v01",Vector3.ZERO,5.35,"PaintedElevation")
 architecture.open_shed(pavilion,5.12,2.72,2.33)
 var culvert=node_at(scenery,"RoadCulvert",Vector3(21.15,-0.16,-1.26))
 pack_card(culvert,"anc_road_stone_culvert_bridge_v01",Vector3.ZERO,6.4,"PaintedElevation")
 architecture.stone_bridge(culvert,6.34,1.24,0.54,1.00,0.87)
 pack_details(scenery,[
  ["com_foliage_weeping_willow_v02",4.2,0.0,-2.55,6.85],
  ["com_foliage_weeping_willow_v03",26.4,0.0,-6.65,10.3],
  ["com_foliage_banyan_camphor_v01",43.3,0.0,-6.80,10.75],
  ["com_foliage_banyan_camphor_v02",56.95,0.0,-3.2,6.85],
  ["com_foliage_bamboo_grove_v01",10.02,0.0,-3.8,1.95],
  ["com_foliage_shrub_flower_v01",19.2,0.0,-2.16,2.1],
  ["com_foliage_reeds_cattail_v01",7.7,-0.41,4.17,1.32],
  ["com_foliage_reeds_cattail_v02",18.1,-0.40,4.11,1.11],
  ["com_foliage_reeds_cattail_v03",29.2,-0.39,4.21,1.21],
  ["com_water_stone_embankment_v02",14.4,-0.88,4.13,7.6],
  ["com_water_stone_embankment_v03",42.7,-0.90,4.13,7.2],
  ["anc_water_wupeng_boat_v02",18.7,-0.39,7.15,4.56],
  ["anc_water_wupeng_boat_v03",44.8,-0.41,6.5,4.4],
  ["com_water_lily_pads_lotus_v01",12.1,-0.37,5.03,2.2]
 ])
 CosartKit.card(scenery,"StoneSignpost","prop_00_stone_signpost","stele_world",Vector3(14.5,0.0,-0.8),Color("c8c6bc"))
 CosartKit.card(scenery,"LandingSteps","env_00_prologue_ferry","landing_steps",Vector3(51.6,-0.44,2.28),Color("c6c2b4"),0.93,1.0,false)
 CosartKit.card(scenery,"CoveredFerry","art_gap_batch3","ancient_hero_ferry_boat",Vector3(53.0,-0.34,4.4),Color("d8d0be"),0.40,1.6,false)
 lamp(scenery,Vector3(52.5,0.95,3.5),1.5,false)
 mark(anchors,"entry",180,"","","","entry",true)
 mark(anchors,"stele",580,"官道 · 看旧指路碑","road.stele")
 mark(anchors,"neighbours",1100,"挑菜乡邻","road.neighbours")
 mark(anchors,"ferry",2100,"摆渡人 · 乘早船","road.ferry")
 place_npc(map.get_node("Actors"),"Neighbours","chr_npc_citizens","ancient_market_neighbour_idle",1100,"挑菜乡邻",0,17)
 CosartKit.npc(scenery,"SecondNeighbour","chr_npc_citizens","ancient_river_porter_idle",Vector3(29.2,0.0,-0.25),"",2.02,true)
 place_npc(map.get_node("Actors"),"Ferryman","chr_npc_citizens","ancient_river_porter_idle",2100,"摆渡人",0,17,0.0,true)
 save_scene(map,"res://scenes/ancient/levels/road.tscn");map.queue_free()

func build_workshop() -> void:
 # Cozy bespoke Chen workshop interior (1120 design units = 28m) using env_01_workshop_int intact & damaged!
 var map=level("workshop",1120.0);var scenery=map.get_node("Scenery");var anchors=map.get_node("Landmarks")
 var plaster:=ShaderMaterial.new()
 plaster.shader=WorkshopPlaster
 var back_wall=MeshInstance3D.new();var bmesh=QuadMesh.new();bmesh.size=Vector2(44,12);back_wall.mesh=bmesh;back_wall.material_override=plaster;back_wall.position=Vector3(14.0,3.0,-4.0);scenery.add_child(back_wall);back_wall.name="InteriorBackdrop"
 # Centerpiece formal COSArt workshop interior (both intact and post-crisis damaged variants)
 var intact=CosartKit.card(scenery,"WorkshopIntact","env_01_workshop_int","intact",Vector3(14.0,0.0,-2.2),Color("dcd2c0"),1.35)
 var damaged=CosartKit.card(scenery,"WorkshopDamaged","env_01_workshop_int","damaged",Vector3(14.0,0.0,-2.2),Color("cfc4b4"),1.35)
 if damaged:damaged.hide()
 # Frame the eye-level work surface with adjacent rooms and timber depth.
 for fx in [5.6,22.7]:
  var wing:=CosartKit.card(scenery,"FlankWall_%d"%int(fx),"env_01_workshop_int","intact",Vector3(fx,0.0,-3.35),Color("9a8268"),1.48,1.0,false,false,Vector4(0.0,0.0,1.0,1.0),fx>=14.0)
  wing.scale.x=0.91
  wing.rotation_degrees.y=-12.0 if fx<14 else 16.0
 for x in [4.5,22.4,25.1]:
  kit.prop("WorkshopStorage","crates" if x==22.4 else "jars",Vector3(x,0.0,-0.33),0.61,Color("9c896e")).reparent(scenery)
 CosartKit.card(scenery,"WorkingStove","mg_04_brick_stove","brick_stove",Vector3(22.02,0.0,-0.42),Color("b3a18b"),0.24,1.0,false)
 CosartKit.card(scenery,"WetFirewood","mg_04_brick_stove","wet_wood",Vector3(20.75,0.0,-0.32),Color("a79981"),0.24,1.0,false)
 timber(scenery,"StorageBeam",Vector3(25.5,1.65,-1.66),Vector3(4.0,0.13,0.82),Color("554133"))
 kit.prop("EarthenJar","crocks",Vector3(24.8,1.70,-1.62),0.64,Color("9c896e")).reparent(scenery)
 kit.prop("HangingWicker","jars",Vector3(26.4,1.70,-1.71),0.45,Color("9c896e")).reparent(scenery)
 lamp(scenery,Vector3(14.2,2.58,-0.6),1.35,false)
 lamp(scenery,Vector3(21.9,1.65,-0.22),0.74,false)
 mark(anchors,"entry",180,"","","","entry",true)
 mark(anchors,"exit",140,"返回临水街","door","ancient","home_return")
 for data in [["home",480,"陈伯与阿囡","home"],["bamboo",620,"阿囡 · 扶稳竹骨","bamboo"],["dinner",760,"陈家 · 晚饭","dinner"],["morning",760,"陈家 · 战后早饭","morning"],["promise",620,"阿囡 · 鱼灯之约","promise"]]:
  mark(anchors,data[0],data[1],data[2],data[3])
 place_npc(map.get_node("Actors"),"ChenBo","chr_a01_chenbo","repair_bamboo",480,"陈伯",0,17,0.0,false,2.05)
 place_npc(map.get_node("Actors"),"Anan","chr_a03_anan","apply_paste",620,"阿囡",0,17,0.0,true,1.88)
 # Formal COSArt fish lantern (unfinished / lit with emission / charred) wired to bamboo.gd
 var mechanics=node_at(map,"Mechanics")
 var fish=node_at(mechanics,"FishLantern",Vector3(14.2,1.18,-1.65));fish.set_script(load("res://scripts/ancient/bamboo.gd"))
 var left_bone=node_at(fish,"LeftBone",Vector3(-0.14,0,0))
 CosartKit.card(left_bone,"Unfinished","prop_01_fish_lantern","fish_unfinished",Vector3(0.14,-0.32,0),Color("dfd4c0"),0.32,1.0,false)
 var right_bone=node_at(fish,"RightBone",Vector3(0.14,0,0))
 var lit=CosartKit.card(right_bone,"Lit","prop_01_fish_lantern","fish_lit",Vector3(-0.14,-0.32,0.03),Color("f2dfb6"),0.32,2.2,false)
 if lit:lit.hide()
 var charred=CosartKit.card(fish,"Charred","prop_01_fish_lantern","fish_charred",Vector3(0.0,-0.32,0.04),Color("c4b8a8"),0.32,1.0,false)
 if charred:charred.hide()
 var bindings=node_at(fish,"Bindings")
 for i in range(3):
  var knot=MeshInstance3D.new();var km=SphereMesh.new();km.radius=0.045;knot.mesh=km;knot.position=Vector3(-0.12+i*0.12,0.0,0.08);bindings.add_child(knot);knot.hide()
 dress_workshop(scenery)
 save_scene(map,"res://scenes/ancient/levels/workshop.tscn");map.queue_free()

func dress_workshop(scenery:Node3D) -> void:
 var wall=node_at(scenery,"CourtyardScreen",Vector3(5.75,0.0,-1.91))
 pack_card(wall,"anc_workshop_courtyard_screen_wall_v01",Vector3.ZERO,4.40,"PaintedElevation")
 architecture.screen_wall(wall,4.42,1.97,0.83)
 var shed=node_at(scenery,"OpenWorkShed",Vector3(22.40,0.0,-2.77))
 pack_card(shed,"anc_workshop_open_shed_v01",Vector3.ZERO,5.20,"PaintedElevation")
 architecture.open_shed(shed,5.05,1.27,1.91,false)
 pack_details(scenery,[
  ["com_foliage_bamboo_grove_v01",3.4,0.0,-2.40,1.23],
  ["anc_prop_bamboo_fence_v02",1.9,0.0,-1.53,2.20],
  ["anc_clutter_potted_bonsai_v02",4.1,0.0,-1.10,0.72],
  ["anc_decal_wooden_plaque_v02",6.89,2.12,-1.93,0.72],
  ["anc_decal_stone_door_drum_v01",8.6,0.0,-1.29,0.72],
  ["anc_prop_bamboo_bundle_stack_v01",9.6,0.0,-1.69,1.75],
  ["anc_clutter_bamboo_baskets_v01",10.6,0.0,-1.04,1.02],
  ["anc_decal_hanging_lantern_v03",11.3,2.62,-1.92,0.65],
  ["anc_clutter_bamboo_baskets_v02",12.35,0.0,-1.65,0.79],
  ["anc_clutter_bamboo_baskets_v03",16.42,0.0,-1.60,0.88],
  ["anc_prop_workshop_bench_v01",18.9,0.0,-1.84,2.57],
  ["anc_prop_lantern_rack_v02",19.0,0.95,-2.09,2.20],
  ["anc_decal_hanging_lantern_v04",23.83,2.04,-2.40,0.26],
  ["anc_clutter_ceramic_jars_v02",24.5,0.0,-1.21,0.50],
  ["anc_clutter_broom_dustpan_v01",26.3,0.0,-1.41,0.71]
 ])

func build_alley_and_dock() -> void:
 # Back alley (1600 = 40m)
 var alley=level("alley",1600.0);var ascn=alley.get_node("Scenery");var aanc=alley.get_node("Landmarks")
 backgrounds(ascn,1600.0)
 architecture.shop(ascn,"AlleyShopWest",Vector3(8.9,0.0,-2.34),Color("b9b6a8"),
  Vector4(0.0,8.0/69.0,96.0/186.0,61.0/69.0),false,[0.0,0.52,1.0],3.22)
 architecture.shop(ascn,"AlleyShopEast",Vector3(31.1,0.0,-2.43),Color("aeb9b5"),
  Vector4(98.0/186.0,8.0/69.0,88.0/186.0,61.0/69.0),true,[0.0,0.63,1.0],3.23)
 lamp(ascn,Vector3(9.6,2.42,-2.0),1.22,true)
 lamp(ascn,Vector3(32.6,2.38,-2.07),1.22,true)
 var gable_a=node_at(ascn,"AlleyHighGableWest",Vector3(14.8,0.0,-1.65))
 pack_card(gable_a,"anc_alley_high_gable_wall_v01",Vector3.ZERO,4.60,"PaintedElevation")
 architecture.alley_gable(gable_a,4.59,5.24,false)
 var gable_b=node_at(ascn,"AlleyHighGableEast",Vector3(26.25,0.0,-3.10))
 pack_card(gable_b,"anc_alley_high_gable_wall_v02",Vector3.ZERO,3.60,"PaintedElevation")
 architecture.alley_gable(gable_b,3.51,4.52,true)
 var corridor=node_at(ascn,"AlleyCoveredCorridor",Vector3(21.0,0.0,-3.14))
 pack_card(corridor,"anc_alley_covered_corridor_v01",Vector3.ZERO,7.8,"PaintedElevation")
 architecture.covered_corridor(corridor,7.78,3.35,2.54)
 pack_details(ascn,[
  ["com_foliage_bamboo_grove_v02",4.7,0.0,-4.4,4.55],
  ["com_foliage_shrub_flower_v02",14.63,3.37,-1.58,1.67],
  ["com_foliage_shrub_flower_v03",29.9,0.0,-5.80,2.12],
  ["anc_prop_bamboo_fence_v01",5.5,0.0,-1.52,2.11],
  ["anc_prop_fire_water_vat_v01",12.5,0.0,-1.28,0.91],
  ["anc_clutter_oil_paper_umbrella_v01",13.05,0.0,-1.14,0.97],
  ["anc_decal_stone_door_drum_v01",14.88,0.0,-1.51,1.19],
  ["anc_decal_wall_moss_v02",16.55,0.12,-1.57,0.22],
  ["anc_prop_stone_lantern_pillar_v01",18.1,0.0,-1.46,0.48],
  ["anc_clutter_ceramic_jars_v01",17.75,0.0,-1.15,0.84],
  ["anc_decal_hanging_lantern_v02",18.54,1.91,-2.97,0.35],
  ["anc_clutter_broom_dustpan_v01",22.7,0.0,-2.10,0.61],
  ["anc_clutter_stone_roller_v01",24.6,0.0,-1.25,0.86],
  ["anc_clutter_wooden_buckets_v01",25.7,0.0,-0.93,0.74],
  ["anc_decal_window_lattice_v01",28.49,1.31,-2.35,0.69],
  ["anc_decal_window_lattice_v02",33.42,1.53,-2.31,0.91],
  ["anc_clutter_potted_bonsai_v01",29.0,0.0,-1.21,0.93],
  ["anc_clutter_ceramic_jars_v02",35.4,0.0,-1.34,0.47],
  ["anc_decal_wall_moss_v01",36.4,0.12,-2.27,1.41],
  ["anc_decal_fallen_willow_leaves_v01",26.2,0.005,-1.16,0.91]
 ])
 CityDressing.catenary_lanterns(ascn,"AlleyLanternString",Vector3(7.0,3.8,-1.2),Vector3(33.0,3.8,-1.2),6,0.55,Color("ff8c42"))
 kit.prop("AlleyJars","jars",Vector3(14.5,0.0,-1.05),0.68,Color("b8b09a")).reparent(ascn)
 kit.prop("AlleyCrates","crates",Vector3(24.5,0.0,-1.05),0.68,Color("b8b09a")).reparent(ascn)
 for alx in [9.0,19.0,28.5,36.0]:
  CosartKit.add_point_light(ascn,"AlleyPool_%d"%int(alx),Vector3(alx,2.8,0.6),Color("ffbf78"),1.85,9.5,false)
 mark(aanc,"entry",180,"","","","entry",true)
 mark(aanc,"back",120,"返回临水街","door","ancient","alley_entry")
 mark(aanc,"exit",1480,"巷东高处出口","door","ancient","alley_return")
 save_scene(alley,"res://scenes/ancient/levels/alley.tscn");alley.queue_free()

 # Low dock (1440 = 36m)
 var dock=level("dock",1440.0);var dscn=dock.get_node("Scenery");var danc=dock.get_node("Landmarks")
 backgrounds(dscn,1440.0)
 architecture.shop(dscn,"DockShopWest",Vector3(9.45,0.0,-2.12),Color("b8bdb5"),
  Vector4(0.0,8.0/69.0,126.0/186.0,61.0/69.0),false,[0.0,0.40,1.0],3.51)
 pack_hall(dscn,"DockCargoWarehouse","anc_dock_cargo_warehouse_v01",
  Vector3(24.0,0.0,-2.10),12.0,4.22,3.72,[0.0,0.30,0.72,1.0],false,true)
 var dock_workshop=node_at(dscn,"DockWorkshop",Vector3(34.1,0.0,-3.64))
 architecture.workshop(dock_workshop,false)
 var steps=node_at(dscn,"LowWaterSteps",Vector3(17.1,-0.46,4.44))
 var step_art:=pack_card(steps,"anc_dock_stone_steps_tier_v01",Vector3(0,0.0,0.08),4.85,"PaintedElevation",Color("aebbbb"))
 step_art.position.y*=0.72
 step_art.scale.y=0.72
 architecture.dock_steps(steps,4.83)
 var jetty=node_at(dscn,"DockWoodenJetty",Vector3(23.8,-0.49,4.77))
 pack_card(jetty,"anc_dock_wooden_jetty_v01",Vector3.ZERO,6.30,"PaintedElevation")
 architecture.jetty(jetty,6.23,1.28)
 pack_card(dscn,"anc_water_wupeng_boat_v01",Vector3(10.3,-0.39,6.67),4.65,"DockBoat")
 pack_details(dscn,[
  ["anc_water_wupeng_boat_v02",28.6,-0.40,7.65,4.05],
  ["anc_water_wupeng_boat_v03",35.4,-0.40,6.70,4.21],
  ["anc_water_fishing_raft_v01",6.5,-0.40,6.41,4.14],
  ["anc_prop_dock_mooring_bollard_v01",18.2,0.0,3.29,0.71],
  ["anc_prop_dock_mooring_bollard_v02",28.3,-0.35,4.89,0.53],
  ["anc_clutter_fish_net_hang_v01",20.55,0.29,-1.59,1.91],
  ["anc_prop_wood_handcart_v01",27.4,0.0,-1.35,1.69],
  ["anc_clutter_ceramic_jars_v03",30.4,0.0,-1.52,1.18],
  ["anc_decal_wall_moss_v03",32.0,0.17,-3.54,0.95],
  ["com_foliage_weeping_willow_v03",5.4,0.0,-5.2,9.1],
  ["com_foliage_reeds_cattail_v01",11.1,-0.39,4.17,1.21],
  ["com_foliage_reeds_cattail_v02",27.8,-0.39,4.14,0.95],
  ["com_foliage_reeds_cattail_v03",34.0,-0.36,4.14,1.40],
  ["com_water_stone_embankment_v03",11.6,-0.72,4.13,5.40],
  ["com_water_stone_embankment_v01",31.7,-0.74,4.14,5.20],
  ["com_water_lily_pads_lotus_v01",26.5,-0.365,5.46,2.1]
 ])
 CosartKit.card(dscn,"EastStoneStairs","env_00_prologue_ferry","landing_steps",Vector3(31.8,-0.11,-0.35),Color("a8ae9e"),0.72,1.0,false)
 lamp(dscn,Vector3(18.0,2.2,-1.6),1.6,true)
 for dlx in [9.5,26.5]:
  CosartKit.add_point_light(dscn,"DockPool_%d"%int(dlx),Vector3(dlx,2.9,0.6),Color("ffbf78"),1.9,10.0,false)
 mark(danc,"entry",180,"","","","entry",true)
 mark(danc,"back",120,"返回临水街","door","ancient","dock_entry")
 mark(danc,"exit",1320,"上岸去水门高处","door","ancient","dock_return")
 save_scene(dock,"res://scenes/ancient/levels/dock.tscn");dock.queue_free()

func run() -> void:
 if not prepare_street_pack():
  quit(1)
  return
 reference=Study.new();root.add_child(reference);await process_frame
 reference.set_process(false);reference.set_process_unhandled_input(false)
 kit=Street.new();root.add_child(kit);kit.configure()
 var target_only:bool="--riverbank-road" in OS.get_cmdline_user_args()
 if not target_only:bake_environment()
 build_riverbank()
 build_road()
 if not target_only:
  build_workshop()
  build_alley_and_dock()
  for stem:String in street_assets:
   if not street_used.has(stem):
    build_failed=true
    push_error("Street pack texture was not placed: "+stem)
 kit.queue_free();reference.queue_free();await process_frame
 print("ANCIENT_BUILD ok=",not build_failed," street_textures=",street_used.size())
 quit(1 if build_failed else 0)
