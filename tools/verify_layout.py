#!/usr/bin/env python3
"""Verifica scripts/level_data.gd (modelo de SALAS, estilo Hollow Knight)
com a física do jogador (player.gd): SPEED 310, JUMP -620, GRAVITY 1800
(x1.35 caindo, x0.62 perto do ápice segurando o pulo), altura máxima de
salto ~109px. Sem dash — igual aos testes, que atravessam só com pulo
(o dash só dá margem extra).
Valida: o grafo de salas (conexo, cada transição nos dois sentidos,
exatamente um ciclo, sala escondida e sala opcional), as regras estáticas
de cada sala (cadeia de chão, galhos, apoios, distâncias), a travessia
dentro de cada sala (percurso principal ida e volta, laços de rota alta
nos dois sentidos, alcance de todas as superfícies), as saídas por zona
(poços e portas verticais) e a CONTINUIDADE entre salas: altura do chão
na saída de borda igual à da entrada do outro lado (tolerância 30px);
poços com gatilho no fundo do shaft (>=100px abaixo da linha do chão);
quem desce aparece caindo do topo da sala de baixo, no mesmo x do shaft;
quem sobe aparece subindo ao lado da boca do poço; escadas até o topo
nas salas de baixo; chegadas pousam em segurança sem redisparar a saída
(carência de 0,8 s do jogo); a travessia do jardim suspenso de um vão
ao outro; e os laços usam pulo dinâmico e atravessar galho para baixo
(agachar+pular), como um jogador faria.
"""
import re, sys
from collections import deque

SRC = "/home/hatch/workspace/mtdt-repo/scripts/level_data.gd"
txt = open(SRC).read()

# ---- parser do ROOMS ---------------------------------------------------------
# Cada sala é um dicionário {...} de nível superior dentro de const ROOMS.
m = re.search(r"const ROOMS = \[(.*)\n\]\n\nstatic func room", txt, re.S)
body = m.group(1)
rooms_raw = []
depth = 0
start = None
for i, ch in enumerate(body):
    if ch == "{":
        if depth == 0:
            start = i
        depth += 1
    elif ch == "}":
        depth -= 1
        if depth == 0 and start is not None:
            rooms_raw.append(body[start:i + 1])
            start = None

def rects(s):
    return [(float(a), float(b), float(c), float(d))
            for a, b, c, d in re.findall(r"Rect2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)", s)]

def vecs(s):
    return [(float(a), float(b)) for a, b in re.findall(r"Vector2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)", s)]

def field(block, name, following):
    """Texto do campo "name":[...] até o campo seguinte."""
    mm = re.search(r'"%s":\[(.*?)\],\s*"%s"' % (name, following), block, re.S)
    return mm.group(1) if mm else ""

ROOMS = {}
ORDER = []
for block in rooms_raw:
    rid = re.search(r'"id":"(\w+)"', block).group(1)
    room = {
        "id": rid,
        "name": re.search(r'"name":"([^"]+)"', block).group(1),
        "region": int(re.search(r'"region":(\d+)', block).group(1)),
        "theme": re.search(r'"theme":"(\w+)"', block).group(1),
        "width": float(re.search(r'"width":([\d.]+)', block).group(1)),
        "bg": re.search(r'"bg":"([^"]+)"', block).group(1),
        "platform_style": re.search(r'"platform_style":"(\w+)"', block).group(1),
        "ground": rects(field(block, "ground", "(?:ceiling|branches)")),
        "ceiling": rects(field(block, "ceiling", "branches")),
        "branches": rects(field(block, "branches", "enemies")),
        "enemies": [(float(a), float(b), c) for a, b, c in
                    re.findall(r"\[(\d+),(\d+),\"(\w+)\"\]", field(block, "enemies", "memories"))],
        "memories": [(i, float(x), float(y)) for i, x, y in
                     re.findall(r'"id":\s*"(\w+)",\s*"pos":\s*Vector2\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)',
                                field(block, "memories", "lotus"))],
        "lotus": None,
        "portal": re.search(r'"portal":(true|false)', block).group(1) == "true",
        "exits": [],
        "jumps_r": [],
        "jumps_l": [],
        "loops": [],
        "map_rect": rects(re.search(r'"map_rect":(Rect2\([^)]*\))', block).group(1))[0],
    }
    lm = re.search(r'"lotus":(Vector2\([^)]*\)|null)', block)
    if lm and lm.group(1) != "null":
        room["lotus"] = vecs(lm.group(1))[0]
    for em in re.finditer(r'\{"trigger":"(\w+)"(?:,"zone":(Rect2\([^)]*\)))?,"to":"(\w+)","spawn":(Vector2\([^)]*\)),"facing":(-?[\d.]+)(?:,"spawn_vy":(-?[\d.]+))?\}',
                          field(block, "exits", "jumps")):
        room["exits"].append({
            "trigger": em.group(1),
            "zone": rects(em.group(2))[0] if em.group(2) else None,
            "to": em.group(3),
            "spawn": vecs(em.group(4))[0],
            "facing": float(em.group(5)),
            "spawn_vy": float(em.group(6)) if em.group(6) else 0.0,
        })
    jm = re.search(r'"jumps":\{"right":\[([^\]]*)\],"left":\[([^\]]*)\]\}', block)
    room["jumps_r"] = [float(v) for v in jm.group(1).split(",") if v.strip()]
    room["jumps_l"] = [float(v) for v in jm.group(2).split(",") if v.strip()]
    for lm2 in re.finditer(r'\{"id":"(\w+)","memory":"(\w*)","points":\[([^\]]*)\]\}',
                           field(block, "loops", "map_rect")):
        room["loops"].append((lm2.group(1), lm2.group(2), vecs(lm2.group(3))))
    ROOMS[rid] = room
    ORDER.append(rid)

