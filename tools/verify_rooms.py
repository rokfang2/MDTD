#!/usr/bin/env python3
"""Verifica o layout de uma fase em SALAS (partes 4 e 5) contra a física do druida.

Uso: python tools/verify_rooms.py scripts/parte4/level_mercado.gd [mais arquivos...]

Regras (as mesmas da fase 1 e da parte 3, conferidas aqui):
  - cadeia de chão contínua, degraus de no máximo 72 px; vãos só onde há poço com saída por zona;
  - grafo de salas conexo e toda saída tem a volta (sala de destino aponta de volta);
  - saída de borda: a altura do chão na chegada é a mesma da partida (continuidade);
  - pontos de chegada apoiados (ou caindo/subindo sobre uma superfície);
  - alcance: subir no máximo 86 px com vão horizontal até 100 px; descer com vão até 200 px
    (salto de ~109 px do druida, sem dash); plataformas móveis valem nas duas pontas;
  - tudo o que importa (memórias, focos de luz, frutos, portal, gatilhos de saída) é alcançável a
    partir da entrada E a entrada é alcançável de volta (nada que prenda o jogador).
"""
import re, sys
from collections import deque

UP, UP_GAP, DOWN_GAP, STEP = 86.0, 100.0, 200.0, 72.0
fails = 0


def check(ok, label):
    global fails
    print(("PASS: " if ok else "FAIL: ") + label)
    if not ok:
        fails += 1


def rects(s):
    return [tuple(map(float, m)) for m in re.findall(r"Rect2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)", s)]


def vecs(s):
    return [tuple(map(float, m)) for m in re.findall(r"Vector2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)", s)]


def field(block, name):
    m = re.search(r'"%s":\[' % name, block)
    if not m:
        return ""
    depth, i = 1, m.end()
    while depth:
        depth += {"[": 1, "]": -1}.get(block[i], 0)
        i += 1
    return block[m.end():i - 1]


def parse(path):
    txt = open(path).read()
    body = txt[txt.index("const ROOMS = ["):]
    blocks, depth, start = [], 0, None
    for i, ch in enumerate(body):
        if ch == "{":
            if depth == 0:
                start = i
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                blocks.append(body[start:i + 1])
        elif ch == "]" and depth == 0 and blocks:
            break
    rooms = {}
    for b in blocks:
        rid = re.search(r'"id":"(\w+)"', b).group(1)
        r = {"id": rid, "width": float(re.search(r'"width":([\d.]+)', b).group(1)),
             "ground": rects(field(b, "ground")), "props": rects(field(b, "props")), "ceiling": rects(field(b, "ceiling")),
             "planks": rects(field(b, "planks")), "portal": '"portal":true' in b}
        r["movers"] = [(rect, off) for rect, off in zip(rects(field(b, "movers")), vecs(field(b, "movers")))]
        lot = re.search(r'"lotus":Vector2\(([\d.]+),([\d.]+)\)', b)
        r["lotus"] = tuple(map(float, lot.groups())) if lot else None
        r["memories"] = vecs(field(b, "memories"))
        r["fruits"] = vecs(field(b, "fruits"))
        r["enemies"] = [(float(x), float(y), k) for x, y, k in re.findall(r'\[(\d+),(\d+),"(\w+)"', field(b, "enemies"))]
        exits = []
        for e in re.findall(r"\{[^{}]*\"trigger\"[^{}]*\}", field(b, "exits")):
            trig = re.search(r'"trigger":"(\w+)"', e).group(1)
            to = re.search(r'"to":"(\w+)"', e).group(1)
            spawn = vecs(re.search(r'"spawn":Vector2\([^)]*\)', e).group(0))[0]
            vy = re.search(r'"spawn_vy":(-?[\d.]+)', e)
            zone = rects(e)[0] if trig == "zone" else None
            exits.append({"trigger": trig, "to": to, "spawn": spawn, "vy": float(vy.group(1)) if vy else 0.0, "zone": zone})
        r["exits"] = exits
        rooms[rid] = r
    return rooms


def surfaces(r):
    s = [(g[0], g[1], g[0] + g[2], "g") for g in r["ground"]]
    s += [(p[0], p[1], p[0] + p[2], "p") for p in r["props"]]
    s += [(p[0], p[1], p[0] + p[2], "plank") for p in r["planks"]]
    for rect, off in r["movers"]:
        s.append((rect[0], rect[1], rect[0] + rect[2], "m0"))
        s.append((rect[0] + off[0], rect[1] + off[1], rect[0] + off[0] + rect[2], "m1"))
    return s


def gap(a, b):
    return max(0.0, max(a[0], b[0]) - min(a[2], b[2]))


def edge(a, b):
    """a -> b é possível (pulo, queda ou plataforma móvel entre as pontas)."""
    if a[3] in ("m0", "m1") and b[3] in ("m0", "m1") and abs(a[0] - b[0]) < 1e-6 and a is not b:
        return True                      # mesma plataforma móvel: leva de uma ponta à outra
    dy = a[1] - b[1]
    g = gap(a, b)
    return (dy <= UP and g <= UP_GAP) if dy > 0 else g <= DOWN_GAP


def surface_at(r, x, y, tol=3, S=None):
    for s in (S if S is not None else surfaces(r)):
        if s[0] - 2 <= x <= s[2] + 2 and abs(s[1] - y) <= tol:
            return s
    return None


def landing(r, x, y, S=None):
    """Superfície em que cai quem chega em (x, y) (queda vertical)."""
    best = None
    for s in (S if S is not None else surfaces(r)):
        if s[0] <= x <= s[2] and s[1] >= y - 120 and (best is None or s[1] < best[1]):
            if s[1] >= y - 120:
                best = s
    return best


