@tool
extends Control

const ViewContext = preload("res://game/ui/view_context.gd")
const UiFactory = preload("res://game/ui/ui_factory.gd")
const Content = preload("res://game/campaign/campaign_data.gd")
const Rules = preload("res://game/campaign/campaign_rules.gd")
const Campaign = preload("res://game/campaign/campaign_state.gd")
const GameSettings = preload("res://game/settings/settings_store.gd")
const StationScene = preload("res://game/art/station_view.tscn")
const Characters = preload("res://game/art/character_library.gd")
const Difficulty = preload("res://game/campaign/difficulty_data.gd")
const Records = preload("res://game/campaign/record_book.gd")
const INK = UiFactory.INK
const PANEL = UiFactory.PANEL
const CREAM = UiFactory.CREAM
const MUTED = UiFactory.MUTED
const GOLD = UiFactory.GOLD
const TEAL = UiFactory.TEAL
const PAPER_INK = UiFactory.PAPER_INK
var context: ViewContext
var campaign: Campaign
var settings: GameSettings
var art_views: Array[Control] = []

@export_category("Prévia no editor")
@export_enum("Fácil", "Médio", "Difícil") var preview_difficulty: int = 0:
	set(value):
		preview_difficulty = value
		if Engine.is_editor_hint() and is_inside_tree():
			call_deferred("_preview_in_editor")
@export_range(0, 4) var preview_day: int = 0:
	set(value):
		preview_day = value
		if Engine.is_editor_hint() and is_inside_tree():
			call_deferred("_preview_in_editor")


func _ready() -> void:
	if Engine.is_editor_hint():
		call_deferred("_preview_in_editor")


func _preview_in_editor() -> void:
	if not Engine.is_editor_hint() or not has_method("build"):
		return
	build_preview()


func build_preview() -> void:
	# Contexto isolado também permite verificar as prévias sem carregar o editor inteiro.
	for child in get_children():
		remove_child(child)
		child.queue_free()
	art_views.clear()
	var preview = ViewContext.new()
	preview.campaign = Campaign.new()
	preview.campaign.begin(Difficulty.MODES[preview_difficulty])
	preview.setup_mode = Difficulty.MODES[preview_difficulty]
	preview.campaign.day = mini(preview_day, Content.DAYS.size() - 1)
	preview.campaign.start_day()
	preview.campaign.reports = [
		{
			"stars": 3,
			"income": 104,
			"bonus": 36,
			"cost": 12,
			"delivered": 3,
			"moves": 18,
			"hints": 0,
			"errors": 0
		}
	]
	preview.settings = GameSettings.new()
	preview.records = Records.new()
	preview.settings.reduced_motion = true
	preview.ui = UiFactory.new(_preview_noop)
	preview.selection = preview.campaign.board.start
	preview.toast_text = "Prévia de edição • nenhum progresso é salvo."
	for action in [
		"pause",
		"help",
		"settings",
		"close",
		"leave_settings",
		"new_game",
		"continue_game",
		"menu",
		"quit",
		"finish_intro",
		"begin_shift",
		"next_day",
		"retry_day",
		"buy",
		"save_menu",
		"save_quit",
		"undo_board",
		"reset_board",
		"hint_board",
		"depart",
		"board_changed",
		"rotate_sound",
		"sound",
		"return_choice",
		"desk_action",
		"apply_settings",
		"save_settings",
		"defer_settings_save",
		"start_campaign",
		"replay",
		"operations",
		"manage",
		"proposal_action",
		"proposal_changed",
		"approve_proposal"
	]:
		preview.actions[action] = _preview_noop
	call("build", preview)
	# A raiz tem dimensão lógica; subcenas usam os retângulos definidos por sua tela.
	if not get_parent() is Control:
		set_deferred("size", Vector2(1440, 900))


func _preview_noop(_first: Variant = null, _second: Variant = null, _third: Variant = null) -> void:
	pass


