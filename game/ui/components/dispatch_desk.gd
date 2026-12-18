@tool
extends "res://game/ui/base_view.gd"

const ParcelScale = preload("res://game/ui/components/parcel_scale.tscn")


func build(value: ViewContext) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	context = value
	campaign = value.campaign
	settings = value.settings
	_panel(self, Rect2(912, 116, 496, 706), CREAM)
	_label(self, "02  /  BALCÃO DE ENCOMENDAS", Rect2(938, 139, 447, 24), 13, Color("8e734b"))
	var package = campaign.package()
	_label(
		self,
		"%d de %d atendimentos" % [campaign.client_index, campaign.data().packages.size()],
		Rect2(938, 176, 300, 29),
		20,
		PAPER_INK,
		true
	)
	_label(
		self,
		"%d cargas na plataforma" % campaign.manifest.size(),
		Rect2(938, 211, 400, 24),
		14,
		Color("647566")
	)
	if package.is_empty():
		_render_manifest()
		return
	_panel(self, Rect2(936, 255, 448, 184), Color("e6ddc8"), 10)
	_portrait(
		self,
		"client_01" if campaign.client_index % 2 == 0 else "client_02",
		Rect2(1270, 266, 99, 104),
		true
	)
	_label(self, package.client, Rect2(956, 270, 291, 30), 19, PAPER_INK, true)
	_label(self, "“%s”" % package.dialog, Rect2(956, 310, 291, 72), 14, Color("677366"))
	_label(self, package.item, Rect2(956, 389, 400, 25), 18, PAPER_INK)
	_label(
		self,
		(
			("PRIORIDADE • " if package.get("priority", false) else "")
			+ (
				"%s  •  Declarado: %d kg"
				% [Content.role_name(package.role), package.get("declared_weight", package.weight)]
			)
		),
		Rect2(956, 419, 402, 20),
		12,
		Color("8e734b")
	)
	if not campaign.weighed or not campaign.address_known:
		_label(self, "Pese e confira o endereço", Rect2(940, 457, 426, 30), 21, PAPER_INK)
		var scale = ParcelScale.instantiate()
		scale.position = Vector2(938, 495)
		scale.size = Vector2(444, 164)
		scale.configure(package, campaign.weighed)
		scale.weigh_requested.connect(_weigh_package)
		add_child(scale)
		_button(
			self,
			"Endereço conferido" if campaign.address_known else "Perguntar o endereço",
			Rect2(938, 672, 444, 50),
			func():
				context.invoke(
					"desk_action",
					[
						campaign.ask_address,
						"Endereço informado. Confira a cidade e o número na etiqueta.",
						"paper"
					]
				),
			false,
			campaign.address_known
		)
		if campaign.address_known:
			_label(self, package.address, Rect2(940, 741, 428, 51), 16, PAPER_INK)
		else:
			_label(
				self,
				"A entrega só será registrada após as conferências.",
				Rect2(940, 741, 428, 51),
				15,
				Color("637065")
			)
		return
	_panel(self, Rect2(936, 452, 448, 77), Color("d9e3d6"), 10)
	var confirmed_scale = ParcelScale.instantiate()
	confirmed_scale.compact = true
	confirmed_scale.position = Vector2(944, 459)
	confirmed_scale.size = Vector2(143, 63)
	confirmed_scale.configure(package, true)
	add_child(confirmed_scale)
	_label(
		self,
		"ETIQUETA · declarado: %d kg" % package.get("declared_weight", package.weight),
		Rect2(1101, 459, 267, 19),
		11,
		Color("637065")
	)
	_label(self, package.address, Rect2(1101, 482, 267, 40), 14, PAPER_INK)
	if not campaign.inspected:
		_label(self, "Conferência de segurança", Rect2(940, 548, 430, 31), 21, PAPER_INK)
		if context.return_choice:
			_label(
				self, "Qual é o motivo da devolução?", Rect2(940, 594, 429, 38), 18, Color("637065")
			)
			_button(
				self,
				"Endereço incompleto",
				Rect2(938, 650, 444, 46),
				func():
					context.invoke(
						"desk_action",
						[
							campaign.return_package.bind("address"),
							"Devolução registrada: o cliente vai completar o endereço.",
							"paper"
						]
					)
			)
			_button(
				self,
				"Material perigoso",
				Rect2(938, 706, 444, 46),
				func():
					context.invoke(
						"desk_action",
						[
							campaign.return_package.bind("unsafe"),
							"Devolução registrada: nossa frota não aceita inflamáveis.",
							"paper"
						]
					)
			)
			_button(
				self,
				"Voltar à conferência",
				Rect2(938, 768, 444, 37),
				context.callback("return_choice", [false])
			)
		else:
			_label(
				self,
				"O endereço tem número? O conteúdo é permitido? Confira a etiqueta antes de autorizar.\n\nNão aceitamos combustível nesta frota.",
				Rect2(940, 594, 429, 105),
				18,
				Color("637065")
			)
			_button(
				self,
				"Autorizar o envio",
				Rect2(938, 715, 444, 46),
				func():
					context.invoke(
						"desk_action",
						[
							campaign.accept_package,
							"Encomenda conferida. Selecione a cidade de destino."
						]
					),
				true
			)
			_button(
				self,
				"Devolver ao remetente",
				Rect2(938, 773, 444, 37),
				context.callback("return_choice", [true])
			)
	elif campaign.destination < 0:
		_label(self, "Selecione a estação de destino", Rect2(940, 548, 430, 32), 21, PAPER_INK)
		for i in range(Content.STATIONS.size()):
			_button(
				self,
				Content.STATIONS[i],
				Rect2(938, 596 + i * 64, 444, 50),
				func():
					context.invoke(
						"desk_action",
						[campaign.choose_destination.bind(i), "Estação de destino conferida."]
					),
				i == 0
			)
	elif not campaign.paid:
		_label(self, "Informe o valor do frete", Rect2(940, 548, 430, 31), 21, PAPER_INK)
		_label(
			self,
			(
				"Tarifa da cidade: C$ %d\n+ C$ 2 × %d kg%s"
				% [
					campaign.data().base,
					package.weight,
					"\n+ C$ 6 de refrigeração" if package.role == "frio" else ""
				]
			),
			Rect2(940, 590, 424, 90),
			18,
			Color("637065")
		)
		var correct = Content.fare(campaign.day, package)
		var choices = [correct + 6, maxi(1, correct - 4), correct]
		# Posição estável para cada cliente, sem revelar o frete pelo botão central.
		var offset = absi(String(package.client).hash() + campaign.day) % choices.size()
		for _i in range(offset):
			choices.append(choices.pop_front())
		for i in range(3):
			_button(
				self,
				"C$ %d" % choices[i],
				Rect2(938 + i * 152, 708, 140, 54),
				func():
					context.invoke(
						"desk_action",
						[
							campaign.take_payment.bind(choices[i]),
							"Frete aceito. Escolha o trem e registre a encomenda.",
							"cash"
						]
					),
				false
			)
		_label(
			self,
			"O frete entra no caixa ao chegar ao destino.",
			Rect2(940, 785, 420, 25),
			12,
			Color("637065")
		)
	else:
		_label(self, "Escolha a composição", Rect2(940, 548, 430, 30), 21, PAPER_INK)
		for i in range(Content.TRAINS.size()):
			var train: Dictionary = Content.TRAINS[i]
			var selected = campaign.selected_train == i
			var button = _button(
				self,
				(
					("✓ " if selected else "")
					+ train.name
					+ "  ·  "
					+ Content.role_name(train.role)
					+ "  ·  %d/%d kg" % [campaign.load_for(i), train.capacity]
				),
				Rect2(938, 589 + i * 50, 444, 43),
				func():
					context.invoke(
						"desk_action",
						[
							campaign.select_train.bind(i),
							"Composição selecionada. Registre a carga na plataforma."
						]
					),
				selected
			)
			button.add_theme_font_size_override("font_size", 14)
			button.tooltip_text = train.description
		var needs_materials = (
			campaign.selected_train >= 0 and not campaign.operations.cargo_ready(package)
		)
		_button(
			self,
			"Preparar materiais no quadro" if needs_materials else "Registrar encomenda  →",
			Rect2(938, 750, 444, 50),
			context.callback("operations") if needs_materials else _register_package,
			true,
			campaign.selected_train < 0
		)


