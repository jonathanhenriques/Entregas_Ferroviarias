extends SceneTree

const Campaign = preload("res://game/campaign/campaign_state.gd")
const Content = preload("res://game/campaign/campaign_data.gd")
const Difficulty = preload("res://game/campaign/difficulty_data.gd")
const Planner = preload("res://game/campaign/journey_planner.gd")
const Puzzle = preload("res://game/railway/track_puzzle.gd")
const RecordBook = preload("res://game/campaign/record_book.gd")
const Checklist = preload("res://game/campaign/shift_checklist.gd")
var checks: int = 0
var failures: int = 0
const SAVE_PATH = "user://journey_test_only.json"
const RECORDS_PATH = "user://journey_records_test_only.json"


func _initialize() -> void:
	call_deferred("run")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func solve(board: RefCounted) -> void:
	for cell in board.solution:
		board.clear_debris(cell)
		var tile: Dictionary = board.tiles[board.index(cell)]
		for _turn in range(4):
			if tile.rotation == tile.answer:
				break
			board.rotate(cell)


func roundtrip(game: RefCounted) -> void:
	expect(game.save_game(SAVE_PATH), "Journey must save")
	var restored = Campaign.new()
	expect(restored.load_game(SAVE_PATH), "Journey must restore")
	expect(
		game.snapshot() == restored.snapshot(),
		"Save preserves seed, stock, wear and client progress"
	)


func serve(game: RefCounted) -> void:
	while not game.package().is_empty():
		var package: Dictionary = game.package()
		game.weigh()
		game.ask_address()
		if package.has("invalid"):
			expect(
				game.return_package(package.return_reason),
				"Invalid packages remain returnable in each queue order"
			)
			continue
		expect(game.accept_package(), "Safety authorization succeeds")
		expect(game.choose_destination(game.data().station), "Destination succeeds")
		expect(game.take_payment(Content.fare(game.day, package)), "Variable weight fare succeeds")
		for i in range(3):
			if Content.TRAINS[i].role == package.role:
				expect(game.select_train(i), "Every generated load fits its train")
		if not game.operations.cargo_ready(package):
			var before = game.trust
			expect(
				not game.register() and game.trust == before,
				"Missing materials block cargo without punishing trust"
			)
		while game.operations.packaging < game.operations.packaging_for(package):
			expect(game.manage("packaging"), "Packing supplies can be replenished")
		while game.operations.cold_packs < game.operations.cold_for(package):
			expect(game.manage("cold"), "Cold chain supplies can be replenished")
		roundtrip(game)
		expect(game.register(), "Ready cargo registers")


func prepare_departure(game: RefCounted) -> void:
	for train in game.required_trains():
		if game.operations.needs_service(train):
			expect(not game.can_dispatch(), "Due service blocks departure")
			expect(game.manage("service", train), "Maintenance can restore each train")
	if game.data().priority_train >= 0:
		expect(not game.can_dispatch(), "Unplanned priority blocks departure")
		game.manage("priority", (game.data().priority_train + 1) % 3)
		expect(not game.can_dispatch(), "Wrong priority remains correctable without trust penalty")
		expect(game.manage("priority", game.data().priority_train), "Priority can be corrected")
		expect(game.departure_order()[0] == game.data().priority_train, "Urgent train leaves first")


