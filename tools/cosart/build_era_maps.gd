extends SceneTree
# Formal COSArt-driven scene builder for Modern (modern, ferry_deck) and Future (future).
const Study=preload("res://scripts/cinematic/lighting_study.gd")
const Street=preload("res://scripts/cinematic/opening_street.gd")
const CosartKit=preload("res://scripts/world/cosart_kit.gd")
const CityDressing=preload("res://scripts/world/city_dressing.gd")
const CityLifeScript=preload("res://scripts/world/city_life.gd")
const Landmark=preload("res://scripts/ancient/landmark.gd")
const Level=preload("res://scripts/ancient/level.gd")
const CityShader=preload("res://shaders/cinematic/opposite_city.gdshader")
const FutureArchitecture=preload("res://scripts/world/future_arch_3d.gd")
const ModernArchitecture=preload("res://scripts/world/modern_arch_3d.gd")
const PixelArchShader=preload("res://shaders/cinematic/pixel_architecture_pbr.gdshader")

var reference
var kit
var modern_arch=ModernArchitecture.new()
var future_arch=FutureArchitecture.new()
var street_pack:Dictionary={}
var touched_pack:Dictionary={}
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

func mark(parent:Node,id:String,x:float,label:String="",action:String="",destination:String="",spawn_id:String="entry",is_spawn:bool=false,y_m:float=0.0) -> void:
 var marker=Landmark.new();marker.name=id;marker.id=id;marker.position=Vector3(x/40.0,y_m,0);marker.label=label;marker.action=action;marker.destination=destination;marker.destination_spawn=spawn_id;marker.spawn=is_spawn;parent.add_child(marker)

func physics(parent:Node,width:float) -> void:
 var body=StaticBody2D.new();body.name="GroundCollision";parent.add_child(body)
 var shape=CollisionShape2D.new();shape.name="GroundShape";var rect=RectangleShape2D.new();rect.size=Vector2(width,100);shape.shape=rect;shape.position=Vector2(width/2.0,414);body.add_child(shape)
 for x in [0.0,width]:
  var edge=CollisionShape2D.new();edge.name="Boundary";var block=RectangleShape2D.new();block.size=Vector2(20,1000);edge.shape=block;edge.position=Vector2(x,0);body.add_child(edge)

func level(id:String,width:float) -> Node3D:
 var node=Level.new();node.name=id.capitalize();node.map_id=id;node.width=width;node.interior=false;root.add_child(node)
 node_at(node,"Landmarks");node_at(node,"Actors");node_at(node,"Scenery");physics(node,width);return node

func backgrounds(parent:Node,width:float) -> void:
 for x in range(-40,int(width/40.0)+75,52):
  copy(parent,kit.get_node("MountainRidge"),"MountainRidge",Vector3(x,7.2,-52))
  var trees=copy(parent,kit.get_node("OppositeWoods"),"OppositeWoods",Vector3(x,1.8,-34))
  trees.scale.y=0.72

func shell(parent:Node,name:String,at:Vector3,size:Vector3,color:Color,mat_mode:float=0.0) -> MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.name=name
 var mesh:=BoxMesh.new()
 mesh.size=size
 node.mesh=mesh
 var mat:=ShaderMaterial.new()
 mat.shader=PixelArchShader
 mat.set_shader_parameter("base_color",color)
 mat.set_shader_parameter("mat_mode",mat_mode)
 mat.set_shader_parameter("roughness_base",0.78 if mat_mode<0.5 else 0.45)
 node.material_override=mat
 node.position=at
 parent.add_child(node,true)
 return node

func city(parent:Node3D,center:Vector3,size:Vector2,tint:Color,height_gain:float,lights:float,offset:float) -> void:
 var card:=MeshInstance3D.new()
 card.name="OppositeCity"
 var quad:=QuadMesh.new()
 quad.size=size
 card.mesh=quad
 var material:=ShaderMaterial.new()
 material.shader=CityShader
 material.set_shader_parameter("skyline",tint)
 material.set_shader_parameter("river_mist",tint.lerp(Color("50616c"),0.35))
 material.set_shader_parameter("height_gain",height_gain)
 material.set_shader_parameter("lights",lights)
 material.set_shader_parameter("offset",offset)
 card.material_override=material
 card.position=center
 card.layers=8
 card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(card,true)

func prepare_street_pack(future_only:bool) -> bool:
 var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://art/cosart/pack_street_manifest.json"))
 if not manifest is Dictionary or not manifest.get("assets") is Array:
  push_error("Street pack manifest is unreadable")
  return false
 var expected={"future":54}
 if not future_only:expected["modern"]=68
 var counts:Dictionary={}
 for entry in manifest.assets:
  if entry.era!="common" and not expected.has(entry.era):continue
  var path:String="res://"+entry.path
  var stem:=path.get_file().get_basename()
  if street_pack.has(stem) or entry.anchor_bottom_px!=4:
   push_error("Invalid street pack anchor or duplicate: "+path)
   return false
  if entry.era!="common":
   var texture:=CosartKit.load_tex(path)
   if texture==null or texture.get_size()!=Vector2(entry.width,entry.height):
    push_error("Street texture is missing or its dimensions changed: "+path)
    return false
   counts[entry.era]=counts.get(entry.era,0)+1
  street_pack[stem]=entry
 if counts!=expected:push_error("Unexpected street texture counts: "+str(counts))
 return counts==expected

# Position refers to the first painted row above the four transparent bottom pixels.
func street_card(parent:Node3D,stem:String,at:Vector3,width:float,label:String="",
  tint:=Color("ddd6c7"),vertical_scale:=1.0) -> MeshInstance3D:
 if not street_pack.has(stem):
  build_failed=true
  push_error("Unknown modern street texture: "+stem)
  return null
 var entry:Dictionary=street_pack[stem]
 var path:String=entry.path
 var dir:=path.get_base_dir().trim_prefix("art/cosart/")
 var mpp:float=width/maxf(1,entry.width-8)
 var bottom:=at-Vector3.UP*float(entry.anchor_bottom_px)*mpp
 var card:=CosartKit.card(parent,stem if label.is_empty() else label,dir,stem,bottom,tint,
  mpp*CosartKit.PPM,0.0,false)
 if card==null:
  build_failed=true
  return null
 card.position.y=at.y+(card.position.y-at.y)*vertical_scale
 card.scale.y=vertical_scale
 var material:=card.material_override as ShaderMaterial
 material.set_shader_parameter("pom_depth",0.0)
 material.set_shader_parameter("auto_bump",0.22)
 material.set_shader_parameter("warm_emissive_strength",0.78 if entry.has_emissive_parts else 0.0)
 if dir.ends_with("/foliage"):material.set_shader_parameter("sway_amount",0.077)
 if stem.begins_with("mod_far_") or stem.begins_with("fut_far_") or dir.ends_with("/sky_far"):
  var distance:=StandardMaterial3D.new()
  distance.albedo_texture=CosartKit.load_tex("res://"+path)
  distance.albedo_color=tint
  distance.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  distance.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  distance.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  distance.cull_mode=BaseMaterial3D.CULL_DISABLED
  card.material_override=distance
  card.layers=8
 card.set_meta("street_asset",stem)
 touched_pack[stem]=true
 return card

func modern_props(parent:Node3D,rows:Array) -> void:
 for row:Array in rows:
  street_card(parent,row[0],Vector3(row[1],row[2],row[3]),row[4])

func apartment(parent:Node3D,stem:String,at:Vector3,width:float,height:float,cladding:int) -> void:
 var building=node_at(parent,stem.trim_prefix("mod_street_"),at)
 street_card(building,stem,Vector3.ZERO,width,"PaintedElevation")
 modern_arch.arcade(building,width*0.88,height,3.70,2,cladding)

