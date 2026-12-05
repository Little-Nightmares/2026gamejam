extends Node3D

const Cosart=preload("res://scripts/world/cosart_kit.gd")
const Riverfront = preload("res://scripts/ancient/riverfront_depth.gd")
const EDGE_SKIRT:=18.0
const ROAD_CONTACTS:={
 "DistantWatergate":0.0,"DistantCurtainWall":0.0,
 "MilepostPavilion/PaintedElevation":0.0,"RoadCulvert/PaintedElevation":-0.16,
 "com_foliage_weeping_willow_v02":0.0,"com_foliage_weeping_willow_v03":0.0,
 "com_foliage_banyan_camphor_v01":0.0,"com_foliage_banyan_camphor_v02":0.0,
 "com_foliage_bamboo_grove_v01":0.0,"com_foliage_shrub_flower_v01":0.0,
 "com_foliage_reeds_cattail_v01":-0.48,"com_foliage_reeds_cattail_v02":-0.48,"com_foliage_reeds_cattail_v03":-0.48,
 "com_water_stone_embankment_v02":-0.88,"com_water_stone_embankment_v03":-0.90,
 "anc_water_wupeng_boat_v02":-0.42,"anc_water_wupeng_boat_v03":-0.44,
 "com_water_lily_pads_lotus_v01":-0.40,"StoneSignpost":0.0,
 "LandingSteps":-0.44,"CoveredFerry":-0.43,"SecondNeighbour":0.0,
}
@export var map_id="ancient"
@export var width=11520.0
@export var interior=false

var floor_height:=0.0

func visual_bounds(z:float) -> Vector2:
 # Perspective widens the backdrop envelope while the collision bounds stay authored.
 var skirt:=EDGE_SKIRT+maxf(0.0,-z)*0.84
 return Vector2(-skirt,width/40.0+skirt)

func prepare_visual_edges() -> void:
 var scenery:Node3D=$Scenery
 if map_id=="road":
  for name in ROAD_CONTACTS:
   var piece:=scenery.get_node(name) as MeshInstance3D
   Cosart.plant_card(piece,ROAD_CONTACTS[name])
  var lantern:=scenery.get_node("OilLamp_038") as MeshInstance3D
  var support:=Cosart.card(scenery,"LandingLampPost","pack_street_ancient/m_props",
   "anc_prop_dock_mooring_bollard_v01",Vector3(lantern.position.x,0,lantern.position.z-0.06),
   Color("bda991"),1.0,0.0)
  var quad:=support.mesh as QuadMesh
  var texture:=Cosart.card_texture(support)
  var fraction:=float(texture.get_image().get_used_rect().size.y)/texture.get_height()
  quad.size=Vector2(quad.size.x,Cosart.painted_bottom(lantern)/maxf(0.01,fraction))
  Cosart.plant_card(support,0.0)
 if interior or map_id=="ferry_deck":return
 for prefix in ["MountainRidge","OppositeWoods","OppositeSettlement"]:
  _extend_horizon(scenery,prefix)
 for i in range(2):
  var x:float=-2.3 if i==0 else width/40.0+2.8
  var cap:=Cosart.card(scenery,"PathEndGrove%d"%i,"pack_street_common/foliage",
   "com_foliage_banyan_camphor_v01" if i==0 else "com_foliage_bamboo_grove_v01",
   Vector3(x,0,-4.8),Color("929785"),0.49 if i==0 else 0.62,0.0,false)
  Cosart.plant_card(cap,0.0)

func prepare_riverfront() -> void:
 if not Riverfront.RAIL_ROWS.has(map_id):return
 var frontage:=Riverfront.new()
 $Scenery.add_child(frontage)
 frontage.build(self)

func _extend_horizon(scenery:Node3D,prefix:String) -> void:
 var strip:Array=scenery.get_children().filter(func(item):return item is MeshInstance3D and String(item.name).begins_with(prefix))
 if strip.size()<2:return
 strip.sort_custom(func(a,b):return a.position.x<b.position.x)
 var bounds:=visual_bounds(strip[0].position.z)
 for sign_x in [-1,1]:
  var edge:MeshInstance3D=strip[0] if sign_x<0 else strip[-1]
  var stride:=absf(strip[1].position.x-strip[0].position.x) if sign_x<0 else absf(strip[-1].position.x-strip[-2].position.x)
  var extent:=edge.mesh.get_aabb().size.x*absf(edge.scale.x)*0.5
  var missing:=edge.position.x-extent-bounds.x if sign_x<0 else bounds.y-(edge.position.x+extent)
  for i in range(ceili(maxf(0.0,missing)/maxf(1.0,stride))):
   var copy:=edge.duplicate() as MeshInstance3D
   copy.name=prefix+"Extension%d_%d"%[sign_x,i]
   copy.position.x+=sign_x*stride*(i+1)
   scenery.add_child(copy)

func walking_span(floor_id:int, at_x:float) -> Vector2:
 if floor_id==1:
  return Vector2(0,width)
 if map_id=="modern":
  return Vector2(3130,3480) if at_x>=2800 else Vector2(990,2480)
 return Vector2(840,3310) if floor_id==3 else Vector2(110,3300)

func set_walking_floor(height:float,span:Vector2) -> void:
 floor_height=height
 var ground:StaticBody2D=$GroundCollision
 ground.position.y=-height*40.0
 var slab:CollisionShape2D=ground.get_node("GroundShape")
 var rect:=slab.shape.duplicate() as RectangleShape2D
 rect.size.x=span.y-span.x
 slab.shape=rect
 slab.position.x=(span.x+span.y)*0.5
 var edges:=ground.get_children().filter(func(child):return child!=slab)
 edges[0].position.x=span.x
 edges[1].position.x=span.y
func marker(id:String) -> Marker3D:
 for child in $Landmarks.get_children():
  if child.id==id:return child
 return null
func spawn_x(id:String) -> float:
 var point=marker(id)
 return point.position.x*40 if point else 180.0
