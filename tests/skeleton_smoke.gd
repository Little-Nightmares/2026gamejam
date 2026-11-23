extends SceneTree
const FollowCamera = preload("res://scripts/world/follow_camera.gd")
const SceneScale = preload("res://scripts/world/scene_scale.gd")
const PlayerController = preload("res://scripts/player/player.gd")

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
	check(game.world.player.carried_lantern.visible, "ancient entry enables the carried lantern")
	var view: Node = game.ancient_street
	check(view.display.visible and view.viewport.own_world_3d, "ancient entry uses the 3D world")
	check(game.world.current_map.get_node_or_null("VisualRoot") == null and game.world.current_map.get_node_or_null("Scenery") == null, "ancient map never creates retired 2D scenery")
	check(view.player == game.world.player, "3D view reuses the main player")
	check(view.painted_stage.get_node_or_null("AncientWillow") != null, "ancient entry loads the pixel willow")
	check(view.painted_stage.get_node_or_null("WorkshopFacade") != null, "workshop art belongs to the 3D stage")
	check(view.mirror_camera.get_world_3d() == view.camera.get_world_3d(), "reflection shares the 3D world")
	check(game.world.current_map.width == SceneScale.OUTDOOR_WIDTH and game.world.player.position.y == SceneScale.WALKWAY_Y, "outdoor map and spawn use the updated layout")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.runtime/ancient_current.png")
	await physics_frame
	await physics_frame
	var start_x: float = game.world.player.position.x
	Input.action_press("move_right")
	for index in range(30):
		await physics_frame
	Input.action_release("move_right")
	check(game.world.player.position.x > start_x + 30, "player input moves through physics")
	check(absf(game.world.player.position.y - SceneScale.WALKWAY_Y) < 0.1, "larger player collision keeps the feet on the walkway")
	var camera: FollowCamera = game.world.camera
	var half_view := 480.0 / camera.zoom.x
	check(absf(camera.position.x - half_view) < 0.2, "camera stays at the left map boundary")
	check_camera_follow(camera, game.world.current_map.width)
	var left_bank_position: Vector2 = game.world.player.position
	game.world.player.teleport_to(Vector2(600.0, left_bank_position.y))
	camera.frame_map(game.world.current_map.width, 600.0)
	Input.action_press("move_right")
	for index in range(240):
		await physics_frame
	Input.action_release("move_right")
	check(absf(camera.get_screen_center_position().x - game.world.player.position.x) < 12.0, "held movement input brings the player near the rendered center")
	game.world.player.teleport_to(left_bank_position)
	camera.frame_map(game.world.current_map.width, game.world.player.position.x)
	await process_frame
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
	check(not game.world.player.carried_lantern.visible, "carried lighting test is scoped to the ancient outdoors")
	check(game.world.player.get_render_position().is_equal_approx(game.world.player.position), "map travel clears the player's previous render position")
	check(game.world.current_map.width == SceneScale.WORKSHOP_WIDTH and is_equal_approx(camera.get_screen_center_position().x, SceneScale.WORKSHOP_WIDTH * 0.5), "map travel centers the narrow workshop in the viewport")
	check(view.indoor and not view.water_view.visible and not view.geometry.visible, "interior omits exterior river and shore")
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
	var meter: ProgressBar = game.ui.stamina_bar
	game.ui.update_stamina(0.25, false, 1.0 / 60.0)
	check(meter.value > 0.25 and meter.value < 1.0, "stamina HUD eases between displayed and actual value")
	game.ui.update_stamina(0.25, true, 0.5)
	check(absf(meter.value - 0.25) < 0.01, "stamina HUD converges on the new value")
	game.ui.update_stamina(1.0, false, 1.0)
	if "--capture" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.runtime/skeleton.png")
	for path in [saves.save_path, saves.temp_path, saves.backup_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.queue_free()
	await process_frame
	await check_character_artwork()
	print("SMOKE RESULT failures=", failures)
	quit(1 if failures else 0)

func check_camera_follow(camera: FollowCamera, width: float) -> void:
	const STEP := 1.0 / 60.0
	const CENTER := 900.0
	camera.frame_map(width, CENTER)
	var half_view := 480.0 / camera.zoom.x
	var half_zone := 960.0 / camera.zoom.x * camera.dead_zone_ratio * 0.5
	for offset in [-half_zone * 0.8, half_zone * 0.4, half_zone * 0.8, -half_zone * 0.4]:
		camera.follow_player(CENTER + offset, STEP)
	check(is_equal_approx(camera.position.x, CENTER), "camera holds while the player moves inside the dead zone")

	camera.follow_player(CENTER + half_zone + 8.0, STEP)
	var near_step := camera.position.x - CENTER
	check(near_step > 0.0 and near_step < 1.0, "camera eases in just outside the dead zone")
	camera.frame_map(width, CENTER)
	var far_offset := half_zone + 164.0
	camera.follow_player(CENTER + far_offset, STEP)
	var far_step := camera.position.x - CENTER
	check(far_step > near_step * 4.0 and far_step < 164.0, "camera catches up faster at a large distance without snapping")
	for index in range(240):
		camera.follow_player(CENTER + far_offset, STEP)
	check(absf(camera.position.x - (CENTER + 164.0)) < 1.0, "camera slows and settles at the dead zone edge without overshooting")

	camera.frame_map(width, width - half_view - 10.0)
	for index in range(240):
		camera.follow_player(width - 20.0, STEP)
	var end_half_view := 480.0 / camera.zoom.x
	check(absf(camera.position.x - (width - end_half_view)) < 2.5, "camera stops at the right map boundary")

	camera.frame_map(width, 760.0)
	var moving_x := 760.0
	for index in range(15):
		moving_x += 160.0 * STEP
		camera.follow_player(moving_x, STEP, 160.0)
	check(is_equal_approx(camera.position.x, 760.0), "short movement preserves the full dead zone")
	for index in range(225):
		moving_x += 160.0 * STEP
		camera.follow_player(moving_x, STEP, 160.0)
	check(absf(camera.position.x - moving_x) < 4.0, "sustained walking returns the player to the center while moving")
	var before_turn := camera.position.x
	moving_x -= 160.0 * STEP
	camera.follow_player(moving_x, STEP, -160.0)
	check(absf(camera.position.x - before_turn) < 4.0, "direction reversal does not jerk the camera")
	for index in range(210):
		moving_x -= 160.0 * STEP
		camera.follow_player(moving_x, STEP, -160.0)
	check(absf(camera.position.x - moving_x) < 4.0, "camera also centers during sustained walking to the left")
	for index in range(180):
		camera.follow_player(moving_x, STEP)
	var stopped_x := camera.position.x
	var short_nudge := 30.0 / camera.zoom.x
	for index in range(15):
		camera.follow_player(moving_x + short_nudge, STEP, 160.0)
	check(absf(camera.position.x - stopped_x) < 1.0, "stopping restores the dead zone for the next short movement")

func check_character_artwork() -> void:
	var layer := Node2D.new()
	layer.name = "Replacement"
	var packed := PackedScene.new()
	packed.pack(layer)
	layer.free()
	var map: Node2D = load("res://scenes/maps/ancient/ancient.tscn").instantiate()
	root.add_child(map)
	var player: PlayerController = load("res://scenes/player/player.tscn").instantiate()
	var sprite: AnimatedSprite2D = player.get_node("Artwork")
	var frames := SpriteFrames.new()
	var frame := GradientTexture2D.new()
	for animation in [&"idle", &"start", &"walk", &"brake", &"turn", &"sprint_start", &"sprint", &"sprint_stop", &"sprint_brake"]:
		frames.add_animation(animation)
		for index in range(10):
			frames.add_frame(animation, frame)
	sprite.sprite_frames = frames
	player.position = map.spawn_position("entry")
	root.add_child(player)
	check(sprite.visible and sprite.animation == &"idle", "authored player starts with idle animation")
	await check_sprint(player, sprite)
	await check_locomotion(player, sprite)
	player.queue_free()
	map.queue_free()
	await process_frame

func send_key(code: Key, pressed: bool, with_shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = with_shift
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check_sprint(player: PlayerController, sprite: AnimatedSprite2D) -> void:
	player.teleport_to(Vector2(450.0, player.position.y))
	send_key(KEY_SHIFT, true)
	await physics_frame
	await physics_frame
	check(Input.is_action_pressed("sprint") and player.stamina == 100.0 and sprite.animation == &"idle", "Shift registers without spending stamina at rest")
	send_key(KEY_SHIFT, false)
	send_key(KEY_D, true)
	for index in range(17):
		await physics_frame
	check(not Input.is_action_pressed("sprint") and sprite.animation == &"walk", "physical D input reaches walking speed after Shift is released (%s %.2f)" % [sprite.animation, player.velocity.x])
	send_key(KEY_SHIFT, true)
	await physics_frame
	await physics_frame
	check(sprite.animation == &"sprint_start" and player.velocity.x > player.speed and player.velocity.x < player.sprint_speed, "walk enters the authored sprint acceleration before top speed")
	for index in range(12):
		await physics_frame
	check(sprite.animation == &"sprint" and is_equal_approx(player.velocity.x, player.sprint_speed) and player.stamina < 100.0, "held Shift reaches sprint speed and spends stamina")
	send_key(KEY_SHIFT, false)
	await physics_frame
	await physics_frame
	check(sprite.animation == &"sprint_stop" and player.velocity.x > player.speed and player.velocity.x < player.sprint_speed, "releasing Shift while moving enters the sprint-to-walk clip")
	for index in range(8):
		await physics_frame
	check(sprite.animation == &"walk" and is_equal_approx(player.velocity.x, player.speed), "sprint-to-walk settles at the walking speed")
	send_key(KEY_D, false)
	await physics_frame
	await physics_frame
	check(sprite.animation == &"brake", "releasing the walking direction plays the walk brake")
	for index in range(8):
		await physics_frame
	check(sprite.animation == &"idle", "walk brake finishes at idle")
	send_key(KEY_SHIFT, true)
	send_key(KEY_D, true, true)
	for index in range(26):
		await physics_frame
	check(sprite.animation == &"sprint", "Shift held before D accelerates from rest into sprint")
	send_key(KEY_D, false, true)
	var stamina_at_brake := player.stamina
	await physics_frame
	await physics_frame
	check(sprite.animation == &"sprint_brake" and player.velocity.x > player.speed, "releasing the sprint direction enters the separate sprint brake")
	for index in range(12):
		await physics_frame
	check(sprite.animation == &"idle" and is_zero_approx(player.velocity.x) and is_equal_approx(player.stamina, stamina_at_brake), "sprint brake ends at idle without spending stamina")
	Input.action_press("move_right")
	for index in range(26):
		await physics_frame
	player.stamina = 0.6
	for index in range(4):
		await physics_frame
	check(player.sprint_exhausted and is_zero_approx(player.stamina) and sprite.animation == &"sprint_stop", "exhaustion uses the sprint-to-walk clip and delays recovery")
	for index in range(95):
		await physics_frame
	check(player.stamina >= PlayerController.REARM_STAMINA and player.sprint_exhausted and sprite.animation == &"walk", "stamina recovers while walking but held Shift cannot restart an exhausted sprint")
	send_key(KEY_SHIFT, false)
	await physics_frame
	await physics_frame
	Input.action_press("sprint")
	await physics_frame
	await physics_frame
	check(not player.sprint_exhausted and sprite.animation == &"sprint_start", "a fresh Shift press permits sprint after recovery")
	for index in range(12):
		await physics_frame
	Input.action_release("move_right")
	Input.action_press("move_left")
	await physics_frame
	await physics_frame
	check(sprite.animation == &"turn" and player.velocity.x > 0.0 and player.velocity.x < player.sprint_speed, "reversing a sprint brakes into the authored turn")
	for index in range(30):
		await physics_frame
	check(sprite.animation == &"sprint" and is_equal_approx(player.velocity.x, -player.sprint_speed), "holding Shift through a reversal builds speed in the new direction")
	Input.action_release("sprint")
	Input.action_release("move_left")
	player.reset_stamina()
	player.teleport_to(Vector2(450.0, player.position.y))
	player.facing = 1.0

func check_locomotion(player: PlayerController, sprite: AnimatedSprite2D) -> void:
	Input.action_press("move_right")
	await physics_frame
	await physics_frame
	check(player.velocity.x > 0.0 and player.velocity.x < player.speed and sprite.animation == &"start", "player accelerates and samples the authored start clip")
	for index in range(13):
		await physics_frame
	check(is_equal_approx(player.velocity.x, player.speed) and sprite.animation == &"walk", "player reaches cruising speed and plays the walk cycle")
	var walk_frame := sprite.frame
	for index in range(5):
		await physics_frame
	check(sprite.frame != walk_frame, "walk frames advance with actual travel")

	Input.action_release("move_right")
	Input.action_press("move_left")
	await physics_frame
	await physics_frame
	check(player.velocity.x > 0.0 and player.velocity.x < player.speed and player.facing > 0.0 and sprite.animation == &"turn", "reverse input brakes the previous direction first")
	for index in range(4):
		await physics_frame
	check(player.velocity.x < 0.0 and player.facing < 0.0 and sprite.animation == &"turn" and not sprite.flip_h, "authored turn keeps its original orientation through the pivot")
	for index in range(18):
		await physics_frame
	check(is_equal_approx(player.velocity.x, -player.speed) and sprite.animation == &"walk" and sprite.flip_h, "reversed movement reaches speed and mirrors the walk")

	var stop_start := player.position.x
	Input.action_release("move_left")
	await physics_frame
	await physics_frame
	check(player.velocity.x < 0.0 and player.velocity.x > -player.speed and sprite.animation == &"brake", "key release enters a short brake before stopping")
	for index in range(9):
		await physics_frame
	check(is_zero_approx(player.velocity.x) and sprite.animation == &"idle" and absf(player.position.x - stop_start) < 12.0, "braking settles quickly within a short distance")

	player.teleport_to(Vector2(450.0, player.position.y))
	sprite.sprite_frames.remove_animation(&"turn")
	sprite.sprite_frames.remove_animation(&"start")
	sprite.sprite_frames.remove_animation(&"brake")
	Input.action_press("move_right")
	for index in range(5):
		await physics_frame
	check(sprite.scale.x < 1.0, "idle-and-walk artwork receives a transitional pose without a turn clip")
	for index in range(20):
		await physics_frame
	check(sprite.animation == &"walk" and not sprite.flip_h and is_equal_approx(sprite.scale.x, 1.0), "older idle-and-walk artwork remains usable")

	Input.action_release("move_right")
	Input.action_press("move_left")
	await physics_frame
	await physics_frame
	var interrupted_speed := player.velocity.x
	Input.action_release("move_left")
	Input.action_press("move_right")
	await physics_frame
	await physics_frame
	check(player.velocity.x > interrupted_speed and player.facing > 0.0 and player.motion != PlayerController.Motion.TURN, "an early reversal can be cancelled without an extra turn")
	player.controllable = false
	await physics_frame
	await physics_frame
	check(is_zero_approx(player.velocity.x) and sprite.animation == &"idle", "opening an interaction stops movement immediately")
	Input.action_release("move_right")
