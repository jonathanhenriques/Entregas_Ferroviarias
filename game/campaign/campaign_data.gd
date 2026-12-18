extends RefCounted

## Conteúdo autoral da campanha. Valores monetários são créditos inteiros.
const STATIONS = ["Vila do Cedro", "Santa Aurora", "Porto das Pedras"]
const TRAINS = [
	{
		"name": "Andorinha",
		"role": "postal",
		"capacity": 12,
		"description": "Correspondência • até 12 kg",
		"color": Color("e8b86b")
	},
	{
		"name": "Aurora",
		"role": "frio",
		"capacity": 18,
		"description": "Refrigerado • até 18 kg",
		"color": Color("82c8c0")
	},
	{
		"name": "Valente",
		"role": "carga",
		"capacity": 40,
		"description": "Carga seca • até 40 kg",
		"color": Color("cf8e79")
	}
]
const DAYS = [
	{
		"short_name": "Cedro",
		"title": "Uma linha de cada vez",
		"place": "Vila do Cedro",
		"station": 0,
		"base": 8,
		"subtitle": "Reabrir a primeira ligação do vale",
		"width": 5,
		"height": 4,
		"story":
		"Seu avô se aposentou e deixou a gestão da Companhia do Vale com você. Bear, o dono, entrega relatórios atrasados: a Atlas ficou com as linhas ricas. Badger avisa pelo rádio que o ramal do Cedro sumiu no mato. Duas encomendas dependem de sua reabertura.",
		"lesson":
		"Clique nos troncos e pedras para limpar; depois gire os trilhos. Ligue saída e chegada. No balcão, clique na balança para pesar.",
		"path": [[0, 2], [1, 2], [1, 1], [2, 1], [3, 1], [3, 2], [4, 2]],
		"checks": [],
		"bridge": [],
		"packages":
		[
			{
				"client": "Dona Lúcia",
				"item": "Cartas para a família",
				"weight": 2,
				"role": "postal",
				"address": "Rua das Acácias, 12 • Vila do Cedro",
				"dialog": "Meu filho não recebe uma carta há semanas. Seu avô sempre dava um jeito."
			},
			{
				"client": "Miguel, o mecânico",
				"item": "Peças da bomba d'água",
				"weight": 11,
				"declared_weight": 10,
				"role": "carga",
				"address": "Oficina da Praça, 40 • Vila do Cedro",
				"dialog": "Sem estas peças, metade da vila fica sem água. Conto com vocês."
			}
		],
		"result":
		"O apito volta a soar em Vila do Cedro. O filho de Lúcia recebe suas cartas e a bomba d'água volta a funcionar. Pela primeira vez em meses, a estação tem clientes na porta."
	},
	{
		"short_name": "A ponte",
		"title": "Do outro lado do rio",
		"place": "Santa Aurora",
		"station": 1,
		"base": 12,
		"subtitle": "Reconectar os produtores de Santa Aurora",
		"width": 6,
		"height": 5,
		"story":
		"Badger pelo rádio: a tempestade derrubou árvores perto da ponte. A Atlas aumentou o frete e os alimentos estragam no armazém de Santa Aurora. Bear pede uma rota econômica; o maquinista lembra dos produtores. Limpe a travessia e prepare o vagão refrigerado.",
		"lesson":
		"A ponte e os terminais têm cadeado: não giram. Alimentos precisam do trem Aurora. Confira a capacidade total de cada composição.",
		"path": [[0, 3], [1, 3], [1, 2], [1, 1], [2, 1], [3, 1], [3, 2], [4, 2], [4, 3], [5, 3]],
		"checks": [],
		"bridge": [2, 1],
		"packages":
		[
			{
				"client": "Rosa, da cooperativa",
				"item": "Queijos frescos",
				"weight": 7,
				"declared_weight": 6,
				"role": "frio",
				"address": "Mercado Central, 8 • Santa Aurora",
				"dialog": "Precisam viajar no frio. A Atlas cobra mais do que conseguimos pagar."
			},
			{
				"client": "Professor Bento",
				"item": "Livros da escola",
				"weight": 10,
				"role": "carga",
				"address": "Escola Municipal, 21 • Santa Aurora",
				"dialog": "O ano letivo começou. Os livros ainda estão aqui."
			},
			{
				"client": "Ana",
				"item": "Malote de documentos",
				"weight": 3,
				"role": "postal",
				"address": "Prefeitura, 15 • Santa Aurora",
				"dialog": "É a papelada da feira. Sem ela, os produtores não podem vender."
			}
		],
		"result":
		"A feira de Santa Aurora abre a tempo. Os produtores passam a recomendar a Companhia do Vale. A Atlas percebe que a pequena ferrovia não vai desaparecer tão facilmente."
	},
	{
		"short_name": "O porto",
		"title": "O endereço importa",
		"place": "Porto das Pedras",
		"station": 2,
		"base": 16,
		"subtitle": "Conquistar a confiança do porto",
		"width": 7,
		"height": 5,
		"story":
		"Sob a neblina, o velho ramal do porto está coberto de pedras. A associação procura uma alternativa à Atlas, mas exige atenção às etiquetas. Badger reabriu um posto de conferência. Nem toda encomenda no balcão está pronta para viajar.",
		"lesson":
		"Passe pelo posto marcado com uma bandeira. Endereço sem número deve ser devolvido para correção; isso conta como bom atendimento.",
		"path":
		[
			[0, 3],
			[1, 3],
			[1, 4],
			[2, 4],
			[3, 4],
			[3, 3],
			[3, 2],
			[2, 2],
			[2, 1],
			[3, 1],
			[4, 1],
			[5, 1],
			[5, 2],
			[5, 3],
			[6, 3]
		],
		"checks": [[3, 2]],
		"bridge": [],
		"packages":
		[
			{
				"client": "Capitã Helena",
				"item": "Documentos de embarque",
				"weight": 4,
				"role": "postal",
				"address": "Capitania, 6 • Porto das Pedras",
				"dialog": "Os barcos dependem destes documentos para sair amanhã."
			},
			{
				"client": "Otávio",
				"item": "Ferramentas do cais",
				"weight": 16,
				"role": "carga",
				"address": "Rua do Cais, sem número • Porto das Pedras",
				"return_reason": "address",
				"invalid":
				"O endereço não tem número. Devolva ao remetente para completar a etiqueta.",
				"dialog": "Não lembro o número da oficina. Dá para mandar assim mesmo?"
			},
			{
				"client": "Nina, do restaurante",
				"item": "Pescado resfriado",
				"weight": 9,
				"role": "frio",
				"address": "Restaurante Farol, 32 • Porto das Pedras",
				"dialog":
				"Os pescadores decidiram testar a nossa ferrovia. Vamos cuidar bem desta carga."
			},
			{
				"client": "Cooperativa do cais",
				"item": "Cordas e equipamentos",
				"weight": 19,
				"declared_weight": 17,
				"role": "carga",
				"address": "Armazém do Cais, 14 • Porto das Pedras",
				"dialog": "Se esta entrega der certo, teremos outras encomendas para vocês."
			}
		],
		"result":
		"O porto escolhe a Companhia do Vale. A etiqueta incompleta volta para correção, sem se perder pelo caminho. Seu trabalho começa a ser reconhecido pela atenção aos detalhes."
	},
	{
		"short_name": "A colheita",
		"title": "Cuidar de quem confia",
		"place": "Santa Aurora",
		"station": 1,
		"base": 12,
		"subtitle": "Transportar a colheita com segurança",
		"width": 7,
		"height": 6,
		"story":
		"A comunidade ajudou a recuperar os trilhos de Santa Aurora. A Atlas promete descontos, e Bear teme perder o caixa. Badger lembra: a colheita sustenta estas famílias. Resta limpar poucos trechos, cruzar a ponte e conferir cada carga com segurança.",
		"lesson":
		"Não aceitamos combustível nesta frota. Confira conteúdo, endereço e peso antes de registrar. Some as cargas de cada trem para respeitar o limite.",
		"path":
		[
			[0, 4],
			[1, 4],
			[1, 3],
			[1, 2],
			[2, 2],
			[3, 2],
			[3, 3],
			[3, 4],
			[4, 4],
			[5, 4],
			[5, 3],
			[5, 2],
			[5, 1],
			[6, 1]
		],
		"checks": [[3, 3]],
		"bridge": [4, 4],
		"packages":
		[
			{
				"client": "Cooperativa Aurora",
				"item": "Morangos da colheita",
				"weight": 8,
				"role": "frio",
				"address": "Feira da Estação, 9 • Santa Aurora",
				"dialog": "Uma parte desta safra sustenta a cooperativa por todo o mês."
			},
			{
				"client": "Arnaldo",
				"item": "Galão de combustível",
				"weight": 6,
				"role": "carga",
				"address": "Garagem, 22 • Santa Aurora",
				"return_reason": "unsafe",
				"invalid":
				"Combustível é inflamável. Esta frota não transporta materiais perigosos.",
				"dialog": "É só um galão. Posso colocar junto com as outras caixas?"
			},
			{
				"client": "Elisa",
				"item": "Cartas da associação",
				"weight": 5,
				"role": "postal",
				"address": "Associação Rural, 10 • Santa Aurora",
				"dialog": "Queremos contar às outras vilas o que vocês estão fazendo."
			},
			{
				"client": "Mateus",
				"item": "Leite pasteurizado",
				"weight": 9,
				"declared_weight": 8,
				"role": "frio",
				"address": "Laticínio Aurora, 7 • Santa Aurora",
				"dialog": "A refrigeração precisa funcionar até a chegada. Obrigado pelo cuidado."
			}
		],
		"result":
		"A colheita chega fresca. As vilas recusam a exclusividade da Atlas e apoiam a ferrovia local. Bear entrega a você a chave da sala de operações: falta uma última rota para unir a região."
	},
	{
		"short_name": "O conselho",
		"title": "O vale é de todos",
		"place": "Porto das Pedras",
		"station": 2,
		"base": 16,
		"subtitle": "Completar a ligação regional",
		"width": 8,
		"height": 6,
		"story":
		"A Atlas quer manter a exclusividade. Antes da última entrega, a prefeitura pede uma proposta pública: ligar feira, escola e hospital, preservar o parque e respeitar o orçamento. Bear cuidará dos números; Badger defenderá as comunidades. A decisão agora é sua.",
		"lesson":
		"Na mesa, escolha retas e curvas e monte sua proposta. Sugestões são gratuitas. Após o alvará, recupere a linha final e faça as entregas.",
		"path":
		[
			[0, 4],
			[1, 4],
			[1, 3],
			[1, 2],
			[2, 2],
			[2, 1],
			[3, 1],
			[4, 1],
			[4, 2],
			[4, 3],
			[3, 3],
			[3, 4],
			[3, 5],
			[4, 5],
			[5, 5],
			[6, 5],
			[6, 4],
			[6, 3],
			[6, 2],
			[6, 1],
			[7, 1]
		],
		"checks": [[2, 1], [3, 4]],
		"bridge": [5, 5],
		"packages":
		[
			{
				"client": "Conselheira Amélia",
				"item": "Proposta das comunidades",
				"weight": 3,
				"role": "postal",
				"address": "Conselho Regional, 1 • Porto das Pedras",
				"dialog": "São as assinaturas de quem acredita na Companhia do Vale."
			},
			{
				"client": "Hospital do Vale",
				"item": "Medicamentos refrigerados",
				"weight": 10,
				"role": "frio",
				"address": "Hospital Regional, 18 • Porto das Pedras",
				"dialog": "Esta entrega mostra o que está em jogo: gente que precisa de nós."
			},
			{
				"client": "Sindicato dos ferroviários",
				"item": "Materiais da nova estação",
				"weight": 28,
				"declared_weight": 25,
				"role": "carga",
				"address": "Estação Regional, 2 • Porto das Pedras",
				"dialog": "Seu avô esperou muito por esta obra. Está na hora de terminá-la."
			}
		],
		"result":
		"A última carga chega ao porto. As três comunidades votam juntas: a Companhia do Vale recebe o contrato regional. A Atlas perde a exclusividade. A ferrovia volta a pertencer a quem vive aqui."
	}
]


static func fare(day: int, package: Dictionary) -> int:
	return int(DAYS[day].base) + int(package.weight) * 2 + (6 if package.role == "frio" else 0)


static func role_name(role: String) -> String:
	return {"postal": "Correspondência", "frio": "Refrigerado", "carga": "Carga seca"}.get(
		role, role
	)
