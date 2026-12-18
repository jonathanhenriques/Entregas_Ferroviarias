@tool
extends "res://game/ui/base_view.gd"

const BoardScene = preload("res://game/railway/board_view.tscn")
const DeskScene = preload("res://game/ui/components/dispatch_desk.tscn")
const Checklist = preload("res://game/campaign/shift_checklist.gd")
var board_view: Control
var status_label: Label
var moves_label: Label
var dispatch_button: Button
var operations_button: Button
var toast_label: Label


func build(value: ViewContext) -> void:
	configure(value)
	_header()
	_panel(self, Rect2(32, 116, 854, 706), PANEL)
	_label(self, "01  /  OFICINA DE TRILHOS", Rect2(58, 139, 530, 24), 13, GOLD)
	_label(self, "Reconecte o vale", Rect2(56, 169, 510, 43), 29, CREAM, true)
	moves_label = _label(
		self,
		"%d ações  •  %d dicas" % [campaign.board.moves, campaign.board.hints],
		Rect2(638, 153, 220, 28),
		14,
		MUTED
	)
	if campaign.operations.enabled():
		operations_button = _button(
			self,
			"Quadro da estação",
			Rect2(614, 184, 244, 31),
			context.callback("operations"),
			false,
			context.travelling
		)
		operations_button.add_theme_font_size_override("font_size", 14)
	board_view = BoardScene.instantiate()
	board_view.position = Vector2(56, 222)
	board_view.size = Vector2(806, 444)
	add_child(board_view)
	board_view.set_puzzle(campaign.board)
	board_view.selected = context.selection
	board_view.interactive = not context.travelling
	board_view.reduced_motion = settings.reduced_motion
	board_view.changed.connect(context.actions.board_changed)
	board_view.clicked.connect(context.callback("rotate_sound"))
	status_label = _label(self, "", Rect2(58, 679, 786, 52), 16, MUTED)
	_button(self, "Desfazer", Rect2(58, 750, 139, 46), context.callback("undo_board"), false, context.travelling).tooltip_text = "Desfazer o último giro (Ctrl+Z)"
	_button(self, "Recomeçar", Rect2(209, 750, 154, 46), context.callback("reset_board"), false, context.travelling).tooltip_text = "Restaura apenas os trilhos; as encomendas continuam registradas (R)"
	_button(self, "Uma dica", Rect2(375, 750, 146, 46), context.callback("hint_board"), false, context.travelling).tooltip_text = (
		"%d dicas gratuitas por jornada. Dicas extras afetam as estrelas, nunca impedem concluir. (H)"
		% campaign.free_hints()
	)
	dispatch_button = _button(
		self,
		"Liberar os trens  →",
		Rect2(543, 750, 317, 46),
		context.callback("depart"),
		true,
		not campaign.can_dispatch() or context.travelling
	)
	var desk = DeskScene.instantiate()
	add_child(desk)
	desk.build(context)
	_panel(self, Rect2(32, 838, 1376, 42), Color("283f37"), 10)
	toast_label = _label(
		self,
		(
			context.toast_text
			if not context.toast_text.is_empty()
			else "Clique: limpar troncos/pedras ou girar • Direito: giro inverso • Espaço: limpar • H: dica • Ctrl+Z: desfazer • Esc: pausa"
		),
		Rect2(49, 847, 1337, 26),
		14,
		Color("edaa92") if context.toast_bad else MUTED
	)
	update_route(context.travelling)


func update_route(travelling: bool, train_name: String = "") -> void:
	if not is_instance_valid(status_label):
		return
	var result = campaign.board.trace()
	status_label.text = ("✓  " if result.connected else "○  ") + result.reason
	status_label.add_theme_color_override("font_color", TEAL if result.connected else MUTED)
	moves_label.text = "%d ações  •  %d dicas" % [campaign.board.moves, campaign.board.hints]
	dispatch_button.disabled = not campaign.can_dispatch() or travelling
	dispatch_button.tooltip_text = "Conclua os atendimentos e conecte a rota para autorizar a partida."
	var pending = Checklist.pending(campaign)
	status_label.text += "\n" + Checklist.description(pending, result.connected)
	if is_instance_valid(operations_button):
		operations_button.text = (
			"Quadro da estação (%d)" % pending.station_tasks
			if pending.station_tasks > 0
			else "Quadro da estação ✓"
		)
	if travelling:
		dispatch_button.text = "Entrega em andamento…"
		status_label.text = (
			"%s a caminho de %s. Aguarde a chegada." % [train_name, campaign.data().place]
		)
