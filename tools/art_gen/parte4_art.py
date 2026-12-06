#!/usr/bin/env python3
"""Pixel art da parte 4 (Irmãs Amanita, frutos e objetos de memória do Antigo Mercado).

Saída: scripts/parte4/mercado_art.gd. Determinístico. Uso: python tools/art_gen/parte4_art.py [pasta_previas]
Phalloides ("chapéu-da-morte"): chapéu liso oliva-claro, lamelas brancas, anel e volva.
Pantherina: chapéu castanho com verrugas brancas, anel e base em bulbo com colar.
"""
import math, os, sys
from PIL import ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
from gd_sprites import canvas, outline, collapse_frames, write_gd

PALETTE = {
    "o": (26, 15, 36), "w": (239, 234, 219), "s": (191, 184, 160), "v": (216, 208, 184),
    "g": (154, 168, 106), "G": (200, 208, 160), "q": (110, 122, 72),
    "b": (122, 82, 50), "B": (168, 120, 74), "n": (84, 54, 34), "e": (60, 120, 70), "a": (230, 170, 70),
    "r": (210, 70, 60), "R": (240, 120, 90), "l": (90, 150, 60), "k": (60, 40, 30), "y": (214, 172, 82),
    "c": (150, 110, 70), "m": (180, 160, 120), "p": (140, 100, 150), "t": (200, 190, 170),
}
OUT = PALETTE["o"]
C = lambda k: PALETTE[k] + (255,)


def sister(kind, pose):
    W, H = 44, 60
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    cx = 22
    lean = {"idle0": 0, "idle1": 1, "tell": -3, "strike": 5}[pose]
    lift = {"idle0": 0, "idle1": 1, "tell": 4, "strike": -2}[pose]
    # Base: volva (phalloides) ou bulbo com colar (pantherina).
    if kind == "phalloides":
        d.ellipse([cx - 9, 50, cx + 9, 59], fill=C("v"))
        d.arc([cx - 9, 48, cx + 9, 58], 200, 340, fill=C("s"))
    else:
        d.ellipse([cx - 8, 49, cx + 8, 59], fill=C("w"))
        d.line([cx - 8, 52, cx + 8, 52], fill=C("s"))
    # Pé (corpo) curvo com o anel (saia).
    for y in range(22 - lift, 54):
        t = (y - (22 - lift)) / max(1, 54 - (22 - lift))
        off = lean * (1 - t) ** 1.5
        r = 4 + 2 * t
        d.line([cx - r + off, y, cx + r + off, y], fill=C("w"))
        d.point((round(cx + r + off), y), fill=C("s"))
    ring_y = 32 - lift // 2
    d.ellipse([cx - 8 + lean * 0.5, ring_y, cx + 8 + lean * 0.5, ring_y + 5], fill=C("t"))
    d.line([cx - 8 + lean * 0.5, ring_y + 4, cx + 8 + lean * 0.5, ring_y + 4], fill=C("s"))
    # Braços-véu: tiras finas que se abrem no aviso e avançam no golpe.
    arm = {"idle0": 6, "idle1": 7, "tell": 12, "strike": 16}[pose]
    for side in (-1, 1):
        ax = cx + lean * 0.6
        d.line([ax + side * 5, 30 - lift, ax + side * (5 + arm), 38 - lift + (4 if pose == "idle0" else 0)], fill=C("t"), width=2)
    # Chapéu.
    top = 6 - lift
    hx = cx + lean
    if kind == "phalloides":
        d.chord([hx - 16, top, hx + 16, top + 20], 180, 360, fill=C("g"))
        d.arc([hx - 12, top + 2, hx + 6, top + 12], 200, 300, fill=C("G"))
        d.line([hx - 15, top + 10, hx + 15, top + 10], fill=C("q"))
        for gx in range(int(hx - 13), int(hx + 14), 2):
            d.point((gx, top + 11), fill=C("w"))       # lamelas brancas
        eye = C("e")
    else:
        d.chord([hx - 17, top, hx + 17, top + 22], 180, 360, fill=C("b"))
        d.arc([hx - 13, top + 2, hx + 5, top + 12], 200, 300, fill=C("B"))
        d.line([hx - 16, top + 11, hx + 16, top + 11], fill=C("n"))
        for wx, wy in ((-10, 5), (-3, 3), (5, 4), (11, 7), (-13, 9), (0, 8), (8, 9)):
            d.rectangle([hx + wx, top + wy, hx + wx + 1, top + wy + 1], fill=C("w"))   # verrugas
        eye = C("a")
    # Olhos sob a aba do chapéu.
    ey = top + 14
    open_ = pose in ("tell", "strike")
    for ex in (-4, 3):
        if open_:
            d.rectangle([hx + ex, ey, hx + ex + 1, ey + 1], fill=eye)
        else:
            d.line([hx + ex, ey + 1, hx + ex + 1, ey + 1], fill=eye)
    return outline(img, OUT)