func build_modern() -> void:
 # 4 dense screens (3840 design units = 96m): 1F waterfront + 2F foodhall/balcony/bridge platform
 var map=level("modern",3840.0);var scn=map.get_node("Scenery");var anc=map.get_node("Landmarks");var act=map.get_node("Actors")
 backgrounds(scn,3840.0)
 city(scn,Vector3(48,3.5,-28),Vector2(155,7.4),Color("4d626c"),0.51,0.36,247.0)

 # Distant modern concrete river bridge spanning the eastern river horizon
 CosartKit.card(scn,"DistantBridge","env_02_modern_bridge_2f","distant_bridge_span",Vector3(76.0,1.2,-15.5),Color("96a4ae"),1.55,1.0,false)
 CosartKit.card(scn,"DistantApproach","env_02_modern_bridge_2f","distant_bridge_span",Vector3(41.0,0.6,-26.0),Color("77858e"),1.30,1.0,false)

 # Screen 1 (0..24m): Old Ferry Pier, Arcade Shops, Moored Steel Ferry & Camphor Tree
 CityDressing.far_mountains(scn,"ModernFarMtn","modern_far_mountains",48.0,0.2,-36.0,118.0,Color("aebac4"))
 var pier_building=node_at(scn,"OldFerryStreet",Vector3(10.5,0.0,-1.85))
 CosartKit.card(pier_building,"PaintedElevation","env_02_modern_street_1f","old_ferry_market_street",Vector3.ZERO,Color("d6cfc2"),1.0,0.9,false)
 modern_arch.arcade(pier_building,15.0,5.04,4.15,5,ModernArchitecture.GRIT,true)
 var ticket=node_at(scn,"FerryTicketBooth",Vector3(6.6,0.0,-1.35))
 street_card(ticket,"mod_street_ferry_terminal_booth_v01",Vector3.ZERO,7.10,"PaintedTerminal")
 modern_arch.arcade(ticket,7.04,1.91,3.52,3,ModernArchitecture.TILE_CLAD)
 apartment(scn,"mod_street_old_apartment_v01",Vector3(1.15,0,-4.92),4.40,5.26,ModernArchitecture.GRIT)
 apartment(scn,"mod_street_old_apartment_v02",Vector3(13.7,0,-7.10),5.93,6.90,ModernArchitecture.TILE_CLAD)
 apartment(scn,"mod_street_old_apartment_v03",Vector3(19.4,0,-5.73),4.90,5.21,ModernArchitecture.BRICK)
 CosartKit.card(scn,"ModernFerryHull","art_gap_batch3","modern_ferry_exterior_hull",Vector3(2.45,-0.36,4.75),Color("dcd8ce"),0.39,1.7,false)
 var arcade=node_at(scn,"ModernArcadeShops",Vector3(21.05,0.0,-2.23))
 CosartKit.card(arcade,"PaintedElevation","art_gap_batch1","modern_arcade_shops",Vector3.ZERO,Color("d4cec2"),0.70,1.2,false)
 modern_arch.arcade(arcade,10.82,4.37,3.75,4,ModernArchitecture.TILE_CLAD)
 street_card(scn,"com_foliage_banyan_camphor_v01",Vector3(16.15,0.0,-4.85),6.45,"ModernCamphorWest",Color("a9b4a3"))
 street_card(scn,"mod_prop_bus_stop_shelter_v01",Vector3(14.65,0.0,-0.86),2.57,"ModernBusStop")
 CosartKit.card(scn,"FerryNoticeBoard","prop_02_ferry_notice","ferry_notice_board",Vector3(5.2,0.0,-0.65),Color("dcd6c8"),0.36)
 CosartKit.card(scn,"FerryCapacityDisplay","prop_02_ferry_notice","ferry_capacity_display",Vector3(6.8,1.55,-0.65),Color("e2dcd0"),0.36,1.4,false)
 CosartKit.add_point_light(scn,"PierSodiumLight",Vector3(9.0,3.8,0.4),Color("ffbe78"),1.7,10.5,false)
 var pier_fill:=CosartKit.add_point_light(scn,"PierWestFill",Vector3(5.4,2.14,0.54),Color("ecc9a2"),0.95,5.8,false)
 pier_fill.light_volumetric_fog_energy=0.12
 CosartKit.add_hero_spot(scn,"HeroSpotPier",Vector3(9.0,5.5,0.45),Color("ffbe74"),4.4,10.0,42.0,4.6,true)
 CosartKit.add_hero_spot(scn,"HeroSpotFoodhall",Vector3(33.0,6.8,0.55),Color("ffc882"),4.2,11.0,46.0,4.4,true)
 CosartKit.npc(act,"Acheng","chr_b03_acheng","record_load_tally",Vector3(8.5,0.0,0.08),"阿诚",2.10,false)
 CosartKit.npc(scn,"Commuter1","chr_npc_citizens","modern_commuter_idle",Vector3(3.8,0.0,-0.25),"",2.08,false)
 CosartKit.npc(scn,"PatientElder","chr_npc_citizens","modern_waiting_patient_idle",Vector3(13.2,0.0,-0.20),"",2.05,true)

 # Screen 2 (24..48m): Old Market & 2-Story New Foodhall (1F + 2F at exact 47px = 3.86m floor height!)
 var fh_x:=33.0
 var foodhall=node_at(scn,"Foodhall1F",Vector3(fh_x,0.0,0.0))
 street_card(foodhall,"mod_street_foodhall_glass_facade_v01",Vector3(-0.76,0.0,-1.71),
  13.03,"GlassFrontage",Color("dad0be"),0.93)
 modern_arch.terrace_shell(foodhall,14.80,4.20,true)
 CosartKit.card(scn,"Foodhall2F","env_02_modern_foodhall","upper_terrace",
  Vector3(fh_x,3.85,-1.79),Color("ded6c7"),0.96,1.1,false)
 var canopy=node_at(scn,"MarketSteelShed",Vector3(22.94,0.0,-1.53))
 street_card(canopy,"mod_street_market_canopy_row_v01",Vector3(0,1.29,0.64),5.35,"PaintedCorrugatedAwning")
 modern_arch.market_canopy(canopy,5.25)
 CosartKit.add_point_light(scn,"FoodhallLight1F",Vector3(fh_x-2.0,2.6,-0.2),Color("ffc988"),2.0,9.5,true)
 CosartKit.add_point_light(scn,"FoodhallLight2F",Vector3(fh_x+2.0,6.2,-0.2),Color("ffd4a0"),1.9,9.5,false)
 CosartKit.card(scn,"BambooRack","prop_02_bamboo_rack","rack_wide",Vector3(24.5,0.0,-0.75),Color("d6cec0"),0.38)
 CosartKit.card(scn,"GasBurner","prop_02_bamboo_rack","gas_burner",Vector3(26.2,0.0,-0.65),Color("d6cec0"),0.38)
 CosartKit.npc(act,"ZhouApo","chr_b05_zhouapo","flip_flatbread",Vector3(25.8,0.0,0.08),"周阿婆",2.05,false)
 CosartKit.npc(act,"XiaoLu","chr_b04_xiaolu","record_river_audio",Vector3(34.5,3.85,0.08),"小陆",2.05,true)

 # Screen 3 (48..72m): Dedicated Hand-Painted Community Center (replaces duplicated OldFerryStreet!)
 var community=node_at(scn,"CommunityStreet",Vector3(54.0,0.0,0.0))
 street_card(community,"mod_street_community_center_2f_v01",Vector3(0,0,-1.94),12.80,
  "PaintedCommunityFront",Color("ddd8c9"),1.45)
 modern_arch.terrace_shell(community,12.65,4.05,false)
 var stairs=node_at(scn,"ExternalStair",Vector3(44.0,0,-1.30))
 street_card(stairs,"mod_bridge_staircase_side_v01",Vector3(0,0,0.63),7.06,
  "PaintedStairSide",Color("a8a39a"),1.08)
 modern_arch.stair(stairs,6.94,3.85)
 var west_end=node_at(scn,"FoodhallWestLanding",Vector3(25.113,3.85,0))
 modern_arch.corridor(west_end,0.734,0.51)
 var west_walk=node_at(scn,"SharedGallery",Vector3(44.0375,3.85,0))
 modern_arch.corridor(west_walk,7.037,0.51)
 street_card(west_walk,"mod_balcony_corridor_seg_v01",Vector3(0,-0.05,-0.56),6.95,
  "PaintedRailInset",Color("95a39a"),0.48)
 var east_walk=node_at(scn,"GalleryEndLanding",Vector3(61.35,3.85,0))
 modern_arch.corridor(east_walk,1.812,0.51)
 street_card(east_walk,"mod_balcony_corridor_seg_v02",Vector3(0,-0.06,-0.58),1.79,
  "PaintedRailInset")
 CosartKit.add_point_light(scn,"CommunityLight",Vector3(54.0,3.1,-0.2),Color("ffc580"),1.9,9.5,true)
 # Long table + 3 independent glowing lamps + paper boat
 var tx:=63.5
 CosartKit.card(scn,"LongTable","prop_02_long_table_lamps","long_table",Vector3(tx,0.0,-0.62),Color("d8d0c0"),0.38)
 CosartKit.card(scn,"TableLamp1","prop_02_long_table_lamps","lamp_01",Vector3(tx-1.3,0.92,-0.52),Color("ebe2cc"),0.38,2.2,false)
 CosartKit.card(scn,"TableLamp2","prop_02_long_table_lamps","lamp_02",Vector3(tx,0.92,-0.52),Color("ebe2cc"),0.38,2.2,false)
 CosartKit.card(scn,"TableLamp3","prop_02_long_table_lamps","lamp_03",Vector3(tx+1.3,0.92,-0.52),Color("ebe2cc"),0.38,2.2,false)
 CosartKit.card(scn,"PaperBoat","prop_02_paper_boat_prop","boat_lettered",Vector3(tx+0.5,0.95,-0.45),Color("ece7dc"),0.30,1.0,false)
 CosartKit.add_point_light(scn,"LongTableGlow",Vector3(tx,1.9,0.2),Color("ffbd6e"),2.1,8.5,true)
 CosartKit.npc(act,"LinLan","chr_b02_linlan","idle",Vector3(52.5,0.0,0.08),"林岚",2.08,false)
 CosartKit.npc(act,"ZhouShifu","chr_b01_zhoushifu","teach_lantern_foot",Vector3(61.5,0.0,0.08),"周师傅",2.12,false)
 CosartKit.npc(act,"XiaoZhou","chr_b06_xiaozhou","fold_paper_boat",Vector3(65.5,0.0,0.08),"小舟",1.85,true)

 # Screen 4 (72..96m): Accessible Bridge Ramp, 2F Viewing Platform & 400-Year Watergate Ruin
 var ramp=node_at(scn,"AccessibleRamp",Vector3(76.25,0,0))
 modern_arch.approach(ramp,10.5,2.45)
 var lookout=node_at(scn,"ViewingPlatform",Vector3(82.625,2.45,0))
 modern_arch.bridge_platform(lookout,8.75)
 street_card(lookout,"mod_bridge_steel_pedestrian_seg_v01",Vector3(0,-0.43,-0.72),
  8.64,"TrussCladding",Color("aab7b4"))
 street_card(scn,"com_foliage_banyan_camphor_v02",Vector3(69.5,0,-3.7),6.35,"TableCamphor",Color("adb59e"))
 var ruin:=modern_arch.ruin(scn,Vector3(89.5,0.0,-1.55))
 for at:float in [-3.96,4.17]:
  var guardrail=node_at(ruin,"ReversibleGlazing",Vector3(at,-0.018,0.76))
  modern_arch.preservation_glass(guardrail,1.63)
 # Keep the illustrated glazing with the visitor information bay beside the real transparent panels.
 street_card(ruin,"mod_street_heritage_wall_glass_v01",Vector3(5.68,0.0,0.42),2.31,"GlazedInterpretationBay")
 street_card(scn,"mod_prop_heritage_sign_stand_v01",Vector3(84.43,0.0,-0.50),1.42,"HeritagePlaque")
 var erosion=node_at(scn,"ErodedMark",Vector3(91.7,0.58,-1.46))
 CosartKit.card(erosion,"StoneInscription","env_02_modern_watergate","eroded_mark",Vector3(0.59,-0.10,0.39),
  Color("dfd8c8"),0.53,1.0,false)
 CosartKit.add_point_light(scn,"RuinSpotLight",Vector3(89.5,3.2,0.4),Color("ffcf94"),2.0,9.5,true)
 # Grazing uplights pick out the arch voussoirs and the rounded historical waterline.
 for side in [-1,1]:
  var wash:=CosartKit.add_hero_spot(scn,"RuinStoneUplight"+("West" if side<0 else "East"),
   Vector3(89.5+side*2.70,0.09,0.49),Color("ffd1a0"),2.10,5.0,37.0,0.12,false)
  wash.look_at(Vector3(89.5+side*2.56,1.95,-1.25))

 dress_modern_street(scn)

 # Living Modern City: Formal Batch 1 Hand-Painted Residential Blocks (A/B alternating with lit windows!) + Hand-Painted Props
 CosartKit.card(scn,"ModernResBlockA1","art_gap_batch1","modern_residential_blocks_a",Vector3(14.5,-0.5,-15.2),Color("c2c8d2"),0.58,0.0,false)
 CosartKit.card(scn,"ModernResBlockB1","art_gap_batch1","modern_residential_blocks_b",Vector3(38.5,-0.5,-17.5),Color("b8c0cc"),0.62,0.0,false)
 CosartKit.card(scn,"ModernResBlockA2","art_gap_batch1","modern_residential_blocks_a",Vector3(62.5,-0.5,-16.0),Color("bcc4d0"),0.56,0.0,false,false,Vector4(0.0,0.0,1.0,1.0),false)
 CityDressing.street_prop(scn,"ModPropBikes1","modern_bikes",Vector3(18.6,0.0,-0.78),0.36,false)
 CityDressing.street_prop(scn,"ModPropUmbrella","modern_umbrella_stools",Vector3(24.8,0.0,-0.72),0.40,false)
 CityDressing.street_prop(scn,"ModPropKiosk","modern_kiosk_cooler",Vector3(46.2,0.0,-0.82),0.40,false,1.5)
 CityDressing.street_prop(scn,"ModPropPlanters1","modern_planters_bin",Vector3(64.5,0.0,-0.75),0.38,false)
 CityDressing.street_prop(scn,"ModPropBikes2","modern_bikes",Vector3(70.8,0.0,-0.78),0.35,true)
 CosartKit.card(scn,"ModernPlaneTree1","art_gap_batch3","modern_giant_plane_tree",Vector3(46.2,0.0,-2.6),Color("c4cbb8"),0.46,0.0,false)
 CosartKit.card(scn,"ModernPlaneTree2","art_gap_batch3","modern_giant_plane_tree",Vector3(80.5,0.0,-2.8),Color("c4cbb8"),0.48,0.0,false,false,Vector4(0.0,0.0,1.0,1.0),true)
 CityDressing.batch2_prop(scn,"ModFreezerCart","modern_freezer_cart",Vector3(29.2,0.0,-0.62),0.36,false,1.4)
 CityDressing.batch2_prop(scn,"ModBarberBox","modern_barber_lightbox",Vector3(49.8,0.0,-0.88),0.38,false,1.8)
 CityDressing.batch2_prop(scn,"ModMeterCab","modern_meter_cabinet",Vector3(59.2,0.0,-0.92),0.36,false,1.1)
 for bx in [6.0,19.0,35.0,66.5]:
  CityDressing.batch2_prop(scn,"ModBollards_%d"%int(bx),"modern_bollards_chain",Vector3(bx,0.0,2.95),0.36,false,0.0)
 for sx in [3.3,22.3,43.3,61.0,73.3]:
  CityDressing.batch2_prop(scn,"ModSodiumLamp_%d"%int(sx),"modern_double_sodium_lamp",Vector3(sx,0.0,-0.95),0.44,false,1.9)
  CityDressing.pixel_halo(scn,"ModHalo_%d"%int(sx),Vector3(sx,4.95,-0.82),"halo_sodium",2.1,0.72)
  CityDressing.volumetric_light_cone(scn,"ModLampCone_%d"%int(sx),Vector3(sx,5.35,-0.58),3.6,5.2,Color(1.0,0.84,0.58,0.11))
 CosartKit.add_point_light(scn,"ModKioskGlow",Vector3(46.2,1.65,0.45),Color("ffca7a"),1.45,5.2,false)
 CosartKit.card(scn,"MarketSideRack","prop_02_bamboo_rack","rack_wide",Vector3(22.9,0,-0.95),Color("a99c83"),0.37)
 CosartKit.card(scn,"PierQueueBench","prop_03_speaker_crates","bench",Vector3(3.4,0,-0.41),Color("918c76"),0.35)
 CosartKit.add_point_light(scn,"CommunityFoyer",Vector3(56.0,2.55,0.45),Color("ffe1bc"),1.65,6.8,false)
 # Fill the 4 blank foodhall fascia sign frames + pier, community & heritage signage!
 CityDressing.modern_lightbox(scn,"SignPier",Vector3(11.5,4.68,-1.52),Vector2(3.1,0.68),"永昌旧渡口",Color("1b4d7e"),Color("f6f4ec"),0.55,46)
 CityDressing._box(scn,"StreetSignPole",Vector3(3.85,1.53,-0.99),Vector3(0.08,3.06,0.08),Color("3e484e"),0.75)
 CityDressing.modern_lightbox(scn,"SignStreetName",Vector3(3.85,3.02,-0.89),Vector2(1.65,0.44),"临水老街",Color("1f5691"),Color("f6f8fa"),0.55,34)
 CityDressing.modern_lightbox(scn,"FoodhallBox1",Vector3(28.3,3.18,-1.29),Vector2(2.82,0.62),"永昌新食集",Color("deb274"),Color("31271e"),0.22,48)
 CityDressing.modern_lightbox(scn,"FoodhallBox2",Vector3(31.4,3.18,-1.29),Vector2(2.82,0.62),"周阿婆麦饼",Color("994f3b"),Color("fff2dc"),0.30,46)
 CityDressing.modern_lightbox(scn,"FoodhallBox3",Vector3(34.6,3.18,-1.29),Vector2(2.82,0.62),"热粥与馄饨",Color("ded0a8"),Color("2d4242"),0.23,46)
 CityDressing.modern_lightbox(scn,"FoodhallBox4",Vector3(37.7,3.18,-1.29),Vector2(2.82,0.62),"二楼观河座",Color("385a51"),Color("f4efdc"),0.29,44)
 CityDressing.modern_lightbox(scn,"SignCommunity",Vector3(56.5,4.94,-0.56),Vector2(3.4,0.62),"永昌社区服务站",Color("245780"),Color("f6f8fa"),0.70,42)
 CityDressing.modern_lightbox(scn,"CommunityBanner",Vector3(56.0,2.85,-1.54),Vector2(4.7,0.48),"末班船志愿服务点",Color("90322b"),Color("fff4e2"),0.31,43)
 CityDressing.modern_lightbox(scn,"SignHeritage",Vector3(84.43,1.63,-0.47),Vector2(2.15,0.46),"市级文保 · 古水门",Color("234a6e"),Color("f2f6f8"),0.52,30)
 # Overhead utility poles, sagging wires & cantilevered sodium streetlights
 CityDressing.utility_wires(scn,"ModernWires",[2.5,21.5,42.5,60.2,72.5,93.5],5.55,-0.92)
 var m_life:=Node3D.new();m_life.name="CityLife";m_life.set_script(CityLifeScript);map.add_child(m_life)
 CityDressing.street_job(act.get_node("ZhouApo"),"chr_b05_zhouapo",["flip_flatbread","serve_flatbreads","check_new_cooker"])
 CityDressing.add_ambient_walker(m_life,"MarketCustomer","modern_waiting_patient_idle_dye_03","modern_waiting_patient_move_dye_03",21.7,25.8,0.0,-0.60,0.58,0.61,2.02)
 CityDressing.add_ambient_walker(m_life,"ModWalk1","modern_commuter_idle_dye_02","modern_commuter_move_dye_02",4.0,20.0,0.0,-0.45,0.95,0.2,2.06)
 CityDressing.add_ambient_walker(m_life,"ModWalk2","modern_schoolchild_idle_dye_02","modern_schoolchild_move_dye_02",22.0,39.0,0.0,-0.42,1.05,1.4,1.84)
 CityDressing.add_ambient_walker(m_life,"ModWalk2F","modern_commuter_idle_dye_03","modern_commuter_move_dye_03",28.0,39.0,3.85,-0.35,0.72,0.8,2.04)
 CityDressing.add_ambient_walker(m_life,"ModWalk3","modern_waiting_patient_idle_dye_02","modern_waiting_patient_move_dye_02",46.0,59.0,0.0,-0.45,0.65,2.1,2.04)
 CityDressing.add_ambient_walker(m_life,"ModWalk4","modern_schoolchild_idle_dye_03","modern_schoolchild_move_dye_03",67.0,82.0,0.0,-0.45,1.02,0.6,1.84)
 CityDressing.add_sky_bird(m_life,"ModBird1",0.0,96.0,6.2,-3.8,3.6,0.5)
 CityDressing.add_sky_bird(m_life,"ModBird2",0.0,96.0,7.2,-6.0,3.0,2.3)
 for mx in [16.0,48.0,80.0]:
  CityDressing.water_mist_strip(m_life,"ModMist_%d"%int(mx),"water_mist_1",Vector3(mx,0.45,3.5),32.0,0.44)

 mark(anc,"entry",240,"","","","entry",true)

 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res:"+"//scenes/modern"))
 save_scene(map,"res://scenes/modern/modern.tscn");map.queue_free()

