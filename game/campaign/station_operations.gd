extends RefCounted

const Difficulty = preload("res://game/campaign/difficulty_data.gd")
const PACK_BATCH = 6
const PACK_PRICE = 10
const PACK_LIMIT = 18
const COLD_BATCH = 3
const COLD_PRICE = 10
const COLD_LIMIT = 4
const SERVICE_PRICE = 4
var mode: String = "easy"
var day: int = 0
var packaging: int = 6
var cold_packs: int = 1
var wear: Array = [0, 0, 0]
var priority_selected: int = -1
var debt: int = 0
var spent: int = 0
var actions: int = 0


func begin(value: String) -> void:
	mode = value
	packaging = 4 if mode == "hard" else 6
	cold_packs = 1
	wear = [0, 0, 0]
	debt = 0
	start_day(0)


func start_day(value: int) -> void:
	day = value
	priority_selected = -1
	spent = 0
	actions = 0


func enabled() -> bool:
	return Difficulty.management_enabled(mode, day)


func packaging_for(package: Dictionary) -> int:
	return (
		0
		if not enabled() or package.is_empty() or package.has("invalid")
		else (1 if package.role == "postal" else 2)
	)


func cold_for(package: Dictionary) -> int:
	return (
		1
		if (
			enabled()
			and not package.is_empty()
			and not package.has("invalid")
			and package.role == "frio"
		)
		else 0
	)


func cargo_ready(package: Dictionary) -> bool:
	return packaging >= packaging_for(package) and cold_packs >= cold_for(package)


func demands_for(packages: Array, from_index: int = 0) -> Dictionary:
	var result = {"packaging": 0, "cold": 0}
	for i in range(from_index, packages.size()):
		result.packaging += packaging_for(packages[i])
		result.cold += cold_for(packages[i])
	return result


func consume(package: Dictionary) -> void:
	packaging -= packaging_for(package)
	cold_packs -= cold_for(package)


func needs_service(train: int) -> bool:
	return enabled() and wear[train] >= Difficulty.profile(mode).service_interval


func blockers(required_trains: Array, priority: int) -> Array:
	var result: Array = []
	for train in required_trains:
		if needs_service(train):
			result.append("service")
	if enabled() and priority >= 0 and priority_selected != priority:
		result.append("priority")
	return result


func delivered(trains: Array) -> void:
	for train in trains:
		wear[train] += 1


func snapshot() -> Dictionary:
	return {
		"packaging": packaging,
		"cold_packs": cold_packs,
		"wear": wear.duplicate(),
		"priority_selected": priority_selected,
		"debt": debt,
		"spent": spent,
		"actions": actions
	}


func restore(data: Dictionary) -> bool:
	for key in ["packaging", "cold_packs", "priority_selected", "debt", "spent", "actions"]:
		if not data.get(key) is int:
			return false
	if (
		data.packaging < 0
		or data.packaging > PACK_LIMIT
		or data.cold_packs < 0
		or data.cold_packs > COLD_LIMIT
		or data.priority_selected < -1
		or data.priority_selected > 2
		or data.debt < 0
		or data.debt > 10000
		or data.spent < 0
		or data.actions < 0
	):
		return false
	if not data.get("wear") is Array or data.wear.size() != 3:
		return false
	for value in data.wear:
		if not value is int or value < 0 or value > 5:
			return false
	packaging = data.packaging
	cold_packs = data.cold_packs
	wear = data.wear.duplicate()
	priority_selected = data.priority_selected
	debt = data.debt
	spent = data.spent
	actions = data.actions
	return true
