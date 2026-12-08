# Parte 3 · Campos de Cultivo → Claviceps, o Coro Envenenado

Terceiro confronto do GDD v2. É o chefe da **audição**: a música mente antes do golpe forte e o som direcional engana. O sinal visual verdadeiro marca o instante real do golpe. A recompensa é a **Lavanda**, que revela a direção real dos ataques.

Referência temática: o *Claviceps purpurea* (esporão-do-centeio). O fungo cresce no lugar da semente; pão feito com grão contaminado causou surtos de ergotismo, com alucinações e "danças". As memórias contam essa história sem nomear a doença.

Como jogar direto: `godot --path . -- --parte3` (trilha) ou `-- --parte3-arena` (chefe). No jogo normal, a tela de vitória da parte 1 tem o botão **Seguir viagem**, que abre a travessia até a parte 3.

## Arquivos

| Arquivo | O que é |
|---|---|
| `scripts/chapters.gd` | Lista de capítulos: script de mundo, textos do HUD, chefe, recompensa e vitória. A parte 2 entra aqui |
| `scripts/parte3/level_campos.gd` | Dados da fase, no mesmo contrato de `level_data.gd`: chão, galhos, regiões, inimigos, memórias, lótus, chuva |
| `scripts/parte3/world_campos.gd` | Mundo da fase. Estende `world.gd` e acrescenta coristas, chuva, memórias como objeto e os golpes do chefe |
| `scripts/parte3/boss_claviceps.gd` | O chefe, com o mesmo contrato de sinais de `boss.gd` |
| `scripts/parte3/claviceps_art.gd` | Pixel art em grade nativa do estilo A (chefe, 6 poses de colapso, 6 objetos de memória). **Gerado** por `tools/art_gen/parte3_art.py` |
| `scripts/parte3/campos_backdrop.gd` | Fundo de fim de tarde com colinas, o moinho parado e silhuetas por região |
| `scripts/parte3/campos_props.gd` | Chão por região e plataformas tipadas (arte gerada), plataformas móveis e tábuas podres |
| `scripts/chapter_transition.gd` | Travessia entre fases (mapa do reino, trajeto e falas) |
| `tools/audio_gen/compose_parte3.py`, `parte3_sfx.py` | Geradores das trilhas, efeitos, ambientes e loops da fase |
| `tests/parte3_campos.gd` | Suíte headless (está no `tools/check_project.py`) |

O que mudou nos arquivos compartilhados: só ganchos aditivos. `world.gd` passou a ter `Level`, `boss_script`, textos e áudio como variáveis que outra fase sobrescreve; `terrain.gd` e `soil_layer.gd` recebem o `Level` do mundo; `audio_director.gd` ganhou `configure_level` e `zone_for`. A fase 1 continua com os mesmos valores de antes.

## Trilha (8 688 px, 4 regiões)

As alturas seguem as regras da fase 1: degraus de plataforma de até 76 px e degraus de chão de até 72 px. Tudo pode ser percorrido nos dois sentidos; o alcance foi conferido por script.

O chão e as plataformas têm **arte própria por região**, em `scripts/parte3/campos_props.gd`, gerada em grade nativa ×4. O desenho de raízes da floresta fica oculto nesta fase.

| Região | x | Chão | Desnível com função | Música / ambiente / passo / eco |
|---|---|---|---|---|
| Celeiro em Ruínas | 0–2172 | assoalho de tábuas e palha | poço de debulha com o 1º foco de luz, cruzado por tábuas podres | campos / campo / palha / celeiro |
| Campo de Centeio | 2172–4344 | restolho e terra arada | vala de irrigação (água) com a espiga | campos / campo / palha / campo |
| Moinho Silencioso | 4344–6516 | calçamento irregular de pedra sobre terra | poço do moinho com o saco, cruzado por tábuas podres | campos / moinho / terra / moinho; no poço: palha / celeiro |
| Eira do Coro | 6516–8688 | barro batido e lajes | eira de pedra elevada com o 4º foco de luz | campos / campo / palha / eira |

