@tool
extends Control

signal changed
signal clicked
const Puzzle = preload("res://game/railway/track_puzzle.gd")
var puzzle: Puzzle
var route: Dictionary = {}
var cell_size: float = 72.0
var origin = Vector2.ZERO
var selected = Vector2i(-1, -1)
var hinted = Vector2i(-1, -1)
var hint_time: float = 0.0
var interactive: bool = true
var train_progress: float = -1.0
var train_color = Color("e8b86b")
var travel_points = PackedVector2Array()
var travel_lengths = PackedFloat32Array()
var travel_length: float = 0.0
var pulse: float = 0.0
var hovered = Vector2i(-1, -1)
var reduced_motion: bool = false
var planning_mode: bool = false:
	set(value):
		planning_mode = value
		_update_tooltip()
		queue_redraw()
var planning_tool: String = "straight":
	set(value):
		planning_tool = value
		queue_redraw()
var planning_rotation: int = 1:
	set(value):
		planning_rotation = posmod(value, 4)
		queue_redraw()


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_update_tooltip()
	mouse_exited.connect(_clear_hover)


func _update_tooltip() -> void:
	tooltip_text = (
		"Clique esquerdo: colocar a peça escolhida • Clique direito: girar a peça no mapa\nSetas: selecionar • Espaço: colocar • Q / E: girar • Preserve as células PARQUE"
		if planning_mode
		else "Clique: limpar obstrução ou girar • Clique direito: giro inverso\nSetas: selecionar peça • Espaço: limpar • Q / E: girar • Ctrl+Z: desfazer"
	)


func set_puzzle(value: Puzzle) -> void:
	puzzle = value
	selected = puzzle.start
	refresh()


func refresh() -> void:
	if puzzle == null:
		return
	cell_size = minf(82.0, minf((size.x - 154.0) / puzzle.width, (size.y - 52.0) / puzzle.height))
	origin = (size - Vector2(puzzle.width, puzzle.height) * cell_size) * 0.5
	route = puzzle.trace()
	_build_travel()
	queue_redraw()


func _process(delta: float) -> void:
	if not reduced_motion:
		pulse += delta
		if puzzle != null and puzzle.environment.get("id", "") == "rain" and not planning_mode:
			queue_redraw()
	if hint_time > 0:
		hint_time -= delta
		queue_redraw()
	if train_progress >= 0:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not interactive or puzzle == null:
		return
	if event is InputEventMouseMotion:
		var cell = Vector2i((event.position - origin) / cell_size)
		hovered = (
			cell
			if event.position.x >= origin.x and event.position.y >= origin.y and puzzle.inside(cell)
			else Vector2i(-1, -1)
		)
		queue_redraw()
	if (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	):
		grab_focus()
		var cell = Vector2i((event.position - origin) / cell_size)
		if event.position.x < origin.x or event.position.y < origin.y:
			return
		if puzzle.inside(cell):
			selected = cell
			if (
				planning_mode
				and event.button_index == MOUSE_BUTTON_LEFT
				and puzzle.has_method("place_track")
			):
				_notify_change(puzzle.call("place_track", cell, planning_tool, planning_rotation))
			else:
				_turn_or_clear(cell, -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1)
			queue_redraw()
		accept_event()
	if event is InputEventKey and event.pressed and not event.echo:
		var direction = Vector2i.ZERO
		match event.keycode:
			KEY_LEFT:
				direction = Vector2i.LEFT
			KEY_RIGHT:
				direction = Vector2i.RIGHT
			KEY_UP:
				direction = Vector2i.UP
			KEY_DOWN:
				direction = Vector2i.DOWN
			KEY_Q, KEY_E:
				_notify_change(puzzle.rotate(selected, -1 if event.keycode == KEY_Q else 1))
				accept_event()
			KEY_SPACE:
				if planning_mode and puzzle.has_method("place_track"):
					_notify_change(
						puzzle.call("place_track", selected, planning_tool, planning_rotation)
					)
				else:
					_notify_change(puzzle.clear_debris(selected))
				accept_event()
		if direction != Vector2i.ZERO:
			selected.x = clampi(selected.x + direction.x, 0, puzzle.width - 1)
			selected.y = clampi(selected.y + direction.y, 0, puzzle.height - 1)
			queue_redraw()
			accept_event()


