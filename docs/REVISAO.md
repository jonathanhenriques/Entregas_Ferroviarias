# Revisão de mecânicas, apresentação e manutenção

> Revisão anterior. Consulte também a [revisão de 22/10/2026](REVISAO_2026_10_22.md), que acrescenta limpeza de vias, ambientes, balança e audiência municipal.

A revisão manteve o foco em uma campanha curta e fechada: reorganizar a ferrovia do avô, entregar o que as comunidades precisam e conquistar o contrato regional. As cinco jornadas introduzem conexões, ponte, postos e conferência de encomendas de maneira gradual. A Atlas funciona como motivação narrativa; simulação de mercado e sabotagem não foram adicionadas, porque desviariam o jogo do puzzle e do atendimento.

## Decisões de jogo

- O cliente precisa ser pesado e informar o endereço antes da conferência. A autorização é uma decisão explícita.
- Devoluções exigem justificativa: endereço incompleto ou material perigoso. Uma escolha errada mantém o cliente no balcão e explica a correção.
- Alguns pesos declarados diferem do peso real, dando propósito à balança.
- A resposta do frete muda de posição entre clientes; a posição central não funciona como atalho para acertar.
- Seleção de trem considera especialidade e capacidade acumulada. A liberação exige todos os atendimentos e a rota segura.
- A animação usa o caminho que foi construído. Pausa e configurações congelam a viagem.
- Recomeçar o tabuleiro pode ser desfeito. Os registros de encomendas permanecem preservados.
- Não há cronômetro. Dicas são ilimitadas e reduzem a avaliação; confiança zerada permite repetir a jornada. Isso mantém uma campanha acessível, com consequência e recuperação.
- Caixa, bônus e compras são apresentados no balanço. Melhorias reduzem repetição sem substituir a conferência do conteúdo.

## Dificuldade e progressão revisadas

As cinco jornadas continuam introduzindo conexão, ponte, postos e conferência. A primeira tem duas entregas em todos os modos. A gestão começa somente na segunda jornada, depois que o jogador conhece trilhos e balcão.

| Jornada | Papel na história | Fácil / Médio / Difícil: atendimentos |
| --- | --- | --- |
| 1 — Cedro | Primeiro serviço, notícia da família e água da vila | 2 / 2 / 2 |
| 2 — A ponte | Travessia e transporte refrigerado | 3 / 3 / 4 |
| 3 — O porto | Posto obrigatório e devolução por endereço | 4 / 5 / 6 |
| 4 — A colheita | Ponte, posto, segurança e duas cargas frias | 4 / 5 / 6 |
| 5 — O conselho | Reconexão final e contrato regional | 3 / 4 / 5 |

O fácil mantém o ciclo central e três dicas gratuitas. O médio amplia as rotas, usa estoque e revisões a cada duas viagens. O difícil acrescenta mais clientes, revisão a cada viagem e uma encomenda prioritária a partir do terceiro turno. Ambos preservam o mesmo custo de erro e não usam cronômetro. As tabelas crescem até 9 × 7 no difícil, dentro da oficina existente.

Embalagens, gelo e desgaste passam entre jornadas. O quadro mostra a demanda da fila, permitindo preparar a estação antes ou entre atendimentos. Falta de materiais não retira confiança. Revisões pendentes e ordem incorreta impedem a partida com uma orientação visível, e podem ser corrigidas.

A oficina apresenta um resumo das pendências do turno: atendimentos, reposição de materiais, revisões e ordem de saída. O botão do quadro indica quantas tarefas de gestão faltam. As necessidades de revisão consideram a frota prevista para o turno, mesmo antes do registro das cargas. A encomenda prioritária aparece marcada no balcão. Ao terminar tudo e conectar a rota, a oficina confirma que a estação está pronta.

O fornecedor permite pagar despesas essenciais na chegada quando o caixa não cobre a compra. As partidas completas também foram testadas começando cada turno com caixa zero, para afastar bloqueios financeiros.

## Fator replay

Cada nova viagem recebe um código. Orientações, espelhamento, desvios e, no médio/difícil, filas e pesos são gerados de forma reproduzível. O epílogo permite repetir o mesmo desafio; a preparação permite escolher outro código ou modo. Recordes de estrelas e conclusões são separados por dificuldade e persistem após o jogo. Reabrir um final salvo não duplica o recorde.

A estrutura narrativa tem cinco jornadas fixas. A variação está na execução desses turnos, e não na geração de histórias infinitas.

## Telas, arte e som

Menu, carta do avô, objetivo da jornada, oficina, balanço, vitória e recuperação têm uma função definida. O balcão mostra a etapa atual e usa contraste de papel com a oficina. A ilustração da estação foi redesenhada em código com a paleta do jogo e a placa Companhia do Vale; os cinco personagens usam seus PNGs originais: Bear na carta e na jornada, Badger no balanço, o Fiscal Garça no quadro de gestão e no epílogo, e os dois clientes no balcão. Os arquivos foram comparados por SHA-256 e permanecem idênticos aos originais.

Foram criados 18 efeitos, uma música, um ambiente com vento/pássaros e um loop de rodas nos trilhos. Cliques, giros, balança, etiquetas, pagamento, carimbo, partidas, chegada, compras e finais recebem feedback sonoro. As mudanças entre telas usam um efeito e transição breve de opacidade; a música reduz seu volume nas telas de trabalho. Vozeamento separado evita interromper uma confirmação com o clique seguinte.

As configurações permitem janela/tela cheia, sete resoluções de janela, sincronização vertical, redução de movimento de fundo, viagens 1×/2×, volume geral/música/efeitos/ambiente e silenciamento global. São acessíveis pelo menu e pela pausa e são salvas automaticamente. Em tela cheia, o monitor usa sua resolução nativa; a escolha de resolução é destinada à janela.

## Refatoração

As regras e o conteúdo ficam separados das telas. As oito telas principais e quatro sobreposições têm cenas próprias; tabuleiro, estação e balcão são componentes separados. Dados e ações são injetados em um contexto explícito. Os valores de balanceamento e a aparência dos controles têm pontos centrais de edição. O código recebeu formatação consistente e tipos nos contratos entre módulos.

As prévias das telas são geradas no editor com uma campanha isolada. O guia `COMO_EDITAR.md` explica os limites dessas prévias e como alterar cada parte. A organização segue as recomendações oficiais citadas nesse guia. O protótipo e as versões históricas continuam preservados em `prototype/`, fora da importação e da exportação.

## Limites da entrega

Esta versão é uma campanha completa de cinco jornadas. Ela não inclui editor de fases dentro do jogo, multiplayer ou geração de campanhas infinitas. A revisão automatizada verifica comportamento, recursos e composição visual; o gosto do jogador, o tempo de aprendizagem e a dificuldade percebida ainda podem ser refinados com partidas humanas. A distribuição verificada é Windows x86_64 na Godot 4.6.
