extends RefCounted

const FuturePuzzle = preload("res://scripts/ancient/future_puzzle_data.gd")
const ModernPuzzle = preload("res://scripts/ancient/modern_puzzle_data.gd")
const Fish = preload("res://scripts/ancient/minigames/river_fish_catalog.gd")
const Life = preload("res://scripts/ancient/life_loop.gd")
const Watch = preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const FISH := Fish.IDS
const SHUTTLE_CHAINS := ["high_spin", "double_turn", "windward_turn"]
const BOAT_ROUTES := ["calm_bay", "eddy_bend", "rapids_shortcut", "narrow_bridge"]

static func unique_subset(entries: Variant, allowed: Array, numeric := false) -> bool:
	if not entries is Array or entries.size() > allowed.size():
		return false
	var found := []
	for entry in entries:
		if numeric and not number(entry, 0, allowed.size() - 1, true):
			return false
		var key: Variant = int(entry) if numeric else entry
		if key not in allowed or key in found:
			return false
		found.append(key)
	return true

static func valid(data: Variant) -> bool:
	if not data is Dictionary or not json_value(data, 0):
		return false
	var ancient: Variant = data.get("ancient", {})
	if not ancient is Dictionary:
		return false
	if not valid_ancient_puzzles(ancient):
		return false
	var runs: Variant = ancient.get("minigame_runs",{})
	if not runs is Dictionary:return false
	for activity in runs:
		if activity not in ["bread","bamboo","promise","daily.rope","stove","fish","shuttle"]:return false
		var run: Variant = runs[activity]
		if not run is Dictionary or not number(run.get("best"),0,100,true):return false
		if not unique_subset(run.get("goals"),["orders","strong_frame","steady_moor","steady","big_catch","gust_chain"]):return false
		var last: Variant = run.get("last")
		var min_sec := 0.0 if activity in ["bamboo","promise","daily.rope"] else 52.0
		var max_sec := 600.0 if activity == "daily.rope" else 70.0
		if not last is Dictionary or not number(last.get("score"),0,run.best,true) or not number(last.get("seconds"),min_sec,max_sec) or not number(last.get("seed"),0,4294967295,true):return false
	if ancient.has("hearth_fire_lit") and not ancient.hearth_fire_lit is bool:
		return false
	if ancient.has("flatbread") and not valid_flatbread(ancient.flatbread):
		return false
	if ancient.has("bamboo_frame"):
		var frame: Variant = ancient.bamboo_frame
		if not frame is Dictionary or not number(frame.get("stability"), 0, 1) or not number(frame.get("tilt_angle"), -15, 15):
			return false
		var knots: Variant = frame.get("knot_positions")
		if not knots is Array or knots.size() != 3:
			return false
		for knot in knots:
			if not number(knot, -1, 1):
				return false
	if ancient.has("boat_mooring"):
		var boat: Variant = ancient.boat_mooring
		if not boat is Dictionary or not number(boat.get("dock_offset"), 0, 2) or not number(boat.get("rope_sag"), 0, 1):
			return false
		if not boat.get("laozhou_comment_id") in ["steady", "slack", "rough"]:
			return false
	if not unique_subset(ancient.get("fishing_collection", []), FISH):
		return false
	var records: Variant = ancient.get("fishing_records_cm", {})
	if not records is Dictionary:
		return false
	for key in records:
		if key not in FISH or not number(records[key], 1, 100, true):
			return false
	if not valid_stall_traces(ancient) or (ancient.has(Life.KEY) and not valid_life_loop(ancient[Life.KEY])):return false
	if ancient.has(Watch.KEY) and not Watch.valid(ancient[Watch.KEY]):return false
	if ancient.has("shuttlecock_records"):
		var shuttle: Variant = ancient.shuttlecock_records
		if not shuttle is Dictionary or not number(shuttle.get("max_combo"), 0, 2147483647, true):
			return false
		if not unique_subset(shuttle.get("special_chains"), SHUTTLE_CHAINS):
			return false
	return valid_modern(data.get("modern", {})) and valid_future(data.get("future", {}))

