# Monta a cena final de Árvores altas a partir da versão com plataformas do Gemini:
# - as 6 plataformas de baixo ficam onde estão (lá o fundo limpo não bate);
# - as de cima (onde o fundo limpo bate pixel a pixel) saem e voltam em zigue-zague,
#   cada uma ~98 px acima da anterior (o pulo alcança ~120 px da imagem);
# - cópias extras ligam o chão às plataformas de baixo.
import json
import numpy as np
from PIL import Image
from scipy import ndimage
pint = np.asarray(Image.open('arvores_altas_com_plataformas.jpg').convert('RGB')).astype(int)
base = np.asarray(Image.open('fundo_base.jpg').convert('RGB')).astype(int)
k = 1.04
CAIXAS = {1:(495,705,990,1065),2:(755,970,930,1015),3:(1055,1280,860,940),4:(1345,1560,900,980),5:(1615,1830,950,1035),
          6:(1895,2090,1005,1080),7:(1070,1285,557,645),8:(1440,1650,595,675),9:(1295,1510,410,505),10:(760,970,295,380),
          11:(1055,1280,225,335),12:(1345,1560,260,350),13:(1615,1830,310,395)}
def recorta(n):
    x0,x1,y0,y1 = CAIXAS[n]
    x0,x1,y0,y1 = int(x0*k)-25, int(x1*k)+25, int(y0*k)-25, int(y1*k)+25
    diff = np.abs(pint[y0:y1,x0:x1]-base[y0:y1,x0:x1]).sum(axis=2) > 75
    m = ndimage.binary_fill_holes(ndimage.binary_closing(diff, iterations=3))
    lab, cnt = ndimage.label(m)
    m = lab == (int(np.argmax(ndimage.sum(m, lab, range(1,cnt+1))))+1)
    ys, xs = np.nonzero(m)
    sl = (slice(ys.min(), ys.max()+1), slice(xs.min(), xs.max()+1))
    rgb = pint[y0:y1,x0:x1][sl]; mm = ndimage.binary_erosion(m, iterations=1)[sl]
    # linha onde se pisa: primeira linha com grama em 60% do miolo
    g = (rgb[...,1] > rgb[...,0]) & (rgb[...,1] > rgb[...,2] + 20) & mm
    w = rgb.shape[1]
    walk = next(y for y in range(rgb.shape[0]) if g[y, w//5:w-w//5].mean() > 0.6)
    # nada acima dos tufos de grama (tira toco de tronco grudado na plataforma)
    mm[:max(0, walk - 14)] = False
    return {"rgb":rgb, "mask":mm, "x":x0+xs.min(), "y":y0+ys.min(), "walk":walk, "apaga":(ndimage.binary_dilation(m, iterations=6), x0, y0)}
spr = {n: recorta(n) for n in CAIXAS}
out = pint.copy()
# apaga as de cima (fundo limpo alinhado)
MOVE = [7,8,9,11,12]   # a 13 fica: o Gemini desenhou um tronco sob ela que o fundo limpo não tem
for n in MOVE:
    ap, x0, y0 = spr[n]["apaga"]
    h, w = ap.shape
    out[y0:y0+h, x0:x0+w][ap] = base[y0:y0+h, x0:x0+w][ap]
def cola(n, x, walk_y):
    s = spr[n]; h, w = s["mask"].shape
    y = walk_y - s["walk"]
    out[y:y+h, x:x+w][s["mask"]] = s["rgb"][s["mask"]]
    return [int(x), int(walk_y), int(w)]
L, R = 1090, 1400
plats = []
for n in [1,2,3,4,5,6,10,13]:
    s = spr[n]; plats.append([int(s["x"]), int(s["y"] + s["walk"]), int(s["mask"].shape[1])])
plats.append(cola(7, 200, 1120))    # do chão esquerdo (1226) para a 1 (1015)
plats.append(cola(13, 2150, 1110))  # do chão direito para a 6
plats.append(cola(9, R + 20, 800))
plats.append(cola(7, L - 30, 700))
plats.append(cola(9, R + 5, 600))
plats.append(cola(7, L + 10, 500))
plats.append(cola(12, R + 10, 400))
plats.append(cola(11, L - 40, 300))
plats.append(cola(12, R - 20, 202))
Image.fromarray(out.astype(np.uint8)).save('cena_arvores_altas.png')
json.dump(sorted(plats, key=lambda p: -p[1]), open('plataformas.json','w'))
for p in sorted(plats, key=lambda p: -p[1]): print(p)
