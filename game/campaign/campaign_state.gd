extends RefCounted

const Rules = preload("res://game/campaign/campaign_rules.gd")
const Content = preload("res://game/campaign/campaign_data.gd")
const Puzzle = preload("res://game/railway/track_puzzle.gd")
const Difficulty = preload("res://game/campaign/difficulty_data.gd")
const Planner = preload("res://game/campaign/journey_planner.gd")
const Operations = preload("res://game/campaign/station_operations.gd")
const SaveCodec = preload("res://game/campaign/campaign_save.gd")
const Proposal = preload("res://game/campaign/municipal_proposal.gd")
const SAVE_PATH = "user://trilhos_do_amanha_v1.json"
var day: int = 0
var cash: int = Rules.STARTING_CASH
var trust: int = Rules.STARTING_TRUST
var delivered: int = 0
var returned: int = 0
var total_errors: int = 0
var day_errors: int = 0
var day_income: int = 0
var phase: String = "intro"
var client_index: int = 0
var weighed: bool = false
var address_known: bool = false
var inspected: bool = false
var destination: int = -1
var paid: bool = false
var selected_train: int = -1
var manifest: Array = []
var reports: Array = []
var upgrades: Array = []
var checkpoint: Dictionary = {}
var board: Puzzle = Puzzle.new()
var last_error: String = ""
var difficulty: String = "easy"
var run_seed: int = 770
var run_id: String = ""
var legacy_layout: bool = false
var prepared_day: Dictionary = {}
var operations: Operations = Operations.new()
var proposal: Proposal = Proposal.new()
var municipal_approved: bool = false


func begin(mode: String = "easy", seed_value: int = 770, legacy: bool = false) -> void:
	difficulty = mode if mode in Difficulty.MODES else "easy"
	run_seed = clampi(seed_value, 1, 999999)
	run_id = "%d-%d" % [Time.get_unix_time_from_system() * 1000, Time.get_ticks_usec()]
	legacy_layout = legacy
	municipal_approved = false
	proposal.begin()
	operations.begin(difficulty)
	day = 0
	cash = Rules.STARTING_CASH
	trust = Rules.STARTING_TRUST
	delivered = 0
	returned = 0
	total_errors = 0
	reports.clear()
	upgrades.clear()
	start_day()
	phase = "intro"


func data() -> Dictionary:
	if prepared_day.is_empty():
		prepared_day = Planner.build_day(day, difficulty, run_seed, legacy_layout)
	return prepared_day


func package() -> Dictionary:
	return data().packages[client_index] if client_index < data().packages.size() else {}


func start_day() -> void:
	prepared_day = Planner.build_day(day, difficulty, run_seed, legacy_layout)
	operations.start_day(day)
	client_index = 0
	manifest.clear()
	day_errors = 0
	day_income = 0
	phase = "briefing"
	board.setup(data(), run_seed + day * 101)
	reset_client()
	checkpoint = {
		"cash": cash,
		"trust": trust,
		"delivered": delivered,
		"returned": returned,
		"total_errors": total_errors,
		"operations": operations.snapshot()
	}


func reset_client() -> void:
	weighed = upgrades.has("scale") and not package().is_empty()
	address_known = upgrades.has("guide") and not package().is_empty()
	inspected = false
	destination = -1
	paid = false
	selected_train = -1


func begin_shift() -> void:
	if phase not in ["briefing", "proposal"]:
		return
	phase = "proposal" if day == 4 and not municipal_approved else "work"


func approve_proposal() -> bool:
	if phase != "proposal" or municipal_approved:
		return false
	var review = proposal.trace()
	if not review.connected:
		last_error = review.reason
		return false
	municipal_approved = true
	return true


func fail(message: String) -> bool:
	last_error = message
	day_errors += 1
	total_errors += 1
	trust = maxi(0, trust - Rules.ERROR_TRUST_COST)
	if trust == 0:
		phase = "defeat"
	return false


func weigh() -> bool:
	if phase != "work" or package().is_empty() or weighed:
		return false
	weighed = true
	return true


func ask_address() -> bool:
	if phase != "work" or package().is_empty() or address_known:
		return false
	address_known = true
	return true