failures = []
def check(ok, label):
    print(("PASS: " if ok else "FAIL: ") + label)
    if not ok:
        failures.append(label)

# ---- grafo --------------------------------------------------------------------
check(len(ROOMS) == 9, f"9 salas (tem {len(ROOMS)})")
check(len(set(ORDER)) == len(ORDER), "ids de sala únicos")
check("entrada" in ROOMS, "sala inicial 'entrada' existe")
check(all(0 <= r["region"] <= 5 for r in ROOMS.values()), "região de cada sala entre 0 e 5")
check(len(set(r["region"] for r in ROOMS.values())) == 6, "as 6 regiões aparecem nas salas")

# BFS dirigido a partir da entrada.
seen = {"entrada"}
dq = deque(["entrada"])
while dq:
    cur = dq.popleft()
    for e in ROOMS[cur]["exits"]:
        if e["to"] not in seen:
            seen.add(e["to"])
            dq.append(e["to"])
check(seen == set(ROOMS), f"todas as salas alcançáveis a partir da entrada (faltam {set(ROOMS) - seen})")

# Cada transição tem volta (qualquer gatilho) e o grafo não dirigido tem
# exatamente um ciclo: arestas = salas - 1 + ciclos.
pairs = set()
missing_back = []
for rid, r in ROOMS.items():
    for e in r["exits"]:
        pairs.add(tuple(sorted((rid, e["to"]))))
        back = any(x["to"] == rid for x in ROOMS[e["to"]]["exits"])
        if not back:
            missing_back.append(f"{rid}->{e['to']}")
check(not missing_back, f"cada transição funciona nos dois sentidos (sem volta: {missing_back})")
check(len(pairs) == 9, f"9 ligações não dirigidas = exatamente um ciclo (tem {len(pairs)})")

def has_edge(a, b):
    return any(e["to"] == b for e in ROOMS[a]["exits"])

spine = ["entrada", "ponte", "poco", "galerias", "copas", "vestibulo"]
check(all(has_edge(spine[i], spine[i + 1]) for i in range(len(spine) - 1)),
      "espinha dorsal entrada->ponte->poco->galerias->copas->vestibulo")
check(has_edge("galerias", "jardim_alto") and has_edge("jardim_alto", "copas") and has_edge("copas", "galerias"),
      "ciclo galerias->jardim_alto->copas->galerias")
check(has_edge("poco", "fungo") and has_edge("fungo", "poco") and not has_edge("fungo", "galerias"),
      "fungo é sala opcional (só ligada ao poco, por poço)")
check(has_edge("copas", "nicho") and has_edge("nicho", "copas") and len(ROOMS["nicho"]["exits"]) == 1,
      "nicho é sala escondida (só ligada às copas, por poço)")
check(any(m[0] == "canopy" for m in ROOMS["nicho"]["memories"]),
      "memória canopy está na sala escondida (nicho)")

# Spawns de entrada: para cada sala, os spawns das saídas que levam a ela
# (posição + velocidade vertical de chegada).
incoming = {rid: [] for rid in ROOMS}
for rid, r in ROOMS.items():
    for e in r["exits"]:
        incoming[e["to"]].append((e["spawn"], e["spawn_vy"]))

