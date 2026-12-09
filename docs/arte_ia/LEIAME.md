# Arte do druida e da formiga — Mushrooms Deserve to Die

Jogo de plataforma 2D em Godot 4.7, tela 1280×720. Repositório: github.com/rokfang2/MDTD, branch `feature/novo-druida`.

## Objetivo
Todos os elementos do jogo devem ficar na mesma densidade de pixel, chamada **bloco 2**: cada pixel do desenho vira um bloco de 2×2 na tela. O nível de qualidade buscado é o da imagem `1_referencias_estilo/intro_referencia_qualidade.png`: pixel art detalhada, sombreado suave, luz e brilho, clima escuro.

## Situação atual
- **Druida:** pronto em bloco 2, com paleta única de 32 cores, contorno escuro de 1 pixel (#1a0e1e) e olhos realçados em ciano-claro.
- **Inimigos e cenário:** ainda na arte antiga (`atlas_antigo_inimigos_cenario.png`), desenhada em blocos de 4×4 e com pouca resolução. Por isso destoam do druida. Precisam ser **redesenhados**, porque converter a arte antiga não acrescenta detalhe.
- **Formiga nova:** teste gerado no Canva, mas só a miniatura foi baixada (cada quadro tem 47×39 pixels). No jogo ela aparece ampliada 3x. Falta a imagem em tamanho real.

## Pastas
| Pasta | Conteúdo |
|---|---|
| `1_referencias_estilo` | Conceito do druida, imagem da intro (alvo de qualidade), print do jogo atual, atlas antigo |
| `2_druida_hd_original` | Quadros do druida em resolução cheia, antes do bloco 2: os originais para refazer qualquer conversão |
| `3_druida_bloco2_no_jogo` | Os mesmos quadros já convertidos, iguais aos que estão no jogo (`assets/druida_hd/`) |
| `4_folhas_sprite` | Corrida, idle e arranque em folhas, cada uma numa fileira. `_3x` são ampliações só para visualizar |
| `5_formiga_nova` | Miniatura do Canva, os 4 quadros usados no jogo e os prompts usados |
| `6_comparacoes` | Comparativos de densidade de pixel e prévias animadas |
| `7_videos_origem` | Vídeos de onde os quadros do druida foram tirados |

## Regras técnicas
- **Animações do druida e quadros por pasta:**

  | Pasta | Quadros |
  |---|---|
  | `parado` | 12, tocado em vai-e-volta |
  | `corrida` | 12, 1 ciclo |
  | `arranque` | 13: transição parado → corrida; a parada é ele tocado ao contrário |
  | `subida` | 3 |
  | `queda` | 4 |
  | `pouso` | 5 |
  | `agachar` | 4 |
  | `ataque_parado` | 10 |
  | `ataque_correndo` | 11 |
  | `ataque_pulo` | 14 |

- **Ao trocar quadros**, mantenha o mesmo tamanho de imagem e a mesma posição dos pés. Os pivôs estão em `scripts/player.gd` (`HD_PIVOTS`). O druida olha para a direita.
- **Formigas** olham para a **esquerda**: o jogo espelha quando precisa. A formiga comum ocupa cerca de 144×128 px na tela, ou seja, 72×64 pixels de desenho em bloco 2.
- **Entrega:** PNG com fundo transparente ou magenta liso (#FF00FF). Nunca JPG, porque deixa halo nas bordas. Os pés de cada quadro precisam estar inteiros, com margem embaixo.
- **Sem assinatura nem marca d'água de IA** em nenhum arquivo.