def fruit(real):
    img = canvas(10, 11)
    d = ImageDraw.Draw(img)
    d.ellipse([1, 2, 9, 10], fill=C("r"))
    d.point((3, 4), fill=C("R"))
    d.point((4, 4), fill=C("R"))
    d.line([5, 0, 5, 2], fill=C("k"))
    d.line([6, 1, 8, 0], fill=C("l") if real else C("q"))
    if not real:
        # Isca: duas pintinhas brancas quase invisíveis (o cheiro é que não mente).
        d.point((6, 6), fill=C("t"))
        d.point((3, 8), fill=C("t"))
    return outline(img, OUT)


def memory(name):
    W, H = 20, 26
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    if name == "placa":
        d.line([4, 25, 4, 10], fill=C("n"), width=2)
        d.line([15, 25, 15, 10], fill=C("n"), width=2)
        d.rectangle([1, 6, 18, 16], fill=C("c"))
        for y in (8, 10, 12, 14):
            d.line([3, y, 14 - (y % 3), y], fill=C("k"))
        d.line([3, 14, 16, 12], fill=C("r"))           # linha riscada
    elif name == "cesto":
        d.chord([1, 12, 19, 25], 0, 180, fill=C("y"))
        for x in range(2, 19, 3):
            d.line([x, 18, x + 1, 24], fill=C("c"))
        d.arc([3, 6, 17, 20], 180, 360, fill=C("c"))
        for fx, fy in ((5, 13), (9, 12), (13, 13)):
            d.ellipse([fx, fy, fx + 3, fy + 3], fill=C("r"))
    elif name == "semente":
        d.ellipse([3, 9, 17, 25], fill=C("m"))
        d.rectangle([6, 5, 14, 10], fill=C("m"))
        d.line([5, 9, 15, 9], fill=C("n"))
        for sx, sy in ((2, 24), (17, 23), (15, 25), (5, 25)):
            d.point((sx, sy), fill=C("n"))
    elif name == "balanca":
        d.line([10, 25, 10, 6], fill=C("n"), width=2)
        d.line([2, 7, 18, 7], fill=C("y"))
        d.line([3, 7, 3, 13], fill=C("s")); d.line([17, 7, 17, 11], fill=C("s"))
        d.chord([0, 11, 6, 16], 0, 180, fill=C("y"))
        d.chord([14, 9, 20, 14], 0, 180, fill=C("y"))
        d.rectangle([6, 23, 14, 25], fill=C("k"))
    elif name == "jarro":
        d.polygon([(5, 25), (15, 25), (17, 14), (13, 8), (7, 8), (3, 14)], fill=C("c"))
        d.rectangle([7, 4, 13, 8], fill=C("c"))
        d.line([6, 12, 11, 20], fill=C("k"))           # rachadura
        d.polygon([(15, 18), (19, 24), (14, 25)], fill=C("t"))   # caldo branco escorrido
    elif name == "moeda":
        d.ellipse([3, 9, 17, 23], fill=C("y"))
        d.ellipse([5, 11, 15, 21], outline=C("c"))
        d.line([10, 13, 10, 19], fill=C("l"))
        d.line([10, 15, 13, 13], fill=C("l"))
        d.line([1, 25, 19, 25], fill=C("n"))
    return outline(img, OUT)


def main():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    preview = sys.argv[1] if len(sys.argv) > 1 else None
    sprites = {}
    for kind in ("phalloides", "pantherina"):
        for pose in ("idle0", "idle1", "tell", "strike"):
            sprites["%s_%s" % (kind, pose)] = sister(kind, pose)
        for i, f in enumerate(collapse_frames(sprites[kind + "_idle0"], 41 if kind == "phalloides" else 53,
                                              PALETTE["s"])):
            sprites["%s_death_%d" % (kind, i)] = outline(f, OUT)
    sprites["fruto_real"] = fruit(True)
    sprites["fruto_isca"] = fruit(False)
    for name in ("placa", "cesto", "semente", "balanca", "jarro", "moeda"):
        sprites["mem_" + name] = memory(name)
    out = os.path.join(root, "scripts", "parte4", "mercado_art.gd")
    write_gd(out, PALETTE, sprites, ["Pixel art da parte 4 em grade nativa (estilo A, ampliada 4x pelo jogo).",
                                     "GERADO por tools/art_gen/parte4_art.py — edite o gerador, não este arquivo."],
             preview, "parte4")
    print("ok", out, len(sprites), "sprites")


if __name__ == "__main__":
    main()