O fundo também muda por região: celeiros, palheiros e cercas, casas, e as estacas de debulha com fitas e a árvore seca.

### Plataformas: cada uma tem um tipo e uma função

| Tipo | Onde | Para quê |
|---|---|---|
| Fardos + viga do palheiro | Celeiro | Rota alta sobre o batedor até a memória do espantalho |
| Tábuas podres (×3) | Poço de debulha | Cruzar pelo alto. Cedem 0,55 s depois de pisadas e voltam em 3 s |
| Carroça | Pátio do celeiro | Abrigo: o cuspe do cuspidor passa por baixo |
| Cerca + passarela | Campo | Abrigo da chuva e rota sobre o corista |
| **Carroça de feno no cabo** (móvel) | Sobre a vala | Atravessar a vala sem descer até a lama |
| Torre do sino (zigue-zague) | Campo | Subir acima da chuva até a memória do sino |
| Abrigo de palha | Monte, eira (×2) | A chuva não passa |
| Andaime + **elevador de grãos** (móvel) | Moinho | O elevador é o único caminho até o topo, onde estão as pás (memória) |
| Tábuas podres (×3) | Poço do moinho | Cruzar pelo alto; quem cai encontra o saco de sementes |
| Fardo + forno | Eira | Subir ao forno, onde está o pão (memória) |

**Coristas** são cuspidores com coroa de esporão. O aviso deles toca centrado no bus Telegraph, com o clímax no golpe, e um **eco do coro** canta do lado espelhado em relação ao druida (a pelo menos 200 px), no mesmo instante. O brilho sobre o corista nunca mente. Na primeira vez aparece o aviso "O CORO MENTE · o eco vem do lado errado; confie no brilho".

**Chuva de esporão:**
- Nos dois campos marcados, a cada 2,4–2,8 s caem 3 ou 4 grãos, e um deles sempre cai sobre o druida.
- Cada grão para na **primeira superfície**, então quem está embaixo de passarelas e abrigos fica protegido.
- O aviso `tell_chuva` é verdadeiro e chega ao clímax quando o grão toca a marca, 0,9 s depois.

Ao entrar numa região, o nome dela aparece no centro da tela.

### Focos de luz (ata 2.2)

Os quatro focos ficam em (1380, 522), (3950, 490), (5950, 450) e (7250, 450), todos em lugares calmos. Orar salva; a lótus nunca move o druida.

### Memórias (ata 2.3: objeto + texto + sinal sonoro, sem brilho)

Cada memória é um objeto desenhado no cenário. De perto (até 160 px) aparecem três pontinhos que sobem e descem: é o sinal de interação, sem brilho extra.

| id | Objeto | Onde | Som |
|---|---|---|---|
| c3_espantalho | espantalho | (1080, 300), palheiro | memoria_palha |
| c3_espiga | espiga escura | (2850, 578), vala | memoria_palha |
| c3_sino | sino do campo | (3250, 202), topo da torre | memoria_sino |
| c3_moinho | pás do moinho | (5780, 202), topo do moinho (elevador) | memoria_madeira |
| c3_saco | saco de sementes | (5100, 578), poço do moinho | memoria_palha |
| c3_pao | pão compartilhado | (7735, 380), forno | memoria_sussurro |

## Travessia entre fases

A vitória numa fase leva à **travessia** (`scripts/chapter_transition.gd`), e não direto à próxima fase:
- **Mapa:** o mapa do reino em pixel art mostra as cinco regiões do GDD, e o druida anda pela estrada.
- **Falas:** no estilo da introdução. A fala de saída vem da fase anterior (`leaving_line`) e as de chegada da próxima (`arrival_lines`).
- **Regiões seladas:** uma região que ainda não está em `Chapters.ORDER` (hoje, a Floresta Distorcida da parte 2) aparece coberta de névoa. A estrada contorna essa região, com uma fala explicando.
- **Fim:** o título da fase aparece no fim. Esc pula.

Quando a parte 2 entrar em `ORDER`, a travessia 1 → 2 passa a levar o druida até a floresta, sem mudar este código.

## Chefe: Claviceps (200 de vida, fase II em 100)

