extends "res://scripts/ancient/minigames/resident_activity.gd"

const Rules = preload("res://scripts/ancient/minigames/xiangqi_rules.gd")
const ART := "mg_14_chess_puzzles"
const BOARD := Rect2(123, 62, 284, 304)
const FIRST := Vector2(154, 85)
const GRID := Vector2(27.65, 28.55)
const PREV := Rect2(461, 257, 88, 30)
const NEXT := Rect2(573, 257, 88, 30)
const HINT := Rect2(461, 295, 88, 30)
const UNDO := Rect2(573, 295, 88, 30)
const RESET := Rect2(461, 330, 200, 29)
const TITLES := ["双车交错", "重炮封宫", "马炮夹攻", "三步锁宫"]
const TIPS := ["用一辆车封退路，另一辆在侧翼接应。","双炮彼此作架，找机会把黑将引到同一路。","马守住宫边，炮和车择一进攻。","别急着吃车。用马封宫，把黑车的应手也算进去。"]
const PUZZLES := [
	[[4,0,-1],[5,9,1],[3,2,5],[8,1,5],[4,3,7]],
	[[4,0,-1],[5,9,1],[4,5,6],[5,4,6],[5,2,7]],
	[[4,0,-1],[5,9,1],[6,2,4],[2,3,5],[2,4,6],[5,2,7]],
	[[4,0,-1],[5,9,1],[3,2,-2],[5,1,4],[6,4,5],[1,3,6],[2,4,7],[6,1,-5]],
]
var board: PackedInt32Array
var history: Array[PackedInt32Array] = []
var targets: Array[Vector2i] = []
var cleared: Array = []
var puzzle := 0
var cursor := 0
var picked := -1
var hint_level := 0
var highlight := -1
var reply_delay := 0.0
var ending := false
var last_move := Vector2i(-1,-1)
var note := ""

func _init(chapter) -> void:
	open(chapter, "树下残局象棋", "老棋友摆了四局，红先", "modern")
	cleared = game.state.trace("modern", "chess_cleared_puzzles", []).duplicate()
	reset()

func reset() -> void:
	board = Rules.position(PUZZLES[puzzle])
	cursor = Rules.index(Vector2i(PUZZLES[puzzle][2][0], PUZZLES[puzzle][2][1]))
	history.clear()
	_reset_turn()
	note = "老棋友：我爱吃子，你可别送上门。" if puzzle % 2 == 0 else "老棋友：守住中路，你就没那么好进宫。"

func _reset_turn() -> void:
	ending = false
	reply_delay = 0
	hint_level = 0
	highlight = -1
	last_move = Vector2i(-1,-1)
	_select(-1)

func _select(slot: int) -> void:
	picked = slot
	targets.clear()
	if slot >= 0:
		targets = Rules.legal_from(board, slot)

func _switch(offset: int) -> void:
	puzzle = posmod(puzzle + offset, PUZZLES.size())
	reset()

func undo() -> void:
	if not history.is_empty():
		board = history.pop_back()
		_reset_turn()
		note = "老棋友：刚才那步重走。"

func hint() -> void:
	if reply_delay > 0 or ending:
		return
	hint_level = mini(2, hint_level + 1)
	note = TIPS[puzzle]
	if hint_level == 2:
		var move := Rules.mating_move(board, Rules.RED, 3 if puzzle == 3 else 2)
		if move.x < 0:
			move = Rules.best_move(board, Rules.RED, 3)
		highlight = move.x
		if highlight >= 0:
			cursor = highlight
			_select(highlight)

func tick(delta: float) -> void:
	if reply_delay <= 0.0:
		return
	reply_delay = maxf(0.0, reply_delay - delta)
	if reply_delay > 0.0:
		return
	last_move = Rules.best_move(board, Rules.BLACK, 2 + puzzle % 2, 1 if puzzle % 2 == 0 else -1)
	if last_move.x >= 0:
		board = Rules.play(board, last_move)
		game.sound.cue("chess_tap", 0.04)
	if Rules.moves(board, Rules.RED).is_empty():
		ending = true
		note = "老棋友：这局黑胜。悔一步，或者重新摆。"
	elif Rules.in_check(board, Rules.RED):
		note = "老棋友：将军，先应将。"
	else:
		note = "老棋友：轮到你了。"