def surfaces_of(room):
    return room["ground"] + room["branches"]

def stand_of(room, x, y):
    for s in surfaces_of(room):
        if s[0] < x < s[0] + s[2] and s[1] == y:
            return s
    return None

def exit_triggers(room, x, y):
    """Quais saídas da sala disparam com o jogador em (x,y)."""
    out = []
    for e in room["exits"]:
        if e["trigger"] == "left" and x <= 25:
            out.append(e)
        elif e["trigger"] == "right" and x >= room["width"] - 25:
            out.append(e)
        elif e["trigger"] == "zone" and e["zone"] is not None:
            z = e["zone"]
            if z[0] <= x <= z[0] + z[2] and z[1] <= y <= z[1] + z[3]:
                out.append(e)
    return out

# ---- simulação cinemática (física do jogador, sem dash) -----------------------
DT = 1.0 / 60
SURF = []  # [(x,y,w,h,is_ground)] da sala sob teste

def land_check(x, prev_y, new_y, vy):
    if vy < 0:
        return None
    best = None
    for s in SURF:
        top = s[1]
        if prev_y <= top <= new_y and s[0] - 15 < x < s[0] + s[2] + 15:
            if best is None or top < best[1]:
                best = s
    return best

def blocked(x, y_feet, dx):
    for s in SURF:
        if not s[4]:
            continue
        top, bot = s[1], s[1] + s[3]
        if y_feet > top and y_feet - 76 < bot:
            if dx > 0 and x + 15 >= s[0] and x - 15 < s[0]:
                return s[0] - 15
            if dx < 0 and x - 15 <= s[0] + s[2] and x + 15 > s[0] + s[2]:
                return s[0] + s[2] + 15
    return None

def step(px, py, vx, vy, on_floor, jump_held, direction):
    target = direction * 310.0
    accel = 2800.0 if on_floor else 1850.0
    if direction == 0 and on_floor:
        accel = 3400.0
        target = 0.0
    if vx < target:
        vx = min(target, vx + accel * DT)
    elif vx > target:
        vx = max(target, vx - accel * DT)
    gs = 1.35 if vy > 0 else (0.62 if abs(vy) < 110 and jump_held else 1.0)
    vy = min(vy + 1800 * gs * DT, 1000.0)
    nx = px + vx * DT
    wall = blocked(px, py, 1 if vx > 0 else (-1 if vx < 0 else 0)) if vx != 0 else None
    if wall is not None:
        if vx > 0 and nx + 15 > wall:
            nx = wall
            vx = 0
        elif vx < 0 and nx - 15 < wall:
            nx = wall
            vx = 0
    prev_y = py
    ny = py + vy * DT
    landed = land_check(nx, prev_y, ny, vy)
    if landed is not None:
        ny = landed[1]
        vy = 0.0
        on_floor = True
    else:
        on_floor = False
        if vy == 0.0 and prev_y == py:
            under = [s for s in SURF if s[0] - 15 < nx < s[0] + s[2] + 15 and abs(s[1] - py) < 1]
            on_floor = bool(under)
    return nx, ny, vx, vy, on_floor

def simulate_arrival(room, spawn, vy):
    """Simula a chegada numa sala: cai/sobe a partir do spawn, sem input.
    Devolve (superfície de pouso ou None, posição ao fim da carência de
    0,8 s do jogo, posição final). O teto (ceiling) é sólido como chão."""
    global SURF
    SURF = ([(x, y, w, h, True) for x, y, w, h in room["ground"]] +
            [(x, y, w, h, True) for x, y, w, h in room["ceiling"]] +
            [(x, y, w, h, False) for x, y, w, h in room["branches"]])
    px, py = spawn
    vx, vy2 = 0.0, vy
    on_floor = False
    grace_pos = (px, py)
    landed = None
    for tick in range(120):
        if tick == 48:
            grace_pos = (px, py)
        px, py, vx, vy2, on_floor = step(px, py, vx, vy2, on_floor, False, 0.0)
        if on_floor:
            if tick < 48:
                grace_pos = (px, py)
            for s in SURF:
                if s[0] - 15 < px < s[0] + s[2] + 15 and abs(s[1] - py) < 1:
                    landed = s
                    break
            break
        if py > 850:
            break
    return landed, grace_pos, (px, py)

