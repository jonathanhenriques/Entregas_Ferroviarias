extends "res://game/railway/track_puzzle.gd"

## Uma proposta de obras: orçamento público estimado, sem retirar dinheiro da companhia.
const BUDGET = 48
const TRACK_PRICE = 4
const PROTECTED = [Vector2i(3, 1), Vector2i(3, 2), Vector2i(4, 2)]
const ROUTE = [[0, 2], [1, 2], [2, 2], [2, 1], [2, 0], [3, 0], [4, 0], [4, 1], [5, 1], [6, 1]]
var blueprint: Array = []
var edits: Array = []


func begin() -> void:
	setup(
		{
			"width": 7,
			"height": 4,
			"path": ROUTE,
			"checks": [[2, 2], [4, 0]],
			"bridge": [],
			"distractors": 0
		},
		447
	)
	blueprint.clear()
	edits.clear()
	for i in range(tiles.size()):
		var tile: Dictionary = tiles[i]
		blueprint.append({"kind": tile.kind, "rotation": tile.answer})
		tile.protected = PROTECTED.has(Vector2i(i % width, i / width))
		if not tile.locked:
			tile.kind = "empty"
			tile.rotation = 0
	moves = 0
	hints = 0
	history.clear()


func estimate() -> int:
	var total = 0
	for tile in tiles:
		if tile.kind in ["straight", "curve"]:
			total += TRACK_PRICE
	return total


func place_track(cell: Vector2i, kind: String, rotation: int) -> bool:
	if not inside(cell) or not kind in ["straight", "curve", "erase"]:
		return false
	var tile: Dictionary = tiles[index(cell)]
	if tile.locked or tile.get("protected", false):
		return false
	var next_kind = "empty" if kind == "erase" else kind
	var next_rotation = 0 if next_kind == "empty" else posmod(rotation, 4)
	if tile.kind == next_kind and tile.rotation == next_rotation:
		return false
	_remember()
	tile.kind = next_kind
	tile.rotation = next_rotation
	moves += 1
	return true


func rotate(cell: Vector2i, direction: int = 1) -> bool:
	if not inside(cell):
		return false
	var tile: Dictionary = tiles[index(cell)]
	if tile.locked or not tile.kind in ["straight", "curve"]:
		return false
	_remember()
	tile.rotation = posmod(int(tile.rotation) + direction, 4)
	moves += 1
	return true


func _pieces() -> Array:
	var result: Array = []
	for tile in tiles:
		result.append({"kind": tile.kind, "rotation": tile.rotation})
	return result


func _remember() -> void:
	edits.append(_pieces())
	if edits.size() > 100:
		edits.pop_front()


func _apply_pieces(pieces: Array) -> void:
	for i in range(tiles.size()):
		tiles[i].kind = pieces[i].kind
		tiles[i].rotation = int(pieces[i].rotation)


func undo() -> bool:
	if edits.is_empty():
		return false
	_apply_pieces(edits.pop_back())
	moves += 1
	return true


func reset() -> void:
	_remember()
	for tile in tiles:
		if not tile.locked:
			tile.kind = "empty"
			tile.rotation = 0
	moves += 1


func hint() -> Vector2i:
	if trace().connected:
		return Vector2i(-1, -1)
	# Remove sobras antes de orientar a próxima peça. Sugestões não custam estrelas.
	for i in range(tiles.size()):
		var cell = Vector2i(i % width, i / width)
		if not solution.has(cell) and tiles[i].kind in ["straight", "curve"]:
			place_track(cell, "erase", 0)
			hints += 1
			return cell
	for cell in solution:
		var idx = index(cell)
		var target: Dictionary = blueprint[idx]
		if tiles[idx].kind != target.kind or _ports(tiles[idx]) != _ports(target):
			place_track(cell, target.kind, target.rotation)
			hints += 1
			return cell
	return Vector2i(-1, -1)


func trace() -> Dictionary:
	var result = super.trace()
	result.cost = estimate()
	result.budget = BUDGET
	result.linked = result.connected
	result.served = 0
	for checkpoint in checkpoints:
		if result.path.has(checkpoint):
			result.served += 1
	if not result.connected:
		if "postos" in result.reason:
			result.reason = "Falta incluir feira e escola na ligação ao hospital. Siga as duas bandeiras."
		elif "desencontradas" in result.reason:
			result.reason = "A ligação está incompleta. Coloque peças e confira o giro nas pontas abertas."
		else:
			result.reason = "A proposta termina fora dos serviços ou forma um circuito. Revise as conexões."
	else:
		for i in range(tiles.size()):
			if (
				tiles[i].kind in ["straight", "curve"]
				and not result.path.has(Vector2i(i % width, i / width))
			):
				result.connected = false
				result.reason = "Há trilhos soltos no mapa. Recolha as sobras com a borracha."
				break
	if result.cost > BUDGET:
		result.connected = false
		result.reason = "O orçamento passou de C$ %d. Recolha peças ou encurte a proposta." % BUDGET
	if result.connected:
		result.reason = "Proposta viável: serviços conectados, parque protegido e orçamento respeitado."
	return result


func snapshot() -> Dictionary:
	return {"pieces": _pieces(), "edits": edits.duplicate(true), "moves": moves, "hints": hints}


func _valid_pieces(value: Variant) -> bool:
	if not value is Array or value.size() != tiles.size():
		return false
	for i in range(value.size()):
		var piece = value[i]
		if (
			not piece is Dictionary
			or not piece.get("kind") is String
			or not piece.kind in ["empty", "straight", "curve"]
		):
			return false
		if (
			not (piece.get("rotation") is int or piece.get("rotation") is float)
			or piece.rotation != floor(float(piece.rotation))
			or piece.rotation < 0
			or piece.rotation > 3
		):
			return false
		if tiles[i].locked and (piece.kind != tiles[i].kind or piece.rotation != tiles[i].answer):
			return false
		if tiles[i].get("protected", false) and piece.kind != "empty":
			return false
	return true


func restore(value: Dictionary) -> bool:
	if (
		not _valid_pieces(value.get("pieces"))
		or not value.get("edits") is Array
		or value.edits.size() > 100
	):
		return false
	for key in ["moves", "hints"]:
		if (
			not (value.get(key) is int or value.get(key) is float)
			or not is_finite(float(value[key]))
			or value[key] < 0
			or value[key] != floor(float(value[key]))
		):
			return false
	for entry in value.edits:
		if not _valid_pieces(entry):
			return false
	_apply_pieces(value.pieces)
	edits.clear()
	for entry in value.edits:
		var normalized: Array = []
		for piece in entry:
			normalized.append({"kind": piece.kind, "rotation": int(piece.rotation)})
		edits.append(normalized)
	moves = int(value.moves)
	hints = int(value.hints)
	return true
