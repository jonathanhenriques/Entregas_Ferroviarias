@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value)
	_art(self, Rect2(410, 0, 1030, 900), Color(0.8, 0.84, 0.75))
	_panel(self, Rect2(32, 32, 560, 836), Color(0.07, 0.15, 0.15, 0.97), 24)
	_label(self, "UM PUZZLE SOBRE RECOMEÇOS", Rect2(70, 87, 450, 25), 13, GOLD)
	_label(self, "Trilhos do\nAmanhã", Rect2(68, 142, 480, 171), 64, CREAM, true)
	_label(
		self, "Pequenas entregas.\nUma grande mudança no vale.", Rect2(72, 341, 446, 81), 25, MUTED
	)
	_label(
		self,
		"Repare os trilhos, cuide das encomendas e devolva à ferrovia do seu avô o lugar que ela merece.",
		Rect2(72, 439, 431, 100),
		19,
		CREAM
	)
	_button(
		self,
		"Começar uma nova história  →",
		Rect2(72, 566, 440, 56),
		context.callback("new_game"),
		true
	)
	_button(
		self,
		"Continuar viagem",
		Rect2(72, 636, 440, 52),
		context.callback("continue_game"),
		false,
		not context.can_continue
	)
	_button(self, "Como jogar", Rect2(72, 702, 213, 48), context.callback("help"))
	_button(self, "Configurações", Rect2(299, 702, 213, 48), context.callback("settings"))
	_button(self, "Sair", Rect2(72, 764, 440, 38), context.callback("quit"))
	_label(
		self,
		"5 jornadas  •  no seu ritmo  •  progresso automático",
		Rect2(72, 827, 455, 24),
		13,
		MUTED
	)
	_panel(self, Rect2(1000, 760, 374, 90), Color(0.08, 0.15, 0.13, 0.86), 12)
	_label(self, "A NOSSA LINHA É A NOSSA HISTÓRIA.", Rect2(1020, 781, 334, 25), 13, GOLD)
	_label(self, "Companhia do Vale • Serviço regional", Rect2(1020, 814, 334, 24), 14, CREAM)