func dress_modern_street(scn:Node3D) -> void:
 street_card(scn,"mod_far_city_skyline_v01",Vector3(10.25,0.34,-24.6),41.7,"SkylineWest",Color(0.48,0.54,0.59,0.78))
 street_card(scn,"mod_far_city_skyline_v02",Vector3(51.0,0.25,-24.1),45.1,"SkylineCenter",Color(0.51,0.56,0.64,0.76))
 street_card(scn,"mod_far_city_skyline_v03",Vector3(86.0,0.82,-22.5),46.0,"SkylineEast",Color(0.61,0.64,0.70,0.79))
 street_card(scn,"com_sky_cloud_wisps_v01",Vector3(5.7,9.65,-41.5),43.0,"PierCloudRibbon",Color(0.84,0.75,0.70,0.49))
 street_card(scn,"com_sky_cloud_wisps_v02",Vector3(77,8.9,-44),37.0,"BridgeCloudRibbon",Color(0.70,0.72,0.75,0.50))

 # Pier fittings, vehicles and electrical boxes sit behind the walking line.
 modern_props(scn,[
  ["mod_prop_ferry_schedule_board_v01",3.00,0.0,-0.92,1.27],
  ["mod_prop_street_lamp_v01",2.7,0.0,-2.07,2.03],
  ["mod_prop_utility_pole_wires_v01",17.7,0.0,-2.03,2.72],
  ["mod_prop_newsstand_kiosk_v01",17.2,0.0,-1.38,2.29],
  ["mod_prop_ebike_parked_v01",12.0,0.0,-1.14,1.12],
  ["mod_prop_ebike_parked_v02",16.0,0.0,-0.92,1.32],
  ["mod_prop_ebike_parked_v03",20.1,0.0,-1.13,2.02],
  ["mod_prop_shared_bikes_row_v01",9.61,0.0,-0.76,2.57],
  ["mod_clutter_traffic_cones_barrier_v01",4.52,0.0,-0.88,1.60],
  ["mod_clutter_fire_hydrant_v01",18.38,0.0,-0.78,0.31],
  ["mod_clutter_ac_outdoor_unit_v01",3.85,3.62,-1.73,0.83],
  ["mod_clutter_ac_outdoor_unit_v02",16.28,3.14,-1.69,0.56],
  ["mod_clutter_laundry_line_v01",1.44,2.89,-4.84,2.88],
  ["mod_clutter_laundry_line_v02",19.67,3.38,-2.10,1.89],
  ["mod_decal_street_number_plate_v01",17.39,2.74,-2.08,0.65],
  ["mod_decal_poster_flyers_v01",8.15,1.31,-1.30,0.58],
  ["mod_clutter_potted_plants_balcony_v01",14.4,2.74,-1.69,0.88],
  ["com_water_stone_embankment_v01",10.0,-0.86,4.16,9.22],
  ["com_foliage_reeds_cattail_v02",6.15,-0.38,4.18,1.02]
 ])
 var drain:=street_card(scn,"mod_decal_manhole_drain_v01",Vector3(13.5,0.011,0.74),1.02,"PavingDrain")
 drain.position.y=0.012
 drain.rotation.x=-PI*0.5
 # Market stores and working stalls fit between the apron, the bamboo rack and the stair.
 modern_props(scn,[
  ["mod_prop_market_stall_veg_v01",21.63,0.0,-1.19,1.95],
  ["mod_prop_market_stall_veg_v02",28.63,0.0,-1.02,1.87],
  ["mod_prop_market_stall_veg_v03",39.22,0.0,-0.97,1.71],
  ["mod_prop_pancake_modern_stall_v01",24.02,0.0,-1.04,1.79],
  ["mod_prop_pancake_modern_stall_v02",33.1,0.0,-1.05,1.32],
  ["mod_prop_pancake_modern_stall_v03",36.1,0.0,-1.13,1.65],
  ["mod_clutter_plastic_stools_v01",28.0,0.0,-0.74,0.23],
  ["mod_clutter_plastic_stools_v02",35.06,0.0,-0.76,0.28],
  ["mod_clutter_foam_boxes_crates_v01",40.03,0.0,-1.13,1.19],
  ["mod_clutter_gas_cylinder_stove_v01",26.96,0.0,-1.15,0.77],
  ["mod_clutter_gas_cylinder_stove_v02",37.24,0.0,-1.16,0.40],
  ["mod_clutter_cardboard_stack_v01",41.57,0.0,-1.16,0.88],
  ["mod_decal_shop_lightbox_v01",18.8,1.95,-2.04,0.27],
  ["mod_decal_shop_lightbox_v02",25.55,2.16,-1.48,0.30],
  ["mod_decal_shop_lightbox_v03",25.94,3.49,-1.61,1.35],
  ["mod_decal_shop_lightbox_v04",40.10,2.06,-1.34,0.31],
  ["mod_decal_string_bulbs_warm_v01",33.3,4.84,-0.78,5.44],
  ["mod_clutter_potted_plants_balcony_v02",36.23,4.53,-0.54,0.51],
  ["com_water_stone_embankment_v02",34.1,-0.94,4.15,8.31]
 ])
 # The space swept by the quest table from x=57.5 to 63.5 remains clear.
 modern_props(scn,[
  ["mod_prop_street_lamp_v02",71.25,0.0,-1.29,0.61],
  ["mod_prop_community_notice_board_v01",50.30,0.0,-1.05,1.75],
  ["mod_prop_vending_machine_v01",53.19,0.0,-1.27,0.77],
  ["mod_prop_dumpster_green_v01",69.62,0.0,-1.49,1.64],
  ["mod_decal_electric_meter_box_v01",59.23,1.25,-1.86,0.47],
  ["mod_clutter_potted_plants_balcony_v03",58.23,3.97,-0.63,0.45],
  ["mod_prop_folding_long_table_v01",67.03,0.0,-1.28,2.45],
  ["mod_clutter_portable_lamp_stand_v01",65.73,0.0,-1.09,0.44],
  ["mod_clutter_folding_chair_fishing_v01",72.47,0.0,-1.05,0.79],
  ["com_foliage_shrub_flower_v01",73.9,0.0,-4.66,2.35],
  ["com_foliage_banyan_camphor_v02",97.5,0.0,-5.84,6.25],
  ["com_water_stone_embankment_v03",89.5,-0.88,4.16,8.55],
  ["com_water_lily_pads_lotus_v01",91.23,-0.385,5.35,2.42]
 ])

