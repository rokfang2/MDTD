extends Control

# Moldura das caixas de diálogo (memórias, pausa, derrota, bênção).
# Pixel art na mesma grade de 4 px do jogo, gerada em código (sem arquivo de imagem):
# musgo pendurado no topo, raízes na base, raios de luz dourados e a lótus dourada do
# checkpoint no centro da borda. Só os esporos de luz se animam; o resto é uma textura única.

const CELL = 4
const FOREST = Color("11303a")
const DEEP = Color("081419")
const MOSS_DARK = Color("1f4a34")
const MOSS = Color("3f7d4a")
const MOSS_LIGHT = Color("86c46d")
const ROOT_DARK = Color("3a2310")
const ROOT = Color("5b3817")
const ROOT_LIGHT = Color("85582a")
const GOLD_LINE = Color("54300e")
const GOLD_DARK = Color("ecac2d")
const GOLD = Color("fcca49")
const GOLD_LIGHT = Color("fff0aa")
const OUTLINE = Color("050d11")

# Lótus dourada 19x10. o = contorno, h = brilho, y = ouro, s = sombra.
const LOTUS = [
	".........o.........",
	"........oho........",
	".......ohyso.......",
	"...o...ohyso...o...",
	"..oho..ohyso..oho..",
	".ohyso.ohyso.ohyso.",
	"ohyyyyoohysoohyyyso",
	".ohyyyyyyyyyyyyyso.",
	"..oyyyyyyyyyyyyso..",
	"...ooooooooooooo...",
]

var accent: Color = MOSS
var cols := 0
var rows := 0
var texture: ImageTexture
var image: Image
var clock := 0.0
var spores: Array = []

func setup(rect: Rect2, accent_color: Color = MOSS) -> void:
	position = rect.position
	size = rect.size
	accent = accent_color
	cols = int(rect.size.x / CELL)
	rows = int(rect.size.y / CELL)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint()
	for i in range(14):
		spores.append({"x": _hash(i, 3) * (cols - 16) + 8, "y": _hash(i, 9) * (rows - 16) + 8, "speed": 1.2 + _hash(i, 5) * 2.2, "phase": _hash(i, 7) * TAU})

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	if texture != null:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
	# Esporos de luz subindo devagar, atrás do texto.
	for s in spores:
		var y = fposmod(float(s.y) - clock * float(s.speed), float(rows - 12)) + 6.0
		var x = float(s.x) + sin(clock * 0.7 + float(s.phase)) * 2.0
		var alpha = 0.14 + 0.16 * (0.5 + 0.5 * sin(clock * 1.6 + float(s.phase)))
		draw_rect(Rect2(floorf(x) * CELL, floorf(y) * CELL, CELL, CELL), Color(0.78, 1.0, 0.86, alpha))

# ------------------------------------------------------------------ pintura da textura
func _hash(x: int, y: int) -> float:
	return fposmod(sin(float(x) * 127.1 + float(y) * 311.7 + 17.0) * 43758.5453, 1.0)

