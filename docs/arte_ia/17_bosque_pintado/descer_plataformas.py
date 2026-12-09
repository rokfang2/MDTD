# Desce as plataformas da cena pintada para ficarem ao alcance do pulo.
# O fundo atrás vem da panorâmica limpa (fundo_base.png), alinhada pixel a pixel.
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
pintado = np.asarray(Image.open('bosque_pintado.jpg').convert('RGB')).astype(int)
base = np.asarray(Image.open('fundo_base.png').convert('RGB')).astype(int)
out = pintado.copy()
# (x0, y0, x1, y1) da plataforma com as raízes penduradas, e quanto desce (px da imagem)
PLATS = [(780,555,1135,720,170),(1190,460,1565,650,165),(1665,345,2050,530,185),(2125,410,2495,565,88),(3000,580,3300,700,30)]
moves = []
for x0,y0,x1,y1,dy in PLATS:
    diff = np.abs(pintado[y0:y1,x0:x1]-base[y0:y1,x0:x1]).sum(axis=2) > 60
    m = ndimage.binary_closing(diff, iterations=3)
    m = ndimage.binary_fill_holes(m)
    lab, n = ndimage.label(m)
    sizes = ndimage.sum(m, lab, range(1, n+1))
    m = np.isin(lab, [i+1 for i,s in enumerate(sizes) if s > 150])   # tira pontinhos soltos
    apaga = ndimage.binary_dilation(m, iterations=6)
    cola = ndimage.binary_erosion(m, iterations=2)
    out[y0:y1,x0:x1][apaga] = base[y0:y1,x0:x1][apaga]
    moves.append((x0,y0,x1,y1,dy,cola))
for x0,y0,x1,y1,dy,cola in moves:
    out[y0+dy:y1+dy, x0:x1][cola] = pintado[y0:y1,x0:x1][cola]
Image.fromarray(out.astype(np.uint8)).save('bosque_pintado_ajustado.png')
