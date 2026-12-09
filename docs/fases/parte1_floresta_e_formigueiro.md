# Parte 1 · Da Floresta ao Formigueiro (planejamento)

**Status:** em produção, sala a sala. Pronto: Santuário e Bosque (cena pintada, ver "Cenas pintadas" abaixo). Este documento substitui a organização atual da fase 1 (9 salas em `scripts/level_data.gd`: Entrada Verdejante, Ponte Viva, Poço da Rede, Câmara Fúngica, Galerias de Seiva, Jardim Suspenso, Copas Antigas, Nicho Suspenso, Vestíbulo do Ninho).

## A história que o caminho conta

O druida nasce no santuário e atravessa a floresta. Em Árvores altas ele vê o caminho para as copas, mas não consegue subir: lá em cima a **Rede** empurra e puxa o corpo dele (o *impulso da Rede*). Ele segue em frente, desce para onde a contaminação começa (os inimigos ficam mais agressivos e o verde dá lugar aos fungos) e chega ao formigueiro, tomado pelo fungo. No ninho enfrenta o chefe, que guardava a **1ª flor sagrada, a Calêndula**.

Com a Calêndula ("o tato desperta") o druida volta a sentir o próprio corpo e a Rede não o controla mais. Ele volta pelo atalho das Ruínas, sobe às copas, vê a floresta inteira de cima no Mirante e ganha o **dash**. Só com o dash ele consegue descer do ninho para as Cavernas (fase 2).

As ruínas no começo do caminho e a entrada do ninho são **da mesma construção**: mesma pedra, mesmo desenho. Quem construiu as ruínas construiu o ninho. O jogador passa pelas ruínas logo no início, vê uma porta fechada e só entende para onde ela leva no fim da fase.

## Mapa

```
						 [Mirante]  ← dash (desafio de coordenação)
							 ↑  bloqueado pelo impulso da Rede até ter a Calêndula
[Santuário] → [Bosque] → [Árvores altas] → [Fronteira] → [Além] → [Entrada principal]
				 ↓                                                        ↓
			 [Ruínas] ─ ─ porta fechada (abre após o chefe) ─ ─ ┐    [Formigueiro] (labirinto)
																│         ↓
																└ ─ ─ [Ninho] (chefe + Calêndula)
																		  ↓ só com dash
																	 [Cavernas] (fase 2)
```

Caminho do jogador:

1. Santuário → Bosque → Árvores altas (vê a subida bloqueada) → Fronteira → Além → Entrada principal → Formigueiro → Ninho.
2. Vence o chefe e pega a **Calêndula**. A porta do ninho para as Ruínas se abre.
3. Ninho → Ruínas → Bosque → Árvores altas → sobe às copas (o impulso não o controla mais) → Mirante: **dash**.
4. Volta ao Ninho (pelo mesmo atalho) e desce para as Cavernas com o dash.

São **10 salas** em 5 áreas.

## Salas

### Floresta

| # | Sala | Função | Ligações | Lótus |
|---|---|---|---|---|
| 1 | **Santuário** | Nascimento do druida, oradoras. Já existe | → Bosque | — (é o ponto de nascimento) |
| 2 | **Bosque** | Saída do santuário. Escada de raízes até uma memória no alto e a entrada de pedra das Ruínas no chão. **Pronto** (cena pintada `assets/textures/cena_bosque.png`) | ← Santuário, → Árvores altas, ↓ Ruínas (escada da ruína) | — |
| 3 | **Árvores altas** *(nome provisório)* | Sala alta: embaixo o caminho segue para a Fronteira; para cima, troncos e galhos sobem até as copas. No topo, a abertura nas copas leva ao Mirante | ← Bosque, ↑ Mirante, → Fronteira | — |

### Copas

| # | Sala | Função | Ligações | Lótus |
|---|---|---|---|---|
| 4 | **Mirante** | Do fundo dá para ver a floresta inteira de cima. Desafio de coordenação (sem dash); ao vencer, o druida ganha o **dash**. Sala única da área | ↓ Árvores altas | **Sim**, antes do desafio |

### Transição

| # | Sala | Função | Ligações | Lótus |
|---|---|---|---|---|
| 5 | **Fronteira** | Os inimigos ficam mais agressivos: vão mais em cima do druida e são mais numerosos | ← Árvores altas, → Além | **Sim** |

### Área contaminada

