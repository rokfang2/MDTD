# Pinta os degraus de volta (galhos/"branches" do Formigueiro em level_data.gd) na cena:
# saliências de terra batida recortadas da borda da própria laje do andar 2.
# Mundo = (px - 160, py - 610) na imagem (bg_top -610).
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
FONTE = os.path.join(AQUI, "cena_formigueiro_sem_degraus.png")
SAIDA = os.path.join(AQUI, "..", "..", "..", "assets", "textures", "cena_formigueiro.png")
DEGRAUS = [(1600,680,60), (1700,470,60), (760,350,70), (695,290,55), (480,64,60), (610,64,60), (1355,-5,70)]

img = Image.open(FONTE).convert("RGBA")
# borda da laje do andar 2 (superfície em y=68 no mundo): 6 px acima da pisada até 30 abaixo
lip = img.crop((1000 + 160, 68 - 8 + 610, 1200 + 160, 68 + 30 + 610))
H = lip.size[1]
for x, y, w in DEGRAUS:
    W = w + 16
    peca = lip.resize((W, H), Image.NEAREST) if W > lip.size[0] else lip.crop((0, 0, W, H))
    # forma: tampo reto, laterais arredondadas e fundo afunilando (um torrão pendurado)
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((0, 4, W - 1, 18), radius=6, fill=255)
    d.polygon([(6, 14), (W - 7, 14), (W // 2 + 8, H - 1), (W // 2 - 10, H - 1)], fill=255)
    # sombra
    sombra = Image.new("RGBA", (W + 8, H + 10), (0, 0, 0, 0))
    sm = Image.new("L", (W + 8, H + 10), 0)
    sm.paste(m, (4, 8))
    sm = sm.filter(ImageFilter.GaussianBlur(4)).point(lambda v: int(v * 0.55))
    sombra.putalpha(sm)
    px, py = x - 8 + 160, y - 4 - 4 + 610   # pisada (y) na linha 8 da peça (borda clara da laje)
    img.alpha_composite(sombra, (px - 4, py))
    peca.putalpha(m)
    img.alpha_composite(peca, (px, py))
img.save(SAIDA)
print("ok", len(DEGRAUS))