for rid, r in ROOMS.items():
    for e in r["exits"]:
        dest = ROOMS[e["to"]]
        sx, sy = e["spawn"]
        landed, grace_pos, final_pos = simulate_arrival(dest, e["spawn"], e["spawn_vy"])
        check(landed is not None and final_pos[1] <= 850,
              f"chegada {rid}->{e['to']} em {e['spawn']} (vy {e['spawn_vy']:.0f}) pousa em segurança (pouso {landed}, fim {final_pos})")
        gx, gy = grace_pos
        trig = exit_triggers(dest, gx, gy)
        check(not trig,
              f"chegada {rid}->{e['to']} não redispara saída ao fim da carência (posição {(round(gx), round(gy))}, dispararia {[t['to'] for t in trig]})")
        check(e["facing"] in (1.0, -1.0), f"saída {rid}->{e['to']} tem facing válido")

# ---- regras estáticas por sala -------------------------------------------------
all_enemy_kinds = []
all_memory_ids = []
lotus_rooms = []
for rid in ORDER:
    r = ROOMS[rid]
    g = r["ground"]
    check(len(g) > 0 and g[0][0] == -100, f"{rid}: chão começa em x=-100")
    check(g[-1][0] + g[-1][2] >= r["width"], f"{rid}: chão chega à borda direita ({g[-1][0] + g[-1][2]} >= {r['width']})")
    ok = True
    for i in range(1, len(g)):
        dy = abs(g[i][1] - g[i - 1][1])
        gap = g[i][0] - (g[i - 1][0] + g[i - 1][2])
        if dy > 90 or gap > 130 or gap < -50:
            ok = False
            print(f"  {rid} degrau {i}: dy={dy} gap={gap}")
    check(ok, f"{rid}: cadeia de chão (degraus<=90, vãos<=130)")
    check(max(x[1] for x in g) <= 650, f"{rid}: fundo do chão <= 650")
    check(all(b[2] <= 840 for b in r["branches"]), f"{rid}: galhos com largura <= 840")
    check(all(b[1] >= 110 for b in r["branches"]), f"{rid}: galhos não encostam no teto")
    if r["lotus"] is not None:
        lx, ly = r["lotus"]
        check(stand_of(r, lx, ly) is not None, f"{rid}: lótus ({lx},{ly}) sobre chão")
        lotus_rooms.append(rid)
    for ex, ey, kind in r["enemies"]:
        check(stand_of(r, ex, ey) is not None, f"{rid}: inimigo {kind} ({ex},{ey}) apoiado")
        all_enemy_kinds.append(kind)
        if r["lotus"] is not None:
            lx, ly = r["lotus"]
            d = ((ex - lx) ** 2 + (ey - ly) ** 2) ** 0.5
            check(d >= 140, f"{rid}: inimigo ({ex},{ey}) a {d:.0f}px do lótus (>=140)")
    for mid, mx, my in r["memories"]:
        check(stand_of(r, mx, my) is not None, f"{rid}: memória {mid} ({mx},{my}) sobre superfície")
        all_memory_ids.append(mid)
    if r["portal"]:
        check(rid == "vestibulo", "portal só no vestibulo")
        check(r["width"] - 66 == 2494.0, "portal em width-66 (2494)")

check(len(all_enemy_kinds) == 21, f"21 inimigos (tem {len(all_enemy_kinds)})")
expect_kinds = ["scout"] * 4 + ["spitter", "scout", "spitter", "scout", "spitter", "fly", "fly",
                "scout", "scout", "spitter", "scout", "spitter", "fly", "scout", "scout", "spitter", "scout"]
check(all_enemy_kinds == expect_kinds, "ordem dos tipos de inimigos preservada")
check(sorted(all_memory_ids) == sorted(["roots", "border", "canopy", "bridge", "echo", "sap", "rings", "threshold"]),
      f"8 memórias com os mesmos ids ({sorted(all_memory_ids)})")
check(lotus_rooms == ["ponte", "galerias", "vestibulo"], f"3 lótus em ponte/galerias/vestibulo ({lotus_rooms})")
check(sorted([r["lotus"] for r in ROOMS.values() if r["lotus"] is not None]) ==
      sorted([(700.0, 450.0), (300.0, 578.0), (1700.0, 506.0)]), "posições dos 3 lótus")

# ---- travessia do percurso principal e laços (por sala) -----------------------
# (step/land_check/blocked definidos acima, junto da simulação de chegada.)

