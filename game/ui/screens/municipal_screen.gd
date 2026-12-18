@tool
extends "res://game/ui/base_view.gd"

const BoardScene = preload("res://game/railway/board_view.tscn")
var board_view: Control
var status_label: Label
var budget_label: Label
var toast_label: Label
var rotation_button: Button
var tool_buttons: Dictionary = {}


func build(value: ViewContext) -> void:
	configure(value)
	_header()
	tool_buttons.clear()
	_panel(self, Rect2(32, 116, 854, 706), Color("74593e"))
	_label(self, "AUDIÊNCIA PÚBLICA  /  MESA DE PROJETOS", Rect2(58, 139, 790, 24), 13, GOLD)
	_label(self, "Uma proposta para o vale", Rect2(56, 169, 800, 43), 29, CREAM, true)
	_label(
		self,
		"Bandeiras: feira e escola • Área verde: parque protegido",
		Rect2(58, 214, 790, 23),
		14,
		CREAM
	)
	board_view = BoardScene.instantiate()
	board_view.position = Vector2(56, 246)
	board_view.size = Vector2(806, 418)
	board_view.planning_mode = true
	board_view.reduced_motion = settings.reduced_motion
	add_child(board_view)
	board_view.set_puzzle(campaign.proposal)
	board_view.interactive = not campaign.municipal_approved
	board_view.changed.connect(context.callback("proposal_changed"))
	board_view.clicked.connect(context.callback("rotate_sound"))
	status_label = _label(self, "", Rect2(58, 682, 786, 54), 16, CREAM)
	var captions = {"straight": "Reta", "curve": "Curva", "erase": "Borracha"}
	for i in range(captions.size()):
		var tool: String = captions.keys()[i]
		tool_buttons[tool] = _button(
			self,
			captions[tool],
			Rect2(58 + i * 151, 752, 139, 44),
			_choose_tool.bind(tool),
			false,
			campaign.municipal_approved
		)
	rotation_button = _button(
		self, "", Rect2(511, 752, 162, 44), _rotate_tool, false, campaign.municipal_approved
	)
	_button(
		self,
		"Desfazer",
		Rect2(685, 752, 175, 44),
		context.callback("proposal_action", ["undo"]),
		false,
		campaign.municipal_approved
	)
	_choose_tool("straight")
	_panel(self, Rect2(912, 116, 496, 706), CREAM)
	_portrait(self, "fiscal", Rect2(1261, 137, 111, 128), true)
	_label(self, "PREFEITURA DO VALE", Rect2(938, 139, 300, 23), 13, Color("8e734b"))
	_label(self, "Uma alternativa\nà Atlas", Rect2(938, 177, 307, 83), 29, PAPER_INK, true)
	if campaign.municipal_approved:
		_label(self, "ALVARÁ APROVADO", Rect2(938, 300, 440, 47), 28, Color("4b7563"), true)
		_label(
			self,
			"A prefeitura aprovou sua ligação pública. A Atlas perdeu a exclusividade desta expansão.\n\nBear: “Cabe no orçamento.”\nBadger: “E não deixa a escola de fora.”\n\nAgora vamos transformar o projeto em serviço: recupere a última linha e entregue as encomendas.",
			Rect2(940, 378, 428, 258),
			20,
			PAPER_INK
		)
		_button(
			self,
			"Voltar à estação  →",
			Rect2(938, 752, 444, 49),
			context.callback("begin_shift"),
			true
		)
	else:
		_label(
			self,
			"Monte uma ligação útil para as comunidades. O conselho analisa critérios claros:",
			Rect2(940, 288, 428, 64),
			18,
			PAPER_INK
		)
		var rules = [
			"01  Conecte feira, escola e hospital",
			"02  Preserve as três áreas do parque",
			"03  Até C$ 48, sem peças soltas"
		]
		for i in range(rules.size()):
			_label(self, rules[i], Rect2(940, 375 + i * 51, 428, 40), 17, Color("637065"))
		budget_label = _label(self, "", Rect2(940, 549, 428, 44), 27, PAPER_INK, true)
		_label(
			self,
			"Cada peça custa C$ 4 no projeto. É uma estimativa de obra pública; seu caixa não é cobrado.",
			Rect2(940, 609, 428, 68),
			17,
			Color("637065")
		)
		_button(
			self,
			"Uma sugestão",
			Rect2(938, 701, 216, 43),
			context.callback("proposal_action", ["hint"])
		)
		_button(
			self,
			"Limpar mesa",
			Rect2(1166, 701, 216, 43),
			context.callback("proposal_action", ["reset"])
		)
		_button(
			self,
			"Apresentar proposta  →",
			Rect2(938, 757, 444, 45),
			context.callback("approve_proposal"),
			true
		)
	_panel(self, Rect2(32, 838, 1376, 42), Color("283f37"), 10)
	toast_label = _label(
		self,
		(
			"Alvará salvo. Volte à estação para concluir as entregas."
			if campaign.municipal_approved
			else "Escolha a peça e o giro; clique no mapa para colocar • Direito: girar peça colocada • Esc: pausa"
		),
		Rect2(49, 847, 1337, 26),
		14,
		MUTED
	)
	update_route(false)


func _choose_tool(kind: String) -> void:
	board_view.planning_tool = kind
	for key in tool_buttons:
		tool_buttons[key].text = (
			("✓ " if key == kind else "")
			+ {"straight": "Reta", "curve": "Curva", "erase": "Borracha"}[key]
		)
	_update_rotation()


func _rotate_tool() -> void:
	board_view.planning_rotation = (board_view.planning_rotation + 1) % 4
	_update_rotation()


func _update_rotation() -> void:
	if is_instance_valid(rotation_button):
		rotation_button.text = "Giro: %d° ↻" % (board_view.planning_rotation * 90)
	board_view.queue_redraw()


func update_route(_travelling: bool, _train_name: String = "") -> void:
	var review = campaign.proposal.trace()
	status_label.text = review.reason
	if is_instance_valid(budget_label):
		budget_label.text = "Obra: C$ %d / %d" % [review.cost, review.budget]
		budget_label.add_theme_color_override(
			"font_color", Color("a4533b") if review.cost > review.budget else PAPER_INK
		)
