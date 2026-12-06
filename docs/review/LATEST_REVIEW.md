# Parte 5 · O Centro / Amanita e os finais (2026-12-06)

Esta branch (`feature/parte5-centro`) parte da `feature/parte4-mercado`.

O que entrou:
- **Seis salas:** delírio, eco, câmara secreta da Oxalis atrás de uma tábua podre.
- **Mecânicas:** delírio de escala (só o desenho), eco de input (golpe fantasma no lugar original), Oxalis Roxa (C) e sinestesia na fase III.
- **Amanita:** três fases e a fala de 20%, que se fecha ao ser interrompida. A percepção (memórias de toda a jornada) libera uma visão e a fala longa.
- **Finais:** a escolha leva ao final bom ou ao ruim, em cartões com paisagem e créditos.
- **Áudio:** 25 arquivos com `.import`.
- **Arte** gerada.
- **Suíte** `tests/parte5_centro.gd`.

Evidência produzida aqui, sem o motor:
- **Sintaxe:** gdparse em tudo.
- **Layout:** `verify_rooms.py` sem falhas.
- **Clímax dos avisos medido:** 1,37 s (catálogo: 1,36).
- **Camadas:** cada camada tem a mesma duração da base (centro 41,143 s; amanita 57,600 s).

A revisão independente (estática) apontou um bloqueio, já corrigido nas partes 4 e 5:
- **Constante repetida:** `const Art` repetia uma constante do `world.gd`, o que impede a compilação no Godot 4. Renomeada para `MercadoArt` e `CentroArt`.

Outras correções:
- **Fala:** a arena é limpa quando a fala começa e quando a escolha é feita, para que se defender de um esporo não feche a chance de poupar a Amanita.
- **Rotação:** a rotação da fase III agora aparece (`ignore_rotation` desligado).
- **Perigo:** a camada de perigo continua tocando na fase III.
- **HUD:** passa a mostrar a Oxalis assim que ela é colhida.

Limites:
- **Godot não executado.** As suítes não rodaram aqui.
- **Antes do merge:** rode `python tools/check_project.py` e jogue a luta toda, incluindo os dois finais.
- **Finais:** são cartões estáticos, não cutscenes.

---

# Parte 4 · Antigo Mercado / Irmãs Amanita (2026-12-06)

Pedido: implementar as fases 4 e 5, uma por PR, com as boas práticas da main, da última branch do Diogo (parte 3), da do João (`feature/intro-textos-gdd`: salas estilo Hollow Knight, santuário, HUD, sem textos narrando golpes) e da do Gustavo (já integrada na main).

Esta branch (`feature/parte4-mercado`) parte da branch do João, com a parte 3 atual (chão do moinho) integrada.

O que entrou:
- **Base das fases em salas** (`scripts/fases/`).
- **Parte 4 completa:** seis salas, frutos com cheiro honesto, sala faminta, pratos da balança, tábuas, chefe duplo e a Coroa-de-Cristo.
- **Áudio:** 34 arquivos gerados, com `.import`.
- **Pixel art** gerada.
- **Verificação de layout:** `tools/verify_rooms.py`.
- **Suíte** `tests/parte4_mercado.gd`.

Evidência produzida aqui, sem o motor:
- **Sintaxe:** gdparse em tudo.
- **Layout:** `verify_rooms.py` passou nas 91 checagens.
- **Clímax dos avisos medido:** todos entre 1,33 e 1,37 s (catálogo: 1,36).
- **Camadas:** cada camada tem a mesma duração da base (mercado 42,667 s; irmas 53,333 s).

A revisão independente (estática) não achou bloqueio no jogo. Correções aplicadas:
- **Teste travaria:** o fruto do portão ficava a 30 px do início e era comido sem ser visto. Agora fica em x 300.
- **Cura infinita:** os frutos voltavam a cada entrada na sala. Agora ficam comidos até morrer ou trocar de capítulo.
- **Aviso repetido:** a recusa do dash faminto tocava a cada quadro. Agora toca uma vez por toque.
- **Irmãs sobrepostas:** se ficassem no mesmo x, não se separavam mais. Corrigido.
- **Aviso vazio:** o aviso de chegada vazio aparecia por 5 s. Agora não aparece.
- **Teste instável:** o teste da fome podia oscilar com um inimigo atacando no meio. Corrigido.

Limites:
- **Godot não executado.** As suítes não rodaram aqui.
- **Antes do merge:** rode `python tools/check_project.py` e jogue a fase.
- **Arte e balanceamento:** ainda não passaram por playtest.

---

# Parte 3 · rodada 2 (2026-12-04): áudio ausente, plataformas e travessia

