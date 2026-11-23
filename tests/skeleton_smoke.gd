extends SceneTree
var failures := 0
var game: Node
var state: Node
var saves: Node

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		push_error("FAIL " + label)
		failures += 1

func confirm_dialogue() -> void:
	var children: Array[Node] = game.ui.content.get_children()
	children.back().pressed.emit()

func run() -> void:
	state = root.get_node("GameState")
	saves = root.get_node("SaveService")
	saves.save_path = "user://smoke.json"
	saves.temp_path = "user://smoke.tmp"
	saves.backup_path = "user://smoke.backup.json"
	for path in [saves.save_path, saves.temp_path, saves.backup_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.world.current_map.map_id == "ancient", "normal entry starts ancient")
	var scenery: Node = game.world.current_map.get_node("Scenery")
	check(scenery.find_children("*", "Parallax2D", false, false).size() == 4, "outdoor map has four parallax layers")
	check(scenery.find_children("*", "PointLight2D", false, false).size() > 0, "outdoor map has working light nodes")
	check(scenery.get_node("ReflectionCapture").z_index > game.world.player.z_index, "reflection capture follows player drawing")
	if "--capture" in OS.get_cmdline_user_args():
		for output_size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
			root.size = output_size
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var screen_scale := root.get_screen_transform().get_scale()
			check(frame.get_size() == output_size, "render target matches window at %s" % output_size)
			check((Vector2(960, 540) * screen_scale).is_equal_approx(Vector2(output_size)), "design coordinates fill %s" % output_size)
			if frame.get_size() != output_size:
				continue
			await create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			var later := root.get_texture().get_image()
			var water_top := roundi(output_size.y * 449.0 / 540.0)
			var water := Rect2i(0, water_top, output_size.x, output_size.y - water_top)
			check(frame.get_region(water).get_data() != later.get_region(water).get_data(), "river animates at %s" % output_size)
		root.size = Vector2i(960, 540)
		await process_frame
		await RenderingServer.frame_post_draw
		var first: Image = root.get_texture().get_image()
		first.save_png("res://.runtime/ancient_pixel_riverbank.png")
	await physics_frame
	await physics_frame
	var start_x: float = game.world.player.position.x
	Input.action_press("move_right")
	for index in range(30):
		await physics_frame
	Input.action_release("move_right")
	check(game.world.player.position.x > start_x + 30, "player input moves through physics")
	var sky: Node2D = scenery.get_node("Sky/Artwork")
	var hills: Node2D = scenery.get_node("DistantHills/Artwork")
	var shore: Node2D = scenery.get_node("FarShore/Artwork")
	var sky_before := sky.get_global_transform_with_canvas().origin.x
	var hills_before := hills.get_global_transform_with_canvas().origin.x
	var shore_before := shore.get_global_transform_with_canvas().origin.x
	game.world.player.position.x = 1090
	await process_frame
	await process_frame
	game.world.camera.reset_smoothing()
	await process_frame
	var hills_shift := hills_before - hills.get_global_transform_with_canvas().origin.x
	var shore_shift := shore_before - shore.get_global_transform_with_canvas().origin.x
	check(is_equal_approx(sky_before, sky.get_global_transform_with_canvas().origin.x) and hills_shift > 0 and shore_shift > hills_shift, "camera movement separates parallax speeds")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.runtime/ancient_watergate.png")
	check(not game.world.travel("future").is_empty(), "future locked before modern completion")
	game.interact(game.world.current_map.get_node("Interactions/Gate"))
	confirm_dialogue()
	check(not state.has_fact("ancient.complete"), "gate blocked before family ready")
	game.interact(game.world.current_map.get_node("Interactions/Family"))
	confirm_dialogue()
	game.interact(game.world.current_map.get_node("Interactions/Gate"))
	confirm_dialogue()
	check(state.has_fact("ancient.complete"), "family and gate complete ancient")
	game.interact(game.world.current_map.get_node("Interactions/House"))
	check(game.world.current_map.map_id == "workshop", "independent room loads through registry")
	check(game.world.current_map.get_node_or_null("Scenery/River") == null, "interior omits river and reflection pass")
	game.interact(game.world.current_map.get_node("Interactions/Letter"))
	confirm_dialogue()
	game.interact(game.world.current_map.get_node("Interactions/Exit"))
	check(state.has_fact("side.letter_read"), "side fact survives leaving room")
	game.interact(game.world.current_map.get_node("Interactions/Passage"))
	game.interact(game.world.current_map.get_node("Interactions/Organizer"))
	confirm_dialogue()
	game.interact(game.world.current_map.get_node("Interactions/Memory"))
	game.interact(game.world.current_map.get_node("Interactions/Family"))
	confirm_dialogue()
	check(state.has_fact("knowledge.cooperation"), "return to ancient retains completion and grants knowledge")
	game.interact(game.world.current_map.get_node("Interactions/Passage"))
	game.interact(game.world.current_map.get_node("Interactions/Practice"))
	game.ui.practice_choice(2)
	check(game.ui.practice_step == 0 and not state.has_fact("modern.complete"), "wrong activity order permits retry")
	game.ui.close_panel()
	check(not game.ui.busy, "activity can be cancelled")
	game.interact(game.world.current_map.get_node("Interactions/Practice"))
	for index in range(3):
		game.ui.practice_choice(index)
	confirm_dialogue()
	check(state.has_fact("modern.complete"), "activity unlocks future")
	game.interact(game.world.current_map.get_node("Interactions/Passage"))
	check(game.world.current_map.map_id == "future" and game.ui.objective_label.text.is_empty(), "future has no mandatory objectives")
	game.interact(game.world.current_map.get_node("Interactions/View"))
	game.ui.content.get_children().back().pressed.emit()
	check(state.has_fact("journey.ended"), "ending is player initiated")
	game.ui.close_panel()
	check(saves.save_game() == OK, "checkpoint writes and replaces existing save")
	state.facts.clear()
	check(saves.load_game() and state.has_fact("journey.ended") and state.has_fact("side.letter_read"), "checkpoint restores main and side progress")
	var file := FileAccess.open(saves.save_path, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	check(saves.load_game(), "damaged primary save recovers backup")
	var current: Node = game.world.current_map
	check(not game.world.travel("missing_map").is_empty() and game.world.current_map == current, "unknown destination preserves current map")
	check(game.world.travel("future", "removed_spawn") == "", "missing spawn falls back to safe entry")
	if "--capture" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.runtime/skeleton.png")
	for path in [saves.save_path, saves.temp_path, saves.backup_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.queue_free()
	await process_frame
	await check_artwork_slots()
	print("SMOKE RESULT failures=", failures)
	quit(1 if failures else 0)

func check_artwork_slots() -> void:
	var layer := Node2D.new()
	layer.name = "Replacement"
	var packed := PackedScene.new()
	packed.pack(layer)
	layer.free()
	var map: Node2D = load("res://scenes/maps/ancient/ancient.tscn").instantiate()
	map.artwork = preload("res://scripts/world/map_artwork.gd").new()
	map.artwork.sky = packed
	root.add_child(map)
	check(map.has_node("Scenery/Sky/Artwork/Replacement") and map.has_node("Scenery/River"), "authored layer keeps parallax and live river")
	var player: CharacterBody2D = load("res://scenes/player/player.tscn").instantiate()
	var sprite: AnimatedSprite2D = player.get_node("Artwork")
	var frames := SpriteFrames.new()
	var frame := GradientTexture2D.new()
	for animation in [&"idle", &"walk"]:
		frames.add_animation(animation)
		frames.add_frame(animation, frame)
	sprite.sprite_frames = frames
	player.position = map.spawn_position("entry")
	root.add_child(player)
	check(sprite.visible and sprite.animation == &"idle", "authored player starts with idle animation")
	Input.action_press("move_left")
	await physics_frame
	await physics_frame
	Input.action_release("move_left")
	check(sprite.animation == &"walk" and sprite.flip_h, "authored player walks and faces the movement direction")
	player.queue_free()
	map.queue_free()
	await process_frame
