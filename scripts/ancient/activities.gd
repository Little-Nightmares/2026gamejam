extends Node

const SITES = {
	"ancient": [["bread", 1460, 1, "阿秀 · 翻麦饼"], ["fish", 960, 1, "埠头 · 垂钓"], ["shuttle", 1820, 1, "巷口 · 踢毽子"]],
	"workshop": [["stove", 882, 1, "阿秀 · 吹旺湿柴"]],
	"modern": [
		["saw", 1230, 1, "周阿婆 · 锯短竹架"], ["record", 1380, 2, "小陆 · 录河声"],
		["fold", 2180, 1, "小舟 · 折纸船"], ["ticket", 175, 1, "阿诚 · 船票打孔"],
		["hop", 2350, 1, "巷口 · 跳房子"], ["chess", 2750, 1, "树下 · 残局象棋"],
	],
	"future": [
		["wu_bread", 460, 2, "老吴 · 翻麦饼"], ["meal", 360, 2, "扫描取餐"],
		["balance", 2120, 1, "小满 · 灯船配重"], ["stickers", 3760, 1, "小女孩 · 贴灯纸"],
		["dog", 1360, 1, "郑伯 · 喂胖狗"], ["skip", 4045, 1, "静水岸边 · 打水漂"], ["remote", 1990, 1, "试航湾 · 遥控小灯船"],
	],
}

const TITLES = {
	"bread": "阿秀摊 · 烙麦饼",
	"wu_bread": "老吴摊 · 烙麦饼",
	"stove": "陈家灶台 · 吹旺湿柴",
	"saw": "老市集 · 锯短竹架",
	"fold": "河岸 · 折纸船",
	"record": "河街 · 录河声",
	"ticket": "旧渡口 · 船票打孔",
	"balance": "试航湾 · 灯船配重",
	"stickers": "河岸灯架 · 贴灯纸",
	"fish": "西埠头 · 垂钓",
	"shuttle": "巷口 · 踢毽子",
	"hop": "老街巷口 · 跳房子",
	"chess": "柳树下 · 残局象棋",
	"dog": "河畔 · 喂胖狗",
	"skip": "静水岸边 · 打水漂",
	"remote": "试航湾 · 遥控小灯船",
	"meal": "智能餐柜 · 扫码取餐",
	"modern.push": "河岸 · 推长桌就位",
}

const ActivityPanelScript = preload("res://scripts/ancient/activity_panel.gd")
const ActivityWorld = preload("res://scripts/ancient/activity_world.gd")
const ModernGames := {
	"saw": preload("res://scripts/ancient/minigames/saw_game.gd"),
	"record": preload("res://scripts/ancient/minigames/river_record_game.gd"),
	"fold": preload("res://scripts/ancient/minigames/paper_fold_game.gd"),
	"ticket": preload("res://scripts/ancient/minigames/ticket_desk_game.gd"),
}
const FlatbreadGame = preload("res://scripts/ancient/minigames/flatbread_game.gd")
const WuBreadGame = preload("res://scripts/ancient/minigames/wu_flatbread_game.gd")
const BallastGame = preload("res://scripts/ancient/minigames/lantern_ballast_game.gd")
const StickerGame = preload("res://scripts/ancient/minigames/lantern_sticker_game.gd")
const FutureGames := {
	"meal": preload("res://scripts/ancient/minigames/meal_scanner_game.gd"),
	"balance": BallastGame,
	"stickers": StickerGame,
	"dog": preload("res://scripts/ancient/minigames/dog_feeding_game.gd"),
}
const HearthFireGame = preload("res://scripts/ancient/minigames/hearth_fire_game.gd")

# Four verified legal 2-move Xiangqi checkmates (红方先行，二步绝杀).
const ResidentGames := {
	"fish": preload("res://scripts/ancient/minigames/fishing_game.gd"),
	"shuttle": preload("res://scripts/ancient/minigames/shuttle_game.gd"),
	"hop": preload("res://scripts/ancient/minigames/hopscotch_game.gd"),
	"chess": preload("res://scripts/ancient/minigames/xiangqi_game.gd"),
	"skip": preload("res://scripts/ancient/minigames/stone_skip_game.gd"),
	"remote": preload("res://scripts/ancient/minigames/remote_lantern_game.gd"),
}
var journey
var id := ""
var progress := 0.0
var push_mouse:=false
var textures: Dictionary = {}
var panel: Control
var world
var minigame: RefCounted

func game():
	return journey.game

func author(level) -> void:
	for entry in SITES.get(level.map_id, []):
		journey.mark(level, "activity." + entry[0], entry[1], entry[2], entry[3])

func enter_map(level: Node3D) -> void:
	if id != "":
		cancel()
	if world == null:
		world = ActivityWorld.new(game())
	world.enter_map(level)

