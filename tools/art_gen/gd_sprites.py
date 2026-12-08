"""Utilitários compartilhados dos geradores de pixel art das fases (estilo A, grade nativa).

write_gd() grava um script GDScript com PALETTE + SPRITES (mapas de caracteres) e as funções
texture(name) e floor_rect(name, at), no mesmo formato de scripts/parte3/claviceps_art.gd.
"""
import os, random, math
from PIL import Image, ImageDraw


def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(img, out_rgb):
    w, h = img.size
    px = img.load()
    res = img.copy()
    po = res.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] and px[nx, ny][:3] != out_rgb:
                        po[x, y] = out_rgb + (255,)
                        break
    return res


def collapse_frames(base, seed, bits_color=None, n=6):
    """Seis poses de colapso a partir da pose parada: afunda, tomba e perde pedaços."""
    W, H = base.size
    frames = []
    for frame in range(n):
        img = canvas(W, H)
        px = base.load()
        rnd = random.Random(seed + frame)
        sink = [0, 4, 10, 18, 26, 34][frame] * H // 64
        tilt = [0, 0.05, 0.12, 0.22, 0.35, 0.45][frame]
        lose = [0, 0.0, 0.08, 0.2, 0.32, 0.4][frame]
        for y in range(H):
            for x in range(W):
                c = px[x, y]
                if not c[3] or rnd.random() < lose * (1 - y / H):
                    continue
                ny = y + int(sink * (1 - y / H) ** 0.8)
                nx = x + int((H - y) * tilt * 0.6)
                if 0 <= nx < W and 0 <= ny < H:
                    img.putpixel((nx, ny), c)
        if bits_color:
            d = ImageDraw.Draw(img)
            for i in range(frame * 4):
                gx = 4 + rnd.randrange(W - 8)
                d.line([gx, H - 2, gx + 1, H - 3], fill=bits_color + (255,))
        frames.append(img)
    return frames


def write_gd(path, palette, sprites, header, preview_dir=None, preview_name="sprites"):
    inv = {v: k for k, v in palette.items()}
    lines = ["extends RefCounted"] + ["## " + h for h in header] + ["", "const SCALE = 4.0", "static var cache: Dictionary = {}", "", "const PALETTE = {"]
    for k, v in palette.items():
        lines.append('\t"%s": Color8(%d, %d, %d),' % (k, *v))
    lines += ["}", "", "const SPRITES = {"]
    for name, img in sprites.items():
        w, h = img.size
        px = img.load()
        lines.append('\t"%s": [' % name)
        for y in range(h):
            row = "".join("." if px[x, y][3] == 0 else inv[px[x, y][:3]] for x in range(w))
            lines.append('\t\t"%s",' % row)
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
    with open(path, "w") as fh:
        fh.write("\n".join(lines))
    if preview_dir:
        os.makedirs(preview_dir, exist_ok=True)
        total = sum(i.size[0] + 4 for i in sprites.values())
        hmax = max(i.size[1] for i in sprites.values())
        sheet = Image.new("RGBA", (total, hmax), (40, 28, 56, 255))
        x = 0
        for img in sprites.values():
            sheet.alpha_composite(img, (x, hmax - img.size[1]))
            x += img.size[0] + 4
        sheet.resize((total * 4, hmax * 4), Image.NEAREST).save(os.path.join(preview_dir, preview_name + "_4x.png"))
