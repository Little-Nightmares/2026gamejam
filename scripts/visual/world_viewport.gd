extends SubViewport

func fit(screen_size: Vector2) -> void:
	size = Vector2i(screen_size.round()).max(Vector2i(2, 2))

static func pixel_transform(item: CanvasItem) -> Transform2D:
	var viewport := item.get_viewport() as SubViewport
	var transform := item.get_global_transform_with_canvas()
	if viewport == null or not viewport.size_2d_override_stretch:
		return transform
	var logical_size := Vector2(viewport.size_2d_override)
	if minf(logical_size.x, logical_size.y) <= 0.0:
		return transform
	var scale_to_target := Vector2(viewport.size) / logical_size
	return transform.scaled(scale_to_target)
