# Separa as plataformas da cena (arvores_altas_com_plataformas.jpg) usando o fundo limpo
# (fundo_base.jpg): sai o cenário sem plataformas (só com o chão) e cada plataforma em PNG.
import json
import numpy as np
from PIL import Image
from scipy import ndimage
pint = np.asarray(Image.open('arvores_altas_com_plataformas.jpg').convert('RGB')).astype(int)
base = np.asarray(Image.open('fundo_base.jpg').convert('RGB')).astype(int)
H, W = pint.shape[:2]
k = 1.04
caixas = [(495,705,990,1065),(755,970,930,1015),(1055,1280,860,940),(1345,1560,900,980),(1615,1830,950,1035),
          (1895,2090,1005,1080),(1070,1285,557,645),(1440,1650,595,675),(1295,1510,410,505),(760,970,295,380),
          (1055,1280,225,335),(1345,1560,260,350),(1615,1830,310,395)]
out = pint.copy()
info = []
for n,(x0,x1,y0,y1) in enumerate(caixas):
    x0,x1,y0,y1 = int(x0*k)-25, int(x1*k)+25, int(y0*k)-25, int(y1*k)+25
    # deslocamento local do fundo limpo (o Gemini empurrou a parte de baixo)
    best = None
    for dy in range(-12,13):
        for dx in range(-4,5):
            ring = np.abs(pint[y0:y1,x0:x1]-base[y0+dy:y1+dy,x0+dx:x1+dx]).sum(axis=2)
            score = np.concatenate([ring[:12].ravel(), ring[-6:].ravel(), ring[:,:12].ravel(), ring[:,-12:].ravel()]).mean()
            if best is None or score < best[0]: best = (score,dx,dy)
    _,dx,dy = best
    b = base[y0+dy:y1+dy, x0+dx:x1+dx]
    diff = np.abs(pint[y0:y1,x0:x1]-b).sum(axis=2) > 75
    m = ndimage.binary_closing(diff, iterations=3)
    m = ndimage.binary_fill_holes(m)
    lab, cnt = ndimage.label(m)
    if cnt:
        sizes = ndimage.sum(m, lab, range(1,cnt+1))
        m = lab == (int(np.argmax(sizes))+1)
    apaga = ndimage.binary_dilation(m, iterations=6)
    out[y0:y1,x0:x1][apaga] = b[apaga]
    cola = ndimage.binary_erosion(m, iterations=1)
    ys, xs = np.nonzero(cola)
    rgba = np.zeros((y1-y0, x1-x0, 4), np.uint8)
    rgba[...,:3] = pint[y0:y1,x0:x1]
    rgba[...,3] = cola*255
    rgba = rgba[ys.min():ys.max()+1, xs.min():xs.max()+1]
    Image.fromarray(rgba,'RGBA').save(f'plataformas/p{n+1:02d}.png')
    info.append({"n":n+1,"x":int(x0+xs.min()),"y":int(y0+ys.min()),"w":int(rgba.shape[1]),"h":int(rgba.shape[0]),"shift":[dx,dy],"score":round(best[0],1)})
Image.fromarray(out.astype(np.uint8)).save('cena_sem_plataformas.png')
json.dump(info, open('plataformas/plataformas.json','w'), indent=1)
for i in info: print(i)
