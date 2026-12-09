# Arte do MDTD: o problema e como conduzir

## O problema
Cada parte do jogo veio de uma fonte diferente, por isso nada combina:

| Parte | Origem |
|---|---|
| intro | ilustração pintada |
| druida | vídeo reduzido para pixel fino |
| formiga | Canva |
| trilha | atlas antigo em pixel grosso, chapado |
| salas | outra geração |

## A direção decidida
- **Referência única: a intro.** Ela não é pixel art rígida; é ilustração pintada com textura de pixel, com muito detalhe, luz dourada em raios, sombras roxas profundas e brilho.
- **Fundo base aprovado:** `8_fundos/prontos/santuario_v2.jpg` (o primeiro santuário novo, sem oradores).
- **Druida:** quadros em resolução cheia, sem pixelizar. Já estão na cópia de teste `MDTD_teste_salas`.
- **Estrutura:** um fundo fixo, com plataformas montadas pelo jogo por cima.

## Regras para lidar com o Gemini
1. **Peça coisas novas, não edições.** Ele refaz a imagem inteira quando você pede para mudar um detalhe. Ajustes finos (tirar algo, acalmar uma área, juntar peças) ficam comigo.
2. **Um objeto por pedido.** Uma personagem ou uma peça, em fundo magenta liso (#FF00FF).
3. **Sempre anexe referência de estilo:** o `santuario_v2.jpg` ou uma imagem da intro.
4. **Referência de design é separada da de estilo:** "o design segue a imagem X; o estilo segue a imagem Y".
5. **Conversa nova quando ele empacar.** Depois de 2 ou 3 tentativas ruins, ele só piora.
6. **Sempre peça sem texto e sem marca d'água**, e PNG quando der.

## O que falta pedir, nesta ordem
| # | Pedido | Referências | Formato |
|---|---|---|---|
| 1 | **orador**: dríade ajoelhada em oração, de lado, virada para a direita | `oradores_antigos.png` (design) + `santuario_v2` (estilo) | magenta, uma personagem |
| 2 | **formiga infectada**: inseto real, carapaça marrom-avermelhada, cogumelos laranja nas costas, olho ciano, de lado, virada para a esquerda, do tamanho do druida | `santuario_v2` | magenta, uma pose |
| 3 | **fundo fixo** sem chão, emendando na horizontal | `santuario_v2` | 2560×720 |
| 4 | **plataformas**: chão, pontas, plataformas pequena, média e grande, todas com o topo reto de musgo | `santuario_v2` (o chão dele) | magenta, peças separadas |

Depois de tudo aprovado, vêm as animações (formiga andando, orador respirando etc.), sempre a partir da imagem já aprovada.

## Onde salvar
`para_outra_ia/8_fundos/prontos/`. Me avise e eu recorto, monto e coloco no jogo.
