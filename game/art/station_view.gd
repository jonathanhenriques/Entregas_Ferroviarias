@tool
extends Control

## Ilustração vetorial própria: a mesma paleta da oficina, sem texto estrangeiro.
var animated: bool = true
var time: float = 0.0
var tint: Color = Color.WHITE


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if animated:
		time += delta
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, size / Vector2(1000, 900))
	draw_rect(Rect2(0, 0, 1000, 900), Color("193531"))
	for r in [170, 140, 112]:
		draw_circle(Vector2(739, 213), r, Color(0.89, 0.68, 0.37, 0.045))
	draw_circle(Vector2(739, 213), 85, Color("d7af6e"))
	_poly(
		[
			[0, 435],
			[130, 360],
			[253, 409],
			[434, 290],
			[650, 367],
			[823, 290],
			[1000, 335],
			[1000, 900],
			[0, 900]
		],
		Color("35574a")
	)
	_poly(
		[
			[0, 551],
			[162, 451],
			[315, 478],
			[465, 396],
			[686, 480],
			[850, 388],
			[1000, 455],
			[1000, 900],
			[0, 900]
		],
		Color("496752")
	)
	_poly(
		[
			[0, 638],
			[214, 536],
			[358, 564],
			[621, 489],
			[838, 558],
			[1000, 522],
			[1000, 900],
			[0, 900]
		],
		Color("304d3e")
	)
	for i in range(6):
		var x = 35 + i * 178
		_tree(Vector2(x, 580 + (i % 3) * 18), 36 + (i % 2) * 17)
	draw_rect(Rect2(0, 679, 1000, 221), Color("aa936d"))
	_poly([[0, 708], [1000, 679], [1000, 727], [0, 767]], Color("c2ab80"))
	# Estação, telhado e plataforma.
	draw_rect(Rect2(386, 408, 429, 243), Color("c49a63"))
	draw_rect(Rect2(386, 604, 429, 47), Color("92724e"))
	for y in range(430, 612, 20):
		draw_line(Vector2(388, y), Vector2(813, y), Color("aa8055"), 2, true)
	_poly([[344, 419], [600, 278], [854, 419]], Color("182e2d"))
	_poly([[365, 412], [600, 287], [835, 412]], Color("38504a"))
	for y in range(326, 403, 18):
		var offset = (y - 287) * 1.85
		draw_line(Vector2(600 - offset, y), Vector2(600 + offset, y), Color("496055"), 2, true)
	draw_rect(Rect2(717, 299, 25, 59), Color("ab895d"))
	draw_rect(Rect2(711, 295, 37, 9), Color("d2b887"))
	_box(Rect2(457, 431, 289, 48), Color("ead9b8"), 6)
	var font = ThemeDB.fallback_font
	draw_string(
		font,
		Vector2(479, 459),
		"COMPANHIA DO VALE",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		19,
		Color("30443b")
	)
	_window(Rect2(418, 502, 61, 79))
	_window(Rect2(649, 502, 61, 79))
	_window(Rect2(735, 502, 52, 79))
	draw_rect(Rect2(523, 507, 82, 145), Color("4a5740"))
	draw_rect(Rect2(532, 516, 64, 66), Color("d7bd7b"))
	draw_line(Vector2(563, 516), Vector2(563, 582), Color("5a674b"), 5, true)
	draw_circle(Vector2(587, 612), 4, Color("e2b86b"))
	_box(Rect2(340, 650, 514, 21), Color("d4c399"), 3)
	_box(Rect2(320, 671, 561, 13), Color("887856"), 2)
	for x in [388, 807]:
		draw_line(Vector2(x, 616), Vector2(x, 675), Color("554c36"), 8, true)
	# Vagão e locomotiva: uma composição à espera do próximo turno.
	_box(Rect2(107, 606, 175, 61), Color("8cb7a2"), 8)
	for x in [118, 162, 206, 250]:
		draw_line(Vector2(x, 613), Vector2(x, 659), Color("496d5b"), 2, true)
	_box(Rect2(292, 592, 143, 75), Color("2c4540"), 13)
	_box(Rect2(386, 540, 90, 127), Color("d4a562"), 5)
	_box(Rect2(396, 553, 70, 43), Color("203934"), 4)
	draw_rect(Rect2(379, 530, 105, 13), Color("304b41"))
	draw_rect(Rect2(309, 557, 25, 47), Color("243b34"))
	draw_rect(Rect2(302, 550, 39, 10), Color("cfb47a"))
	draw_circle(Vector2(291, 626), 10, Color("eacb83"))
	draw_rect(Rect2(286, 656, 196, 17), Color("243b34"))
	for x in [129, 253, 319, 369, 433]:
		draw_circle(Vector2(x, 675), 16, Color("243b34"))
		draw_circle(Vector2(x, 675), 9, Color("a7a087"))
		draw_circle(Vector2(x, 675), 4, Color("243b34"))
	draw_line(Vector2(319, 676), Vector2(434, 676), Color("d2ba83"), 5, true)
	for i in range(5):
		var phase = fmod(time * 0.18 + i * 0.2, 1.0)
		var steam = Vector2(320 + phase * 75, 546 - phase * 120)
		draw_circle(steam, 9 + phase * 19, Color(0.9, 0.86, 0.71, (1.0 - phase) * 0.28))
	# Trilhos diagonais no primeiro plano.
	for x in range(-40, 1120, 56):
		draw_line(Vector2(x, 794), Vector2(x + 45, 840), Color("5b6048"), 11, true)
	for offset in [0, 24]:
		draw_line(
			Vector2(-30, 817 + offset), Vector2(1030, 725 + offset), Color("263e35"), 10, true
		)
		draw_line(Vector2(-30, 814 + offset), Vector2(1030, 722 + offset), Color("d2ccb0"), 3, true)
	for i in range(3):
		var x = 411 + i * 45 + sin(time * 0.2 + i) * 10
		var p = Vector2(x, 212 + i * 18)
		draw_polyline(
			PackedVector2Array([p + Vector2(-9, 2), p, p + Vector2(9, 2)]), Color("6d8a6a"), 2, true
		)
	draw_string(
		font,
		Vector2(648, 868),
		"O VALE VOLTA A SE ENCONTRAR",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color("f1deba")
	)
	draw_set_transform(Vector2.ZERO)


func _poly(points: Array, color: Color) -> void:
	var polygon = PackedVector2Array()
	for point in points:
		polygon.append(Vector2(point[0], point[1]))
	draw_colored_polygon(polygon, color)


func _box(rect: Rect2, color: Color, radius: int) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)


func _tree(p: Vector2, radius: float) -> void:
	draw_line(p, p + Vector2(0, 78), Color("263f32"), 9, true)
	draw_circle(p, radius, Color("294735"))
	draw_circle(p + Vector2(19, 14), radius * 0.75, Color("294735"))
	draw_circle(p + Vector2(-21, 21), radius * 0.80, Color("3c5b40"))


func _window(rect: Rect2) -> void:
	draw_rect(rect.grow(5), Color("695c3d"))
	draw_rect(rect, Color("e0c689"))
	draw_line(
		Vector2(rect.get_center().x, rect.position.y),
		Vector2(rect.get_center().x, rect.end.y),
		Color("7b724a"),
		5,
		true
	)
	draw_line(
		Vector2(rect.position.x, rect.get_center().y),
		Vector2(rect.end.x, rect.get_center().y),
		Color("7b724a"),
		5,
		true
	)