func configure(value: ViewContext, modal: bool = false) -> void:
	context = value
	campaign = value.campaign
	settings = value.settings
	var background = ColorRect.new()
	background.color = Color(0.03, 0.09, 0.08, 0.9) if modal else INK
	background.mouse_filter = Control.MOUSE_FILTER_STOP if modal else Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)


func _panel(parent: Node, rect: Rect2, color: Color = PANEL, radius: int = 16) -> Panel:
	return context.ui._panel(parent, rect, color, radius)


func _style(color: Color, radius: int = 12, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	return context.ui._style(color, radius, border)


func _label(
	parent: Node,
	caption: String,
	rect: Rect2,
	font_size: int = 18,
	color: Color = CREAM,
	serif: bool = false
) -> Label:
	return context.ui._label(parent, caption, rect, font_size, color, serif)


func _button(
	parent: Node,
	caption: String,
	rect: Rect2,
	callback: Callable,
	primary: bool = false,
	disabled: bool = false
) -> Button:
	return context.ui._button(parent, caption, rect, callback, primary, disabled)


func _option(
	parent: Node, values: Array, selected: int, rect: Rect2, callback: Callable
) -> OptionButton:
	return context.ui._option(parent, values, selected, rect, callback)


func _check(
	parent: Node, caption: String, value: bool, rect: Rect2, callback: Callable
) -> CheckButton:
	return context.ui._check(parent, caption, value, rect, callback)


func _art(parent: Node, rect: Rect2, tint: Color = Color.WHITE) -> Control:
	var illustration = StationScene.instantiate()
	illustration.position = rect.position
	illustration.size = rect.size
	illustration.modulate = tint
	illustration.animated = not settings.reduced_motion
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(illustration)
	art_views.append(illustration)
	return illustration


func _portrait(parent: Node, id: String, rect: Rect2, close_up: bool = false) -> TextureRect:
	_panel(
		parent, Rect2(rect.position - Vector2(3, 3), rect.size + Vector2(6, 6)), Color("465a4c"), 4
	)
	var picture = TextureRect.new()
	picture.name = "Portrait_" + id
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture = Characters.portrait(id, close_up)
	picture.position = rect.position
	picture.size = rect.size
	picture.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if close_up
		else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture


func _header() -> void:
	_label(self, "COMPANHIA DO VALE  /  EST. 1948", Rect2(32, 22, 520, 24), 13, GOLD)
	_label(self, campaign.data().title, Rect2(32, 51, 680, 45), 31, CREAM, true)
	_label(
		self,
		(
			"JORNADA %02d / %02d • %s"
			% [campaign.day + 1, Content.DAYS.size(), Difficulty.profile(campaign.difficulty).name]
		),
		Rect2(725, 30, 226, 24),
		11,
		MUTED
	)
	_label(self, campaign.data().place, Rect2(725, 58, 210, 30), 19, CREAM)
	_panel(self, Rect2(960, 24, 177, 65), PANEL, 12)
	_label(self, "CAIXA", Rect2(976, 32, 140, 20), 11, MUTED)
	_label(self, "C$ %d" % campaign.cash, Rect2(976, 51, 140, 28), 22, GOLD)
	_panel(self, Rect2(1150, 24, 159, 65), PANEL, 12)
	_label(self, "CONFIANÇA", Rect2(1166, 32, 128, 20), 11, MUTED)
	_label(self, "%d / 100" % campaign.trust, Rect2(1166, 51, 128, 28), 22, TEAL)
	_button(self, "II", Rect2(1323, 24, 85, 65), context.callback("pause")).tooltip_text = "Pausar / opções (Esc)"


func _campaign_strip(y: float) -> void:
	var names = Content.DAYS.map(func(day): return day.short_name)
	for i in range(Content.DAYS.size()):
		var x = 56 + i * 269
		var panel = _panel(
			self, Rect2(x, y, 252, 62), Color("355248") if i == campaign.day else PANEL, 12
		)
		_label(
			panel, "%02d" % (i + 1), Rect2(16, 16, 42, 32), 20, GOLD if i <= campaign.day else MUTED
		)
		_label(panel, names[i], Rect2(63, 18, 179, 30), 17, CREAM if i <= campaign.day else MUTED)
