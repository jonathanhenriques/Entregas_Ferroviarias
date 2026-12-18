extends SceneTree

const Desk = preload("res://game/ui/components/dispatch_desk.tscn")
const Campaign = preload("res://game/campaign/campaign_state.gd")
const ViewContext = preload("res://game/ui/view_context.gd")
const Settings = preload("res://game/settings/settings_store.gd")
const UiFactory = preload("res://game/ui/ui_factory.gd")
var host: Control
var desk: Control
var value = ViewContext.new()
var checks = 0
var failures = 0
var board_clicks = 0
var scale_sound = ""


func _initialize() -> void:
	call_deferred("run")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _desk_action(action: Callable, _message: String, sound: String = "") -> void:
	if action.call():
		scale_sound = sound
		call_deferred("_build_desk")


func _build_desk() -> void:
	if is_instance_valid(desk):
		host.remove_child(desk)
		desk.queue_free()
	desk = Desk.instantiate()
	host.add_child(desk)
	desk.build(value)


func gui_click(point: Vector2) -> void:
	var press = InputEventMouseButton.new()
	press.position = point
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	root.push_input(press, true)
	var release = InputEventMouseButton.new()
	release.position = point
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	root.push_input(release, true)
	await process_frame
	await process_frame


func find_button(caption: String) -> Button:
	for child in desk.find_children("*", "Button", true, false):
		if caption in child.text:
			return child
	return null


func run() -> void:
	root.size = Vector2i(1440, 900)
	host = Control.new()
	host.size = Vector2(1440, 900)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(host)
	var board = Button.new()
	board.position = Vector2(56, 222)
	board.size = Vector2(806, 444)
	board.pressed.connect(func(): board_clicks += 1)
	host.add_child(board)
	value.campaign = Campaign.new()
	value.campaign.begin()
	value.campaign.phase = "work"
	value.settings = Settings.new()
	value.ui = UiFactory.new(func(_sound): pass)
	value.actions.desk_action = _desk_action
	value.actions.return_choice = func(_choice): pass
	_build_desk()
	await process_frame
	await process_frame
	expect(desk.mouse_filter == Control.MOUSE_FILTER_IGNORE, "The desk must not block the workshop")
	await gui_click(Vector2(160, 300))
	expect(board_clicks == 1, "A real GUI click must still reach the track board beside the desk")
	var scale = desk.find_child("ParcelScale", true, false)
	expect(
		scale != null and not scale.disabled, "An arriving parcel must have an interactive scale"
	)
	expect(not value.campaign.weighed, "The real weight is not confirmed before weighing")
	expect(scale.size == Vector2(444, 164), "Scale must preserve its intended readable frame")
	await gui_click(Vector2(1034, 551))
	expect(
		value.campaign.weighed, "Clicking the parcel on the scale must actually weigh the delivery"
	)
	expect(scale_sound == "scale", "The weighing action must retain the scale sound")
	scale = desk.find_child("ParcelScale", true, false)
	expect(scale.confirmed and scale.disabled, "The weighed parcel must show its confirmed state")
	expect(
		scale.parcel.weight == value.campaign.package().weight,
		"The visible scale must retain the real weight"
	)
	var errors_before = value.campaign.total_errors
	await gui_click(Vector2(1034, 551))
	expect(
		value.campaign.total_errors == errors_before,
		"A repeated scale click cannot penalize the player"
	)
	var address = find_button("Perguntar o endereço")
	expect(address != null, "Address confirmation remains next to the weighing tool")
	await gui_click(address.get_global_rect().get_center())
	expect(value.campaign.address_known, "The address control must still receive real GUI clicks")
	expect(
		find_button("Autorizar o envio") != null,
		"Successful weighing and address checks lead to security review"
	)
	scale = desk.find_child("ParcelScale", true, false)
	expect(
		scale != null and scale.compact and scale.confirmed,
		"The scale reading remains visible throughout the remaining desk steps"
	)
	expect(scale.size == Vector2(143, 63), "The retained scale fits beside the delivery address")
	var standalone = load("res://game/ui/components/parcel_scale.tscn").instantiate()
	host.add_child(standalone)
	standalone.configure({}, false)
	expect(
		standalone.disabled and standalone.text == "Balança livre",
		"The empty plate has a safe, distinct state"
	)
	standalone.configure({"weight": 11, "declared_weight": 10}, true)
	expect(
		standalone.confirmed and standalone.parcel.declared_weight == 10,
		"A declared weight mismatch is preserved for visual feedback"
	)
	standalone.queue_free()
	host.queue_free()
	await process_frame
	print("PARCEL SCALE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