func build_ferry_deck() -> void:
 # 1 dense cinematic screen (860 design units = 21.5m): ferry deck + 3-layer glowing river parallax
 var map=level("ferry_deck",860.0);var scn=map.get_node("Scenery");var anc=map.get_node("Landmarks");var act=map.get_node("Actors")
 # 3-layer seamless river night parallax backdrop
 for bx in [-10.0,10.0,30.0]:
  CosartKit.card(scn,"FarShore_%d"%int(bx+20),"env_02_ferry_deck_bg","far_shore_lights",Vector3(bx,1.6,-16.0),Color("d6dce2"),1.05,1.3,false)
  CosartKit.card(scn,"BridgeLights_%d"%int(bx+20),"env_02_ferry_deck_bg","concrete_bridge_lights",Vector3(bx,2.2,-10.0),Color("dfe2e6"),1.05,1.5,false)
  CosartKit.card(scn,"RiverGlints_%d"%int(bx+20),"env_02_ferry_deck_bg","river_gold_glints",Vector3(bx,-0.35,-4.5),Color("f4d8a2"),1.05,1.4,false)
 # Fitted deck surfaces preserve the previous deck level and the three authored parallax strips.
 var hull=node_at(scn,"DeckForeground",Vector3(10.75,0,0))
 modern_arch.vessel_hull(hull)
 var wheelhouse=node_at(scn,"Wheelhouse",Vector3(4.55,0,-1.38))
 street_card(wheelhouse,"mod_ferry_wheelhouse_ext_v01",Vector3.ZERO,4.58,"PaintedWheelhouse")
 modern_arch.ferry_cabin(wheelhouse,4.26,2.70,2.37,true)
 var cabin=node_at(scn,"PassengerCabin",Vector3(12.82,0,-2.16))
 street_card(cabin,"mod_ferry_cabin_wall_windows_v01",Vector3.ZERO,8.20,"PaintedCabinSide")
 modern_arch.ferry_cabin(cabin,8.13,2.80,1.98,false)
 street_card(scn,"mod_ferry_deck_railing_seg_v01",Vector3(19.34,0.0,-0.95),3.32,"SternRailTrim")
 street_card(scn,"mod_prop_ferry_wooden_bench_v01",Vector3(9.79,0,-1.19),2.51,"FerryBench")
 street_card(scn,"mod_clutter_lifebuoy_orange_v01",Vector3(15.85,1.26,-2.02),0.50,"CabinRing")
 for at:float in [1.45,5.84,16.4,20.0]:
  street_card(scn,"mod_prop_ferry_tire_fender_v01",Vector3(at,-0.84,2.29),0.49)
 street_card(scn,"mod_far_city_skyline_v03",Vector3(10.0,0.93,-23.0),47.0,"DistantShoreCity",Color(0.46,0.55,0.63,0.72))
 street_card(scn,"com_sky_cloud_wisps_v03",Vector3(9.0,6.5,-30.0),29.0,"FerryCloudRibbon",Color(0.45,0.54,0.64,0.48))
 CosartKit.add_point_light(scn,"CabinWarmLight",Vector3(4.5,2.4,0.8),Color("ffbd70"),2.0,9.0,false)
 CosartKit.add_point_light(scn,"SternDeckLight",Vector3(15.5,2.6,0.8),Color("ffd096"),1.8,9.0,false)
 CosartKit.npc(act,"AchengDeck","chr_b03_acheng","hold_helm",Vector3(4.5,0.0,0.08),"阿诚",2.10,false)
 CosartKit.npc(scn,"DeckElder","chr_npc_citizens","modern_waiting_patient_idle",Vector3(9.8,0.0,-0.10),"",2.05,false)
 CosartKit.npc(scn,"DeckCommuter","chr_npc_citizens","modern_commuter_idle_dye_02",Vector3(11.8,0.0,-0.10),"",2.08,true)
 CosartKit.npc(act,"XiaoZhouDeck","chr_b06_xiaozhou","wave_paper_boat",Vector3(16.2,0.0,0.08),"小舟",1.85,true)
 CosartKit.npc(scn,"SchoolKid","chr_npc_citizens","modern_schoolchild_idle",Vector3(17.6,0.0,-0.10),"",1.82,true)
 mark(anc,"entry",360,"","","","entry",true)
 save_scene(map,"res://scenes/modern/ferry_deck.tscn");map.queue_free()