func _clear_hover() -> void:
	hovered = Vector2i(-1, -1)
	queue_redraw()


func _turn_or_clear(cell: Vector2i, direction: int) -> void:
	if not puzzle.tiles[puzzle.index(cell)].debris.is_empty():
		_notify_change(puzzle.clear_debris(cell))
	else:
		_notify_change(puzzle.rotate(cell, direction))


func _notify_change(success: bool) -> void:
	if success:
		refresh()
		changed.emit()
		clicked.emit()


func show_hint(cell: Vector2i) -> void:
	hinted = cell
	hint_time = 2.5
	selected = cell
	refresh()


func _tile_points(tile: Dictionary, center: Vector2) -> PackedVector2Array:
	var ports: Array = puzzle._ports(tile)
	var points = PackedVector2Array()
	if ports.is_empty():
		return points
	var a = center + Vector2(puzzle.DIRS[ports[0]]) * cell_size * 0.5
	var b = center + Vector2(puzzle.DIRS[ports[1]]) * cell_size * 0.5
	for i in range(17):
		var t = float(i) / 16.0
		points.append(
			(
				a.lerp(b, t)
				if tile.kind == "straight"
				else (1.0 - t) * (1.0 - t) * a + 2.0 * (1.0 - t) * t * center + t * t * b
			)
		)
	return points


func _build_travel() -> void:
	travel_points.clear()
	travel_lengths.clear()
	travel_length = 0.0
	var incoming = 3
	for cell in route.get("path", []):
		var tile: Dictionary = puzzle.tiles[puzzle.index(cell)]
		var points = _tile_points(tile, center_of(cell))
		var ports: Array = puzzle._ports(tile)
		if ports[0] != incoming:
			points.reverse()
		for point in points:
			if not travel_points.is_empty():
				travel_length += travel_points[-1].distance_to(point)
			travel_points.append(point)
			travel_lengths.append(travel_length)
		var outgoing: int = ports[1] if ports[0] == incoming else ports[0]
		incoming = (outgoing + 2) % 4


