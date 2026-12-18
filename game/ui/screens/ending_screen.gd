@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value)
	_art(self, Rect2(790, 0, 650, 900), Color(0.7, 0.76, 0.63))
	for i in range(3):
		_portrait(self, ["bear", "badger", "fiscal"][i], Rect2(866 + i * 181, 266, 156, 225))
	_label(self, "A equipe do vale segue com você.", Rect2(868, 516, 510, 34), 21, CREAM, true)
	_panel(self, Rect2(52, 52, 772, 796), Color(0.08, 0.17, 0.16, 0.97), 22)
	_label(self, "EPÍLOGO  /  O VALE VOLTOU A SE ENCONTRAR", Rect2(92, 87, 684, 26), 13, GOLD)
	_label(self, "O próximo apito\né um começo.", Rect2(90, 143, 682, 135), 49, CREAM, true)
	var ending = "Seu avô chega à plataforma. Bear pendura a placa do novo contrato: as comunidades escolheram vocês. A Atlas perdeu a exclusividade do vale.\n\nVocê veio reorganizar uma companhia. Encontrou pessoas esperando remédios, cartas e notícias de casa.\n\nA chave da estação agora é sua. E os trilhos voltam a levar ao amanhã."
	_label(self, ending, Rect2(94, 316, 657, 283), 21, CREAM)
	var stars = 0
	for report in campaign.reports:
		stars += int(report.stars)
	_label(
		self,
		(
			"%d entregas  •  %d devoluções corretas  •  %d/%d estrelas"
			% [campaign.delivered, campaign.returned, stars, Content.DAYS.size() * 3]
		),
		Rect2(94, 654, 651, 36),
		19,
		GOLD
	)
	_label(
		self,
		(
			"Estação referência: a comunidade confia em você."
			if campaign.trust >= 80
			else "Ferrovia reaberta: cada jornada deixou uma lição."
		),
		Rect2(94, 686, 651, 53),
		18,
		MUTED
	)
	_label(
		self,
		(
			"%s • código %06d • recorde %d/15"
			% [
				Difficulty.profile(campaign.difficulty).name,
				campaign.run_seed,
				context.records.best(campaign.difficulty).stars
			]
		),
		Rect2(94, 732, 650, 24),
		15,
		GOLD
	)
	_button(self, "Jogar novamente", Rect2(94, 778, 304, 50), context.callback("new_game"), true)
	_button(self, "Voltar ao início", Rect2(418, 778, 306, 50), context.callback("menu"))
	_button(self, "Repetir código e modo", Rect2(911, 591, 421, 50), context.callback("replay"))
	_label(self, "FIM", Rect2(1070, 770, 270, 64), 44, CREAM, true)
