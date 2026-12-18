@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value, true)
	var ops = campaign.operations
	_panel(self, Rect2(148, 60, 1144, 780), INK, 22)
	_label(self, "FISCAL GARÇA  /  PREPARAÇÃO DA VIAGEM", Rect2(194, 94, 866, 25), 13, GOLD)
	_label(self, "Quadro da estação", Rect2(192, 130, 870, 54), 36, CREAM, true)
	_portrait(self, "fiscal", Rect2(1164, 92, 94, 124), true)
	var objective = "Reponha materiais antes de registrar cargas. Revise os trens com manutenção pendente."
	if int(campaign.data().priority_train) >= 0:
		objective = (
			"PRIORIDADE: %s. Faça o trem %s sair primeiro."
			% [campaign.data().priority_item, Content.TRAINS[campaign.data().priority_train].name]
		)
	_label(self, objective, Rect2(194, 194, 923, 55), 18, TEAL)
	var remaining = ops.demands_for(campaign.data().packages, campaign.client_index)
	_stock_card(
		"Embalagens",
		"%d em estoque • fila restante: %d" % [ops.packaging, remaining.packaging],
		"Cartas usam 1; carga seca e refrigerada usam 2.",
		"Repor 6 • C$ 10",
		"packaging",
		278,
		ops.packaging > ops.PACK_LIMIT - ops.PACK_BATCH
	)
	_stock_card(
		"Gelo para transporte",
		"%d em estoque • fila restante: %d" % [ops.cold_packs, remaining.cold],
		"Cada encomenda refrigerada precisa de 1 unidade.",
		"Repor 3 • C$ 10",
		"cold",
		475,
		ops.cold_packs > ops.COLD_LIMIT - ops.COLD_BATCH
	)
	for i in range(Content.TRAINS.size()):
		var train: Dictionary = Content.TRAINS[i]
		var y = 278 + i * 122
		_panel(self, Rect2(736, y, 508, 108), PANEL, 12)
		_label(self, train.name, Rect2(753, y + 11, 263, 28), 21, CREAM, true)
		var status = (
			"REVISÃO PENDENTE" if ops.needs_service(i) else "Pronto • %d viagem(ns)" % ops.wear[i]
		)
		_label(
			self, status, Rect2(753, y + 46, 267, 24), 13, GOLD if ops.needs_service(i) else MUTED
		)
		_button(self, "Revisar • C$ 4", Rect2(1043, y + 9, 181, 38), context.callback("manage", ["service", i]), false, ops.wear[i] == 0).name = (
			"Service_%d" % i
		)
		if int(campaign.data().priority_train) >= 0:
			_button(self, "✓ Sai primeiro" if ops.priority_selected == i else "Sair primeiro", Rect2(1043, y + 58, 181, 38), context.callback("manage", ["priority", i]), ops.priority_selected == i).name = (
				"Priority_%d" % i
			)
	var balance = "Caixa: C$ %d • gastos do turno: C$ %d" % [campaign.cash, ops.spent]
	if ops.debt > 0:
		balance += " • a pagar na chegada: C$ %d" % ops.debt
	_label(self, balance, Rect2(194, 670, 1050, 29), 17, GOLD)
	_label(
		self,
		"Se o caixa não cobrir uma reposição ou revisão, o fornecedor recebe na chegada. Nada tem prazo correndo.",
		Rect2(194, 713, 1050, 43),
		16,
		MUTED
	)
	_button(self, "Voltar à estação", Rect2(1025, 775, 220, 44), context.callback("close"), true)


func _stock_card(
	title: String,
	stock: String,
	detail: String,
	caption: String,
	action: String,
	y: float,
	disabled: bool
) -> void:
	_panel(self, Rect2(194, y, 484, 174), PANEL, 12)
	_label(self, title, Rect2(213, y + 12, 443, 32), 24, CREAM, true)
	_label(self, stock, Rect2(213, y + 53, 443, 24), 17, GOLD)
	_label(self, detail, Rect2(213, y + 87, 443, 32), 14, MUTED)
	_button(self, caption, Rect2(213, y + 125, 443, 36), context.callback("manage", [action]), false, disabled).name = (
		"Restock_" + action
	)
