@tool
extends "res://game/ui/base_view.gd"

const Settings = preload("res://game/settings/settings_store.gd")


func build(value: ViewContext) -> void:
	configure(value, true)
	_panel(self, Rect2(166, 64, 1108, 772), PANEL, 20)
	_label(self, "AJUSTE A ESTAÇÃO AO SEU RITMO", Rect2(212, 99, 1016, 26), 13, GOLD)
	_label(self, "Configurações", Rect2(210, 144, 1016, 55), 36, CREAM, true)
	_label(self, "VÍDEO E CONFORTO", Rect2(214, 218, 474, 26), 13, TEAL)
	_label(self, "Modo de exibição", Rect2(214, 262, 470, 26), 18, CREAM)
	var mode = _option(
		self,
		["Janela", "Tela cheia"],
		1 if settings.fullscreen else 0,
		Rect2(212, 304, 456, 44),
		_set_display_mode
	)
	mode.name = "DisplayMode"
	mode.disabled = Engine.is_embedded_in_editor()
	_label(self, "Resolução da janela", Rect2(214, 369, 470, 26), 18, CREAM)
	var names: Array = []
	for resolution in Settings.RESOLUTIONS:
		names.append("%d × %d" % [resolution.x, resolution.y])
	var resolution_choice = _option(
		self, names, settings.resolution, Rect2(212, 411, 456, 44), _set_resolution
	)
	resolution_choice.name = "WindowResolution"
	resolution_choice.disabled = settings.fullscreen or Engine.is_embedded_in_editor()
	_label(
		self,
		(
			"O editor controla esta janela.\nPara testar vídeo, desative “Incorporar jogo”\nou abra JOGAR.cmd."
			if Engine.is_embedded_in_editor()
			else "Em tela cheia, usamos a resolução do monitor.\nJanelas grandes se ajustam à área disponível."
		),
		Rect2(214, 470, 456, 51),
		13,
		MUTED
	)
	_check(self, "Sincronização vertical", settings.vsync, Rect2(211, 531, 459, 42), _set_vsync).name = "VSync"
	_check(self, "Reduzir movimento de fundo", settings.reduced_motion, Rect2(211, 580, 459, 42), _set_reduced_motion).name = "ReducedMotion"
	_label(self, "Velocidade das viagens", Rect2(214, 643, 456, 26), 16, CREAM)
	_option(self, ["Normal · 1×", "Rápida · 2×"], 1 if settings.speed == 2 else 0, Rect2(212, 680, 456, 40), _set_speed).name = "TravelSpeed"
	_label(self, "ÁUDIO", Rect2(758, 218, 434, 26), 13, TEAL)
	_volume_control(self, "Master", "Volume geral", 262)
	_volume_control(self, "Music", "Música", 357)
	_volume_control(self, "SFX", "Efeitos", 452)
	_volume_control(self, "Ambience", "Ambiente da estação", 547)
	_check(self, "Silenciar todo o áudio", settings.muted, Rect2(754, 640, 434, 42), _set_mute).name = "MuteAudio"
	_button(self, "Testar efeitos", Rect2(756, 691, 434, 39), context.callback("sound", ["depart"]))
	_button(self, "Restaurar padrões", Rect2(212, 760, 269, 46), _restore_defaults)
	_label(self, "As alterações são salvas automaticamente.", Rect2(508, 772, 466, 26), 13, MUTED)
	_button(self, "Voltar  →", Rect2(1000, 760, 190, 46), context.callback("leave_settings"), true)


func _volume_control(parent: Node, bus: String, title: String, y: float) -> void:
	var value_label = _label(
		parent,
		"%s  ·  %d%%" % [title, int(float(settings.volumes[bus]) * 100)],
		Rect2(758, y, 428, 26),
		18,
		CREAM
	)
	var slider = HSlider.new()
	slider.name = bus + "Volume"
	slider.position = Vector2(758, y + 38)
	slider.size = Vector2(428, 32)
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = float(settings.volumes[bus]) * 100
	slider.add_theme_stylebox_override("slider", _style(Color("385348"), 5))
	slider.add_theme_stylebox_override("grabber_area", _style(GOLD, 5))
	slider.add_theme_stylebox_override("grabber_area_highlight", _style(GOLD.lightened(0.12), 5))
	slider.value_changed.connect(_set_volume.bind(bus, title, value_label))
	slider.drag_ended.connect(_preview_volume)
	parent.add_child(slider)


func _commit(video: bool = false, refresh: bool = false) -> void:
	context.invoke("apply_settings", [video])
	context.invoke("save_settings")
	if refresh:
		context.invoke("settings")


func _set_display_mode(index: int) -> void:
	settings.fullscreen = index == 1
	# O popup nativo precisa encerrar seu evento antes de trocar a janela/tela.
	call_deferred("_commit", true, true)


func _set_resolution(index: int) -> void:
	settings.resolution = index
	call_deferred("_commit", true)


func _set_vsync(value: bool) -> void:
	settings.vsync = value
	_commit(true)


func _set_reduced_motion(value: bool) -> void:
	settings.reduced_motion = value
	_commit()


func _set_speed(index: int) -> void:
	settings.speed = 2.0 if index == 1 else 1.0
	_commit()


func _set_mute(value: bool) -> void:
	settings.muted = value
	_commit()


func _restore_defaults() -> void:
	settings.defaults()
	_commit(true, true)


func _set_volume(value: float, bus: String, title: String, label: Label) -> void:
	settings.volumes[bus] = value / 100.0
	label.text = "%s  ·  %d%%" % [title, int(value)]
	context.invoke("apply_settings")
	context.invoke("defer_settings_save")


func _preview_volume(changed: bool) -> void:
	if changed:
		context.invoke("sound", ["good"])