| # | Sala | Função | Ligações | Lótus |
|---|---|---|---|---|
| 6 | **Além** | Inimigos ainda mais agressivos que na Fronteira. Leva à entrada do ninho | ← Fronteira, → Entrada principal | — |

### Formigueiro

| # | Sala | Função | Ligações | Lótus |
|---|---|---|---|---|
| 7 | **Ruínas** | Acessada pela escada de pedra do Bosque (E na porta). O druida desce a escada, passa pelo altar vazio e sobe os degraus até dois vãos largos que **só se atravessam com pulo + dash**; sem dash ele cai e volta para antes do vão. Entre os vãos fica o **poço**, a queda para as Cavernas (fase 2). Depois do segundo vão, o arco da direita leva ao Ninho. **Pronto** (cena `assets/textures/cena_ruinas.png`) | ← Bosque, ↓ Cavernas (fase 2, só com dash), → Ninho (só com dash) | — |
| 8 | **Entrada principal** | Entrada do formigueiro, logo depois da área contaminada. Construção não natural, com a mesma pedra das Ruínas | ← Além, ↓ Formigueiro | **Sim** |
| 9 | **Formigueiro** | Sala grande, um **labirinto**. O desafio deixa de ser os inimigos e passa a ser se orientar (ver "Visão limitada" abaixo) | ↑ Entrada principal, → Ninho | **Sim**, no final, antes do chefe |
| 10 | **Ninho** | Câmara do chefe. A **Calêndula** está no ninho, guardada por ele: só dá para pegá-la depois da luta | ← Formigueiro, ↔ Ruínas (pelo arco, só com dash) | — |

## Regras de progressão

- **A Calêndula (1ª flor sagrada) fica no ninho, guardada pelo chefe.** O chefe não "dá" a flor: ela estava ali, e só dá para pegar depois da luta (o GDD diz que as flores são achadas na aventura). Ao pegá-la, aparece a bênção "O primeiro fragmento".
- **O chefe é enfrentado sem dash.** A luta precisa ser justa só com pulo, ataque e a cura da dormência.
- **As Ruínas só se atravessam com dash.** Na primeira visita o jogador vê os vãos e entende que ainda não dá. Com o dash, chega ao poço (fase 2) e, seguindo, ao Ninho.
- **As copas ficam bloqueadas pelo impulso da Rede até o druida ter a Calêndula.** Ele consegue subir e ver o Mirante, mas a Rede o leva de volta ao buraco.
- **O dash é ganho no Mirante e é obrigatório:** é a única forma de chegar ao poço das Ruínas, a descida para as Cavernas (fase 2).
- **As Ruínas são o nó da saída:** com o dash, ligam o Bosque, as Cavernas (fase 2) e o Ninho.

## Mecânica nova: impulso da Rede (copas, no Mirante)

É a mesma força do **Pulso da Rede** do chefe, só que constante: a Rede tentando mandar no corpo do druida.

- A subida de Árvores altas fica livre. No topo, o druida sai por um buraco nas copas, no começo do Mirante.
- Sem a Calêndula: ao andar para a direita, um vento de fios ciano e violeta empurra o druida para a esquerda, cada vez mais forte. Perto demais, a Rede toma o corpo dele. Aparece a fala, na caixa da introdução: *"Não consigo seguir... meu corpo não me obedece. A Rede está me puxando de volta."* Ele então anda sozinho para a esquerda até cair no buraco e volta para o alto de Árvores altas. Não tira vida.
- Com a **Calêndula**: os fios passam fracos e não empurram. O druida chega ao fim do Mirante e ganha o **dash**, numa sequência de imagens e texto no mesmo estilo da introdução.
- Antes disso, o dash não existe na fase 1 (nem no HUD). Ele é salvo na próxima oração, como o resto.
- A Calêndula continua com o poder de hoje no **Q**: curar a dormência (útil contra o chefe).

## Mecânica nova: visão limitada no Formigueiro

O Formigueiro é escuro. Só há um pouco de luz **perto do druida** (um círculo em volta dele) e **perto dos cogumelos** brilhantes (luz fraca e pulsando). A lótus também ilumina o seu canto. O resto do labirinto, inclusive os inimigos, fica no escuro: o jogador só vê o que está logo à frente.