def travel(target, jumps, start):
    px, py = start
    vx = vy = 0.0
    on_floor = True
    direction = 1.0 if target > px else -1.0
    pts = [p for p in jumps if direction * (p - px) > 0 and direction * (target - p) > 0]
    nxt, held = 0, 0
    tops = set()
    for tick in range(5000):
        if nxt < len(pts) and direction * (px - pts[nxt]) >= 0 and on_floor:
            held = 25
            nxt += 1
        jump_held = held > 0
        if held > 0:
            held -= 1
        if jump_held and on_floor and vy == 0:
            vy = -620.0
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, jump_held, direction)
        if on_floor:
            tops.add(py)
        if direction * (target - px) < 10 or py > 850:
            break
    for _ in range(12):
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, False, 0.0)
    ok = on_floor and abs(px - target) < 25 and py <= 850
    return ok, (px, py), tops

def walk_point(start, target):
    # Anda até o alvo: pula sempre que ele está acima e o druida está no
    # chão (não só no primeiro tick — depois de cair num nível mais baixo
    # o druida precisa pular de novo), e atravessa o galho para baixo
    # (agachar+pular, como em player.gd: position.y += 8, velocity.y = 120)
    # quando o alvo está logo abaixo e o druida está em pé sobre um galho
    # one-way. Sem isso, descer de um galho empilhado sobre outro no mesmo
    # x (topo da escada de fungo/nicho) seria impossível no simulador.
    px, py = start
    vx = vy = 0.0
    on_floor = True
    direction = 1.0 if target[0] > px else -1.0
    held = 0
    for tick in range(180):
        if abs(px - target[0]) < 10:
            direction = 0.0
        if on_floor and target[1] > py + 10 and abs(px - target[0]) < 25:
            under = [s for s in SURF if not s[4] and s[0] - 15 < px < s[0] + s[2] + 15
                     and abs(s[1] - py) < 1]
            if under:
                py += 8
                vy = 120.0
                on_floor = False
        if on_floor and vy == 0 and target[1] < py - 10 and held == 0:
            held = 25
            vy = -620.0
        jump_held = held > 0
        if held > 0:
            held -= 1
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, jump_held, direction)
        if on_floor and abs(px - target[0]) < 25 and abs(py - target[1]) < 5:
            break
    return on_floor and ((px - target[0]) ** 2 + (py - target[1]) ** 2) ** 0.5 < 30, (px, py)

# Entradas de cada sala: o spawn mais à esquerda e o mais à direita
# (só a posição; a velocidade de chegada não importa para o percurso).
def entries(rid):
    spawns = [s for s, _vy in incoming[rid]]
    if rid == "entrada":
        spawns.append((130.0, 490.0))
    if rid == "vestibulo":
        spawns.append((2494.0, 506.0))
    if not spawns:
        return None, None
    return min(spawns, key=lambda s: s[0]), max(spawns, key=lambda s: s[0])

for rid in ORDER:
    r = ROOMS[rid]
    SURF = [(x, y, w, h, True) for x, y, w, h in r["ground"]] + \
           [(x, y, w, h, True) for x, y, w, h in r["ceiling"]] + \
           [(x, y, w, h, False) for x, y, w, h in r["branches"]]
    left_in, right_in = entries(rid)
    has_left = any(e["trigger"] == "left" for e in r["exits"])
    has_right = any(e["trigger"] == "right" for e in r["exits"])
    if has_right:
        target = r["portal"] and r["width"] - 66 or r["width"] - 30
        ok, pos, tops = travel(target, r["jumps_r"], left_in)
        check(ok, f"{rid}: percurso principal ida -> {target:.0f}, chegou em {pos}")
        basin = { "poco": 650.0, "copas": 650.0, "vestibulo": 610.0 }.get(rid)
        if basin is not None:
            check(basin in tops, f"{rid}: rota baixa passa pela bacia {basin:.0f} ({sorted(tops)})")
    if has_left:
        ok, pos, tops = travel(30.0, r["jumps_l"], right_in)
        check(ok, f"{rid}: percurso principal volta -> 30, chegou em {pos}")
    for lid, mem, points in r["loops"]:
        cur = points[0]
        good = True
        for p in points[1:]:
            ok, pos = walk_point(cur, p)
            if not ok:
                print(f"  laço {rid}/{lid}: falha {cur} -> {p}, parou em {pos}")
                good = False
                break
            cur = pos  # posição real de pouso, como no teste
        check(good, f"{rid}: laço {lid} (memória {mem or '-'}) ida")
        good = True
        for p in reversed(points[:-1]):
            ok, pos = walk_point(cur, p)
            if not ok:
                print(f"  laço {rid}/{lid}: falha no retorno {cur} -> {p}, parou em {pos}")
                good = False
                break
            cur = pos
        check(good, f"{rid}: laço {lid} (memória {mem or '-'}) volta")