func build_future() -> void:
 # 4.5 dense screens (4320 design units = 108m): 1F waterfront + 2F smart street + 3F glass skybridge + 2 glass elevators + 5 glowing lantern modules
 var map=level("future",4320.0);var scn=map.get_node("Scenery");var anc=map.get_node("Landmarks");var act=map.get_node("Actors")
 backgrounds(scn,4320.0)
 city(scn,Vector3(53,5.35,-37.0),Vector2(180,12),Color("3d5464"),0.98,0.41,93.0)
 city(scn,Vector3(50,4.0,-20.5),Vector2(146,8.6),Color("314858"),0.66,0.52,374.0)

 # Playable decks and lift doors retain the original floor heights and x datums.
 var street=node_at(scn,"ElevatedDeck2F",Vector3(42.65,3.85,0.0))
 future_arch.street_deck(street)
 dress_future_west(scn)
 for i in 4:
  var x:=21.0+(i+0.5)*15.445
  var bridge=node_at(scn,"SkybridgeSpan%d"%(i+1),Vector3(x,7.35,0))
  var panel:="fut_3f_skybridge_truss_v01" if i%2==0 else "fut_3f_skybridge_truss_v02"
  street_card(bridge,panel,Vector3(0,0.03,-3.44),15.23,"PaintedTruss",Color("bbc7bc"),0.79)
  future_arch.skybridge(bridge,15.448,i in [1,2])
 var green=node_at(scn,"RoofGreenhouse",Vector3(47.0,9.89,-3.89))
 street_card(green,"fut_3f_rooftop_greenhouse_v01",Vector3.ZERO,5.82,"GreenhouseElevation")
 future_arch.greenhouse(green,5.73)
 var solar=node_at(scn,"RoofWindSolarCanopy",Vector3(57.78,9.89,-4.11))
 street_card(solar,"fut_3f_wind_solar_canopy_v01",Vector3.ZERO,5.65,"SolarElevation")
 future_arch.public_canopy(solar,5.60,2.77,2.42,true)

 for ex:float in [22.0,82.0]:
  var tag:="West" if ex<50.0 else "East"
  var frame=node_at(scn,tag+"ElevShaft",Vector3(ex,0.0,-1.56))
  street_card(frame,"fut_1f_elevator_shaft_glass_v01",Vector3(0,0.0,-2.25),2.58,
   "PrintedRearGlazing",Color("b2c7c0"),3.09)
  future_arch.shaft(frame)
  var car:=CosartKit.card(scn,tag+"ElevCabin","env_03_future_elevators","cabin",
   Vector3(ex,3.85,-1.35),Color("dce6ea"))
  CosartKit.card(scn,tag+"ElevCabinGlass","env_03_future_elevators","cabin_glass",
   Vector3(ex,3.85,-1.30),Color(0.84,0.96,1.0,0.48),1.0,1.0,false,true)
  var cabin_structure=node_at(car,"CabinVolume",Vector3(0,3.85-car.position.y,-0.07))
  future_arch.cabin_volume(cabin_structure)
  CosartKit.add_point_light(scn,tag+"ElevLight",Vector3(ex,5.2,0.3),Color("9fdae5"),1.38,7.2,false).light_volumetric_fog_energy=0.60
 CosartKit.add_point_light(scn,"SkybridgeGlow",Vector3(52.0,8.92,-0.25),Color("b5dbe7"),1.32,13.0,false).light_volumetric_fog_energy=0.60

 var wu=node_at(scn,"FutureStreet2F_11",Vector3(12.96,3.85,-1.75))
 street_card(wu,"fut_2f_wu_pancake_hub_v01",Vector3.ZERO,5.43,"WuPaintedElevation",Color("ded5bf"),0.58)
 future_arch.commercial_shell(wu,5.44,3.07,3.33,true)
 var pantry=node_at(scn,"MealWallBay",Vector3(4.84,3.85,-1.79))
 street_card(pantry,"fut_prop_smart_meal_wall_ext_v01",Vector3(0,0,0.09),3.24,"PantryElevation")
 future_arch.commercial_shell(pantry,3.36,2.94,2.70,true)
 var workshop=node_at(scn,"FutureLanternWorkshop2F",Vector3(42.5,3.85,-1.96))
 street_card(workshop,"fut_2f_community_co_living_v01",Vector3.ZERO,13.70,"LanternWorkshopElevation",Color("d7dbc9"))
 future_arch.commercial_shell(workshop,13.76,2.96,3.43,true)
 var shared=node_at(scn,"EastSharedCommunity2F",Vector3(62.22,3.85,-1.93))
 street_card(shared,"fut_2f_community_co_living_v02",Vector3.ZERO,13.05,"SharedHousingElevation",Color("d4dacc"),0.78)
 future_arch.commercial_shell(shared,13.10,3.07,3.39,true)
 var corridor=node_at(scn,"AccessibleSharedCorridor",Vector3(54.47,3.85,-0.71))
 street_card(corridor,"fut_2f_accessible_ramp_corridor_v01",Vector3(0,0,-0.055),9.44,"CorridorGlazing",
  Color("b4c8c1"),0.68)
 future_arch.corridor_detail(corridor,9.31)
 var gallery_back=node_at(scn,"SharedGalleryBack",Vector3(53.18,3.85,-2.26))
 future_arch.gallery_back(gallery_back,7.56)
 for x:float in [50.20,54.90]:
  street_card(scn,"fut_prop_vertical_garden_wall_v02",Vector3(x,3.85,-2.13),0.76,"GalleryGreenWall")
  var gallery_light:=CosartKit.add_point_light(scn,"GalleryWarmWash",Vector3(x,5.87,-1.98),Color("f4c78a"),0.82,4.3,false)
  gallery_light.light_volumetric_fog_energy=0.13
 for x:float in [43.6,47.14,51.4,55.4,60.0,63.0]:
  street_card(scn,"fut_clutter_hydroponic_pot_v01",Vector3(x,7.58,-1.15),0.56,"BridgePlanting")
 var console=node_at(scn,"FutureControlHub2F",Vector3(76.32,3.85,-1.17))
 street_card(console,"fut_2f_console_deck_canopy_v01",Vector3(0,0,-0.03),6.48,"ConsoleCanopyElevation",
  Color("d3ddd1"),0.76)
 future_arch.public_canopy(console,6.40,3.15,2.30,false)
 var workshop_bracket=node_at(scn,"WorkshopSignHanger",Vector3(42.8,6.46,-0.68))
 future_arch.hanging_bracket(workshop_bracket)
 CityDressing.future_holo_sign(scn,"LampWorkshopSign",Vector3(42.8,6.46,-0.655),Vector2(3.2,0.78),"河湾灯船工坊","市民共创 · 船灯装配",Color("88e4f5"))
 CosartKit.add_point_light(scn,"ControlHubPractical",Vector3(74.0,6.05,0.45),Color("9ee4f2"),1.75,7.5,false)
 var meal_glass:=CosartKit.card(scn,"SmartMealGlass","prop_03_smart_meal_wall","locker_glass",
  Vector3(8.5,3.85,-1.05),Color(0.78,0.92,0.98,0.45),0.38,1.0,false,true)
 var size:Vector2=(meal_glass.mesh as QuadMesh).size
 var pickup=node_at(scn,"SmartMealFrame",Vector3(8.5,3.85,-1.14))
 future_arch.pickup_frame(pickup,size.x-0.035,size.y-0.018)
 street_card(scn,"fut_prop_shared_long_table_eco_v02",Vector3(16.66,3.85,-1.34),2.20,"WuSharedBenchTable")
 CityDressing.batch2_prop(scn,"FutureMealCart","future_meal_delivery_cart",Vector3(19.09,3.85,-1.59),0.25,false,1.05)
 var kitchen_light:=CosartKit.add_point_light(scn,"WuAmberKitchen",Vector3(12.7,5.3,-1.23),Color("f9bd7b"),1.72,4.9,false)
 kitchen_light.light_volumetric_fog_energy=0.12
 var wu_eave:=CosartKit.add_point_light(scn,"WuTimberBounce",Vector3(11.82,4.78,-0.66),Color("f4bd87"),0.75,3.1,false)
 wu_eave.light_volumetric_fog_energy=0.07
 CityDressing.batch2_prop(scn,"FutureMicroPod","future_shared_micro_pod",Vector3(56.5,3.85,-0.68),0.38,false,1.6)
 # Use the deck datum and the lossless sprite's visible sole when rebaking.
 CosartKit.npc(act,"LaoWu","chr_c01_laowu","cook_flatbread",Vector3(12.2,street.position.y,0.08),"老吴",2.10,false)
 for idx in range(3):
  var px:=34.0+idx*16.0
  CosartKit.card(scn,"LightPole_%d"%(idx+1),"prop_03_light_poles","light_pole_0%d"%(idx+1),Vector3(px,3.85,-0.85),Color("dce2e4"),0.42,2.0,false)
  CosartKit.add_point_light(scn,"PoleGlow_%d"%(idx+1),Vector3(px,6.4,0.3),Color("ffe0aa"),1.9,10.0,false)
 CosartKit.npc(act,"ZhouZhou2F","chr_c04_zhouzhou","inspect_console",Vector3(76.0,3.85,0.08),"周舟",2.10,true)
 street_card(scn,"fut_prop_public_console_desk_v01",Vector3(75.02,3.85,-0.72),1.88,"ConsoleWorkbench")
 CosartKit.npc(scn,"Delegate","chr_npc_citizens","future_district_delegate_idle",Vector3(73.2,3.82,-0.55),"",2.08,false)

 # 1F Waterfront Heritage & Lantern Bay (y = 0.0m)
 # Quiet Zone (x = 26..42m)
 CosartKit.card(scn,"WindbreakWall","env_03_future_waterfront_1f","windbreak_stone_wall",Vector3(34.0,0.0,-1.45),Color("c6ccc8"))
 CosartKit.card(scn,"QuietBench","prop_03_speaker_crates","bench",Vector3(31.5,0.0,-0.65),Color("d2cec4"),0.38)
 CosartKit.card(scn,"QuietSpeaker","prop_03_speaker_crates","speaker_side",Vector3(35.0,0.0,-0.65),Color("c8d0d4"),0.38)
 CosartKit.card(scn,"QuietCrates","prop_03_speaker_crates","material_crates",Vector3(37.2,0.0,-0.75),Color("ccc8be"),0.38)
 for x in [9.0,22.0,44.6,56.6]:
  CosartKit.card(scn,"SegmentedStoneWall","env_03_future_waterfront_1f","windbreak_stone_wall",Vector3(x,0.0,-3.0),Color("809396"),0.59,0.7,false)
 for x in [12.5,46.5,60.5]:
  CosartKit.card(scn,"EcoPlanterTree_%d"%int(x),"art_gap_batch1","future_eco_planter_tree",Vector3(x,0.0,-1.85),Color("c4d2ce"),0.56,0.0,true)
 for tx in [17.5,57.5,85.5]:
  CosartKit.card(scn,"FutureEcoCanopy_%d"%int(tx),"art_gap_batch3","future_vertical_eco_tree_canopy",Vector3(tx,0.0,-2.85),Color("b8d0ce"),0.42,1.5,false)
 CityDressing.batch2_prop(scn,"FutureEcoBench","future_eco_bench",Vector3(28.5,0.0,-0.68),0.36,false,1.6)
 CityDressing.batch2_prop(scn,"FutureWindbreak","future_glass_windbreak",Vector3(38.2,0.0,-0.78),0.40,false,1.4)
 CosartKit.card(scn,"FutureWindbreakGlass","art_gap_batch2","future_glass_windbreak_glass",Vector3(38.2,0.0,-0.77),Color(1.0,1.0,1.0,1.0),0.40,0.0,false,true)
 CityDressing.batch2_prop(scn,"FutureRecycleKiosk","future_recycling_kiosk",Vector3(63.2,0.0,-0.88),0.38,false,1.6)
 for bx in [48.0,78.5]:
  CityDressing.batch2_prop(scn,"FutureWaterBuoy_%d"%int(bx),"future_water_quality_buoy",Vector3(bx,-0.38,4.95),0.20,false,1.8)
 CosartKit.npc(act,"ZhengBo","chr_c02_zhengbo","sit_on_bench",Vector3(31.5,0.0,0.08),"郑伯",2.05,false)
 CosartKit.npc(scn,"ChubbyDog","chr_animal_dog_bird","dog_idle",Vector3(39.0,0.0,0.08),"",1.45,true)
 CosartKit.add_point_light(scn,"QuietZoneWarm",Vector3(32.5,2.4,0.3),Color("ffd39a"),1.7,9.0,false)

 # Trial Pool (x = 46..60m)
 CosartKit.card(scn,"TrialPoolRim","env_03_future_waterfront_1f","trial_pool_rim",Vector3(52.0,0.0,0.75),Color("c4ccd0"),1.0,1.0,false)
 CosartKit.npc(act,"XiaoMan","chr_c03_xiaoman","wrap_waterproof_tape",Vector3(51.5,0.0,0.08),"小满",1.92,false)

 # Historic Watergate Ruin & Illuminated Fish-Lantern Museum Cabinet (x = 64..78m)
 var ruin:=modern_arch.ruin(scn,Vector3(67.5,0.0,-2.90))
 ruin.name="FutureWatergateRuin"
 var wash=node_at(ruin,"ReversibleWashLights")
 future_arch.exhibit_wash(wash)
 var historic_level=node_at(scn,"FutureWaterlineMark",Vector3(69.7,0.58,-1.46))
 CosartKit.card(historic_level,"HistoricEngraving","env_03_future_waterfront_1f","historic_waterline_mark",
  Vector3(0.60,-0.125,-0.985),Color("dfd2ae"),0.54,1.0,false)
 street_card(historic_level,"fut_decal_water_level_led_strip_v01",Vector3(0.66,-0.24,-0.967),
  0.91,"WaterLevelScale",Color("d8e4d2"))
 var museum=node_at(scn,"RiverMuseumPavilion",Vector3(75.57,0,-2.23))
 street_card(museum,"fut_1f_museum_pavilion_facade_v01",Vector3(0,0,0.022),
  7.05,"MuseumPaintedGlazing",Color("d4cdb7"),1.33)
 future_arch.commercial_shell(museum,7.12,3.18,3.38,true)
 var archive_mount=node_at(scn,"CabinetEnamelBacking",Vector3(74.5,3.1,-0.945))
 future_arch.exhibit_sign_mount(archive_mount)
 street_card(scn,"fut_prop_museum_display_case_v01",Vector3(72.05,0,-1.18),1.18,"VerticalConservationCase")
 street_card(scn,"fut_prop_museum_display_case_v02",Vector3(77.53,0,-1.26),2.24,"HorizontalConservationCase")
 CosartKit.card(scn,"MuseumCabinet","prop_03_museum_cabinet","cabinet_frame",Vector3(74.5,0.0,-0.95),Color("d4dce0"),0.42)
 CosartKit.card(scn,"RestoredFish","prop_03_museum_cabinet","restored_fish_lantern",Vector3(74.5,1.25,-0.90),Color("fce6b4"),0.42,2.6,false)
 CosartKit.card(scn,"MuseumGlass","prop_03_museum_cabinet","cabinet_glass",Vector3(74.5,0.0,-0.86),Color(0.76,0.92,0.98,0.42),0.42,1.0,false,true)
 CosartKit.add_point_light(scn,"CabinetSpotlight",Vector3(74.5,2.5,0.2),Color("ffe0a4"),2.2,8.5,true)
 var cabinet_fill:=CosartKit.add_point_light(scn,"CabinetWoodBounce",Vector3(74.48,1.10,-0.28),Color("ffd2a4"),0.66,2.65,false)
 cabinet_fill.light_volumetric_fog_energy=0.06

 # 5-Module Public Lantern Monument (all 5 with HDR _emission.png!) + Breaker Boxes + Kid Lamp (x = 87..105m)
 CosartKit.card(scn,"MonumentFish","env_03_future_lantern_monument","module_01_fish",Vector3(90.0,0.2,-1.65),Color("e8dec8"),0.88,2.4,false)
 CosartKit.card(scn,"MonumentWave","env_03_future_lantern_monument","module_02_wave",Vector3(95.5,0.2,-1.65),Color("e8dec8"),0.88,2.4,false)
 CosartKit.card(scn,"MonumentDiamond","env_03_future_lantern_monument","module_03_diamond",Vector3(99.5,0.2,-1.65),Color("e8dec8"),0.88,2.4,false)
 CosartKit.card(scn,"MonumentRib","env_03_future_lantern_monument","module_04_rib",Vector3(102.5,0.2,-1.65),Color("e8dec8"),0.82,2.4,false)
 CosartKit.card(scn,"MonumentTail","env_03_future_lantern_monument","module_05_tail",Vector3(105.5,0.2,-1.65),Color("e8dec8"),0.82,2.4,false)
 CosartKit.card(scn,"BreakerBox","prop_03_breaker_boxes","breaker_on",Vector3(87.5,0.0,-0.75),Color("ccd4d8"),0.38)
 CosartKit.card(scn,"KidTemplateLamp","prop_03_kid_template_lamp","lamp_template",Vector3(93.0,0.0,-0.55),Color("e8e2d2"),0.38,1.8,false)
 CosartKit.npc(scn,"LanternKid","chr_npc_citizens","future_lantern_child_idle",Vector3(94.2,0.0,0.08),"",1.82,true)
 CosartKit.npc(act,"ZhouZhou1F","chr_c04_zhouzhou","talk_at_rail",Vector3(98.5,0.0,0.08),"周舟",2.10,true)
 for index in range(5):
  var slot_x:float=[90.0,95.5,99.5,102.5,105.5][index]
  var pedestal=node_at(scn,"MonumentFoot%d"%(index+1),Vector3(slot_x,0,-1.65))
  future_arch.circuit_station(pedestal,index>=3)
  add_circuit_number(pedestal,index+1)
  CosartKit.card(scn,"Circuit%d"%(index+1),"prop_03_breaker_boxes","breaker_on",Vector3(slot_x-1.23,0.0,-0.42),Color("a4b0b3"),0.25,0.7,false)
  if index>=3:
   CosartKit.card(scn,"EmptySlot%d"%(index+1),"env_03_future_lantern_monument","empty_slot",Vector3(slot_x,0.17,-1.65),Color("a5afae"),0.80,0.7,false).hide()
   var spark:=CosartKit.card(scn,"Fault%d"%(index+1),"env_03_future_lantern_monument","spark_01",
    Vector3(slot_x-1.23,0.78,-0.32),Color("a5dfff"),0.58,2.0,false)
   spark.hide()
   var fault_fill:=CosartKit.add_point_light(spark,"FaultPulse",Vector3(0,-0.15,0.26),Color("8bd9ff"),1.80,2.18,false)
   fault_fill.light_volumetric_fog_energy=0.17
   CityDressing.pixel_halo(spark,"FaultBloom",Vector3(0,-0.10,0.07),"halo_teal",1.02,0.30)
 CosartKit.card(scn,"HistoricPlaque","env_02_modern_watergate","heritage_plaque",Vector3(71.2,0.0,-0.55),Color("d2d5cd"),0.52,0.8,false)
 CosartKit.add_point_light(scn,"MonumentGlow1",Vector3(92.0,2.8,0.5),Color("ffca7c"),2.4,12.0,false)
 CosartKit.add_point_light(scn,"MonumentGlow2",Vector3(101.0,2.8,0.5),Color("8adcf0"),2.0,12.0,false)

 dress_future_waterfront(scn)
 dress_future_lantern_bay(scn)

 # The same river valley and the softer eco-city skyline sit in separate depth layers.
 CityDressing.far_mountains(scn,"FutureFarMtn","future_far_mountains",54.0,0.2,-36.0,122.0,Color("9ab8c8"))
 CityDressing.future_tower_cluster(scn,"FutureTower_16",16.0,-16.8,0.96,false)
 CosartKit.card(scn,"FutureEcoTowersB","art_gap_batch1","future_eco_towers_b",Vector3(46.0,-0.4,-18.0),Color("b2ccd8"),1.05,1.4,false)
 CityDressing.future_tower_cluster(scn,"FutureTower_72",72.0,-17.2,0.98,true)
 for px in [34.0,50.0,66.0]:
  CityDressing.pixel_halo(scn,"FutHalo_%d"%int(px),Vector3(px,6.25,-0.75),"halo_teal",2.0,0.72)
 # Grazing cyan & warm-gold focused Hero SpotLight3D god rays + fill pools along 1F waterfront
 CosartKit.add_point_light(scn,"FutCyanPoolWest",Vector3(22.0,2.75,0.55),Color("8ce4f8"),1.45,8.0,false)
 CosartKit.add_point_light(scn,"FutCyanPoolMid",Vector3(52.0,2.75,0.55),Color("8ce4f8"),1.40,8.2,false)
 CosartKit.add_point_light(scn,"FutRuinWarm",Vector3(67.5,2.55,0.65),Color("ffd292"),1.65,7.8,false)
 CosartKit.add_point_light(scn,"FutCyanPoolEast",Vector3(82.0,2.75,0.55),Color("8ce4f8"),1.45,8.0,false)
 CosartKit.add_hero_spot(scn,"HeroSpotWestLift",Vector3(22.0,6.8,0.35),Color("7ce6ff"),4.4,11.0,38.0,5.0,true)
 CosartKit.add_hero_spot(scn,"HeroSpotQuiet",Vector3(34.0,5.2,0.45),Color("ffd08e"),3.8,9.5,42.0,4.4,true)
 CosartKit.add_hero_spot(scn,"HeroSpotMuseum",Vector3(74.5,4.8,0.35),Color("ffe0a0"),4.8,9.5,38.0,5.2,true)
 CosartKit.add_hero_spot(scn,"HeroSpotEastLift",Vector3(82.0,6.8,0.35),Color("7ce6ff"),4.4,11.0,38.0,5.0,true)
 for fc in [[22.0,3.5,-0.35,2.6,3.5,Color(0.54,0.88,0.98,0.11)],[34.0,3.5,-0.35,3.4,3.5,Color(0.54,0.88,0.98,0.10)],[74.5,3.5,-0.45,3.2,3.5,Color(1.0,0.82,0.50,0.14)],[82.0,3.5,-0.35,2.6,3.5,Color(0.54,0.88,0.98,0.11)]]:
  CityDressing.volumetric_light_cone(scn,"FutCone_%d"%int(fc[0]),Vector3(fc[0],fc[1],fc[2]),fc[3],fc[4],fc[5])
 CosartKit.add_point_light(scn,"ArchiveRecessGlow",Vector3(74.3,2.85,0.45),Color("ffd99d"),1.65,5.8,false)
 # Elevated skybridge & 2F architectural LED strips
 CityDressing.skybridge_led_strip(scn,"LedStrip2F",3.0,62.1,3.58,-0.16,Color("ded2ae"))
 CityDressing.skybridge_led_strip(scn,"LedStrip2FEast",72.82,82.0,3.58,-0.16,Color("ded2ae"))
 CityDressing.skybridge_led_strip(scn,"LedStrip3F",22.0,82.0,7.08,0.54,Color("84e0f0"))
 # Crisp holographic signage across 1F, 2F & 3F (mounted in sharp DOF focal plane)
 CityDressing.future_holo_sign(scn,"HoloLaoWu",Vector3(12.96,6.78,-1.15),Vector2(3.3,0.82),"老吴麦饼","30秒速取 · 手作老面",Color("f5cc82"))
 CityDressing.future_holo_sign(scn,"HoloWestLift",Vector3(22.0,2.95,-0.52),Vector2(1.95,0.72),"西光梯","1F · 2F · 3F",Color("88e4f5"))
 CityDressing.future_holo_sign(scn,"HoloQuietZone",Vector3(34.0,2.12,-0.62),Vector2(2.4,0.72),"静水背风区","低噪休憩 · 60% 降噪",Color("88e4f5"))
 CityDressing.future_holo_sign(scn,"HoloSkybridge",Vector3(52.0,9.25,-0.53),Vector2(3.4,0.78),"河湾观景天桥 · 3F","全景俯瞰永昌河湾",Color("88e4f5"))
 CityDressing.modern_lightbox(scn,"CabinetEnamel",Vector3(74.5,3.10,-0.80),Vector2(4.35,0.53),"明代鱼灯复原展",Color("d7c8a2"),Color("33372e"),0.18,48)
 CityDressing.future_holo_sign(scn,"HoloConsole",Vector3(75.05,6.36,-0.53),Vector2(4.28,0.76),"河湾灯景调试中枢","19:00 共创亮灯",Color("88e4f5"))
 CityDressing.future_holo_sign(scn,"HoloEastLift",Vector3(82.0,2.95,-0.52),Vector2(1.95,0.72),"东光梯","1F · 2F · 3F",Color("88e4f5"))
 var f_life:=Node3D.new();f_life.name="CityLife";f_life.set_script(CityLifeScript);map.add_child(f_life)
 CityDressing.street_job(act.get_node("LaoWu"),"chr_c01_laowu",["cook_flatbread","greet_with_tray","inspect_kitchen_screen"])
 CityDressing.street_job(act.get_node("ZhouZhou2F"),"chr_c04_zhouzhou",["inspect_console","pass_terminal","idle"])
 CityDressing.add_ambient_walker(f_life,"ArchiveVisitor","future_night_maintainer_idle","future_night_maintainer_move",70.0,77.3,0.0,0.83,0.59,0.91,2.03)
 # Gliding future elevated light-rail train in mid-background (terminates cleanly at East Tower, never floats over monument!)
 var rail_track:=CityDressing._box(scn,"LightRailTrack",Vector3(40.0,10.2,-11.5),Vector3(82.0,0.22,0.5),Color("293b46"),0.5)
 var train:=Node3D.new();train.name="FutureLightRail";train.position=Vector3(10.0,10.65,-11.3);f_life.add_child(train)
 CityDressing._box(train,"TrainBody",Vector3.ZERO,Vector3(9.5,0.75,0.5),Color("354c59"),0.35)
 for row in [[-3.93,0.80,false],[-2.52,1.44,true],[-0.81,1.30,false],[0.95,1.48,false],[2.66,1.28,true],[4.02,0.74,false]]:
  var window_color:=Color("c8ac84") if row[2] else Color("91bbc3")
  var pane:=CityDressing._box(train,"TrainWindow",Vector3(row[0],0.06,0.27),
   Vector3(row[1],0.20,0.04),window_color,0.42)
  # Use bounded unshaded color so the windows remain readable through depth of field.
  (pane.material_override as StandardMaterial3D).shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 train.set_meta("glider",true);train.set_meta("min_x",-12.0);train.set_meta("max_x",120.0);train.set_meta("speed",9.5);train.set_meta("bob_amp",0.0);train.set_meta("phase",0.4)
 # Gentle glowing eco-lantern boats drifting on the river (Batch 3 hero boats!)
 for bi in range(3):
  var lboat:=Node3D.new();lboat.name="GlowBoat_%d"%bi;lboat.position=Vector3(24.0+bi*28.0,-0.40,5.3+bi*0.60);f_life.add_child(lboat)
  var hull:=CosartKit.card(lboat,"Hull","art_gap_batch3","future_eco_lantern_boat",Vector3.ZERO,Color("e0e8ea"),0.30,1.9,false)
  if hull:
   CosartKit.add_point_light(lboat,"BoatLantern",Vector3(0,0.28,0.12),Color("ffca70"),0.45,2.2,false)
  lboat.set_meta("glider",true);lboat.set_meta("min_x",6.0);lboat.set_meta("max_x",104.0);lboat.set_meta("speed",1.35+bi*0.25);lboat.set_meta("bob_amp",0.04);lboat.set_meta("phase",float(bi)*1.7)
 for mx in [18.0,52.0,86.0]:
  CityDressing.water_mist_strip(f_life,"FutMist_%d"%int(mx),"water_mist_0",Vector3(mx,0.45,3.5),32.0,0.44)
 # Strolling future citizens across 1F, 2F & 3F
 CityDressing.add_ambient_walker(f_life,"FutWalk1F_A","future_night_maintainer_idle_dye_02","future_night_maintainer_move_dye_02",10.0,26.0,0.0,-0.45,0.85,0.5,2.06)
 CityDressing.add_ambient_walker(f_life,"FutWalk1F_B","future_lantern_child_idle_dye_02","future_lantern_child_move_dye_02",43.0,62.0,0.0,-0.45,1.02,1.6,1.82)
 CityDressing.add_ambient_walker(f_life,"FutWalk2F_A","future_district_delegate_idle_dye_02","future_district_delegate_move_dye_02",24.0,45.0,3.85,-0.35,0.82,0.9,2.06)
 CityDressing.add_ambient_walker(f_life,"FutWalk2F_B","future_night_maintainer_idle_dye_03","future_night_maintainer_move_dye_03",48.0,66.0,3.85,-0.35,0.88,2.1,2.06)
 CityDressing.add_ambient_walker(f_life,"FutWalk3F_A","future_district_delegate_idle_dye_03","future_district_delegate_move_dye_03",28.0,55.0,7.35,-0.55,0.78,0.4,2.04)
 CityDressing.add_ambient_walker(f_life,"FutWalk3F_B","future_lantern_child_idle_dye_03","future_lantern_child_move_dye_03",56.0,78.0,7.35,-0.55,0.95,1.9,1.82)
 CityDressing.add_sky_bird(f_life,"FutBird1",0.0,108.0,11.2,-4.5,3.8,0.8)

 mark(anc,"entry",1200,"","","","entry",true)

 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res:"+"//scenes/future"))
 save_scene(map,"res://scenes/future/future.tscn");map.queue_free()