func handles_pointer() -> bool:
	return minigame != null or id=="modern.push"

func knows(action: String) -> bool:
	return action.begins_with("activity.")

func available(action: String) -> bool:
	var key := action.trim_prefix("activity.")
	var state = game().state
	var f: Dictionary = state.facts
	match key:
		"bread":
			return state.step >= 2 and state.step < 7
		"fish", "shuttle", "hop", "chess", "skip", "remote":
			return true
		"stove":
			return state.step in [13, 14] and not state.results.has("activity.stove") and not state.ancient_trace("hearth_fire_lit", false)
		"record", "fold":
			return f.get("modern.started", false) and not f.get("modern." + key, false)
		"ticket":
			return f.get("modern.crisis", false) and not f.get("modern.ticket", false) and not state.results.has("activity.ticket") and not state.choices.has("modern.ferry")
		"saw":
			return not state.results.has("activity.saw") and (not f.get("modern.crisis", false) or f.get("modern.branch_done", false))
		"meal":
			return not state.results.has("activity.meal") and state.trace("future", "meal_pickup") == null and f.get("modern.complete", false) and (not f.get("future.alarm", false) or f.get("future.power_on", false))
		"wu_bread":
			return f.get("modern.complete", false) and (not f.get("future.alarm", false) or f.get("future.power_on", false))
		"balance":
			return f.get("future.archive_seen", false)
		"stickers":
			return f.get("future.power_on", false)
		"dog":
			return f.get("future.lantern_lit", false)
	return false

func start(action: String) -> void:
	var key := action.trim_prefix("activity.")
	if key in ["record", "fold"]:
		game().speak("modern." + key, begin.bind(key))
	else:
		begin(key)

func _era_for(key: String) -> String:
	if key in ["bread", "fish", "shuttle"]:
		return "ancient"
	if key == "stove":
		return "workshop"
	if key in ["saw", "record", "fold", "ticket", "hop", "chess", "modern.push"]:
		return "modern"
	return "future"

func begin(key: String) -> void:
	if key == "wu_bread":game().sound.cue("gas_ignite")
	id = key
	progress = 0.0
	push_mouse=false
	game().mode = game().Mode.ACTIVITY
	game().player.controllable = (id == "record")

	var marker = game().level.marker("activity." + id)
	var world_x: float = marker.position.x if marker else game().player.position.x / 40.0
	world.begin(id, world_x)
	if ResidentGames.has(key):
		minigame = ResidentGames[key].new(game())
		return
	if ModernGames.has(key):
		minigame = ModernGames[key].new(game())
		return
	if FutureGames.has(key):
		minigame = FutureGames[key].new(game())
		return
	match key:
		"wu_bread":
			minigame = WuBreadGame.new(game())
		"bread":
			minigame = FlatbreadGame.new(game())
		"stove":
			minigame = HearthFireGame.new(game())
	if minigame:
		return

	prepare_display()
	panel.configure_era(_era_for(id), true, false, false)
	panel.title_lbl.text = TITLES.get(id, "")
	panel.visible = true
	refresh()

func finish(message: String, acknowledge := true) -> void:
	var completed := id
	cancel()
	if acknowledge and ActivityWorld.REACTIONS.has(completed):
		world.react(completed)
	elif not message.is_empty():
		game().hud.notify(message)
	game().save_pending = true

func cancel() -> void:
	id = ""
	if minigame:
		minigame.cancel()
		minigame = null
	if is_instance_valid(panel):
		panel.visible = false
		panel.clear_stage()
	if world:
		world.cancel()
	game().mode = game().Mode.EXPLORE
	game().player.controllable = true

func prepare_display() -> void:
	if is_instance_valid(panel):
		return
	panel = ActivityPanelScript.new()
	game().hud.add_child(panel)

func texture(dir: String, stem: String) -> Texture2D:
	var path := ("res:" + "//art/cosart/").path_join(dir).path_join(stem + ".png")
	if not textures.has(path):
		textures[path] = load(path) as Texture2D
	return textures[path]

func refresh() -> void:
	game().hud.prompt.text = ""
	panel.badge_lbl.text = "进度 %d%%" % int(progress * 100.0)
	panel.status_lbl.text = "协力把木长桌推到河岸灯位"
	panel.hint_lbl.text = "按住 E / 左键 · 推长桌    Esc · 取消"
	panel.set_gauge(true, progress, 0.0, 0.0, "bar", false, Color("e6b868"))