# ---- alcance por saltos entre superfícies (por sala) --------------------------
def _try_jump(a, b, sx, direction):
    px, py = sx, a[1]
    vx = vy = 0.0
    on_floor = True
    for tick in range(90):
        jump_held = tick < 25
        if tick == 0:
            vy = -620.0
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, jump_held, direction)
        if on_floor and abs(py - b[1]) < 1 and b[0] - 15 < px < b[0] + b[2] + 15:
            return True
        if py > 850:
            return False
        if on_floor and tick > 5:
            return False
    return False

def can_jump(a, b):
    bc = b[0] + b[2] / 2
    starts = {a[0] + 16, a[0] + a[2] / 2, a[0] + a[2] - 16,
              min(max(bc, a[0] + 16), a[0] + a[2] - 16)}
    for sx in starts:
        direction = 1.0 if bc >= sx else (-1.0 if bc < sx - 10 else 0.0)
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
        if on_floor and left and abs(py - b[1]) < 1 and b[0] - 15 < px < b[0] + b[2] + 15:
            return True
        if left and on_floor:
            return False
        if py > 850:
            return False
    return False

def _try_drop_through(a, b, sx, direction):
    px, py = sx, a[1] + 2
    vx = vy = 0.0
    on_floor = False
    for tick in range(90):
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, False, direction)
        if on_floor and abs(py - b[1]) < 1 and b[0] - 15 < px < b[0] + b[2] + 15:
            return True
        if on_floor or py > 850:
            return False
    return False

def can_drop(a, b, a_is_branch=False):
    if b[1] <= a[1]:
        return False
    bc = b[0] + b[2] / 2
    starts = {a[0] + 16, a[0] + a[2] / 2, a[0] + a[2] - 16,
              min(max(bc, a[0] + 16), a[0] + a[2] - 16)}
    for sx in starts:
        direction = 1.0 if bc >= sx else (-1.0 if bc < sx - 10 else 0.0)
        if _try_drop(a, b, sx, direction):
            return True
        if a_is_branch and _try_drop_through(a, b, sx, direction):
            return True
    return False

REACH = {}
for rid in ORDER:
    r = ROOMS[rid]
    SURF = [(x, y, w, h, True) for x, y, w, h in r["ground"]] + \
           [(x, y, w, h, True) for x, y, w, h in r["ceiling"]] + \
           [(x, y, w, h, False) for x, y, w, h in r["branches"]]
    stands = [(x, y, w, h) for x, y, w, h in r["ground"]] + \
             [(x, y, w, h) for x, y, w, h in r["branches"]]
    entry_spawns = list(incoming[rid])
    if rid == "entrada":
        entry_spawns.append(((130.0, 490.0), 0.0))
    if rid == "vestibulo":
        entry_spawns.append(((2494.0, 506.0), 0.0))
    start_idx = set()
    for (sx, sy), vy in entry_spawns:
        landed, _g, _f = simulate_arrival(r, (sx, sy), vy)
        if landed is not None:
            for k, s in enumerate(stands):
                if (s[0], s[1], s[2], s[3]) == landed[:4]:
                    start_idx.add(k)
    reach = set(start_idx)
    frontier = list(start_idx)
    while frontier:
        i = frontier.pop()
        for j, b in enumerate(stands):
            if j in reach:
                continue
            if can_jump(stands[i], b) or can_drop(stands[i], b, i >= len(r["ground"])):
                reach.add(j)
                frontier.append(j)
    REACH[rid] = set(reach)
    print(f"{rid}: superfícies alcançáveis a partir das entradas: {len(reach)}/{len(stands)}")
    for k, s in enumerate(stands):
        if k not in reach:
            print(f"  inalcançável: {s} ({'chão' if k < len(r['ground']) else 'galho'})")
    for mid, mx, my in r["memories"]:
        k = None
        for kk, s in enumerate(stands):
            if s[0] < mx < s[0] + s[2] and s[1] == my:
                k = kk
        check(k is not None and k in reach, f"{rid}: memória {mid} alcançável")
    if r["lotus"] is not None:
        lx, ly = r["lotus"]
        k = None
        for kk, s in enumerate(stands):
            if s[0] < lx < s[0] + s[2] and s[1] == ly:
                k = kk
        check(k is not None and k in reach, f"{rid}: lótus ({lx},{ly}) alcançável")
    for ex, ey, kind in r["enemies"]:
        k = None
        for kk, s in enumerate(stands):
            if s[0] < ex < s[0] + s[2] and s[1] == ey:
                k = kk
        check(k is not None and k in reach, f"{rid}: inimigo {kind} ({ex},{ey}) alcançável")

