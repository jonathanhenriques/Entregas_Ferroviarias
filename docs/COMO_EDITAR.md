# Guia de edição — Trilhos do Amanhã

Abra `project.godot` na Godot 4.6 e use **F5**. O jogo usa GDScript e o renderizador Compatibility; não depende de .NET, Python ou plugins para rodar. Python só é usado nas ferramentas opcionais de áudio e formatação.

## Onde alterar cada coisa

| Quero mudar… | Arquivo ou pasta |
| --- | --- |
| Diálogos, enredo, clientes, endereços e jornadas | `game/campaign/campaign_data.gd` |
| Caixa inicial, confiança, multas, bônus e melhorias | `game/campaign/campaign_rules.gd` |
| Regras de atendimento, registro e entrega | `game/campaign/campaign_state.gd` |
| Perfis dos três modos, dicas e intervalos de revisão | `game/campaign/difficulty_data.gd` |
| Variações de fases, clientes adicionais, pesos e prioridades | `game/campaign/journey_planner.gd` |
| Ambientes, clima e quantidade de obstruções por jornada | `game/campaign/region_content.gd` |
| Mapa, orçamento e regras da proposta à prefeitura | `game/campaign/municipal_proposal.gd` |
| Estoques, consumo, desgaste e estado da estação | `game/campaign/station_operations.gd` |
| Resumo das tarefas pendentes do turno | `game/campaign/shift_checklist.gd` |
| Leitura validada e migração do salvamento | `game/campaign/campaign_save.gd` |
| Recordes e campanhas concluídas por modo | `game/campaign/record_book.gd` |
| Giro, conexões, peças fixas, solução, dicas e desfazer | `game/railway/track_puzzle.gd` |
| Visual e controles do tabuleiro, desenho dos trens | `game/railway/board_view.gd` |
| PNGs originais e recortes dos retratos | `game/art/characters/`, `game/art/character_library.gd` |
| Ilustração da estação | `game/art/station_view.gd` |
| Cores, fontes e aparência dos botões e painéis | `game/ui/ui_factory.gd` |
| Cabeçalho e componentes comuns das telas | `game/ui/base_view.gd` |
| Menu, carta, jornada, oficina, balanço e finais | `game/ui/screens/` |
| Etapas do balcão e manifesto | `game/ui/components/dispatch_desk.gd` |
| Prato, mostrador e leitura da balança | `game/ui/components/parcel_scale.gd` |
| Mesa, ferramentas e aprovação da prefeitura | `game/ui/screens/municipal_screen.gd` |
| Pausa, manual e configurações | `game/ui/overlays/` |
| Resoluções disponíveis e valores padrão das opções | `game/settings/settings_store.gd` |
| Volume, canais, loops e disparo de efeitos | `game/audio/audio_manager.gd` |
| Música, ambiente e efeitos em WAV | `game/audio/music/`, `ambience/` e `sfx/` |
| Navegação, atalhos globais e tempo das viagens | `game/app/game_controller.gd` |
| Cena inicial e ícone | `game/app/` |

## Organização

```text
game/
  app/          entrada e controlador
  campaign/     conteúdo, balanceamento e modelo persistente
  railway/      modelo de puzzle e cena do tabuleiro
  art/          estação, catálogo de retratos e characters/ com PNGs
  audio/        gerenciador + music/, ambience/, sfx/
  settings/     preferências de vídeo, som e conforto
  ui/
    screens/    uma cena e um script para cada tela
    overlays/   pausa, ajuda, configurações e gestão da estação
    components/ balcão reutilizável
    base_view.gd
    ui_factory.gd
    view_context.gd
tests/          verificações de regras, interface, opções e prévias
tools/          gerar áudio, formatar e verificar o projeto
docs/           decisões, revisão, validação e capturas
prototype/      fontes e artes antigas + history/ com versões em texto
build/          executável, logs e arquivos temporários de desenvolvimento
```

