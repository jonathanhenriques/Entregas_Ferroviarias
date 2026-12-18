@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value, true)
	_panel(self, Rect2(452, 118, 536, 666), PANEL, 20)
	_label(self, "A ESTAÇÃO PODE ESPERAR", Rect2(493, 154, 454, 25), 13, GOLD)
	_label(self, "Uma pausa no caminho", Rect2(491, 204, 456, 63), 31, CREAM, true)
	_button(self, "Retomar a jornada", Rect2(493, 303, 454, 55), context.callback("close"), true)
	_button(self, "Como jogar", Rect2(493, 375, 454, 48), context.callback("help"))
	_button(self, "Configurações", Rect2(493, 438, 454, 48), context.callback("settings"))
	_button(
		self, "Salvar e voltar ao início", Rect2(493, 591, 454, 48), context.callback("save_menu")
	)
	_button(self, "Salvar e sair", Rect2(493, 654, 454, 48), context.callback("save_quit"))
	_label(self, "Esc: retomar  •  F11: tela cheia", Rect2(493, 733, 454, 26), 14, MUTED)