static func valid_life_loop(data:Variant) -> bool:
	if not data is Dictionary:return false
	for counter in ["coins","goodwill","bait_uses"]:
		if not number(data.get(counter),0,Life.LIMIT,true):return false
	for group in ["items","upgrades","gifts_given","recipes_unlocked"]:
		if not data.get(group) is Dictionary:return false
	for id in data.items:
		if id not in Fish.IDS and not Fish.EGGS.has(id) and not Life.BREADS.has(id) and not Fish.RELICS.has(id):return false
		var stack:Variant=data.items[id]
		if not stack is Dictionary or not number(stack.get("count"),1,Life.LIMIT,true):return false
		if not number(stack.get("large"),0,int(stack.count) if Life.PRICES.has(id) else 0,true):return false
	for id in data.upgrades:
		if not Life.TOOLS.has(id) or data.upgrades[id]!=true:return false
	for id in data.recipes_unlocked:
		if id!="shrimp" or data.recipes_unlocked[id]!=true:return false
	for gift in data.gifts_given:
		var pair:=str(gift).split(":",true,1)
		if pair.size()!=2 or not Life.PEOPLE.has(pair[0]) or not number(data.gifts_given[gift],1,Life.LIMIT,true):return false
		if pair[1] not in Fish.IDS and not Fish.EGGS.has(pair[1]) and not Life.BREADS.has(pair[1]):return false
	return true

static func valid_stall_traces(ancient:Dictionary) -> bool:
	for key in ["stall_dog_treats","stall_mystery_orders"]:
		if ancient.has(key) and not number(ancient[key],0,2147483647,true):return false
	if ancient.has("fishing_oddities"):
		var oddities:Variant=ancient.fishing_oddities
		if not oddities is Dictionary:return false
		for id in oddities:
			if not Fish.EGGS.has(id) or not number(oddities[id],1,2147483647,true):return false
	if ancient.has("flatbread_inventory"):
		var stock:Variant=ancient.flatbread_inventory
		if not stock is Dictionary or not number(stock.get("first_index"),0,2147483647,true):return false
		var pieces:Variant=stock.get("pieces")
		if not pieces is Array or pieces.size()>64:return false
		for piece in pieces:
			if not valid_flatbread_piece(piece):return false
	if ancient.has("bread_stall_records"):
		var recap:Variant=ancient.bread_stall_records
		if not recap is Dictionary:return false
		for key in ["shifts","best_combo","matched","full_shifts"]:
			if not number(recap.get(key),0,2147483647,true):return false
	if ancient.has("fishing_story"):
		var fish:Variant=ancient.fishing_story
		if not fish is Dictionary or not number(fish.get("goal"),0,2,true) or not number(fish.get("progress"),0,2,true):return false
		for key in ["perfect","records","orders"]:
			if not number(fish.get(key),0,2147483647,true):return false
		for group in ["caught","treasures"]:
			var counts:Variant=fish.get(group)
			if not counts is Dictionary:return false
			for id in counts:
				if id not in (FISH if group=="caught" else Fish.RELICS.keys()) or not number(counts[id],1,2147483647,true):return false
	return true

static func valid_ancient_puzzles(ancient: Dictionary) -> bool:
	var rubbings: Variant = ancient.get("hydrology_rubbings", {})
	if not rubbings is Dictionary:
		return false
	for source in rubbings:
		if source not in ["road","guard","workshop"] or rubbings[source] != true:
			return false
	for key in ["hydrology_deduced", "rope_rescue_completed", "gate_lamps_confirmed"]:
		if ancient.has(key) and not ancient[key] is bool:
			return false
	if ancient.has("hydrology_order") and ancient.hydrology_order != ["workshop","road","guard"]:
		return false
	if ancient.has("white_signal") and ancient.white_signal != ["long","short","short"]:
		return false
	if ancient.has("escort_progress"):
		var escort: Variant = ancient.escort_progress
		if not escort is Dictionary or escort.get("route") not in ["alley","dock"]:
			return false
		if not escort.get("saw_stones") is bool or not escort.get("crossed") is bool:
			return false
	if ancient.has("waterline_carving"):
		var carving: Variant = ancient.waterline_carving
		if not carving is Dictionary or not number(carving.get("height_offset"),-15,15):
			return false
		if not number(carving.get("completion"),0,1) or not number(carving.get("points"),0,5,true):
			return false
		if carving.get("inscription") not in ["己未水记","丙寅水记","永昌守门","鱼灯同渡"]:
			return false
	return true