Como foi feito: um véu escuro por cima da sala (`"dark"` em `level_data.gd`, shader `scripts/escuridao.gdshader`) com furos de luz em degraus, para combinar com o pixel art. As luzes dos cogumelos foram medidas na pintura (`docs/arte_ia/22_formigueiro/`).

O labirinto: quatro andares de lajes. A entrada é a porta de pedra no alto à direita e a saída é a pedra no fundo à esquerda (para o Ninho). As rampas são as pontas inclinadas das lajes. Becos: o fim do andar 2 (folhas), a ponta esquerda do andar 2, a rampa do andar 3 e o fim do andar 4. O ovo (andar 1) só se alcança com dash, como segredo para quem volta.

## Lótus (pontos de salvamento)

| Sala | Onde |
|---|---|
| Mirante | Antes do desafio do dash |
| Fronteira | Na entrada da área dos inimigos agressivos |
| Entrada principal | Antes de entrar no labirinto |
| Formigueiro | No final, antes do Ninho |

O Santuário continua sendo o ponto de nascimento.

## Fundos

Todos no mesmo estilo do santuário novo: panorâmica 4:1 do Gemini, pixel art com contorno escuro e luz dourada (pipeline em `docs/arte_ia/14_fundos_fase1/`).

### Cenas pintadas

A partir do Bosque, cada sala é uma **cena pintada inteira** (fundo + chão + plataformas + objetos), feita no Gemini sobre o fundo da área. A colisão é medida em cima da imagem e escrita na sala (`"painted": true`, `"ground"`, `"slopes"` e `"branches"` em `level_data.gd`). Regras:

- Escala: 1 px da imagem = 0,879 do mundo (1024 px de altura = 900 do mundo = a tela inteira com a câmera em 0,8).
- Cada degrau ou plataforma sobe no máximo ~100 do mundo (o pulo alcança 107), ou seja, ~115 px da imagem. Se o Gemini pintar alto demais, as plataformas são descidas na imagem (script `docs/arte_ia/17_bosque_pintado/descer_plataformas.py`).
- Rampas viram `"slopes"` (trechos [a, b]); a câmera não passa do fim da pintura.

| Fundo | Salas | Ideia |
|---|---|---|
| Santuário *(já existe)* | Santuário | — |
| Floresta | Bosque, Árvores altas | A floresta do santuário, mais aberta, sem as colunas e as oradoras. Em Árvores altas, troncos mais altos subindo para fora da tela |
| Mirante | Mirante | Vista de cima da floresta inteira, céu aberto, galhos grossos em primeiro plano |
| Fronteira | Fronteira | A mesma floresta com os primeiros fungos; a cor começa a mudar |
| Contaminada | Além | Fungos dominando, outra paleta |
| Ruínas | Ruínas e, com variação, Entrada principal | Pedra trabalhada, altar. A mesma construção nas duas salas |
| Formigueiro | Formigueiro e, com variação mais fechada, Ninho | Túneis de terra, câmaras, fungo tomando o ninho |

São **6 fundos novos**. Mais tarde, cada um pode ser separado em 2 ou 3 camadas com profundidade (parallax).

## O que muda no projeto

- `scripts/level_data.gd`: as 9 salas atuais saem e entram as 10 acima, com novas ligações, chão, plataformas, inimigos, memórias e lótus.
- Ganchos novos: porta fechada até o chefe, área que exige dash, visão limitada no labirinto e mais agressividade dos inimigos por sala.
- O dash passa a ser ganho no Mirante (hoje o druida já começa com ele) e a descida do Ninho para as Cavernas passa a exigir dash.
- A flor deixa de ser recompensa da vitória (`chapters.gd`, `reward`) e vira um objeto no ninho que só se pega depois do chefe.
- Impulso da Rede no Mirante, desligado pela Calêndula; cena do dash.
- Testes da fase 1 (`tests/map_expansion.gd`, `tests/new_map_routes.gd`, `tests/verify.gd` e outros que usam as salas atuais) precisam ser refeitos junto.
- Chão e plataformas vêm pintados em cada cena (ver "Cenas pintadas").

## Em aberto

- Nome definitivo de "Árvores altas".
- Desafio de coordenação do Mirante: o que é exatamente.
- Tamanho do Formigueiro (quantas telas de largura e de altura).
- Tipos de inimigo de cada área e o que muda na agressividade (velocidade, alcance, quantidade).
- Como é o vão do Ninho para as Cavernas que exige o dash.
- O segredo das Ruínas que só se pega com dash.
