@tool
extends "res://game/ui/base_view.gd"

var chosen_mode: String = "easy"
var seed_input: SpinBox
var mode_buttons: Array = []
var mode_panels: Array = []


func build(value: ViewContext) -> void:
	configure(value)
	mode_buttons.clear()
	mode_panels.clear()
	chosen_mode = context.setup_mode
	_label(self, "UMA NOVA VIAGEM", Rect2(56, 46, 1020, 27), 13, GOLD)
	_label(self, "Escolha seu ritmo.", Rect2(54, 95, 1050, 66), 45, CREAM, true)
	_label(
		self,
		"As cinco jornadas têm o mesmo começo e desfecho. A estação ganha mais tarefas conforme você aprende.",
		Rect2(56, 178, 1180, 55),
		20,
		MUTED
	)
	if context.can_continue:
		_label(
			self,
			"Começar substitui o progresso salvo. Seus recordes serão mantidos.",
			Rect2(56, 233, 1180, 21),
			13,
			GOLD
		)
	for i in range(Difficulty.MODES.size()):
		var mode: String = Difficulty.MODES[i]
		var profile: Dictionary = Difficulty.profile(mode)
		var x = 56 + i * 450
		var panel = _panel(self, Rect2(x, 261, 428, 350), PANEL)
		mode_panels.append(panel)
		_label(self, profile.name, Rect2(x + 26, 288, 376, 45), 32, CREAM, true)
		_label(self, profile.description, Rect2(x + 26, 353, 376, 134), 18, MUTED)
		var best: Dictionary = context.records.best(mode)
		_label(
			self,
			"Recorde: %d/15 estrelas • %d finais" % [best.stars, best.completed],
			Rect2(x + 26, 499, 376, 24),
			15,
			GOLD
		)
		var button = _button(
			self, "", Rect2(x + 26, 547, 376, 43), _choose.bind(mode), mode == chosen_mode
		)
		button.name = "Mode_" + mode
		mode_buttons.append(button)
	_update_modes()
	_panel(self, Rect2(56, 637, 1328, 125), PANEL)
	_label(self, "CÓDIGO DA VIAGEM", Rect2(80, 655, 480, 21), 12, GOLD)
	_label(
		self,
		"Novas rotas a cada partida. Guarde o código para repetir o desafio.",
		Rect2(80, 691, 823, 48),
		18,
		CREAM
	)
	seed_input = SpinBox.new()
	seed_input.name = "JourneySeed"
	seed_input.min_value = 1
	seed_input.max_value = 999999
	seed_input.step = 1
	seed_input.value = context.setup_seed
	seed_input.position = Vector2(988, 674)
	seed_input.size = Vector2(179, 48)
	seed_input.add_theme_font_size_override("font_size", 21)
	add_child(seed_input)
	_button(self, "Sortear", Rect2(1184, 674, 172, 48), _random_seed)
	_button(self, "Voltar", Rect2(56, 805, 256, 55), context.callback("menu"))
	_button(self, "Começar viagem  →", Rect2(1018, 805, 366, 55), _start, true)


func _choose(mode: String) -> void:
	chosen_mode = mode
	_update_modes()


func _update_modes() -> void:
	for i in range(mode_buttons.size()):
		var selected = Difficulty.MODES[i] == chosen_mode
		mode_buttons[i].text = (
			"✓ Selecionado"
			if selected
			else "Escolher " + Difficulty.profile(Difficulty.MODES[i]).name
		)
		var button: Button = mode_buttons[i]
		button.add_theme_stylebox_override(
			"normal", _style(GOLD if selected else Color("29453f"), 10)
		)
		button.add_theme_stylebox_override(
			"hover", _style(GOLD.lightened(0.13) if selected else Color("35594f"), 10)
		)
		button.add_theme_stylebox_override(
			"pressed", _style(GOLD.darkened(0.1) if selected else Color("213d35"), 10)
		)
		for key in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(key, INK if selected else CREAM)
		mode_panels[i].add_theme_stylebox_override(
			"panel",
			_style(
				Color("29483e") if selected else PANEL, 16, GOLD if selected else Color.TRANSPARENT
			)
		)


func _random_seed() -> void:
	seed_input.value = randi_range(1, 999999)


func _start() -> void:
	seed_input.apply()
	context.invoke("start_campaign", [chosen_mode, int(seed_input.value)])
