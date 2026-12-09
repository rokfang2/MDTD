# Recorta a folha da Calêndula (MDTD/art/flowers/calendula_sprites.jfif): 6 quadros da flor
# parada brilhando. Fundo azul-escuro liso -> transparente; cada quadro alinhado pela base
# de pedra; pixelado em blocos de 3x3 (em 4x4 as pétalas e as runas somem).
import os
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "..", "..", "..", "assets", "textures", "calendula")
ALTURA = 180         # altura do quadro no mundo (px)
PIXEL = 3             # tamanho do bloco de pixel no mundo

a = np.asarray(Image.open(os.path.join(AQUI, "calendula_sprites.jfif")).convert("RGB")).astype(int)
bg = np.median(a[:40].reshape(-1, 3), axis=0)
d = np.abs(a - bg).sum(2)
m = d > 60
on = m.sum(0) > 3
runs, s = [], None
for x, v in enumerate(on):
    if v and s is None: s = x
    if not v and s is not None: runs.append((s, x)); s = None
if s is not None: runs.append((s, len(on)))
runs = [r for r in runs if r[1] - r[0] > 50]
assert len(runs) == 6, runs

ys = np.where(m.sum(1) > 3)[0]
# faíscas da folha ficam de fora (o jogo desenha as suas): começa no topo da flor
topo = np.where(m[:, runs[0][0]:runs[0][1]].sum(1) > 40)[0].min()
y0, y1 = topo - 6, ys.max() + 4
W = 580
linhas = round(ALTURA / PIXEL)
passo = (y1 - y0) / linhas
colunas = int(W / passo)
os.makedirs(SAIDA, exist_ok=True)
for i, (x0, x1) in enumerate(runs):
    # centro da base de pedra: pixels de conteúdo nas 60 linhas de baixo
    base = m[ys.max() - 60:ys.max(), x0:x1]
    cx = x0 + np.where(base.any(0))[0].mean()
    cx0 = int(round(cx - colunas * passo / 2))
    out = np.zeros((linhas, colunas, 4), np.uint8)
    for r in range(linhas):
        for c in range(colunas):
            ya, yb = int(y0 + r * passo), int(y0 + (r + 1) * passo)
            xa, xb = int(cx0 + c * passo), int(cx0 + (c + 1) * passo)
            xa, xb = max(xa, 0), min(xb, a.shape[1])
            cel = a[ya:yb, xa:xb].reshape(-1, 3)
            dm = d[ya:yb, xa:xb].reshape(-1)
            # só pixels do próprio quadro (não do vizinho)
            fora = (np.arange(xa, xb) < x0 - 20) | (np.arange(xa, xb) > x1 + 20)
            dm = np.where(np.tile(fora, yb - ya), 0, dm)
            cheio = dm > 40
            if cheio.mean() > 0.4:
                out[r, c, :3] = np.median(cel[cheio], axis=0)
                out[r, c, 3] = 255
    img = Image.fromarray(out, "RGBA")
    img = img.resize((colunas * PIXEL, linhas * PIXEL), Image.NEAREST)
    img.save(os.path.join(SAIDA, "calendula_%d.png" % i))
print("quadros", len(runs), "tamanho", colunas * PIXEL, "x", linhas * PIXEL)
