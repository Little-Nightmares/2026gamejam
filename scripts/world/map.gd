extends Node2D
const Scenery = preload("res://scripts/world/map_scenery.gd")
const MapArtwork = preload("res://scripts/world/map_artwork.gd")
const SceneScale = preload("res://scripts/world/scene_scale.gd")
@export var map_id: String = "ancient"
@export var title: String = "水门夜"
@export var subtitle: String = "古代 · 守下来"
@export var width: float = SceneScale.OUTDOOR_WIDTH
@export var sky: Color = Color("182b3b")
@export var stone: Color = Color("40525b")
@export var ground: Color = Color("26383d")
@export var artwork: MapArtwork
const FLOOR_Y = SceneScale.WALKWAY_Y

func _ready() -> void:
	var scenery := Scenery.new()
	scenery.name = "Scenery"
	scenery.configure(map_id, width, FLOOR_Y, sky, stone, ground, interactions(), artwork)
	add_child(scenery)
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 100)
	collision.shape = shape
	body.position = Vector2(width / 2, FLOOR_Y + 50)
	body.add_child(collision)
	add_child(body)
	for edge in [0.0, width]:
		var wall := StaticBody2D.new()
		var wall_collision := CollisionShape2D.new()
		var wall_shape := RectangleShape2D.new()
		wall_shape.size = Vector2(20, 1000)
		wall_collision.shape = wall_shape
		wall.position = Vector2(edge, 0)
		wall.add_child(wall_collision)
		add_child(wall)

func spawn_position(id: String) -> Vector2:
	var marker := get_node_or_null("Spawns/" + id)
	if marker == null:
		marker = get_node("Spawns/entry")
	return marker.global_position

func interactions() -> Array[Node]:
	return get_node("Interactions").get_children()
