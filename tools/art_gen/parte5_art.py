#!/usr/bin/env python3
"""Pixel art da parte 5 (Amanita, Mãe de Todos os Sonhos; Oxalis Roxa; memórias do Centro).

Saída: scripts/parte5/centro_art.gd. Determinístico. Uso: python tools/art_gen/parte5_art.py [pasta_previas]
Amanita muscaria: chapéu vermelho com verrugas brancas, lamelas brancas, anel, bulbo com anéis.
"""
import math, os, sys
from PIL import ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
from gd_sprites import canvas, outline, collapse_frames, write_gd

PALETTE = {
    "o": (26, 15, 36), "r": (196, 40, 44), "R": (232, 84, 70), "d": (130, 24, 36), "w": (244, 236, 220),
    "s": (196, 186, 166), "t": (220, 210, 190), "y": (240, 200, 110), "m": (150, 120, 190), "M": (190, 160, 230),
    "p": (110, 70, 150), "P": (80, 46, 110), "g": (120, 170, 90), "n": (84, 54, 40), "c": (160, 120, 80),
    "k": (60, 40, 30), "l": (120, 230, 210), "f": (240, 170, 210),
}
OUT = PALETTE["o"]
C = lambda k: PALETTE[k] + (255,)


def amanita(pose):
    W, H = 60, 80
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    cx = 30
    sway = {"idle0": 0, "idle1": 1, "tell": -2, "strike": 3, "speak": 0}[pose]
    lift = {"idle0": 0, "idle1": 1, "tell": 4, "strike": -2, "speak": 2}[pose]
    # Bulbo com anéis (volva) e fios de micélio no chão.
    d.ellipse([cx - 13, 64, cx + 13, 79], fill=C("w"))
    for y in (68, 72, 76):
        d.arc([cx - 13, y - 6, cx + 13, y + 4], 20, 160, fill=C("s"))
    for k in range(-3, 4):
        d.line([cx + k * 5, 78, cx + k * 8, 79], fill=C("t"))
    # Pé com anel.
    for y in range(22 - lift, 68):
        t = (y - (22 - lift)) / max(1, 68 - (22 - lift))
        off = sway * (1 - t) ** 1.4
        r = 6 + 4 * t
        d.line([cx - r + off, y, cx + r + off, y], fill=C("w"))
        d.point((round(cx + r + off), y), fill=C("s"))
    ring = 42 - lift // 2
    d.chord([cx - 12 + sway * 0.5, ring - 2, cx + 12 + sway * 0.5, ring + 8], 0, 180, fill=C("t"))
    # Braços de micélio: abertos no aviso, estendidos no golpe, recolhidos ao falar.
    reach = {"idle0": 8, "idle1": 9, "tell": 16, "strike": 22, "speak": 5}[pose]
    for side in (-1, 1):
        x0 = cx + side * 8 + sway * 0.6
        pts = [(x0, 38 - lift), (x0 + side * reach * 0.5, 44 - lift - (6 if pose == "tell" else 0)), (x0 + side * reach, 50 - lift - (10 if pose == "strike" else 0))]
        d.line(pts, fill=C("t"), width=2)
        d.point((round(pts[-1][0]), round(pts[-1][1])), fill=C("l"))
    # Chapéu: vermelho com verrugas brancas.
    top = 4 - lift
    hx = cx + sway
    d.chord([hx - 26, top, hx + 26, top + 34], 180, 360, fill=C("r"))
    d.arc([hx - 20, top + 3, hx + 6, top + 18], 200, 290, fill=C("R"))
    d.line([hx - 25, top + 17, hx + 25, top + 17], fill=C("d"))
    for gx in range(int(hx - 22), int(hx + 23), 2):
        d.point((gx, top + 18), fill=C("w"))
    for wx, wy in ((-18, 9), (-10, 5), (-2, 3), (7, 4), (15, 7), (21, 12), (-22, 14), (-6, 11), (4, 10), (12, 13)):
        d.rectangle([hx + wx, top + wy, hx + wx + 2, top + wy + 1], fill=C("w"))
    # Rosto sob a aba: olhos fechados (calma) ou abertos e luminosos (aviso/golpe).
    ey = top + 22
    for ex in (-5, 4):
        if pose in ("tell", "strike"):
            d.rectangle([hx + ex, ey, hx + ex + 1, ey + 1], fill=C("l"))
        else:
            d.line([hx + ex - 1, ey + 1, hx + ex + 2, ey + 1], fill=C("s"))
    if pose == "speak":
        d.line([hx - 2, ey + 5, hx + 2, ey + 5], fill=C("s"))
    return outline(img, OUT)


