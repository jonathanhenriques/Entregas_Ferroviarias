extends SceneTree

const Puzzle = preload("res://game/railway/track_puzzle.gd")
const BoardView = preload("res://game/railway/board_view.gd")
var checks: int = 0
var failures: int = 0
const LEVEL = {
	"width": 5,
	"height": 4,
	"path": [[0, 1], [1, 1], [1, 0], [2, 0], [2, 1], [3, 1], [3, 2], [4, 2]],
	"checks": [[2, 0]],
	"bridge": [],
	"distractors": 1.0,
	"debris": [{"cell": [1, 1], "kind": "log"}, {"cell": [3, 1], "kind": "rock"}],
	"environment": {"id": "rain", "name": "Vale chuvoso", "forecast": "Chuva leve"}
}


func _initialize() -> void:
	call_deferred("run")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	var board = Puzzle.new()
	board.setup(LEVEL, 17)
	var log_cell = Vector2i(1, 1)
	var rock_cell = Vector2i(3, 1)
	expect(board.debris_remaining() == 2, "Authored logs and rocks obstruct the railway")
	var before = board.snapshot()
	expect(not board.rotate(log_cell), "Rotation cannot pass through an obstruction")
	expect(board.snapshot() == before, "A blocked rotation does not count as a move")
	expect(not board.clear_debris(Vector2i(-1, 0)), "Out-of-bounds clearing is harmless")
	expect(not board.clear_debris(board.start), "Clean pieces cannot be cleared repeatedly")
	expect(board.clear_debris(log_cell), "A log can be removed without any supply or currency")
	expect(
		board.tiles[board.index(log_cell)].rotation == before.rotations[board.index(log_cell)],
		"Clearing never rotates the piece"
	)
	expect(board.debris_remaining() == 1, "Clearing removes exactly one obstruction")
	expect(board.undo() and board.debris_remaining() == 2, "Undo restores removed debris")
	expect(
		board.clear_debris(log_cell) and board.rotate(log_cell), "A restored piece can then rotate"
	)
	var progress = board.snapshot()
	var restored = Puzzle.new()
	restored.setup(LEVEL, 17)
	expect(
		restored.restore(JSON.parse_string(JSON.stringify(progress))),
		"JSON save restores repair progress"
	)
	expect(restored.snapshot() == progress, "Repair, rotations and undo stack survive save/load")
	expect(restored.undo(), "Loaded rotations can be undone")
	expect(
		(
			restored.tiles[restored.index(log_cell)].rotation
			== before.rotations[restored.index(log_cell)]
		),
		"Loaded undo preserves original angle"
	)
	expect(
		restored.undo() and restored.debris_remaining() == 2,
		"Loaded clearing can be undone independently"
	)
	var rotated = board.snapshot().rotations
	board.reset()
	expect(board.debris_remaining() == 1, "Reset preserves completed clearing work")
	expect(
		board.snapshot().rotations == board.initial_rotations,
		"Reset returns only rail orientations"
	)
	expect(board.undo() and board.snapshot().rotations == rotated, "Reset remains undoable")
	expect(board.debris_remaining() == 1, "Undoing reset does not resurrect cleared debris")
	# An aligned line still blocks a train at debris; removing it opens the real route.
	var aligned = board.snapshot()
	for cell in board.solution:
		aligned.rotations[board.index(cell)] = board.tiles[board.index(cell)].answer
	expect(board.restore(aligned), "Aligned obstructed test line restores")
	var route = board.trace()
	expect(
		not route.connected and route.get("blocked_cell") == rock_cell,
		"Trace stops at the actual remaining obstruction"
	)
	expect(not route.path.has(rock_cell), "Travel animation cannot enter an uncleared piece")
	expect(
		board.clear_debris(rock_cell) and board.trace().connected,
		"A fully aligned and restored railway is traversable"
	)
	var solved = board.snapshot()
	expect(
		board.hint() == Vector2i(-1, -1) and board.snapshot() == solved,
		"Solved routes do not spend unnecessary hints"
	)
	# Legacy progress predates debris: loading must keep those campaigns playable.
	var legacy = before.duplicate(true)
	legacy.erase("debris")
	expect(
		restored.restore(legacy) and restored.debris_remaining() == 0,
		"Legacy saves assume all clearing is complete"
	)
	var safe_state = restored.snapshot()
	for invalid in [[], ["log"], "log"]:
		var corrupt = safe_state.duplicate(true)
		corrupt.debris = invalid
		expect(not restored.restore(corrupt), "Malformed debris arrays are rejected")
		expect(restored.snapshot() == safe_state, "Rejected debris save is atomic")
	var corrupt = safe_state.duplicate(true)
	corrupt.debris[0] = "rock"
	expect(not restored.restore(corrupt), "A save cannot invent obstruction positions")
	corrupt = safe_state.duplicate(true)
	corrupt.debris[restored.index(log_cell)] = "unknown"
	expect(not restored.restore(corrupt), "Unknown debris kinds are rejected")
	corrupt = safe_state.duplicate(true)
	corrupt.history = [
		["clear", -1, "log"],
		["clear", 1.5, "rock"],
		[99999, 0],
		["reset", [0]],
		["clear", restored.index(log_cell), "rock"]
	]
	expect(
		restored.restore(corrupt) and not restored.undo(),
		"Invalid undo entries are discarded without unsafe indices"
	)
	# Hints are a complete recovery path, including cleaning, for every tested scramble.
	for seed_value in range(100):
		board.setup(LEVEL, seed_value)
		var initial = board.snapshot()
		for _step in range(board.solution.size() * 2 + 1):
			if board.trace().connected:
				break
			expect(board.hint() != Vector2i(-1, -1), "A blocked line always has a useful hint")
		expect(
			board.trace().connected and board.debris_remaining() == 0,
			"Hints can finish every obstructed scramble"
		)
		while board.undo():
			pass
		expect(
			(
				board.snapshot().rotations == initial.rotations
				and board.snapshot().debris == initial.debris
			),
			"Undo can recover the complete original restoration puzzle"
		)
	var malformed = LEVEL.duplicate(true)
	malformed.debris.append_array(
		[
			null,
			{},
			{"cell": [1.5, 1], "kind": "log"},
			{"cell": [-1, 0], "kind": "rock"},
			{"cell": [2, 2], "kind": "unknown"}
		]
	)
	board.setup(malformed, 17)
	expect(
		board.debris_remaining() == 2, "Malformed authored obstruction entries are safely ignored"
	)
	board.environment.name = "Changed locally"
	expect(
		LEVEL.environment.name == "Vale chuvoso",
		"Environment metadata is isolated from campaign content"
	)
	var no_new_fields = LEVEL.duplicate(true)
	no_new_fields.erase("debris")
	no_new_fields.erase("environment")
	board.setup(no_new_fields, 17)
	expect(
		board.environment.is_empty() and board.debris_remaining() == 0,
		"Original level data remains supported"
	)
	# Exercise the input surface as a player does: the first click clears, the next turns.
	board.setup(LEVEL, 17)
	var view = BoardView.new()
	view.size = Vector2(806, 444)
	root.add_child(view)
	view.set_process(false)
	view.set_puzzle(board)
	await process_frame
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = view.center_of(log_cell)
	var initial_angle: int = board.tiles[board.index(log_cell)].rotation
	view._gui_input(click)
	expect(
		(
			board.debris_remaining() == 1
			and board.tiles[board.index(log_cell)].rotation == initial_angle
		),
		"First click removes a log and preserves its rail orientation"
	)
	view._gui_input(click)
	expect(
		board.tiles[board.index(log_cell)].rotation == (initial_angle + 1) % 4,
		"Second click rotates the newly cleared track"
	)
	view.selected = rock_cell
	var key = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	view._gui_input(key)
	expect(board.debris_remaining() == 0, "Space clears the selected obstruction")
	board.environment.id = "rain"
	view.reduced_motion = true
	var previous_pulse: float = view.pulse
	view._process(1.0)
	expect(view.pulse == previous_pulse, "Reduced motion stops weather drift")
	view.reduced_motion = false
	view._process(1.0)
	expect(view.pulse > previous_pulse, "Weather animation resumes when enabled")
	for environment_id in ["forest", "rain", "coast", "harvest", "renewal"]:
		board.environment.id = environment_id
		view.refresh()
		await process_frame
	view.planning_mode = true
	view.refresh()
	await process_frame
	expect(
		view._palette().background == Color("bca581"),
		"Municipal planning uses its own paper-map palette"
	)
	view.queue_free()
	await process_frame
	print("RESTORATION TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
