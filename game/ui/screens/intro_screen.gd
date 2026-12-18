@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value)
	_art(self, Rect2(836, 0, 604, 900), Color(0.56, 0.62, 0.53))
	_portrait(self, "bear", Rect2(963, 198, 378, 445))
	_label(self, "Bear está esperando você na estação.", Rect2(952, 660, 408, 32), 16, CREAM)
	_label(self, "TRILHOS DO AMANHÃ  /  PRÓLOGO", Rect2(70, 54, 750, 28), 13, GOLD)
	_panel(self, Rect2(70, 120, 766, 698), CREAM, 16)
	_label(self, "UMA CARTA DO SEU AVÔ", Rect2(110, 157, 650, 24), 13, Color("86724e"))
	_label(self, "O vale ainda\nprecisa de nós.", Rect2(108, 208, 658, 139), 48, PAPER_INK, true)
	_label(
		self,
		"Meu neto,\n\nConsegui uma vaga para você na Companhia do Vale. Não é uma companhia grande, mas já levou cartas, remédios e esperança a cada canto desta região.\n\nA Atlas ficou com as linhas mais lucrativas e deixou o resto desordenado. Bear vai lhe mostrar a estação. Ouça os clientes, cuide dos trilhos e comece pelo que está ao seu alcance.\n\nUma ferrovia só faz sentido quando aproxima as pessoas.",
		Rect2(110, 370, 652, 316),
		21,
		PAPER_INK
	)
	_label(self, "Com carinho, seu avô.", Rect2(110, 766, 580, 34), 24, Color("86724e"), true)
	_button(
		self,
		"Assumir a estação  →",
		Rect2(960, 712, 382, 62),
		context.callback("finish_intro"),
		true
	)
