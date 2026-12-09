# Pedido: oradores no mesmo pixel do druida

## O problema
- **Druida:** pixel grosso. Ele tem uns 55 pixels de altura de pé, com contorno preto de 1 pixel.
- **Oradores:** desenhados com pixel bem mais fino, uns 80 pixels de altura ajoelhados, e contorno fino.
- **Por que não dá para consertar no recorte:** reduzir o desenho deixa os oradores suaves demais. Repixelar à força deixa eles borrados e escuros (ver `gemini/oradores_mesmo_pixel_comparacao.png`).
- **O jeito certo:** o Gemini desenhar os oradores já com o pixel do druida.

## O truque
Peça para ele desenhar **os oradores ao lado do druida, na mesma imagem**. Assim o tamanho do pixel e a escala saem iguais, e eu recorto só os oradores.

## Anexe
1. `gemini/druida/druida_pixel_mock5.jpg`: o druida, que é a referência de pixel e de estilo.
2. A última folha dos 6 oradores: a referência de design.

## Texto para o Gemini

> A primeira imagem é o personagem principal do meu jogo, em pixel art. A segunda mostra 6 personagens ajoelhados rezando (o design deles).
>
> Desenhe uma imagem com **o personagem da primeira imagem de pé, à esquerda, exatamente como ele é**, e **os 6 ajoelhados ao lado dele, em fila**, com espaço entre todos.
>
> Os 6 ajoelhados devem estar **no mesmo estilo de pixel art do personagem principal**:
> - **mesmo tamanho de pixel**: pixels grandes e quadrados, iguais aos dele;
> - **contorno preto de 1 pixel** em volta de cada um, igual ao dele;
> - o mesmo jeito de sombrear, com poucas cores por parte;
> - ajoelhados, a cabeça deles chega mais ou menos na altura do peito do personagem principal;
> - de lado, virados para a direita, mãos juntas rezando, olhos fechados com um brilho ciano.
>
> Mantenha o design de cada um igual ao da segunda imagem (cabelo, roupa de folhas, flores). Fundo **magenta liso (#FF00FF)**, sem texto e sem marca d'água.

## Se vier errado
- **Pixel dos oradores ainda mais fino que o do druida:** responda "o tamanho do pixel dos ajoelhados tem que ser igual ao do personagem em pé; use pixels maiores, com menos detalhe".
- **Oradores maiores ou menores que o druida:** pode mandar, eu acerto o tamanho no recorte.

Salve em `para_outra_ia/9_oradores/oradores_mesmo_pixel.png` e me avise.

---

## Plano B: o molde (use este se o de cima falhar)

Anexe **só** `para_outra_ia/9_oradores/molde_oradores.png` e a folha dos 6 oradores. O molde tem o druida no tamanho exato e 6 quadrados vazios do tamanho certo para os ajoelhados.

> Edite a primeira imagem: desenhe **um personagem ajoelhado dentro de cada quadrado claro**, com o design da segunda imagem. Use **exatamente o mesmo tamanho de pixel do personagem que já está desenhado à esquerda**: cada personagem ocupa o quadrado inteiro, da linha do chão até o topo. Contorno preto de 1 pixel, igual ao dele. Não mexa no personagem da esquerda nem no fundo magenta. Apague as linhas dos quadrados no final.

Pedir para **editar** uma imagem que já tem os pixels no tamanho certo prende o Gemini à grade. Pedir para desenhar do zero deixa ele inventar o tamanho.