static func valid_future(future: Variant) -> bool:
	if not future is Dictionary:
		return false
	if not valid_future_puzzles(future):
		return false
	if not number(future.get("stone_skip_max", 0), 0, 500, true) or not number(future.get("stone_skip_distance_m", 0), 0, 10000):
		return false
	if not unique_subset(future.get("rc_boat_routes_unlocked", []), BOAT_ROUTES):
		return false
	if future.has("flatbread") and not valid_flatbread(future.flatbread):
		return false
	if future.has("meal_pickup"):
		var meal: Variant = future.meal_pickup
		if not meal is Dictionary or not meal.get("collected") is bool or not meal.collected or not number(meal.get("locker_id"), 1, 99, true):
			return false
		if not meal.get("receipt_id") is String:
			return false
	if future.has("lantern_ballast") and not valid_ballast(future.lantern_ballast):
		return false
	if future.has("lantern_stickers") and not valid_stickers(future.lantern_stickers):
		return false
	if future.has("dog_feeding"):
		var dog: Variant = future.dog_feeding
		if not dog is Dictionary or not dog.get("source_era") in ["", "ancient", "future"] or not dog.get("choice") in ["sit", "leave"]:
			return false
		if not number(dog.get("bread_heat"), 0, 1.5):
			return false
		for key in ["consumed_ancient", "consumed_future"]:
			if not number(dog.get(key), 0, 2147483647, true):
				return false
	return true

static func valid_future_puzzles(future: Dictionary) -> bool:
	if future.has("power_diagnosis"):
		var power: Variant = future.power_diagnosis
		if not power is Dictionary or not power.get("zero_mistake") is bool:
			return false
		if not number(power.get("mistakes"),0,2147483647,true):
			return false
		for key in ["measured","isolated"]:
			var group: Variant = power.get(key)
			if not group is Array or group.size()>5:
				return false
			var seen := []
			for branch in group:
				if not number(branch,1,5,true) or int(branch) in seen:
					return false
				seen.append(int(branch))
		var balance: Variant = power.get("power_balance")
		if not balance is Array or balance.size() not in [0,3]:
			return false
		for output in balance:
			if not number(output,0.55,1.0):return false
		if not balance.is_empty():
			var beam := FuturePuzzle.balanced(balance)
			if not beam.safe or not beam.uniform or not FuturePuzzle.exact_isolation(power.isolated):
				return false
		if power.zero_mistake and (balance.is_empty() or int(power.mistakes)!=0 or not power.measured.any(func(n):return int(n)==4) or not power.measured.any(func(n):return int(n)==5)):
			return false
	if future.has("quiet_corner_tuned") and not future.quiet_corner_tuned is bool:
		return false
	if future.has("quiet_corner_settings"):
		var quiet: Variant = future.quiet_corner_settings
		if not quiet is Dictionary:
			return false
		for name in ["box","speaker","chair"]:
			if not number(quiet.get(name),0,2,true):return false
		var lamps: Variant = quiet.get("lamps")
		if not lamps is Array or lamps.size()!=3:
			return false
		for level in lamps:
			if not number(level,0.25,1.3):return false
	return true

