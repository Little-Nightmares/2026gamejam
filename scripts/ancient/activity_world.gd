extends RefCounted

const PaperFoldGame := preload("res://scripts/ancient/minigames/paper_fold_game.gd")
const FlatbreadGame := preload("res://scripts/ancient/minigames/flatbread_game.gd")
const HearthFireGame := preload("res://scripts/ancient/minigames/hearth_fire_game.gd")
const Cosart := preload("res://scripts/world/cosart_kit.gd")
const HeatEffects := preload("res://scripts/ancient/minigames/heat_effects.gd")
const FISH_CATCHES := {
	"小鲫鱼":"catch_crucian_carp",
	"大草鱼":"catch_grass_carp",
	"花鲢":"catch_silver_carp",
	"黑鱼":"catch_snakehead",
	"河鳗":"catch_river_eel",
	"金鳞鲤":"catch_gold_carp",
	"桂鱼": "catch_mandarin_fish",
	"鲫鱼": "catch_crucian_carp",
	"草鱼": "catch_grass_carp",
	"河虾": "catch_river_shrimp",
	"旧竹片": "catch_bamboo_strip",
	"破草鞋": "catch_reed_sandal",
}
const REACTIONS := {
	"wu_bread": "老吴：柜里出餐快，刚翻的饼还得在这儿等它冒香气。",
	"stove": "阿秀：这火留着，等锅再热一会儿。",
	"saw": "周阿婆：搁进新摊位正好。行，不用买新的了。",
	"ticket": "阿诚：认准这道孔，开船前我再核一遍。",
	"fold": "小舟：先让它在桌上晾平，等会儿一起带走。",
	"balance": "小满：我把这次的配重记在船上了，等会儿还用这艘试。",
	"hop": "巷口孩子：第九格也过了，下一轮轮到我！",
	"chess": "树下老人：棋留在这儿。等过完船，咱们再摆一局。",
	"stickers": "小女孩：你看，墙上还认得出你贴的图案！",
	"dog": "郑伯：它认得你了。让它在这儿慢慢吃。",
	"meal": "老吴：这格给你留着，趁热吃。",
	"remote": "小满：四道门都过了！把它收回岸边，留给下一趟试航。",
}
var game
var saved: Node3D
var site := Vector3.ZERO

func _init(chapter) -> void:
	game = chapter

func enter_map(level: Node3D) -> void:
	cancel()
	saved = Node3D.new()
	saved.name = "ActivityResults"
	level.add_child(saved)
	match game.state.map_id:
		"ancient":
			for key in ["bread", "fish", "shuttle"]:
				apply(key)
		"workshop":
			apply("stove")
			if game.state.results.has("activity.bread") or game.state.ancient_trace("flatbread") != null:
				served_bread(saved, "MarketBreadAtChenTable", Vector3(16.42, 1.05, -0.72), 0.25)
		"modern":
			chalk(saved, Vector3(58.75, 0, 0))
			for key in ["saw", "ticket", "fold", "hop", "chess"]:
				apply(key)
		"future":
			for key in ["wu_bread", "balance", "meal", "remote"]:
				apply(key)

func begin(key: String, x: float) -> void:
	cancel()
	site = Vector3(x, game.level.floor_height, 0)
	if key == "remote" and saved.has_node("remote"):
		saved.get_node("remote").hide()
	if key == "bread":
		site = FlatbreadGame.SITE
	elif key == "stove":
		site = HearthFireGame.SITE
	elif key == "wu_bread":
		site = Vector3(12.8, 3.85, 0.48)
	elif key == "meal":
		site = Vector3(8.5, 3.85, 0.44)

func cancel() -> void:
	if is_instance_valid(saved) and saved.has_node("remote"):
		saved.get_node("remote").show()

func record(key: String, value) -> void:
	game.state.results["activity." + key] = value
	game.save_pending = true
	apply(key)