def oxalis():
    img = canvas(16, 20)
    d = ImageDraw.Draw(img)
    d.line([8, 19, 8, 9], fill=C("g"))
    for ang in (-90, 30, 150):
        a = math.radians(ang)
        x, y = 8 + 4 * math.cos(a), 7 + 4 * math.sin(a)
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=C("p"))
        d.point((round(x), round(y)), fill=C("M"))
    d.ellipse([6, 5, 10, 9], fill=C("f"))
    d.point((8, 7), fill=C("y"))
    d.line([4, 19, 12, 19], fill=C("n"))
    return outline(img, OUT)


def memory(name):
    W, H = 20, 26
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    if name == "semente":
        d.ellipse([5, 14, 15, 25], fill=C("c"))
        d.line([10, 14, 10, 6], fill=C("g"))
        d.ellipse([10, 4, 15, 8], fill=C("g"))
        d.ellipse([5, 6, 10, 10], fill=C("g"))
        for k in range(-3, 4):
            d.point((10 + k * 2, 25), fill=C("t"))     # fios da Rede sob a semente
    elif name == "anel":
        d.ellipse([1, 8, 19, 25], fill=C("c"))
        for r in (7, 5, 3):
            d.ellipse([10 - r, 16 - r * 0.9, 10 + r, 16 + r * 0.9], outline=C("n"))
        d.point((10, 16), fill=C("l"))
    elif name == "eco":
        d.ellipse([3, 10, 17, 25], fill=C("m"))
        d.ellipse([6, 13, 14, 22], fill=C("P"))
        d.arc([0, 4, 20, 20], 200, 340, fill=C("M"))
        d.arc([3, 0, 17, 14], 200, 340, fill=C("M"))
    elif name == "pacto":
        d.rectangle([2, 8, 18, 24], fill=C("t"))
        d.line([2, 8, 18, 8], fill=C("c")); d.line([2, 24, 18, 24], fill=C("c"))
        d.line([5, 18, 8, 15], fill=C("g")); d.line([5, 15, 9, 19], fill=C("k"))   # folha riscada
        d.chord([11, 14, 17, 20], 180, 360, fill=C("r"))                            # chapéu
    elif name == "mapa":
        d.polygon([(1, 10), (7, 8), (13, 10), (19, 8), (19, 24), (13, 25), (7, 24), (1, 25)], fill=C("t"))
        d.line([7, 8, 7, 24], fill=C("s")); d.line([13, 10, 13, 25], fill=C("s"))
        d.line([3, 14, 11, 18], fill=C("g")); d.line([11, 18, 17, 13], fill=C("g"))
        d.rectangle([14, 19, 17, 22], fill=C("p"))
    elif name == "trono":
        d.polygon([(2, 25), (18, 25), (15, 14), (10, 10), (5, 14)], fill=C("n"))
        for k in range(4):
            d.line([4 + k * 4, 25, 2 + k * 5, 18], fill=C("k"))
        d.ellipse([8, 13, 12, 17], fill=C("l"))
    return outline(img, OUT)


def main():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    preview = sys.argv[1] if len(sys.argv) > 1 else None
    sprites = {}
    for pose in ("idle0", "idle1", "tell", "strike", "speak"):
        sprites["amanita_" + pose] = amanita(pose)
    for i, f in enumerate(collapse_frames(sprites["amanita_idle0"], 77, PALETTE["w"])):
        sprites["amanita_death_%d" % i] = outline(f, OUT)
    sprites["oxalis"] = oxalis()
    for name in ("semente", "anel", "eco", "pacto", "mapa", "trono"):
        sprites["mem_" + name] = memory(name)
    out = os.path.join(root, "scripts", "parte5", "centro_art.gd")
    write_gd(out, PALETTE, sprites, ["Pixel art da parte 5 em grade nativa (estilo A, ampliada 4x pelo jogo).",
                                     "GERADO por tools/art_gen/parte5_art.py — edite o gerador, não este arquivo."],
             preview, "parte5")
    print("ok", out, len(sprites), "sprites")


if __name__ == "__main__":
    main()