static func valid_ballast(ballast: Variant) -> bool:
	if not ballast is Dictionary or not number(ballast.get("total_weight"), 0.72, 5.5):
		return false
	if not number(ballast.get("lr_balance"), -1, 1) or not number(ballast.get("drift_tendency"), -1, 1) or not number(ballast.get("accel_factor"), 0.18, 2.2):
		return false
	var items: Variant = ballast.get("items")
	if not items is Array or items.size() not in [2, 3]:
		return false
	var seen := []
	for item in items:
		if not item is Dictionary or not item.get("part_id") in ["heavy_battery", "light_battery", "waterproof_tape", "lead_weight"]:
			return false
		if not number(item.get("slot"), 0, 2, true) or item.slot in seen:
			return false
		seen.append(item.slot)
	return true

static func valid_stickers(layout: Variant) -> bool:
	if not layout is Array or layout.is_empty() or layout.size() > 6:
		return false
	for layer in range(layout.size()):
		var item: Variant = layout[layer]
		if not item is Dictionary or not number(item.get("layer_order"), layer, layer, true):
			return false
		if not number(item.get("sticker_id"), 0, 5, true) or not number(item.get("rotation"), -180, 180) or not number(item.get("scale"), 0.42, 1.45):
			return false
		var pos: Variant = item.get("pos")
		if not pos is Array or pos.size() != 2 or not number(pos[0], 0, 1) or not number(pos[1], 0, 1):
			return false
	return true

static func valid_modern_puzzles(modern: Dictionary) -> bool:
	if not unique_subset(modern.get("crisis_requests",[]),["patient","motion","photos","neighbors","movers"]):
		return false
	if not unique_subset(modern.get("crisis_options",[]),["ginger","panorama","table","cart"]):
		return false
	if not unique_subset(modern.get("archive_evidence",[]),["rubbing","album","relic"]):
		return false
	if modern.has("crisis_board"):
		var board: Variant = modern.crisis_board
		if not board is Dictionary or not board.get("matches") is Dictionary or not board.get("all_settled") is bool:
			return false
		for group in board.matches:
			if not ModernPuzzle.GROUP_OPTION.has(group) or ModernPuzzle.GROUP_OPTION[group] != board.matches[group]:
				return false
		var expected := ModernPuzzle.make_board(board.matches)
		if board.all_settled != expected.all_settled or not number(board.get("boarding"),expected.boarding,expected.boarding,true):
			return false
	if modern.has("crisis_comment") and modern.crisis_comment != "every_group_cared_for":
		return false
	for key in ["echo_relic_found","archive_solved"]:
		if modern.has(key) and not modern[key] is bool:
			return false
	if modern.has("echo_tuning"):
		var tuning: Variant = modern.echo_tuning
		if not tuning is Dictionary or not number(tuning.get("frequency_hz"),380,880) or not number(tuning.get("reflection_angle"),-45,45):
			return false
	var links: Variant = modern.get("archive_links",{})
	if not links is Dictionary:
		return false
	for id in links:
		if not ModernPuzzle.ARCHIVE_LINKS.has(id) or ModernPuzzle.ARCHIVE_LINKS[id] != links[id]:
			return false
	return true

static func valid_modern(modern: Variant) -> bool:
	if not modern is Dictionary or not valid_modern_puzzles(modern):
		return false
	if not number(modern.get("hopscotch_best_level", 0), 0, 5, true):
		return false
	if not unique_subset(modern.get("chess_cleared_puzzles", []), [0,1,2,3], true):
		return false
	if modern.has("sawed_bamboo"):
		var saw: Variant = modern.sawed_bamboo
		if not saw is Dictionary or not number(saw.get("cut_smoothness"), 0, 1) or not number(saw.get("length_deviation"), -0.16, 0.16):
			return false
	if modern.has("paper_boat"):
		var paper: Variant = modern.paper_boat
		if not paper is Dictionary or not number(paper.get("skew_angle"), -25, 25) or not number(paper.get("crease_deviation"), 0, 1):
			return false
		var folds: Variant = paper.get("fold_sequence")
		if not folds is Array or folds.size() != 4:
			return false
		for fold in folds:
			if not fold in ["A", "B"]:
				return false
	if modern.has("ticket_punching"):
		var ticket: Variant = modern.ticket_punching
		if not ticket is Dictionary or not number(ticket.get("passengers_served"), 1, 32, true):
			return false
		if not ticket.get("accuracy_tag") in ["warm_and_careful", "patient_window"]:
			return false
		if not ticket.get("ending_variant") in ["last_ferry_sunset", "last_ferry_lantern"]:
			return false
	return not modern.has("river_soundscape") or valid_soundscape(modern.river_soundscape)