func _weigh_package() -> void:
	var package = campaign.package()
	context.invoke(
		"desk_action",
		[
			campaign.weigh,
			(
				"Balança: %d kg%s. Calcule o frete com o peso real."
				% [
					package.weight,
					(
						" — diferente do declarado"
						if package.get("declared_weight", package.weight) != package.weight
						else ""
					)
				]
			),
			"scale"
		]
	)


func _register_package() -> void:
	context.invoke(
		"desk_action",
		[campaign.register, "Encomenda registrada. Ela aguardará a liberação da rota.", "stamp"]
	)


func _render_manifest() -> void:
	_label(self, "Balcão encerrado", Rect2(938, 262, 442, 46), 30, PAPER_INK, true)
	_label(
		self,
		"Todos os clientes foram atendidos.\nConfira a frota e prepare a partida.",
		Rect2(940, 324, 427, 72),
		19,
		Color("637065")
	)
	for i in range(Content.TRAINS.size()):
		var train: Dictionary = Content.TRAINS[i]
		var weight = campaign.load_for(i)
		_panel(self, Rect2(938, 425 + i * 93, 444, 79), Color("e6ddc8"), 10)
		_label(self, train.name, Rect2(954, 435 + i * 93, 280, 28), 21, PAPER_INK, true)
		_label(
			self,
			"%d / %d kg  •  %s" % [weight, train.capacity, Content.role_name(train.role)],
			Rect2(954, 471 + i * 93, 411, 24),
			14,
			Color("637065")
		)
	var pending = 0
	for entry in campaign.manifest:
		pending += int(entry.fare)
	_label(self, "Fretes a receber: C$ %d" % pending, Rect2(940, 722, 420, 30), 20, PAPER_INK)
	_label(
		self,
		"Use “Liberar os trens” na oficina. A linha precisa chegar à estação e passar por todos os postos.",
		Rect2(940, 766, 424, 50),
		15,
		Color("637065")
	)
