#!/usr/bin/env python3
"""Verifica scripts/level_data.gd com a física do jogador (player.gd):
SPEED 310, JUMP -620, GRAVITY 1800 (x1.35 caindo, x0.62 perto do ápice
segurando o pulo), altura máxima de salto ~109px. Sem dash — igual aos
testes, que atravessam só com pulo (o dash só dá margem extra).
Simula travel_main (percurso principal, ida e volta) e walk_point (laços),
e faz uma busca de alcance sobre todas as superfícies.
"""
import re, sys
from dataclasses import dataclass

SRC = "/home/hatch/workspace/mtdt-repo/scripts/level_data.gd"
txt = open(SRC).read()

def section(name):
    m = re.search(name + r"\(\).*?return (.*?)(?:\n\n|\Z)", txt, re.S)
    return m.group(1)

def rects(s):
    return [(float(a), float(b), float(c), float(d))
            for a, b, c, d in re.findall(r"Rect2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)", s)]

def vecs(s):
    return [(float(a), float(b)) for a, b in re.findall(r"Vector2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)", s)]

ground = rects(section("ground"))
branches = rects(section("branches"))
lotuses = vecs(re.search(r"const LOTUSES = \[(.*?)\]", txt, re.S).group(1))
enemies = [(float(a), float(b), c) for a, b, c in
           re.findall(r"\[(\d+),(\d+),\"(\w+)\"\]", txt)]
memories = [(i, float(x), float(y)) for i, x, y in
            re.findall(r'"id":\s*"(\w+)",\s*"pos":\s*Vector2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)', txt)]
jumps_r = [float(v) for v in re.findall(r'"right":\[([^\]]*)\]', txt)[0].split(",")]
jumps_l = [float(v) for v in re.findall(r'"left":\[([^\]]*)\]', txt)[0].split(",")]
loops = []
for m in re.finditer(r'"id":"(\w+)","memory":"(\w+)","points":\[([^\]]*)\]', txt):
    loops.append((m.group(1), m.group(2), vecs(m.group(3))))

WIDTH = 13032.0
PORTAL_X = 12966.0
failures = []
def check(ok, label):
    print(("PASS: " if ok else "FAIL: ") + label)
    if not ok:
        failures.append(label)

# ---- regras estáticas -------------------------------------------------------
check(len(ground) > 0 and ground[0][0] == -100 and ground[0][1] == 490, "chão começa no nascimento (-100,490)")
check(ground[-1][0] + ground[-1][2] == WIDTH and ground[-1][1] == 506, "chão termina no portal (13032,506)")
ok = True
for i in range(1, len(ground)):
    dy = abs(ground[i][1] - ground[i-1][1])
    gap = ground[i][0] - (ground[i-1][0] + ground[i-1][2])
    if dy > 90 or gap > 130 or gap < -50:
        ok = False
        print(f"  degrau {i}: dy={dy} gap={gap}")
check(ok, "cadeia de chão: degraus<=90, vãos<=130")
check(max(g[1] for g in ground) <= 650, "fundo do chão <= 650")
check(all(b[2] <= 840 for b in branches), "galhos com largura <= 840")
for lx, ly in lotuses:
    hit = [g for g in ground if g[0] < lx < g[0]+g[2] and g[1] == ly]
    check(bool(hit), f"lótus ({lx},{ly}) sobre chão com topo {ly}")
for ex, ey, kind in enemies:
    sup = [s for s in ground + branches if s[0] < ex < s[0]+s[2] and s[1] == ey]
    check(bool(sup), f"inimigo {kind} ({ex},{ey}) apoiado")
    near = min(((ex-lx)**2 + (ey-ly)**2) ** 0.5 for lx, ly in lotuses)
    check(near >= 140, f"inimigo ({ex},{ey}) a {near:.0f}px do lótus mais próximo (>=140)")
for mid, mx, my in memories:
    sup = [s for s in ground + branches if s[0] < mx < s[0]+s[2] and s[1] == my]
    check(bool(sup), f"memória {mid} ({mx},{my}) sobre superfície")

# ---- simulação cinemática ---------------------------------------------------
DT = 1.0/60
SURF = [(x, y, w, h, True) for x, y, w, h in ground] + \
       [(x, y, w, h, False) for x, y, w, h in branches]

def surfaces_at(x, y_feet):
    return [s for s in SURF if s[0]-15 < x < s[0]+s[2]+15]

def land_check(x, prev_y, new_y, vy):
    """Retorna a superfície onde os pés pousam ao cair, ou None."""
    if vy < 0:
        return None
    best = None
    for s in SURF:
        top = s[1]
        if prev_y <= top <= new_y and s[0]-15 < x < s[0]+s[2]+15:
            if best is None or top < best[1]:
                best = s
    return best

