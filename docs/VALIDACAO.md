# Validação da entrega — recuperação do vale e prefeitura

Verificação de 22/10/2026, Godot 4.6 estável, Windows, Compatibility/OpenGL e GeForce RTX 3060.

| Verificação | Resultado |
| --- | --- |
| Regras, campanha original e persistência | 1.412 verificações, zero falhas |
| Jornada, três modos, gestão, economia, replay e migrações | 6.106 verificações, zero falhas |
| Recuperação das vias, detritos e entrada do tabuleiro | 908 verificações, zero falhas |
| Projeto municipal, orçamento, parque, histórico e aprovação | 30 verificações, zero falhas |
| Balança com cliques pelo Viewport | 17 verificações, zero falhas |
| Entrada real e configurações sem janela | 85 verificações, zero falhas |
| Entrada real e modos efetivos do Windows | 114 verificações, zero falhas |
| Preferências e recursos de áudio sem janela | 52 verificações, zero falhas |
| Reprodução pelo driver real do Windows | WASAPI, 59 verificações, zero falhas |
| Prévias no editor | 13 cenas, início/fácil e final/difícil, zero erros de script |
| Três campanhas pelos controles, sem janela | 8.197 verificações, zero falhas |
| Três campanhas com renderização real | 8.364 verificações, zero falhas |
| Conteúdo exportado fora da pasta do projeto | 8.197 verificações de interface, zero falhas |
| Solvabilidade gerada | 3 modos × 5 fases × 50 códigos: 750 combinações |
| Rotas originais | 5 fases × 30 sementes: 150 combinações |
| Campanhas concluídas | Fácil: 14 entregas; médio: 17; difícil: 21. Duas devoluções por modo |
| Recuperação financeira | Campanhas completas começando cada turno com caixa zero |
| Artes originais | Cinco PNGs ativos comparados por SHA-256, idênticos aos originais |
| Interface | 138 capturas; textos, balança, maquete e retratos conferidos |
| Vídeo | Sete resoluções efetivas, tela cheia/janela, bordas e F11 |
| Exportação Windows release | Conteúdo incorporado, 116.819.248 bytes |
| Executável independente | Inicialização sem janela e em janela; fechamento WM_CLOSE, saída zero |
| Formatação e diff | Scripts formatados; git diff --check aprovado |

## Jornada e interações

A revisão completa as cinco jornadas nos três modos: pesar, perguntar endereço, conferir segurança, justificar devoluções, calcular frete, escolher composição, registrar, limpar a via, alinhar trilhos, repor materiais, revisar frota, selecionar prioridade e liberar viagens. Confere balanços, melhorias, recuperação de derrota, final, recordes e replay sem duplicação.

A audiência municipal é concluída nos três modos colocando peças com eventos do Viewport. O teste apresenta um plano incompleto, confere ausência de penalidade, monta cada forma/giro, obtém o alvará e retorna ao turno final. O modelo testa parque, peças soltas, orçamento, desfazer, limpar mesa, sugestões, JSON e contadores inválidos.

O teste dedicado de entrada envia mouse pelo hit testing e teclado pelo Input, sem apenas emitir pressed. Confere primeiro clique limpando/segundo girando, giro inverso, Q/E, Ctrl+Z, botões, pesagem e leitura compacta. Pausa, configurações e popup nativo não deixam eventos vazarem para a via, inclusive durante chuva. A execução gráfica confere os sete tamanhos efetivos e modos pelo menu e por F11.

## Persistência e composição

O formato 3 preserva fila, peso, cliente, frete, rota, detritos, estoques, desgaste, dívida, prioridade, melhorias, relatórios, mapa municipal e alvará. Foram exercitados saves antes/depois da aprovação e migração do turno final da versão 2, incluindo regravação no formato novo. Uma entrega antiga já iniciada não volta à audiência. Dados malformados e destino/trem incompatíveis são recusados atomicamente. Arquivos dos testes são próprios e não substituem o progresso do jogador.

A inspeção cobre floresta, tempestade, litoral, colheita, recuperação e mesa municipal. Verifica limites dos retratos, sobreposição de textos/controles e tamanho das cenas. Limpar é gratuito, recomeçar preserva limpeza e as dicas conseguem concluir os mapas. Uma rota alternativa válida não exige limpar detritos fora dela.

As opções identificam a prévia incorporada pela API da Godot e explicam o controle da janela pelo editor. Essa detecção não foi exercitada dentro de um editor incorporado real nesta rodada. A aplicação efetiva de vídeo foi testada em janela independente.

## Áudio e distribuição

Os 21 WAVs estão incorporados. Os testes verificam efeitos não silenciosos/sem clipping, loops, canais, volumes, mute e partida/pausa/chegada. WASAPI iniciou sem fallback ou erros de dispositivo. Os picos do AudioServer confirmaram sinal: música −37,3 dB, confirmação −27,1 dB, trem −38,3 dB, ambiente −52,1 dB e saída geral −44,5 dB. São janelas de medição distintas, não uma mixagem simultânea. Essa verificação confirma reprodução pelo driver, não uma avaliação sonora pelo ouvido.

O conteúdo empacotado foi carregado como pacote principal pelo motor Godot, com o teste externo na pasta temporária do Windows, sem acesso de fallback aos fontes do jogo. As três campanhas foram concluídas. O executável independente foi iniciado separadamente e fechado pelo evento normal da janela. Não houve erros de script, recursos ausentes ou avisos nesses testes finais.

Logs em build/: campaign, restoration, municipal, journey, parcel_scale, display_input, display_input_rendered, settings_audio, audio_rendered, view_previews, interface, interface_rendered, distribution_campaign, distribution_startup e release_window_startup.

## Repetir

    .\tools\verify_project.ps1 -GodotPath "M:\Documentos\Godot_v4.6-stable_mono_win64\Godot_v4.6-stable_mono_win64_console.exe" -Capture -Export

Sem dispositivo de áudio, -AudioDriver Dummy permite testar a renderização; não confirma saída sonora real. A entrega verificada é Windows x86_64. Os cenários passaram sem falhas de gameplay; isso não é uma garantia contra qualquer bug em qualquer máquina. Aprendizagem, duração e dificuldade percebida continuam sujeitas a partidas humanas.
