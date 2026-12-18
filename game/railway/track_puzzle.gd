extends RefCounted

## Cada peça possui duas saídas. Só conexões recíprocas conduzem o trem.
const DIRS = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var width: int
var height: int
var tiles: Array = []
var solution: Array = []
var checkpoints: Array = []
var start: Vector2i
var finish: Vector2i
var moves: int = 0
var hints: int = 0
var history: Array = []
var initial_rotations: Array = []
var initial_debris: Array = []
var environment: Dictionary = {}


func setup(data: Dictionary, seed_value: int) -> void:
	width = data.width
	height = data.height
	solution.clear()
	checkpoints.clear()
	tiles.clear()
	history.clear()
	initial_rotations.clear()
	initial_debris.clear()
	environment = (
		data.get("environment", {}).duplicate(true) if data.get("environment") is Dictionary else {}
	)
	moves = 0
	hints = 0
	for xy in data.path:
		solution.append(Vector2i(xy[0], xy[1]))
	for xy in data.checks:
		checkpoints.append(Vector2i(xy[0], xy[1]))
	start = solution.front()
	finish = solution.back()
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in range(height):
		for x in range(width):
			var cell = Vector2i(x, y)
			var path_index = solution.find(cell)
			var bridge = (
				not data.bridge.is_empty() and cell == Vector2i(data.bridge[0], data.bridge[1])
			)
			var river = not data.bridge.is_empty() and x == int(data.bridge[0])
			var tile = {
				"kind": "empty",
				"rotation": 0,
				"answer": 0,
				"locked": false,
				"river": river,
				"bridge": bridge,
				"debris": ""
			}
			if path_index >= 0:
				var before: Vector2i = (
					Vector2i.LEFT if path_index == 0 else solution[path_index - 1] - cell
				)
				var after: Vector2i = (
					Vector2i.RIGHT
					if path_index == solution.size() - 1
					else solution[path_index + 1] - cell
				)
				var a = DIRS.find(before)
				var b = DIRS.find(after)
				tile.kind = "straight" if (a + 2) % 4 == b else "curve"
				for rotation in range(4):
					tile.rotation = rotation
					var ports = _ports(tile)
					if ports.has(a) and ports.has(b):
						tile.answer = rotation
						break
				tile.locked = bridge or cell == start or cell == finish
				tile.rotation = tile.answer if tile.locked else rng.randi_range(0, 3)
			elif river:
				tile.kind = "water"
			elif rng.randf() < float(data.get("distractors", 0.48)):
				tile.kind = "straight" if rng.randf() < 0.42 else "curve"
				tile.rotation = rng.randi_range(0, 3)
			tiles.append(tile)
			initial_rotations.append(tile.rotation)
			initial_debris.append("")
	# Só peças de via recebem obstruções; dados decorativos inválidos são ignorados.
	var authored_debris = data.get("debris", [])
	if authored_debris is Array:
		for obstruction in authored_debris:
			if not obstruction is Dictionary:
				continue
			var xy = obstruction.get("cell", [])
			if not xy is Array or xy.size() != 2 or not _integer(xy[0]) or not _integer(xy[1]):
				continue
			var cell = Vector2i(int(xy[0]), int(xy[1]))
			var kind = obstruction.get("kind", "")
			if inside(cell) and kind in ["log", "rock"] and not ports_at(cell).is_empty():
				tiles[index(cell)].debris = kind
				initial_debris[index(cell)] = kind
	# Garante que cada fase começa com um problema real a resolver.
	if trace().connected:
		for cell in solution:
			if not tiles[index(cell)].locked:
				tiles[index(cell)].rotation = (int(tiles[index(cell)].rotation) + 1) % 4
				initial_rotations[index(cell)] = tiles[index(cell)].rotation
				break


func index(cell: Vector2i) -> int:
	return cell.y * width + cell.x


func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func _ports(tile: Dictionary) -> Array:
	var r = int(tile.rotation)
	if tile.kind == "straight":
		return [r, (r + 2) % 4]
	if tile.kind == "curve":
		return [r, (r + 1) % 4]
	return []


func ports_at(cell: Vector2i) -> Array:
	return _ports(tiles[index(cell)]) if inside(cell) else []


func rotate(cell: Vector2i, direction: int = 1) -> bool:
	if not inside(cell):
		return false
	var idx = index(cell)
	var tile: Dictionary = tiles[idx]
	if tile.locked or not tile.debris.is_empty() or _ports(tile).is_empty():
		return false
	history.append([idx, tile.rotation])
	tile.rotation = posmod(int(tile.rotation) + direction, 4)
	moves += 1
	return true


func clear_debris(cell: Vector2i) -> bool:
	if not inside(cell):
		return false
	var idx = index(cell)
	var tile: Dictionary = tiles[idx]
	if tile.debris.is_empty():
		return false
	history.append(["clear", idx, tile.debris])
	tile.debris = ""
	moves += 1
	return true


func debris_remaining() -> int:
	var remaining = 0
	for tile in tiles:
		if not tile.debris.is_empty():
			remaining += 1
	return remaining


func undo() -> bool:
	if history.is_empty():
		return false
	var previous: Array = history.pop_back()
	if previous[0] is String and previous[0] == "clear":
		tiles[int(previous[1])].debris = previous[2]
	elif previous[0] is String and previous[0] == "reset":
		for i in range(tiles.size()):
			tiles[i].rotation = int(previous[1][i])
	else:
		tiles[int(previous[0])].rotation = int(previous[1])
	moves += 1
	return true


