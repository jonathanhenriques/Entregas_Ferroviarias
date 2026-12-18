extends SceneTree

## Usa eventos do Viewport para atravessar hit testing, foco, GUI e atalhos reais.
## Nunca escreve no progresso, nos recordes ou nas preferências do jogador.
const MainScene = preload("res://game/app/main.tscn")
const Settings = preload("res://game/settings/settings_store.gd")
var app: Control
var checks: int = 0
var failures: int = 0
var test_paths: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func settle() -> void:
	await process_frame
	await process_frame


func find_button(caption: String, parent: Node = null) -> Button:
	if parent == null:
		parent = app.overlay if is_instance_valid(app.overlay) else app.screen
	for child in parent.get_children():
		if child is Button and caption in child.text:
			return child
		var found = find_button(caption, child)
		if found != null:
			return found
	return null


func pointer(position: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var motion = InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = button
		event.button_mask = button if pressed else 0
		event.position = position
		event.global_position = position
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
	await settle()


func click(caption: String) -> void:
	var button = find_button(caption)
	expect(button != null, "Mouse target exists: " + caption)
	if button != null:
		expect(not button.disabled, "Mouse target is enabled: " + caption)
		await pointer(button.get_global_rect().get_center())


func key(code: Key, target: Viewport = null, ctrl: bool = false) -> void:
	if target == null:
		target = root
	for pressed in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		event.ctrl_pressed = ctrl
		event.window_id = (
			target.get_window_id() if is_instance_valid(target) else root.get_window_id()
		)
		Input.parse_input_event(event)
		await process_frame
	await settle()


func choose_option(name: String, index: int) -> void:
	var option: OptionButton = app.overlay.find_child(name, true, false)
	expect(option != null and not option.disabled, "Option is available: " + name)
	if option == null or option.disabled:
		return
	await pointer(option.get_global_rect().get_center())
	var popup = option.get_popup()
	expect(popup.visible, "Mouse opens native option popup: " + name)
	if not popup.visible:
		return
	var focused = popup.get_focused_item()
	if focused < 0:
		await key(KEY_DOWN, popup)
		focused = 0
	for _step in range((index - focused + popup.item_count) % popup.item_count):
		await key(KEY_DOWN, popup)
	await key(KEY_ENTER, popup)
	await settle()


func editable_cell() -> Vector2i:
	for y in range(app.campaign.board.height):
		for x in range(app.campaign.board.width):
			var cell = Vector2i(x, y)
			var tile: Dictionary = app.campaign.board.tiles[app.campaign.board.index(cell)]
			if (
				not tile.locked
				and tile.kind in ["straight", "curve"]
				and tile.get("debris", "").is_empty()
			):
				return cell
	return Vector2i(-1, -1)


func check_debris_input() -> void:
	var blocked = Vector2i(-1, -1)
	for y in range(app.campaign.board.height):
		for x in range(app.campaign.board.width):
			var candidate = Vector2i(x, y)
			var tile: Dictionary = app.campaign.board.tiles[app.campaign.board.index(candidate)]
			if not tile.locked and not tile.get("debris", "").is_empty():
				blocked = candidate
				break
		if blocked.x >= 0:
			break
	expect(blocked.x >= 0, "The opening shift contains an obstruction to repair")
	if blocked.x < 0:
		return
	var tile: Dictionary = app.campaign.board.tiles[app.campaign.board.index(blocked)]
	var rotation: int = tile.rotation
	var obstruction: String = tile.debris
	var before: int = app.campaign.board.moves
	var position: Vector2 = app.board_view.global_position + app.board_view.center_of(blocked)
	await pointer(position)
	expect(tile.debris.is_empty(), "First mouse click clears the obstruction")
	expect(tile.rotation == rotation, "Clearing an obstruction does not rotate the track")
	expect(app.campaign.board.moves == before + 1, "Clearing is counted as one repair action")
	await pointer(position)
	expect(tile.rotation == (rotation + 1) % 4, "Second mouse click rotates the cleared track")
	await key(KEY_Z, null, true)
	expect(
		tile.debris.is_empty() and tile.rotation == rotation, "Undo first restores track rotation"
	)
	await key(KEY_Z, null, true)
	expect(tile.debris == obstruction, "Undo then restores the cleared obstruction")


func check_rain_settings_modal() -> void:
	app.campaign.day = 1
	app.campaign.start_day()
	app.campaign.phase = "work"
	app.show_work()
	await settle()
	expect(app.campaign.board.environment.get("id", "") == "rain", "Rain scenario is active")
	var cell = editable_cell()
	var position: Vector2 = app.board_view.global_position + app.board_view.center_of(cell)
	await click("II")
	await click("Configurações")
	expect(app.paused and app.overlay_kind == "settings", "Rain shift opens settings while paused")
	var snapshot: Dictionary = app.campaign.board.snapshot().duplicate(true)
	await pointer(position)
	await key(KEY_E)
	await key(KEY_H)
	await key(KEY_SPACE)
	expect(
		app.campaign.board.snapshot() == snapshot,
		"Settings blocks mouse and keyboard repairs during rain"
	)
	var option: OptionButton = app.overlay.find_child("DisplayMode", true, false)
	await pointer(option.get_global_rect().get_center())
	var popup = option.get_popup()
	expect(popup.visible, "Rain settings opens its native display popup")
	await key(KEY_E, popup)
	await key(KEY_H, popup)
	await pointer(position)
	expect(
		app.campaign.board.snapshot() == snapshot,
		"Native settings popup cannot leak input into the rainy board"
	)
	if is_instance_valid(popup) and popup.visible:
		await key(KEY_ESCAPE, popup)
	await key(KEY_ESCAPE)
	expect(app.overlay_kind == "pause" and app.paused, "Leaving rain settings returns to pause")
	await key(KEY_ESCAPE)
	expect(not app.paused, "Closing rain pause resumes the shift")
	var before: int = app.campaign.board.moves
	await pointer(position)
	expect(
		app.campaign.board.moves == before + 1,
		"Rain board accepts mouse input again after settings closes"
	)


func check_window(expected_mode: DisplayServer.WindowMode) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.12).timeout
	expect(
		DisplayServer.window_get_mode() == expected_mode,
		"The operating system applies requested display mode"
	)
	if expected_mode == DisplayServer.WINDOW_MODE_WINDOWED:
		var area = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var requested: Vector2i = Settings.RESOLUTIONS[app.settings.resolution]
		var factor = minf(
			1.0, minf(float(area.size.x - 32) / requested.x, float(area.size.y - 64) / requested.y)
		)
		var expected = Vector2i(Vector2(requested) * factor)
		expect(
			Vector2(DisplayServer.window_get_size() - expected).length() <= 2,
			"The operating system applies the selected window resolution"
		)
		expect(
			not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS),
			"Windowed mode restores its title bar and borders"
		)


