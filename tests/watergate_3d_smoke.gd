extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS ", message)
	else:
		push_error(message)
		failures += 1
func run() -> void:
	var scene: PackedScene = load("res://scenes/samples/watergate_3d.tscn")
	var stage: Node = scene.instantiate()
	root.add_child(stage)
	current_scene = stage
	await process_frame
	check(stage is Node3D, "sample is a real 3D scene")
	check(stage.find_children("*", "MeshInstance3D", true, false).size() > 300, "serialized editable meshes are present")
	check(stage.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "side view uses an orthographic camera")
	var camera_position: Vector3 = stage.camera.position
	stage.get_node("UI/Controls/Angle").pressed.emit()
	check(stage.camera.position != camera_position, "angle control reveals real scene depth")
	stage.toggle_angle()
	var x: float = stage.traveler.position.x
	Input.action_press("ui_right")
	for i in range(8):
		await process_frame
	Input.action_release("ui_right")
	check(stage.traveler.position.x > x, "3D traveler moves along promenade")
	if "--capture" in OS.get_cmdline_user_args():
		root.size = Vector2i(2560, 1440)
		for i in range(5):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.runtime/watergate_3d_preview.png")
	stage.get_node("UI/Controls/Prototype").pressed.emit()
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/main/main.tscn", "prototype button returns to main")
	check(current_scene.get_node_or_null("EditorPreview2D") == null, "editor preview is removed during gameplay")
	var editable: Node = load("res://scenes/main/main.tscn").instantiate()
	check(editable.get_node("EditorPreview2D").texture != null, "main scene stores a 2D editor preview")
	check(editable.get_node("EditorPreview3D").find_children("*", "MeshInstance3D", true, false).size() > 300, "main scene stores a 3D editor preview")
	editable.free()
	print("3D RESULT failures=", failures)
	quit(1 if failures else 0)
