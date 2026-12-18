extends SceneTree

const MainScene = preload("res://game/app/main.tscn")
const Content = preload("res://game/campaign/campaign_data.gd")
var app: Control
var checks: int = 0
var failures: int = 0
var capture_enabled: bool = false
var output_dir: String


func _initialize() -> void:
	call_deferred("run")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
		if failures >= 5:
			quit(1)


func button_containing(text: String, node: Node = null) -> Button:
	if node == null:
		node = app.overlay if is_instance_valid(app.overlay) else app.screen
	for child in node.get_children():
		if child is Button and text in child.text:
			return child
		var found = button_containing(text, child)
		if found != null:
			return found
	return null


func click(text: String) -> void:
	var button = button_containing(text)
	expect(button != null, "Button missing: " + text)
	if button != null:
		expect(not button.disabled, "Button disabled: " + text)
		if not button.disabled:
			button.pressed.emit()
	await process_frame


func collect_controls(node: Node, labels: Array, buttons: Array) -> void:
	for child in node.get_children():
		if child is Label:
			labels.append(child)
		if child is Button:
			buttons.append(child)
		collect_controls(child, labels, buttons)


func inspect_layout(name: String) -> void:
	await process_frame
	await process_frame
	var labels: Array = []
	var buttons: Array = []
	collect_controls(app.overlay if is_instance_valid(app.overlay) else app.screen, labels, buttons)
	var view = app.overlay if is_instance_valid(app.overlay) else app.screen
	for portrait in view.find_children("Portrait_*", "TextureRect", true, false):
		var bounds: Rect2 = portrait.get_global_rect()
		expect(
			Rect2(0, 0, 1440, 900).encloses(bounds), "Portrait stays inside the screen in " + name
		)
		expect(
			portrait.size.x <= 400 and portrait.size.y <= 500,
			"Portrait respects its intended frame in " + name
		)
		expect(portrait.clip_contents, "Portrait is clipped to its frame")
		for label in labels:
			expect(
				not bounds.intersects(label.get_global_rect()),
				"Portrait does not obscure text in " + name
			)
		for button in buttons:
			expect(
				not bounds.intersects(button.get_global_rect()),
				"Portrait does not cover controls in " + name
			)
	for label in labels:
		var rect: Rect2 = label.get_global_rect()
		var text_rect = rect
		text_rect.size.y = label.get_minimum_size().y
		expect(
			rect.end.x <= 1441 and rect.end.y <= 901,
			"Label outside viewport in " + name + ": " + label.text.left(40)
		)
		for other in labels:
			if other == label:
				continue
			var other_rect: Rect2 = other.get_global_rect()
			other_rect.size.y = other.get_minimum_size().y
			if text_rect.intersects(other_rect):
				expect(
					false,
					(
						"Text blocks overlap in "
						+ name
						+ ": "
						+ label.text.left(35)
						+ " / "
						+ other.text.left(35)
					)
				)
		for button in buttons:
			var button_rect: Rect2 = button.get_global_rect()
			if rect.intersects(button_rect):
				expect(
					false,
					(
						"Text overlaps button in "
						+ name
						+ ": "
						+ label.text.left(40)
						+ " / "
						+ button.text
					)
				)
	if capture_enabled:
		await create_timer(0.21).timeout
		await RenderingServer.frame_post_draw
		var picture = root.get_texture().get_image()
		expect(
			picture.save_png(output_dir.path_join(name + ".png")) == OK,
			"Screenshot must save: " + name
		)


func solve_board() -> void:
	for cell in app.campaign.board.solution:
		app.campaign.board.clear_debris(cell)
		var tile: Dictionary = app.campaign.board.tiles[app.campaign.board.index(cell)]
		for _turn in range(4):
			if int(tile.rotation) == int(tile.answer):
				break
			app.campaign.board.rotate(cell)
	app.board_view.refresh()
	app._on_board_changed()


func gui_pointer(point: Vector2) -> void:
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
	await process_frame


