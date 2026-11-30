extends RefCounted

const FISH := ["river_shrimp", "crucian", "grass_carp", "mandarin", "reed_sandal", "bamboo_strip"]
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
	if ancient.has("shuttlecock_records"):
		var shuttle: Variant = ancient.shuttlecock_records
		if not shuttle is Dictionary or not number(shuttle.get("max_combo"), 0, 2147483647, true):
			return false
		if not unique_subset(shuttle.get("special_chains"), SHUTTLE_CHAINS):
			return false
	return valid_modern(data.get("modern", {})) and valid_future(data.get("future", {}))

static func valid_future(future: Variant) -> bool:
	if not future is Dictionary:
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

static func valid_modern(modern: Variant) -> bool:
	if not modern is Dictionary:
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
		if not piece is Dictionary or not piece.get("is_undercooked") is bool:
			return false
		if not number(piece.get("side_a_burn"), 0, 1) or not number(piece.get("side_b_burn"), 0, 1):
			return false
		if piece.has("order_id") and not piece.order_id is String:
			return false
		if piece.has("order_met") and not piece.order_met is bool:
			return false
		if piece.has("doneness") and not number(piece.doneness, 0, 1):
			return false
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
