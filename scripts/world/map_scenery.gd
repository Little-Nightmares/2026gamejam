extends RefCounted

const Legacy = preload("res://scripts/visual/legacy_map_scenery.gd")

static func attach(map: Node2D, floor_y: float) -> void:
	# Ancient-era maps supply physics and interaction anchors only. Their
	# artwork belongs to the single 3D renderer owned by Main.
	if map.map_id in ["ancient", "workshop"]:
		return
	var scenery := Legacy.new()
	scenery.name = "Scenery"
	scenery.configure(map.map_id, map.width, floor_y, map.sky, map.stone, map.ground, map.interactions(), map.artwork)
	map.add_child(scenery)
