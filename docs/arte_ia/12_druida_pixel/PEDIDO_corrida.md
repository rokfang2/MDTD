# Pedido: corrida do druida em pixel art (correção)

## Por que está travada
- Os quadros não seguem um ciclo: tem poses repetidas, fora de ordem, e duas quase paradas.
- A cabeça sobe e desce sem ritmo, e o corpo muda de tamanho entre os quadros.
- A capa muda de forma a cada quadro, em vez de balançar.

## Anexe
1. `gemini/druida/druida_pixel_mock5.jpg`: o druida aprovado (o **design**).
2. `gemini/druida/druida_pixel_corrida_folha.jpg`: a folha anterior, para mostrar o que corrigir.

## Texto para o Gemini

> A primeira imagem é o personagem aprovado. A segunda é uma folha de corrida que ficou travada: as poses não seguem um ciclo, a cabeça pula e o tamanho muda. Refaça a corrida do zero, com o mesmo personagem e o mesmo estilo de pixel art da primeira imagem.
>
> **Ciclo de corrida com 8 quadros**, numa linha só, nesta ordem:
> 1. contato: perna da frente esticada tocando o chão, a de trás esticada atrás;
> 2. descida: perna da frente dobra e recebe o peso; corpo no ponto mais baixo;
> 3. passagem: a perna de trás passa por baixo do corpo;
> 4. impulso: a perna de apoio empurra, corpo no ponto mais alto, os dois pés no ar;
> 5 a 8: o mesmo que 1 a 4, com as pernas e os braços trocados.
>
> Regras:
> - **Mesmo tamanho de personagem em todos os quadros** e o **mesmo tamanho de pixel** (pixels grandes e quadrados, como na primeira imagem);
> - de lado, **virado para a direita**, tronco levemente inclinado para frente;
> - a cabeça sobe e desce **só um pouco**: 1 pixel nos quadros 2 e 6 (mais baixa) e 1 pixel nos 4 e 8 (mais alta). Fora isso, fica na mesma altura;
> - **braços opostos às pernas**, balançando junto;
> - **a capa de pétalas sempre para trás**, ondulando suave de um quadro para o outro, sem mudar de forma de repente;
> - **contorno escuro da cor de cada parte** (marrom-escuro na pele, verde-escuro na túnica, creme-escuro na capa), **não preto**;
> - todos os quadros com o mesmo espaço entre eles, pés na mesma linha de chão, nada cortado na borda;
> - **fundo magenta liso (#FF00FF)**, sem texto, sem números e sem marca d'água.

## Se vier errado
- **Quadros com tamanhos diferentes:** pode mandar, eu alinho.
- **Mais ou menos de 8 quadros, ou poses repetidas:** peça de novo, repetindo a lista dos 8 quadros.
- **Depois de 2 ou 3 tentativas ruins:** comece uma conversa nova.

Salve em `para_outra_ia/12_druida_pixel/corrida_v2.png` e me avise.
