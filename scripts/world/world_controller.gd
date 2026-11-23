extends Node2D
signal travelled
var registry: Dictionary = {}
var current_map: Node2D
var travelling := false
@onready var host: Node2D = $MapHost
@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	registry = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps.json"))

func travel(map_id: String, spawn_id: String = "entry") -> String:
	if travelling:
		return "正在前往目的地。"
	if not registry.has(map_id):
		return "目的地暂不可用。"
	var definition: Dictionary = registry[map_id]
	var required: String = definition.get("requires", "")
	if not required.is_empty() and not GameState.has_fact(required):
		return "这里的故事还有一些事情等待完成。"
	travelling = true
	var packed := load(definition["scene"]) as PackedScene
	if packed == null:
		travelling = false
		return "地图装载失败，请重试。"
	var next := packed.instantiate() as Node2D
	host.add_child(next)
	var destination: Vector2 = next.spawn_position(spawn_id)
	if current_map != null:
		host.remove_child(current_map)
		current_map.queue_free()
	current_map = next
	player.position = destination
	player.velocity = Vector2.ZERO
	camera.limit_left = 0
	camera.limit_right = int(next.width)
	camera.position = Vector2(clampf(player.position.x, 480.0, next.width - 480.0), 270)
	camera.reset_smoothing()
	GameState.location = {"map": map_id, "spawn": spawn_id}
	travelling = false
	travelled.emit()
	return ""

func _process(_delta: float) -> void:
	if current_map != null:
		camera.position.x = clampf(player.position.x, 480.0, current_map.width - 480.0)

func nearest_interaction() -> Node2D:
	if current_map == null:
		return null
	var nearest: Node2D
	var distance := 66.0
	for target in current_map.interactions():
		var candidate: float = absf(target.global_position.x - player.global_position.x)
		if candidate < distance:
			distance = candidate
			nearest = target
	return nearest
