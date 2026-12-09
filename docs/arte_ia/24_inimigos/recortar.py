# Recorta as folhas de inimigos do Gemini (fundo magenta) em quadros prontos para o jogo.
# Cada folha é uma grade: N colunas iguais e 2 linhas (faixas achadas pela projeção).
# Todos os quadros de uma linha usam a MESMA janela (união das caixas), então o movimento
# relativo entre quadros fica como o desenho original (sem tremer). O magenta vira
# transparente; a borda recebe cor escura antes de reduzir, para não sobrar halo rosa.
# A redução vai direto para o tamanho no mundo (o jogo desenha em escala 1).
import os
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, '..', '..', '..', 'assets', 'inimigos', 'novos')
os.makedirs(SAIDA, exist_ok=True)
PIXEL = 4          # tamanho do pixel no jogo (bloco PIXELxPIXEL), o mesmo do chefe

# folha, colunas, nomes das duas linhas, escala para o mundo
FOLHAS = [
    ('chifruda', 6, ('andar', 'ataque'), 0.45),
    ('cuspidora', 6, ('andar', 'ataque'), 0.45),
    ('voadora', 6, ('voar', 'ataque'), 0.42),
    ('cuspe', 4, ('voo', 'impacto'), 0.14),
]

def fundo(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    return (r > 150) & (b > 150) & (g < 130) & (np.minimum(r, b) - g > 60)

for nome, cols, linhas, escala in FOLHAS:
    img = np.asarray(Image.open(os.path.join(AQUI, nome + '.jpg')).convert('RGB'))
    bg = fundo(img)
    fg = ~bg
    ys = np.where(fg.sum(1) > 3)[0]
    faixas = []
    ini = ant = ys[0]
    for y in ys[1:]:
        if y - ant > 30:
            faixas.append((ini, ant)); ini = y
        ant = y
    faixas.append((ini, ant))
    assert len(faixas) == 2, (nome, faixas)
    w = img.shape[1] // cols
    for (y0, y1), linha in zip(faixas, linhas):
        caixas = []
        for i in range(cols):
            m = fg[y0:y1 + 1, i * w:(i + 1) * w]
            yy, xx = np.where(m)
            caixas.append((xx.min(), yy.min(), xx.max(), yy.max()))
        ux0 = min(c[0] for c in caixas); uy0 = min(c[1] for c in caixas)
        ux1 = max(c[2] for c in caixas); uy1 = max(c[3] for c in caixas)
        for i in range(cols):
            x0 = i * w
            rgb = img[y0 + uy0:y0 + uy1 + 1, x0 + ux0:x0 + ux1 + 1].copy()
            m = fg[y0 + uy0:y0 + uy1 + 1, x0 + ux0:x0 + ux1 + 1]
            # Tira o rosa do fundo que vaza na borda e no brilho (despill): onde vermelho e azul
            # sobem juntos acima do verde e o azul não domina (não é cogumelo violeta), o azul cai.
            ri, gi, bi = rgb[..., 0].astype(int), rgb[..., 1].astype(int), rgb[..., 2].astype(int)
            rosa = m & (ri - gi > 40) & (bi - gi > 25) & (ri >= bi - 10)
            rgb[..., 2] = np.where(rosa, np.clip(gi + (bi - gi) // 4, 0, 255), bi).astype(np.uint8)
            rgb[~m] = (34, 16, 22)
            rgba = np.dstack([rgb, (m * 255).astype(np.uint8)])
            q = Image.fromarray(rgba, 'RGBA')
            # Pixel grande (igual ao chefe): reduz para 1/PIXEL do tamanho no jogo e amplia sem
            # suavizar, cada pixel vira um bloco PIXELxPIXEL.
            peq = (max(1, round(q.width * escala / PIXEL)), max(1, round(q.height * escala / PIXEL)))
            q = q.resize(peq, Image.LANCZOS)
            a = np.asarray(q).copy()
            a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
            q = Image.fromarray(a, 'RGBA').resize((peq[0] * PIXEL, peq[1] * PIXEL), Image.NEAREST)
            tam = q.size
            q.save(os.path.join(SAIDA, '%s_%s_%d.png' % (nome, linha, i)))
        print(nome, linha, 'quadro', tam)