Pedido do usuário depois de testar:
- áudio ausente;
- plataformas iguais e sem sentido;
- transição 1 → 3 ruim;
- pouco dinamismo de posição e textura.

O que mudou:
- **Áudio ausente:** os 27 áudios novos não tinham `.import`. Gerei os `.import` no mesmo formato do repo (`dest` com o md5 do caminho, conferido contra um arquivo existente). O Godot completa o import ao abrir o projeto ou pelo `jogar.cmd`.
- **Fase redesenhada:**
  - chão próprio por região e plataformas tipadas, com função anotada em `level_campos.gd`;
  - 6 tábuas podres e 2 plataformas móveis (carroça no cabo e elevador de grãos);
  - desníveis com função (poço de debulha, vala, poço do moinho);
  - silhuetas de fundo por região e nome da região ao entrar.
- **Travessia:** mapa do reino com trajeto animado, região da parte 2 em névoa, falas e título da fase.
- **Verificação estática:**
  - gdparse em tudo;
  - script de alcance: todas as plataformas são alcançáveis, e memórias, focos e inimigos estão apoiados;
  - prévia aproximada em Python do layout.
- **Testes:** a suíte `parte3_campos` ganhou checagens de travessia, tábuas, elevador, tipos de plataforma e focos de luz sem inimigos por perto.
- **Segunda revisão independente:** nenhum bloqueio. Corrigidos: inimigos perto de três focos de luz; save antigo da parte 3 com ponto que não é mais foco (vai para o mais próximo); tábua cedendo com o druida no chão vizinho; texturas do chão regeneradas a cada renascimento (agora em cache, sem travar a tela).

Limites: o Godot continua não executado neste ambiente. A arte do chão e das plataformas foi conferida só pela prévia em Python; falta captura real no motor.

---

# Parte 3 · Campos de Cultivo / Claviceps (2026-12-04)

Pedido: criar a fase da parte 3 completa, seguindo o GDD v2, a ata de 27/10 e o padrão do projeto. A parte 2 está com outro membro do grupo, então as mudanças nos arquivos compartilhados são só ganchos.

O que entrou:
- **Capítulos:** `scripts/chapters.gd` define os capítulos 1 e 3, e a parte 2 entra entre eles.
- **Fase:** `scripts/parte3/` traz dados, mundo, chefe, arte gerada e fundo.
- **Áudio:** 27 arquivos novos, gerados por `tools/audio_gen/{compose_parte3,parte3_sfx}.py`.
- **Teste:** suíte `tests/parte3_campos.gd`, já no runner.
- **Documentação:** `docs/fases/parte3_campos_de_cultivo.md`.

Evidência produzida aqui, sem o motor:
- **Sintaxe:** gdparse em todos os .gd.
- **Alturas:** degraus do chão de no máximo 72 px, conferidos por script; memórias, lótus e passagem apoiadas em superfícies.
- **Clímax dos avisos medido:**
  - tell_coro 1,37 s, tell_chuva 1,36 s, tell_ceifa 1,37 s (catálogo: 1,36);
  - tell_grande_coro 1,81 s (catálogo: 1,8).
- **Camadas e loops:** cada camada tem a mesma duração da base (campos 45,714 s; claviceps 60,000 s). As emendas não têm salto anômalo; o HF alto na emenda do combate vem do taiko no tempo 1.
- **Revisão:** revisor separado com análise estática; as constatações e correções estão abaixo.

O revisor separado não encontrou bloqueio: nada que impeça compilar ou rodar, e todos os ataques são desviáveis com as constantes do druida. Correções aplicadas a partir do relatório:
- **Chuva atravessava galhos baixos.** Ficar sob um galho baixo não protegia da chuva da trilha. Agora o grão para na superfície e não fere quem está embaixo.
- **Pulso magenta do Cordyceps no grande coro.** O desenho do pulso agora depende de `cordyceps_tells`; o grande coro usa explosão lilás.
- **Eco do corista inaudível perto do centro da tela.** O eco era espelhado em torno da câmera, então um corista no centro ficava com o eco quase no mesmo lugar. Agora o espelho é em torno do druida, a pelo menos 200 px; a arena continua espelhando na borda oposta.
- **Ajustes menores:** `tell_log` limitado a 64 entradas; altura dos colmos com `posmod`.
- **Layout da vitória da parte 1:** conferido, os botões cabem na moldura.

Limites:
- **Godot não executado.** A suíte `parte3_campos` e as demais não rodaram aqui.
- **Antes do merge:** rode `python tools/check_project.py` e jogue a fase (`-- --parte3`).
- **`.import` dos áudios novos:** são criados no primeiro import.
- **Arte procedural e balanceamento:** ainda não passaram por playtest.

---