Cenas e scripts ficam próximos do recurso que representam, com nomes em `snake_case` e nós em `PascalCase`, conforme a [organização de projetos da Godot](https://docs.godotengine.org/en/4.6/tutorials/best_practices/project_organization.html). `.gdignore` esconde o protótipo, as ferramentas, a documentação e os builds do painel de recursos. O exportador também exclui testes e essas pastas da distribuição.

As telas recebem um `ViewContext`: dados da campanha, preferências, uma fábrica de elementos visuais e ações fornecidas pelo controlador. Não procuram o controlador com caminhos de nós e não dependem de autoloads. O tabuleiro emite sinais; o controlador salva o progresso e coordena a viagem. Esse uso de dependências explícitas segue a [documentação sobre cenas](https://docs.godotengine.org/en/4.6/tutorials/best_practices/scene_organization.html).

## Editar uma tela

Abra a cena `.tscn` correspondente em `game/ui/screens/` ou `overlays/`. As telas têm **prévia no editor**, construída em um contexto isolado, sem salvar o progresso. No Inspector da raiz, altere **Prévia no editor → Preview Day** para visualizar outra jornada, de 0 a 4, e **Preview Difficulty** para visualizar fácil, médio ou difícil.

A composição dos elementos visuais fica no script ao lado da cena. A função `build()` reúne os textos e os retângulos; `_label`, `_button` e `_panel` mantêm a aparência consistente. Os elementos da prévia são gerados e não devem ser arrastados como edição permanente: altere os valores no script. Uma modificação estrutural de interface fica localizada na tela correspondente, sem misturar regras do jogo.

A área lógica é **1440 × 900**. `Rect2(x, y, largura, altura)` define a posição nessa área, e a Godot escala proporcionalmente. Formatos de monitor diferentes usam barras para preservar a composição. Mantenha textos dentro de seus retângulos e execute a revisão com capturas ao mudar fontes, frases longas ou posições.

`ui_factory.gd` contém a paleta e os estados normal/hover/pressionado/foco/desabilitado. O tabuleiro e a ilustração têm cores próprias próximas de seus desenhos. As fontes de título usam fontes do sistema com alternativas; podem variar em outra máquina.

## Editar um puzzle

Cada entrada de `DAYS` em `campaign_data.gd` contém:

- `width`, `height`: dimensões da grade.
- `path`: uma rota válida em coordenadas `[coluna, linha]`, começando em zero. Cada passo precisa ser vizinho ortogonal do anterior. A saída fica na coluna esquerda e a chegada na direita.
- `checks`: células obrigatórias que já pertencem ao caminho.
- `bridge`: uma célula reta do caminho para a travessia fixa do rio, ou `[]`.
- `packages`: clientes e encomendas dessa jornada.

O modelo cria as peças a partir da rota e embaralha suas orientações. Terminais e ponte são fixos. A solução declarada permite dar dicas, mas **outras rotas válidas também são aceitas**. Evite passar duas vezes pela mesma célula e não coloque uma curva na ponte.

Para mudar uma fase, edite esses campos e rode `test_campaign.gd` e `test_journey.gd`. O primeiro cobre as rotas originais; o segundo monta os três modos em 50 códigos cada. Todas as conexões e capacidades precisam permanecer válidas. Ao acrescentar jornadas, revise também a faixa visual da campanha, as expectativas de quantidade dos testes e a compatibilidade dos salvamentos. A faixa foi desenhada para cinco jornadas; ampliá-la exige redistribuir seus retângulos ou usar rolagem.

## Editar dificuldades, gestão e replay

`difficulty_data.gd` reúne nomes, descrições, franquias de dicas, intervalos de manutenção e proporção de peças distratoras. `journey_planner.gd` parte do conteúdo base sem modificá-lo, acrescenta clientes, cria desvios seguros e usa um RNG local alimentado pelo código de viagem. O mesmo modo e código reconstroem exatamente os dados, incluindo após carregar o progresso.

`station_operations.gd` guarda embalagens, gelo, desgaste e prioridade. Custos, lotes e limites ficam no início desse arquivo. `Campaign.manage()` coordena compras com o caixa: a parte não paga vira dívida liquidada na chegada. `campaign_save.gd` valida todos os dados antes de trocar o estado da campanha. O checkpoint inclui estoques e frota para repetir um turno sem carregar consumo parcial.

A tela de escolha fica em `ui/screens/journey_setup`; o quadro de gestão fica em `ui/overlays/station_operations`. Para acrescentar uma tarefa, mantenha estado/regra no modelo, ação no controlador e apresentação na tela. Revise também persistência, checkpoint e testes.

`region_content.gd` acrescenta ambiente e detritos sem alterar o RNG de pesos/filas. Não coloque obstruções em terminais ou pontes fixas. Limpeza e histórico pertencem a `TrackPuzzle`; a cena desenha esse estado e respeita `reduced_motion`.

`MunicipalProposal` herda a geometria do puzzle, com colocação/remoção de peças, parque, orçamento e histórico próprios. `ROUTE` fornece uma solução para sugestões e `PROTECTED` define o parque. Rotas alternativas válidas são aceitas. Ajuste mapa e orçamento juntos e rode `test_municipal.gd`. A fase `proposal` mantém a aprovação na tela e só entra no turno final após o botão de retorno. O formato de save 3 inclui plano e alvará; migrações ficam em `campaign_save.gd`.

Painéis decorativos e a raiz do balcão usam `MOUSE_FILTER_IGNORE`. Uma camada de tela inteira com `STOP` pode bloquear a oficina mesmo sendo invisível. Mantenha os controles interativos como filhos e execute `test_display_input.gd`: ele usa eventos reais do Viewport e verifica tamanho e modo efetivos da janela. No editor incorporado, a Godot controla a janela hospedeira; as opções explicam a necessidade de execução independente.

`record_book.gd` registra apenas finais completos e usa o identificador da partida para impedir conclusões duplicadas. Código de viagem e identificador são diferentes: repetir um código inicia uma partida nova.

## Editar clientes, fretes e trens

Uma encomenda válida precisa de `client`, `item`, `weight`, `role`, `address` e `dialog`. Os serviços são `postal`, `frio` e `carga`. `declared_weight` é opcional e permite que o peso informado pelo cliente seja diferente do peso real da balança.

Uma encomenda a devolver também tem `invalid`, com a explicação da correção, e `return_reason`: `address` para endereço incompleto ou `unsafe` para material perigoso. O jogador decide se autoriza ou devolve e escolhe a justificativa. Cargas válidas somadas por serviço precisam caber na capacidade de `TRAINS`.

`STATIONS` e `TRAINS` ficam no início do arquivo. `fare()` calcula tarifa da jornada + C$ 2 por kg + C$ 6 para refrigerados. Se mudar a fórmula, atualize também a explicação no balcão, no manual e os testes de contabilidade. A receita só entra no caixa após a entrega.

## Editar a arte dos personagens

Os cinco PNGs em `game/art/characters/` são cópias byte a byte dos originais. `character_library.gd` define o catálogo e as regiões dos retratos com `AtlasTexture`. Os arquivos não foram retocados; a interface apenas os enquadra.

`BaseView._portrait()` controla tamanho, escala e recorte. O modo de expansão precisa ser definido antes de atribuir a textura e o tamanho, para evitar que a dimensão mínima do PNG expanda o controle. Há verificações de tamanho, limites e sobreposição de retratos na revisão da interface.

## Editar sons e preferências

Substitua WAVs mantendo os nomes e abra a Godot para reimportar. Os efeitos usam vozes separadas para que cliques não cortem confirmações. Música e ambiente ficam em canais próprios; o som de trilhos acompanha a viagem. O botão **Testar efeitos** ajuda a conferir o volume.

`python tools/generate_audio.py` recria os 21 sons originais com a biblioteca padrão do Python. **Esse comando sobrescreve os WAVs gerados**; não o execute depois de substituí-los por seus próprios sons, a menos que queira restaurar os originais. Os WAVs atuais são PCM de 16 bits e usam importação sem compressão.

Os recordes usam `user://trilhos_records_v1.json`. As preferências são carregadas de `user://trilhos_settings.cfg`. O progresso usa `user://trilhos_do_amanha_v1.json`, com gravação temporária e validação antes de aplicar os dados. A nova conferência mantém compatibilidade com o progresso da primeira versão de Trilhos do Amanhã. Alterações profundas de regras devem ter uma migração ou uma nova versão explícita de salvamento.

## Verificar e exportar

No PowerShell, passando o caminho da sua Godot:

```powershell
.\tools\verify_project.ps1 -GodotPath "M:\Documentos\Godot_v4.6-stable_mono_win64\Godot_v4.6-stable_mono_win64_console.exe" -Capture -Export
```

Sem `-Capture`, os testes rodam sem janela. Com `-Capture`, a interface passa pelos botões, testa as resoluções/tela cheia e gera capturas em `docs/screenshots/`; o áudio usa o driver padrão. Se o computador não tiver uma saída de som disponível, passe `-AudioDriver Dummy` para revisar renderização e recursos sem reprodução audível. Isso é uma opção do teste; a distribuição continua usando o driver de som normal. `-Export` cria o executável Windows e chama `verify_distribution.ps1`: as três campanhas são revisadas no pacote exportado, a partir da pasta temporária, seguidas da inicialização standalone. Os logs ficam em `build/`. Os testes usam salvamentos próprios e não alteram a partida do jogador.

Para formatar GDScript opcionalmente, instale `tools/requirements-dev.txt` e execute `python tools/format_gdscript.py`. Com `--check`, ele apenas confere. O protótipo é excluído dessa ferramenta. A configuração usa tabs, UTF-8, LF, funções separadas e quebras de linhas coerentes com o [guia de estilo da Godot](https://docs.godotengine.org/en/4.6/tutorials/scripting/gdscript/gdscript_styleguide.html); `.editorconfig` ajuda outros editores a manter o padrão.

O editor pode reconstruir a pasta `.godot/`. Já os arquivos `.gd.uid` e os metadados `.import` acompanham os recursos no versionamento para manter suas identidades e escolhas de importação. Não edite a pasta `.godot/imported/`.
