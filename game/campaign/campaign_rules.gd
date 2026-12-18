extends RefCounted

## Balanceamento compartilhado entre regras e apresentação.
const STARTING_CASH = 180
const STARTING_TRUST = 60
const ERROR_TRUST_COST = 5
const DELIVERY_TRUST_GAIN = 8
const OPERATION_COST = 12
const BONUS_PER_STAR = 12
const WORKSHOP_FREE_HINTS = 2
const UPGRADES = [
	{
		"id": "scale",
		"title": "Balança calibrada",
		"description": "Pesagem automática no balcão",
		"price": 60
	},
	{
		"id": "guide",
		"title": "Ficha de atendimento",
		"description": "Revela o endereço na chegada",
		"price": 70
	},
	{
		"id": "workshop",
		"title": "Oficina equipada",
		"description": "Duas dicas sem custo na avaliação",
		"price": 80
	}
]


static func upgrade_price(id: String) -> int:
	for upgrade in UPGRADES:
		if upgrade.id == id:
			return upgrade.price
	return -1
