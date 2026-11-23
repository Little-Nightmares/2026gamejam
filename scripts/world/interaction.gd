extends Node2D
@export var entity_id: String = ""
@export var prompt: String = "交谈"
@export var action_id: String = ""
@export var target_map: String = ""
@export var target_spawn: String = "entry"
@export var kind: String = "person"
@export var tint: Color = Color("d6bc8d")
@export var show_placeholder := true

func _draw() -> void:
	if not show_placeholder:
		return
	if kind == "person":
		draw_rect(Rect2(-5, -62, 10, 10), tint.lightened(0.2))
		draw_rect(Rect2(-6, -64, 12, 4), tint.darkened(0.55))
		draw_rect(Rect2(-9, -52, 18, 25), tint)
		draw_rect(Rect2(-7, -27, 6, 27), Color("273038"))
		draw_rect(Rect2(1, -27, 6, 27), Color("273038"))
	elif kind == "door":
		draw_rect(Rect2(-18, -92, 36, 92), Color("151e2b"))
		draw_rect(Rect2(-21, -95, 42, 3), tint)
	elif kind == "gate":
		draw_rect(Rect2(-33, -110, 66, 110), Color("434851"))
		for x in range(-27, 30, 10):
			draw_rect(Rect2(x, -106, 4, 102), tint)
	else:
		draw_rect(Rect2(-28, -22, 56, 5), tint)
		draw_rect(Rect2(-22, -17, 4, 17), tint)
		draw_rect(Rect2(18, -17, 4, 17), tint)
