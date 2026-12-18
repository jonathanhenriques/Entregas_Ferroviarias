extends RefCounted

const Difficulty = preload("res://game/campaign/difficulty_data.gd")
const Codec = preload("res://game/campaign/campaign_save.gd")
var modes: Dictionary = {}
var completed_runs: Array = []


func best(mode: String) -> Dictionary:
	return modes.get(mode, {"completed": 0, "stars": 0, "errors": 0, "seed": 0})


func record(game: RefCounted) -> bool:
	if game.phase != "ending" or completed_runs.has(game.run_id):
		return false
	var stars = 0
	for report in game.reports:
		stars += int(report.stars)
	var previous: Dictionary = best(game.difficulty).duplicate()
	if stars > previous.stars or (stars == previous.stars and game.total_errors < previous.errors):
		previous.stars = stars
		previous.errors = game.total_errors
		previous.seed = game.run_seed
	previous.completed += 1
	modes[game.difficulty] = previous
	completed_runs.append(game.run_id)
	return true


func save_records(path: String) -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"modes": modes, "runs": completed_runs}))
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func load_records(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed = Codec.normalize(JSON.parse_string(FileAccess.get_file_as_string(path)))
	if (
		not parsed is Dictionary
		or not parsed.get("modes") is Dictionary
		or not parsed.get("runs") is Array
	):
		return false
	for mode in parsed.modes:
		if not mode in Difficulty.MODES or not parsed.modes[mode] is Dictionary:
			return false
		var entry: Dictionary = parsed.modes[mode]
		for key in ["completed", "stars", "errors", "seed"]:
			if not entry.get(key) is int or entry[key] < 0:
				return false
		if entry.stars > 15 or entry.seed > 999999:
			return false
	for id in parsed.runs:
		if not id is String or id.is_empty():
			return false
	modes = parsed.modes
	completed_runs = parsed.runs
	return true
