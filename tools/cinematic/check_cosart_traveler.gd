extends SceneTree

const Profile = preload("res://scripts/visual/character_visual_profile.gd")
const MAIN := "res://scenes/main/main.tscn"
const MOVEMENT := [
	["tap", 3, 1, false], ["pause", 28, 0, false],
	["walk", 39, 1, false], ["walk_brake", 18, 0, false],
	["walk_again", 30, 1, false], ["to_sprint", 45, 1, true],
	["to_walk", 30, 1, false], ["sprint_again", 43, 1, true],
	["sprint_brake", 22, 0, false], ["sprint_again", 53, 1, true],
	["reverse", 44, -1, true], ["settle", 22, 0, false],
]

var failures := 0
var profile: Profile
var main: Node
var player: CharacterBody2D
var street: Node
var frame_number := 0
var render_movies := false
var folder := ""
var seen := {}
var turn_facings := {}
var assets: String

func _initialize() -> void:
	call_deferred("run")

func expect(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ", label)
	if not condition:
		failures += 1

func pair(values: Array) -> Vector2:
	return Vector2(values[0], values[1])

func load_profile() -> Profile:
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(assets.path_join("recipe.json")))
	var layout: Dictionary = document["placement"]
	var visual := Profile.new()
	visual.frames = SpriteFrames.new()
	visual.frames.remove_animation(&"default")
	visual.foot_anchor = pair(layout["footAnchorPx"])
	visual.foot_contacts = pair(layout["footContacts"])
	visual.source_density = layout["sourceDensity"]
	var total := 0
	for clip in layout["clip_order"]:
		var id := StringName(clip)
		var props: Dictionary = layout["clips"][clip]
		var atlas := Image.load_from_file(ProjectSettings.globalize_path(assets.path_join(props["texture"].get_file())))
		visual.frames.add_animation(id)
		visual.frames.set_animation_loop(id, props["loop"])
		visual.frames.set_animation_speed(id, props["fps"])
		var points := PackedVector2Array()
		for frame in props["frames"]:
			var bounds := Rect2i(frame[0], frame[1], frame[2], frame[3])
			# The existing 3D relief shader receives a frame-sized sampler.
			var texture := ImageTexture.create_from_image(atlas.get_region(bounds))
			visual.frames.add_frame(id, texture)
		for point in props["handPoints"]:
			points.append(pair(point))
		visual.hand_points[id] = points
		total += visual.frames.get_frame_count(id)
	expect(total == 102 and visual.frames.get_animation_names().size() == 9, "102 frames, 9 clips")
	return visual

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var asset_arg := args.find("--assets")
	if asset_arg < 0 or asset_arg + 1 >= args.size():
		push_error("Use -- --assets <traveler_qa fixture directory>.")
		quit(2)
		return
	assets = args[asset_arg + 1]
	if not FileAccess.file_exists(assets.path_join("recipe.json")):
		push_error("Traveler QA recipe.json could not be loaded.")
		quit(2)
		return
	var height := 1440 if args.has("1440") else 1080
	render_movies = not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless"
	var make_movies := render_movies and height == 1080 and not args.has("still")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(height*2, height)
	main = (load(MAIN) as PackedScene).instantiate()
	root.add_child(main)
	main.world.travel("ancient", "entry")
	profile = load_profile()
	player = main.world.player
	player.character_visual = profile
	player.use_riverbank_visuals(true)
	player.set_lantern_available(true)
	street = main.ancient_street
	main.ui.hide()
	street.label.hide()
	await run_physics(18)
	expect(player.artwork.sprite_frames == profile.frames, "main uses the prepared visual profile")
	expect(player.artwork.offset == Vector2(-80, -168) and player.artwork.scale == Vector2(0.5, 0.5), "feet use 2x source density and common anchor")
	expect(root.size == Vector2i(height*2, height), "requested window size " + str(root.size))

	place(320)
	await run_physics(22)
	if make_movies:
		begin_capture("movement")
	var start: float = player.position.x
	for entry in MOVEMENT:
		var direction: int = entry[2]
		set_input(direction, entry[3])
		await run_physics(entry[1], entry[0])
		if entry[0] == "tap":
			expect(player.position.x > start, "tap produces a short move")
		if entry[0] == "walk_brake" or entry[0] == "sprint_brake" or entry[0] == "settle":
			expect(absf(player.velocity.x) < 0.1 and player.artwork.animation == &"idle", entry[0] + " returns to idle")
	folder = ""
	for clip in profile.frames.get_animation_names():
		expect(seen.has(clip), "entered clip " + clip)
	expect(turn_facings.size() == 2 and player.facing < 0.0, "sprint reversal crosses authored midpoint and changes direction")
	expect(player.artwork.flip_h, "mirrored idle uses the final left facing")
	place(80)
	set_input(-1, false)
	await run_physics(56)
	expect(is_zero_approx(player.get_real_velocity().x) and player.is_on_wall(), "held input stops at the real map boundary")
	set_input(0, false)
	await run_physics(12)
	expect(player.artwork.animation == &"idle", "boundary release returns to idle")

	if make_movies:
		place(720)
		await run_physics(24)
		begin_capture("lighting")
		set_input(1, false)
		await run_physics(186, "warm lamp, shaded bank and reflected river")
		set_input(0, false)
		await run_physics(18)
	elif render_movies:
		place(848)
		await run_physics(24)
	if render_movies:
		await RenderingServer.frame_post_draw
		var still := root.get_texture().get_image()
		expect(still.get_size() == Vector2i(height*2, height), "rendered frame size " + str(still.get_size()))
		var destination := OS.get_environment("COSART_CAPTURE_ROOT").path_join("%dp.png" % height)
		expect(still.save_png(destination) == OK, "saved rendered still")
		expect(street.sprite.texture == player.artwork.sprite_frames.get_frame_texture(player.artwork.animation, player.artwork.frame), "scene lights receive the current frame texture")
		expect(street.camera.get_world_3d() == street.mirror_camera.get_world_3d(), "reflected view shares the character and active lights")
	print("TRAVELER_QA height=", height, " failures=", failures, " capture=", render_movies)
	main.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures == 0 else 1)

func place(x: float) -> void:
	player.teleport_to(Vector2(x, 364))
	street.camera_x = street.desired_camera_x(x)
	player.reset_stamina()

func set_input(direction: int, sprint: bool) -> void:
	for action in [&"move_left", &"move_right", &"sprint"]:
		Input.action_release(action)
	if direction != 0:
		Input.action_press(&"move_right" if direction > 0 else &"move_left")
	if sprint:
		Input.action_press(&"sprint")

func begin_capture(label: String) -> void:
	frame_number = 0
	folder = OS.get_environment("COSART_CAPTURE_ROOT").path_join(label)
	DirAccess.make_dir_recursive_absolute(folder)

func run_physics(frames: int, segment := "") -> void:
	for i in range(frames):
		await physics_frame
		var clip: StringName = player.artwork.animation
		seen[clip] = true
		if clip == &"turn":
			turn_facings[player.facing] = true
		if folder.is_empty() or i % 2 != 0:
			continue
		await RenderingServer.frame_post_draw
		var still := root.get_texture().get_image()
		if segment != "" and i == 0:
			print("CAPTURE ", segment, " frame=", frame_number, " x=", player.position.x, " size=", still.get_size())
		var error := still.save_png(folder.path_join("%04d.png" % frame_number))
		if error != OK:
			expect(false, "frame save error " + str(error))
			folder = ""
		frame_number += 1
