extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
var game
var stage: Stage

func open(chapter, title: String, subtitle: String, era: String) -> void:
	game = chapter
	stage = Stage.open(chapter, self, title, subtitle, era)

func cancel() -> void:
	stage.close()

func save_trace(era: String, key: String, value: Variant) -> void:
	if game.state.set_trace(era, key, value):
		game.save_pending = true

func update_result(key: String, value: Variant, world_key := "") -> void:
	game.state.results[key] = value
	game.save_pending = true
	if not world_key.is_empty():
		game.journey.activities.world.apply(world_key)

func box(at: Vector2, size: Vector2) -> Rect2:
	return Rect2(at - size * 0.5, size)

func tap(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo

func press(event: InputEvent, button := MOUSE_BUTTON_LEFT) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == button

func count_label(value: int) -> String:
	return "—" if value == 0 else str(value)

func ellipse(view: Stage, center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var theta := TAU * i / 24.0
		points.append(center + Vector2(cos(theta) * rx, sin(theta) * ry))
	view.draw_colored_polygon(points, color)