def blocked(x, y_feet, dx):
    """Parede sólida à frente (chão mais alto que os pés)."""
    for s in SURF:
        if not s[4]:
            continue
        top, bot = s[1], s[1]+s[3]
        if y_feet > top and y_feet - 76 < bot:
            if dx > 0 and x + 15 >= s[0] and x - 15 < s[0]:
                return s[0] - 15
            if dx < 0 and x - 15 <= s[0]+s[2] and x + 15 > s[0]+s[2]:
                return s[0]+s[2] + 15
    return None

def step(px, py, vx, vy, on_floor, jump_held, direction):
    # aceleração horizontal
    target = direction * 310.0
    accel = 2800.0 if on_floor else 1850.0
    if direction == 0 and on_floor:
        accel = 3400.0
        target = 0.0
    if vx < target:
        vx = min(target, vx + accel*DT)
    elif vx > target:
        vx = max(target, vx - accel*DT)
    # gravidade
    gs = 1.35 if vy > 0 else (0.62 if abs(vy) < 110 and jump_held else 1.0)
    vy = min(vy + 1800*gs*DT, 1000.0)
    # parede
    nx = px + vx*DT
    wall = blocked(px, py, 1 if vx > 0 else (-1 if vx < 0 else 0)) if vx != 0 else None
    if wall is not None:
        if vx > 0 and nx + 15 > wall:
            nx = wall
            vx = 0
        elif vx < 0 and nx - 15 < wall:
            nx = wall
            vx = 0
    prev_y = py
    ny = py + vy*DT
    landed = land_check(nx, prev_y, ny, vy)
    if landed is not None:
        ny = landed[1]
        vy = 0.0
        on_floor = True
    else:
        on_floor = False
        if vy == 0.0 and prev_y == py:
            # verifica se ainda há chão sob os pés (caminhando)
            under = [s for s in SURF if s[0]-15 < nx < s[0]+s[2]+15 and abs(s[1]-py) < 1]
            on_floor = bool(under)
    return nx, ny, vx, vy, on_floor

def travel(target, jumps, start=(130.0, 490.0)):
    px, py = start
    vx = vy = 0.0
    on_floor = True
    direction = 1.0 if target > px else -1.0
    pts = [p for p in jumps if direction*(p-px) > 0 and direction*(target-p) > 0]
    nxt, held = 0, 0
    basins = set()
    for tick in range(5000):
        if nxt < len(pts) and direction*(px-pts[nxt]) >= 0 and on_floor:
            held = 25
            nxt += 1
        jump_held = held > 0
        if held > 0:
            held -= 1
        if jump_held and on_floor and vy == 0:
            vy = -620.0
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, jump_held, direction)
        if on_floor:
            if 7020 < px < 7880 and abs(py-650) < 2:
                basins.add("sap")
            if 11400 < px < 11800 and abs(py-610) < 2:
                basins.add("vestibule")
        if direction*(target-px) < 10 or py > 850:
            break
    # como o teste: espera 12 frames para pousar antes de conferir
    for _ in range(12):
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, False, 0.0)
    ok = on_floor and abs(px-target) < 25 and py <= 850
    return ok, (px, py), basins

ok, pos, b1 = travel(8470, jumps_r)
check(ok, f"percurso principal: início -> lótus 3 (8470), chegou em {pos}")
ok, pos, b2 = travel(10580, jumps_r, start=(8470, 506))
check(ok, f"percurso principal: lótus 3 -> 10580, chegou em {pos}")
ok, pos, b3 = travel(PORTAL_X+22, jumps_r, start=(10580, 506))
check(ok, f"percurso principal: 10580 -> portal, chegou em {pos}")
basins = b1 | b2 | b3
check("sap" in basins and "vestibule" in basins, f"rota baixa percorre as bacias 650/610 ({basins})")
ok, pos, _ = travel(130, jumps_l, start=(PORTAL_X, 506))
check(ok, f"retorno: portal -> início, chegou em {pos}")

# ---- laços (walk_point) ------------------------------------------------------
def walk_point(start, target):
    px, py = start
    vx = vy = 0.0
    on_floor = True
    direction = 1.0 if target[0] > px else -1.0
    jumped = target[1] < py - 10
    held = 25 if jumped else 0
    for tick in range(180):
        if abs(px-target[0]) < 10:
            direction = 0.0
        jump_held = held > 0
        if held > 0:
            held -= 1
        if jump_held and tick == 0 and on_floor:
            vy = -620.0
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, jump_held, direction)
        if on_floor and abs(px-target[0]) < 25 and abs(py-target[1]) < 5:
            break
    return on_floor and ((px-target[0])**2 + (py-target[1])**2) ** 0.5 < 30, (px, py)

