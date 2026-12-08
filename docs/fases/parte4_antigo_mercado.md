# Parte 4 · Antigo Mercado → Phalloides & Pantherina, as Irmãs Amanita

Quarto confronto do GDD v2 (§7.4), o chefe duplo do **paladar e olfato**. As irmãs guardam um antigo ponto de troca do reino, onde plantas trocavam frutos e sementes e que agora virou armadilha. A recompensa é a **Coroa-de-Cristo**, um contra-ataque espinhoso.

Referências: *Amanita phalloides* ("chapéu-da-morte", confundida com espécies comestíveis) e *Amanita pantherina* (alucinógena, também confundida). As memórias sugerem, sem afirmar, que o mercado vendia cogumelos colhidos da Rede como iguaria. As versões se contradizem (GDD §5).

Como jogar direto: depois da parte 3, a vitória leva à travessia até o mercado. Para testar sem jogar as fases anteriores, rode a suíte `tests/parte4_mercado.gd`, ou use `game.start_chapter(4)` no depurador.

## Arquivos

| Arquivo | O que é |
|---|---|
| `scripts/fases/world_salas.gd` | **Base compartilhada** das fases em salas com arte própria: pintor de chão/plataformas, plataformas móveis, tábuas que cedem, fome por sala |
| `scripts/fases/sala_props.gd` | **Base compartilhada** do pintor (texturas em cache por sala, contorno, móveis/tábuas por quadro) |
| `scripts/parte4/level_mercado.gd` | Seis salas no formato da fase 1 (`room(id)`, `all_memories()`, `all_lotuses()`), mais plataformas tipadas, frutos, móveis e tábuas |
| `scripts/parte4/world_mercado.gd` | Frutos (verdadeiros e iscas), fome, chefe duplo, verrugas, nuvem e oferta |
| `scripts/parte4/boss_irmas.gd` | As duas irmãs num só nó, com o mesmo contrato de sinais de `boss.gd` |
| `scripts/parte4/mercado_props.gd`, `mercado_backdrop.gd` | Calçamento, tábuas de feira e tijolo do porão; caixotes, arco, toldos, prateleiras, balança e balcão; noite com telhados e lanternas |
| `scripts/parte4/mercado_art.gd` | Pixel art **gerada** por `tools/art_gen/parte4_art.py`, que usa o módulo compartilhado `gd_sprites.py` |
| `tools/audio_gen/compose_parte4.py`, `parte4_sfx.py` | Trilhas (mercado e combate, cada uma com camada do mesmo comprimento), avisos, golpes, fungadas, ambientes e loops |
| `tools/verify_rooms.py` | Verificador de layout das fases em salas (continuidade, alcance nos dois sentidos, focos sem inimigos por perto) |
| `tests/parte4_mercado.gd` | Suíte headless (está no `tools/check_project.py`) |

### Mudanças compartilhadas, todas aditivas
- **`player.gd`:** `dash_hunger`/`dash_fed`/`feed_dash()`, para o dash que só recarrega acertando; `thorns` e o sinal `thorned`, para os espinhos da Coroa.
- **`world.gd`:**
  - ganchos `_slash_boss`, `_boss_touches_player`, `_on_hit_landed` (todo acerto sacia a fome), `_reflect_to_boss` e `use_coroa()` (tecla R);
  - inimigos com `tag` também nas salas.
- **`main.gd`:**
  - salas para qualquer capítulo com `start_room`, não só para a fase 1;
  - Continuar valida a sala e o foco salvos;
  - chave de save `coroa`, HUD da Coroa e do dash faminto;
  - cor da vitória por capítulo.
- **`audio_director.gd`:** nas fases em salas, a zona sonora vem da sala (`room_region`).

## Salas

