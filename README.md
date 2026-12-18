# Trilhos do Amanhã

Um jogo curto de puzzles de trilhos e atendimento de encomendas, em português, feito na Godot 4.6. Você assume uma vaga na ferrovia do seu avô e recupera a Companhia do Vale até conquistar o contrato regional disputado pela Atlas.

## Jogar

Abra **JOGAR.cmd**, na raiz do projeto, ou execute **build/windows/Trilhos do Amanha.exe**. O executável tem o conteúdo do jogo incorporado; não exige abrir a Godot.

Para editar ou executar pelo editor, abra **project.godot** e pressione **F5**. A cena inicial é **game/app/main.tscn**. O projeto usa GDScript, sem dependências de C#.

Para alterar o jogo, comece pelo [guia de edição](docs/COMO_EDITAR.md). Ele indica onde mudar cada sistema e como usar as prévias das telas na Godot.

A [revisão de 22/10/2026](docs/REVISAO_2026_10_22.md) detalha a recuperação das vias, os ambientes, a balança interativa e a nova fase da prefeitura. As cinco jornadas agora incluem uma audiência de projeto antes da última entrega.

## A campanha

São cinco jornadas com começo, desenvolvimento e desfecho. Escolha **Fácil, Médio ou Difícil** antes de começar. Todos têm cinco jornadas, três comunidades e duas devoluções justificadas.

| Modo | Entregas | Gestão | Tabuleiro final | Dicas gratuitas por jornada |
| --- | --- | --- | --- | --- |
| Fácil | 14 | Foco nos trilhos e no balcão | 8 × 6 | 3 |
| Médio | 17 | Embalagens, gelo e revisão a cada duas viagens | 8 × 7 | 1 |
| Difícil | 21 | Mais materiais, revisão a cada viagem e prioridade de saída | 9 × 7 | 0 |

A primeira jornada ensina o ciclo básico; a gestão começa na segunda. No médio e difícil, as filas, os pesos e os desvios também variam. A confiança e o custo dos erros são iguais nos três modos; a dificuldade vem de organizar mais tarefas.

Em cada jornada:

1. Leia o objetivo da estação.
2. Clique nos troncos e pedras para limpar a via. Depois gire os trilhos até ligar a saída à chegada, passando pelos postos indicados com bandeiras. A limpeza é imediata e gratuita.
3. Atenda os clientes: clique no prato da balança, confira o peso real, peça o endereço e decida se pode autorizar o envio. Alguns pesos declarados diferem da balança; a leitura permanece junto da etiqueta.
4. Para cargas válidas, selecione a cidade, informe o frete, escolha o trem e registre a encomenda. Devolva endereços sem número e combustível, escolhendo a justificativa correta.
5. No médio e difícil, abra o **Quadro da estação** para repor materiais, revisar a frota e, no difícil, escolher o trem da encomenda prioritária. Com o balcão concluído, a estação preparada e a rota segura, libere os trens. Acompanhe cada composição pela linha que você montou.
6. Confira o balanço e, se quiser, compre melhorias antes da próxima jornada.

Não há cronômetro. Erros custam cinco pontos de confiança, explicam a correção e mantêm o cliente no balcão. Quando a confiança zera, é possível repetir somente a jornada atual, recuperando o estado do começo do turno. Cada jornada de entregas concluída recupera oito pontos de confiança, até o limite de 100.

## Frete e frota

O frete é a tarifa da cidade + C$ 2 por kg + C$ 6 para cargas refrigeradas. Cedro cobra uma tarifa de C$ 8, Santa Aurora de C$ 12 e Porto das Pedras de C$ 16. Os pesos são inteiros para manter o cálculo simples.

| Trem | Serviço | Capacidade total |
| --- | --- | --- |
| Andorinha | Correspondência | 12 kg |
| Aurora | Refrigerados | 18 kg |
| Valente | Carga seca | 40 kg |

O caixa começa com C$ 180. Os fretes entram no caixa **apenas após a chegada**. Cada jornada custa C$ 12 de operação e paga um bônus de C$ 12 por estrela. As melhorias são opcionais: balança calibrada (C$ 60), ficha de atendimento (C$ 70) e oficina equipada (C$ 80).

Três estrelas exigem zero erros e nenhuma dica além da franquia do modo. Duas estrelas permitem até dois erros e três dicas extras. A oficina equipada acrescenta duas dicas gratuitas em cada jornada. Dicas continuam disponíveis mesmo depois disso: a diferença fica na avaliação, evitando travar o jogador.

## Gestão e novas partidas

Cartas consomem uma embalagem; carga seca e refrigerada consomem duas. Cada encomenda refrigerada também usa uma unidade de gelo. O quadro informa o estoque, a necessidade da fila restante e as revisões pendentes. Repor seis embalagens custa C$ 10; três unidades de gelo custam C$ 10; revisar um trem custa C$ 4. Estoques e desgaste passam para a próxima jornada.

O resumo sob o tabuleiro mostra o que falta para a partida. O botão do quadro indica as tarefas de gestão pendentes, e as encomendas prioritárias aparecem marcadas no balcão.

No difícil, a prioridade surge a partir da terceira jornada. Leia o pedido e escolha a composição que deve partir primeiro. As correções de planejamento e a falta de materiais não retiram confiança.

Se o caixa acabar, o fornecedor permite pagar os materiais e revisões na chegada. Isso impede que uma compra ou um erro de gestão torne o turno impossível. O balanço inclui os gastos.

Cada partida recebe um **código de viagem**, usado para gerar orientações dos trilhos, espelhamento da rota, desvios e filas. Você pode sortear outro código ou digitar um conhecido na preparação. O epílogo permite repetir código e modo. Os melhores resultados e o número de campanhas concluídas ficam registrados separadamente por dificuldade; continuar um final salvo não conta uma nova conclusão.

