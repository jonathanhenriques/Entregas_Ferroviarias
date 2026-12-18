extends Control

## Composição do jogo: injeta dados/ações, coordena telas e executa as viagens.
const Campaign = preload("res://game/campaign/campaign_state.gd")
const Content = preload("res://game/campaign/campaign_data.gd")
const Sound = preload("res://game/audio/audio_manager.gd")
const Settings = preload("res://game/settings/settings_store.gd")
const UiFactory = preload("res://game/ui/ui_factory.gd")
const ViewContext = preload("res://game/ui/view_context.gd")
const RecordBook = preload("res://game/campaign/record_book.gd")
const MUTED = UiFactory.MUTED
const TEAL = UiFactory.TEAL
const SCREENS = {
	"setup": preload("res://game/ui/screens/journey_setup.tscn"),
	"menu": preload("res://game/ui/screens/menu_screen.tscn"),
	"intro": preload("res://game/ui/screens/intro_screen.tscn"),
	"briefing": preload("res://game/ui/screens/briefing_screen.tscn"),
	"work": preload("res://game/ui/screens/workshop_screen.tscn"),
	"proposal": preload("res://game/ui/screens/municipal_screen.tscn"),
	"report": preload("res://game/ui/screens/report_screen.tscn"),
	"ending": preload("res://game/ui/screens/ending_screen.tscn"),
	"defeat": preload("res://game/ui/screens/defeat_screen.tscn")
}
const OVERLAYS = {
	"operations": preload("res://game/ui/overlays/station_operations.tscn"),
	"pause": preload("res://game/ui/overlays/pause_menu.tscn"),
	"help": preload("res://game/ui/overlays/help_panel.tscn"),
	"settings": preload("res://game/ui/overlays/settings_menu.tscn")
}
var campaign: Campaign = Campaign.new()
var screen: Control
var overlay: Control
var board_view: Control
var sound: Sound
var toast_label: Label
var toast_text: String = ""
var toast_bad: bool = false
var route_was_connected: bool = false
var in_menu: bool = true
var paused: bool = false
var travelling: bool = false
var travel_clock: float = 0.0
var departure_trains: Array = []
var departure_index: int = 0
var speed: float = 1.0
var settings_path: String = "user://trilhos_settings.cfg"
var save_path: String = Campaign.SAVE_PATH
var settings: Settings = Settings.new()
var overlay_kind: String = ""
var return_choice: bool = false
var art_views: Array = []
var previous_focus: Control
var settings_save_delay: float = 0.0
var quitting: bool = false
var records: RecordBook = RecordBook.new()
var records_path: String = "user://trilhos_records_v1.json"
var setup_mode: String = "easy"
var setup_seed: int = 770

var ui: UiFactory


func _ready() -> void:
	get_tree().auto_accept_quit = false
	sound = Sound.new()
	add_child(sound)
	ui = UiFactory.new(sound.play)
	settings.load_settings(settings_path)
	records.load_records(records_path)
	_apply_settings(true)
	show_menu()


func _view_context() -> ViewContext:
	var context = ViewContext.new()
	context.campaign = campaign
	context.settings = settings
	context.ui = ui
	context.travelling = travelling
	context.selection = (
		board_view.selected if is_instance_valid(board_view) else campaign.board.start
	)
	context.return_choice = return_choice
	context.toast_text = toast_text
	context.toast_bad = toast_bad
	context.can_continue = FileAccess.file_exists(save_path)
	context.records = records
	context.setup_mode = setup_mode
	context.setup_seed = setup_seed
	context.actions = {
		"new_game": new_game,
		"start_campaign": start_campaign,
		"replay": replay,
		"operations": show_operations,
		"manage": manage,
		"proposal_action": proposal_action,
		"proposal_changed": _on_proposal_changed,
		"approve_proposal": approve_proposal,
		"continue_game": continue_game,
		"menu": show_menu,
		"quit": _quit_game,
		"pause": show_pause,
		"help": show_help,
		"settings": show_settings,
		"close": _close_overlay,
		"leave_settings": _leave_settings,
		"finish_intro": _finish_intro,
		"begin_shift": _begin_shift,
		"next_day": _next_day,
		"retry_day": _retry_day,
		"buy": buy,
		"save_menu": _save_menu,
		"save_quit": _save_quit,
		"undo_board": undo_board,
		"reset_board": reset_board,
		"hint_board": hint_board,
		"depart": depart,
		"board_changed": _on_board_changed,
		"rotate_sound": sound.play.bind("rotate"),
		"sound": sound.play,
		"return_choice": _choose_return,
		"desk_action": act,
		"apply_settings": _apply_settings,
		"save_settings": _save_settings,
		"defer_settings_save": func(): settings_save_delay = 0.25
	}
	return context


