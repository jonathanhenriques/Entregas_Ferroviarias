extends SceneTree

const Proposal = preload("res://game/campaign/municipal_proposal.gd")
const Campaign = preload("res://game/campaign/campaign_state.gd")
var checks = 0
var failures = 0


func _initialize() -> void:
	call_deferred("run")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	var plan = Proposal.new()
	plan.begin()
	expect(
		"incompleta" in plan.trace().reason,
		"Incomplete routes explain the missing connection rather than loose endpoints"
	)
	expect(
		plan.estimate() == 8 and not plan.trace().connected,
		"Only fixed municipal endpoints start built"
	)
	for cell in Proposal.PROTECTED:
		expect(not plan.place_track(cell, "straight", 1), "The public park cannot be built over")
	expect(not plan.place_track(Vector2i(-1, 0), "curve", 0), "Outside map placements are rejected")
	expect(not plan.place_track(plan.start, "curve", 0), "The main station is fixed")
	plan.place_track(Vector2i(1, 2), "straight", 1)
	plan.rotate(Vector2i(1, 2))
	expect(
		plan.undo() and plan.tiles[plan.index(Vector2i(1, 2))].rotation == 1,
		"Undo restores a rotated miniature"
	)
	expect(plan.undo() and plan.estimate() == 8, "Undo also recollects a placed miniature")
	for cell in plan.solution:
		var target: Dictionary = plan.blueprint[plan.index(cell)]
		if cell not in [plan.start, plan.finish]:
			expect(
				plan.place_track(cell, target.kind, target.rotation),
				"The public route can be laid out manually"
			)
	expect(
		plan.trace().connected and plan.trace().served == 2 and plan.estimate() == 40,
		"Connected services and a compliant estimate earn approval"
	)
	plan.place_track(Vector2i(0, 0), "curve", 2)
	expect(
		not plan.trace().connected and "soltos" in plan.trace().reason,
		"Loose tracks must be recollected before approval"
	)
	plan.place_track(Vector2i(0, 1), "curve", 2)
	plan.place_track(Vector2i(1, 0), "curve", 2)
	expect(
		not plan.trace().connected and plan.estimate() > Proposal.BUDGET,
		"Overbudget plans cannot be approved"
	)
	var restored = Proposal.new()
	restored.begin()
	var parser = JSON.new()
	parser.parse(JSON.stringify(plan.snapshot()))
	expect(
		restored.restore(parser.data) and restored.snapshot() == plan.snapshot(),
		"Layout and undo history survive JSON persistence"
	)
	var before = restored.snapshot()
	var invalid = restored.snapshot()
	invalid.pieces[0].rotation = 1.5
	expect(
		not restored.restore(invalid) and restored.snapshot() == before,
		"Malformed proposals are rejected atomically"
	)
	for counter in [INF, NAN]:
		invalid = restored.snapshot()
		invalid.hints = counter
		expect(not restored.restore(invalid), "Nonfinite proposal counters are rejected")
	plan.reset()
	expect(plan.estimate() == 8 and plan.undo(), "Clearing the desk can be undone")
	for _piece in range(40):
		if plan.trace().connected:
			break
		plan.hint()
	expect(plan.trace().connected, "Free suggestions recover an overbudget plan without a dead end")
	var game = Campaign.new()
	game.begin("hard", 42)
	game.day = 4
	game.start_day()
	game.begin_shift()
	expect(
		game.phase == "proposal" and not game.approve_proposal(),
		"Final shift requires a reviewed proposal"
	)
	var cash_before = game.cash
	for _piece in range(40):
		if game.proposal.trace().connected:
			break
		game.proposal.hint()
	expect(
		game.approve_proposal() and game.cash == cash_before,
		"Permit approval does not charge the company's cash"
	)
	expect(not game.approve_proposal(), "A permit cannot be awarded twice")
	game.begin_shift()
	expect(
		game.phase == "work" and game.municipal_approved, "Approved plans unlock the final shift"
	)
	print("MUNICIPAL TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