## Controles

| Controle | Ação |
| --- | --- |
| Clique esquerdo na via | Limpar detrito; se limpa, girar trilho |
| Clique direito | Girar no sentido contrário |
| Setas, com o tabuleiro em foco | Selecionar a peça |
| Espaço, com o tabuleiro em foco | Retirar detrito da seleção |
| Q / E, com o tabuleiro em foco | Girar a peça selecionada |
| Ctrl+Z | Desfazer o último giro ou restauração do tabuleiro |
| H | Orientar uma peça com uma dica |
| R | Restaurar somente o tabuleiro |
| Esc | Pausar ou retomar |
| F11 | Alternar tela cheia |

O menu **Configurações**, disponível no início e na pausa, permite mudar entre janela e tela cheia; escolher entre sete resoluções de janela; regular sincronização vertical, movimento de fundo e viagens 1×/2×; e ajustar volume geral, música, efeitos e ambiente separadamente. Também há silenciamento global, teste de efeitos e restauração dos padrões. As preferências são salvas automaticamente.

Em tela cheia, usamos a resolução do monitor. A interface usa uma área lógica de 1440 × 900 e escala proporcionalmente com a janela. Abrir pausa ou opções congela a viagem e bloqueia alterações no tabuleiro.

Na prévia incorporada da Godot, o editor controla tamanho e modo da janela; o menu informa essa condição. Desative **Incorporar jogo** ou execute **JOGAR.cmd** para testar vídeo em uma janela independente.

## Salvamento

O progresso é salvo após cada ação. Inclui modo, código, rota, cliente atual, frete, materiais, revisões, prioridade, manifestos, compras, relatórios e estado da história. Fechar durante uma viagem recupera o turno anterior à chegada: os trens podem partir novamente sem duplicar receita.

No Windows, o novo progresso fica em `%APPDATA%\Godot\app_userdata\Trilhos do Amanhã\trilhos_do_amanha_v1.json`. As preferências ficam em `trilhos_settings.cfg` e os recordes em `trilhos_records_v1.json`. O arquivo de campanha mantém seu nome antigo e usa o formato versão 3, com leitura das versões 1 e 2. Preserva também limpeza, projeto municipal e alvará. Uma última entrega já iniciada em versão antiga recebe um alvará compatível, sem voltar à audiência. Os testes usam arquivos próprios e não alteram o progresso do jogador.

O salvamento do protótipo não é migrado, pois as regras e a campanha são diferentes. Seus arquivos antigos permanecem preservados.

## Estrutura para continuar desenvolvendo

O jogo foi refatorado por responsabilidade, com cenas e scripts próximos de seus recursos:

- `game/app/`: entrada, navegação, persistência das ações e viagens.
- `game/campaign/`: conteúdo, balanceamento e regras independentes das telas.
- `game/railway/`: modelo do puzzle e cena do tabuleiro.
- `game/ui/screens/`, `overlays/` e `components/`: telas individuais, opções e balcão.
- `game/ui/ui_factory.gd`: aparência compartilhada dos controles.
- `game/art/`: estação em código e os cinco PNGs originais dos personagens, em `characters/`.
- `game/audio/`: gerenciador e 21 WAVs organizados em música, ambiente e efeitos.
- `game/settings/`: preferências e aplicação de vídeo.
- `tests/`, `tools/` e `docs/`: verificações, ferramentas e guias.
- `prototype/`: projeto anterior, artes e versões históricas preservados.

Os trilhos, as locomotivas e a estação são desenhados em código. Bear, Badger, o Fiscal Garça e os dois clientes usam as artes originais do jogo base, preservadas sem alteração dos PNGs. A música e os sons foram criados para o projeto; a ferramenta opcional `tools/generate_audio.py` permite regenerá-los. As fontes vêm do sistema, com alternativas. O [guia de edição](docs/COMO_EDITAR.md) explica as prévias no editor e as referências oficiais usadas na organização.

## Verificação e exportação

Execute com o caminho da sua Godot:

```powershell
godot --headless --path . --script res://tests/test_campaign.gd
godot --headless --path . --script res://tests/test_journey.gd
godot --headless --path . --script res://tests/test_settings_audio.gd
godot --headless --path . --script res://tests/test_editor_preview.gd
godot --headless --path . --script res://tests/ui_review.gd
godot --path . --script res://tests/ui_review.gd -- --capture
godot --headless --path . --export-release Windows "build/windows/Trilhos do Amanha.exe"
```

As verificações cobrem solvabilidade em 750 combinações de fase/modo/código, além das 150 combinações da campanha original, atendimento, capacidade, economia, campanha completa, melhorias, derrota recuperável, salvamentos antigos, opções, recursos de áudio e prévias. A revisão da interface completa as três dificuldades pelos botões, exercita os trilhos, pausa a viagem, verifica o desfecho e procura textos fora da tela ou sobrepostos. Com renderização, testa também as sete resoluções, a troca de modo de exibição e F11. Confere ainda os limites dos retratos e os textos. `--capture` gera imagens para revisão visual.

O script PowerShell `tools/verify_project.ps1` reúne essas verificações. Use `-GodotPath` para indicar o executável da Godot, `-Capture` para incluir testes com janela e `-Export` para gerar e verificar a distribuição empacotada. A [revisão de design](docs/REVISAO.md) descreve as decisões; os resultados ficam em [VALIDACAO.md](docs/VALIDACAO.md).

A exportação Windows está configurada em `export_presets.cfg`. O executável e os logs ficam em `build/`, fora do versionamento. Documentação, testes e o protótipo são excluídos da distribuição.