Ciclo fixo, com um padrão por vez. As durações estão em segundos.

| # | Fase I | Aviso | Fase II | Aviso | Como desviar |
|---|---|---|---|---|---|
| 0 | **Coro**: uma onda para cada lado | 1,0 | duas ondas, 0,8 s entre elas | 0,85 | Pular cada onda (só fere no chão) |
| 1 | **Chuva**: 5 grãos nas marcas lilás | 1,0 | 7 grãos | 0,85 | Ficar entre as marcas |
| 2 | **Ceifa**: foice rasteira vinda da borda mais distante | 1,1 | igual, mas o **eco** canta da borda oposta | 0,95 | Pular quando a foice chega; o **pulso de luz na borda real** nunca mente |
| 3 | **Salto**: pula até o druida; onda dos dois lados no pouso | 0,9 | **Grande coro** (falsa calma) | 1,8 | Salto: sair da sombra e pular a onda. Grande coro: ficar numa das **duas luzes douradas** ou estar no ar no último pulso |

Detalhes:
- **Golpe e recuperação:** o golpe dura 0,5 s (o salto, 0,6 s). Na recuperação, 1,2 s na fase I e 1,0 s na II, o coro respira e é a hora de atacar.
- **Grande coro:** a trilha vira uma cantiga calma (`claviceps_calma`), e essa é a mentira. O aviso real (`tell_grande_coro`) continua no Telegraph, baixo, com o clímax no golpe. Três anéis lilás fecham no ritmo real, e o último, branco, fecha no instante do golpe. Fere 2.
- **Leitura (docs/AGENTS.md):** o Telegraph nunca mente. A mentira do Claviceps fica no eco (bus SFX) e na música; o instante do golpe é sempre verdadeiro.
- **Colapso:** 6 poses em 2,6 s, com o mesmo contrato do Cordyceps. Depois vem a luz da recompensa → oração → lótus dourada → vitória.

## Lavanda (recompensa)

Tecla **Q**. Dura 5 s e recarrega em 12 s. Enquanto está ativa:
- os ecos falsos somem e os avisos do Telegraph tocam do lugar real;
- uma seta lilás sobre o druida aponta o lado real da ceifa (arena) ou do corista que está avisando (trilha).

O save guarda `lavanda`, e o HUD mostra o estado dela.

## Save

O formato continua sendo a versão 1, com duas chaves a mais: `chapter` e `lavanda`. Saves antigos, sem `chapter`, abrem a parte 1. As memórias de todas as partes ficam na mesma lista (os ids da parte 3 começam com `c3_`); o contador PERCEPÇÃO conta só as da fase atual.

## Como a parte 2 se conecta

1. Crie `scripts/parte2/world_<nome>.gd` com `extends "res://scripts/world.gd"` e, em `_init()`, troque `Level`, `boss_script`, textos e `arena_audio` (use `world_campos.gd` como modelo).
2. Acrescente a entrada `2: {...}` em `Chapters.LIST`, com os mesmos campos das outras.
3. Mude `ORDER` para `[1, 2, 3]`. A vitória da 1 passa a levar à 2, e a da 2 à 3, sem outra mudança.
4. Se o chefe usar padrões próprios, siga o contrato de sinais de `boss.gd` e sobrescreva `_boss_attack`/`_boss_tell` no mundo da fase.

## Limites desta entrega

- **Sem o motor.** O Godot não pôde rodar neste ambiente. A verificação foi feita com gdparse em todos os scripts, medições dos áudios (clímax, emendas, comprimento das camadas), uma suíte headless escrita mas não executada aqui e revisão estática independente. **Rode `python tools/check_project.py` antes do merge.**
- **Áudios novos sem `.import`.** O Godot cria esses arquivos ao abrir o projeto (ou no passo `import` do `check_project.py`), e eles devem ser versionados depois.
- **Arte procedural.** É pixel art gerada por código, para validar leitura e silhuetas; pode ser trocada por arte final mantendo os nomes dos quadros.
- **Teste humano.** O balanceamento (vida, velocidades, janelas) precisa ser jogado e ajustado.