func run() -> void:
	# 750 combinações de fase, modo e código. Conexões reais, não apenas dados do caminho.
	for mode in Difficulty.MODES:
		for seed_value in range(1, 51):
			for day in range(5):
				var data = Planner.build_day(day, mode, seed_value)
				expect(
					data == Planner.build_day(day, mode, seed_value),
					"Same code reproduces identical queue and layout"
				)
				var board = Puzzle.new()
				board.setup(data, seed_value + day * 101)
				expect(not board.trace().connected, "Every generated day starts unsolved")
				solve(board)
				expect(
					board.trace().connected,
					"Every generated route reaches all checkpoints and crosses the bridge"
				)
				for i in range(3):
					var load = 0
					for package in data.packages:
						if not package.has("invalid") and package.role == Content.TRAINS[i].role:
							load += package.weight
					expect(
						load <= Content.TRAINS[i].capacity,
						"Generated queue never exceeds fleet capacity"
					)
	var book = RecordBook.new()
	for mode in Difficulty.MODES:
		for empty_cash in [false, true]:
			var game = Campaign.new()
			game.begin(mode, 38017)
			for day in range(5):
				expect(game.day == day, "Five days progress in order")
				if game.phase == "intro":
					game.phase = "briefing"
				game.begin_shift()
				if game.phase == "proposal":
					roundtrip(game)
					for _piece in range(40):
						if game.proposal.trace().connected:
							break
						game.proposal.hint()
					expect(
						game.approve_proposal(), "Every difficulty can earn its municipal permit"
					)
					roundtrip(game)
					game.begin_shift()
				if empty_cash:
					game.cash = 0
				var state_before_check = game.snapshot()
				var tasks = Checklist.pending(game)
				expect(
					tasks.clients == game.data().packages.size(),
					"Checklist shows all remaining clients"
				)
				expect(
					game.snapshot() == state_before_check,
					"Reading pending tasks must not change progress"
				)
				if mode == "hard" and day > 0:
					expect(
						not tasks.services.is_empty(),
						"Service is visible before loading the next day's cargo"
					)
				serve(game)
				tasks = Checklist.pending(game)
				expect(
					tasks.clients == 0 and not tasks.packaging and not tasks.cold,
					"Finished queue clears intake and supply tasks"
				)
				solve(game.board)
				prepare_departure(game)
				tasks = Checklist.pending(game)
				expect(
					tasks.station_tasks == 0 and game.can_dispatch(),
					"Cleared checklist matches an authorized departure"
				)
				roundtrip(game)
				var before = game.cash
				if day == 4:
					var previous_release = game.snapshot()
					previous_release.version = 2
					previous_release.erase("municipal_approved")
					previous_release.erase("proposal")
					previous_release.board.erase("debris")
					var previous_file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
					previous_file.store_string(JSON.stringify(previous_release))
					previous_file.close()
					var migrated = Campaign.new()
					expect(
						(
							migrated.load_game(SAVE_PATH)
							and migrated.municipal_approved
							and migrated.can_dispatch()
						),
						"A version 2 final shift resumes without repeating the municipal hearing"
					)
					roundtrip(migrated)
				var debt = game.operations.debt
				var fares = 0
				for entry in game.manifest:
					fares += int(entry.fare)
				expect(
					game.can_dispatch(), "All three modes can dispatch even starting without cash"
				)
				expect(game.complete_delivery(), "Arrival completes")
				expect(
					game.cash == before + fares + 24 - debt,
					"Income settles debt and applies one bonus and cost"
				)
				expect(game.operations.debt == 0, "Earned fares cover essential suppliers")
				expect(not game.complete_delivery(), "Arrival cannot duplicate income")
				roundtrip(game)
				game.next_day()
			var expected = {"easy": 14, "medium": 17, "hard": 21}[mode]
			expect(
				game.phase == "ending" and game.delivered == expected and game.returned == 2,
				"Each difficulty has a playable complete ending"
			)
			expect(book.record(game), "Ending produces a record")
			expect(not book.record(game), "Repeated ending does not duplicate completions")
			expect(book.best(mode).stars == 15, "Perfect play can earn all stars in every mode")
			roundtrip(game)
	expect(book.save_records(RECORDS_PATH), "Records save")
	var restored_book = RecordBook.new()
	expect(
		restored_book.load_records(RECORDS_PATH) and restored_book.modes == book.modes,
		"Records restore by mode"
	)
	# Retry restores consumed supplies and the starting fleet rather than carrying partial work.
	var game = Campaign.new()
	game.begin("hard", 99)
	game.phase = "work"
	serve(game)
	solve(game.board)
	game.complete_delivery()
	game.next_day()
	game.phase = "work"
	var original = game.operations.snapshot()
	game.manage("packaging")
	game.manage("service", 0)
	game.phase = "defeat"
	game.retry_day()
	expect(
		game.operations.snapshot() == original, "Retry recovers the entire operational checkpoint"
	)
	# Version 1 progress uses the original layout and still reaches the same ending.
	game.begin("easy", 770, true)
	var legacy = game.snapshot()
	legacy.version = 1
	for key in ["difficulty", "run_seed", "run_id", "legacy_layout", "operations"]:
		legacy.erase(key)
	legacy.checkpoint.erase("operations")
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var restored = Campaign.new()
	expect(
		restored.load_game(SAVE_PATH) and restored.legacy_layout,
		"Previous release saves migrate safely"
	)
	# Reject malformed new fields atomically.
	for key in ["difficulty", "run_seed", "operations", "legacy_layout"]:
		var invalid = game.snapshot()
		invalid[key] = {"invalid": true}
		file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		file.store_string(JSON.stringify(invalid))
		file.close()
		var before = restored.snapshot()
		expect(
			not restored.load_game(SAVE_PATH) and restored.snapshot() == before,
			"Malformed new fields leave previous state untouched"
		)
	game.begin("easy", 770)
	game.phase = "work"
	game.weigh()
	game.ask_address()
	game.accept_package()
	game.choose_destination(0)
	game.take_payment(Content.fare(0, game.package()))
	game.select_train(0)
	for key in ["destination", "selected_train"]:
		var invalid = game.snapshot()
		invalid[key] = 1
		file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		file.store_string(JSON.stringify(invalid))
		file.close()
		var before = restored.snapshot()
		expect(
			not restored.load_game(SAVE_PATH) and restored.snapshot() == before,
			"Incompatible saved destinations or train roles are rejected atomically"
		)
	DirAccess.remove_absolute(SAVE_PATH)
	DirAccess.remove_absolute(RECORDS_PATH)
	print("JOURNEY TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
