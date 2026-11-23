extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		push_error("FAIL " + label)
		failures += 1

func key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event

func run() -> void:
	var original_size := root.content_scale_size
	var original_aspect := root.content_scale_aspect
	var entry: String = ProjectSettings.get_setting("application/run/main_scene")
	var initial: Node = load(entry).instantiate()
	root.add_child(initial)
	current_scene = initial
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/main/main.tscn", "project default entry opens three-era prototype")
	check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "main renders 2D directly at window resolution")
	check(root.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "main scales to fit non-integer window sizes")
	initial._unhandled_input(key(KEY_F8))
	await process_frame
	await process_frame
	current_scene.get_node("UI/Controls/Reference").pressed.emit()
	await process_frame
	await process_frame
	var shot := current_scene
	check(shot.scene_file_path == "res://scenes/samples/watergate_shot.tscn", "3D reference button opens original 2D shot")
	check(root.content_scale_size == Vector2i(1280, 720), "shot uses 1280x720 design canvas")
	check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "sample keeps flexible scaling")
	print("SOURCE IMAGE ", shot.backdrop.texture.get_size())
	var initial_x: float = shot.traveler.position.x
	Input.action_press("ui_right")
	for index in range(12):
		await process_frame
	Input.action_release("ui_right")
	check(shot.traveler.position.x > initial_x, "traveler responds to movement input")
	shot.traveler.position.x = 740
	shot._unhandled_input(key(KEY_E))
	check(shot.traveler.seated, "bench interaction enters seated state")
	shot._unhandled_input(key(KEY_E))
	check(not shot.traveler.seated, "bench interaction permits standing again")
	shot._unhandled_input(key(KEY_SPACE))
	check(not shot.effects_enabled, "water animation can be disabled")
	shot._unhandled_input(key(KEY_SPACE))
	shot._unhandled_input(key(KEY_H))
	check(shot.clean_view, "HUD can be hidden for art review")
	if "--capture" in OS.get_cmdline_user_args():
		root.size = Vector2i(2560, 1440)
		for index in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		var first: Image = root.get_texture().get_image()
		check(first.get_size() == Vector2i(2560, 1440), "render captures actual 1440p output")
		first.save_png("res://.runtime/watergate_shot_1440p.png")
		var before := hash(first.get_data())
		shot.elapsed += 3.0
		await process_frame
		await RenderingServer.frame_post_draw
		var second: Image = root.get_texture().get_image()
		check(hash(second.get_data()) != before, "water and lamp shader changes rendered pixels")
	shot._unhandled_input(key(KEY_ESCAPE))
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/main/main.tscn", "Escape returns to playable prototype")
	check(root.content_scale_size == original_size and root.content_scale_aspect == original_aspect, "return restores prototype display settings")
	print("SHOT RESULT failures=", failures)
	quit(1 if failures else 0)
