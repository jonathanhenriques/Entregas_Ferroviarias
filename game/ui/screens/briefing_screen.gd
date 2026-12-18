@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value)
	_header()
	_campaign_strip(126)
	_panel(self, Rect2(56, 219, 792, 570), PANEL)
	_portrait(self, "bear", Rect2(88, 251, 130, 154), true)
	_label(self, "BEAR  /  DONO DA COMPANHIA", Rect2(241, 252, 556, 24), 13, GOLD)
	_label(self, campaign.data().subtitle, Rect2(239, 298, 560, 112), 35, CREAM, true)
	_label(self, campaign.data().story, Rect2(88, 437, 705, 172), 21, CREAM)
	_panel(self, Rect2(88, 635, 704, 116), Color("29453f"), 12)
	_label(self, campaign.data().environment.name.to_upper(), Rect2(107, 650, 650, 22), 12, TEAL)
	_label(self, campaign.data().lesson, Rect2(107, 679, 650, 59), 17, CREAM)
	_panel(self, Rect2(876, 219, 508, 570), CREAM)
	_label(self, "Seu turno, em três passos", Rect2(910, 255, 440, 73), 31, PAPER_INK, true)
	var steps = [
		[
			"01",
			"Recuperar a linha",
			(
				"%d × %d peças. Limpe troncos e pedras; ligue saída e chegada%s."
				% [
					campaign.data().width,
					campaign.data().height,
					" e passe pelos postos" if not campaign.data().checks.is_empty() else ""
				]
			)
		],
		[
			"02",
			"Receber as encomendas",
			(
				"%d clientes. Pese, confira o endereço, calcule o frete e escolha a composição."
				% campaign.data().packages.size()
			)
		],
		[
			"03",
			"Fazer a entrega",
			"Atendimentos concluídos + rota segura: libere a viagem e acompanhe os trens."
		]
	]
	if campaign.operations.enabled():
		steps[2][1] = "Preparar a estação e entregar"
		steps[2][2] = "Abra o Quadro da estação para repor embalagens, gelo e revisar a frota. Depois libere a viagem."
	if campaign.day == 4 and not campaign.municipal_approved:
		steps[0][1] = "Conquistar o alvará"
		steps[0][2] = "Monte a proposta à prefeitura na mesa de mapas. Depois recupere a última linha."
	for i in range(steps.size()):
		var yy = 355 + i * 122
		_label(self, steps[i][0], Rect2(912, yy, 47, 35), 23, Color("927448"))
		_label(self, steps[i][1], Rect2(970, yy - 2, 361, 35), 21, PAPER_INK)
		_label(self, steps[i][2], Rect2(970, yy + 35, 364, 70), 17, Color("637065"))
	_button(
		self, "Abrir a estação  →", Rect2(1050, 813, 334, 56), context.callback("begin_shift"), true
	)
	_label(self, campaign.data().environment.forecast, Rect2(56, 829, 935, 30), 15, MUTED)