func choose_destination(value: int) -> bool:
	if phase != "work" or not inspected or not address_known or paid or package().is_empty():
		return false
	if package().has("invalid"):
		return fail(package().invalid)
	if value != int(data().station):
		return fail("O endereço fica em %s. Confira a cidade na etiqueta." % data().place)
	destination = value
	return true


func accept_package() -> bool:
	if phase != "work" or package().is_empty() or not weighed or not address_known or inspected:
		return false
	if package().has("invalid"):
		return fail(package().invalid)
	inspected = true
	return true


func take_payment(value: int) -> bool:
	if phase != "work" or not weighed or destination < 0 or paid or package().is_empty():
		return false
	var expected = Content.fare(day, package())
	if value != expected:
		return fail(
			(
				"Frete correto: C$ %d. Some a tarifa da cidade + 2 por kg + 6 se refrigerado."
				% expected
			)
		)
	# O recebimento entra no caixa apenas depois que a entrega é concluída.
	paid = true
	return true


func load_for(train_index: int) -> int:
	var load_weight = 0
	for entry in manifest:
		if int(entry.train) == train_index:
			load_weight += int(entry.weight)
	return load_weight


func select_train(value: int) -> bool:
	if phase != "work" or not paid or value < 0 or value >= Content.TRAINS.size():
		return false
	var train: Dictionary = Content.TRAINS[value]
	if train.role != package().role:
		return fail(
			(
				"%s precisa do trem %s. Confira a especialidade da frota."
				% [package().item, train_for_role(package().role)]
			)
		)
	if load_for(value) + int(package().weight) > int(train.capacity):
		return fail("O peso total ultrapassa a capacidade de %s." % train.name)
	selected_train = value
	return true


func train_for_role(role: String) -> String:
	for train in Content.TRAINS:
		if train.role == role:
			return train.name
	return ""


func register() -> bool:
	if phase != "work" or package().is_empty():
		return false
	if (
		not weighed
		or not address_known
		or not inspected
		or destination < 0
		or not paid
		or selected_train < 0
	):
		last_error = "Complete a pesagem, o endereço, o frete e a escolha do trem."
		return false
	if package().has("invalid"):
		return fail(package().invalid)
	if not operations.cargo_ready(package()):
		last_error = "Faltam materiais. Abra o Quadro da estação e reponha embalagens ou gelo."
		return false
	operations.consume(package())
	manifest.append(
		{
			"item": package().item,
			"weight": package().weight,
			"train": selected_train,
			"fare": Content.fare(day, package())
		}
	)
	client_index += 1
	reset_client()
	return true


func return_package(reason: String = "") -> bool:
	if phase != "work" or package().is_empty() or not address_known:
		return false
	if not package().has("invalid"):
		return fail("Esta encomenda é válida. O cliente precisa da entrega; conclua o atendimento.")
	if reason != package().get("return_reason", "") or reason.is_empty():
		return fail(
			"Confira a justificativa da devolução: o problema está no endereço ou no conteúdo?"
		)
	returned += 1
	client_index += 1
	reset_client()
	return true


func can_dispatch() -> bool:
	return (
		phase == "work"
		and client_index == data().packages.size()
		and not manifest.is_empty()
		and board.trace().connected
		and (day < 4 or municipal_approved)
		and operations.blockers(required_trains(), int(data().priority_train)).is_empty()
	)


func required_trains() -> Array:
	var result: Array = []
	for i in range(Content.TRAINS.size()):
		if load_for(i) > 0:
			result.append(i)
	return result


func departure_order() -> Array:
	var result = required_trains()
	var first = int(data().priority_train)
	if first >= 0 and result.has(first):
		result.erase(first)
		result.push_front(first)
	return result


func free_hints() -> int:
	return (
		int(Difficulty.profile(difficulty).free_hints)
		+ (Rules.WORKSHOP_FREE_HINTS if upgrades.has("workshop") else 0)
	)


