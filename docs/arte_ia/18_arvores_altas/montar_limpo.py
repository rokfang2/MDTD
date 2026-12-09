# Árvores altas montada do zero sobre o fundo limpo (fundo_base.jpg):
# chão padrão (faixa do Bosque, pecas_floresta/chao.png) e plataformas do Bosque
# (pecas_floresta/plat_*.png) nas posições que o pulo pede. Sai cena_arvores_altas.png
# e plataformas.json (x, linha de pisar, largura, em px da imagem).
import json
import numpy as np
from PIL import Image
base = Image.open('fundo_base.jpg').convert('RGBA')
W, H = base.size
PECAS = '../pecas_floresta/'
CHAO_Y = 1226                     # linha de pisar do chão
chao = Image.open(PECAS + 'chao.png'); CHAO_PISAR = 40
cena = base.copy()
y_faixa = CHAO_Y - CHAO_PISAR
# terra funda abaixo da faixa: a própria terra da faixa espelhada para baixo, escurecendo
terra = np.asarray(chao)[95:, :, :].astype(float)          # só a parte de terra (sem grama)
abaixo = H - (y_faixa + chao.height)
linhas = []
flip = False
while sum(len(l) for l in linhas) < abaixo + 2:
    linhas.append(terra[::-1] if not flip else terra); flip = not flip
bloco = np.concatenate(linhas)[:abaixo + 2]
escuro = np.linspace(0.85, 0.35, len(bloco))[:, None, None]
bloco[..., :3] *= escuro
bloco[..., 3] = 255
faixa_terra = Image.fromarray(bloco.astype(np.uint8), 'RGBA')
x = 0; flip = False
while x < W:
    peca = faixa_terra.transpose(Image.FLIP_LEFT_RIGHT) if flip else faixa_terra
    cena.alpha_composite(peca, (x, y_faixa + chao.height - 2))
    x += faixa_terra.width; flip = not flip
x = 0; flip = False
while x < W:
    peca = chao.transpose(Image.FLIP_LEFT_RIGHT) if flip else chao
    cena.alpha_composite(peca, (x, y_faixa))
    x += chao.width; flip = not flip
PL = {n: Image.open(PECAS + f'plat_{n}.png') for n in (1, 2, 4, 5, 6)}
PISAR = 14
# (peça, x, linha de pisar): zigue-zague largo, ~98 px por degrau (o pulo alcança ~120).
# Ida para a direita, volta para a esquerda e a última embaixo da abertura no céu,
# de onde o druida pula para as copas (saída para o Mirante).
ESCADA = [(1, 150, 1128), (6, 630, 1030), (4, 1050, 932), (2, 1525, 834), (5, 2000, 736),
          (6, 1575, 638), (1, 1095, 540), (6, 670, 442), (4, 1090, 344)]
plats = []
for n, px, walk in ESCADA:
    p = PL[n]
    cena.alpha_composite(p, (px, walk - PISAR))
    plats.append([px, walk, p.width])
cena.convert('RGB').save('cena_arvores_altas.png')
json.dump(plats, open('plataformas.json', 'w'))
print(len(plats), 'plataformas; chão em', CHAO_Y)
