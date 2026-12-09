# Peças da floresta recortadas da cena do Bosque (bosque_pintado.jpg contra o fundo limpo
# fundo_base.png, alinhados pixel a pixel): plataformas e uma faixa de chão padrão.
import numpy as np
def limpa_cor(rgb, m, walk):
    # Tira o fundo grudado: luz amarela e folhas claras. Na grama fica só o verde ou o escuro;
    # abaixo dela, só o marrom (raiz/terra) ou o escuro.
    r, g, b = rgb[...,0], rgb[...,1], rgb[...,2]
    lum = (r + g + b) / 3
    linhas = np.arange(m.shape[0])[:, None]
    grama = (g > r + 8) | (lum < 80)
    terra = ((r > g + 6) & (lum < 175)) | (lum < 70)
    amarelo = (lum > 150) & (np.abs(r - g) < 30) & (b < g - 40)
    ok = np.where(linhas < walk + 24, grama | terra, terra) & ~amarelo
    m = m & ok
    m = ndimage.binary_opening(m, iterations=1)
    lab, cnt = ndimage.label(m)
    if cnt:
        m = lab == (int(np.argmax(ndimage.sum(m, lab, range(1,cnt+1))))+1)
    return ndimage.binary_fill_holes(m)
from PIL import Image
from scipy import ndimage
pint = np.asarray(Image.open('17_bosque_pintado/bosque_pintado.jpg').convert('RGB')).astype(int)
base = np.asarray(Image.open('17_bosque_pintado/fundo_base.png').convert('RGB')).astype(int)
CAIXAS = [(780,555,1135,720),(1190,460,1565,650),(1665,345,2050,530),(2125,410,2495,565),(2560,480,2930,630),(3000,580,3300,700)]
for n,(x0,y0,x1,y1) in enumerate(CAIXAS, 1):
    x0-=15; x1+=15; y0-=15; y1+=25
    diff = np.abs(pint[y0:y1,x0:x1]-base[y0:y1,x0:x1]).sum(axis=2) > 60
    m = ndimage.binary_fill_holes(ndimage.binary_closing(diff, iterations=3))
    lab, cnt = ndimage.label(m)
    m = lab == (int(np.argmax(ndimage.sum(m, lab, range(1,cnt+1))))+1)
    rgb = pint[y0:y1,x0:x1]
    g = (rgb[...,1] > rgb[...,0]) & (rgb[...,1] > rgb[...,2] + 20) & m
    ys, xs = np.nonzero(m)
    w = xs.max()-xs.min()
    walk = next(y for y in range(m.shape[0]) if g[y, xs.min()+w//5:xs.max()-w//5].mean() > 0.6)
    m[:max(0, walk-14)] = False                       # nada acima dos tufos (toco de tronco)
    m[walk+120:] = False                              # nada muito abaixo (tronco que segura)
    m = limpa_cor(rgb, m, walk)
    ys, xs = np.nonzero(m)
    sl = (slice(ys.min(), ys.max()+1), slice(xs.min(), xs.max()+1))
    out = np.zeros(m[sl].shape + (4,), np.uint8)
    out[...,:3] = rgb[sl]; out[...,3] = m[sl]*255
    Image.fromarray(out,'RGBA').save(f'pecas_floresta/plat_{n}.png')
    print(f'plat_{n}', out.shape[1], out.shape[0], 'pisar', walk-ys.min())
# chão: faixa do Bosque com o topo de grama em 905 (trecho plano do meio)
x0, x1, top = 1250, 1990, 905
y0 = top - 40
diff = np.abs(pint[y0:,x0:x1]-base[y0:,x0:x1]).sum(axis=2) > 60
m = ndimage.binary_closing(diff, iterations=2)
rgbc = pint[y0:,x0:x1]
r, g, b = rgbc[...,0], rgbc[...,1], rgbc[...,2]
m &= (g > r + 8) | ((r+g+b)/3 < 80)                   # acima da grama: só tufo verde
m[40+12:] = True                                      # abaixo da linha de grama é tudo chão
m = ndimage.binary_opening(m, iterations=1) | (np.arange(m.shape[0])[:,None] >= 52)
out = np.zeros(m.shape + (4,), np.uint8)
out[...,:3] = pint[y0:,x0:x1]; out[...,3] = m*255
Image.fromarray(out,'RGBA').save('pecas_floresta/chao.png')
print('chao', out.shape[1], out.shape[0], 'pisar', 40)
