extends Resource

@export var frames: SpriteFrames
@export var foot_anchor := Vector2(80, 168)
@export var source_density := 2.0
@export var hand_points: Dictionary[StringName, PackedVector2Array]
@export var foot_contacts := Vector2(0.0, 0.5)
@export var walk_cycle_distance := 0.0
@export var lock_lantern_to_grip := false

func lantern_anchor(clip: StringName, frame_index: int, facing: float) -> Vector2:
	var points: PackedVector2Array = hand_points.get(clip, PackedVector2Array())
	var point := points[mini(frame_index, points.size() - 1)] if not points.is_empty() else Vector2(108.0, 86.0)
	var offset := (point - foot_anchor) / source_density
	return Vector2(offset.x * facing, offset.y)
