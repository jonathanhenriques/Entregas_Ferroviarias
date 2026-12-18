extends SceneTree

const Campaign = preload("res://game/campaign/campaign_state.gd")
const Content = preload("res://game/campaign/campaign_data.gd")
const Puzzle = preload("res://game/railway/track_puzzle.gd")
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("run")


func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func solve(board: RefCounted) -> void:
	for cell in board.solution:
		board.clear_debris(cell)
		var tile: Dictionary = board.tiles[board.index(cell)]
		for _turn in range(4):
			if int(tile.rotation) == int(tile.answer):
				break
			board.rotate(cell)


func service(game: RefCounted) -> void:
	while not game.package().is_empty():
		var package: Dictionary = game.package()
		if not game.weighed:
			expect(game.weigh(), "Weighing must be possible")
		if not game.address_known:
			expect(game.ask_address(), "Address must be obtainable")
		if package.has("invalid"):
			expect(
				game.return_package(package.return_reason),
				"Invalid package must be returned for the correct reason"
			)
		else:
			expect(game.accept_package(), "Valid package must pass inspection")
			expect(game.choose_destination(game.data().station), "Correct station must be accepted")
			expect(
				game.take_payment(Content.fare(game.day, package)), "Correct fare must be accepted"
			)
			var train = 0
			for i in range(Content.TRAINS.size()):
				if Content.TRAINS[i].role == package.role:
					train = i
			expect(
				game.select_train(train), "The correct train must have room for all authored cargo"
			)
			expect(game.register(), "Complete package must be registered")