# ---- saídas por zona e continuidade vertical -----------------------------------
# Tipos de zona: (a) porta no alto — dá para ficar em pé dentro dela
# (um galho passa pela zona); (b) poço PROFUNDO — o vão no chão tem o
# mesmo x da zona e o topo da zona está >=100px abaixo da linha do chão
# (o druida cai dentro do shaft antes de teleportar, nunca na borda);
# (c) subida ao topo — há uma superfície alcançável até 130px abaixo da
# zona, de onde o druida pula para dentro dela (boca do poço no teto).
# Continuidade: quem desce (spawn_vy > 0) aparece caindo do topo da sala
# de baixo (y <= 150), no mesmo x do shaft (tolerância 40px); quem sobe
# (spawn_vy < 0) aparece subindo ao lado da boca do poço (tolerância 70px
# do centro da zona, porque o spawn fica ao lado da abertura, no chão).
for rid in ORDER:
    r = ROOMS[rid]
    for e in r["exits"]:
        if e["trigger"] != "zone":
            continue
        z = e["zone"]
        zx, zy, zw, zh = z
        zcx = zx + zw / 2
        stand_in = any(s[1] >= zy and s[1] <= zy + zh and s[0] < zx + zw and s[0] + s[2] > zx
                       for s in surfaces_of(r))
        deep_pit = False
        for i in range(1, len(r["ground"])):
            prev, cur = r["ground"][i - 1], r["ground"][i]
            gap_start = prev[0] + prev[2]
            gap_end = cur[0]
            if abs(gap_start - zx) < 1 and abs(gap_end - (zx + zw)) < 1 and zy >= prev[1] + 100 and zy < 850:
                deep_pit = True
        climb = False
        stands = [(x, y, w, h) for x, y, w, h in r["ground"]] + \
                 [(x, y, w, h) for x, y, w, h in r["branches"]]
        for k, s in enumerate(stands):
            if (zy + zh <= s[1] <= zy + zh + 130 and s[0] < zx + zw and s[0] + s[2] > zx
                    and k in REACH.get(rid, set())):
                climb = True
        check(stand_in or deep_pit or climb,
              f"{rid}: saída por zona -> {e['to']} é alcançável (em pé: {stand_in}, poço fundo: {deep_pit}, subida: {climb})")
        check(e["spawn_vy"] != 0.0,
              f"{rid}: saída por zona -> {e['to']} tem velocidade de chegada (vy {e['spawn_vy']:.0f})")
        sx, sy = e["spawn"]
        if e["spawn_vy"] > 0:
            check(sy <= 150 and abs(sx - zcx) <= 40,
                  f"{rid}: descida -> {e['to']} aparece caindo do topo, no mesmo x (spawn {(sx, sy)}, centro da zona {zcx:.0f})")
        else:
            check(abs(sx - zcx) <= 70,
                  f"{rid}: subida -> {e['to']} aparece subindo ao lado da boca do poço (spawn {(sx, sy)}, centro da zona {zcx:.0f})")
            check(stand_in or climb,
                  f"{rid}: subida -> {e['to']} sai por porta no alto ou boca de poço (em pé: {stand_in}, subida: {climb})")

