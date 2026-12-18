extends RefCounted

const INK = Color("142626")
const PANEL = Color("1d3331")
const CREAM = Color("f2ead9")
const MUTED = Color("a8bdb2")
const GOLD = Color("e8b86b")
const TEAL = Color("86cbb9")
const PAPER_INK = Color("31433d")
var title_font: SystemFont
var play_sound: Callable


func _init(audio_callback: Callable) -> void:
	play_sound = audio_callback
	title_font = SystemFont.new()
	title_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])


func _style(bg: Color, radius: int = 12, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0 else 0)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _panel(parent: Node, rect: Rect2, color: Color = PANEL, radius: int = 16) -> Panel:
	var panel = Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _style(color, radius))
	parent.add_child(panel)
	return panel


func _label(
	parent: Node,
	text_value: String,
	rect: Rect2,
	font_size: int = 18,
	color: Color = CREAM,
	serif: bool = false
) -> Label:
	var label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text_value
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if serif:
		label.add_theme_font_override("font", title_font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(
	parent: Node,
	text_value: String,
	rect: Rect2,
	callback: Callable,
	primary: bool = false,
	disabled: bool = false
) -> Button:
	var button = Button.new()
	button.text = text_value
	button.position = rect.position
	button.size = rect.size
	button.disabled = disabled
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", INK if primary else CREAM)
	button.add_theme_color_override("font_hover_color", INK if primary else CREAM)
	button.add_theme_color_override("font_pressed_color", INK if primary else CREAM)
	button.add_theme_color_override("font_disabled_color", Color("81938a"))
	button.add_theme_stylebox_override("normal", _style(GOLD if primary else Color("29453f"), 10))
	button.add_theme_stylebox_override(
		"hover", _style(GOLD.lightened(0.13) if primary else Color("35594f"), 10)
	)
	button.add_theme_stylebox_override(
		"pressed", _style(GOLD.darkened(0.1) if primary else Color("213d35"), 10)
	)
	button.add_theme_stylebox_override("disabled", _style(Color("2a3b35"), 10, Color("3b4c42")))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, 10, TEAL))
	button.pressed.connect(
		func():
			play_sound.call("click")
			if callback.is_valid():
				callback.call()
	)
	button.mouse_entered.connect(
		func():
			if not button.disabled:
				play_sound.call("hover")
	)
	parent.add_child(button)
	return button


func _option(
	parent: Node, values: Array, selected: int, rect: Rect2, callback: Callable
) -> OptionButton:
	var option = OptionButton.new()
	option.position = rect.position
	option.size = rect.size
	option.add_theme_font_size_override("font_size", 17)
	option.add_theme_stylebox_override("normal", _style(Color("29453f"), 10))
	option.add_theme_stylebox_override("hover", _style(Color("35594f"), 10))
	option.add_theme_stylebox_override("pressed", _style(Color("213d35"), 10))
	option.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, 10, TEAL))
	for value in values:
		option.add_item(value)
	option.select(selected)
	option.item_selected.connect(callback)
	parent.add_child(option)
	return option


func _check(
	parent: Node, caption: String, value: bool, rect: Rect2, callback: Callable
) -> CheckButton:
	var check = CheckButton.new()
	check.position = rect.position
	check.size = rect.size
	check.text = caption
	check.add_theme_font_size_override("font_size", 16)
	check.button_pressed = value
	check.toggled.connect(callback)
	parent.add_child(check)
	return check