func play_proposal(prefix: String) -> void:
	if app.campaign.phase != "proposal":
		return
	await inspect_layout(prefix + "_prefeitura_mesa")
	var trust_before = app.campaign.trust
	await click("Apresentar proposta")
	expect(
		not app.campaign.municipal_approved and app.campaign.trust == trust_before,
		"Municipality explains incomplete proposals without a trust penalty"
	)
	var plan = app.campaign.proposal
	for cell in plan.solution:
		var idx = plan.index(cell)
		if plan.tiles[idx].locked:
			continue
		var target: Dictionary = plan.blueprint[idx]
		await click("Reta" if target.kind == "straight" else "Curva")
		for _rotation in range(4):
			if app.board_view.planning_rotation == target.rotation:
				break
			await click("Giro:")
		await gui_pointer(app.board_view.get_global_transform() * app.board_view.center_of(cell))
		expect(
			plan.tiles[idx].kind == target.kind and plan.tiles[idx].rotation == target.rotation,
			"Mouse places the chosen miniature on the municipal map"
		)
	await inspect_layout(prefix + "_prefeitura_proposta")
	expect(plan.trace().connected, "Municipal proposal has a valid connected route")
	await click("Apresentar proposta")
	expect(app.campaign.municipal_approved, "A complete public proposal earns the permit")
	await inspect_layout(prefix + "_prefeitura_alvara")
	await click("Voltar à estação")
	expect(app.campaign.phase == "work", "The permit unlocks the final delivery shift")