func tick(delta: float) -> void:
	if minigame:
		if ResidentGames.has(id):
			minigame.tick(delta)
		elif ModernGames.has(id):
			minigame.tick(delta)
			_settle_modern()
		elif FutureGames.has(id):
			minigame.tick(delta)
			_settle_future()
		elif id in ["bread", "wu_bread"]:
			minigame.tick(delta)
		elif minigame.tick(delta):
			world.record(id, true)
			finish("")
		return
	if id == "modern.push":
		panel.tick_fx(delta)
		var pushing := Input.is_action_pressed("ancient_interact") or push_mouse
		if pushing:
			var prev_step := int(progress * 3.0)
			progress = move_toward(progress, 1.0, delta / 2.4)
			game().player.artwork.flip_h = false
			if game().player.artwork.animation != &"walk" or not game().player.artwork.is_playing():
				game().player.artwork.play(&"walk")
			game().player.teleport_to(Vector2(2260.0 + progress * 240.0, 364))
			if int(progress * 3.0) > prev_step and progress < 1.0:
				game().sound.cue("chair_move", 0.08, 300)
		elif game().player.artwork.animation != &"idle":
			game().player.artwork.play(&"idle")
		if progress >= 1.0:
			game().player.artwork.play(&"idle")
			game().sound.cue("chair_move")
			journey.set_fact("modern.push")
			finish("长桌就位，把三盏灯摆上。")
			return
		refresh()

func _settle_modern() -> void:
	var trace: Dictionary = minigame.outcome
	if trace.is_empty():
		return
	var state = game().state
	match id:
		"saw":
			state.set_trace("modern", "sawed_bamboo", trace)
			world.record(id, true)
			finish("竹架短了两指，刚好放得进。")
		"record":
			state.set_trace("modern", "river_soundscape", trace)
			var timeline := []
			for index in trace.timeline_order:
				var clip: Dictionary = trace.clips[index]
				timeline.append({"source": clip.source, "offset": clip.offset})
			state.results["modern.recorded"] = timeline
			journey.set_fact("modern.record")
			finish("小陆：晚饭就放这段河岸声景。", false)
		"fold":
			state.set_trace("modern", "paper_boat", trace)
			state.results["modern.paper_angle"] = 8 + int(round(trace.crease_deviation * 15))
			journey.set_fact("modern.fold")
			world.apply(id)
			finish("纸船折好了。小舟把它收进书包。")
		"ticket":
			state.set_trace("modern", "ticket_punching", trace)
			journey.set_fact("modern.ticket")
			world.record(id, trace.passengers_served)
			var closing := "阿诚：人都送到了，末班船赶上暮色开。" if trace.ending_variant == "last_ferry_sunset" else "阿诚：窗口的灯还亮着，慢慢来，末班船等着呢。"
			finish(closing, false)

func _settle_future() -> void:
	var trace: Dictionary = minigame.outcome
	if trace.is_empty():
		return
	var state = game().state
	match id:
		"meal":
			state.set_trace("future", "meal_pickup", trace)
			world.record(id, true)
		"balance":
			state.set_trace("future", "lantern_ballast", trace)
			var slots := []
			for item in trace.items:
				slots.append(item.slot)
			state.results["future.balance"] = slots
			world.apply(id)
		"stickers":
			state.set_trace("future", "lantern_stickers", trace.layout)
			var ids := []
			for sticker in trace.layout:
				ids.append(sticker.sticker_id)
			state.results["future.stickers"] = ids
			game().journey_visuals.update_stickers()
		"dog":
			state.set_trace("future", "dog_feeding", trace)
	finish("", id != "dog")

func restart_ancient() -> void:
	var key := id
	cancel()
	begin(key)

func input(event: InputEvent) -> void:
	if minigame:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			if minigame.has_method("consume_escape") and minigame.consume_escape():return
			if id=="stove" and minigame.finish_on_exit():
				world.record(id,true)
				finish("")
				return
			if id in ["saw","fold"] and minigame.finish_on_exit():
				_settle_modern()
				return
			if id in ["meal", "dog"]:
				minigame.finish_on_exit()
				if not minigame.outcome.is_empty():
					_settle_future()
					return
			if id=="bread":minigame.finish_on_exit()
			cancel()
		elif id in ["bread", "wu_bread"]:
			if minigame.input(event):
				var reaction: String = minigame.reaction
				if id=="wu_bread":
					var state = game().state
					var trace: Dictionary = minigame.make_trace(state.trace("future","flatbread",{}))
					state.set_trace("future","flatbread",trace)
					world.record(id,minigame.compatibility_score)
				finish("", false)
				game().activity_reaction(reaction, world.site)
		else:
			minigame.input(event)
			if ModernGames.has(id):
				_settle_modern()
			elif FutureGames.has(id):
				_settle_future()
		return
	if id=="modern.push" and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		push_mouse=event.pressed
		return
	if not event is InputEventKey or event.echo or not event.pressed:
		return
	if event.physical_keycode == KEY_ESCAPE:
		cancel()
