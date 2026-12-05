extends SceneTree

const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
const Fold = preload("res://scripts/ancient/minigames/paper_fold_game.gd")
const Record = preload("res://scripts/ancient/minigames/river_record_game.gd")
const WuBread = preload("res://scripts/ancient/minigames/wu_flatbread_game.gd")
const Meal = preload("res://scripts/ancient/minigames/meal_scanner_game.gd")
const Ballast = preload("res://scripts/ancient/minigames/lantern_ballast_game.gd")
const Stickers = preload("res://scripts/ancient/minigames/lantern_sticker_game.gd")
const Rules = preload("res://scripts/ancient/minigames/xiangqi_rules.gd")
const Ticket = preload("res://scripts/ancient/minigames/ticket_desk_game.gd")
const Life = preload("res://scripts/ancient/life_loop.gd")

var game
var activities
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func press(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event, true)

func enter_activity(key: String) -> void:
	var marker = game.level.marker("activity." + key)
	game.place_player(marker.position.x * 40.0, game.state.floor_id)
	check(game.nearest() == marker, key + " is reachable through its world marker.")
	game.interact(marker)
	for page in range(40):
		if game.mode != game.Mode.DIALOGUE:
			break
		game.next_page()
	check(activities.id == key and game.mode == game.Mode.ACTIVITY, key + " starts through normal interaction.")

