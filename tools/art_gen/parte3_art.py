#!/usr/bin/env python3
"""Gera a pixel art da parte 3 (Claviceps e objetos de memória) em grade nativa do estilo A.

Saída: scripts/parte3/claviceps_art.gd (mapas de caracteres + paleta) e prévias PNG em 4x
(nearest) para revisão. Determinístico. Uso: python tools/art_gen/parte3_art.py [pasta_previas]
"""
import math, os, random, sys
from PIL import Image, ImageDraw

PALETTE = {
    "o": (26, 15, 36), "d": (59, 31, 79), "p": (94, 52, 120), "m": (176, 74, 168), "l": (215, 155, 224),
    "c": (255, 228, 164), "g": (150, 110, 46), "y": (214, 172, 82), "Y": (240, 210, 120), "b": (74, 46, 28),
    "w": (247, 240, 220), "r": (122, 40, 64), "s": (96, 112, 70), "k": (40, 26, 20),
}
INV = {v: k for k, v in PALETTE.items()}

def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))

def col(k):
    return PALETTE[k] + (255,)

def outline(img):
    w, h = img.size
    px = img.load()
    out = img.copy()
    po = out.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] and px[nx, ny][:3] != PALETTE["o"]:
                        po[x, y] = col("o")
                        break
    return out

def horn(d, x0, y0, length, bend, width, dark="d", light="p", tip="m"):
    """Esporão (escleródio) curvo: chifre roxo-escuro afinando para a ponta."""
    pts = []
    for i in range(length):
        t = i / max(1, length - 1)
        cx = x0 + bend * (t ** 1.6)
        cy = y0 - i
        r = max(0.5, width * (1 - 0.75 * t))
        d.ellipse([cx - r, cy - 0.6, cx + r, cy + 0.6], fill=col(dark))
        if r > 1.2:
            d.point((round(cx - r * 0.35), cy), fill=col(light))
        pts.append((cx, cy))
    d.point((round(pts[-1][0]), round(pts[-1][1])), fill=col(tip))

def stalk(d, x0, y0, x1, y1, head=True):
    d.line([x0, y0, x1, y1], fill=col("y"), width=1)
    if head:
        for i in range(4):
            d.point((x1 + (i % 2) - 0.5 + 0.5, y1 - i), fill=col("Y" if i % 2 else "g"))