func run() -> void:
	var prefix = "user://display_input_test_%d" % OS.get_process_id()
	test_paths = [prefix + ".json", prefix + ".cfg", prefix + "_records.json"]
	var initial = Settings.new()
	initial.muted = true
	expect(initial.save_settings(test_paths[1]), "Isolated settings are created")
	app = MainScene.instantiate()
	app.save_path = test_paths[0]
	app.settings_path = test_paths[1]
	app.records_path = test_paths[2]
	root.add_child(app)
	await settle()

	await click("Configurações")
	expect(app.overlay_kind == "settings", "Mouse opens settings from the main menu")
	if app.overlay_kind == "settings":
		for index in range(Settings.RESOLUTIONS.size()):
			await choose_option("WindowResolution", index)
			expect(app.settings.resolution == index, "Resolution selection reaches settings")
			await check_window(DisplayServer.WINDOW_MODE_WINDOWED)
		await choose_option("DisplayMode", 1)
		expect(app.settings.fullscreen, "Popup selection enables fullscreen")
		await check_window(DisplayServer.WINDOW_MODE_FULLSCREEN)
		var resolution_choice: OptionButton = app.overlay.find_child(
			"WindowResolution", true, false
		)
		expect(resolution_choice.disabled, "Window resolution is unavailable in fullscreen")
		await choose_option("DisplayMode", 0)
		expect(not app.settings.fullscreen, "Popup selection restores windowed mode")
		await check_window(DisplayServer.WINDOW_MODE_WINDOWED)
		await key(KEY_F11)
		expect(app.settings.fullscreen, "F11 enables fullscreen through event propagation")
		await check_window(DisplayServer.WINDOW_MODE_FULLSCREEN)
		await key(KEY_F11)
		expect(not app.settings.fullscreen, "F11 restores windowed mode through event propagation")
		await check_window(DisplayServer.WINDOW_MODE_WINDOWED)
		await choose_option("WindowResolution", 2)
		await click("Voltar")
		expect(not app.paused, "Mouse closes settings")

	# A entrada da campanha é preparada sem depender de textos narrativos editáveis.
	app.start_campaign("easy", 770)
	app._finish_intro()
	app._begin_shift()
	await settle()
	await check_debris_input()
	var cell = editable_cell()
	expect(cell.x >= 0, "An editable track is available")
	var before: int = app.campaign.board.moves
	await pointer(app.board_view.global_position + app.board_view.center_of(cell))
	expect(
		app.campaign.board.moves == before + 1, "Left mouse reaches track beneath the desk layer"
	)
	expect(app.board_view.has_focus(), "Mouse grants keyboard focus to the railway")
	await key(KEY_E)
	expect(app.campaign.board.moves == before + 2, "E rotates the focused track")
	await key(KEY_Q)
	expect(app.campaign.board.moves == before + 3, "Q rotates the focused track backwards")
	await pointer(
		app.board_view.global_position + app.board_view.center_of(cell), MOUSE_BUTTON_RIGHT
	)
	expect(
		app.campaign.board.moves == before + 4, "Right mouse reaches track beneath the desk layer"
	)
	await key(KEY_Z, null, true)
	expect(app.campaign.board.moves == before + 5, "Ctrl+Z reaches the global undo action")
	await click("Desfazer")
	expect(app.campaign.board.moves == before + 6, "Mouse reaches the workshop undo button")
	var hints_before: int = app.campaign.board.hints
	await click("Uma dica")
	expect(app.campaign.board.hints == hints_before + 1, "Mouse reaches the workshop hint button")
	var scale: Button = app.screen.find_child("ParcelScale", true, false)
	expect(scale != null and not scale.disabled, "The parcel scale is a clickable desk tool")
	await click("Pesar encomenda")
	expect(app.campaign.weighed, "Mouse operates the dispatch desk")
	scale = app.screen.find_child("ParcelScale", true, false)
	expect(
		scale != null and scale.confirmed and scale.disabled,
		"Weighing confirms and locks the scale reading"
	)
	await click("Perguntar o endereço")
	scale = app.screen.find_child("ParcelScale", true, false)
	expect(
		scale != null and scale.confirmed and scale.compact,
		"The confirmed weight stays visible during inspection"
	)
	await click("II")
	expect(app.paused and app.overlay_kind == "pause", "Mouse reaches pause above the desk layer")
	before = app.campaign.board.moves
	await pointer(app.board_view.global_position + app.board_view.center_of(cell))
	expect(app.campaign.board.moves == before, "Modal background blocks railway clicks")
	await key(KEY_ESCAPE)
	expect(not app.paused, "Escape resumes play through the real event pipeline")
	await pointer(app.board_view.global_position + app.board_view.center_of(cell))
	expect(
		app.campaign.board.moves == before + 1, "Railway remains clickable after closing a modal"
	)
	await check_rain_settings_modal()

	app.sound.shutdown()
	app.queue_free()
	await settle()
	await create_timer(0.12).timeout
	for path in test_paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print(
		(
			"DISPLAY/INPUT TESTS: %d checks, %d failures (%s)"
			% [checks, failures, DisplayServer.get_name()]
		)
	)
	quit(0 if failures == 0 else 1)