func dress_future_waterfront(scn:Node3D) -> void:
 street_card(scn,"fut_far_eco_city_skyline_v01",Vector3(12.0,0.26,-26.8),38.0,"WestEcoSkyline",
  Color(0.51,0.64,0.68,0.74))
 street_card(scn,"fut_far_eco_city_skyline_v02",Vector3(52.0,0.20,-27.5),46.0,"CentralEcoSkyline",
  Color(0.53,0.66,0.72,0.73))
 street_card(scn,"fut_far_eco_city_skyline_v03",Vector3(92.0,0.34,-26.8),40.0,"EastEcoSkyline",
  Color(0.52,0.64,0.68,0.75))
 street_card(scn,"com_sky_distant_hills_v02",Vector3(53.0,0.0,-42.0),80.0,"RiverValleyHills",
  Color(0.49,0.63,0.68,0.78))
 street_card(scn,"com_sky_cloud_wisps_v02",Vector3(20.0,12.0,-46.0),42.0,"WestCloudBank",
  Color(0.76,0.80,0.76,0.38))
 street_card(scn,"com_sky_cloud_wisps_v03",Vector3(79.0,12.5,-43.0),37.0,"EastCloudBank",
  Color(0.57,0.69,0.76,0.47))
 for x:float in [29.0,72.25]:
  var steps=node_at(scn,"WaterfrontDeckSteps",Vector3(x,-0.075,4.05))
  future_arch.waterfront_steps(steps,6.36,4)
  street_card(steps,"fut_1f_waterfront_stepped_deck_v01",Vector3(0,-0.55,1.63),6.28,
   "DeckEdgeTrim",Color("bacabc"),0.56)
 var launch=node_at(scn,"TrialBayLaunch",Vector3(54.5,-0.15,4.36))
 future_arch.waterfront_steps(launch,4.03,2)
 street_card(launch,"fut_prop_rc_boat_launch_dock_v01",Vector3(0,-0.22,0.73),3.94,"LaunchFender")
 street_card(scn,"com_water_stone_embankment_v02",Vector3(96.27,-0.69,5.12),11.60,
  "LowRiverWallStoneInset",Color("acb6b1"),0.26)
 # Set the tactile flooring flush to the legacy walk surface without placing a barrier.
 for x:float in [19.4,47.17,81.1]:
  var guide:=street_card(scn,"fut_decal_floor_tactile_guide_v01",Vector3(x,0.01,0.59),1.03,"TactileGuide")
  guide.position.y=0.010
  guide.rotation.x=-PI*0.5

 modern_props(scn,[
  ["fut_prop_micro_mobility_dock_v01",9.55,0.0,-1.39,1.45],
  ["fut_prop_delivery_bot_parked_v01",15.0,0.0,-1.32,1.40],
  ["fut_prop_wayfinding_totem_v01",18.95,0.0,-0.94,0.43],
  ["fut_prop_smart_light_pole_v01",24.8,0.0,-1.38,0.61],
  ["fut_prop_planter_bench_curved_v01",26.86,0.0,-1.11,2.30],
  ["fut_prop_vertical_garden_wall_v01",28.35,0.0,-1.49,1.24],
  ["fut_decal_moss_concrete_seam_v01",32.53,0.07,-1.38,1.29],
  ["fut_clutter_directional_speaker_v01",38.78,0.0,-1.54,0.58],
  ["fut_prop_water_mist_arch_v01",42.74,0.0,-1.69,2.24],
  ["fut_prop_planter_bench_curved_v02",46.22,0.0,-1.24,2.11],
  ["fut_prop_smart_light_pole_v02",48.83,0.0,-1.29,0.83],
  ["fut_clutter_rc_light_boats_v01",51.64,-0.38,5.74,1.05],
  ["fut_clutter_rc_light_boats_v02",54.03,-0.40,6.48,0.98],
  ["fut_clutter_rc_light_boats_v03",57.13,-0.38,5.89,1.12],
  ["fut_prop_shared_long_table_eco_v01",58.54,0.0,-1.22,2.69],
  ["fut_prop_vertical_garden_wall_v02",60.45,0.0,-1.95,0.70],
  ["fut_prop_planter_bench_curved_v03",64.08,0.0,-1.32,1.61],
  ["fut_prop_smart_light_pole_v03",83.77,0.0,-1.29,1.85],
  ["fut_prop_breaker_cabinet_row_v01",87.12,0.01,-2.18,2.79],
  ["com_foliage_banyan_camphor_v02",85.1,0.0,-5.93,6.45],
  ["com_foliage_reeds_cattail_v02",50.46,-0.39,4.28,1.27],
  ["com_foliage_reeds_cattail_v03",96.2,-0.37,4.13,1.17],
  ["com_water_lily_pads_lotus_v01",58.6,-0.39,5.05,2.83],
  ["com_foliage_shrub_flower_v01",79.04,0.05,-1.88,2.46]
 ])

 modern_props(scn,[
  ["fut_decal_holo_fish_sign_v01",16.13,5.48,-1.31,0.96],
  ["fut_decal_holo_fish_sign_v02",39.02,5.73,-1.67,1.24],
  ["fut_decal_holo_fish_sign_v03",67.42,5.83,-1.61,1.09],
  ["fut_clutter_hydroponic_pot_v01",26.0,3.85,-1.15,0.83],
  ["fut_prop_shared_long_table_eco_v02",51.1,3.85,-1.34,2.21],
  ["fut_clutter_ergonomic_chairs_v01",49.96,3.85,-1.18,0.42],
  ["fut_clutter_water_drinking_fountain_v01",70.43,3.85,-1.27,0.78],
  ["fut_clutter_smart_recycle_bin_v01",71.52,3.85,-1.29,0.72],
  ["fut_clutter_modular_crates_v01",72.77,3.85,-1.40,0.52],
  ["fut_clutter_modular_crates_v02",74.27,3.85,-1.34,0.78],
  ["fut_clutter_maintenance_toolkit_v01",75.33,4.49,-0.66,0.44],
  ["fut_clutter_ergonomic_chairs_v02",78.09,3.85,-0.98,0.43],
  ["fut_clutter_hydroponic_pot_v02",79.37,3.85,-1.13,0.70]
 ])