func run() -> void:
	capture_enabled = (
		"--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	)
	output_dir = ProjectSettings.globalize_path("res://docs/screenshots")
	if capture_enabled:
		DirAccess.make_dir_recursive_absolute(output_dir)
	app = MainScene.instantiate()
	app.save_path = "user://ui_test_only.json"
	app.settings_path = "user://ui_test_settings_only.cfg"
	app.records_path = "user://ui_test_records_only.json"
	root.add_child(app)
	await process_frame
	app.sound.muted = true
	app.settings.muted = true
	await inspect_layout("01_menu")
	await click("Configurações")
	await inspect_layout("00_configuracoes")
	var music_slider = app.overlay.find_child("MusicVolume", true, false)
	music_slider.value = 25
	app._save_settings()
	expect(app.settings.volumes.Music == 0.25, "Music slider must control its own mix")
	var resolution_choice = app.overlay.find_child("WindowResolution", true, false)
	resolution_choice.select(0)
	resolution_choice.item_selected.emit(0)
	expect(app.settings.resolution == 0, "Resolution menu must apply the captured setting")
	if DisplayServer.get_name() != "headless":
		for index in range(app.Settings.RESOLUTIONS.size()):
			app.settings.resolution = index
			app._apply_settings(true)
			await process_frame
			var actual = DisplayServer.window_get_size()
			var usable = DisplayServer.screen_get_usable_rect(
				DisplayServer.window_get_current_screen()
			)
			var requested: Vector2i = app.Settings.RESOLUTIONS[index]
			var factor = minf(
				1.0,
				minf(
					float(usable.size.x - 32) / requested.x, float(usable.size.y - 64) / requested.y
				)
			)
			var expected = Vector2i(Vector2(requested) * factor)
			expect(
				actual.distance_to(expected) <= 2, "Chosen window resolution is actually applied"
			)
			expect(
				actual.x >= 960 and actual.y >= 600,
				"Window resolution must respect the minimum readable size"
			)
			expect(
				DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED,
				"Resolution change must preserve windowed mode"
			)
	var mode_choice = app.overlay.find_child("DisplayMode", true, false)
	mode_choice.item_selected.emit(1)
	await process_frame
	expect(
		(
			app.settings.fullscreen
			and app.overlay.find_child("WindowResolution", true, false).disabled
		),
		"Fullscreen must disable the window-only resolution selector"
	)
	if DisplayServer.get_name() != "headless":
		expect(
			DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN,
			"Fullscreen must be applied to the operating system"
		)
	mode_choice = app.overlay.find_child("DisplayMode", true, false)
	mode_choice.item_selected.emit(0)
	await process_frame
	expect(not app.settings.fullscreen, "Player can return from fullscreen to windowed mode")
	if DisplayServer.get_name() != "headless":
		expect(
			DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED,
			"Returning to window mode must be applied to the operating system"
		)
	app.settings.resolution = 2
	app._apply_settings(true)
	var shortcut = InputEventKey.new()
	shortcut.keycode = KEY_F11
	shortcut.pressed = true
	app._unhandled_input(shortcut)
	await process_frame
	expect(
		(
			app.settings.fullscreen
			and app.overlay.find_child("WindowResolution", true, false).disabled
		),
		"F11 also changes mode and refreshes settings"
	)
	app._unhandled_input(shortcut)
	await process_frame
	expect(not app.settings.fullscreen, "Repeated F11 restores windowed mode")
	await click("Voltar")
	expect(not app.paused and app.in_menu, "Settings must return to the main menu")
	app.show_help()
	await inspect_layout("02_manual")
	app._close_overlay()
	await click("Começar")
	await inspect_layout("02_escolher_dificuldade")
	app.screen.seed_input.value = 770
	await click("Começar viagem")
	await inspect_layout("03_carta")
	await click("Assumir")
	await inspect_layout("04_jornada")
	await click("Abrir")
	await inspect_layout("05_oficina")
	# Exerce o input de mouse real e o desfazer no tabuleiro.
	var cell: Vector2i = app.campaign.board.solution[1]
	var before = app.campaign.board.tiles[app.campaign.board.index(cell)].rotation
	app.campaign.board.clear_debris(cell)
	var mouse = InputEventMouseButton.new()
	mouse.position = app.board_view.center_of(cell)
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	app.board_view._gui_input(mouse)
	expect(
		app.campaign.board.tiles[app.campaign.board.index(cell)].rotation != before,
		"Mouse click must rotate a tile"
	)
	app.undo_board()
	expect(
		app.campaign.board.tiles[app.campaign.board.index(cell)].rotation == before,
		"UI undo must recover mouse rotation"
	)
	for day in range(5):
		if day > 0:
			await click("Abrir")
			await play_proposal("easy")
		while not app.campaign.package().is_empty():
			var package: Dictionary = app.campaign.package()
			if not app.campaign.weighed:
				await click("Pesar")
			if not app.campaign.address_known:
				await click("Perguntar")
			if package.has("invalid"):
				await inspect_layout("devolucao_%d" % day)
				await click("Devolver")
				await click(
					(
						"Endereço incompleto"
						if package.return_reason == "address"
						else "Material perigoso"
					)
				)
			else:
				if day == 0 and app.campaign.client_index == 0:
					await inspect_layout("06_conferencia")
				await click("Autorizar")
				if day == 0 and app.campaign.client_index == 0:
					await inspect_layout("06_endereco")
				await click(app.campaign.data().place)
				if day == 0 and app.campaign.client_index == 0:
					await inspect_layout("07_frete")
				await click("C$ %d" % Content.fare(day, package))
				if day == 0 and app.campaign.client_index == 0:
					await inspect_layout("08_frota")
				await click(app.campaign.train_for_role(package.role))
				expect(
					app.campaign.selected_train >= 0, "Train button must select its captured index"
				)
				await click("Registrar")
		solve_board()
		await inspect_layout("linha_%d" % (day + 1))
		await click("Liberar")
		expect(app.travelling, "Dispatch button must start train animation")
		app._process(1.9)
		if day == 0:
			await inspect_layout("09_viagem")
			app.show_pause()
			var clock_before = app.travel_clock
			app._process(3.0)
			expect(app.travel_clock == clock_before, "Pause must freeze the train journey")
			await inspect_layout("10_pausa")
			var snapshots: Dictionary = app.campaign.snapshot()
			await click("Configurações")
			await inspect_layout("10_configuracoes_em_jogo")
			var travel_speed = app.overlay.find_child("TravelSpeed", true, false)
			travel_speed.item_selected.emit(1)
			expect(app.speed == 2, "Trip speed changes through the real settings control")
			app.overlay.find_child("ReducedMotion", true, false).toggled.emit(true)
			expect(app.settings.reduced_motion, "Reduced motion control applies")
			expect(
				app.campaign.snapshot() == snapshots and app.paused,
				"Opening settings during a trip must preserve the campaign and freeze travel"
			)
			await click("Voltar")
			expect(app.overlay_kind == "pause", "Settings must return to pause during a campaign")
			app._close_overlay()
		while app.travelling:
			app._process(4.5)
		expect(app.campaign.phase == "report", "Animated arrival must produce report")
		await inspect_layout("balanco_%d" % (day + 1))
		if day == 0:
			await click("Balança calibrada")
			expect(
				app.campaign.upgrades.has("scale"), "Upgrade button must persist its captured id"
			)
			await click("Ficha de atendimento")
			await click("Oficina equipada")
		await click("desfecho" if day == 4 else "Próxima")
	await inspect_layout("11_final")
	expect(
		app.campaign.delivered == 14 and app.campaign.returned == 2,
		"UI playthrough must complete 14 deliveries and 2 returns"
	)
	for mode in ["medium", "hard"]:
		await play_management_mode(mode)
	app.show_menu()
	await click("Continuar")
	expect(app.campaign.phase == "ending", "Continue must recover ending through the real button")
	# Confiança zerada também precisa ter uma tela e uma recuperação utilizável.
	app.campaign.begin()
	app.campaign.phase = "work"
	app.campaign.trust = 5
	app.campaign.weigh()
	app.campaign.ask_address()
	app.campaign.return_package()
	app.show_phase()
	await inspect_layout("12_recomeco")
	await click("Repetir")
	expect(
		app.campaign.phase == "briefing" and app.campaign.trust == 60,
		"Retry button must restore the current day"
	)
	app.show_menu()
	await click("Sair")
	expect(
		app.quitting and not app.sound.music_player.playing,
		"Exit must stop audio and finish cleanly"
	)
	DirAccess.remove_absolute(app.save_path)
	DirAccess.remove_absolute(app.settings_path)
	DirAccess.remove_absolute(app.records_path)
	print("UI TESTS: %d checks, %d failures" % [checks, failures])
	if failures > 0:
		quit(1)


func play_management_mode(mode: String) -> void:
	app.show_menu()
	await click("Começar")
	app.screen.find_child("Mode_" + mode, true, false).pressed.emit()
	app.screen.seed_input.value = 38017
	await inspect_layout(mode + "_00_escolha")
	await click("Começar viagem")
	expect(
		app.campaign.difficulty == mode and app.campaign.run_seed == 38017,
		"Setup applies the actual mode and seed"
	)
	await inspect_layout(mode + "_01_carta")
	await click("Assumir")
	for day in range(5):
		await inspect_layout(mode + "_jornada_%d" % day)
		await click("Abrir")
		await play_proposal(mode)
		while not app.campaign.package().is_empty():
			var package: Dictionary = app.campaign.package()
			if package.get("priority", false):
				var labels: Array = []
				var buttons: Array = []
				collect_controls(app.screen, labels, buttons)
				var visible_priority = false
				for label in labels:
					visible_priority = visible_priority or "PRIORIDADE •" in label.text
				expect(visible_priority, "Urgent cargo must be marked at the intake desk")
			await inspect_layout(mode + "_cliente_%d_%d" % [day, app.campaign.client_index])
			if not app.campaign.weighed:
				await click("Pesar")
			if not app.campaign.address_known:
				await click("Perguntar")
			if package.has("invalid"):
				await click("Devolver")
				await click(
					(
						"Endereço incompleto"
						if package.return_reason == "address"
						else "Material perigoso"
					)
				)
				continue
			await click("Autorizar")
			await click(app.campaign.data().place)
			await click("C$ %d" % Content.fare(day, package))
			await click(app.campaign.train_for_role(package.role))
			if not app.campaign.operations.cargo_ready(package):
				expect(
					button_containing("Registrar") == null,
					"Missing supplies show a single actionable replacement button"
				)
				await click("Preparar materiais")
				await inspect_layout(mode + "_estoque_%d" % day)
				while (
					app.campaign.operations.packaging
					< app.campaign.operations.packaging_for(package)
				):
					await click("Repor 6")
				while (
					app.campaign.operations.cold_packs < app.campaign.operations.cold_for(package)
				):
					await click("Repor 3")
				await click("Voltar à estação")
			await click("Registrar")
		solve_board()
		if app.campaign.operations.enabled():
			await click("Quadro")
			await inspect_layout(mode + "_preparacao_%d" % day)
			for train in app.campaign.required_trains():
				if app.campaign.operations.needs_service(train):
					app.overlay.find_child("Service_%d" % train, true, false).pressed.emit()
			var first = int(app.campaign.data().priority_train)
			if first >= 0:
				(
					app
					. overlay
					. find_child("Priority_%d" % ((first + 1) % 3), true, false)
					. pressed
					. emit()
				)
				expect(not app.campaign.can_dispatch(), "Incorrect departure order stays blocked")
				app.overlay.find_child("Priority_%d" % first, true, false).pressed.emit()
			await inspect_layout(mode + "_frota_pronta_%d" % day)
			await click("Voltar à estação")
		await inspect_layout(mode + "_linha_%d" % day)
		expect(
			"Estação pronta" in app.screen.status_label.text,
			"Workshop confirms readiness after clearing all tasks"
		)
		await click("Liberar")
		expect(app.travelling, "Every mode starts the visible train trip")
		while app.travelling:
			app._process(4.5)
		await inspect_layout(mode + "_balanco_%d" % day)
		await click("desfecho" if day == 4 else "Próxima")
	await inspect_layout(mode + "_final")
	expect(
		(
			app.campaign.phase == "ending"
			and app.campaign.delivered == (17 if mode == "medium" else 21)
		),
		"UI journey reaches the full ending in each mode"
	)
	var completions = app.records.best(mode).completed
	app.show_ending()
	expect(
		app.records.best(mode).completed == completions,
		"Redisplaying epilogue does not count a second completion"
	)
	await click("Repetir código")
	expect(
		app.screen.chosen_mode == mode and app.screen.seed_input.value == 38017,
		"Replay preserves mode and code"
	)
	await click("Voltar")
