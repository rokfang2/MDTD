# Parte 1 · Da Floresta ao Formigueiro (planejamento)

**Status:** planejamento. Nada deste documento está implementado ainda. Ele substitui a organização atual da fase 1 (9 salas em `scripts/level_data.gd`: Entrada Verdejante, Ponte Viva, Poço da Rede, Câmara Fúngica, Galerias de Seiva, Jardim Suspenso, Copas Antigas, Nicho Suspenso, Vestíbulo do Ninho).

## A história que o caminho conta

O druida nasce no santuário, atravessa a floresta, sobe às copas e vê a floresta inteira de cima. Depois desce para onde a contaminação começa: os inimigos ficam mais agressivos e o verde dá lugar aos fungos. No fim está o formigueiro, tomado pelo fungo, e o chefe no ninho.

As ruínas no começo do caminho e a entrada do ninho são **da mesma construção**: mesma pedra, mesmo desenho. Quem construiu as ruínas construiu o ninho. O jogador passa pelas ruínas logo no início, vê uma porta fechada e só entende para onde ela leva no fim da fase.

## Mapa

```
                         [Mirante]  ← dash (desafio de coordenação)
                             ↑
[Santuário] → [Bosque] → [Árvores altas] → [Fronteira] → [Além] → [Entrada principal]
                 ↓                                                        ↓
             [Ruínas] ─ ─ porta fechada (abre após o chefe) ─ ─ ┐    [Formigueiro] (labirinto)
          altar + flor sagrada                                  │         ↓
          (área só com dash)                                    └ ─ ─ [Ninho] (chefe) → [Cavernas] (fase 2)
```

São **10 salas** em 5 áreas.

## Salas

### Floresta

| # | Sala | Função | Ligações | Lótus |
|---|---|---|---|---|
| 1 | **Santuário** | Nascimento do druida, oradoras. Já existe | → Bosque | — (é o ponto de nascimento) |
| 2 | **Bosque** | Saída do santuário. Primeira escolha de caminho: seguir em frente ou entrar na abertura das ruínas | ← Santuário, → Árvores altas, ↓ Ruínas | — |
| 3 | **Árvores altas** *(nome provisório)* | Dá acesso às copas (subindo) e deixa seguir em frente | ← Bosque, ↑ Mirante, → Fronteira | — |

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
| 7 | **Ruínas** | Acessada pelo Bosque. O druida desce e vê as ruínas e um altar. Tem a área da **1ª flor sagrada**, que só se alcança com dash. Tem a **porta para o ninho**, visível desde a primeira visita, que só abre depois do chefe | ↑ Bosque, porta ↔ Ninho (fechada até o chefe) | — |
| 8 | **Entrada principal** | Entrada do formigueiro, logo depois da área contaminada. Construção não natural, com a mesma pedra das Ruínas | ← Além, ↓ Formigueiro | **Sim** |
| 9 | **Formigueiro** | Sala grande, um **labirinto**. O desafio deixa de ser os inimigos e passa a ser se orientar (ver "Visão limitada" abaixo) | ↑ Entrada principal, → Ninho | **Sim**, no final, antes do chefe |
| 10 | **Ninho** | Câmara do chefe; serve só para a luta | ← Formigueiro, ↔ Ruínas (pela porta), → Cavernas (fase 2) | — |

## Regras de progressão

- **O dash não é obrigatório.** Dá para ir de Árvores altas direto para a Fronteira sem passar pelo Mirante e chegar ao chefe sem dash. Mas ele ajuda muito no Formigueiro e nas Ruínas, e o level design deve deixar isso claro (atalhos e caminhos mais curtos que só existem com dash).
- **A 1ª flor sagrada fica nas Ruínas, numa área que só se alcança com dash.** Dois caminhos valem:
  1. pegar o dash no Mirante, voltar às Ruínas, pegar a flor e depois seguir até o chefe;
  2. pegar o dash, derrotar o chefe e voltar às Ruínas pela porta (agora aberta) para pegar a flor.
- **A porta das Ruínas para o Ninho fica fechada até o chefe ser derrotado,** mas sempre visível. Depois do chefe, ela vira o atalho entre o Ninho e o começo da fase.
- **O Ninho é o nó da saída:** depois do chefe, liga Formigueiro, Ruínas e Cavernas (fase 2).

## Mecânica nova: visão limitada no Formigueiro

No labirinto, o jogador **só vê o trecho em que está**. Numa encruzilhada, enxerga a encruzilhada, mas não o que existe nos corredores que saem dela. Os corredores aparecem quando o druida entra neles.

Pontos para decidir na implementação:
- se os trechos já visitados continuam visíveis (memória do caminho) ou voltam a escurecer;
- se a câmera também se limita (não mostra além do trecho) ou só a imagem é escondida;
- como o mapa do jogo (`map`) mostra o Formigueiro: completo, só o visitado ou nada.

## Lótus (pontos de salvamento)

| Sala | Onde |
|---|---|
| Mirante | Antes do desafio do dash |
| Fronteira | Na entrada da área dos inimigos agressivos |
| Entrada principal | Antes de entrar no labirinto |
| Formigueiro | No final, antes do Ninho |

O Santuário continua sendo o ponto de nascimento.

## Fundos

Todos no mesmo estilo do fundo novo do santuário (`assets/textures/santuario_pixel.png`): pixel art 1280×720, contorno escuro, paleta quente, pixels do mesmo tamanho.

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
- O dash passa a ser ganho no Mirante (hoje o druida já começa com ele).
- Testes da fase 1 (`tests/map_expansion.gd`, `tests/new_map_routes.gd`, `tests/verify.gd` e outros que usam as salas atuais) precisam ser refeitos junto.
- Chão e plataformas também precisam de arte nova no estilo do santuário.

## Em aberto

- Nome definitivo de "Árvores altas".
- Desafio de coordenação do Mirante: o que é exatamente.
- Tamanho do Formigueiro (quantas telas de largura e de altura).
- Tipos de inimigo de cada área e o que muda na agressividade (velocidade, alcance, quantidade).
- Ordem de produção: arte primeiro (fundos) ou mapa primeiro (salas com fundo provisório).
