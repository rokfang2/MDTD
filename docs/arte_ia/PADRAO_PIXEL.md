# Padrão de pixel do jogo

O druida define o padrão. Tudo segue ele.

| Item | Valor |
|---|---|
| Tamanho do pixel na tela | **3×3** (1 pixel da arte = 3 pixels na tela) |
| Personagem de pé | **~55 pixels** de altura (o druida) |
| Personagem ajoelhado | **~38 pixels** de altura |
| Inimigo pequeno (formiga) | **~20 a 25 pixels** de altura |
| Contorno | **preto, 1 pixel** |
| Sprite (quadro) | **64×64 pixels** para personagens |

## Como pedir ao Gemini
O Gemini **não conta pixels**: a imagem sai grande, e o pixel sai do tamanho que ele "achar". Por isso, **sempre junte três coisas**:

1. **Anexe o druida** (`gemini/druida/druida_pixel_mock5.jpg`) e diga: "mesmo tamanho de pixel deste personagem".
2. **Dê o número como sprite pequeno:** "sprite de 64×64 pixels; o personagem tem uns 38 pixels de altura; pixels grandes e visíveis, pouco detalhe". Ele não acerta o número exato, mas isso força pixels grandes.
3. **Peça junto com o druida na mesma imagem**, quando possível. É o que mais garante a mesma escala.

## Como eu confiro
Eu meço a grade de cada imagem. Se o boneco ficar entre **~33 e 43 pixels** (ajoelhado) ou **~50 e 60** (de pé), ele entra em 3×3 do jeito que veio, sem eu mexer na arte. Se ficar fora disso, peça de novo dizendo "pixels maiores" ou "pixels menores".