func _show_screen(id: String) -> void:
	var context = _view_context()
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
	board_view = null
	toast_label = null
	screen = SCREENS[id].instantiate()
	add_child(screen)
	screen.build(context)
	art_views = screen.art_views
	sound.set_context(id)
	if id != "work" and not settings.reduced_motion:
		screen.modulate.a = 0.0
		create_tween().tween_property(screen, "modulate:a", 1.0, 0.18)


func show_menu() -> void:
	in_menu = true
	travelling = false
	sound.train(false)
	_close_overlay()
	_show_screen("menu")


func show_intro() -> void:
	_show_screen("intro")


func show_briefing() -> void:
	_show_screen("briefing")


func show_work() -> void:
	_show_screen("work")
	board_view = screen.board_view
	toast_label = screen.toast_label
	route_was_connected = campaign.board.trace().connected
	_update_route_status()


func show_proposal() -> void:
	_show_screen("proposal")
	board_view = screen.board_view
	toast_label = screen.toast_label


func _on_proposal_changed() -> void:
	if campaign.phase != "proposal" or paused:
		return
	screen.update_route(false)
	_toast(
		(
			"Proposta pronta para análise. Clique em Apresentar proposta."
			if campaign.proposal.trace().connected
			else "Projeto atualizado. Confira os serviços, o parque e o orçamento antes de apresentar."
		)
	)
	_save()


func proposal_action(action: String) -> void:
	if paused or campaign.phase != "proposal" or campaign.municipal_approved:
		return
	match action:
		"undo":
			campaign.proposal.undo()
		"reset":
			campaign.proposal.reset()
		"hint":
			board_view.show_hint(campaign.proposal.hint())
		_:
			return
	board_view.refresh()
	sound.play("paper")
	_on_proposal_changed()


func approve_proposal() -> void:
	if paused or campaign.phase != "proposal":
		return
	if campaign.approve_proposal():
		sound.play("stamp")
		_save()
		show_proposal()
	else:
		sound.play("bad")
		_toast(campaign.last_error, true)


func show_report() -> void:
	_show_screen("report")


func show_ending() -> void:
	if records.record(campaign):
		if not records.save_records(records_path):
			_toast("Não foi possível salvar o recorde desta viagem.", true)
	_show_screen("ending")
	sound.play("victory")


func show_defeat() -> void:
	travelling = false
	sound.train(false)
	_show_screen("defeat")
	sound.play("defeat")


func _finish_intro() -> void:
	campaign.phase = "briefing"
	_save()
	show_phase()


func _begin_shift() -> void:
	campaign.begin_shift()
	toast_text = "Badger: clique nos troncos e pedras para limpar. Depois alinhe os trilhos e cuide do balcão."
	toast_bad = false
	_save()
	show_phase()


func _next_day() -> void:
	campaign.next_day()
	toast_text = ""
	return_choice = false
	_save()
	show_phase()


func _retry_day() -> void:
	campaign.retry_day()
	toast_text = ""
	return_choice = false
	_save()
	show_phase()


func _choose_return(choice: bool) -> void:
	return_choice = choice
	show_work()


func _save_menu() -> void:
	_save()
	show_menu()


func _save_quit() -> void:
	_save()
	_quit_game()


func _quit_game() -> void:
	if quitting:
		return
	quitting = true
	paused = true
	if not in_menu:
		_save()
	_save_settings()
	sound.shutdown()
	# Deixa o mixer liberar a reprodução antes de encerrar a janela.
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()