func apply(key: String) -> void:
	var results: Dictionary = game.state.results
	var value = results.get("activity." + key)
	match key:
		"bread":
			if game.state.ancient_trace("flatbread") != null:
				value = true
		"stove":
			if game.state.ancient_trace("hearth_fire_lit", false):
				value = true
		"fish":
			value = FISH_CATCHES.get(results.get("ancient.catch", ""))
		"fold":
			value = results.get("modern.paper_angle")
		"balance":
			var ballast: Dictionary = game.state.trace("future", "lantern_ballast", {})
			var slots = results.get("future.balance")
			if not ballast.is_empty():
				value = float(ballast.lr_balance)
			elif slots is Array and slots.size() >= 2 and slots.size() <= 3:
				value = tilt_for(slots)
		"wu_bread":
			if game.state.trace("future", "flatbread") != null:
				value = results.get("activity.wu_bread", 0)
		"meal":
			if game.state.trace("future", "meal_pickup") != null:
				value = true
		"shuttle":
			value = true if int(results.get("ancient.shuttle", 0)) > 0 else null
		"chess":
			value = true if int(results.get("modern.chess", 0)) > 0 else null
	if value == null or not is_instance_valid(saved):
		return
	if key in ["fold", "balance"] and not (value is float or value is int):
		return
	var previous := saved.get_node_or_null(key)
	if previous:
		saved.remove_child(previous)
		previous.queue_free()
	var station := Node3D.new()
	station.name = key
	saved.add_child(station)
	match key:
		"bread":
			served_bread(station, "ServedBread", Vector3(31.85, 0.85, -0.44), 0.30)
		"wu_bread":
			var trace: Dictionary = game.state.trace("future", "flatbread", {})
			var stem := "pancake_golden" if int(value) == 2 else "pancake_scorched"
			var portion := card(station, "ServedBread", "mg_01_pancake_griddle", stem, Vector3(13.8, 4.83, -0.62), 0.30)
			if not trace.is_empty():
				FlatbreadGame.paint_bread(self, portion, FlatbreadGame.piece_heat(trace.latest_batch[-1]))
		"stove":
			var wood = game.level.get_node_or_null("Scenery/WetFirewood")
			if wood:
				wood.hide()
			card(station, "BankedFlame", "mg_04_brick_stove", "stove_flame_05", Vector3(22.02, 0.49, -0.19), 0.25)
			Cosart.add_point_light(station, "Embers", Vector3(22.02, 1.05, 0.35), Color("ffab60"), 1.45, 4.6, false)
			var sparks := HeatEffects.plume(station, Vector3(22.02, 0.60, -0.08), true)
			sparks.amount = 5
			sparks.color = Color("ffae59")
			sparks.emitting = true
		"saw":
			var rack = game.level.get_node_or_null("Scenery/BambooRack")
			if rack:
				rack.hide()
			var installed := card(station, "RackInsideShop", "prop_02_bamboo_rack", "rack_short", Vector3(30.25, 0, -0.87), 1.48)
			var trace: Dictionary = game.state.trace("modern", "sawed_bamboo", {})
			installed.scale.x *= 1.0 + float(trace.get("length_deviation", 0.0))
			installed.rotation_degrees.z = (1.0 - float(trace.get("cut_smoothness", 1.0))) * -6.0
		"fish":
			card(station, "CatchAtQuay", "mg_11_fishing_kit", str(value), Vector3(11.18, 0.28, 1.17), 0.20)
		"shuttle":
			card(station, "ShuttleAtStep", "mg_12_shuttlecock", "shuttlecock", Vector3(45.82, 0.036, 0.61), 0.24)
		"fold":
			var paper := card(station, "PaperBoatAtCommunity", "prop_02_paper_boat_prop", "boat_lettered", Vector3(55.3, 0.84, 0.09), 0.17)
			PaperFoldGame.apply_pose(paper, game.state.trace("modern", "paper_boat", {}), float(value))
		"ticket":
			card(station, "CheckedTicket", "mg_08_ticket_punch", "ticket_ferry_punched", Vector3(4.5, 0.86, 0.63), 0.28)
		"hop":
			card(station, "ReturnedTile", "mg_13_hopscotch", "throw_tile", Vector3(58.56, 0.025, 1.58), 0.21).rotation_degrees.x = -90.0
		"chess":
			card(station, "FinishedBoard", "mg_14_chess_puzzles", "board_xiangqi", Vector3(68.82, 0.53, 0.2), 0.21).rotation_degrees.x = -48.0
		"balance", "remote":
			var boat := card(station, "BoatMooredAfterTrial", "mg_16_rc_light_boat", "rc_lamp_boat", Vector3(53.7 if key == "balance" else 48.8, -0.37, 5.48), 0.81)
			if key == "balance":
				boat.rotation_degrees.z = -float(value) * 21.0
		"meal":
			var glass := game.level.get_node_or_null("Scenery/SmartMealGlass") as Node3D
			if glass:
				glass.position.x = 8.82
			card(station, "OpenMealHatch", "prop_03_smart_meal_wall", "locker_ready", Vector3(8.5, 4.44, -0.62), 0.28)

func served_bread(parent: Node3D, prop_name: String, at: Vector3, width: float) -> void:
	var trace: Dictionary = game.state.ancient_trace("flatbread", {})
	var stem := "pancake_golden" if game.state.results.get("activity.bread") == 2 else "pancake_scorched"
	var food := card(parent, prop_name, "mg_01_pancake_griddle", stem, at, width)
	if not trace.is_empty():
		var batch: Array = trace.latest_batch
		var piece: Dictionary = batch[-1]
		var burn := maxf(piece.side_a_burn, piece.side_b_burn)
		var appearance := {"burn_level": burn, "doneness": piece.get("doneness", 0.36 if piece.is_undercooked else 0.86)}
		FlatbreadGame.paint_bread(self, food, FlatbreadGame.record_heat(appearance))

func react(key: String) -> void:
	if REACTIONS.has(key):
		game.activity_reaction(REACTIONS[key], site)

static func tilt_for(slots: Array) -> float:
	var total := 0.0
	for slot in slots:
		if slot is int or slot is float:
			total += clampf(float(slot), 0.0, 2.0) - 1.0
	return total / maxf(1.0, slots.size())

func chalk(parent: Node3D, at: Vector3) -> MeshInstance3D:
	var grid := card(parent, "ChalkOnPaving", "mg_13_hopscotch", "hopscotch_chalk", at + Vector3(0.66, 0.025, 1.33), 1.32)
	grid.rotation_degrees.x = -90.0
	grid.position.y = at.y + 0.026
	return grid

func card(parent: Node3D, name: String, folder: String, stem: String, at: Vector3, width: float) -> MeshInstance3D:
	var texture: Texture2D = game.journey.activities.texture(folder, stem)
	var bounds := texture.get_image().get_used_rect()
	var metres_per_pixel := width / float(maxi(1, bounds.size.x))
	var padding := Vector3(texture.get_width() * 0.5 - (bounds.position.x + bounds.size.x * 0.5), bounds.end.y - texture.get_height(), 0)
	return Cosart.card(parent, name, folder, stem, at + padding * metres_per_pixel, Color("e5dcd0"), metres_per_pixel * Cosart.PPM, 0.70, false)

func paint(node: MeshInstance3D, folder: String, stem: String) -> void:
	var texture: Texture2D = game.journey.activities.texture(folder, stem)
	var material := node.material_override as ShaderMaterial
	if material.get_shader_parameter("painting") != texture:
		material.set_shader_parameter("painting", texture)
