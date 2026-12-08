extends "res://scripts/fases/sala_props.gd"
## Chão e plataformas do Antigo Mercado: calçamento de pedra nas praças, tábuas de feira sobre
## terra nas ruas de barracas, tijolo úmido no porão. Plataformas: caixotes, arco de pedra,
## toldos listrados, prateleiras, travessão da balança, balcão; pratos da balança (móveis).

const COBBLES = [Color("a08c78"), Color("b09a82"), Color("8e7a68"), Color("baa48a"), Color("98846e")]
const MORTAR = Color("4e3a30")
const EARTH_A = Color("4a3226")
const EARTH_B = Color("3c2820")
const BOARD = [Color("9a6a40"), Color("86592f"), Color("a87848")]
const BRICK = [Color("6a4a44"), Color("5e403a"), Color("74524a")]
const AWNING = [Color("c0485a"), Color("f0e0c0")]   # listras do toldo (vinho e creme)

func _ground_color(gx: int, y: int, rect: Rect2) -> Color:
	var theme = String(room.get("theme", "praca")) if mode == "trail" else "praca"
	var deep = clampf((y - 10) / 80.0, 0, 0.45)
	if y < 10:
		match theme:
			"praca":
				return _cobble(gx, y)
			"barracas":
				# Tábuas de feira (pranchas de 12 px com pregos), depois terra.
				if y < 3:
					var board: Color = BOARD[(gx / 12) % BOARD.size()]
					if gx % 12 == 0:
						return OUT
					if y == 0:
						return board.lightened(0.12)
					if gx % 12 == 6 and y == 1:
						return Color("d8c0a0")
					return board
			"porao":
				return _brick(gx, y)
	var n = _noise(gx, y)
	var band = (y + int(sin(gx * 0.19) * 2.0) + (n % 3)) / 5
	var color = EARTH_A if band % 2 == 0 else EARTH_B
	if theme == "porao":
		color = BRICK[1].darkened(0.35) if band % 2 == 0 else BRICK[0].darkened(0.45)
	if n > 244:
		color = COBBLES[n % COBBLES.size()].darkened(0.4)
	if rect.position.y >= 640 and y < 6 and n > 150:
		color = Color("5a3a4a")          # frutos podres no fundo do fosso
	return color.darkened(deep)

## Calçamento irregular (mosaico de células com centro sorteado), igual ao do moinho da parte 3.
func _cobble(gx: int, y: int) -> Color:
	var cx = floori(gx / 7.0)
	var cy = floori(y / 5.0)
	var d1 = INF
	var d2 = INF
	var best = Vector2.ZERO
	var best_cell = Vector2i.ZERO
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var c = Vector2((cx + dx) * 7 + 1 + _noise(cx + dx, (cy + dy) * 3 + 1) % 5, (cy + dy) * 5 + 1 + _noise((cx + dx) * 5 + 2, cy + dy) % 3)
			var d = (gx - c.x) * (gx - c.x) * 0.7 + (y - c.y) * (y - c.y) * 1.3
			if d < d1:
				d2 = d1
				d1 = d
				best = c
				best_cell = Vector2i(cx + dx, cy + dy)
			elif d < d2:
				d2 = d
	if sqrt(d2) - sqrt(d1) < 1.1:
		return MORTAR
	var stone: Color = COBBLES[_noise(best_cell.x, best_cell.y) % COBBLES.size()]
	if gx < best.x and y < best.y:
		stone = stone.lightened(0.12)
	elif y > best.y:
		stone = stone.darkened(0.15)
	return stone.darkened(clampf((y - 3) / 30.0, 0, 0.3))

## Tijolos do porão em fiadas desencontradas, com limo nas juntas.
func _brick(gx: int, y: int) -> Color:
	var row = y / 3
	var shift = 4 if row % 2 else 0
	if y % 3 == 2 or (gx + shift) % 8 == 0:
		return Color("2e3a2a") if _noise(gx, y) > 200 else MORTAR.darkened(0.2)
	return BRICK[_noise((gx + shift) / 8, row) % BRICK.size()].darkened(clampf(y / 30.0, 0, 0.3))

