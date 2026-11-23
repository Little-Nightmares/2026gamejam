@tool
extends EditorPlugin

var dock: VBoxContainer

func _enter_tree() -> void:
	dock = VBoxContainer.new()
	dock.name = "水门预览"
	dock.custom_minimum_size = Vector2(250, 0)
	var label := Label.new()
	label.text = "目标原画 · 水门河岸"
	dock.add_child(label)
	var image := TextureRect.new()
	image.texture = load("res://art/samples/watergate/REF-01B.png")
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(250, 160)
	dock.add_child(image)
	add_button("打开可编辑的 3D 场景", "res://scenes/samples/watergate_3d.tscn", "3D")
	add_button("打开 2D 原画样片", "res://scenes/samples/watergate_shot.tscn", "2D")
	add_button("打开三时代主线", "res://scenes/main/main.tscn", "2D")
	var hint := Label.new()
	hint.text = "F5 运行 3D 样片\n选中 Camera3D 后点预览查看构图"
	dock.add_child(hint)
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)

func add_button(title: String, path: String, screen: String) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(func():
		EditorInterface.open_scene_from_path(path)
		EditorInterface.set_main_screen_editor(screen))
	dock.add_child(button)

func _exit_tree() -> void:
	remove_control_from_docks(dock)
	dock.queue_free()