static func valid_soundscape(trace: Variant) -> bool:
	if not trace is Dictionary:
		return false
	var clips: Variant = trace.get("clips")
	if not clips is Array or clips.size() < 2 or clips.size() > 3:
		return false
	var source_ids := ["oil_pan", "river_lap", "ferry_engine", "lantern_paper"]
	var seen := []
	for clip in clips:
		if not clip is Dictionary:
			return false
		var source := source_ids.find(clip.get("source_id"))
		if source < 0 or source in seen or not clip.get("clipped") is bool:
			return false
		seen.append(source)
		if not number(clip.get("clarity"), 0, 1) or not number(clip.get("ambient_mix"), 0, 1):
			return false
		if not number(clip.get("source", source), source, source, true) or not number(clip.get("offset", 0), 0, 7):
			return false
		if not number(clip.get("bleed_source", source), 0, 3, true) or not number(clip.get("bleed_gain", 0), 0, 1):
			return false
	var timeline: Variant = trace.get("timeline_order")
	if not timeline is Array or timeline.size() != clips.size():
		return false
	var indices := []
	for index in timeline:
		if not number(index, 0, clips.size() - 1, true) or int(index) in indices:
			return false
		indices.append(int(index))
	var layers: Variant = trace.get("layered_pairs")
	if not layers is Array or layers.size() > 1:
		return false
	if not layers.is_empty():
		var pair: Variant = layers[0]
		if not pair is Array or pair.size() != 2:
			return false
		for index in pair:
			if not number(index, 0, clips.size() - 1, true):
				return false
		if indices.find(int(pair[1])) != indices.find(int(pair[0])) + 1:
			return false
	return true


static func valid_flatbread(bread: Variant) -> bool:
	if not bread is Dictionary or not number(bread.get("saved_count"), 1, 2147483647, true):
		return false
	var best: Variant = bread.get("best_record")
	if not best is Dictionary or not number(best.get("doneness"), 0, 1) or not number(best.get("burn_level"), 0, 1):
		return false
	if not number(best.get("visual_seed"), 0, 4294967295, true):
		return false
	var batch: Variant = bread.get("latest_batch")
	if not batch is Array or batch.is_empty() or batch.size() > 3 or batch.size() > bread.saved_count:
		return false
	for piece in batch:
		if not valid_flatbread_piece(piece):return false
	return true

static func valid_flatbread_piece(piece:Variant) -> bool:
	if not piece is Dictionary or not piece.get("is_undercooked") is bool:return false
	if not number(piece.get("side_a_burn"),0,1) or not number(piece.get("side_b_burn"),0,1):return false
	if piece.has("order_id") and not piece.order_id is String:return false
	if piece.has("order_met") and not piece.order_met is bool:return false
	if piece.has("doneness") and not number(piece.doneness,0,1):return false
	if piece.has("toppings") and not number(piece.toppings,0,15,true):return false
	return true

static func number(value: Variant, low: float, high: float, whole := false) -> bool:
	if not (value is int or value is float):
		return false
	var amount := float(value)
	return is_finite(amount) and amount >= low and amount <= high and (not whole or floor(amount) == amount)

# Preserve JSON-safe additions from later chapters without coercing unsupported values.
static func json_value(value: Variant, depth: int) -> bool:
	if depth > 12:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING, TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_ARRAY:
			for entry in value:
				if not json_value(entry, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for key in value:
				if not key is String or not json_value(value[key], depth + 1):
					return false
			return true
	return false
