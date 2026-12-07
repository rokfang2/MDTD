# Prompts — estilo A (tudo em bloco 2)

Como usar:
- Anexe 2 imagens de referência em cada pedido: a imagem da intro (druida flutuando sobre a lótus) e `gemini/druida/druida_v1.jpg`.
- Gere um prompt por vez, no mesmo chat, para o estilo se manter.
- Confira e recorte a marca d'água visível antes de me mandar.
- Salve em PNG (não JPG) e coloque em `gemini/formiga/` ou `gemini/cenario/`.

---

## 1. Formiga comum — andando (4 quadros)

```
Pixel art sprite sheet of a giant forest ant infected by a parasitic fungus, for a 2D side-scrolling game.
Match EXACTLY the pixel art style of the attached images: detailed HD pixel art, soft painterly shading
made of visible square pixels, warm rim light, dark desaturated shadows, small bioluminescent glows.
No thick black cartoon outline; shapes defined by light and shadow.

Creature: dark reddish-brown chitin with subtle highlights, segmented abdomen, six thin jointed legs,
one glowing cyan eye, three or four thin orange cordyceps mushroom stalks with round caps growing from
its back, a patch of green moss where the stalks emerge. Menacing but readable silhouette.

Sheet: 4 frames of a walking cycle in a single horizontal row, evenly spaced, same size and scale in
every frame, strict side view, facing LEFT, feet on the same baseline, legs alternating naturally.
Background: flat solid magenta #FF00FF, no shadows on the background, no gradient, no text, no border.
```

## 2. Chão e plataforma (faixa contínua)

```
Pixel art tileset strip for a 2D side-scrolling game, matching EXACTLY the pixel art style of the
attached images: detailed HD pixel art, soft painterly shading made of visible square pixels, dark
purple fungal forest mood, dark desaturated shadows, subtle bioluminescent accents.

Top row: a long ground surface seen from the side — dark soil with tangled roots, a layer of soft
green moss on top with small drips hanging from the edge, a few tiny glowing cyan mushrooms.
It must tile seamlessly left-to-right (the left and right edges must match).

Bottom row: a short floating platform of the same material (moss on top, roots and soil underneath,
rounded ends), shown whole, separate from the strip.

Strict side view, flat lighting direction from the top, no perspective.
Background: flat solid magenta #FF00FF, no gradient, no text, no border.
```

---

Depois que estes dois funcionarem: formiga voadora, cuspidora, formiga-chefe (o Hospedeiro) e fundo da floresta, no mesmo esquema.
