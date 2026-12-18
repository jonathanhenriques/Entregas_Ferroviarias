extends RefCounted

const Content = preload("res://game/campaign/campaign_data.gd")


## Resumo derivado do turno: não altera estoque, fila ou regras de partida.
static func pending(game: RefCounted) -> Dictionary:
	var packages: Array = game.data().packages
	var demand: Dictionary = game.operations.demands_for(packages, game.client_index)
	var services: Array = []
	for train in range(Content.TRAINS.size()):
		for package in packages:
			if not package.has("invalid") and package.role == Content.TRAINS[train].role:
				if game.operations.needs_service(train):
					services.append(train)
				break
	var priority = int(game.data().priority_train)
	var result = {
		"clients": packages.size() - game.client_index,
		"debris": game.board.debris_remaining(),
		"packaging": demand.packaging > game.operations.packaging,
		"cold": demand.cold > game.operations.cold_packs,
		"services": services,
		"priority":
		(
			game.operations.enabled()
			and priority >= 0
			and game.operations.priority_selected != priority
		)
	}
	result.station_tasks = (
		int(result.packaging) + int(result.cold) + services.size() + int(result.priority)
	)
	return result


static func description(tasks: Dictionary, route_connected: bool) -> String:
	var parts: PackedStringArray = []
	if tasks.clients > 0:
		parts.append("%d atendimento%s" % [tasks.clients, "s" if tasks.clients > 1 else ""])
	if tasks.debris > 0 and not route_connected:
		parts.append("%d obstruç%s" % [tasks.debris, "ões" if tasks.debris > 1 else "ão"])
	if tasks.packaging and tasks.cold:
		parts.append("embalagens e gelo")
	elif tasks.packaging:
		parts.append("embalagens")
	elif tasks.cold:
		parts.append("gelo")
	if not tasks.services.is_empty():
		parts.append(
			"%d revis%s" % [tasks.services.size(), "ões" if tasks.services.size() > 1 else "ão"]
		)
	if tasks.priority:
		parts.append("ordem de saída")
	if not parts.is_empty():
		return "Pendências: " + " • ".join(parts)
	return (
		"Estação pronta. Libere os trens."
		if route_connected
		else "Balcão e frota prontos. Falta conectar a rota."
	)
