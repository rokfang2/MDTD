# Recorta as folhas do chefe (Hospedeiro + Azurescens) do Gemini, fundo magenta, em quadros para o jogo.
# Grade de 6 colunas x 2 fileiras. Cada fileira usa UMA janela (união das caixas), então o movimento
# entre quadros fica como no desenho. A âncora de cada fileira é a formiga em si (pixels marrons da
# carapaça): a ponta do abdômen (direita, ela olha para a esquerda) e a linha dos pés. Assim efeitos
# (esporos, anel do pulso, raízes) não deslocam o corpo entre animações. Saída: assets/chefe/ + chefe.json.
import os, json
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, '..', '..', '..', 'assets', 'chefe')
os.makedirs(SAIDA, exist_ok=True)
ESCALA = 1.6
PIXEL = 4          # tamanho do pixel no jogo (bloco PIXELxPIXEL)

FOLHAS = [
    ('folha_a', ('andar', 'raizes')),
    ('folha_b', ('esporos', 'investida')),
    ('folha_c', ('pulso', 'ruptura')),
    ('folha_d', ('fase2', 'morte')),
]

def fundo(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return (r > 140) & (b > 140) & (g < 140) & (np.minimum(r, b) - g > 50)

def marrom(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return (r > 70) & (r < 215) & (r - g > 35) & (g - b > -5) & (r - b > 45) & ~fundo(a)

def faixas(fg):
    linhas = fg.sum(1) > 2
    ys = np.where(linhas)[0]
    meio = fg.shape[0] // 2
    # corta no maior vão vazio perto do meio
    vazios = [y for y in range(ys[0], ys[-1]) if not linhas[y]]
    corte = min(vazios, key=lambda y: abs(y - meio)) if vazios else meio
    return [(ys[0], corte), (corte + 1, ys[-1])]

meta = {}
for nome, anims in FOLHAS:
    img = np.asarray(Image.open(os.path.join(AQUI, nome + '.jpg')).convert('RGB'))
    fg = ~fundo(img)
    # tira ruído isolado do jpg
    br = marrom(img)
    w = img.shape[1] / 6.0
    for (y0, y1), anim in zip(faixas(fg), anims):
        caixas, ancoras = [], []
        for i in range(6):
            xa, xb = int(i * w), int((i + 1) * w)
            m = fg[y0:y1 + 1, xa:xb]
            yy, xx = np.where(m)
            caixas.append((xa + xx.min(), y0 + yy.min(), xa + xx.max(), y0 + yy.max()))
            bm = br[y0:y1 + 1, xa:xb]
            cols = np.where(bm.sum(0) > 3)[0]
            rows = np.where(bm.sum(1) > 3)[0]
            ancoras.append((xa + cols.max(), y0 + rows.max()))
        # janela comum relativa à âncora de cada quadro
        esq = max(a[0] - c[0] for c, a in zip(caixas, ancoras))
        dir_ = max(c[2] - a[0] for c, a in zip(caixas, ancoras))
        cima = max(a[1] - c[1] for c, a in zip(caixas, ancoras))
        baixo = max(c[3] - a[1] for c, a in zip(caixas, ancoras))
        for i, (ax, ay) in enumerate(ancoras):
            x0, x1, yA, yB = ax - esq, ax + dir_ + 1, ay - cima, ay + baixo + 1
            rgb = np.zeros((yB - yA, x1 - x0, 3), np.uint8)
            m = np.zeros((yB - yA, x1 - x0), bool)
            sx0, sy0 = max(x0, 0), max(yA, 0)
            sx1, sy1 = min(x1, img.shape[1]), min(yB, img.shape[0])
            # só o conteúdo da própria coluna (não pega o vizinho)
            ca, cb = int(i * w), int((i + 1) * w)
            sx0, sx1 = max(sx0, ca), min(sx1, cb)
            rgb[sy0 - yA:sy1 - yA, sx0 - x0:sx1 - x0] = img[sy0:sy1, sx0:sx1]
            m[sy0 - yA:sy1 - yA, sx0 - x0:sx1 - x0] = fg[sy0:sy1, sx0:sx1]
            ri, gi, bi = rgb[..., 0].astype(int), rgb[..., 1].astype(int), rgb[..., 2].astype(int)
            rosa = m & (ri - gi > 40) & (bi - gi > 25) & (ri >= bi - 10)
            rgb[..., 2] = np.where(rosa, np.clip(gi + (bi - gi) // 4, 0, 255), bi).astype(np.uint8)
            rgb[~m] = (40, 22, 22)
            q = Image.fromarray(np.dstack([rgb, (m * 255).astype(np.uint8)]), 'RGBA')
            # Pixel grande: reduz direto para 1/PIXEL do tamanho no jogo e amplia sem suavizar,
            # cada pixel vira um bloco PIXELxPIXEL (o jogo desenha com filtro nearest).
            peq = (round(q.width * ESCALA / PIXEL), round(q.height * ESCALA / PIXEL))
            q = q.resize(peq, Image.LANCZOS)
            a = np.asarray(q).copy()
            a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
            q = Image.fromarray(a, 'RGBA').resize((peq[0] * PIXEL, peq[1] * PIXEL), Image.NEAREST)
            tam = q.size
            q.save(os.path.join(SAIDA, '%s_%d.png' % (anim, i)))
        # âncora dentro do quadro (já na escala do jogo): ponta do abdômen e pés
        meta[anim] = {'w': tam[0], 'h': tam[1], 'ax': round(esq * ESCALA), 'ay': round(cima * ESCALA)}
        print(anim, tam, meta[anim])
json.dump(meta, open(os.path.join(SAIDA, 'chefe.json'), 'w'), indent=1)