func _prop_image(kind: String, w: int, depth: int) -> Image:
	var h = maxi(5, depth)
	var image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var wood = Color("8a5a32")
	var wood_hi = Color("c08a4e")
	var stone = Color("a08c78")
	match kind:
		"caixote":
			_rect(image, 0, 0, w, h, wood)
			for y in range(h):
				_put(image, 0, y, wood.darkened(0.3))
				_put(image, w - 1, y, wood.darkened(0.3))
			for i in range(mini(w, h)):
				_put(image, i, i, wood.darkened(0.35))           # travessa em diagonal
			for y in range(0, h, 6):
				_rect(image, 0, y, w, 1, wood.darkened(0.2))
			_rect(image, 0, 0, w, 1, wood_hi)
		"arco":
			# Arco de pedra: topo largo, dois pilares e o vão em arco.
			_rect(image, 0, 0, w, 5, stone)
			_rect(image, 0, 0, w, 1, stone.lightened(0.15))
			for px in range(0, w, 6):
				_put(image, px, 2, MORTAR)
			_rect(image, 0, 5, 6, h - 5, stone.darkened(0.1))
			_rect(image, w - 6, 5, 6, h - 5, stone.darkened(0.1))
			for x in range(6, w - 6):
				var t = float(x - 6) / maxf(1, w - 13)
				var drop = int(4 + 6 * (1.0 - sin(t * PI)))
				_rect(image, x, 5, 1, mini(drop, h - 5), stone.darkened(0.2))
		"toldo":
			_post(image, 2, 4, wood.darkened(0.1))
			_post(image, w - 4, 4, wood.darkened(0.1))
			for x in range(w):
				var stripe: Color = AWNING[(x / 6) % 2]
				_rect(image, x, 0, 1, 4, stripe if x > 0 and x < w - 1 else stripe.darkened(0.2))
				if (x / 3) % 2 == 0:
					_put(image, x, 4, stripe.darkened(0.15))      # franja ondulada
			_rect(image, 0, 0, w, 1, Color("ffe8d0"))
		"prateleira":
			_post(image, 1, 3, wood.darkened(0.15))
			_post(image, w - 3, 3, wood.darkened(0.15))
			_rect(image, 0, 0, w, 3, wood)
			_rect(image, 0, 0, w, 1, wood_hi)
			# Potes de sementes embaixo da tábua.
			for px in range(5, w - 5, 9):
				if h > 9:
					_rect(image, px, 4, 5, 5, Color("7a8a9a").darkened(float(_noise(px, 4) % 3) * 0.1))
					_rect(image, px + 1, 4, 3, 1, Color("c8b07a"))
		"balanca":
			_rect(image, 0, 0, w, 4, Color("a07a3a"))
			_rect(image, 0, 0, w, 1, Color("e0b86a"))
			_rect(image, w / 2 - 2, 4, 4, h - 4, Color("6a4a2a"))
			_rect(image, w / 2 - 6, h - 4, 12, 4, Color("4a3020"))
		"balcao":
			_rect(image, 0, 0, w, h, wood.darkened(0.1))
			_rect(image, 0, 0, w, 3, wood_hi)
			for px in range(4, w, 12):
				_rect(image, px, 5, 8, maxi(1, h - 8), wood.darkened(0.3))
		_:
			_rect(image, 0, 0, w, 3, wood)
	return image

func _draw_mover(canvas: Node2D, mover: Dictionary) -> void:
	var at: Vector2 = mover.body.position - mover.rect.size * 0.5
	var w = mover.rect.size.x
	# Prato da balança: correntes até o travessão e o prato de bronze.
	var top = 214.0
	canvas.draw_rect(Rect2(at.x + 8, top, 4, at.y - top), Color("6a5a40"))
	canvas.draw_rect(Rect2(at.x + w - 12, top, 4, at.y - top), Color("6a5a40"))
	canvas.draw_rect(Rect2(at, Vector2(w, 12)), Color("b08a3a"))
	canvas.draw_rect(Rect2(at, Vector2(w, 4)), Color("f0c870"))
	canvas.draw_rect(Rect2(at + Vector2(8, 12), Vector2(w - 16, 4)), OUT)
