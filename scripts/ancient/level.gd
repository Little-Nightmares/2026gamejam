extends Node3D
@export var map_id="ancient"
@export var width=11520.0
@export var interior=false

var floor_height:=0.0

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