def boss_frame(kind, t=0):
    W, H = 48, 64
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    sway = {"idle0": 0, "idle1": 1, "sing": 0, "strike": 0}.get(kind, 0)
    cx = 24 + sway
    # Saia de centeio (pernas): feixe de colmos dourados.
    for i in range(-7, 8):
        x = cx + i * 1.3
        d.line([x, 63, x + i * 0.25, 44], fill=col("y" if i % 3 else "g"), width=1)
    d.rectangle([cx - 9, 42, cx + 9, 45], fill=col("b"))  # amarração de palha
    d.line([cx - 9, 43, cx + 9, 43], fill=col("g"))
    # Tronco: escleródio grande e curvo.
    for y in range(18, 44):
        t2 = (y - 18) / 26
        r = 7 + 3 * math.sin(math.pi * t2)
        off = 2 * math.sin(t2 * 2.4) + sway * (1 - t2)
        d.line([cx - r + off, y, cx + r + off, y], fill=col("d"))
        d.point((round(cx - r + off + 2), y), fill=col("p"))
        d.point((round(cx + r + off - 1), y), fill=col("o"))
    # Bocas do coro (três): abertas no canto (tell) e no golpe.
    open_ = kind in ("sing", "strike")
    for i, (mx, my) in enumerate(((cx - 4, 26), (cx + 3, 31), (cx - 2, 37))):
        mx += sway * 0.5
        if open_:
            d.ellipse([mx - 2, my - 2, mx + 2, my + 2], fill=col("c"))
            d.ellipse([mx - 1, my - 1, mx + 1, my + 1], fill=col("r"))
        else:
            d.line([mx - 2, my, mx + 2, my], fill=col("c"))
    # Coroa: três esporões e espigas.
    lean = sway * 2 + (1 if kind == "sing" else 0)
    horn(d, cx - 5, 20, 14, -3 + lean, 2.2)
    horn(d, cx + 1, 19, 18, 1 + lean, 2.6)
    horn(d, cx + 6, 20, 12, 4 + lean, 2.0)
    for hx in (cx - 9, cx + 10):
        stalk(d, hx, 22, hx + (2 if hx > cx else -2) + lean, 10)
    # Braços: colmos longos com foice de esporão na ponta.
    if kind == "strike":
        arms = (((cx - 7, 24), (cx - 21, 12)), ((cx + 7, 24), (cx + 21, 12)))
    elif kind == "sing":
        arms = (((cx - 7, 26), (cx - 18, 18)), ((cx + 7, 26), (cx + 18, 18)))
    else:
        arms = (((cx - 7, 26), (cx - 15, 40 + sway)), ((cx + 7, 26), (cx + 15, 40 - sway)))
    for (ax, ay), (bx, by) in arms:
        d.line([ax, ay, bx, by], fill=col("y"), width=2)
        side = -1 if bx < cx else 1
        for k in range(5):
            d.point((bx + side * (k // 2), by - k + 2), fill=col("d"))
            d.point((bx + side * (k // 2) + side, by - k + 2), fill=col("m" if k == 4 else "p"))
    # Olhos lilás discretos entre os esporões.
    d.point((cx - 2, 22), fill=col("l"))
    d.point((cx + 3, 22), fill=col("l"))
    return outline(img)

def boss_death(frame):
    """Colapso em 6 poses: o coro se cala, os esporões caem e o feixe de centeio tomba."""
    base = boss_frame("idle0")
    W, H = base.size
    img = canvas(W, H)
    px = base.load()
    rnd = random.Random(31 + frame)
    sink = [0, 4, 10, 18, 26, 34][frame]
    tilt = [0, 0.05, 0.12, 0.22, 0.35, 0.45][frame]
    lose = [0, 0.0, 0.08, 0.2, 0.32, 0.4][frame]
    for y in range(H):
        for x in range(W):
            c = px[x, y]
            if not c[3]:
                continue
            if rnd.random() < lose * (1 - y / H):
                continue
            ny = y + int(sink * (1 - y / H) ** 0.8)
            nx = x + int((H - y) * tilt * 0.6)
            if 0 <= nx < W and 0 <= ny < H:
                img.putpixel((nx, ny), c)
    d = ImageDraw.Draw(img)
    # Grãos de esporão espalhados no chão, crescendo com o colapso.
    for i in range(frame * 4):
        gx = 6 + rnd.randrange(36)
        d.line([gx, 62, gx + 1, 61], fill=col("d"))
    if frame == 5:
        d.line([8, 63, 40, 63], fill=col("g"))
    return outline(img)

def memory_object(name):
    W, H = 20, 26
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    if name == "espantalho":
        d.line([10, 25, 10, 6], fill=col("b"), width=2)
        d.line([2, 11, 18, 11], fill=col("b"), width=1)
        d.rectangle([6, 9, 14, 18], fill=col("r"))
        d.line([6, 13, 14, 13], fill=col("g"))
        d.ellipse([7, 2, 13, 8], fill=col("y"))
        d.polygon([(5, 3), (15, 3), (10, 0)], fill=col("b"))
        for x in (2, 3, 17, 18):
            d.point((x, 12), fill=col("Y"))
        d.point((9, 5), fill=col("o")); d.point((11, 5), fill=col("o"))
    elif name == "espiga":
        d.line([10, 25, 10, 8], fill=col("y"), width=1)
        for i in range(6):
            y = 9 + i * 2
            d.point((8, y), fill=col("Y")); d.point((12, y + 1), fill=col("Y"))
        horn(d, 10, 9, 8, 2, 1.6)
        d.line([7, 24, 13, 24], fill=col("g"))
    elif name == "sino":
        d.line([3, 3, 17, 3], fill=col("b"), width=2)
        d.line([4, 3, 4, 25], fill=col("b")); d.line([16, 3, 16, 25], fill=col("b"))
        d.polygon([(7, 7), (13, 7), (15, 17), (5, 17)], fill=col("g"))
        d.line([7, 8, 7, 15], fill=col("Y"))
        d.rectangle([9, 17, 11, 19], fill=col("k"))
        d.line([9, 5, 11, 5], fill=col("k"))
    elif name == "moinho":
        d.polygon([(7, 25), (13, 25), (12, 10), (8, 10)], fill=col("b"))
        d.rectangle([9, 18, 11, 25], fill=col("k"))
        for a in range(4):
            ang = a * math.pi / 2 + math.pi / 8
            d.line([10, 9, 10 + 9 * math.cos(ang), 9 + 9 * math.sin(ang)], fill=col("w"), width=1)
        d.ellipse([9, 8, 11, 10], fill=col("g"))
    elif name == "saco":
        d.ellipse([4, 9, 16, 25], fill=col("y"))
        d.rectangle([7, 5, 13, 10], fill=col("y"))
        d.line([6, 9, 14, 9], fill=col("b"))
        d.line([8, 15, 12, 15], fill=col("g")); d.line([8, 19, 12, 19], fill=col("g"))
        for gx, gy in ((3, 24), (17, 23), (15, 25)):
            d.point((gx, gy), fill=col("d"))
    elif name == "pao":
        d.ellipse([2, 15, 18, 25], fill=col("g"))
        d.ellipse([3, 15, 17, 22], fill=col("y"))
        for x in (6, 10, 14):
            d.line([x, 17, x + 1, 19], fill=col("Y"))
        d.point((9, 23), fill=col("d")); d.point((12, 22), fill=col("d"))
        d.line([1, 25, 19, 25], fill=col("b"))
    return outline(img)

def to_rows(img):
    w, h = img.size
    px = img.load()
    rows = []
    for y in range(h):
        row = ""
        for x in range(w):
            c = px[x, y]
            row += "." if c[3] == 0 else INV[c[:3]]
        rows.append(row)
    return rows

def baseline(img):
    return img.getbbox()[3]

def main():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    preview = sys.argv[1] if len(sys.argv) > 1 else None
    sprites = {}
    for k in ("idle0", "idle1", "sing", "strike"):
        sprites["boss_" + k] = boss_frame(k)
    for f in range(6):
        sprites["boss_death_%d" % f] = boss_death(f)
    for name in ("espantalho", "espiga", "sino", "moinho", "saco", "pao"):
        sprites["mem_" + name] = memory_object(name)
    lines = ["extends RefCounted", "## Pixel art da parte 3 em grade nativa (estilo A, ampliada 4x pelo jogo).",
             "## GERADO por tools/art_gen/parte3_art.py — edite o gerador, não este arquivo.", "",
             "const SCALE = 4.0", "static var cache: Dictionary = {}", "", "const PALETTE = {"]
    for k, v in PALETTE.items():
        lines.append('\t"%s": Color8(%d, %d, %d),' % (k, *v))
    lines += ["}", "", "const SPRITES = {"]
    for name, img in sprites.items():
        rows = to_rows(img)
        lines.append('\t"%s": [' % name)
        for r in rows:
            lines.append('\t\t"%s",' % r)
        lines.append("\t],")
    lines += ["}", "", "static func texture(name: String) -> Texture2D:",
              "\tif cache.has(name):", "\t\treturn cache[name]",
              "\tvar rows: Array = SPRITES[name]",
              "\tvar image = Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)",
              "\tfor y in range(rows.size()):", "\t\tvar row: String = rows[y]",
              "\t\tfor x in range(row.length()):", "\t\t\tvar key = row[x]",
              "\t\t\tif key != \".\":", "\t\t\t\timage.set_pixel(x, y, PALETTE[key])",
              "\tvar result = ImageTexture.create_from_image(image)", "\tcache[name] = result", "\treturn result", "",
              "## Retângulo de desenho com a última linha opaca (os pés) assentada em `at`.",
              "static func floor_rect(name: String, at: Vector2) -> Rect2:",
              "\tvar rows: Array = SPRITES[name]", "\tvar foot = rows.size()",
              "\twhile foot > 0 and String(rows[foot - 1]).replace(\".\", \"\").is_empty():", "\t\tfoot -= 1",
              "\tvar size = Vector2(String(rows[0]).length(), rows.size()) * SCALE",
              "\treturn Rect2(at + Vector2(-size.x * 0.5, -foot * SCALE), size)", ""]
    out = os.path.join(root, "scripts", "parte3", "claviceps_art.gd")
    with open(out, "w") as fh:
        fh.write("\n".join(lines))
    if preview:
        os.makedirs(preview, exist_ok=True)
        sheet = canvas(48 * 10 + 20 * 6 + 40, 64)
        x = 0
        for name, img in sprites.items():
            sheet.paste(img, (x, 64 - img.size[1]), img)
            x += img.size[0] + 4
        bg = Image.new("RGBA", sheet.size, (32, 22, 52, 255))
        bg.alpha_composite(sheet)
        bg.resize((sheet.size[0] * 4, sheet.size[1] * 4), Image.NEAREST).save(os.path.join(preview, "parte3_sprites_4x.png"))
    print("ok", out, len(sprites), "sprites")

if __name__ == "__main__":
    main()
