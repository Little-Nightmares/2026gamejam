extends RefCounted

enum Piece { KING = 1, GUARD, ELEPHANT, HORSE, CHARIOT, CANNON, PAWN }
const RED := 1
const BLACK := -1
const WIDTH := 9
const TOTAL := 90
const MATE := 20000
const VALUE := [0, 0, 22, 25, 49, 98, 52, 14]
const NAMES := ["", "king", "guard", "elephant", "horse", "chariot", "cannon", "pawn"]

static func index(at: Vector2i) -> int:
	return at.y * WIDTH + at.x

static func point(slot: int) -> Vector2i:
	return Vector2i(slot % WIDTH, slot / WIDTH)

static func palace(at: Vector2i, side: int) -> bool:
	return at.x in [3, 4, 5] and (at.y >= 7 if side == RED else at.y <= 2)

static func crossed(at: Vector2i, side: int) -> bool:
	return at.y <= 4 if side == RED else at.y >= 5

static func position(entries: Array) -> PackedInt32Array:
	var board := PackedInt32Array()
	board.resize(TOTAL)
	for item in entries:
		board[item[1] * WIDTH + item[0]] = item[2]
	return board

static func play(board: PackedInt32Array, move: Vector2i) -> PackedInt32Array:
	var result := board.duplicate()
	result[move.y] = result[move.x]
	result[move.x] = 0
	return result

static func _screens(board: PackedInt32Array, from: Vector2i, to: Vector2i) -> int:
	var direction := (to - from).sign()
	var cursor := from + direction
	var count := 0
	while cursor != to:
		count += int(board[index(cursor)] != 0)
		cursor += direction
	return count

static func pseudo(board: PackedInt32Array, start: int, end: int) -> bool:
	if start == end or start < 0 or start >= TOTAL or end < 0 or end >= TOTAL:
		return false
	var unit := board[start]
	var target := board[end]
	if unit == 0 or signi(unit) == signi(target):
		return false
	var side := signi(unit)
	var from := point(start)
	var to := point(end)
	var offset := to - from
	var size := offset.abs()
	match absi(unit):
		Piece.KING:
			if target == -unit and offset.x == 0:
				return _screens(board, from, to) == 0
			return size.x + size.y == 1 and palace(to, side)
		Piece.GUARD:
			return size == Vector2i.ONE and palace(to, side)
		Piece.ELEPHANT:
			return size == Vector2i(2, 2) and not crossed(to, side) and board[index(from + offset / 2)] == 0
		Piece.HORSE:
			if size.x == 2 and size.y == 1:
				return board[index(from + Vector2i(signi(offset.x), 0))] == 0
			if size.x == 1 and size.y == 2:
				return board[index(from + Vector2i(0, signi(offset.y)))] == 0
			return false
		Piece.CHARIOT, Piece.CANNON:
			if offset.x != 0 and offset.y != 0:
				return false
			return _screens(board, from, to) == int(absi(unit) == Piece.CANNON and target != 0)
		Piece.PAWN:
			return offset == Vector2i(0, -side) or (offset.y == 0 and size.x == 1 and crossed(from, side))
	return false

static func in_check(board: PackedInt32Array, side: int) -> bool:
	var general := board.find(side * Piece.KING)
	if general < 0:
		return true
	for i in range(TOTAL):
		if signi(board[i]) == -side and pseudo(board, i, general):
			return true
	return false

static func legal(board: PackedInt32Array, move: Vector2i, side: int) -> bool:
	return move.x >= 0 and move.x < TOTAL and signi(board[move.x]) == side and pseudo(board, move.x, move.y) and not in_check(play(board, move), side)

static func legal_from(board: PackedInt32Array, start: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if start < 0 or start >= TOTAL or board[start] == 0:
		return result
	var side := signi(board[start])
	for end in range(TOTAL):
		var move := Vector2i(start, end)
		if legal(board, move, side):
			result.append(move)
	return result

static func moves(board: PackedInt32Array, side: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if board.find(side * Piece.KING) < 0:
		return result
	for i in range(TOTAL):
		if signi(board[i]) == side:
			result.append_array(legal_from(board, i))
	return result

static func _evaluate(board: PackedInt32Array, side: int, temper: int) -> int:
	var total := 0
	for i in range(TOTAL):
		var piece := board[i]
		if piece == 0:
			continue
		var unit := absi(piece)
		var at := point(i)
		var val: int = VALUE[unit]
		if unit == Piece.PAWN and crossed(at, signi(piece)):
			val += 8
		if piece < 0 and temper == -1:
			val += (4 - absi(at.x - 4)) * (2 if unit == Piece.KING else 1)
		total += val * signi(piece)
	return total * side

static func _prioritize(board: PackedInt32Array, candidates: Array[Vector2i]) -> void:
	candidates.sort_custom(func(a: Vector2i, b: Vector2i):
		return int(VALUE[absi(board[a.y])]) > int(VALUE[absi(board[b.y])]))

static func _search(board: PackedInt32Array, side: int, depth: int, alpha_start: int, beta: int, temper: int) -> int:
	if board.find(side * Piece.KING) < 0:
		return -MATE - depth
	if not in_check(board, side) and depth == 0:
		return _evaluate(board, side, temper)
	var candidates := moves(board, side)
	if candidates.is_empty():
		return -MATE - depth
	if depth == 0:
		return _evaluate(board, side, temper) - 7
	_prioritize(board, candidates)
	var alpha := alpha_start
	for move in candidates:
		var score := -_search(play(board, move), -side, depth - 1, -beta, -alpha, temper)
		if score >= beta:
			return score
		alpha = maxi(alpha, score)
	return alpha

static func best_move(board: PackedInt32Array, side: int, depth: int, temper := 0) -> Vector2i:
	var candidates := moves(board, side)
	if candidates.is_empty():
		return Vector2i(-1, -1)
	_prioritize(board, candidates)
	var chosen := candidates[0]
	var best := -MATE * 2
	for move in candidates:
		var bias := int(VALUE[absi(board[move.y])]) / 7 if temper == 1 and side == BLACK else 0
		var score := -_search(play(board, move), -side, depth - 1, -MATE * 2, MATE * 2, temper) + bias
		if score > best:
			chosen = move
			best = score
	return chosen

static func mating_move(board: PackedInt32Array, attacker: int, moves_left: int) -> Vector2i:
	for move in moves(board, attacker):
		var child := play(board, move)
		var replies := moves(child, -attacker)
		if replies.is_empty():
			return move
		if moves_left <= 1:
			continue
		var forced := true
		for reply in replies:
			if not force_mate(play(child, reply), attacker, moves_left - 1):
				forced = false
				break
		if forced:
			return move
	return Vector2i(-1, -1)

static func force_mate(board: PackedInt32Array, attacker: int, moves_left: int) -> bool:
	return mating_move(board, attacker, moves_left).x >= 0