# Áudio integrado — ata de 27/10 (2026-11-10)

Pedido: fazer as tarefas de áudio da ata, integradas ao jogo e coerentes com as demais frentes (lótus/oração, memórias no cenário, regiões, chefes) e com o GDD v2.

O que mudou:
- **Catálogo e diretor:** scripts/audio_cues.gd e scripts/audio_director.gd.
- **Integração:** main/world/player/boss, apenas com sinais aditivos. Física, quadros e saves continuam idênticos.
- **Arquivos:** 109 em assets/audio, com gerador determinístico em tools/audio_gen.
- **Documentação e teste:** docs/AUDIO_MAP.md, com a lista por cenário e função, e a suíte tests/audio_director.gd no runner.
- **Contratos preservados:** Master no índice 0; Main.ambience, Main.sfx, play_sound e world.sound; World sem Main (áudio nulo).

Evidência produzida neste ambiente, sem o motor:
- **Sintaxe:** gdparse (gdtoolkit 4.3.3) em todos os .gd.
- **Assets:**
  - clímax dos 7 avisos medido em 1,36–1,37 s no chefe e 0,59–0,62 s nos inimigos, como previsto;
  - camadas com o mesmo número de amostras da base (4/4);
  - emendas dos loops sem salto anômalo (OGG decodificado, comparação com a vizinhança);
  - loops curtos em WAV com chunk smpl, porque o Vorbis gerava erro de início de stream;
  - loudness: menu −19, trilhas −21/−22, ambientes −27/−28 LUFS.
