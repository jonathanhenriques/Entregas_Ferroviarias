@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value)
	_header()
	var report: Dictionary = campaign.reports.back()
	_panel(self, Rect2(56, 127, 795, 670), PANEL)
	_portrait(self, "badger", Rect2(698, 150, 116, 127), true)
	_label(self, "03  /  ENTREGAS CONCLUÍDAS", Rect2(90, 158, 588, 24), 13, TEAL)
	_label(self, "O trem chegou.", Rect2(88, 211, 588, 59), 43, CREAM, true)
	_label(self, campaign.data().result, Rect2(90, 299, 707, 172), 23, CREAM)
	_label(self, "AVALIAÇÃO DA JORNADA", Rect2(90, 485, 705, 23), 12, MUTED)
	_label(
		self,
		"★".repeat(int(report.stars)) + "☆".repeat(3 - int(report.stars)),
		Rect2(90, 522, 707, 57),
		39,
		GOLD
	)
	_label(
		self,
		(
			"%d entregas  •  %d ações na via  •  %d dicas  •  %d correções"
			% [report.delivered, report.moves, report.hints, report.errors]
		),
		Rect2(90, 593, 707, 42),
		17,
		MUTED
	)
	_label(
		self,
		(
			"3 estrelas: sem erros e sem dicas extras.\n2 estrelas: até 2 erros e até 3 dicas extras.\nVocê tem %d dicas gratuitas nesta jornada."
			% campaign.free_hints()
		),
		Rect2(90, 657, 707, 99),
		17,
		MUTED
	)
	_panel(self, Rect2(879, 127, 505, 670), CREAM)
	_label(self, "Balanço da estação", Rect2(909, 159, 445, 47), 29, PAPER_INK, true)
	var ledger = [
		["Fretes entregues", "+ C$ %d" % report.income],
		["Bônus de serviço", "+ C$ %d" % report.bonus],
		["Operação dos trens", "− C$ %d" % report.cost],
		["Materiais e revisões", "− C$ %d" % report.get("management_cost", 0)],
		["Saldo disponível", "C$ %d" % campaign.cash]
	]
	for i in range(ledger.size()):
		_label(self, ledger[i][0], Rect2(910, 222 + i * 35, 273, 30), 18, PAPER_INK)
		_label(self, ledger[i][1], Rect2(1190, 222 + i * 35, 166, 30), 18, Color("8e734b"))
	if campaign.day < Content.DAYS.size() - 1:
		_label(self, "Invista na próxima jornada", Rect2(909, 424, 445, 32), 23, PAPER_INK, true)
		var options = Rules.UPGRADES
		for i in range(options.size()):
			var option: Dictionary = options[i]
			var owned = campaign.upgrades.has(option.id)
			var button = _button(
				self,
				(
					("✓ " if owned else "")
					+ option.title
					+ ("" if owned else "  ·  C$ %d" % option.price)
				),
				Rect2(908, 479 + i * 90, 446, 49),
				context.callback("buy", [option.id]),
				false,
				owned or campaign.cash < int(option.price)
			)
			button.add_theme_font_size_override("font_size", 16)
			_label(self, option.description, Rect2(912, 536 + i * 90, 434, 24), 14, Color("637065"))
	else:
		_label(self, "A região está reconectada.", Rect2(909, 446, 440, 44), 27, PAPER_INK, true)
		_label(
			self,
			"Vila do Cedro  ✓\nSanta Aurora  ✓\nPorto das Pedras  ✓",
			Rect2(912, 520, 425, 161),
			25,
			Color("4b7563")
		)
	_button(
		self,
		"Ler o desfecho  →" if campaign.day == Content.DAYS.size() - 1 else "Próxima jornada  →",
		Rect2(1013, 820, 371, 55),
		context.callback("next_day"),
		true
	)
	_label(self, "Progresso salvo automaticamente.", Rect2(56, 839, 800, 28), 15, MUTED)
