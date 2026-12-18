@tool
extends "res://game/ui/base_view.gd"


func build(value: ViewContext) -> void:
	configure(value, true)
	_panel(self, Rect2(190, 76, 1060, 746), PANEL, 20)
	_label(self, "MANUAL DA COMPANHIA DO VALE", Rect2(232, 112, 976, 24), 13, GOLD)
	_label(self, "Cada entrega começa com cuidado.", Rect2(230, 158, 978, 61), 35, CREAM, true)
	_label(self, "A OFICINA", Rect2(234, 259, 440, 26), 15, TEAL)
	_label(
		self,
		"Primeiro clique nos troncos e pedras para limpar a via. Depois clique para girar o trilho; direito gira ao contrário. Ligue saída e chegada.\n\nCadeados são peças fixas. Bandeiras são postos obrigatórios. A ponte é a única travessia do rio.\n\nSetas selecionam; Espaço limpa; Q/E giram. H: dica; R: recomeçar trilhos; Ctrl+Z: desfazer. A limpeza permanece ao recomeçar. Não há custo nem prazo para limpar.",
		Rect2(234, 306, 440, 303),
		18,
		CREAM
	)
	_label(self, "O BALCÃO", Rect2(738, 259, 454, 26), 15, TEAL)
	_label(
		self,
		"Pese e peça o endereço. Autorize cargas válidas; justifique a devolução se faltar número ou houver combustível. Use o peso real para calcular o frete: tarifa + C$ 2 por kg + C$ 6 se refrigerado.\n\nAndorinha: correspondência, 12 kg.\nAurora: refrigerados, 18 kg.\nValente: carga seca, 40 kg.\nO limite é a soma das cargas no trem.\n\nErros custam 5 de confiança e permitem correção. Ao zerar a confiança, repita a jornada.",
		Rect2(738, 306, 454, 332),
		18,
		CREAM
	)
	_label(
		self,
		(
			context.extra
			if not context.extra.is_empty()
			else "Na última jornada, monte a proposta à prefeitura: feira e escola conectadas, parque preservado e obra até C$ 48. Na estação, o Quadro cuida de materiais, revisões e prioridade. A receita entra após a entrega."
		),
		Rect2(234, 674, 958, 61),
		16,
		GOLD
	)
	_button(self, "Entendido  →", Rect2(932, 751, 260, 48), context.callback("close"), true)
