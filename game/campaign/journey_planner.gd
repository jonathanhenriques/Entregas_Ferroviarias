extends RefCounted

const Content = preload("res://game/campaign/campaign_data.gd")
const Difficulty = preload("res://game/campaign/difficulty_data.gd")
const Regions = preload("res://game/campaign/region_content.gd")
const EXTRA_CLIENTS = {
	1:
	[
		{
			"client": "Bia, da farmácia",
			"item": "Caixas de curativos",
			"weight": 3,
			"role": "carga",
			"address": "Farmácia da Praça, 19",
			"dialog": "Os produtores voltaram à feira. Precisamos repor o estoque."
		}
	],
	2:
	[
		{
			"client": "Rádio comunitária",
			"item": "Peças do transmissor",
			"weight": 4,
			"role": "carga",
			"address": "Rua do Farol, 14",
			"dialog": "O porto precisa ouvir as notícias das comunidades."
		},
		{
			"client": "Paula, do cais",
			"item": "Cartas dos marinheiros",
			"weight": 2,
			"role": "postal",
			"address": "Agência do Porto, 9",
			"dialog": "As famílias estão esperando estas cartas."
		}
	],
	3:
	[
		{
			"client": "Casa das Sementes",
			"item": "Sementes para a próxima safra",
			"weight": 4,
			"role": "carga",
			"address": "Cooperativa, 33",
			"dialog": "A colheita termina, mas a próxima já começa."
		},
		{
			"client": "Dona Amélia",
			"item": "Documentos da cooperativa",
			"weight": 2,
			"role": "postal",
			"address": "Associação Rural, 11",
			"dialog": "Não podemos deixar a papelada para depois."
		}
	],
	4:
	[
		{
			"client": "Associação do Vale",
			"item": "Placas da nova linha",
			"weight": 4,
			"role": "carga",
			"address": "Estação Regional, 2",
			"dialog": "Cada vila merece seu nome na nova estação."
		},
		{
			"client": "Arquivo regional",
			"item": "Registro do novo contrato",
			"weight": 2,
			"role": "postal",
			"address": "Conselho Regional, 7",
			"dialog": "A decisão das comunidades precisa chegar ao conselho."
		}
	]
}


static func build_day(day: int, mode: String, run_seed: int, legacy: bool = false) -> Dictionary:
	var result: Dictionary = Content.DAYS[day].duplicate(true)
	result.priority_train = -1
	result.priority_item = ""
	if legacy:
		Regions.apply_to(result, day, mode, run_seed, true)
		return result
	var rng = RandomNumberGenerator.new()
	rng.seed = run_seed + day * 104729
	result.distractors = Difficulty.profile(mode).distractors
	if day > 0 and mode != "easy":
		result.height += 1
		if mode == "hard":
			result.width += 1
			var last: Array = result.path.back()
			result.path.append([last[0] + 1, last[1]])
		var detours = mini(3, day) if mode == "medium" else day + 1
		_add_detours(result, detours, rng)
	if rng.randi_range(0, 1) == 1:
		_mirror_vertical(result)
	if mode != "easy" and day > 0:
		var extras: Array = EXTRA_CLIENTS[day]
		var count = (1 if day >= 2 else 0) if mode == "medium" else extras.size()
		for i in range(count):
			var extra: Dictionary = extras[i].duplicate(true)
			extra.address += " • " + result.place
			result.packages.append(extra)
		_vary_weights(result.packages, rng)
		# Fisher-Yates utiliza o RNG da expedição; salvar e reabrir mantém a mesma fila.
		for i in range(result.packages.size() - 1, 0, -1):
			var other = rng.randi_range(0, i)
			var swap = result.packages[i]
			result.packages[i] = result.packages[other]
			result.packages[other] = swap
	if mode == "hard" and day >= 2:
		result.priority_train = rng.randi_range(0, Content.TRAINS.size() - 1)
		for package in result.packages:
			if (
				not package.has("invalid")
				and package.role == Content.TRAINS[result.priority_train].role
			):
				package.priority = true
				result.priority_item = package.item
				break
	Regions.apply_to(result, day, mode, run_seed, false)
	return result


static func _add_detours(data: Dictionary, count: int, rng: RandomNumberGenerator) -> void:
	for _attempt in range(count):
		var candidates: Array = []
		for i in range(data.path.size() - 1):
			var a = Vector2i(data.path[i][0], data.path[i][1])
			var b = Vector2i(data.path[i + 1][0], data.path[i + 1][1])
			if not data.bridge.is_empty() and (a.x == data.bridge[0] or b.x == data.bridge[0]):
				continue
			var normal = Vector2i(-(b - a).y, (b - a).x)
			for direction in [-1, 1]:
				var p = a + normal * direction
				var q = b + normal * direction
				if (
					p.x < 0
					or q.x < 0
					or p.x >= data.width
					or q.x >= data.width
					or p.y < 0
					or q.y < 0
					or p.y >= data.height
					or q.y >= data.height
				):
					continue
				if data.path.has([p.x, p.y]) or data.path.has([q.x, q.y]):
					continue
				if not data.bridge.is_empty() and (p.x == data.bridge[0] or q.x == data.bridge[0]):
					continue
				candidates.append([i, [p.x, p.y], [q.x, q.y]])
		if candidates.is_empty():
			break
		var chosen: Array = candidates[rng.randi_range(0, candidates.size() - 1)]
		data.path.insert(chosen[0] + 1, chosen[1])
		data.path.insert(chosen[0] + 2, chosen[2])


static func _mirror_vertical(data: Dictionary) -> void:
	for key in ["path", "checks"]:
		for xy in data[key]:
			xy[1] = data.height - 1 - xy[1]
	if not data.bridge.is_empty():
		data.bridge[1] = data.height - 1 - data.bridge[1]


static func _vary_weights(packages: Array, rng: RandomNumberGenerator) -> void:
	var loads = {"postal": 0, "frio": 0, "carga": 0}
	for package in packages:
		if not package.has("invalid"):
			loads[package.role] += package.weight
	for package in packages:
		if package.has("invalid"):
			continue
		var delta = rng.randi_range(-1, 1)
		var capacity = 0
		for train in Content.TRAINS:
			if train.role == package.role:
				capacity = train.capacity
		if package.weight + delta >= 1 and loads[package.role] + delta <= capacity:
			package.weight += delta
			loads[package.role] += delta
		if package.has("declared_weight"):
			package.declared_weight = maxi(1, package.weight - 1)