func _update_route_status() -> void:
	if not is_instance_valid(board_view):
		return
	var train_name = Content.TRAINS[departure_trains[departure_index]].name if travelling else ""
	screen.update_route(travelling, train_name)


func new_game() -> void:
	in_menu = true
	setup_seed = randi_range(1, 999999)
	_close_overlay()
	_show_screen("setup")


func replay() -> void:
	in_menu = true
	setup_mode = campaign.difficulty
	setup_seed = campaign.run_seed
	_show_screen("setup")


func start_campaign(mode: String, seed_value: int) -> void:
	campaign.begin(mode, seed_value)
	setup_mode = mode
	in_menu = false
	toast_text = ""
	return_choice = false
	_save()
	show_phase()


func continue_game() -> void:
	if not campaign.load_game(save_path):
		show_help(
			"O arquivo de progresso não pôde ser lido. Você pode começar uma nova história; os arquivos do protótipo usam outro salvamento."
		)
		return
	in_menu = false
	toast_text = "Progresso recuperado. Bem-vindo de volta à estação."
	toast_bad = false
	show_phase()


func show_phase() -> void:
	match campaign.phase:
		"intro":
			show_intro()
		"briefing":
			show_briefing()
		"work":
			show_work()
		"proposal":
			show_proposal()
		"report":
			show_report()
		"ending":
			show_ending()
		"defeat":
			show_defeat()


func _on_board_changed() -> void:
	var connected = campaign.board.trace().connected
	if connected and not route_was_connected:
		sound.play("good")
		_toast("Badger: a linha está segura. Confira as pendências antes de liberar os trens.")
	route_was_connected = connected
	_update_route_status()
	_save()


func undo_board() -> void:
	if travelling:
		return
	if campaign.board.undo():
		sound.play("undo")
		board_view.refresh()
		_on_board_changed()
		_toast("Última ação na via desfeita.")


func reset_board() -> void:
	if travelling:
		return
	campaign.board.reset()
	board_view.refresh()
	_on_board_changed()
	sound.play("undo")
	_toast(
		"Trilhos restaurados. Ctrl+Z recupera a rota anterior; seus atendimentos continuam registrados."
	)


func hint_board() -> void:
	if travelling:
		return
	if campaign.board.trace().connected:
		_toast("A rota já está segura. Pode preparar a partida.")
		return
	var cell: Vector2i = campaign.board.hint()
	if cell.x >= 0:
		board_view.show_hint(cell)
		_on_board_changed()
		_toast("Um trecho foi recuperado e está destacado em dourado. Continue a partir dele.")


func act(callback: Callable, message: String, sfx: String = "good") -> void:
	if paused or travelling:
		return
	var ok: bool = callback.call()
	toast_text = message if ok else campaign.last_error
	toast_bad = not ok
	if ok:
		return_choice = false
	sound.play(sfx if ok else "bad")
	_save()
	show_phase()


func _toast(message: String, bad: bool = false) -> void:
	toast_text = message
	toast_bad = bad
	if is_instance_valid(toast_label):
		toast_label.text = message
		toast_label.add_theme_color_override("font_color", Color("edaa92") if bad else MUTED)


func _save() -> void:
	if not campaign.save_game(save_path):
		_toast(campaign.last_error, true)


func depart() -> void:
	if travelling or paused or not campaign.can_dispatch():
		return
	departure_trains = campaign.departure_order()
	departure_index = 0
	travel_clock = 0
	travelling = true
	board_view.interactive = false
	board_view.train_progress = 0
	board_view.train_color = Content.TRAINS[departure_trains[0]].color
	sound.play("depart")
	sound.train(true)
	# Salva o turno ainda não entregue. Fechar durante a viagem não duplica receita.
	_save()
	show_work()
	board_view.train_progress = 0
	board_view.train_color = Content.TRAINS[departure_trains[0]].color
	_toast(
		"Badger: linha autorizada. Estamos levando as encomendas até %s." % campaign.data().place
	)


