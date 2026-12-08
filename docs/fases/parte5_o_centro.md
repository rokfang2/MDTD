# Parte 5 · O Centro → Amanita, Mãe de Todos os Sonhos (final)

É o último confronto do GDD v2 (§7.5), o chefe da **sinestesia**: todos os sentidos combinados. A Amanita é "a raiz de tudo, a fonte mais antiga da Rede — não a vilã, mas a testemunha viva de tudo o que realmente aconteceu". Também entram aqui a **Oxalis Roxa** (§6, a 5ª flor, secreta), o **julgamento acumulado** (§5) e os **dois finais** (§8).

Para jogar direto: `godot --path . -- --parte5` (trilha) ou `-- --parte5-arena` (chefe). A parte 4 usa `-- --parte4` / `-- --parte4-arena`. Os atalhos já entregam as flores das fases anteriores.

## Arquivos

| Arquivo | O que é |
|---|---|
| `scripts/parte5/level_centro.gd` | Seis salas, no mesmo formato da parte 4 |
| `scripts/parte5/world_centro.gd` | Delírio de escala, eco de input, Oxalis, sinestesia, golpes da Amanita, fala e escolha |
| `scripts/parte5/boss_amanita.gd` | A Amanita, com o mesmo contrato de sinais de `boss.gd`, mais a fala (`speech_line`, `choice_offered`, `speech_interrupted`, `spared_out`) |
| `scripts/parte5/centro_props.gd`, `centro_backdrop.gd` | Solo roxo com fios de micélio luminosos, anéis concêntricos e câmara vermelha; chapéus de Amanita e raízes; Amanitas gigantes ao fundo |
| `scripts/parte5/ending_art.gd` | Paisagem dos finais: o reino floresce (bom) ou murcha (ruim) |
| `scripts/parte5/centro_art.gd` | Pixel art **gerada** por `tools/art_gen/parte5_art.py` |
| `tools/audio_gen/compose_parte5.py`, `parte5_sfx.py` | Trilhas (exploração, combate, os dois finais), avisos, golpes, eco, Oxalis, fala e ambientes |
| `tests/parte5_centro.gd` | Suíte headless (está no `tools/check_project.py`) |

Mudanças compartilhadas, todas aditivas:
- **`player.gd`:** `force_jump()`, usado pelo eco.
- **`main.gd`:**
  - `perception()`: memórias escutadas sobre o total das fases jogáveis;
  - a escolha (`_show_choice`/`_choose`) e os finais (`_ending`, com cartões e créditos);
  - Oxalis na tecla **C**;
  - chaves de save `oxalis` e `ending`.

## Salas

| Sala | O que tem e para que serve |
|---|---|
| Borda da Raiz | Chapéus de Amanita levam à primeira semente (memória) |
| Anéis do Micélio | **Delírio:** o corpo do druida cresce e encolhe na tela, mas a **sombra** nos pés mostra o tamanho real. Os anéis (memória) ficam no chapéu mais alto. Tem um foco de luz |
| Salão dos Ecos | **Eco:** pulo, dash e golpe feitos 3 s atrás se repetem sozinhos. Rota alta com tábuas que cedem, onde um pulo a mais derruba. Duas memórias: o que se repete (no alto) e o pacto de fronteira (no fosso) |
| Raízes Entrelaçadas | **Elevador de raiz** até o mapa do reino (memória). Uma **tábua podre esconde o poço** da câmara secreta. Tem um foco de luz |
| Câmara da Oxalis (secreta) | Chega-se caindo pelo poço. Altar da **Oxalis Roxa**. Uma escada de raízes volta |
| Coração da Rede | A raiz de tudo (memória), um foco de luz e a passagem para a arena |

Tudo é conferido por `python tools/verify_rooms.py scripts/parte5/level_centro.gd`.

## Mecânicas sensoriais (a trilha ensina, a luta cobra)

- **Delírio de escala:** só o desenho do druida muda de tamanho, entre ~0,6× e ~1,4×. Colisão, golpe e dano seguem o corpo real, e a sombra nos pés é a verdade ("confie no peso, não nos olhos").
- **Eco de input:** 3 s depois de cada ação, ela se repete.
  - O pulo e o dash se repetem **no druida, onde ele estiver**.
  - O golpe se repete como um **golpe fantasma no lugar e na direção originais**, e também acerta. Bem usado, o mesmo golpe acerta a Amanita duas vezes.
  - Um eco não gera outro. O eco tem som próprio (`eco_repete`), fora do bus Telegraph.
- **Oxalis Roxa** (tecla **C**, 10 s, recarga 14 s): cada ação deixa uma folha roxa **fechada** no lugar. Meio segundo antes do eco disparar, a folha **abre**, mostrando onde e quando a ação vai se repetir.
- **Sinestesia** (fase III): leve rotação da arena, escurecimento em pulsos (os golpes ficam por cima, com rastro claro) e eco sonoro (o bus Space vira "caverna").

## Chefe: Amanita (300 de vida)

| Fase | Vida | Efeito | Avisos (s) | Recuperação (s) |
|---|---|---|---|---|
| I | 300–200 | Delírio de escala | 1,0 / 1,0 / 1,0 / 0,9 | 1,2 |
| II | 200–100 | + eco de input | 0,9 / 0,9 / 0,9 / 0,8 | 1,0 |
| III | < 100 | + sinestesia | 0,8 / 0,8 / 0,8 / 0,7 | 0,9 |

Os golpes vêm em ciclo, sempre com o arco de preparo e o aviso no Telegraph:
- **Anel:** onda no chão para os dois lados; duas a partir da fase II. Pule.
- **Esporos de sonho:** 3 a 5, perseguem devagar. O golpe os desfaz.
- **Pintas:** caem nas marcas brancas, 5 a 7. Fique entre elas.
- **Raiz:** irrompe onde o druida estava, depois da marca laranja.

### A fala e a escolha (GDD §8)
1. **Ela para.** Com 20% de vida (60), a Amanita deixa de atacar, não recebe dano e **fala**.
2. **Interromper fecha a janela.** Se o druida atacar durante a fala, a fala acaba e a chance de poupá-la se perde para sempre. A luta volta na fase III, e matá-la leva ao **final ruim**.
3. **Ouvir revela a escolha.** Se a fala termina, aparece a escolha: **Poupar a Amanita** leva ao final bom (ela recua para uma terra longe do reino); **Golpear** leva ao final ruim.
4. **A percepção pesa** (memórias escutadas em toda a jornada / total):
   - **60% ou mais:** uma **visão** em três falas antes da luta (raízes verdes cortando fios dourados, cestos de cogumelos no mercado, a Rede recuando). A fala dela também tem **seis linhas**, mais vulnerável e direta.
   - **Menos de 60%:** três linhas secas. Isso é proposital: reflete o jogador que não investigou.

### Finais
São cartões com uma paisagem pintada em código e, no fim, os créditos com a porcentagem de memórias escutadas. O save guarda `ending`.
- **Bom:** um pacto de fronteira, e o reino sobrevive. É agridoce.
- **Ruim:** a raiz cai, a última visão mostra a verdade, e o reino murcha.

## Limites desta entrega
- **Sem o motor.** O Godot não roda neste ambiente. A verificação foi feita com gdparse, `verify_rooms.py`, medição dos áudios e revisão estática independente. **Rode `python tools/check_project.py` antes do merge.**
- **Arte, finais e balanceamento.** A arte é procedural, os finais são cartões (não cutscenes animadas) e o balanceamento ainda não foi jogado.
