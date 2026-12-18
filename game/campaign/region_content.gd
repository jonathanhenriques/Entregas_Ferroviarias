extends RefCounted

## Clima e recuperação são conteúdo de jornada, sem relógios ou perdas aleatórias.
const ENVIRONMENTS = [
	{
		"id": "forest",
		"name": "Cedro • ramal abandonado",
		"forecast": "Mato e troncos cobrem a via. Limpe o trecho antes de alinhar as peças."
	},
	{
		"id": "rain",
		"name": "Aurora • depois da tempestade",
		"forecast": "A chuva derrubou árvores perto da ponte. A equipe pode retirar tudo sem custo."
	},
	{
		"id": "coast",
		"name": "Porto • neblina no litoral",
		"forecast":
		"Pedras e sal tomaram o ramal do cais. Os postos com bandeira continuam obrigatórios."
	},
	{
		"id": "harvest",
		"name": "Aurora • tempo de colheita",
		"forecast":
		"A comunidade já ajudou na limpeza. Recupere os últimos trechos e cuide da carga fria."
	},
	{
		"id": "renewal",
		"name": "Vale • linhas voltando à vida",
		"forecast":
		"A prefeitura vai analisar sua proposta. Depois da aprovação, conclua a última entrega."
	}
]


static func apply_to(
	data: Dictionary, day: int, mode: String, seed_value: int, legacy: bool
) -> void:
	data.environment = ENVIRONMENTS[day].duplicate()
	data.debris = []
	if legacy:
		return
	var candidates: Array = []
	for i in range(1, data.path.size() - 1):
		if data.path[i] != data.bridge:
			candidates.append(data.path[i])
	var count = [2, 3, 3, 2, 1][day] + (1 if mode == "hard" and day in [1, 2] else 0)
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value + day * 673 + 991
	var target = mini(count, candidates.size())
	while data.debris.size() < target:
		var choice = rng.randi_range(0, candidates.size() - 1)
		var cell = candidates.pop_at(choice)
		data.debris.append({"cell": cell, "kind": "log" if data.debris.size() % 2 == 0 else "rock"})
