# Análise do protótipo e decisão de reconstrução

> Este documento registra a decisão original. As mudanças seguintes estão na [revisão de 22/10/2026](REVISAO_2026_10_22.md).

## O que existia

O projeto anterior tinha aproximadamente 6.400 linhas de GDScript distribuídas entre dois grandes controladores de tela, um gerenciador global, diálogos e dados de duas regiões. A proposta combinava construção livre de malha, contratos recorrentes, telefone discado, papéis arrastáveis, manutenção, gangues, fiscalização, empréstimos e triagem de caixas.

A leitura das cenas, dados, funções e fluxos centrais mostrou que o trabalho de reparar essa estrutura seria maior do que construir um ciclo menor, voltado ao pedido atual.

## Problemas que orientaram a mudança

- O mapa construía caminhos livremente e simulava contratos. Não havia o puzzle de girar peças de trilho solicitado na referência.
- A triagem aprovava ou rejeitava uma carga, mas não realizava a sequência endereço → tarifa → trem → entrega. A aprovação creditava o resultado financeiro imediatamente.
- Havia muitas dependências entre flags, chamadas, mapas, contratos e encerramentos de dia. A fila podia sobreviver ao fim do turno enquanto novos lotes eram gerados, dificultando uma meta curta e previsível.
- Os controladores de mapa e escritório misturavam apresentação e regras em mais de 4.000 linhas. As telas tinham posições fixas pensadas para 1920 × 1080 e muitos elementos competindo pela atenção.
- A vitória vinha de atingir uma meta de caixa. Não havia uma campanha curta com uma sequência narrativa que concluísse a disputa pela região.
- O `project.godot` recebido não definia a cena inicial. A referência da cena antiga ao script principal também usava uma capitalização diferente do arquivo, o que prejudicava a portabilidade.

## O que foi preservado

A premissa do neto e da ferrovia do avô, os nomes Bear e Badger, a necessidade de organizar a companhia e a rivalidade regional. Os scripts e cenas anteriores foram transferidos sem reescrita para `prototype/original/`, junto da configuração original e de cópias das artes. As artes da raiz foram arquivadas em `prototype/source_assets/`, e as versões históricas em texto ficaram em `prototype/history/`. A revisão posterior criou uma ilustração própria da estação, com a identidade da Companhia do Vale. Os cinco PNGs originais dos personagens foram reincorporados ao jogo ativo em `game/art/characters/`, sem alteração dos arquivos.

Uma `.gdignore` no diretório externo do protótipo evita que os seus scripts antigos sejam registrados no jogo novo. Isso também impede conflitos de classes e referências ao autoload antigo. O projeto principal não executa o gerenciador anterior.

## A versão nova

A escolha foi uma campanha autoral de cinco jornadas, com um tabuleiro por jornada e um balcão que mostra somente a etapa atual do atendimento. O tabuleiro segue a ideia de conectar trilhos girando peças, com caminhos válidos, distratores, pontes fixas e postos de passagem. Qualquer rota fisicamente conectada que satisfaça os postos é aceita; o trem percorre a rota construída pelo jogador.

A campanha aumenta gradualmente a dificuldade e apresenta três especialidades de trem, duas situações de devolução, cálculo de frete, limites de carga e investimentos que reduzem a repetição do atendimento. A disputa com a Atlas é resolvida no desfecho: as comunidades escolhem a Companhia do Vale para o contrato regional.

As escolhas de simplificação foram deliberadas: pesos inteiros, ausência de cronômetro, instruções visíveis, erros corrigíveis, dicas ilimitadas e recuperação do turno. O resultado é um jogo pequeno e completo, com espaço para ampliar conteúdo sem trazer de volta os sistemas que dispersavam o protótipo.
