extends RefCounted

## Dificuldade aumenta decisões e volume de trabalho, sem cronômetro ou dicas limitadas.
const MODES = ["easy", "medium", "hard"]
const PROFILES = {
	"easy":
	{
		"name": "Fácil",
		"free_hints": 3,
		"service_interval": 99,
		"distractors": 0.25,
		"description":
		"Trilhos mais claros, 14 entregas e 3 dicas gratuitas por jornada. Foque no balcão."
	},
	"medium":
	{
		"name": "Médio",
		"free_hints": 1,
		"service_interval": 2,
		"distractors": 0.48,
		"description":
		"17 entregas, estoques e revisões a cada duas viagens. Rotas um pouco maiores."
	},
	"hard":
	{
		"name": "Difícil",
		"free_hints": 0,
		"service_interval": 1,
		"distractors": 0.60,
		"description":
		"21 entregas, mais reposições, frota e ordem de saída. Desafio de gestão, sem pressa."
	}
}


static func profile(mode: String) -> Dictionary:
	return PROFILES.get(mode, PROFILES.easy)


static func management_enabled(mode: String, day: int) -> bool:
	return mode != "easy" and day >= 1
