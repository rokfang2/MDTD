# Ajusta a pintura das Ruínas do Gemini para a jogabilidade:
# 1) alarga os dois vãos entre os blocos altos (de ~172 px para ~395 px), repetindo colunas
#    do próprio fundo de dentro do vão: no jogo (1 px = 0,879) o vão fica ~347; do bloco alto
#    só se cruza com pulo + dash (pulo ~214 + dash ~176);
# 2) abre o poço escuro (que só era uma coluna sombreada) num buraco de verdade: a queda
#    para a fase 2.
import os
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
img = np.asarray(Image.open(os.path.join(AQUI, 'ruinas_gemini.jpg')).convert('RGB')).astype(np.float32)

def inserir(a, em, de, ate):
    fatia = a[:, de:ate]
    return np.concatenate([a[:, :em], fatia, a[:, em:]], axis=1)

# +80 a mais em cada vão (dez/2026): com a escadinha de volta dentro do vão, o degrau mais alto
# não pode ficar ao alcance de um pulo do outro lado. Vão final ~395 px (~347 no jogo).
img = inserir(img, 1430, 1400, 1480)            # vão 1: +80
img = inserir(img, 1430, 1360, 1502)            # vão 1: +142
D = 222
img = inserir(img, 2238 + D, 2180 + D, 2260 + D)          # vão 2: +80
img = inserir(img, 2238 + D, 2170 + D, 2306 + D)          # vão 2: +136
D2 = D + 80

# Poço: coluna sombreada x 1845-1970 (original) -> +142. Escurece do topo dos blocos até embaixo.
x0, x1 = 1845 + D, 1970 + D
h = img.shape[0]
for y in range(752, h):
    k = 0.16 if y < 900 else 0.16 * max(0.35, 1.0 - (y - 900) / 700)
    img[y, x0:x1] *= k
# contorno escuro nas bordas do buraco
img[752:h, x0:x0 + 4] *= 0.5
img[752:h, x1 - 4:x1] *= 0.5

# 2b) tijolinhos na parede dentro de cada vão (nada de escada): três pedras saindo da parede
#     OPOSTA ao poço profundo, uma acima da outra (vão 1: parede da esquerda; vão 2: da direita).
#     Quem cai sobe pulando de uma para a outra. No jogo são "branches" (atravessáveis por baixo).
#     Topos 1012/921/836 = chão do jogo 600/520/445.
fonte = img.copy()
W, H = 46, 26
CAPA_X = 1090                                            # capa de pedra do degrau da fonte (topo 836)
capa = fonte[834:834 + H, CAPA_X:CAPA_X + W].copy()
capa[-4:] *= 0.55                                        # aresta de baixo escura
for topo in (1012, 921, 836):
    y0 = topo - 2
    for x, espelho in ((1342, False), (2763 - W, True)):
        c = capa[:, ::-1] if espelho else capa
        img[y0 + H:y0 + H + 8, x:x + W] *= 0.6           # sombra na parede logo abaixo
        img[y0:y0 + H, x:x + W] = c

# 3) bordas: o jogo deixa 182 px de margem de câmera de cada lado (160 do mundo); sem isso os arcos
#    de entrada e saída ficariam fora do alcance do druida. Estende a escuridão das bordas.
PAD = 182
esq = img[:, :12].mean(axis=1, keepdims=True) * 0.55
dir_ = img[:, -12:].mean(axis=1, keepdims=True) * 0.55
img = np.concatenate([np.repeat(esq, PAD, axis=1), img, np.repeat(dir_, PAD, axis=1)], axis=1)

out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
out.save(os.path.join(AQUI, 'ruinas_ajustada.png'))
print(out.size)