func dress_future_west(scn:Node3D) -> void:
 var structure=node_at(scn,"WestWaterfrontColonnade")
 future_arch.west_colonnade(structure)
 var landing=node_at(scn,"WestWaterfrontSteps",Vector3(10.46,-0.088,4.04))
 future_arch.waterfront_steps(landing,14.5,4)
 for x:float in [4.02,9.11,14.03,18.91]:
  var light:=CosartKit.add_point_light(scn,"WestUndercroftWash",Vector3(x,2.51,-0.83),Color("eac195"),1.11,5.4,false)
  light.light_volumetric_fog_energy=0.10
 for x:float in [5.28,11.88,17.63]:
  var pool:=CosartKit.add_point_light(scn,"WestWalkPool",Vector3(x,0.79,0.76),Color("f1c086"),0.58,3.25,false)
  pool.light_volumetric_fog_energy=0.06
 street_card(scn,"fut_prop_vertical_garden_wall_v01",Vector3(3.45,3.86,-1.49),1.05,"WestReturnGreenWall")
 street_card(scn,"fut_prop_vertical_garden_wall_v02",Vector3(7.88,0.02,-3.61),0.96,"ColonnadeFernPanel")
 street_card(scn,"fut_prop_vertical_garden_wall_v01",Vector3(15.06,0.04,-3.79),1.29,"ColonnadeClimberPanel")
 street_card(scn,"fut_prop_planter_bench_curved_v03",Vector3(8.73,0,-1.58),2.55,"WestGardenSeat")
 street_card(scn,"fut_prop_shared_long_table_eco_v01",Vector3(16.63,0,-1.47),3.14,"ColonnadeSharedTable")
 for x:float in [17.28,4.08]:
  street_card(scn,"fut_clutter_hydroponic_pot_v02",Vector3(x,3.85,-1.18),0.64,"WuStreetPlanter")