# ---- travessia do jardim suspenso entre os vãos ------------------------------
# O jardim não tem saída de borda: ele é atravessado de um vão ao outro.
# Quem chega das galerias pousa em (955,430) e precisa alcançar o vão
# oeste (zona -> copas); quem chega das copas pousa em (750,354) e precisa
# alcançar o vão leste (zona -> galerias). O andar usa os saltos da sala
# e pula quando fica preso num degrau (como um jogador faria); cair no vão
# certo é a transição — pular por cima dele seria atravessar a sala sem
# sair dela, por isso não há ponto de salto perto dos vãos.
def walk_into_zone(rid, start, target, zone_to):
    r = ROOMS[rid]
    global SURF
    SURF = ([(x, y, w, h, True) for x, y, w, h in r["ground"]] +
            [(x, y, w, h, True) for x, y, w, h in r["ceiling"]] +
            [(x, y, w, h, False) for x, y, w, h in r["branches"]])
    zone = None
    for e in r["exits"]:
        if e["to"] == zone_to and e["trigger"] == "zone":
            zone = e["zone"]
    direction = 1.0 if target > start[0] else -1.0
    key = "jumps_r" if direction > 0 else "jumps_l"
    jumps = [p for p in r[key] if direction * (p - start[0]) > 0 and direction * (target - p) > 0]
    px, py = start
    vx = vy = 0.0
    on_floor = True
    nxt, held = 0, 0
    last_x, stuck = px, 0
    for tick in range(600):
        if zone and zone[0] <= px <= zone[0] + zone[2] and zone[1] <= py <= zone[1] + zone[3]:
            return True, (px, py)
        if py > 850:
            return False, (px, py)
        if nxt < len(jumps) and direction * (px - jumps[nxt]) >= 0 and on_floor:
            held = 25
            nxt += 1
        if on_floor and abs(px - last_x) < 2.0:
            stuck += 1
        else:
            stuck = 0
        last_x = px
        if stuck >= 12 and held == 0 and on_floor:
            held = 25
            stuck = 0
        jump_held = held > 0
        if held > 0:
            held -= 1
        if jump_held and on_floor and vy == 0:
            vy = -620.0
        px, py, vx, vy, on_floor = step(px, py, vx, vy, on_floor, jump_held, direction)
        if direction * (target - px) < 10:
            break
    return False, (px, py)

ok, pos = walk_into_zone("jardim_alto", (955.0, 430.0), 60.0, "copas")
check(ok, f"jardim_alto: travessia da chegada das galerias até o vão oeste cai nas copas (parou em {pos})")
ok, pos = walk_into_zone("jardim_alto", (750.0, 354.0), 1860.0, "galerias")
check(ok, f"jardim_alto: travessia da chegada das copas até o vão leste cai nas galerias (parou em {pos})")

# ---- continuidade horizontal nas bordas ----------------------------------------
def floor_at(room, x):
    """Altura do chão (topo) sob o x; None se for um vão."""
    for s in room["ground"]:
        if s[0] <= x < s[0] + s[2]:
            return s[1]
    return None

for rid in ORDER:
    r = ROOMS[rid]
    for e in r["exits"]:
        if e["trigger"] == "right":
            dest = ROOMS[e["to"]]
            a = floor_at(r, r["width"] - 30)
            b = floor_at(dest, 30)
            check(a is not None and b is not None and abs(a - b) <= 30,
                  f"borda {rid} -> {e['to']}: chão de saída {a} = chão de entrada {b} (tolerância 30)")
        elif e["trigger"] == "left":
            dest = ROOMS[e["to"]]
            a = floor_at(r, 30)
            b = floor_at(dest, dest["width"] - 30)
            check(a is not None and b is not None and abs(a - b) <= 30,
                  f"borda {rid} -> {e['to']}: chão de saída {a} = chão de entrada {b} (tolerância 30)")

# ---- escadas até o topo nas salas de baixo --------------------------------------
for rid in ("fungo", "nicho"):
    r = ROOMS[rid]
    # O teto tem uma boca (vão entre os dois blocos) alinhada com a zona
    # de subida, e um galho alto ao alcance de pulo da boca.
    ceil = sorted(r["ceiling"], key=lambda c: c[0])
    check(len(ceil) == 2 and ceil[0][0] + ceil[0][2] < ceil[1][0],
          f"{rid}: teto tem boca de poço entre os dois blocos")
    if len(ceil) == 2:
        mouth_x = (ceil[0][0] + ceil[0][2] + ceil[1][0]) / 2
        mouth_w = ceil[1][0] - (ceil[0][0] + ceil[0][2])
        check(mouth_w >= 80, f"{rid}: boca do poço tem {mouth_w:.0f}px de largura (>=80)")
        up = [e for e in r["exits"] if e["trigger"] == "zone"][0]
        zcx = up["zone"][0] + up["zone"][2] / 2
        check(abs(mouth_x - zcx) <= 10,
              f"{rid}: boca do poço ({mouth_x:.0f}) alinhada com a zona de subida ({zcx:.0f})")
        top_branch = any(b[1] <= 220 and b[0] < zcx < b[0] + b[2] for b in r["branches"])
        check(top_branch, f"{rid}: galho alto (y<=220) alcança a boca do poço")

print()
print("FALHAS:", len(failures))
for f in failures:
    print(" -", f)
sys.exit(1 if failures else 0)
