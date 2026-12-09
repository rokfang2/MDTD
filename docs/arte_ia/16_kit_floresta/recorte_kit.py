# Recorte nÃ­tido: grade medida (periodo P, borda em F + P*k), cor = mediana do miolo da cÃ©lula.
import sys, json
import numpy as np
from PIL import Image
src, outdir = sys.argv[1], sys.argv[2]
P, F = 10.5, 9.7
im = np.asarray(Image.open(src).convert('RGB')).astype(int)
H, W = im.shape[:2]
nx, ny = int((W - F) // P), int((H - F) // P)
cells = np.zeros((ny, nx, 3), np.uint8)
for j in range(ny):
    cy = F + P * j + P / 2
    for i in range(nx):
        cx = F + P * i + P / 2
        blk = im[int(cy-2.5):int(cy+3.5), int(cx-2.5):int(cx+3.5)].reshape(-1, 3)
        cells[j, i] = np.median(blk, axis=0)
def cell(v): return int((v - F) // P)
pieces = {"chao":(84,212,1260,752),"ponta_esq":(1344,212,1932,756),"ponta_dir":(2016,212,2600,752),
          "plat_p":(84,988,544,1300),"plat_m":(672,988,1404,1332),"plat_g":(1536,988,2604,1312)}
info = {}
for name,(x0,y0,x1,y1) in pieces.items():
    c = cells[cell(y0-8):cell(y1+8)+1, cell(x0-8):cell(x1+8)+1].astype(int)
    r,g,b = c[...,0],c[...,1],c[...,2]
    mag = (r > 140) & (b > 120) & (g < 100) & (b > g + 60)
    a = np.where(mag, 0, 255).astype(np.uint8)
    # franja: célula meio magenta (tom rosado) encostada no fundo some
    pink = (r > g + 15) & (b > g + 5)
    for _ in range(2):
        tr = a == 0
        near = np.zeros_like(tr)
        near[1:] |= tr[:-1]; near[:-1] |= tr[1:]; near[:,1:] |= tr[:,:-1]; near[:,:-1] |= tr[:,1:]
        a[pink & near] = 0
    out = np.dstack([c.astype(np.uint8), a])
    ys, xs = np.nonzero(a)
    top = TOP if name in ('chao','ponta_esq','ponta_dir') and 'TOP' in globals() else ys.min()
    if name == 'chao': globals()['TOP'] = top = ys.min()
    out = out[top:ys.max()+1, xs.min():xs.max()+1]
    h, w = out.shape[:2]
    al = out[...,3]
    walk = info['chao']['walk'] if name.startswith('ponta') else next(y for y in range(h) if (al[y, w//5:w-w//5] > 0).mean() >= 0.85)
    Image.fromarray(out, 'RGBA').save(f'{outdir}/{name}.png')
    info[name] = {"size":[w,h],"walk":walk}
    if name.startswith('ponta'):
        cols = [x for x in range(w) if al[walk, x] > 0]
        info[name]['top_from'], info[name]['top_to'] = cols[0], cols[-1]
    print(name, (w,h), 'walk', walk, 'cores', len(np.unique(out[al>0][:, :3], axis=0)))
json.dump(info, open(f'{outdir}/kit.json','w'), indent=1)