func center_of(cell: Vector2i) -> Vector2:
	return origin + (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


func _draw() -> void:
	if puzzle == null:
		return
	var palette = _palette()
	draw_style_box(_box(palette.background, 18), Rect2(Vector2.ZERO, size))
	# Contornos cartográficos e pequenos bosques dão textura ao tabuleiro.
	for i in range(7):
		draw_arc(
			Vector2(size.x * 0.82, size.y * 0.23),
			72 + i * 18,
			0.0,
			TAU,
			80,
			Color(0.55, 0.7, 0.6, 0.035),
			1.0,
			true
		)
	for y in range(puzzle.height):
		for x in range(puzzle.width):
			var cell = Vector2i(x, y)
			var tile: Dictionary = puzzle.tiles[puzzle.index(cell)]
			var rect = Rect2(
				origin + Vector2(cell) * cell_size + Vector2(2, 2), Vector2.ONE * (cell_size - 4)
			)
			var active = route.path.has(cell)
			var base: Color = (
				palette.ground if (x + y) % 2 == 0 else palette.ground.lightened(0.025)
			)
			if tile.river:
				base = palette.water
			if planning_mode and tile.get("protected", false):
				base = Color("a9ba8a")
			if active:
				base = base.lightened(0.08)
			draw_style_box(_box(base, 6), rect)
			if tile.river:
				for wave in range(3):
					var yy = rect.position.y + 15 + wave * cell_size * 0.24
					draw_line(
						Vector2(rect.position.x + 9, yy),
						Vector2(rect.end.x - 9, yy - 4),
						Color(0.58, 0.83, 0.88, 0.2),
						2.0,
						true
					)
			if tile.kind == "empty":
				if planning_mode and tile.get("protected", false):
					_draw_protected_park(center_of(cell), rect)
				elif planning_mode:
					_draw_map_landmark(center_of(cell), x, y)
				elif (x * 3 + y) % 3 == 0:
					_tree(center_of(cell) + Vector2(-9, -3), 11)
					_tree(center_of(cell) + Vector2(12, 9), 8)
				else:
					draw_circle(center_of(cell), 2, Color(0.68, 0.78, 0.55, 0.16))
			if tile.bridge:
				draw_style_box(
					_box(Color("a98c68"), 3),
					Rect2(center_of(cell) - Vector2(cell_size / 2, 15), Vector2(cell_size, 30))
				)
			var points = _tile_points(tile, center_of(cell))
			if points.size() > 1:
				var cleared = (
					not puzzle.initial_debris[puzzle.index(cell)].is_empty()
					and tile.debris.is_empty()
				)
				_draw_track(points, active, not tile.debris.is_empty(), cleared)
				if not planning_mode and not active:
					_draw_grass(center_of(cell), x, y, not tile.debris.is_empty())
			if not planning_mode and not tile.debris.is_empty():
				_draw_debris(center_of(cell), tile.debris)
			if (
				planning_mode
				and (
					cell == hovered
					or (not puzzle.inside(hovered) and cell == selected and has_focus())
				)
			):
				_draw_planning_ghost(cell, rect)
			if tile.locked:
				_draw_lock(rect.end - Vector2(12, 12))
			if puzzle.checkpoints.has(cell):
				var flag = rect.position + Vector2(12, 10)
				draw_line(flag, flag + Vector2(0, 20), Color("f0dcc0"), 2, true)
				draw_colored_polygon(
					PackedVector2Array([flag, flag + Vector2(15, 5), flag + Vector2(0, 10)]),
					Color("e8b86b")
				)
				if planning_mode:
					draw_string(
						ThemeDB.fallback_font,
						rect.position + Vector2(29, 18),
						"FEIRA" if puzzle.checkpoints.find(cell) == 0 else "ESCOLA",
						HORIZONTAL_ALIGNMENT_LEFT,
						-1,
						10,
						Color("514835")
					)
			if cell == hinted and hint_time > 0:
				draw_style_box(_box(Color(0.95, 0.75, 0.36, 0.18), 6, Color("edc57b")), rect)
			elif cell == selected and has_focus():
				draw_style_box(_box(Color.TRANSPARENT, 6, Color("85c9bc")), rect)
			elif cell == hovered:
				draw_style_box(
					_box(Color(1, 0.9, 0.6, 0.04), 6, Color(0.94, 0.79, 0.5, 0.65)), rect
				)
	if not planning_mode and puzzle.environment.get("id", "") == "rain":
		_draw_rain()
	_draw_terminal(center_of(puzzle.start) + Vector2(-cell_size * 0.5 - 25, 0), false)
	_draw_terminal(center_of(puzzle.finish) + Vector2(cell_size * 0.5 + 25, 0), true)
	var font = ThemeDB.fallback_font
	draw_string(
		font,
		Vector2(16, size.y - 15),
		"ESTAÇÃO" if planning_mode else "SAÍDA",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		palette.ink
	)
	draw_string(
		font,
		Vector2(size.x - 83, size.y - 15),
		"HOSPITAL" if planning_mode else "CHEGADA",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		palette.ink
	)
	var environment_name = (
		"MAPA DE PROPOSTA" if planning_mode else str(puzzle.environment.get("name", ""))
	)
	if not environment_name.is_empty():
		draw_string(
			font,
			Vector2(16, 22),
			environment_name.to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			palette.ink
		)
	if train_progress >= 0 and travel_length > 0:
		_draw_train(train_progress)


func _planning_preview(cell: Vector2i) -> Dictionary:
	if not puzzle.inside(cell):
		return {}
	var tile: Dictionary = puzzle.tiles[puzzle.index(cell)]
	if (
		tile.locked
		or tile.get("protected", false)
		or planning_tool not in ["straight", "curve", "erase"]
	):
		return {}
	# A prévia só descreve a ferramenta: nenhuma edição chega ao modelo antes do clique.
	return {"kind": planning_tool, "rotation": planning_rotation}


func _draw_planning_ghost(cell: Vector2i, rect: Rect2) -> void:
	var preview = _planning_preview(cell)
	if preview.is_empty():
		return
	draw_style_box(_box(Color(0.97, 0.95, 0.7, 0.2), 6, Color("668b79")), rect)
	var center = center_of(cell)
	if preview.kind == "erase":
		draw_circle(center, cell_size * 0.2, Color(0.7, 0.28, 0.19, 0.13))
		draw_line(center + Vector2(-8, -8), center + Vector2(8, 8), Color("a35d46"), 3, true)
		draw_line(center + Vector2(-8, 8), center + Vector2(8, -8), Color("a35d46"), 3, true)
		return
	var points = _tile_points(preview, center)
	draw_polyline(points, Color(0.2, 0.45, 0.38, 0.22), 16, true)
	draw_polyline(points, Color(0.13, 0.38, 0.3, 0.8), 2.4, true)
	for endpoint in [points[0], points[-1]]:
		draw_circle(endpoint, 4.5, Color("f5e6af"))
		draw_circle(endpoint, 3.2, Color("447a65"), false, 1.5, true)


func _draw_protected_park(center: Vector2, rect: Rect2) -> void:
	var scale = minf(1.0, cell_size / 72.0)
	draw_style_box(_box(Color.TRANSPARENT, 6, Color(0.36, 0.5, 0.29, 0.5)), rect)
	_tree(center + Vector2(-10, -7) * scale, 11 * scale)
	_tree(center + Vector2(10, -1) * scale, 9 * scale)
	var font = ThemeDB.fallback_font
	var text = "PARQUE"
	var text_size = 10
	var width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	draw_string(
		font,
		center + Vector2(-width * 0.5, cell_size * 0.35),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		text_size,
		Color("3f5b39")
	)


func _draw_track(
	points: PackedVector2Array, active: bool, obstructed: bool = false, cleared: bool = false
) -> void:
	draw_polyline(points, Color("ab9875") if planning_mode else Color("223229"), 19, true)
	for i in range(1, points.size() - 1, 3):
		var tangent = (points[i + 1] - points[i - 1]).normalized()
		var normal = Vector2(-tangent.y, tangent.x)
		draw_line(
			points[i] - normal * 10,
			points[i] + normal * 10,
			Color("806744") if planning_mode else (Color("ac936d") if active else Color("756953")),
			4,
			true
		)
	var left = PackedVector2Array()
	var right = PackedVector2Array()
	for i in range(points.size()):
		var tangent = (points[mini(i + 1, points.size() - 1)] - points[maxi(0, i - 1)]).normalized()
		var normal = Vector2(-tangent.y, tangent.x)
		left.append(points[i] + normal * 5)
		right.append(points[i] - normal * 5)
	var color = Color("88d4bd") if active else Color("bc9274")
	if cleared:
		color = Color("c3d5cd") if not active else Color("9ce0ba")
	if obstructed:
		color = Color("906d51")
	if planning_mode:
		color = Color("437c72") if active else Color("514d42")
	draw_polyline(left, color, 2.5, true)
	draw_polyline(right, color, 2.5, true)


func _palette() -> Dictionary:
	if planning_mode:
		return {
			"background": Color("bca581"),
			"ground": Color("d7c8a1"),
			"water": Color("a3bdba"),
			"ink": Color("514835")
		}
	match puzzle.environment.get("id", "forest"):
		"rain":
			return {
				"background": Color("253c46"),
				"ground": Color("38525b"),
				"water": Color("3a697c"),
				"ink": Color("c0d4da")
			}
		"coast":
			return {
				"background": Color("274d50"),
				"ground": Color("696f58"),
				"water": Color("3e7d87"),
				"ink": Color("d1d7b7")
			}
		"harvest":
			return {
				"background": Color("514b32"),
				"ground": Color("6e7049"),
				"water": Color("4b7372"),
				"ink": Color("ded2a7")
			}
		"renewal":
			return {
				"background": Color("2c453b"),
				"ground": Color("46624b"),
				"water": Color("3d7879"),
				"ink": Color("c8dbc0")
			}
	return {
		"background": Color("273b38"),
		"ground": Color("314c43"),
		"water": Color("345d68"),
		"ink": Color("b4c9bc")
	}


func _draw_grass(center: Vector2, x: int, y: int, dense: bool) -> void:
	if not dense and (x + y * 2) % 3 != 0:
		return
	var p = center + Vector2(-cell_size * 0.27, cell_size * 0.24)
	var color = (
		Color("92a665") if puzzle.environment.get("id", "") == "harvest" else Color("65865b")
	)
	for blade in range(3 if dense else 2):
		var offset = Vector2(blade * 5, 0)
		draw_line(p + offset, p + offset + Vector2(-3, -7 - blade % 2 * 3), color, 1.5, true)
		draw_line(p + offset, p + offset + Vector2(2, -8), color, 1.5, true)


func _draw_debris(center: Vector2, kind: String) -> void:
	var scale = minf(1.0, cell_size / 70.0)
	if kind == "log":
		for offset in [-7, 7]:
			var a = center + Vector2(-20, offset + 5) * scale
			var b = center + Vector2(19, offset - 5) * scale
			draw_line(
				a + Vector2(1, 4), b + Vector2(1, 4), Color(0.08, 0.1, 0.08, 0.35), 12 * scale, true
			)
			draw_line(a, b, Color("714c32"), 11 * scale, true)
			draw_line(a - Vector2(0, 2), b - Vector2(0, 2), Color("b0864e"), 3 * scale, true)
			draw_circle(a, 5.5 * scale, Color("c8a16b"))
			draw_circle(a, 2.5 * scale, Color("8d673e"), false, 1.2, true)
	else:
		for rock in range(3):
			var p = center + Vector2((rock - 1) * 13, 5 if rock != 1 else -7) * scale
			var polygon = PackedVector2Array(
				[
					p + Vector2(-12, 7) * scale,
					p + Vector2(-10, -4) * scale,
					p + Vector2(-1, -12) * scale,
					p + Vector2(10, -6) * scale,
					p + Vector2(13, 6) * scale,
					p + Vector2(2, 11) * scale
				]
			)
			draw_colored_polygon(polygon, Color("586469"))
			draw_line(polygon[1], polygon[2], Color("b8bcb0"), 2.0, true)
			draw_line(polygon[2], polygon[3], Color("b8bcb0"), 2.0, true)
	# Um aro discreto indica que este elemento é uma tarefa clicável.
	draw_arc(center, 26 * scale, 0.0, TAU, 32, Color(0.93, 0.75, 0.4, 0.65), 1.4, true)


func _draw_map_landmark(center: Vector2, x: int, y: int) -> void:
	if (x + y * 2) % 4 == 0:
		draw_circle(center, cell_size * 0.2, Color(0.32, 0.45, 0.32, 0.14))
		draw_circle(center + Vector2(8, 3), cell_size * 0.12, Color(0.32, 0.45, 0.32, 0.14))
	elif (x + y) % 5 == 0:
		var p = center + Vector2(-9, -9)
		draw_rect(Rect2(p + Vector2(3, 4), Vector2(18, 17)), Color(0.28, 0.24, 0.2, 0.13))
		draw_rect(Rect2(p, Vector2(18, 17)), Color("b29b76"))
		draw_line(p, p + Vector2(18, 0), Color("8d7457"), 3, true)


func _draw_rain() -> void:
	for drop in range(28):
		var drift = 0.0 if reduced_motion else pulse * 55.0
		var p = Vector2(
			fposmod(float(drop * 73) - drift * 0.22, size.x),
			fposmod(float(drop * 47) + drift, size.y)
		)
		draw_line(p, p + Vector2(-4, 11), Color(0.7, 0.85, 0.91, 0.17), 1.0, true)


func _tree(p: Vector2, radius: float) -> void:
	draw_circle(p + Vector2(2, 3), radius, Color("263e35"))
	draw_circle(p, radius, Color("426354"))
	draw_circle(p - Vector2(2, 2), radius * 0.6, Color("4c7059"))


func _draw_lock(p: Vector2) -> void:
	draw_arc(p - Vector2(0, 4), 3.5, PI, TAU, 12, Color("dbceab"), 1.5, true)
	draw_rect(Rect2(p - Vector2(5, 4), Vector2(10, 8)), Color("dbceab"))
	draw_circle(p, 1, Color("425146"))


func _draw_terminal(p: Vector2, end: bool) -> void:
	if planning_mode:
		draw_style_box(_box(Color("a58f68"), 3), Rect2(p - Vector2(22, 19), Vector2(44, 38)))
		draw_rect(Rect2(p - Vector2(15, 8), Vector2(30, 20)), Color("e6d9b8"))
		draw_colored_polygon(
			PackedVector2Array([p + Vector2(-18, -8), p + Vector2(0, -19), p + Vector2(18, -8)]),
			Color("a76a46") if end else Color("4e7d75")
		)
		draw_rect(Rect2(p + Vector2(-3, 2), Vector2(6, 10)), Color("655842"))
		return
	draw_circle(p, 19, Color("192d29"))
	draw_arc(p, 19, 0, TAU, 32, Color("dcb575") if end else Color("80cbb6"), 2, true)
	if end:
		draw_rect(Rect2(p - Vector2(9, 4), Vector2(18, 13)), Color("dcb575"))
		draw_colored_polygon(
			PackedVector2Array([p + Vector2(-12, -4), p + Vector2(0, -14), p + Vector2(12, -4)]),
			Color("dcb575")
		)
		draw_rect(Rect2(p + Vector2(-2, 1), Vector2(5, 8)), Color("283c35"))
	else:
		draw_line(p - Vector2(9, 0), p + Vector2(8, 0), Color("80cbb6"), 3, true)
		draw_polyline(
			PackedVector2Array([p + Vector2(2, -6), p + Vector2(8, 0), p + Vector2(2, 6)]),
			Color("80cbb6"),
			3,
			true
		)


func _sample(distance: float) -> Dictionary:
	var d = clampf(distance, 0.0, travel_length)
	for i in range(1, travel_lengths.size()):
		if travel_lengths[i] >= d:
			var segment = travel_lengths[i] - travel_lengths[i - 1]
			if segment <= 0.001:
				continue
			return {
				"point":
				travel_points[i - 1].lerp(travel_points[i], (d - travel_lengths[i - 1]) / segment),
				"direction": (travel_points[i] - travel_points[i - 1]).normalized()
			}
	return {"point": travel_points[-1], "direction": Vector2.RIGHT}


func _draw_train(progress: float) -> void:
	var distance = clampf(progress, 0, 1) * travel_length
	for wagon in [2, 1, 0]:
		var dd = distance - wagon * 28
		if dd < 0:
			continue
		var info = _sample(dd)
		var p: Vector2 = info.point
		var dir: Vector2 = info.direction
		var normal = Vector2(-dir.y, dir.x)
		var polygon = PackedVector2Array(
			[
				p + dir * 12 + normal * 9,
				p - dir * 12 + normal * 9,
				p - dir * 12 - normal * 9,
				p + dir * 12 - normal * 9
			]
		)
		draw_colored_polygon(polygon, Color("152821"))
		for i in range(polygon.size()):
			polygon[i] -= normal * 2
		draw_colored_polygon(polygon, train_color if wagon == 0 else train_color.darkened(0.15))
		if wagon == 0:
			draw_line(p - dir * 6 - normal * 6, p - dir * 6 + normal * 6, Color("244038"), 5, true)
			draw_circle(p + dir * 7, 4, Color("f9df96"))
		else:
			draw_line(
				p - dir * 5 - normal * 6,
				p - dir * 5 + normal * 6,
				train_color.lightened(0.2),
				2,
				true
			)
			draw_line(
				p + dir * 5 - normal * 6,
				p + dir * 5 + normal * 6,
				train_color.lightened(0.2),
				2,
				true
			)


func _box(color: Color, radius: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(2 if border.a > 0 else 0)
	return style