func run() -> void:
	# Solvability across many deterministic random scrambles, fixed tiles and river crossings.
	for day in range(Content.DAYS.size()):
		for seed_value in range(30):
			var board = Puzzle.new()
			board.setup(Content.DAYS[day], seed_value)
			expect(not board.trace().connected, "Each scramble must start unsolved")
			solve(board)
			expect(board.trace().connected, "Every board must have a traversable solution")
			expect(
				(
					board.trace().path.front() == board.start
					and board.trace().path.back() == board.finish
				),
				"Route must link exact terminals"
			)
			for checkpoint in board.checkpoints:
				expect(board.trace().path.has(checkpoint), "Route must visit every checkpoint")
			for cell in board.solution:
				if board.tiles[board.index(cell)].locked:
					expect(not board.rotate(cell), "Fixed rails may never rotate")
			var snapshot: Dictionary = board.snapshot()
			board.reset()
			expect(not board.trace().connected, "Reset must restore original scramble")
			expect(
				board.restore(snapshot) and board.trace().connected,
				"Board snapshot must preserve rotations"
			)
	# Hints, reverse rotations and undo must not create unresolvable states.
	var board = Puzzle.new()
	board.setup(Content.DAYS[4], 1174)
	var original: Dictionary = board.snapshot()
	var mutable_cell: Vector2i = board.solution[1]
	board.rotate(mutable_cell, -1)
	expect(board.undo(), "Undo must exist after reverse rotation")
	expect(board.snapshot().rotations == original.rotations, "Undo must restore exact rotation")
	board.rotate(mutable_cell)
	var before_reset: Dictionary = board.snapshot()
	board.reset()
	expect(
		board.undo() and board.snapshot().rotations == before_reset.rotations,
		"Reset must be reversible without losing prior work"
	)
	for _hint in range(30):
		if board.trace().connected:
			break
		board.hint()
	expect(board.trace().connected, "Unlimited hints must solve the complete final board")
	# Destination, fare, fleet and failure guards.
	var game = Campaign.new()
	game.begin()
	game.phase = "work"
	expect(not game.can_dispatch(), "Empty station cannot dispatch")
	expect(not game.register(), "Incomplete package cannot be registered")
	expect(not game.take_payment(12), "Payment cannot skip weighing and address")
	game.weigh()
	game.ask_address()
	expect(game.accept_package(), "Inspection must explicitly authorize valid cargo")
	expect(not game.choose_destination(2), "Wrong station must be rejected")
	expect(
		game.trust == 55 and game.client_index == 0,
		"Errors reduce trust and preserve the current client"
	)
	expect(game.choose_destination(0), "Player can correct destination")
	expect(not game.take_payment(1), "Incorrect fare must be rejected")
	game.take_payment(Content.fare(0, game.package()))
	expect(not game.select_train(2), "Wrong train category must be rejected")
	game.manifest.append({"item": "Carga de teste", "weight": 11, "train": 0, "fare": 12})
	expect(not game.select_train(0), "Combined cargo above capacity must be rejected")
	game.manifest.clear()
	game.select_train(0)
	expect(game.register(), "Player can recover from incorrect decisions")
	expect(game.cash == 180, "No revenue may be credited before delivery")
	game.weigh()
	game.ask_address()
	expect(
		not game.return_package(),
		"Valid packages must stay at the counter when mistakenly returned"
	)
	game.trust = 5
	game.return_package()
	expect(game.phase == "defeat" and game.trust == 0, "Zero trust must produce a retryable defeat")
	game.retry_day()
	expect(
		(
			game.phase == "briefing"
			and game.trust == 60
			and game.cash == 180
			and game.manifest.is_empty()
		),
		"Retry must recover the exact beginning of the current day"
	)
	# Full campaign, exact accounting, upgrades, report transitions and ending.
	game.begin()
	var total_fares = 0
	for day in range(5):
		expect(game.day == day, "Day order must be linear")
		game.begin_shift()
		if game.phase == "intro":
			game.phase = "briefing"
			game.begin_shift()
		if game.phase == "proposal":
			for _piece in range(40):
				if game.proposal.trace().connected:
					break
				game.proposal.hint()
			expect(
				game.approve_proposal(),
				"Municipal criteria can be fulfilled before the final shift"
			)
			game.begin_shift()
		service(game)
		expect(
			not game.can_dispatch(),
			"Unsafely connected board must block an otherwise ready departure"
		)
		solve(game.board)
		expect(game.can_dispatch(), "Completed clients and safe rails must enable departure")
		var before = game.cash
		var fares = 0
		for entry in game.manifest:
			fares += int(entry.fare)
		total_fares += fares
		expect(game.complete_delivery(), "Delivery must complete once")
		expect(
			game.cash == before + fares + 36 - 12,
			"Revenue, bonus and operating cost must balance exactly"
		)
		expect(
			not game.complete_delivery(),
			"Repeat completion must never duplicate cash or deliveries"
		)
		if day == 0:
			expect(game.buy_upgrade("scale"), "Calibration upgrade must be purchasable")
			expect(not game.buy_upgrade("scale"), "Upgrades cannot be purchased twice")
			expect(game.buy_upgrade("guide"), "Address upgrade must be purchasable")
			expect(game.buy_upgrade("workshop"), "Workshop upgrade must be purchasable")
		game.next_day()
		if day < 4:
			expect(
				game.weighed and game.address_known,
				"Purchased upgrades must help subsequent clients"
			)
	expect(game.phase == "ending", "Five jornadas must have an explicit ending")
	expect(
		game.delivered == 14 and game.returned == 2,
		"Campaign must deliver all 14 valid parcels and return 2 invalid parcels"
	)
	expect(
		game.reports.size() == 5 and game.trust == 100,
		"Perfect campaign must complete five reports and recover maximum trust"
	)
	expect(game.cash == 180 + total_fares + 120 - 210, "Campaign ledger must include all upgrades")
	# Persist states without touching player saves.
	var test_path = "user://campaign_test_only.json"
	expect(game.save_game(test_path), "Save must succeed")
	var restored = Campaign.new()
	expect(restored.load_game(test_path), "Saved ending must load")
	expect(restored.snapshot() == game.snapshot(), "Save/load must preserve full campaign state")
	game.begin()
	game.phase = "work"
	game.weigh()
	game.ask_address()
	game.accept_package()
	game.choose_destination(0)
	game.take_payment(Content.fare(0, game.package()))
	game.select_train(0)
	game.board.rotate(game.board.solution[1])
	game.save_game(test_path)
	expect(
		(
			restored.load_game(test_path)
			and restored.paid
			and restored.selected_train == 0
			and restored.cash == 180
		),
		"Save must preserve in-progress customer and avoid pre-delivery revenue"
	)
	var file = FileAccess.open(test_path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	expect(not restored.load_game(test_path), "Malformed JSON must fail safely")
	file = FileAccess.open(test_path, FileAccess.WRITE)
	var invalid = game.snapshot()
	invalid.board.rotations[0] = 8
	file.store_string(JSON.stringify(invalid))
	file.close()
	expect(not restored.load_game(test_path), "Invalid track orientation must be rejected")
	file = FileAccess.open(test_path, FileAccess.WRITE)
	invalid = game.snapshot()
	invalid.trust = {"invalid": true}
	file.store_string(JSON.stringify(invalid))
	file.close()
	expect(not restored.load_game(test_path), "Invalid scalar types must fail safely")
	file = FileAccess.open(test_path, FileAccess.WRITE)
	invalid = game.snapshot()
	invalid.reports = [{"stars": 99}]
	file.store_string(JSON.stringify(invalid))
	file.close()
	expect(not restored.load_game(test_path), "Incomplete reports must fail safely")
	var last_valid = restored.snapshot()
	file = FileAccess.open(test_path, FileAccess.WRITE)
	invalid = game.snapshot()
	invalid.manifest = [{"item": "Teste", "weight": 2, "train": {}, "fare": 8}]
	file.store_string(JSON.stringify(invalid))
	file.close()
	expect(
		not restored.load_game(test_path),
		"Malformed train in manifest must fail without a cast error"
	)
	expect(
		restored.snapshot() == last_valid, "Rejected save must leave the loaded campaign unchanged"
	)
	# Saves from the previous release infer inspection from an already selected destination.
	file = FileAccess.open(test_path, FileAccess.WRITE)
	var legacy = game.snapshot()
	legacy.erase("inspected")
	file.store_string(JSON.stringify(legacy))
	file.close()
	expect(
		restored.load_game(test_path) and restored.inspected and restored.paid,
		"Existing saves must retain their customer progress"
	)
	# A rejected parcel needs the right justification and remains correctable.
	game.begin()
	game.day = 2
	game.start_day()
	game.phase = "work"
	game.client_index = 1
	game.reset_client()
	game.weigh()
	game.ask_address()
	expect(not game.accept_package(), "Incomplete address cannot be authorized")
	expect(
		not game.return_package("unsafe") and game.client_index == 1,
		"Wrong return reason must leave the parcel at the counter"
	)
	expect(
		game.return_package("address") and game.client_index == 2,
		"Correct reason must complete the return"
	)
	DirAccess.remove_absolute(test_path)
	print("CAMPAIGN TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