func _place(slot: int) -> void:
	cursor = slot
	if ending or reply_delay > 0.0:
		return
	if slot == picked:
		_select(-1)
		return
	var move := Vector2i(picked, slot)
	if move in targets:
		history.append(board)
		board = Rules.play(board, move)
		last_move = move
		hint_level = 0
		highlight = -1
		_select(-1)
		game.sound.cue("chess_tap", 0.04)
		if Rules.moves(board, Rules.BLACK).is_empty():
			ending = true
			if puzzle not in cleared:
				cleared.append(puzzle)
				save_trace("modern", "chess_cleared_puzzles", cleared)
			var best := maxi(cleared.size(), int(game.state.results.get("modern.chess", 0)))
			update_result("modern.chess", best, "chess")
			note = "老棋友：绝杀！这局归你。" if Rules.in_check(board, Rules.BLACK) else "老棋友：黑方无棋可走，红胜。"
		else:
			reply_delay = 0.23
			note = "将军。黑方正在应手……" if Rules.in_check(board, Rules.BLACK) else "黑方正在想棋……"
	elif board[slot] > 0:
		_select(slot)
		game.sound.cue("chess_tap", 0.04)
	elif picked >= 0:
		note = "这步不合规，看看高亮的落点。"

func input(event: InputEvent) -> void:
	if press(event):
		var at := stage.local_point(event)
		if PREV.has_point(at):
			_switch(-1)
		elif NEXT.has_point(at):
			_switch(1)
		elif HINT.has_point(at):
			hint()
		elif UNDO.has_point(at):
			undo()
		elif RESET.has_point(at):
			reset()
		elif BOARD.has_point(at):
			var cell := Vector2i(((at - FIRST) / GRID).round())
			if cell == cell.clamp(Vector2i.ZERO, Vector2i(8,9)):
				_place(Rules.index(cell))
	if not tap(event):
		return
	var step := Vector2i.ZERO
	match event.physical_keycode:
		KEY_W, KEY_UP: step = Vector2i.UP
		KEY_S, KEY_DOWN: step = Vector2i.DOWN
		KEY_A, KEY_LEFT: step = Vector2i.LEFT
		KEY_D, KEY_RIGHT: step = Vector2i.RIGHT
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: _place(cursor)
		KEY_H: hint()
		KEY_U, KEY_BACKSPACE: undo()
		KEY_R: reset()
		KEY_BRACKETLEFT: _switch(-1)
		KEY_BRACKETRIGHT: _switch(1)
	cursor = Rules.index((Rules.point(cursor) + step).clamp(Vector2i.ZERO, Vector2i(8,9)))

func at_slot(slot: int) -> Vector2:
	return FIRST + Vector2(Rules.point(slot)) * GRID

func draw_stage(view: Stage) -> void:
	view.tex(ART, "chess_tree_table_bg", view.ART)
	view.tex(ART, "board_xiangqi", BOARD)
	view.draw_rect(Rect2(435, 79, 252, 285), Color(0.09, 0.14, 0.13, 0.93))
	for slot in board.size():
		var piece := board[slot]
		if piece != 0:
			var prefix := "piece_red_" if piece > 0 else "piece_black_"
			view.tex(ART, prefix + Rules.NAMES[absi(piece)], box(at_slot(slot), Vector2(27,27)))
	for move in targets:
		var at := at_slot(move.y)
		view.draw_circle(at, 4, Color("557e46") if board[move.y] == 0 else Color("d75342"))
	if last_move.y >= 0:
		view.draw_arc(at_slot(last_move.y), 13, 0, TAU, 28, Color("d3a767"), 2.0)
	if picked >= 0:
		view.draw_arc(at_slot(picked), 14, 0, TAU, 28, Color("a45729"), 2.0)
	if highlight >= 0:
		view.draw_arc(at_slot(highlight), 15, 0, TAU, 28, Color("e1ad53"), 2.3)
	view.draw_rect(box(at_slot(cursor), Vector2(29,29)), Color("c8e1a1"), false, 1.4)
	view.center("残局 %d / %d" % [puzzle + 1, PUZZLES.size()], Vector2(561, 112), 14, Color("cdbe94"))
	view.center(TITLES[puzzle], Vector2(561, 149), 23)
	view.center("已解 %d / %d" % [cleared.size(), PUZZLES.size()], Vector2(561, 179), 15, Color("b8d798"))
	view.center("喜吃子" if puzzle % 2 == 0 else "守中路", Vector2(561, 216), 14)
	view.button(PREV, "上一局  [")
	view.button(NEXT, "下一局  ]")
	view.button(HINT, "提示  H", hint_level > 0)
	view.button(UNDO, "悔棋  U", false, not history.is_empty())
	view.button(RESET, "重摆这一局  R")
	view.bubble(note, Vector2(561, 239), ending)
	view.hint = "点棋子和落点，或方向键移光标 / Space 落子　 H 两级提示　 U 悔棋　 Esc 离开"
