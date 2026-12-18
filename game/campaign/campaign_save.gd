extends RefCounted

## Valida todo o arquivo antes de alterar a campanha em memória.
const Content = preload("res://game/campaign/campaign_data.gd")
const Difficulty = preload("res://game/campaign/difficulty_data.gd")
const Planner = preload("res://game/campaign/journey_planner.gd")
const Puzzle = preload("res://game/railway/track_puzzle.gd")
const Operations = preload("res://game/campaign/station_operations.gd")
const Proposal = preload("res://game/campaign/municipal_proposal.gd")
const SCALARS = [
	"day",
	"cash",
	"trust",
	"delivered",
	"returned",
	"total_errors",
	"day_errors",
	"day_income",
	"client_index",
	"destination",
	"selected_train"
]


static func load_into(game: RefCounted, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parser = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return false
	var parsed = normalize(parser.data)
	if not parsed is Dictionary or not parsed.get("version") is int:
		return false
	if not parsed.version in [1, 2, 3]:
		return false
	for key in SCALARS:
		if not parsed.get(key) is int:
			return false
	for key in ["weighed", "address_known", "paid"]:
		if not parsed.get(key) is bool:
			return false
	if parsed.has("inspected") and not parsed.inspected is bool:
		return false
	if (
		parsed.day < 0
		or parsed.day >= Content.DAYS.size()
		or parsed.cash < 0
		or parsed.trust < 0
		or parsed.trust > 100
	):
		return false
	for key in ["delivered", "returned", "total_errors", "day_errors", "day_income"]:
		if parsed[key] < 0:
			return false
	if (
		parsed.destination < -1
		or parsed.destination > 2
		or parsed.selected_train < -1
		or parsed.selected_train > 2
	):
		return false
	var mode: String = "easy"
	var run_seed: int = 770
	var legacy: bool = true
	var run_id = "legacy-%d-%d" % [parsed.day, parsed.delivered]
	if parsed.version >= 2:
		if not parsed.get("difficulty") is String or not parsed.difficulty in Difficulty.MODES:
			return false
		if not parsed.get("run_seed") is int or parsed.run_seed < 1 or parsed.run_seed > 999999:
			return false
		if not parsed.get("run_id") is String or parsed.run_id.is_empty():
			return false
		if not parsed.get("legacy_layout") is bool:
			return false
		mode = parsed.difficulty
		run_seed = parsed.run_seed
		legacy = parsed.legacy_layout
		run_id = parsed.run_id
	var data = Planner.build_day(parsed.day, mode, run_seed, legacy)
	if parsed.client_index < 0 or parsed.client_index > data.packages.size():
		return false
	if (
		not parsed.get("phase") is String
		or not (
			parsed.phase in ["intro", "briefing", "proposal", "work", "report", "ending", "defeat"]
		)
	):
		return false
	for key in ["manifest", "reports", "upgrades"]:
		if not parsed.get(key) is Array:
			return false
	if not parsed.get("checkpoint") is Dictionary or not parsed.get("board") is Dictionary:
		return false
	var candidate = Puzzle.new()
	candidate.setup(data, run_seed + parsed.day * 101)
	if not candidate.restore(parsed.board):
		return false
	var expected_manifest: Array = []
	for i in range(parsed.client_index):
		var package: Dictionary = data.packages[i]
		if package.has("invalid"):
			continue
		var train_index = -1
		for train in range(Content.TRAINS.size()):
			if Content.TRAINS[train].role == package.role:
				train_index = train
		expected_manifest.append(
			{
				"item": package.item,
				"weight": package.weight,
				"train": train_index,
				"fare": Content.fare(parsed.day, package)
			}
		)
	if parsed.manifest != expected_manifest:
		return false
	var inspected: bool = parsed.get("inspected", parsed.destination >= 0 or parsed.paid)
	if inspected and (not parsed.weighed or not parsed.address_known):
		return false
	if parsed.destination >= 0 and not inspected:
		return false
	if parsed.paid and parsed.destination < 0:
		return false
	if parsed.selected_train >= 0 and not parsed.paid:
		return false
	if parsed.client_index == data.packages.size():
		if (
			inspected
			or parsed.paid
			or parsed.weighed
			or parsed.address_known
			or parsed.destination >= 0
			or parsed.selected_train >= 0
		):
			return false
	elif inspected and data.packages[parsed.client_index].has("invalid"):
		return false
	if parsed.destination >= 0 and parsed.destination != data.station:
		return false
	if parsed.selected_train >= 0 and parsed.client_index < data.packages.size():
		if Content.TRAINS[parsed.selected_train].role != data.packages[parsed.client_index].role:
			return false
	if (
		parsed.phase in ["report", "ending"]
		and (parsed.client_index != data.packages.size() or not candidate.trace().connected)
	):
		return false
	for i in range(parsed.reports.size()):
		var report = parsed.reports[i]
		if (
			not report is Dictionary
			or not report.has_all(
				["day", "income", "bonus", "cost", "stars", "delivered", "errors", "moves", "hints"]
			)
		):
			return false
		for key in report:
			if not report[key] is int or report[key] < 0:
				return false
		if report.day != i or report.stars < 1 or report.stars > 3:
			return false
	var unique: Array = []
	for upgrade in parsed.upgrades:
		if (
			not upgrade is String
			or not upgrade in ["scale", "guide", "workshop"]
			or unique.has(upgrade)
		):
			return false
		unique.append(upgrade)
	if not parsed.checkpoint.has_all(["cash", "trust", "delivered", "returned", "total_errors"]):
		return false
	for key in ["cash", "trust", "delivered", "returned", "total_errors"]:
		if not parsed.checkpoint[key] is int or parsed.checkpoint[key] < 0:
			return false
	if parsed.checkpoint.trust > 100:
		return false
	var expected_reports = parsed.day + (1 if parsed.phase in ["report", "ending"] else 0)
	if parsed.reports.size() != expected_reports or (parsed.phase == "ending" and parsed.day != 4):
		return false
	var operations = Operations.new()
	operations.begin(mode)
	operations.day = parsed.day
	if parsed.version >= 2:
		if not parsed.get("operations") is Dictionary or not operations.restore(parsed.operations):
			return false
		var checkpoint_ops = Operations.new()
		if (
			not parsed.checkpoint.get("operations") is Dictionary
			or not checkpoint_ops.restore(parsed.checkpoint.operations)
		):
			return false
	else:
		parsed.checkpoint.operations = operations.snapshot()
	var proposal = Proposal.new()
	proposal.begin()
	var approved = false
	if parsed.version >= 3:
		if (
			not parsed.get("municipal_approved") is bool
			or not parsed.get("proposal") is Dictionary
			or not proposal.restore(parsed.proposal)
		):
			return false
		approved = parsed.municipal_approved
		if approved and (parsed.day != 4 or not proposal.trace().connected):
			return false
		if (
			parsed.day == 4
			and parsed.phase in ["work", "report", "ending", "defeat"]
			and not approved
		):
			return false
	elif parsed.day == 4 and parsed.phase in ["work", "report", "ending", "defeat"]:
		# Uma entrega já iniciada em versão antiga não volta à audiência.
		for _step in range(40):
			if proposal.trace().connected:
				break
			proposal.hint()
		approved = true
	if parsed.phase == "proposal" and (parsed.day != 4 or parsed.client_index != 0):
		return false
	# Aplicação atômica: nenhuma validação pendente a partir daqui.
	for key in SCALARS:
		game.set(key, parsed[key])
	game.phase = parsed.phase
	game.difficulty = mode
	game.run_seed = run_seed
	game.run_id = run_id
	game.legacy_layout = legacy
	game.prepared_day = data
	game.board = candidate
	game.operations = operations
	game.proposal = proposal
	game.municipal_approved = approved
	game.weighed = parsed.weighed
	game.address_known = parsed.address_known
	game.inspected = inspected
	game.paid = parsed.paid
	game.manifest = parsed.manifest
	game.reports = parsed.reports
	game.upgrades = parsed.upgrades
	game.checkpoint = parsed.checkpoint
	return true


static func normalize(value: Variant) -> Variant:
	if value is float and value == floor(value):
		return int(value)
	if value is Array:
		var result: Array = []
		for entry in value:
			result.append(normalize(entry))
		return result
	if value is Dictionary:
		var result: Dictionary = {}
		for key in value:
			result[key] = normalize(value[key])
		return result
	return value