for lid, mem, points in loops:
    cur = points[0]
    good = True
    for p in points[1:]:
        ok, pos = walk_point(cur, p)
        if not ok:
            print(f"  laço {lid}: falha {cur} -> {p}, parou em {pos}")
            good = False
            break
        cur = p
    check(good, f"laço {lid} (memória {mem}): ida")
    good = True
    for p in reversed(points[:-1]):
        ok, pos = walk_point(cur, p)
        if not ok:
            print(f"  laço {lid}: falha no retorno {cur} -> {p}, parou em {pos}")
            good = False
            break
        cur = p
    check(good, f"laço {lid} (memória {mem}): volta")

# ---- alcance por saltos entre superfícies ------------------------------------
def _try_jump(a, b, sx, direction):
    px, py = sx, a[1]
    vx = vy = 0.0
    on_floor = True
    for tick in range(90):
        jump_held = tick < 25
        if tick == 0:
            vy = -620.0
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, jump_held, direction)
        if on_floor and abs(py-b[1]) < 1 and b[0]-15 < px < b[0]+b[2]+15:
            return True
        if py > 850:
            return False
        if on_floor and tick > 5:
            return False
    return False

def can_jump(a, b):
    bc = b[0]+b[2]/2
    starts = {a[0]+16, a[0]+a[2]/2, a[0]+a[2]-16,
              min(max(bc, a[0]+16), a[0]+a[2]-16)}
    for sx in starts:
        direction = 1.0 if bc >= sx else (-1.0 if bc < sx-10 else 0.0)
        if _try_jump(a, b, sx, direction):
            return True
    return False

def _try_drop(a, b, sx, direction):
    px, py = sx, a[1]
    vx = vy = 0.0
    on_floor = True
    left = False
    for tick in range(90):
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, False, direction)
        if not on_floor:
            left = True
        if on_floor and left and abs(py-b[1]) < 1 and b[0]-15 < px < b[0]+b[2]+15:
            return True
        if left and on_floor:
            return False  # pousou em outra superfície que não B
        if py > 850:
            return False
    return False

def _try_drop_through(a, b, sx, direction):
    # S + pulo atravessa o galho (mão única) e cai reto — mecânica real do jogo.
    px, py = sx, a[1] + 2
    vx = vy = 0.0
    on_floor = False
    for tick in range(90):
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, False, direction)
        if on_floor and abs(py-b[1]) < 1 and b[0]-15 < px < b[0]+b[2]+15:
            return True
        if on_floor or py > 850:
            return False
    return False

def can_drop(a, b, a_is_branch=False):
    if b[1] <= a[1]:
        return False
    bc = b[0]+b[2]/2
    starts = {a[0]+16, a[0]+a[2]/2, a[0]+a[2]-16,
              min(max(bc, a[0]+16), a[0]+a[2]-16)}
    for sx in starts:
        direction = 1.0 if bc >= sx else (-1.0 if bc < sx-10 else 0.0)
        if _try_drop(a, b, sx, direction):
            return True
        if a_is_branch and _try_drop_through(a, b, sx, direction):
            return True
    return False

stands = [(x, y, w, h) for x, y, w, h in ground] + [(x, y, w, h) for x, y, w, h in branches]
reach = {0}
frontier = [0]
while frontier:
    i = frontier.pop()
    for j, b in enumerate(stands):
        if j in reach:
            continue
        if can_jump(stands[i], b) or can_drop(stands[i], b, i >= len(ground)):
            reach.add(j)
            frontier.append(j)
print(f"superfícies alcançáveis a partir do nascimento: {len(reach)}/{len(stands)}")
for k, s in enumerate(stands):
    if k not in reach:
        print(f"  inalcançável: {s} ({'chão' if k < len(ground) else 'galho'})")
def stand_of(x, y):
    for k, s in enumerate(stands):
        if s[0] < x < s[0]+s[2] and s[1] == y:
            return k
    return None
for mid, mx, my in memories:
    k = stand_of(mx, my)
    check(k is not None and k in reach, f"memória {mid} alcançável")
for lx, ly in lotuses:
    k = stand_of(lx, ly)
    check(k is not None and k in reach, f"lótus ({lx},{ly}) alcançável")
for ex, ey, kind in enemies:
    k = stand_of(ex, ey)
    check(k is not None and k in reach, f"inimigo {kind} ({ex},{ey}) alcançável")

print()
print("FALHAS:", len(failures))
for f in failures:
    print(" -", f)
sys.exit(1 if failures else 0)