| Sala | Largura | O que tem e para que serve |
|---|---|---|
| Portão do Mercado | 1280 | Caixote e arco do portão levam à tabela de trocas (memória). O primeiro fruto é **verdadeiro** e ensina a cura |
| Rua das Barracas | 1920 | Toldos formam uma rota alta sobre o batedor e o **alçapão** (poço para o porão); o cesto (memória) fica no toldo do meio. Fruto-isca no caixote; um par verdadeiro e isca lado a lado depois do **foco de luz** |
| Porão de Sementes (opcional) | 1280 | Chega-se **caindo** pelo alçapão. **Sala faminta:** o dash só recarrega acertando um inimigo. Uma escada de prateleiras volta ao alçapão (chega-se **subindo** ao lado da boca). Sementes antigas (memória) |
| Praça da Balança | 1920 | **Pratos da balança** sobem e descem em oposição até o travessão (memória). Foco de luz na entrada |
| Galeria dos Toldos | 1920 | Fosso de frutos podres com o jarro (memória). Rota alta com fruto-isca sobre o vão e **tábuas que cedem** |
| Átrio das Irmãs | 1280 | Balcão com a moeda-semente (memória), foco de luz e a passagem para a arena |

As alturas seguem as mesmas regras da fase 1 e da parte 3. Tudo é conferido por `python tools/verify_rooms.py scripts/parte4/level_mercado.gd` (91 checagens).

### O que a trilha ensina (GDD §9)
- **Frutos:** os verdadeiros curam 1 e as iscas ferem 1. Um fruto comido não volta ao reentrar na sala; volta quando o druida morre ou o capítulo recomeça. À primeira vista parecem iguais; a isca tem duas pintinhas quase invisíveis. A pista honesta é o **cheiro**: fumaça **dourada subindo reta** no fruto verdadeiro, fumaça **lilás serpenteando** na isca. Ao chegar perto (170 px), a fungada soa **doce** ou **azeda**.
- **Fome:** o porão é a única sala faminta da trilha. Ali o jogador descobre que, quando o dash está faminto, só um acerto o devolve. O HUD mostra "DASH pronto / faminto · acerte um alvo".

## Chefe: Phalloides & Pantherina (110 + 110 de vida)

As irmãs agem **em turnos alternados**; quem não age fica em guarda, se afastando da outra. **Tocar qualquer uma fere** (são venenosas). O druida escolhe quem atacar primeiro: o golpe acerta a irmã mais próxima na direção do ataque. Na arena o dash está sempre **faminto**.

| Irmã | Golpe | Aviso (s) | Como ler e desviar |
|---|---|---|---|
| Phalloides | **Bote**: atravessa a arena até onde o druida estava | 0,55 | O corpo quase não avisa ("isca pura"); o **som** e a marca no chão avisam. Pule ou saia da linha |
| Phalloides | **Isca**: planta dois frutos falsos perto do druida | 0,8 | Cheiro lilás; somem em 8 s |
| Pantherina | **Verrugas**: 3 projéteis em arco (5 na fase II) | 0,95 | Ande entre as quedas |
| Pantherina | **Nuvem** de esporos no lugar do druida | 0,9 | Dentro dela os controles invertem; não fere (sem intenção letal) |
| Pantherina | **Oferta**: deixa cair dois frutos, um verdadeiro e um falso | 0,8 | "Mente sobre o que solta": só o cheiro diz qual cura. A isca dela também confunde (inverte por 1 s) |

- **Golpe e recuperação:** o golpe dura de 0,35 a 0,45 s. A recuperação é de 1,1 s (0,85 s na fase II), e é a hora de bater.
- **Fase II:** começa quando uma irmã cai. A sobrevivente age sozinha, com avisos 15% mais curtos, e **herda um golpe da irmã** (Phalloides ganha as verrugas; Pantherina, o bote). O corpo da primeira fica caído na arena.
- **Colapso:** 6 poses em 2,6 s, com o mesmo contrato do Cordyceps. Depois vem a luz → oração → lótus dourada → vitória.
- **Sem textos narrando golpes:** segue a boa prática da branch do João. Os avisos são o arco de preparo, a marca no chão e o som no bus Telegraph.

## Coroa-de-Cristo (recompensa)

Tecla **R**: os espinhos ficam ativos por 4 s, com recarga de 14 s. O próximo golpe recebido **não fere** o druida e volta para quem bateu: 24 de dano no inimigo mais próximo, ou 12 na irmã/chefe. O save guarda `coroa`.

## Limites desta entrega
- **Sem o motor.** O Godot não roda neste ambiente. A verificação foi feita com gdparse, `verify_rooms.py`, medição dos áudios (clímax dos avisos, emendas e comprimento das camadas) e revisão estática independente. **Rode `python tools/check_project.py` antes do merge.**
- **Arte e balanceamento.** A arte é procedural e o balanceamento ainda não foi jogado.