func _px(x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= cols or y >= rows or color.a <= 0.0:
		return
	var below = image.get_pixel(x, y)
	if below.a <= 0.0:
		return
	if color.a >= 1.0:
		image.set_pixel(x, y, color)
	else:
		image.set_pixel(x, y, Color(below.r, below.g, below.b, 1.0).lerp(Color(color.r, color.g, color.b, 1.0), color.a))

func _rect(x: int, y: int, w: int, h: int, color: Color) -> void:
	for j in range(h):
		for i in range(w):
			_px(x + i, y + j, color)

func _paint() -> void:
	image = Image.create(cols, rows, false, Image.FORMAT_RGBA8)
	_paint_background()
	_paint_rays()
	_paint_moss()
	_paint_roots()
	_paint_border()
	_paint_ornaments()
	texture = ImageTexture.create_from_image(image)

func _paint_background() -> void:
	# Degradê em faixas com serrilhado ordenado, como o céu pixelado do jogo.
	var bands = 7
	for y in range(rows):
		var t = float(y) / float(rows - 1)
		var scaled = t * bands
		var band = floori(scaled)
		var frac = scaled - band
		for x in range(cols):
			var dither = ((x + y) % 2 == 0)
			var level = band + (1 if frac > (0.62 if dither else 0.38) else 0)
			var base = FOREST.lerp(DEEP, clampf(float(level) / float(bands), 0.0, 1.0))
			# Grão de terra úmida, discreto para não competir com o texto.
			var grain = _hash(x, y)
			if grain > 0.965:
				base = base.lightened(0.07)
			elif grain < 0.03:
				base = base.darkened(0.12)
			image.set_pixel(x, y, base)
	# Cantos chanfrados: fora da caixa fica transparente.
	for corner in [Vector2i(0, 0), Vector2i(cols - 1, 0), Vector2i(0, rows - 1), Vector2i(cols - 1, rows - 1)]:
		for dy in range(2):
			for dx in range(2 - dy):
				var x = corner.x + (dx if corner.x == 0 else -dx)
				var y = corner.y + (dy if corner.y == 0 else -dy)
				image.set_pixel(x, y, Color(0, 0, 0, 0))

func _paint_rays() -> void:
	# Três raios de luz caindo do topo, como os focos que guardam os lótus.
	var beams = [[0.17, 5.0, 0.065], [0.56, 8.0, 0.075], [0.86, 4.0, 0.055]]
	for beam in beams:
		var centre = float(cols) * float(beam[0])
		for y in range(3, int(rows * 0.82)):
			var fade = 1.0 - float(y) / float(rows * 0.82)
			var half = float(beam[1]) * 0.5 + float(y) * 0.045
			var alpha = float(beam[2]) * fade * fade
			if alpha < 0.008:
				continue
			for x in range(int(centre - half), int(centre + half) + 1):
				var edge = 1.0 - absf(float(x) - centre) / maxf(half, 1.0)
				_px(x, y, Color(1.0, 0.94, 0.66, alpha * clampf(edge * 1.6, 0.2, 1.0)))

func _paint_moss() -> void:
	# Musgo escorrendo da borda de cima (verde claro por cima, escuro embaixo).
	for x in range(2, cols - 2):
		var drop = 1 + int(_hash(x, 41) * 2.4)
		if _hash(x, 43) > 0.86:
			drop += 2
		_px(x, 2, MOSS_LIGHT if _hash(x, 45) > 0.45 else MOSS)
		for d in range(1, drop + 1):
			var c = MOSS if d < drop else MOSS_DARK
			if d == 1 and _hash(x, 47) > 0.7:
				c = MOSS_LIGHT
			_px(x, 2 + d, c)

func _paint_roots() -> void:
	# Raiz principal correndo pela base, com raízes finas subindo pelos cantos.
	var base_y = rows - 4
	for x in range(2, cols - 2):
		var wave = int(round(sin(float(x) * 0.33) * 1.2 + sin(float(x) * 0.11 + 1.0) * 1.0))
		var y = base_y + wave
		_px(x, y - 1, ROOT_LIGHT)
		_px(x, y, ROOT)
		_px(x, y + 1, ROOT_DARK)
		# Radículas finas que sobem a partir da raiz.
		if _hash(x, 61) > 0.93:
			var reach = 2 + int(_hash(x, 63) * 4)
			var bend = 1 if _hash(x, 65) > 0.5 else -1
			for r in range(reach):
				_px(x + (r / 2) * bend, y - 2 - r, ROOT if r % 2 == 0 else ROOT_DARK)
	# Raízes mais grossas trepando pelos dois cantos de baixo.
	for side in [0, 1]:
		var x = 3 if side == 0 else cols - 4
		var dir = 1 if side == 0 else -1
		var y = base_y - 1
		for step in range(16):
			_rect(x, y, 2, 2, ROOT if step % 3 else ROOT_LIGHT)
			_px(x, y + 2, ROOT_DARK)
			y -= 1
			if step % 3 == 2:
				x += dir
	# Seiva brilhando entre as raízes (as galerias guardam água e luz).
	for i in range(7):
		var gx = 6 + int(_hash(i, 71) * float(cols - 12))
		_px(gx, base_y + 1, Color(0.65, 1.0, 0.85, 0.55))

func _paint_border() -> void:
	var edge_dark = OUTLINE
	var edge_mid = accent.darkened(0.35)
	var edge_light = accent
	for y in range(rows):
		for x in range(cols):
			var d = mini(mini(x, y), mini(cols - 1 - x, rows - 1 - y))
			if d == 0:
				_px(x, y, edge_dark)
			elif d == 1:
				# Chanfro: luz vem do alto à esquerda.
				_px(x, y, edge_light if (y == 1 or x == 1) else edge_mid)
	# Linha interna fina, como a veia de uma folha, deixando o texto dentro dela.
	var inset = 3
	for x in range(inset + 1, cols - inset - 1):
		_px(x, inset + 1, Color(accent.r, accent.g, accent.b, 0.22) if x % 2 == 0 else Color(accent.r, accent.g, accent.b, 0.12))
	for y in range(inset + 1, rows - inset - 1):
		_px(inset, y, Color(accent.r, accent.g, accent.b, 0.16))
		_px(cols - inset - 1, y, Color(accent.r, accent.g, accent.b, 0.16))

func _paint_ornaments() -> void:
	# Colchetes dourados nos quatro cantos.
	for corner in [[Vector2i(3, 3), 1, 1], [Vector2i(cols - 4, 3), -1, 1], [Vector2i(3, rows - 4), 1, -1], [Vector2i(cols - 4, rows - 4), -1, -1]]:
		var origin: Vector2i = corner[0]
		var dx: int = corner[1]
		var dy: int = corner[2]
		for i in range(5):
			_px(origin.x + dx * i, origin.y, GOLD if i < 4 else GOLD_DARK)
			_px(origin.x, origin.y + dy * i, GOLD if i < 4 else GOLD_DARK)
		_px(origin.x + dx, origin.y + dy, GOLD_LIGHT)
	# Lótus dourada sobre a borda de cima, centralizada.
	var width = LOTUS[0].length()
	var left = (cols - width) / 2
	var palette = {"o": GOLD_LINE, "h": GOLD_LIGHT, "y": GOLD, "s": GOLD_DARK}
	# Faixa escura atrás da flor para ela se destacar da borda.
	_rect(left - 3, 0, width + 6, 4, OUTLINE)
	_rect(left - 3, 4, width + 6, 1, GOLD_LINE)
	for row in range(LOTUS.size()):
		for col in range(width):
			var key = LOTUS[row][col]
			if palette.has(key):
				_px(left + col, row, palette[key])
	# Fio dourado que parte da flor e some em direção às laterais, sob o título.
	for i in range(1, 22):
		var alpha = 0.55 * (1.0 - float(i) / 22.0)
		var c = Color(GOLD.r, GOLD.g, GOLD.b, alpha)
		_px(left - 3 - i, 1, c)
		_px(left + width + 2 + i, 1, c)
