extends Node
@onready var world = $WorldController
@onready var story = $StoryController
@onready var ui = $UI

func _ready() -> void:
	$EditorPreview2D.free()
	$EditorPreview3D.free()
	configure_inputs()
	ui.closed.connect(func(): world.player.controllable = true)
	ui.fact_confirmed.connect(commit_fact)
	ui.restart_requested.connect(restart)
	ui.save_requested.connect(save_checkpoint)
	GameState.changed.connect(refresh_labels)
	world.travelled.connect(refresh_labels)
	var loaded := SaveService.load_game()
	var error: String = world.travel(GameState.location.get("map", "ancient"), GameState.location.get("spawn", "entry"))
	if not error.is_empty():
		world.travel("ancient", "entry")
		ui.notify("存档入口暂不可用，已返回安全入口。")
	elif loaded:
		ui.notify("已从最近的检查点继续旅程。")
	refresh_labels()

func configure_inputs() -> void:
	var bindings := {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "interact": [KEY_E], "pause": [KEY_ESCAPE], "save_checkpoint": [KEY_F5]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func _process(_delta: float) -> void:
	world.player.controllable = not ui.busy
	var target: Node2D = world.nearest_interaction()
	ui.prompt_label.visible = target != null and not ui.busy
	if target != null:
		ui.prompt_label.text = "E  ·  " + target.prompt

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F8:
		get_viewport().set_input_as_handled()
		var error := get_tree().change_scene_to_file("res://scenes/samples/watergate_3d.tscn")
		if error != OK:
			ui.notify("镜头样片打开失败，请重试。")
		return
	if event.is_action_pressed("pause"):
		if ui.busy:
			ui.close_panel()
		else:
			ui.pause_menu()
		get_viewport().set_input_as_handled()
		return
	if ui.busy:
		return
	if event.is_action_pressed("save_checkpoint"):
		save_checkpoint()
	elif event.is_action_pressed("interact"):
		var target: Node2D = world.nearest_interaction()
		if target != null:
			interact(target)
		get_viewport().set_input_as_handled()

func interact(target: Node2D) -> void:
	if not target.target_map.is_empty():
		var error: String = world.travel(target.target_map, target.target_spawn)
		if error.is_empty():
			save_checkpoint(false)
		else:
			ui.notify(error)
		return
	var result: Dictionary = story.resolve(target.action_id)
	if result.has("activity"):
		ui.practice()
	elif result.has("ending"):
		ui.ending()
	else:
		ui.dialogue(result)
	world.player.controllable = not ui.busy

func commit_fact(id: String) -> void:
	GameState.record(id)
	save_checkpoint(false)

func save_checkpoint(show_success: bool = true) -> void:
	var error: Error = SaveService.save_game()
	if error != OK:
		ui.notify("保存失败，当前游玩进度仍保留在本次运行中。")
	elif show_success:
		ui.notify("已保存。继续旅程时从本区域最近的入口恢复。")

func restart() -> void:
	GameState.reset()
	world.travel("ancient", "entry")
	save_checkpoint(false)
	refresh_labels()

func refresh_labels() -> void:
	if world.current_map == null:
		return
	ui.title_label.text = world.current_map.title + "  /  " + world.current_map.subtitle
	ui.objective_label.text = story.objective(world.current_map.map_id)
