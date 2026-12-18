@tool
extends Button

## A balança é uma ferramenta do balcão: o resultado só aparece após a pesagem.
## Sua própria área é o botão, portanto mouse, teclado e foco usam a mesma ação.
signal weigh_requested

const INK = Color("263c35")
const CREAM = Color("f2ead9")
const TEAL = Color("86cbb9")
const GOLD = Color("e8b86b")
var parcel: Dictionary = {}
var confirmed: bool = false
var compact: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size", 11 if compact else 16)
	add_theme_color_override("font_color", CREAM)
	add_theme_color_override("font_hover_color", CREAM)
	add_theme_color_override("font_pressed_color", CREAM)
	add_theme_color_override("font_disabled_color", TEAL)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("2e4b42") if state == "hover" else INK
		if state == "focus":
			style.bg_color = Color.TRANSPARENT
		style.border_color = TEAL if state == "focus" else Color("8a9e8d")
		style.set_border_width_all(2 if state == "focus" else 1)
		style.set_corner_radius_all(12)
		style.content_margin_top = 40 if compact else 128
		style.content_margin_bottom = 4 if compact else 12
		style.content_margin_left = 10
		style.content_margin_right = 10
		add_theme_stylebox_override(state, style)
	pressed.connect(_request_weigh)
	_refresh_state()


func configure(package: Dictionary, weighed: bool) -> void:
	parcel = package.duplicate()
	confirmed = weighed and not parcel.is_empty()
	_refresh_state()


func _refresh_state() -> void:
	disabled = parcel.is_empty() or confirmed
	if parcel.is_empty():
		text = "Balança livre"
		tooltip_text = "O prato está vazio. Aguarde a próxima encomenda."
	elif confirmed:
		text = "Conferido" if compact else "Peso conferido · pode continuar"
		tooltip_text = (
			"Peso real: %d kg. Declarado pelo cliente: %d kg. O frete usa o peso real."
			% [int(parcel.weight), int(parcel.get("declared_weight", parcel.weight))]
		)
	else:
		text = "Pesar encomenda"
		tooltip_text = "Clique na balança ou pressione Enter para conferir o peso real."
	queue_redraw()


func _request_weigh() -> void:
	if not confirmed and not parcel.is_empty():
		weigh_requested.emit()


func _draw() -> void:
	var font = get_theme_default_font()
	if compact:
		draw_string(font, Vector2(14, 16), "PESO REAL", HORIZONTAL_ALIGNMENT_LEFT, 115, 10, TEAL)
		draw_string(
			font,
			Vector2(14, 40),
			"%d,0 kg" % int(parcel.get("weight", 0)),
			HORIZONTAL_ALIGNMENT_LEFT,
			115,
			24,
			CREAM
		)
		if (
			int(parcel.get("declared_weight", parcel.get("weight", 0)))
			!= int(parcel.get("weight", 0))
		):
			draw_circle(Vector2(125, 30), 4, GOLD)
		return
	# Prato, coluna e base preservam a leitura da ferramenta mesmo sem uma legenda.
	draw_style_box(_shape(Color("aebcad"), 5), Rect2(24, 91, 149, 12))
	draw_rect(Rect2(88, 103, 20, 14), Color("7b8f7c"))
	draw_style_box(_shape(Color("647b6c"), 6), Rect2(42, 115, 112, 9))
	if not parcel.is_empty():
		var top = 43.0 if confirmed else 35.0
		draw_style_box(_shape(Color("bc8a54"), 4), Rect2(53, top, 92, 47))
		draw_rect(Rect2(92, top, 14, 47), Color("ddbc83"))
		draw_line(Vector2(53, top + 15), Vector2(145, top + 15), Color("95663d"), 2)
		draw_style_box(_shape(CREAM, 2), Rect2(62, top + 25, 22, 13))
		draw_line(Vector2(66, top + 29), Vector2(79, top + 29), INK, 1)
		draw_line(Vector2(66, top + 33), Vector2(75, top + 33), INK, 1)
	draw_string(
		font, Vector2(195, 27), "BALANÇA · PESO REAL", HORIZONTAL_ALIGNMENT_LEFT, 232, 12, TEAL
	)
	var reading = "%d,0 kg" % int(parcel.weight) if confirmed else "— kg"
	if parcel.is_empty():
		reading = "0,0 kg"
	draw_string(font, Vector2(193, 66), reading, HORIZONTAL_ALIGNMENT_LEFT, 232, 32, CREAM)
	var state = "Prato vazio" if parcel.is_empty() else "Aguardando pesagem"
	var detail = "Receba a próxima encomenda."
	var detail_color = Color("b6c6b8")
	if not parcel.is_empty():
		var declared = int(parcel.get("declared_weight", parcel.weight))
		state = "CONFERIDO" if confirmed else "Aguardando pesagem"
		detail = "Declarado pelo cliente: %d kg" % declared
		if confirmed:
			var difference = int(parcel.weight) - declared
			detail = "Declarado e real conferem."
			if difference != 0:
				detail = "Declarado: %d kg · diferença: %+d kg" % [declared, difference]
				detail_color = GOLD
	draw_string(
		font,
		Vector2(195, 87),
		state,
		HORIZONTAL_ALIGNMENT_LEFT,
		232,
		12,
		TEAL if confirmed else GOLD
	)
	draw_string(font, Vector2(24, 121), detail, HORIZONTAL_ALIGNMENT_RIGHT, 398, 12, detail_color)
	draw_line(Vector2(16, 132), Vector2(size.x - 16, 132), Color("526a5b"), 1)


func _shape(color: Color, radius: int) -> StyleBoxFlat:
	var shape = StyleBoxFlat.new()
	shape.bg_color = color
	shape.set_corner_radius_all(radius)
	return shape