func _process(delta: float) -> void:
	if settings_save_delay > 0:
		settings_save_delay -= delta
		if settings_save_delay <= 0:
			_save_settings()
	if not travelling or paused:
		return
	travel_clock += delta * speed
	var duration = 3.8
	board_view.train_progress = minf(1.0, travel_clock / duration)
	if travel_clock >= duration + 0.6:
		departure_index += 1
		travel_clock = 0.0
		if departure_index >= departure_trains.size():
			travelling = false
			sound.train(false)
			if campaign.complete_delivery():
				sound.play("arrive")
				_save()
				show_report()
		else:
			sound.play("depart")
			board_view.train_progress = 0.0
			board_view.train_color = Content.TRAINS[departure_trains[departure_index]].color
			_update_route_status()


func buy(id: String) -> void:
	if campaign.buy_upgrade(id):
		sound.play("upgrade")
		_save()
		show_report()


func _close_overlay(resume: bool = true) -> void:
	if overlay_kind == "settings":
		_save_settings()
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
	paused = false
	overlay_kind = ""
	if is_instance_valid(board_view):
		board_view.interactive = (
			not travelling and not (campaign.phase == "proposal" and campaign.municipal_approved)
		)
		board_view.reduced_motion = settings.reduced_motion
		board_view.set_process(true)
	for art in art_views:
		if is_instance_valid(art):
			art.animated = not settings.reduced_motion
	if resume and is_instance_valid(previous_focus):
		previous_focus.grab_focus()
	if resume and travelling:
		sound.train(true)


func _apply_settings(video: bool = false) -> void:
	speed = settings.speed
	sound.apply_settings(settings)
	if video:
		settings.apply_video()
	if is_instance_valid(board_view):
		board_view.reduced_motion = settings.reduced_motion
	for art in art_views:
		if is_instance_valid(art):
			art.animated = not settings.reduced_motion and not paused


func _save_settings() -> void:
	settings_save_delay = 0.0
	if not settings.save_settings(settings_path):
		_toast("Não foi possível salvar as configurações.", true)


func _leave_settings() -> void:
	_save_settings()
	if in_menu:
		_close_overlay()
	else:
		show_pause()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11:
		settings.fullscreen = not settings.fullscreen
		_apply_settings(true)
		_save_settings()
		if overlay_kind == "settings":
			show_settings()
	elif event.keycode == KEY_ESCAPE:
		if paused:
			if overlay_kind == "settings":
				_leave_settings()
			else:
				sound.play("close")
				_close_overlay()
		elif not in_menu:
			show_pause()
	elif not paused and not in_menu and campaign.phase == "work" and not travelling:
		match event.keycode:
			KEY_H:
				hint_board()
			KEY_R:
				reset_board()
			KEY_Z:
				if event.ctrl_pressed:
					undo_board()
			KEY_ENTER:
				if is_instance_valid(board_view) and board_view.has_focus():
					depart()
	elif not paused and not in_menu and campaign.phase == "proposal":
		match event.keycode:
			KEY_H:
				proposal_action("hint")
			KEY_Z:
				if event.ctrl_pressed:
					proposal_action("undo")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_game()


func _make_overlay(id: String, extra: String = "") -> Control:
	var focus = get_viewport().gui_get_focus_owner()
	if not is_instance_valid(overlay):
		previous_focus = focus
	_close_overlay(false)
	paused = true
	sound.train(false)
	if is_instance_valid(board_view):
		board_view.interactive = false
		board_view.set_process(false)
	for art in art_views:
		if is_instance_valid(art):
			art.animated = false
	sound.play("open")
	overlay = OVERLAYS[id].instantiate()
	overlay_kind = id
	overlay.focus_mode = Control.FOCUS_ALL
	add_child(overlay)
	var context = _view_context()
	context.extra = extra
	overlay.build(context)
	overlay.grab_focus()
	return overlay


func show_pause() -> void:
	_make_overlay("pause")


func show_help(extra: String = "") -> void:
	_make_overlay("help", extra)


func show_settings() -> void:
	_make_overlay("settings")


func show_operations() -> void:
	if not travelling and campaign.phase == "work" and campaign.operations.enabled():
		_make_overlay("operations")


func manage(action: String, train: int = -1) -> void:
	if travelling or overlay_kind != "operations":
		return
	if campaign.manage(action, train):
		sound.play("paper" if action == "priority" else "cash")
		_save()
		_close_overlay(false)
		show_work()
		show_operations()
