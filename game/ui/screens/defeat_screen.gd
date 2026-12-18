@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value)
	_panel(self, Rect2(262, 140, 916, 623), PANEL, 20)
	_label(self, "BEAR  /  UMA PAUSA PARA REORGANIZAR", Rect2(310, 188, 820, 26), 13, GOLD)
	_label(self, "Vamos tentar de novo.", Rect2(308, 252, 820, 80), 45, CREAM, true)
	_label(
		self,
		"As correções se acumularam e a confiança dos clientes chegou a zero. A estação vai suspender este turno para revisar o serviço.\n\nVocê pode repetir a jornada com o caixa, a confiança e as melhorias que tinha ao começar o dia. As jornadas anteriores continuam concluídas.",
		Rect2(312, 365, 810, 198),
		23,
		CREAM
	)
	_button(
		self,
		"Repetir esta jornada  →",
		Rect2(312, 635, 486, 59),
		context.callback("retry_day"),
		true
	)
	_button(self, "Voltar ao início", Rect2(824, 635, 300, 59), context.callback("menu"))