- **Harmonia:** 72–99% da energia nas notas do acorde nas faixas de exploração e de flor.
- **Trilha do chefe:** 3,3% de energia fora da escala na fase I. A caixa (antes Fá#/Mi) foi reafinada em Ré/Lá e os taikos passaram a seguir a fundamental do acorde. Os 9,8% fora da escala na camada da fase II vêm do glide de afinação dos taikos.

Revisor separado (análise estática, sem motor) fez três constatações. Não encontrou erro de compilação GDScript, e as APIs e assinaturas do Godot 4.7 foram conferidas.

Dois bugs confirmados e corrigidos:
- **Catálogo dos loops:** apontava loops/*.ogg, mas os arquivos são .wav. As pistas de memória, lótus, oração e mosca ficariam mudas, e a suíte audio_director falharia.
- **Zumbido das moscas:** era indexado por inimigo sem checar limites. O stationary_prayer esvazia `enemies`, o que gerava SCRIPT ERROR a cada quadro. Agora o zumbido sem dono é descartado.

Ajustes menores:
- o parâmetro `seed` foi renomeado;
- o canto da oração pausa com o jogo;
- o teste chama `zone_at` estaticamente.

O revisor também percorreu cada passo do teste contra level_data e os tempos a 60 fps, sem achar fragilidade.

Limites: o Godot 4.7.2 não pôde ser baixado nem executado neste ambiente. Por isso:
- a importação, as 22 suítes do runner e o próprio audio_director não foram executados;
- os .import dos novos áudios ainda não existem.

Antes de mesclar na main é preciso executar `python tools/check_project.py --godot ...` e versionar os .import gerados. Não houve audição humana; os timbres de voz/coro são os mais artificiais. Launch_Game.ps1 -PrepareOnly e resource_visibility no checkout real ficam para a máquina do usuário.

# Integração do menu original — 2026-10-27

Pedido: conservar o menu já existente na main e conectá-lo ao jogo atual. Scenes/main_menu.tscn mantém a imagem, fontes e composição originais; Fonts/Textures/icon não têm diferenças em relação à main. O fundo rola à esquerda20px/s, usa escala uniforme e repetição pela largura renderizada, cobrindo toda a janela. Start/Continue iniciam a jornada, Settings controla volume/tela cheia, Credits/ajuda/saída funcionam. Main remove a cena e seu CanvasLayer antes do jogo ou da ajuda e a recria ao retornar. Configurações não gravam progresso. Scenes é a capitalização única.

Testador separado executou as476 verificações anteriores e42 casos do menu em namespace isolado. Casos incluem disponibilidade de Continue, checkpoint/memórias/flor, pausa/retomar/menu, descarte do fundo, volume real, conexão de tela cheia, cobertura/repetição e save QA intacto. Em headless, tela cheia tem guarda explícita: esse teste não comprova comportamento de monitor. As11 capturas renderizadas cobrem menu em dois tempos, Continue, Settings, Credits, ajuda, gameplay, pausa, retorno e janela960x540. Automação e capturas não são playtest humano de conforto.

Rodada final única:518/518 em21 suítes, importação e todas as suítes com exit0; código-fonte inalterado durante os testes. Revisor separado examinou as11 capturas e aprovou a integração sem bloqueantes (menu_original/VISUAL_REVIEW.md). Limites: dois instantes não certificam suavidade ou emenda após o ciclo completo; resize amostrado apenas16:9.

No projeto pessoal: importação via Launch_Game.ps1 -PrepareOnly retornou IMPORT_READY; teste somente leitura resource_visibility passou56/56. Jogo iniciado via launcher e processo conferido. Nenhum save pessoal foi sobrescrito. Backup dos arquivos substituídos em docs/review/github_publish/menu_original/before no ambiente de desenvolvimento.

A revisão16 abaixo continua descrevendo o gameplay preservado. Somente scripts/main.gd mudou entre as duas publicações; scripts de atores, cenário, combate, mapa e assets ativos permaneceram idênticos. A main do GitHub permanece intacta até decisão de merge.

# Revisão16 — bordas, combate e derrota do Cordyceps

Entrega concluída em2026-10-27; implementação/capturas iniciadas em2026-10-26. Godot4.7.2.

## Resultado

Bordas antes encerravam UV do solo em laterais retas sem contorno; musgo terminava em fase aleatória e a linha superior se separava das pontas. terrain/soil agora usam perfil de falésia interno4–12px em grade4px, contorno escuro e caps reais15nativos que preservam raízes inteiras. Topos/colliders/Level13032/câmera intactos. FlorestaV5 e arte anterior preservadas. Limite: raízes interiores encontram a borda acabada; não foram pintadas terminações únicas para cada falésia.

Luta conserva quatro padrões, com avisos próprios(raízes/esporos/pulso/mandíbulas), alvo anunciado travado, fan simétrico saindo do lado correto, pulso evitável por salto/dash e janela de fase0.9s que cancela ameaças anteriores. Recovery fica exposto no local em vez de deslizar até990. Não aumenteiHP como substituto de melhorar o combate.

Morte separa segurança imediata de recompensa: death_started limpa projéteis/perigos e status; chefe deixa de atacar, seis poses físicas mostram o colapso por2.6s e defeated libera a recompensa depois. Restos permanecem visíveis e ancorados. Lótus/fragmento aparecem ao lado260px com fallback de parede, preservando corpo visível. Oração da recompensa mantém posição atual/orientação e só então salva.

Artista separado criou cordyceps_death_sheet_v1.png via imagegen integrado; recortes/escala uniforme/canvas112x96/pivô56,88 e prompts em art/boss_death_v1/. Integração em pixel_art/boss/world; novos rasters anteriores não foram sobrescritos. Texturas vivas anteriores permanecem idênticas.

## Evidência e revisão

Novo teste boss_encounter primeiro falhou no runtime anterior(9/21); implementação passou28/28 e recebeu mais um assert para recompensa ao lado do corpo:29/29. verify ganhou espera da derrota assíncrona e usa reward_position. Testador separado:427/427 em18suítes +27/27geometria +22/22counterplay =476/476. Raízes por movimento, pulso por salto+movimento, mandíbulas/esporosfaseII ambos lados por dash com input real, sem invulnerabilidade artificial ao fim; vulnerável junto ao colapso sem dano, oração ambos lados no local e cadáver persistente.

Triangulação usa cópia em memória do código real, sem mudar runtime: cinco chains da trilha+arena, arestas ortogonais não nulas,UV global, área dos triângulos exatamente igual e recuo<=12. Guardas de namespace antes de save; fonte/snapshot sem mudanças ou divergências.43texturas anteriores(41herói+2guardião) mantêm SHA/dimensões/pivôs da revisão15. Importação inicial da cópia encerrou0xC0000005 sem erro de script; repetição0, causa nativa não estabelecida, amboslogs preservados. Todas suítes/helpers subsequentes0. Launcher incremental aprovado.

Revisor separado inspecionou15cenas de terreno por amostras críticas e21quadros do chefe, mais2suplementos de esporos em voo. Bordas, seis poses, apoio, restos, recompensa posterior e emissão frontal espelhada aceitos semP1/P2 visual confirmado. Logs de captura/importação0; sequência CSV comstate/death_elapsed/reward. Parecer em borders_boss/VISUAL_REVIEW.md. Dispersão completa dos esporos e fluidez contínua ainda dependem de playtest humano, não comprovados por fotos espaçadas.

No checkout real, Launch_Game.ps1 -PrepareOnly retornou IMPORT_READY e resource_visibility.gd56/56exit0. Progresso pessoal não sobrescrito. Backup aprovado e pacotes anteriores preservados. Jogo aberto via launcher após conferir ausência de instância pessoal. Histórico revisão15 em REVIEW_V15_ART_COHESION.md.