func add_circuit_number(station:Node3D,index:int) -> void:
 var number:=Label3D.new()
 number.name="PanelNumber"
 number.position=Vector3(-1.22,0.177,1.356)
 number.modulate=Color("f3d2a0") if index>=4 else Color("d5eee1")
 number.outline_modulate=Color("17252a")
 number.outline_size=3
 CityDressing.fitted_text(number,"0%d"%index,Vector2(0.37,0.132))
 station.add_child(number)

func dress_future_lantern_bay(scn:Node3D) -> void:
 var loggia=node_at(scn,"LanternBayGardenLoggia",Vector3(96.77,0,-5.16))
 future_arch.riverside_loggia(loggia,20.76)
 for x:float in [89.28,96.74,104.03]:
  var steps=node_at(scn,"LanternBayStoneTreads",Vector3(x,-0.090,4.035))
  future_arch.waterfront_steps(steps,7.43,4,true)
 for x:float in [87.41,92.42,97.50,102.41,107.25]:
  var ground_light:=CosartKit.add_point_light(scn,"LanternBayEdgeWash",Vector3(x,0.42,3.62),Color("e2c39b"),0.56,2.80,false)
  ground_light.light_volumetric_fog_energy=0.06
 for x:float in [88.21,94.40,101.26,107.02]:
  var loggia_light:=CosartKit.add_point_light(scn,"GardenLoggiaWarmth",Vector3(x,2.76,-5.31),Color("fac78e"),1.08,5.25,false)
  loggia_light.light_volumetric_fog_energy=0.09
 for x:float in [90.36,97.02,105.86]:
  street_card(scn,"com_foliage_shrub_flower_v01",Vector3(x,0.12,-7.92),3.9,"LoggiaHedge",Color("a4b296"))
 street_card(scn,"com_foliage_banyan_camphor_v02",Vector3(89.15,0,-8.21),6.28,"LanternBayCamphorWest",Color("a5b6ab"))
 street_card(scn,"com_foliage_banyan_camphor_v01",Vector3(105.80,0,-8.39),6.35,"LanternBayCamphorEast",Color("9cb1af"))
 street_card(scn,"fut_prop_vertical_garden_wall_v01",Vector3(91.0,0.13,-5.73),1.24,"BayGardenScreenWest")
 street_card(scn,"fut_prop_vertical_garden_wall_v02",Vector3(102.77,0.12,-5.68),0.92,"BayGardenScreenEast")
 street_card(scn,"fut_prop_planter_bench_curved_v01",Vector3(94.59,0.09,-4.72),3.64,"BayCurvedPlanterWest")
 street_card(scn,"fut_prop_planter_bench_curved_v03",Vector3(106.02,0.08,-4.78),2.57,"BayCurvedPlanterEast")
 street_card(scn,"fut_clutter_hydroponic_pot_v01",Vector3(92.53,0.008,-0.77),0.63,"TemplateGardenPot")
 street_card(scn,"fut_clutter_rc_light_boats_v03",Vector3(93.70,0.27,-0.77),0.66,"TemplateToyBoat",Color("b9baa6"))
 city(scn,Vector3(98.8,5.4,-19.85),Vector2(49.5,8.9),Color("526b75"),0.66,1.04,476.0)
 var windows=node_at(scn,"LanternBayDistantHomes",Vector3(98.38,0.59,-16.74))
 future_arch.distant_lived_in_blocks(windows)
 for data:Array in [
  ["BaySpectatorWest","future_district_delegate_idle_dye_02",87.45,-0.86,2.05,false],
  ["BaySpectatorOverlook","future_night_maintainer_idle_dye_03",90.57,-4.78,2.05,true],
  ["BaySpectatorParent","future_district_delegate_idle",92.19,-0.24,2.03,true],
  ["BaySpectatorByChild","future_lantern_child_idle_dye_03",94.85,-0.71,1.68,false],
  ["BaySpectatorPairWest","future_district_delegate_idle_dye_03",96.7,-0.64,2.07,false],
  ["BaySpectatorPairEast","future_night_maintainer_idle_dye_02",97.44,-0.86,2.05,true],
  ["BaySpectatorFar","future_night_maintainer_idle",103.68,-5.51,2.02,true]
 ]:
  var visitor:=CosartKit.npc(scn,data[0],"chr_npc_citizens",data[1],Vector3(data[2],0.0,data[3]),"",data[4],data[5])
  visitor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Inherit the authored glow's visibility and keep its existing ShaderMaterial and child order.
 var lamps:Array[String]=["MonumentFish","MonumentWave","MonumentDiamond"]
 for i in lamps.size():
  var prop:=scn.get_node(lamps[i]) as MeshInstance3D
  var lit:=prop.get_child(0) as MeshInstance3D
  var ground_pool:=CosartKit.add_point_light(lit,"LanternFloorBounce",
   lit.to_local(Vector3(prop.position.x,0.99,0.58)),Color("ffcc8b"),[2.69,2.17,1.98][i],6.3,false)
  ground_pool.light_volumetric_fog_energy=0.19
  CityDressing.pixel_halo(lit,"LanternAirGlow",lit.to_local(Vector3(prop.position.x,1.86,-1.72)),
   "halo_amber",[4.2,3.1,2.6][i],0.23)

func run() -> void:
 var future_only:bool="--future-only" in OS.get_cmdline_user_args()
 if not prepare_street_pack(future_only):
  quit(1)
  return
 reference=Study.new();root.add_child(reference);await process_frame
 reference.set_process(false);reference.set_process_unhandled_input(false)
 kit=Street.new();root.add_child(kit);kit.configure()
 if "--modern-only" in OS.get_cmdline_user_args():
  build_modern()
  kit.queue_free();reference.queue_free();await process_frame
  print("ERA_MAPS_BUILD ok=",not build_failed)
  quit(1 if build_failed else 0)
  return
 if not future_only:
  build_modern()
  build_ferry_deck()
 build_future()
 kit.queue_free();reference.queue_free();await process_frame
 var placed:Dictionary={"modern":0,"future":0}
 for stem:String in street_pack:
  var era:String=street_pack[stem].era
  if not placed.has(era):continue
  if touched_pack.has(stem):
   placed[era]+=1
  else:
   build_failed=true
   push_error("Street asset was not placed: "+stem)
 if future_only:
  print("ERA_MAPS_BUILD ok=",not build_failed," future_textures=",placed.future)
 else:
  print("ERA_MAPS_BUILD ok=",not build_failed," modern_textures=",placed.modern," future_textures=",placed.future)
 quit(1 if build_failed else 0)