func manage(action: String, train: int = -1) -> bool:
	if phase != "work" or not operations.enabled():
		return false
	var price = 0
	match action:
		"packaging":
			if operations.packaging > Operations.PACK_LIMIT - Operations.PACK_BATCH:
				return false
			operations.packaging += Operations.PACK_BATCH
			price = Operations.PACK_PRICE
		"cold":
			if operations.cold_packs > Operations.COLD_LIMIT - Operations.COLD_BATCH:
				return false
			operations.cold_packs += Operations.COLD_BATCH
			price = Operations.COLD_PRICE
		"service":
			if train < 0 or train >= 3 or operations.wear[train] == 0:
				return false
			operations.wear[train] = 0
			price = Operations.SERVICE_PRICE
		"priority":
			if train < 0 or train >= 3 or int(data().priority_train) < 0:
				return false
			operations.priority_selected = train
		_:
			return false
	# Fornecedores permitem pagar na chegada. Caixa vazio não bloqueia uma entrega.
	var upfront = mini(cash, price)
	cash -= upfront
	operations.debt += price - upfront
	operations.spent += price
	operations.actions += 1
	return true


func complete_delivery() -> bool:
	if not can_dispatch():
		return false
	day_income = 0
	for entry in manifest:
		day_income += int(entry.fare)
	delivered += manifest.size()
	var charged_hints = maxi(0, board.hints - free_hints())
	var stars = (
		3
		if day_errors == 0 and charged_hints == 0
		else (2 if day_errors <= 2 and charged_hints <= 3 else 1)
	)
	var bonus = stars * Rules.BONUS_PER_STAR
	cash += day_income + bonus - Rules.OPERATION_COST
	var settlement = mini(cash, operations.debt)
	cash -= settlement
	operations.debt -= settlement
	operations.delivered(required_trains())
	trust = mini(100, trust + Rules.DELIVERY_TRUST_GAIN)
	reports.append(
		{
			"day": day,
			"income": day_income,
			"bonus": bonus,
			"cost": Rules.OPERATION_COST,
			"stars": stars,
			"delivered": manifest.size(),
			"errors": day_errors,
			"moves": board.moves,
			"hints": board.hints,
			"free_hints": free_hints(),
			"management_cost": operations.spent,
			"management_actions": operations.actions
		}
	)
	phase = "report"
	return true


func next_day() -> void:
	if phase != "report":
		return
	if day == Content.DAYS.size() - 1:
		phase = "ending"
	else:
		day += 1
		start_day()


func retry_day() -> void:
	if phase != "defeat":
		return
	cash = int(checkpoint.cash)
	trust = int(checkpoint.trust)
	delivered = int(checkpoint.delivered)
	returned = int(checkpoint.returned)
	total_errors = int(checkpoint.total_errors)
	operations.restore(checkpoint.operations)
	start_day()


func buy_upgrade(id: String) -> bool:
	if phase != "report" or day == Content.DAYS.size() - 1 or upgrades.has(id):
		return false
	var price = Rules.upgrade_price(id)
	if price < 0 or cash < price or operations.debt > 0:
		return false
	cash -= price
	upgrades.append(id)
	return true


func snapshot() -> Dictionary:
	return {
		"version": 3,
		"municipal_approved": municipal_approved,
		"proposal": proposal.snapshot(),
		"difficulty": difficulty,
		"run_seed": run_seed,
		"run_id": run_id,
		"legacy_layout": legacy_layout,
		"operations": operations.snapshot(),
		"day": day,
		"cash": cash,
		"trust": trust,
		"delivered": delivered,
		"returned": returned,
		"total_errors": total_errors,
		"day_errors": day_errors,
		"day_income": day_income,
		"phase": phase,
		"client_index": client_index,
		"weighed": weighed,
		"address_known": address_known,
		"inspected": inspected,
		"destination": destination,
		"paid": paid,
		"selected_train": selected_train,
		"manifest": manifest.duplicate(true),
		"reports": reports.duplicate(true),
		"upgrades": upgrades.duplicate(),
		"checkpoint": checkpoint.duplicate(true),
		"board": board.snapshot()
	}


func save_game(path: String = SAVE_PATH) -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		last_error = "Não foi possível salvar. Verifique a permissão da pasta de dados."
		return false
	file.store_string(JSON.stringify(snapshot()))
	file.close()
	# A gravação temporária evita truncar o progresso em uma interrupção.
	var error = DirAccess.rename_absolute(path + ".tmp", path)
	if error != OK:
		last_error = "Não foi possível concluir o salvamento."
	return error == OK


func load_game(path: String = SAVE_PATH) -> bool:
	return SaveCodec.load_into(self, path)