def verify(path):
    rooms = parse(path)
    print("== %s (%d salas)" % (path, len(rooms)))
    ids = list(rooms)
    # grafo
    seen, dq = {ids[0]}, deque([ids[0]])
    while dq:
        for e in rooms[dq.popleft()]["exits"]:
            if e["to"] in rooms and e["to"] not in seen:
                seen.add(e["to"])
                dq.append(e["to"])
    check(len(seen) == len(rooms), "grafo de salas conexo a partir de '%s'" % ids[0])
    check(sum(r["portal"] for r in rooms.values()) == 1, "exatamente uma passagem para a arena")
    for r in rooms.values():
        rid = r["id"]
        g = sorted(r["ground"], key=lambda q: q[0])
        zones = [e["zone"] for e in r["exits"] if e["zone"]]
        ok = True
        for a, b in zip(g, g[1:]):
            if b[0] != a[0] + a[2]:
                shaft = any(z[0] >= a[0] + a[2] - 1 and z[0] + z[2] <= b[0] + 1 for z in zones)
                ok = ok and shaft and b[0] - (a[0] + a[2]) <= 90
            elif abs(a[1] - b[1]) > STEP:
                ok = False
        check(ok, "%s: chão contínuo (degraus <= %d px; vãos só em poço com saída)" % (rid, STEP))
        check(g[0][0] <= 0 and g[-1][0] + g[-1][2] >= r["width"], "%s: chão cobre a sala de borda a borda" % rid)
        for e in r["exits"]:
            back = [x for x in rooms.get(e["to"], {"exits": []})["exits"] if x["to"] == rid]
            check(e["to"] in rooms and back, "%s -> %s: destino existe e tem saída de volta" % (rid, e["to"]))
            if e["to"] not in rooms:
                continue
            t = rooms[e["to"]]
            sx, sy = e["spawn"]
            if e["vy"] == 0:
                check(surface_at(t, sx, sy) is not None, "%s -> %s: chegada (%d, %d) apoiada" % (rid, e["to"], sx, sy))
            else:
                check(landing(t, sx, sy) is not None, "%s -> %s: chegada %s pousa numa superfície" % (rid, e["to"], "caindo" if e["vy"] > 0 else "subindo"))
            if e["trigger"] in ("left", "right"):
                here_x = 30 if e["trigger"] == "left" else r["width"] - 30
                here = surface_at(r, here_x, min(s[1] for s in surfaces(r) if s[0] <= here_x <= s[2] and s[3] == "g"), 0)
                check(here is not None and abs(here[1] - sy) <= 30, "%s -> %s: altura do chão igual dos dois lados (%s vs %d)" % (rid, e["to"], here[1] if here else "?", sy))
        # alcance dentro da sala
        S = surfaces(r)
        entries = []
        for other in rooms.values():
            for e in other["exits"]:
                if e["to"] == rid:
                    s = surface_at(r, *e["spawn"], S=S) or landing(r, *e["spawn"], S=S)
                    if s:
                        entries.append(s)
        if not entries:
            entries = [S[0]]

        def bfs(starts, forward=True):
            got = set(id(s) for s in starts)
            dq = deque(starts)
            while dq:
                a = dq.popleft()
                for b in S:
                    if id(b) not in got and (edge(a, b) if forward else edge(b, a)):
                        got.add(id(b))
                        dq.append(b)
            return got

        reach = bfs(entries)
        back = bfs(entries, forward=False)
        both = reach & back
        unreached = [s for s in S if id(s) not in both and s[3] != "m1"]
        check(not unreached, "%s: toda superfície é alcançável e tem volta (%s)" % (rid, unreached[:3] if unreached else "ok"))
        for label, points in (("memória", r["memories"]), ("fruto", r["fruits"])):
            for p in points:
                s = surface_at(r, *p, S=S)
                check(s is not None and id(s) in both, "%s: %s em (%d, %d) apoiado e alcançável" % (rid, label, p[0], p[1]))
        if r["lotus"]:
            s = surface_at(r, *r["lotus"], S=S)
            check(s is not None and s[3] == "g" and id(s) in both, "%s: foco de luz no chão e alcançável" % rid)
            near = [en for en in r["enemies"] if en[2] != "fly" and abs(en[0] - r["lotus"][0]) < 420 and abs(en[1] - r["lotus"][1]) < 2]
            check(not near, "%s: nenhum inimigo de chão a menos de 420 px do foco de luz" % rid)
        for en in r["enemies"]:
            if en[2] != "fly":
                check(any(gg[0] <= en[0] < gg[0] + gg[2] and abs(gg[1] - en[1]) < 2 for gg in r["ground"]), "%s: inimigo %s em (%d, %d) no chão" % (rid, en[2], en[0], en[1]))
        for e in r["exits"]:
            if e["zone"]:
                z = e["zone"]
                cx = z[0] + z[2] / 2
                if z[1] > 600:
                    ok = any(id(s) in both and s[0] <= z[0] + z[2] + 30 and s[2] >= z[0] - 30 and s[1] < z[1] for s in S)
                    check(ok, "%s: poço da saída para %s alcançável (é só cair)" % (rid, e["to"]))
                else:
                    ok = any(id(s) in both and s[0] <= cx <= s[2] and z[1] <= s[1] - 106 <= z[1] + z[3] for s in S)
                    check(ok, "%s: saída por cima para %s alcançável com um pulo" % (rid, e["to"]))
        if r["portal"]:
            s = surface_at(r, r["width"] - 66, 506, S=S)
            check(s is not None and id(s) in both, "%s: passagem para a arena no chão (y 506) e alcançável" % rid)


for p in sys.argv[1:]:
    verify(p)
print("RESULT: %s" % ("ok" if fails == 0 else "%d falhas" % fails))
sys.exit(1 if fails else 0)