func click(stage: Control, at: Vector2, button: MouseButton, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.position = stage.get_global_transform_with_canvas() * at
	event.button_index = button
	event.pressed = pressed
	root.push_input(event, true)

func drag(stage: Control, at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = stage.get_global_transform_with_canvas() * at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)

func landmark(id: String) -> void:
	var marker = game.level.marker(id)
	game.place_player(marker.position.x * 40.0, game.state.floor_id)
	game.interact(marker)

func simulate(seconds: float) -> void:
	for frame in range(roundi(seconds * 60)):
		if game.mode != game.Mode.ACTIVITY:
			return
		game.update_activity(1.0 / 60.0)

func check_modern_puzzle_validation() -> void:
	var saved = game.state
	var state_before: Dictionary = saved.traces.duplicate(true)
	check(not saved.set_trace("modern","crisis_board",{"matches":{"patient":"cart"},"boarding":63,"all_settled":false}),
		"The manifest schema never accepts a rejected elder.")
	check(not saved.set_trace("modern","crisis_board",{"matches":{"motion":"ginger"},"boarding":40,"all_settled":false}),
		"The manifest schema derives the final seat count from its pairings.")
	check(not saved.set_trace("modern","archive_links",{"rubbing":"keeper"}),
		"The archive schema validates which evidence actually answers a question.")
	check(saved.traces == state_before, "Rejected puzzle traces leave the previous checkpoint intact.")

func check_save_traces() -> void:
	check_modern_puzzle_validation()
	check(not game.state.set_trace("future","power_diagnosis",{"measured":[4,5],"isolated":[2,4,5],"mistakes":0,"zero_mistake":true,"power_balance":[0.67,0.76,0.63]}),
		"A saved balance cannot claim exact isolation when a healthy branch is cut.")
	check(not game.state.set_trace("future","quiet_corner_settings",{"box":1,"speaker":2,"chair":1,"lamps":[1.0,2.0,1.0]}),
		"Out-of-range streetlight settings cannot poison the trace.")
	var save = game.state
	var legacy: Dictionary = save.read_save(save.path)
	legacy.erase("traces")
	var legacy_path := "user://activity_world_legacy_test.json"
	var file := FileAccess.open(legacy_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var legacy_state = load("res://scripts/ancient/save_state.gd").new()
	legacy_state.path = legacy_path
	check(legacy_state.load_save() and legacy_state.traces.is_empty(), "Version 2 checkpoints without traces still load.")
	var bad: Dictionary = save.traces.duplicate(true)
	bad.ancient.boat_mooring.dock_offset = NAN
	check(not save.set_ancient_trace("boat_mooring", bad.ancient.boat_mooring), "The trace setter rejects non-finite boat data.")
	check(not save.set_ancient_trace("hearth_fire_lit", "true"), "The trace setter rejects an invalid hearth flag.")
	check(save.save() == OK and save.save() == OK, "A second atomic save leaves a valid trace backup.")
	var expected := JSON.stringify(save.read_save(save.path).traces)
	file = FileAccess.open(save.path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	save.traces.clear()
	check(save.load_save() and JSON.stringify(save.traces) == expected, "The backup restores all eras when the primary is corrupted.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))

func check_run_seeds() -> void:
	var run_script=load("res://scripts/ancient/minigames/ancient_run.gd")
	var first=run_script.new(12)
	var second=run_script.new(172)
	var reset=run_script.new(12)
	var sample:int=first.rng.randi()
	check(sample==reset.rng.randi() and sample!=second.rng.randi(),"Round variation can be reproduced while distinct seeds choose different samples.")

func cast_at(fish,id:String) -> void:
	var pick:Vector2=Vector2.ZERO
	press(KEY_SPACE)
	simulate(0.73)
	for item in fish.schools:
		if item.id==id:
			pick=item.point
			break
	drag(fish.stage,pick)
	press(KEY_SPACE,false)
	check(fish.hook.is_equal_approx(pick),"Charge changes the casting arc without moving the landing point.")

func steer(fish, chase_box:bool) -> void:
	var seek_box:=false
	for frame in range(1100):
		if fish.phase!=fish.Phase.FIGHT:break
		if chase_box and fish.chest_active and not fish.chest_ready and fish.catch_meter>0.43:
			seek_box=true
		if fish.chest_ready or fish.catch_meter<0.14:seek_box=false
		var target:float=fish.chest_y if seek_box else fish.fish_y
		var speed:float=0.0 if seek_box else fish.fish_velocity
		var lift:bool=fish.bar_velocity>speed+(target-fish.bar)*6
		if fish.held!=lift:press(KEY_SPACE,lift)
		simulate(1.0/60.0)
	press(KEY_SPACE,false)

func hook_meme(fish,id:String) -> bool:
	# Replay the seeded anomaly with ordinary casts until it rolls the desired encounter.
	for sample in range(64):
		fish.rng.seed=sample
		fish.casts=fish.event_wait-1
		cast_at(fish,"mandarin")
		simulate(1.17)
		if fish.phase==fish.Phase.FIGHT and fish.catch_id==id:return true
		press(KEY_R)
	return false

func check_fishing_v2() -> void:
	enter_activity("fish")
	var fish=activities.minigame
	press(KEY_E)
	check(fish.bait==1,"Cycling changes the active bait.")
	press(KEY_Q)
	for i in range(6):
		cast_at(fish,"crucian")
		simulate(1.17)
		steer(fish,false)
		check(fish.tier==int((i+1)*0.5),"Catches unlock the four tiers in pairs.")
	press(KEY_Z)
	press(KEY_X)
	check(fish.widening and fish.magnetic and fish.points==2,"Catch points purchase both permanent session upgrades.")
	var whale_found:=hook_meme(fish,"egg_deepseek_whale")
	check(whale_found,"A scheduled anomaly can produce the blue whale.")
	if whale_found:
		for frame in range(70):
			if fish.whale_thinking:break
			simulate(1.0/60.0)
		var resting:float=fish.fish_y
		simulate(0.42)
		check(fish.whale_thinking and is_equal_approx(resting,fish.fish_y),"The whale visibly holds still through its thinking beat.")
		for frame in range(48):
			if not fish.whale_thinking:break
			simulate(1.0/60.0)
		simulate(0.20)
		check(not fish.whale_thinking and absf(fish.fish_velocity)>0.65,"The whale surges after thinking.")
		steer(fish,false)
		var odds:Dictionary=game.state.ancient_trace("fishing_oddities",{})
		check(odds.has("egg_deepseek_whale"),"An actual Meme landing writes to the separate oddities ledger.")
		press(KEY_TAB)
		press(KEY_RIGHT)
		check(fish.book and fish.odd_page,"Oddities have their own keyboard-accessible page.")
		press(KEY_TAB)
	var dragon_found:=hook_meme(fish,"egg_meme_yellow_dino")
	check(dragon_found,"A scheduled anomaly can produce the yellow dinosaur.")
	if dragon_found:
		var deep:=0
		for frame in range(120):
			if fish.fish_y>0.67:deep+=1
			simulate(1.0/60.0)
		check(deep>38,"The yellow dinosaur spends most of its effort near the bottom of the slot.")
	press(KEY_ESCAPE)

func check_resident_ancient() -> void:
	check_run_seeds()
	enter_activity("fish")
	var fish=activities.minigame
	check(fish.schools.size()>=12,"All three waters immediately show visible targets.")
	fish.rng.seed=117
	cast_at(fish,"crucian")
	check(fish.phase==fish.Phase.CAST and fish.bite_delay>=0.6 and fish.bite_delay<=1.2,"A cast lands by a target and hooks inside the short window.")
	simulate(1.2)
	check(fish.phase==fish.Phase.FIGHT,"The near cast reaches the real fight.")
	press(KEY_SPACE)
	simulate(0.18)
	check(fish.bar_velocity<0,"Holding accelerates the box upward.")
	press(KEY_SPACE,false)
	steer(fish,false)
	check("crucian" in game.state.ancient_trace("fishing_collection",[]),"An actual covered fish lands and expands the guide.")
	check(game.state.life_loop().items.crucian.count==1,"The same catch enters the satchel exactly once.")
	cast_at(fish,"crucian")
	simulate(1.16)
	steer(fish,false)
	check(int(fish.stats.orders)==1 and int(fish.stats.goal)==1,"The fisherman rotates commissions on actual catches.")
	press(KEY_TAB)
	var paused:float=fish.age
	simulate(3.0)
	check(fish.age==paused,"Reading the guide pauses physics without resetting a session.")
	press(KEY_ESCAPE)
	check(not fish.book and activities.minigame==fish and game.mode==game.Mode.ACTIVITY,"Escape closes only the fishing catalogue.")
	press(KEY_B)
	press(KEY_TAB)
	fish.stats.goal=2
	cast_at(fish,"mandarin")
	simulate(1.16)
	check(fish.phase==fish.Phase.FIGHT and fish.catch_id=="mandarin","Bridge fish fight after actual targeting.")
	steer(fish,true)
	check(fish.stats.treasures.size()>0 and int(fish.stats.orders)==2,"Hooked treasure is banked together with the landed fish.")
	check(game.state.life_loop().coins>=5,"A landed chest pays real river-street coins.")
	var intact:Dictionary=fish.stats.treasures.duplicate()
	cast_at(fish,"mandarin")
	simulate(1.12)
	if fish.phase==fish.Phase.FIGHT:
		fish.chest_ready=true
		fish.catch_meter=0.02
		fish.bar=0.88
		fish.fish_y=0.1
		simulate(0.19)
	check(fish.stats.treasures==intact,"Dropping the fish cannot bank a primed chest.")
	check(game.level.has_node("ActivityResults/fish"),"New river fish appear in the world.")
	simulate(73.0)
	check(fish.phase==fish.Phase.READY and game.mode==game.Mode.ACTIVITY,"The quay stays open without any fixed shift timer.")
	press(KEY_ESCAPE)
	enter_activity("shuttle")
	var shuttle = activities.minigame
	press(KEY_W)
	for frame in range(120):
		drag(shuttle.stage, Vector2(shuttle.x, 290))
		simulate(1.0 / 60.0)
		if shuttle.dy < 0 and shuttle.height > 22 and shuttle.height < 39:
			press(KEY_E)
			break
	var record: Dictionary = game.state.ancient_trace("shuttlecock_records", {})
	check(record.get("max_combo", 0) == 1 and "high_spin" in record.get("special_chains", []), "A high kick followed by a legal turn kick unlocks the special chain.")
	simulate(2.0)
	check(not shuttle.active, "Uncaught shuttle lands.")
	click(shuttle.stage, Vector2(166,343), MOUSE_BUTTON_LEFT)
	check(shuttle.active and shuttle.combo == 0, "The next round starts immediately with the mouse.")
	simulate(71.0)
	check(shuttle.run.reviewing and int(shuttle.run.elapsed)==70, "A resident round reaches a deliberate results screen at seventy seconds.")
	press(KEY_R)
	check(activities.minigame!=shuttle and activities.minigame.run.phase==0, "Replay starts a fresh resident round.")
	press(KEY_ESCAPE)

func check_xiangqi() -> void:
	var board := Rules.position([[4,0,-1],[4,9,1],[4,6,7],[1,7,4],[1,6,7],[2,8,6],[2,5,-7],[2,6,7],[6,5,3]])
	check(not Rules.legal(board,Vector2i(64,47),Rules.RED), "A blocked horse cannot jump its leg.")
	check(Rules.legal(board,Vector2i(74,47),Rules.RED), "A cannon can capture with one screen.")
	check(not Rules.legal(board,Vector2i(74,56),Rules.RED), "The cannon cannot capture its screen.")
	check(not Rules.legal(board,Vector2i(51,31),Rules.RED), "Red elephants cannot cross the river.")
	board = Rules.position([[4,0,-1],[4,9,1],[4,6,5]])
	check(not Rules.legal(board,Vector2i(58,57),Rules.RED), "A move cannot expose facing kings.")
	enter_activity("chess")
	var chess = activities.minigame
	press(KEY_H)
	check(chess.hint_level == 1 and chess.highlight == -1, "Hint one offers a tactical idea.")
	click(chess.stage, Vector2(506,308), MOUSE_BUTTON_LEFT)
	check(chess.hint_level == 2 and chess.highlight >= 0, "Hint two marks a legal starting piece.")
	for puzzle in range(4):
		check(Rules.force_mate(chess.board, Rules.RED, 3 if puzzle == 3 else 2), "All four puzzle setups admit a tactical win.")
		if puzzle == 3:
			check(not Rules.force_mate(chess.board, Rules.RED, 2), "The last puzzle needs a deeper combination against the defender.")
		press(KEY_BRACKETRIGHT)
	var initial: PackedInt32Array = chess.board.duplicate()
	click(chess.stage,chess.at_slot(17),MOUSE_BUTTON_LEFT)
	click(chess.stage,chess.at_slot(8),MOUSE_BUTTON_LEFT)
	simulate(0.24)
	press(KEY_U)
	check(chess.board == initial and chess.history.is_empty(), "Undo restores both turns and the candidate position.")
	press(KEY_ESCAPE)

func give_near(marker_id:String,person:String,id:String) -> void:
	var marker=game.level.marker(marker_id)
	game.place_player(marker.position.x*40.0,1)
	press(KEY_G)
	check(game.current_action=="gift" and game.puzzle.person==person,"The optional gift opens next to "+person)
	if game.current_action=="gift":
		var options:=Life.options(game.state,person)
		check(id in options,"The expected gift is currently available.")
		for i in range(maxi(0,options.find(id))):press(KEY_DOWN)
		press(KEY_ENTER)
	check(game.mode==game.Mode.EXPLORE,"A gift returns control without starting a story lock.")

func check_life_loop() -> void:
	var old:Dictionary=game.state.traces.duplicate(true)
	var old_results:Dictionary=game.state.results.duplicate(true)
	var old_facts:Dictionary=game.state.facts.duplicate(true)
	game.state.traces.ancient.erase(Life.KEY)
	check(game.state.life_loop()==Life.empty(),"Old saves expose an empty satchel without fabricating inventory.")
	game.state.step=2
	game.load_level("ancient","entry")
	press(KEY_I)
	check(game.current_action=="satchel","I opens the satchel in normal exploration.")
	press(KEY_I)
	for entry in [["river_shrimp",12,""],["gold_carp",92,"coin"],["egg_doubao",30,""]]:
		check(Life.catch_landed(game,entry[0],entry[1],entry[2]),"The landed catch is accepted by the trace schema.")
	enter_activity("bread")
	var bread=activities.minigame
	press(KEY_H)
	check(bread.shrimp_recipe and Life.shrimp_recipe(game.state) and not game.state.life_loop().items.has("river_shrimp"),"A real fish offering unlocks the recipe and removes exactly one fish.")
	for order in range(2):
		var target_heat:float=0.84 if order==0 else 0.69
		press(KEY_Q)
		press(KEY_E)
		if order==1:
			press(KEY_R)
			press(KEY_V)
			check(bread.pans[0].toppings==11,"The second order accepts the unlocked shrimp garnish.")
		simulate(target_heat/0.2684)
		press(KEY_SPACE)
		simulate(target_heat/0.2684+0.49)
		var before:int=game.state.life_loop().goodwill
		press(KEY_ENTER)
		check(int(game.state.life_loop().goodwill)-before==order+1,"A shrimp plate pays double goodwill.")
	press(KEY_ESCAPE)
	check(game.state.life_loop().items.bread_shrimp.count==1 and game.state.ancient_trace("flatbread").latest_batch[-1].toppings==11,"The shrimp plate is both satchel stock and a compatible saved physical loaf.")
	give_near("guard","shen","bread_plain")
	check(game.state.life_loop().gifts_given.has("shen:bread_plain"),"Shen accepts a warm pancake.")
	Life.catch_landed(game,"crucian",26,"")
	give_near("rope","zhou","crucian")
	check(game.state.life_loop().bait_uses==3,"Zhou gives three usable secret baits.")
	game.load_level("workshop","entry")
	give_near("bamboo","anan","egg_doubao")
	check(game.state.life_loop().items.egg_doubao.count==1 and "egg_doubao" not in Life.options(game.state,"anan"),"Showing a Meme preserves the keepsake and cannot be repeated for goodwill.")
	game.load_level("ancient","entry")
	var shop_marker=game.level.marker("ancient.shop")
	game.place_player(shop_marker.position.x*40.0,1)
	var sale_before:int=game.state.life_loop().coins
	press(KEY_E)
	check(game.current_action=="river_shop","The teahouse marker opens the actual shop.")
	if game.current_action=="river_shop":press(KEY_ENTER)
	check(game.state.life_loop().coins==sale_before+18 and not game.state.life_loop().items.has("gold_carp"),"The shop sells a 70 cm-plus king fish at the upper price.")
	var data:=Life.read(game.state).duplicate(true)
	data.coins=0
	Life.save(game,data)
	check(not Life.sell(game,"egg_doubao",false) and not Life.buy(game,"magnet"),"Collectibles cannot be sold and insufficient funds cannot buy a tool.")
	data.coins=200
	data.goodwill=30
	Life.save(game,data)
	press(KEY_RIGHT)
	for i in range(5):
		click(game.puzzle.stage,game.puzzle._gear_row(i).get_center(),MOUSE_BUTTON_LEFT)
	check(game.state.life_loop().upgrades.size()==5 and game.state.life_loop().coins==105 and game.state.life_loop().goodwill==12,"All five shop tools are paid in both currencies and unlock only once.")
	press(KEY_ESCAPE)
	enter_activity("fish")
	var fish=activities.minigame
	check(fish.long_rod and fish.widening and fish.permanent_magnet,"The three fishing tools are active when entering a new session.")
	press(KEY_Q)
	cast_at(fish,"crucian")
	check(fish.gift_bait and game.state.life_loop().bait_uses==2,"Selecting secret bait consumes one of Zhou’s gifted uses on a cast.")
	press(KEY_ESCAPE)
	enter_activity("bread")
	check(is_equal_approx(activities.minigame._gold_allowance(),0.09),"The spatula widens the regular flip window before fever.")
	press(KEY_ESCAPE)
	check(game.state.save()==OK,"The complete life loop saves to disk.")
	var saved:Dictionary=game.state.read_save(game.state.path)
	check(saved.traces.ancient.life_loop==JSON.parse_string(JSON.stringify(game.state.life_loop())),"Shop, gifts, resources and the recipe survive disk round-trip.")
	game.state.traces=old
	game.state.results=old_results
	game.state.facts=old_facts

func run() -> void:
	game = load("res://scenes/ancient/chapter.tscn").instantiate()
	game.startup_mode = "new"
	game.state.path = "user://activity_world_test.json"
	root.add_child(game)
	await process_frame
	activities = game.journey.activities
	game.state.step = 2
	check(game.load_level("ancient", "entry"), "Ancient market opens.")
	check_resident_ancient()
	check_fishing_v2()
	check_life_loop()
	enter_activity("bread")
	var bread=activities.minigame
	press(KEY_Q)
	press(KEY_ESCAPE)
	check(not game.state.results.has("activity.bread") and game.state.ancient_trace("flatbread")==null,"Unserved dough is never counted as stock.")
	enter_activity("bread")
	bread=activities.minigame
	var pot:Vector2=bread.SKILLETS[0]
	click(bread.stage,bread.BASIN.get_center(),MOUSE_BUTTON_LEFT)
	drag(bread.stage,pot)
	click(bread.stage,pot,MOUSE_BUTTON_LEFT,false)
	click(bread.stage,bread.tool_box(0).get_center(),MOUSE_BUTTON_LEFT)
	drag(bread.stage,pot)
	click(bread.stage,pot,MOUSE_BUTTON_LEFT,false)
	check(bread.pans[0].loaded and bread.pans[0].toppings==1,"Dough and oil drag onto a real skillet.")
	simulate(3.27)
	click(bread.stage,pot,MOUSE_BUTTON_LEFT)
	click(bread.stage,pot,MOUSE_BUTTON_LEFT,false)
	check(bread.pans[0].side==1 and bread.gold_flips>=1,"Golden timing flips the actual dough.")
	simulate(3.72)
	click(bread.stage,pot,MOUSE_BUTTON_LEFT)
	drag(bread.stage,bread.guest_box(0).get_center())
	click(bread.stage,bread.guest_box(0).get_center(),MOUSE_BUTTON_LEFT,false)
	check(bread.finished_orders==1 and bread.next_order==3,"The first handoff, not a timer, brings two new orders.")
	bread.next_gust=bread.age
	bread.next_dog=bread.age
	simulate(0.45)
	check(bread.wind>0 and bread.dog>0,"A river gust and the stall dog can arrive during a live shift.")
	press(KEY_G)
	check(bread.wind==0,"Fanning restores the affected stove immediately.")
	press(KEY_B)
	check(bread.hearts>0 and int(game.state.ancient_trace("stall_dog_treats",0))==1,"The dog consumes a loose dough treat and records the encounter.")
	press(KEY_1);press(KEY_Q)
	press(KEY_2);press(KEY_Q);press(KEY_E);press(KEY_F)
	simulate(1.0)
	var right_before:float=bread.pans[1].heat[0]
	press(KEY_W)
	simulate(0.5)
	check(bread.pans[0].heat[0]>0.3 and bread.pans[1].heat[0]<right_before+0.03,"One pan keeps cooking while the other leaves the fire.")
	press(KEY_T)
	check(bread.settled,"One delivered pancake lets the player close immediately.")
	press(KEY_ENTER)
	var trace:Dictionary=game.state.ancient_trace("flatbread",{})
	var pantry:Dictionary=game.state.ancient_trace("flatbread_inventory",{})
	check(trace.saved_count==1 and pantry.pieces.size()==1 and pantry.pieces[0].toppings==1,"The same served piece is written once to both compatible views.")
	check(game.level.has_node("ActivityResults/bread/ServedBread") and game.player.controllable,"A plate remains in the world after the reaction.")
	enter_activity("bread")
	bread=activities.minigame
	bread.rng.seed=2
	for dish in range(7):
		var seat:=0
		for i in range(3):
			if bread._pending(bread.guests[i]):
				seat=i
				break
		var guest:Dictionary=bread.guests[seat]
		var target:Vector2=bread.HEAT_WINDOWS[guest.flavor]
		press(KEY_1);press(KEY_Q)
		for ingredient in range(3):
			if int(guest.toppings)&(1<<ingredient):press([KEY_E,KEY_R,KEY_F][ingredient])
		var midpoint:float=(target.x+target.y)*0.5
		for tick in range(350):
			if bread.wind>0:press(KEY_G)
			if bread.pans[0].heat[0]>=midpoint:break
			simulate(1.0/60.0)
		press(KEY_SPACE)
		for tick in range(360):
			if bread.wind>0:press(KEY_G)
			if bread.pans[0].heat[1]>=midpoint:break
			simulate(1.0/60.0)
		click(bread.stage,pot,MOUSE_BUTTON_LEFT)
		drag(bread.stage,bread.guest_box(seat).get_center())
		click(bread.stage,bread.guest_box(seat).get_center(),MOUSE_BUTTON_LEFT,false)
		if dish==2:check(bread.fever>0,"Three matching plates enable fever.")
	check(bread.settled and bread.finished_orders==5 and bread.batch.size()==7,"Five complete customers trigger an unforced shift review.")
	press(KEY_ENTER)

	game.state.step = 5
	landmark("rope")
	var mooring = game.mooring
	press(KEY_2)
	press(KEY_E)
	simulate(1.05)
	press(KEY_E, false)
	var rope_work: float = mooring.work[1]
	var before_release_sag: float = mooring.rope.sag[1]
	press(KEY_Q)
	simulate(0.45)
	press(KEY_Q, false)
	check(mooring.work[1] < rope_work and mooring.rope.sag[1] > before_release_sag, "Paying out at the crest lets the selected stern rope sag.")
	simulate(1.17)
	check("退" in mooring.phase_text, "The wave advisory distinguishes the retreat.")
	click(mooring.stage, Closeups.POSTS[1], MOUSE_BUTTON_LEFT)
	simulate(53.0)
	click(mooring.stage, Closeups.POSTS[1], MOUSE_BUTTON_LEFT,false)
	check(mooring.run.phase==2 and not game.state.facts.get("rope",false),"Final water remains playable before delivery.")
	simulate(18.0)
	check(mooring.run.reviewing and mooring.run.elapsed==70,"Full tidal cycle reaches review without automatic delivery.")
	press(KEY_ENTER);simulate(0.03)
	check(game.state.facts.get("rope", false) and game.state.ancient_trace("boat_mooring") != null, "Both ends auto-tie and record the story fact.")
	var moored = game.level.get_node("Mechanics/MooringRope")
	var boat_z: float = moored.boat.position.z
	check(game.load_level("ancient", "entry"), "The quay reloads.")
	moored = game.level.get_node("Mechanics/MooringRope")
	check(is_equal_approx(boat_z, moored.boat.position.z) and is_equal_approx(moored.sag[0], game.state.ancient_trace("boat_mooring").rope_sag),
		"The quay restores the boat offset and persisted rope curvature.")

	check(game.load_level("workshop", "entry"), "The courtyard loads.")
	check(game.level.has_node("ActivityResults/MarketBreadAtChenTable"), "The served pancake appears at the later courtyard table.")
	game.state.step = 4
	landmark("bamboo")
	for page in range(30):
		if game.mode != game.Mode.DIALOGUE:
			break
		game.next_page()
	var bamboo = game.level.get_node("Mechanics/FishLantern")
	click(bamboo.stage, Closeups.SUPPORTS[0], MOUSE_BUTTON_LEFT)
	click(bamboo.stage, Closeups.CONFIRM.get_center(), MOUSE_BUTTON_LEFT)
	check(not bamboo.choosing and bamboo.selected == 0, "The bamboo supports and confirm affordance are reachable by mouse.")
	click(bamboo.stage, Closeups.SUPPORTS[0], MOUSE_BUTTON_LEFT)
	simulate(0.65)
	click(bamboo.stage, Closeups.SUPPORTS[0], MOUSE_BUTTON_RIGHT)
	var tightness: float = bamboo.tightness
	click(bamboo.stage, Closeups.SUPPORTS[0], MOUSE_BUTTON_LEFT, false)
	simulate(0.30)
	check(bamboo.wraps == 1 and bamboo.tightness <= tightness, "Releasing the brace keeps the completed wrap.")
	press(KEY_D)
	press(KEY_A)
	simulate(0.65)
	press(KEY_D)
	press(KEY_D)
	press(KEY_A, false)
	simulate(54.0)
	press(KEY_W)
	simulate(20.0)
	check(bamboo.run.reviewing and bamboo.run.elapsed==70,"The complete frame includes a finale and seventy-second review.")
	press(KEY_ESCAPE)
	var frame: Dictionary = game.state.ancient_trace("bamboo_frame", {})
	check(frame.get("knot_positions", []).size() == 3 and is_finite(float(frame.get("tilt_angle",NAN))), "The recovered frame keeps all knots and its hand-made tilt.")
	check(is_equal_approx(bamboo.right.rotation_degrees.z, float(frame.get("tilt_angle", 999))), "The finished lantern displays the actual tilt.")
	for page in range(30):
		if game.mode != game.Mode.DIALOGUE:
			break
		game.next_page()

	game.state.step = 13
	enter_activity("stove")
	var fire = activities.minigame
	var start_heat: float = fire.zones[1].heat
	click(fire.stage, Closeups.FIRE_ZONES[1], MOUSE_BUTTON_LEFT)
	drag(fire.stage, Closeups.FIRE_ZONES[1]+Vector2(72,0))
	simulate(1.4)
	check(fire.coughing and fire.zones[1].smoke > 0.62, "Strong breath on damp wood produces choking smoke.")
	var smoke_level: float = fire.zones[1].smoke
	var smoked_heat: float = fire.zones[1].heat
	simulate(0.35)
	check(fire.zones[1].heat < smoked_heat, "Continuing to blow through dense smoke dims the embers.")
	click(fire.stage, Closeups.FIRE_ZONES[1], MOUSE_BUTTON_LEFT, false)
	simulate(1.6)
	check(fire.zones[1].smoke < smoke_level and not fire.coughing and fire.steady == 0.0,
		"Pausing vents the smoke without triggering a completion.")
	press(KEY_A)
	check(fire.selected == 0, "The left zone can be aimed at independently.")
	press(KEY_D)
	for breath in range(12):
		if game.mode != game.Mode.ACTIVITY:
			break
		press(KEY_SPACE)
		simulate(0.85)
		press(KEY_SPACE, false)
		simulate(0.66)
	simulate(30.0)
	press(KEY_F)
	check(fire.run.phase==1 and fire.fuel>0 and fire.zones[1].heat>0.12,"Wet fuel can be placed in the middle act while embers remain recoverable.")
	simulate(21.0)
	press(KEY_F)
	simulate(20.0)
	check(fire.run.reviewing and fire.run.elapsed==70,"Sustaining the fire is a full shift with a review.")
	press(KEY_ESCAPE);simulate(0.03)
	check(game.state.results.has("activity.stove") and game.level.has_node("ActivityResults/stove/BankedFlame") and game.state.ancient_trace("hearth_fire_lit") == true,
		"The actual stove retains heat and the cross-chapter fire flag.")
	check(game.state.save() == OK, "The courtyard checkpoint reaches disk.")
	game.state.results.erase("activity.stove")
	check(game.load_level("workshop", "entry"), "The courtyard checkpoint can be rebuilt from traces alone.")
	check(game.level.has_node("ActivityResults/stove/Embers"), "The fire and its lighting return after re-entry.")
	bamboo = game.level.get_node("Mechanics/FishLantern")
	check(is_equal_approx(bamboo.right.rotation_degrees.z, float(frame.get("tilt_angle", 999))), "The completed fish lantern restores its saved tilt.")

	game.state.step = 17
	check(game.load_level("modern", "entry"), "Modern street opens.")
	enter_activity("saw")
	var saw = activities.minigame
	click(saw.stage, saw.handle(), MOUSE_BUTTON_LEFT)
	drag(saw.stage, saw.handle() + Vector2(76, 85))
	simulate(0.13)
	check(saw.jammed and saw.depth < 0.15, "A fast off-line stroke snags without resetting the cut.")
	drag(saw.stage, saw.handle() - Vector2(20, 55))
	simulate(0.14)
	check(not saw.jammed, "A reverse stroke releases the saw.")
	click(saw.stage, saw.handle(), MOUSE_BUTTON_LEFT, false)
	for stroke in range(4):
		if game.mode != game.Mode.ACTIVITY:
			break
		press(KEY_D)
		simulate(2.25)
		press(KEY_D, false)
		press(KEY_A)
		simulate(1.46)
		press(KEY_A, false)
	check(game.state.trace("modern", "sawed_bamboo", {}).get("cut_smoothness", 1.0) < 1.0,
		"The installed rack retains the cut imperfection.")
	check(not game.level.get_node("Scenery/BambooRack").visible, "The old rack is removed from the street.")
	check(game.level.has_node("ActivityResults/saw/RackInsideShop"), "The cut rack is installed in the foodhall.")
	check_xiangqi()
	enter_activity("hop")
	var hop = activities.minigame
	for course in range(5):
		simulate(6.2)
		for square in hop.targets.duplicate():
			var point: Vector2 = hop.center(square)
			click(hop.stage, point, MOUSE_BUTTON_LEFT)
			click(hop.stage, point, MOUSE_BUTTON_LEFT, false)
			simulate(0.42)
		check(hop.phase == hop.Phase.HOP and hop.blocked == hop.targets, "The tile makes the aimed squares forbidden.")
		click(hop.stage, hop.center(hop.blocked[0]), MOUSE_BUTTON_LEFT)
		check(hop.turn == 0 and hop.just_wrong == hop.blocked[0], "Stepping on a pressed square restarts without losing the tile.")
		for square in hop.order.duplicate():
			check(square not in hop.blocked, "The return sequence bypasses pressed squares.")
			click(hop.stage, hop.center(square), MOUSE_BUTTON_RIGHT if square in hop.DOUBLE[course] else MOUSE_BUTTON_LEFT)
		check(hop.phase == hop.Phase.DONE, "The route includes paired feet, a turn, and retrieving the tile.")
		if course < 4:
			press(KEY_ENTER)
	check(game.state.trace("modern","hopscotch_best_level") == 5, "Five layouts save their highest level.")
	check(game.level.has_node("ActivityResults/hop/ReturnedTile"), "The tile returns to the world chalk grid.")
	press(KEY_ESCAPE)
	check(game.load_level("modern", "entry") and game.level.has_node("ActivityResults/saw/RackInsideShop"), "The installed rack survives a scene reload.")

	game.state.facts["modern.started"] = true
	enter_activity("fold")
	var angles := {}
	for pattern in range(16):
		if pattern > 0:
			activities.begin("fold")
		for step in range(4):
			var alternate := bool(pattern & (1 << (3 - step)))
			var fold = activities.minigame
			if step % 2 == 0:
				click(fold.stage, (Fold.CARD_B if alternate else Fold.CARD_A).get_center(), MOUSE_BUTTON_LEFT)
			else:
				press(KEY_D if alternate else KEY_A)
				press(KEY_SPACE)
			simulate(0.37)
		simulate(1.2)
		var paper: Dictionary = game.state.trace("modern", "paper_boat", {})
		check(game.mode == game.Mode.EXPLORE and paper.get("fold_sequence", []).size() == 4,
			"Every combination folds a complete boat.")
		angles[paper.get("skew_angle", 100)] = true
	check(angles.size() == 16 and not angles.has(100), "The sixteen folds produce distinct saved angles.")
	var tabletop: MeshInstance3D = game.level.get_node("ActivityResults/fold/PaperBoatAtCommunity")
	var paper_appearance: Texture2D = tabletop.material_override.get_shader_parameter("painting")
	check(is_equal_approx(tabletop.rotation_degrees.z, 15), "The modern table restores the signed final skew.")

	game.place_player(1380, 2)
	enter_activity("record")
	var record = activities.minigame
	check(record.stage.compact and game.player.controllable, "Field recording leaves the waterfront walkable.")
	for index in [0, 1, 3]:
		game.place_player(Record.SOURCE_X[index], 2)
		if index == 0:
			click(record.stage, Record.MIC_AREA.position + Vector2(95, 2), MOUSE_BUTTON_LEFT)
			click(record.stage, Record.MIC_AREA.position + Vector2(95, 2), MOUSE_BUTTON_LEFT, false)
		press(KEY_E)
		simulate(1.33)
		press(KEY_E, false)
	check(record.edit and record.clips.size() == 3 and record.clips[0].clipped, "A clipped recording is kept and three sources open the dual-track editor.")
	press(KEY_3)
	press(KEY_A)
	var original: Rect2 = record._clip_boxes()[1]
	var target := Record.GRID.position + Vector2(68, 94)
	click(record.stage, original.get_center(), MOUSE_BUTTON_LEFT)
	drag(record.stage, target)
	click(record.stage, target, MOUSE_BUTTON_LEFT, false)
	check(record.order == [0, 1, 2] and record.pair == [0, 1], "Dragging under a clip stores its layer and the visible order.")
	press(KEY_P)
	var audition: AudioStreamWAV = game.sound.source_audio[0].stream
	check(audition != null and is_equal_approx(audition.get_length(), 4.0), "Two layered clips and one ordered clip make a four-second loop.")
	press(KEY_ENTER)
	var mix: Dictionary = game.state.trace("modern", "river_soundscape", {})
	check(mix.get("layered_pairs") == [[0, 1]] and game.state.results["modern.recorded"].size() == 3, "Trace and legacy list save together.")
	check(not game.state.set_trace("modern", "river_soundscape", {"clips": mix.clips, "timeline_order": [0, 0, 2], "layered_pairs": []}),
		"The checkpoint rejects duplicate timeline indices.")
	game.playing_river_recording = true
	game.journey_visuals.frame(0.0)
	var dinner: AudioStreamWAV = game.sound.source_audio[0].stream
	check(dinner.data == audition.data, "Dinner plays the same ordered and layered loop heard in preview.")
	game.playing_river_recording = false
	game.journey_visuals.frame(0.0)

	game.place_player(175, 1)
	game.state.facts["modern.crisis"] = true
	enter_activity("ticket")
	var ticket = activities.minigame
	for customer in range(6):
		match customer:
			0: press(KEY_SPACE)
			1: click(ticket.stage, Ticket.ACTIONS[1].get_center(), MOUSE_BUTTON_LEFT)
			2: press(KEY_R)
			_: press(KEY_F)
		if customer < 3:
			check(ticket.decision == customer, "Each of the three ticket actions is reachable.")
		press(KEY_ENTER)
	var desk: Dictionary = game.state.trace("modern", "ticket_punching", {})
	check(desk.get("passengers_served") == 6 and desk.get("ending_variant") == "last_ferry_lantern",
		"Friendly corrections still serve every passenger and produce the late-lantern ending.")
	check(game.state.save() == OK, "The modern checkpoint reaches disk.")
	check_save_traces()

	game.state.facts["future.archive_seen"] = true
	check(game.load_level("future", "entry"), "Future waterfront opens.")
	game.journey_visuals.frame(0.0)
	var keepsake: MeshInstance3D = game.journey_visuals.paper
	check(is_instance_valid(keepsake) and is_equal_approx(keepsake.rotation_degrees.z, 15)
		and keepsake.material_override.get_shader_parameter("painting") == paper_appearance,
		"The future exhibit restores both the signed skew and the same folded-paper silhouette.")
	game.state.facts["modern.complete"] = true
	game.place_player(460, 2)
	enter_activity("wu_bread")
	var wu = activities.minigame
	var ancient_bread: Dictionary = game.state.ancient_trace("flatbread")
	check(wu.old_bread == ancient_bread.best_record and "阿秀" in wu.memory_line, "Wu compares against the ancient best bread.")
	simulate(1.0)
	check(is_equal_approx(wu.pans[0].heat[0], 0.25) and wu.pans.size() == 1, "The first Wu bread uses the ancient single-pan rate.")
	click(wu.stage, WuBread.FUTURE_PLATES[0], MOUSE_BUTTON_LEFT)
	check(wu.batch.is_empty() and wu.note_time>0.0,"A raw pancake cannot be served by accidentally clicking the plate.")
	simulate(0.85)
	press(KEY_SPACE)
	simulate(1.85)
	press(KEY_KP_ENTER)
	simulate(1.38)
	var electric: float = wu.pans[0].heat[0]
	var iron: float = wu.pans[1].heat[0]
	check(electric > iron * 2 and wu.pans[0].order != wu.pans[1].order, "Electrical and iron temperatures and orders diverge after onboarding.")
	press(KEY_1)
	press(KEY_W)
	click(wu.stage, WuBread.FUTURE_PANS[1], MOUSE_BUTTON_RIGHT)
	simulate(0.46)
	check(is_equal_approx(wu.pans[0].heat[0], electric) and wu.pans[1].heat[0] > iron, "Residual iron heat cooks after removal while the electric griddle stops.")
	press(KEY_2)
	simulate(2.2)
	press(KEY_SPACE)
	simulate(1.55)
	click(wu.stage, WuBread.FUTURE_PLATES[1], MOUSE_BUTTON_LEFT)
	press(KEY_1)
	press(KEY_SPACE)
	simulate(1.1)
	press(KEY_ENTER)
	var future_bread: Dictionary = game.state.trace("future", "flatbread", {})
	check(future_bread.get("saved_count") == 3 and future_bread.latest_batch[-1].side_a_burn > 0.65, "Wu keeps three imperfect breads and their actual color.")
	check(game.state.results.has("activity.wu_bread") and game.level.has_node("ActivityResults/wu_bread/ServedBread"), "The last Wu bread remains on the restaurant counter.")

	enter_activity("meal")
	var scanner = activities.minigame
	simulate(18.0)
	check(scanner.phase == Meal.Phase.READY, "Leaving a phone idle never times out.")
	click(scanner.stage, Meal.PHONE_HOME, MOUSE_BUTTON_LEFT)
	drag(scanner.stage, Meal.PORT)
	click(scanner.stage, Meal.PORT, MOUSE_BUTTON_LEFT, false)
	simulate(0.61)
	check(scanner.phase == Meal.Phase.OPEN, "Aligning the QR code immediately accepts it and opens the hatch.")
	press(KEY_SPACE)
	simulate(1.34)
	check(game.state.trace("future", "meal_pickup", {}).get("locker_id") == 7 and game.level.has_node("ActivityResults/meal/OpenMealHatch"),
		"The receipt and open hatch remain after collecting the box.")

	game.place_player(2120, 1)
	enter_activity("balance")
	var ballast = activities.minigame
	press(KEY_SPACE)
	press(KEY_ENTER)
	check(ballast.trial_age < 0 and not game.state.results.has("future.balance"), "One part cannot start a trial.")
	press(KEY_BACKSPACE)
	press(KEY_A)
	press(KEY_SPACE)
	press(KEY_3)
	press(KEY_TAB)
	press(KEY_D)
	press(KEY_SPACE)
	press(KEY_ENTER)
	simulate(2.92)
	check(ballast.tipped and ballast.trail.size() > 2, "Offset heavy ballast can ship water without ending the activity.")
	press(KEY_R)
	check(ballast.trial_age < 0 and ballast.slots.count("") == 1, "Recovery returns the original arrangement for adjustment.")
	var pool := Ballast.POOL.position + Vector2(95 * 3 + 40, 25)
	click(ballast.stage, pool, MOUSE_BUTTON_LEFT)
	drag(ballast.stage, Ballast.ORIGIN + Ballast.SLOT_OFFSET[2])
	click(ballast.stage, Ballast.ORIGIN + Ballast.SLOT_OFFSET[2], MOUSE_BUTTON_LEFT, false)
	press(KEY_2)
	press(KEY_SPACE)
	press(KEY_TAB)
	press(KEY_BACKSPACE)
	check(ballast.slots == ["heavy_battery", "waterproof_tape", "lead_weight"], "Part-selection Backspace undoes a placement.")
	press(KEY_4)
	press(KEY_TAB)
	for slot_step in range(3):
		if ballast.selected_slot==2:break
		press(KEY_D)
	press(KEY_DELETE)
	check(ballast.slots == ["heavy_battery", "waterproof_tape", ""], "Delete in slot focus only removes the selected ballast.")
	press(KEY_SPACE)
	check(ballast.slots == ["heavy_battery", "waterproof_tape", "lead_weight"], "A removed ballast part can be installed again.")
	var light := Ballast.profile(["light_battery", "waterproof_tape", ""])
	var heavy := Ballast.profile(["heavy_battery", "waterproof_tape", ""])
	check(heavy.total_weight > light.total_weight and light.accel_factor > heavy.accel_factor,
		"Light and heavy batteries produce different mass and acceleration.")
	press(KEY_ENTER)
	simulate(3.05)
	check(ballast.trial_age >= 2.99 and not ballast.tipped and ballast.velocity.length() > 1, "An adjusted boat runs through three seconds of side current.")
	press(KEY_ENTER)
	var tuning: Dictionary = game.state.trace("future", "lantern_ballast", {})
	check(tuning.get("items", []).size() == 3 and tuning.get("lr_balance", 0) < 0 and tuning.has("drift_tendency"),
		"The three installed parts and live float parameters are saved.")
	check(game.level.has_node("ActivityResults/balance/BoatMooredAfterTrial"), "The approved boat is moored in the scene.")

	game.state.facts["future.power_on"] = true
	enter_activity("stickers")
	var painter = activities.minigame
	var tray := Stickers.TRAY.position + Vector2(29, 18)
	var point := Stickers.FACE.get_center() + Vector2(-49, 6)
	var blank := Stickers.projection_mask([])
	click(painter.stage, tray, MOUSE_BUTTON_LEFT)
	drag(painter.stage, point)
	click(painter.stage, point, MOUSE_BUTTON_LEFT, false)
	press(KEY_E)
	press(KEY_X)
	press(KEY_RIGHT)
	var edited: Dictionary = painter.layout[0]
	check(edited.rotation == 15 and edited.scale > 1 and edited.pos[0] < 0.40, "Mouse drag plus keyboard move, scale and rotate a sticker.")
	var projection := Stickers.projection_mask(painter.layout)
	check(projection.get_image().get_data() != blank.get_image().get_data(), "The wall mask reflects the edited alpha silhouette.")
	for brush in range(1, 6):
		press(KEY_1 + brush)
		press(KEY_SPACE)
	press(KEY_BRACKETLEFT)
	press(KEY_ENTER)
	var saved_layout: Array = game.state.trace("future", "lantern_stickers", [])
	check(saved_layout.size() == 6 and game.state.results["future.stickers"].size() == 6 and saved_layout[0].rotation == 15,
		"The traces and compatibility list preserve all six stickers.")
	check(game.journey_visuals.path_stickers.size() == 6, "The child's tree-side lantern restores the edited layers.")

	enter_activity("skip")
	var skipping = activities.minigame
	press(KEY_2)
	for increment in range(11):
		press(KEY_W)
	press(KEY_SPACE)
	simulate(1.16)
	press(KEY_SPACE, false)
	simulate(2.5)
	check(skipping.hits.is_empty(), "A steep heavy stone plunges without a bounce.")
	press(KEY_1)
	click(skipping.stage, skipping.ORIGIN, MOUSE_BUTTON_LEFT)
	drag(skipping.stage, skipping.ORIGIN + Vector2(-145,24))
	click(skipping.stage, skipping.ORIGIN + Vector2(-145,24), MOUSE_BUTTON_LEFT,false)
	simulate(5.1)
	check(skipping.hits.size() >= 2 and game.state.trace("future","stone_skip_max",0) == skipping.hits.size(),
		"A shallow mouse flick bounces repeatedly and saves the result.")
	press(KEY_ESCAPE)

	enter_activity("remote")
	var remote = activities.minigame
	check(remote.tuning == tuning and remote.projection.get_image().get_data() == Stickers.projection_mask(saved_layout).get_image().get_data(),
		"The night bay reads signed tuning and the exact customized projection mask.")
	check(remote.current_at(remote.GATES[0],0.0).length() < remote.current_at(remote.GATES[2],0.0).length(), "The shortcut has strong cross-current.")
	var start: Vector2 = remote.at
	press(KEY_W)
	simulate(1.75)
	press(KEY_W, false)
	check(remote.at.distance_to(start) > 15.0 and not remote.wake.is_empty(), "Throttle produces motion and golden wake.")
	for gate in remote.GATES:
		remote.at = gate
		remote.velocity = Vector2.ZERO
		simulate(0.03)
	check(game.state.trace("future", "rc_boat_routes_unlocked", []).size() == 4 and game.state.results.has("activity.remote"),
		"The four light gates persist the routes without ending the cruise.")
	remote.at = remote.POSTS[0]
	remote.velocity = Vector2(20,0)
	simulate(0.03)
	check(remote.at.distance_to(remote.POSTS[0]) >= 24 and game.mode == game.Mode.ACTIVITY, "Bridge contact separates without ending the cruise.")
	press(KEY_ESCAPE)
	game.state.facts["future.lantern_lit"] = true
	enter_activity("dog")
	var dog = activities.minigame
	check(dog.era == "future" and dog.heat > 1.17, "Feeding uses the visibly charred last Wu bread.")
	press(KEY_SPACE)
	simulate(1.39)
	press(KEY_ENTER)
	check(dog.phase == 3, "Sitting leaves a quiet scene open until the player leaves.")
	press(KEY_ENTER)
	var fed: Dictionary = game.state.trace("future", "dog_feeding", {})
	check(fed.source_era == "future" and fed.choice == "sit" and fed.consumed_future == 1, "The chosen ending and consumed bread are recorded.")
	var all_traces: Dictionary = game.state.traces.duplicate(true)
	game.state.traces.future.erase("flatbread")
	enter_activity("dog")
	dog = activities.minigame
	check(dog.era == "ancient" and is_equal_approx(dog.heat, WuBread.piece_heat(ancient_bread.latest_batch[-1])),
		"Feeding falls back to the saved ancient appearance.")
	press(KEY_ESCAPE)
	game.state.traces.ancient.erase("flatbread")
	enter_activity("dog")
	dog = activities.minigame
	check(dog.piece.is_empty(), "An empty pantry prepares the affectionate fallback.")
	press(KEY_SPACE)
	simulate(1.35)
	press(KEY_D)
	press(KEY_ENTER)
	check(game.state.trace("future", "dog_feeding", {}).get("source_era", "missing").is_empty(), "Empty stock still reaches the ending.")
	game.state.traces = all_traces

	check(game.state.save() == OK, "The future traces reach disk.")
	check_save_traces()
	check(game.load_level("future", "entry"), "Future waterfront reloads from disk.")
	var future_boat: Node3D = game.level.get_node_or_null("ActivityResults/balance/BoatMooredAfterTrial")
	check(is_instance_valid(future_boat) and is_equal_approx(future_boat.rotation_degrees.z, -float(tuning.lr_balance) * 21),
		"The future ballast tilt restores from the saved parameters.")
	game.state.traces.future.erase("lantern_ballast")
	game.state.results["future.balance"] = [1, 0]
	activities.world.apply("balance")
	future_boat = game.level.get_node_or_null("ActivityResults/balance/BoatMooredAfterTrial")
	check(is_instance_valid(future_boat) and is_equal_approx(future_boat.rotation_degrees.z, 10.5), "The legacy balance slots still restore their old tilt.")
	game.queue_free()
	await process_frame
	# Give the audio mixing thread time to release stopped WAV playbacks.
	await create_timer(0.5).timeout
	print("ACTIVITY_WORLD_RESULT failures=%d" % failures)
	quit(1 if failures else 0)