func reset() -> void:
	var before: Array = []
	for tile in tiles:
		before.append(tile.rotation)
	history.append(["reset", before])
	for i in range(tiles.size()):
		tiles[i].rotation = initial_rotations[i]
	moves += 1


func hint() -> Vector2i:
	if trace().connected:
		return Vector2i(-1, -1)
	for cell in solution:
		var tile: Dictionary = tiles[index(cell)]
		if not tile.debris.is_empty():
			clear_debris(cell)
			hints += 1
			return cell
		var answer = tile.duplicate()
		answer.rotation = tile.answer
		if (
			not tile.locked
			and _ports(tile) != _ports(answer)
			and not (_ports(tile).has(_ports(answer)[0]) and _ports(tile).has(_ports(answer)[1]))
		):
			history.append([index(cell), tile.rotation])
			tile.rotation = tile.answer
			hints += 1
			moves += 1
			return cell
	return Vector2i(-1, -1)


func trace() -> Dictionary:
	var visited: Array = []
	var cell = start
	var incoming = 3
	for _step in range(width * height + 1):
		if not inside(cell) or visited.has(cell):
			return {
				"connected": false,
				"path": visited,
				"reason": "A linha termina fora da estação ou forma um circuito."
			}
		if not tiles[index(cell)].debris.is_empty():
			return {
				"connected": false,
				"path": visited,
				"blocked_cell": cell,
				"reason": "Via obstruída. Clique nos troncos ou nas pedras para liberar a passagem."
			}
		var ports = ports_at(cell)
		if not ports.has(incoming):
			return {
				"connected": false,
				"path": visited,
				"reason": "Há pontas de trilho desencontradas. Gire as peças para unir a linha."
			}
		visited.append(cell)
		var outgoing: int = ports[1] if ports[0] == incoming else ports[0]
		if cell == finish and outgoing == 1:
			for checkpoint in checkpoints:
				if not visited.has(checkpoint):
					return {
						"connected": false,
						"path": visited,
						"reason": "A rota precisa passar por todos os postos com bandeira."
					}
			return {
				"connected": true,
				"path": visited,
				"reason": "Rota segura. Todos os postos foram conectados."
			}
		cell += DIRS[outgoing]
		incoming = (outgoing + 2) % 4
	return {"connected": false, "path": visited, "reason": "A linha forma um circuito."}


func snapshot() -> Dictionary:
	var rotations: Array = []
	var debris: Array = []
	for tile in tiles:
		rotations.append(tile.rotation)
		debris.append(tile.debris)
	return {
		"rotations": rotations,
		"debris": debris,
		"moves": moves,
		"hints": hints,
		"history": history.duplicate(true)
	}


func restore(data: Dictionary) -> bool:
	var rotations = data.get("rotations", [])
	if not rotations is Array or rotations.size() != tiles.size():
		return false
	for i in range(tiles.size()):
		if (
			not (rotations[i] is float or rotations[i] is int)
			or rotations[i] < 0
			or rotations[i] > 3
			or rotations[i] != floor(float(rotations[i]))
		):
			return false
		if tiles[i].locked and int(rotations[i]) != int(tiles[i].answer):
			return false
	if not data.get("history", []) is Array:
		return false
	for key in ["moves", "hints"]:
		if not _integer(data.get(key, 0)):
			return false
	var debris: Array = []
	if data.has("debris"):
		if not data.debris is Array or data.debris.size() != tiles.size():
			return false
		for i in range(tiles.size()):
			var kind = data.debris[i]
			if not kind is String or (kind != "" and kind != initial_debris[i]):
				return false
			debris.append(kind)
	else:
		# Saves anteriores à restauração não devem ganhar trabalho inesperado ao carregar.
		debris.resize(tiles.size())
		debris.fill("")
	for i in range(tiles.size()):
		tiles[i].rotation = int(rotations[i])
		tiles[i].debris = debris[i]
	moves = maxi(0, int(data.get("moves", 0)))
	hints = maxi(0, int(data.get("hints", 0)))
	history.clear()
	for step in data.get("history", []):
		if (
			data.has("debris")
			and step is Array
			and step.size() == 3
			and step[0] == "clear"
			and _integer(step[1])
			and step[1] >= 0
			and step[1] < tiles.size()
			and step[2] is String
			and step[2] in ["log", "rock"]
			and step[2] == initial_debris[int(step[1])]
		):
			history.append(["clear", int(step[1]), step[2]])
			continue
		if (
			step is Array
			and step.size() == 2
			and step[0] is String
			and step[0] == "reset"
			and step[1] is Array
			and step[1].size() == tiles.size()
		):
			var valid = true
			var previous_rotations: Array = []
			for i in range(tiles.size()):
				var angle = step[1][i]
				if (
					not (angle is int or angle is float)
					or angle < 0
					or angle > 3
					or angle != floor(float(angle))
					or (tiles[i].locked and angle != tiles[i].answer)
				):
					valid = false
					break
				previous_rotations.append(int(angle))
			if valid:
				history.append(["reset", previous_rotations])
			continue
		if (
			step is Array
			and step.size() == 2
			and _integer(step[0])
			and _integer(step[1])
			and step[0] >= 0
			and step[0] < tiles.size()
			and step[1] >= 0
			and step[1] <= 3
			and not tiles[int(step[0])].locked
		):
			history.append([int(step[0]), int(step[1])])
	return true


func _integer(value: Variant) -> bool:
	return (
		(value is int or value is float)
		and is_finite(float(value))
		and float(value) == floor(float(value))
	)
