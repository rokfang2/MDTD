extends Node2D
## Chão e plataformas da parte 3, em pixel art gerada (grade nativa ×4, estilo A).
## Cada região tem material próprio (assoalho do celeiro, lavoura com vala, pedras do moinho,
## barro batido da eira) e cada plataforma tem um tipo com forma reconhecível (fardo, viga,
## cerca, passarela, torre, abrigo de palha, andaime, forno, carroça). As colisões continuam
## sendo as do Level: isto só desenha. Plataformas móveis e tábuas podres são desenhadas
## por quadro a partir do estado do mundo (world_campos.gd).

const S = 4.0
const OUT = Color("1a0f24")
# Materiais por região: [topo claro, topo médio, corpo A, corpo B, detalhe]
const MATERIALS = [
	[Color("c08a4e"), Color("8a5a32"), Color("4a3024"), Color("3c2620"), Color("d6ac52")],   # celeiro: tábuas e palha
	[Color("e0bc62"), Color("9c7a40"), Color("5a3a28"), Color("4a2e22"), Color("7d5a3e")],   # campo: restolho e terra arada
	[Color("a08a6c"), Color("6a4a32"), Color("5a3c2a"), Color("4a3024"), Color("8a765e")],   # moinho: calçamento sobre terra
	[Color("d8b888"), Color("a88a62"), Color("6a4a36"), Color("58402e"), Color("c8c0b0")],   # eira: barro batido e lajes
]
const WATER = [Color("5d7488"), Color("8fb0c0")]
# Pedras do calçamento do moinho: tons quentes de arenito (nada de cinza frio).
const COBBLES = [Color("9c8466"), Color("a8906e"), Color("8a7258"), Color("b49a76"), Color("94785a")]
const COBBLE_EARTH = Color("5a3c2a")

var mode = "trail"
var level
var world
var textures: Array = []   # [Texture2D, Rect2]
# As texturas são geradas uma vez por modo e reaproveitadas (renascer não congela a tela).
static var cache: Dictionary = {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_dynamic()
	if cache.has(mode):
		textures = cache[mode]
		return
	var ground: Array = []
	if mode == "trail":
		ground = level.ground()
	else:
		ground = [Rect2(-50, 590, 1380, 230)]
	# Plataformas primeiro: postes que descem até o piso mais baixo ficam atrás do chão mais alto.
	if mode == "trail":
		for prop in level.PROPS:
			var rect: Rect2 = prop.rect
			var floor_y = _floor_below(rect, ground)
			var image = _prop_image(prop.kind, int(rect.size.x / S), int((floor_y - rect.position.y) / S))
			textures.append([ImageTexture.create_from_image(image), Rect2(rect.position, Vector2(image.get_width(), image.get_height()) * S)])
	for i in range(ground.size()):
		var rect: Rect2 = ground[i]
		var left_top = ground[i - 1].position.y if i > 0 else rect.position.y
		var right_top = ground[i + 1].position.y if i + 1 < ground.size() else rect.position.y
		var region = 3 if mode == "arena" else _region(rect.position.x + 1)
		textures.append([_ground_texture(rect, region, left_top, right_top), rect])
	cache[mode] = textures

func _add_dynamic() -> void:
	var dynamic = Node2D.new()
	dynamic.name = "Dynamic"
	dynamic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dynamic.draw.connect(_draw_dynamic.bind(dynamic))
	add_child(dynamic)

func _process(_dt: float) -> void:
	if has_node("Dynamic"):
		get_node("Dynamic").queue_redraw()

func _region(x: float) -> int:
	var index = 0
	for i in range(level.REGIONS.size()):
		if x >= float(level.REGIONS[i]["start"]):
			index = i
	return index

## Piso mais baixo sob a plataforma (os postes descem até ele).
func _floor_below(rect: Rect2, ground: Array) -> float:
	var lowest = -1.0
	for g in ground:
		if g.end.x > rect.position.x and g.position.x < rect.end.x:
			lowest = maxf(lowest, g.position.y)
	return lowest if lowest > rect.position.y else rect.position.y + 60

static func _noise(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (x * y * 83492791)) % 256

func _draw() -> void:
	for item in textures:
		draw_texture_rect(item[0], item[1], false)

# ------------------------------------------------------------------ chão
func _ground_texture(rect: Rect2, region: int, left_top: float, right_top: float) -> Texture2D:
	var w = maxi(1, int(rect.size.x / S))
	var h = maxi(1, int(rect.size.y / S))
	var image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var m: Array = MATERIALS[region]
	var ditch = region == 1 and rect.position.y >= 570
	var pit = region == 2 and rect.position.y >= 570
	var left_exposed = int(maxf(0, left_top - rect.position.y) / S)
	var right_exposed = int(maxf(0, right_top - rect.position.y) / S)
	var ox = int(rect.position.x / S)
	for y in range(h):
		for x in range(w):
			var gx = ox + x
			var n = _noise(gx, y)
			var color: Color
			if region == 2 and (y < 10 or (y < 13 and _noise(gx, y + 50) % 3 == 0)):
				color = _cobble(gx, y, pit)
			elif y < 2:
				color = m[0] if (region != 0 or (gx % 12) != 0) else m[1]
				if ditch:
					color = WATER[1] if (gx + y * 3) % 9 == 0 else WATER[0]
			elif y < 4:
				color = m[1]
				if region == 0 and (gx % 12) == 0:
					color = OUT
				if ditch:
					color = WATER[0].darkened(0.2)
			else:
				# Estratos ondulados com pedrinhas: textura muda a cada região.
				var band = (y + int(sin(gx * 0.21) * 2.0) + (n % 3)) / 5
				color = m[2] if band % 2 == 0 else m[3]
				if n > 246:
					color = m[4].darkened(0.25)
				elif region == 1 and y < 10 and gx % 6 == 0:
					color = m[3].darkened(0.2)          # sulcos da lavoura
				elif region == 2 and n > 236:
					color = COBBLES[n % COBBLES.size()].darkened(0.35)   # pedra solta enterrada
				elif region == 3 and y < 8 and n > 200:
					color = m[4]                        # lajes da eira
				color = color.darkened(clampf((y - 10) / 80.0, 0, 0.45))
			if (x == 0 and y < left_exposed + 2) or (x == w - 1 and y < right_exposed + 2):
				color = OUT
			image.set_pixel(x, y, color)
	# Contorno superior escalonado: um pixel escuro acima da borda (estilo dos bordos da fase 1).
	return ImageTexture.create_from_image(image)

## Calçamento irregular: pedras arredondadas de tamanhos diferentes (células com centro
## sorteado, como um mosaico), terra aparecendo entre elas e algumas falhas na borda.
const COBBLE_CELL = Vector2i(7, 5)

func _cobble_center(cx: int, cy: int) -> Vector2:
	return Vector2(cx * COBBLE_CELL.x + 1 + _noise(cx, cy * 3 + 1) % (COBBLE_CELL.x - 2),
		cy * COBBLE_CELL.y + 1 + _noise(cx * 5 + 2, cy) % (COBBLE_CELL.y - 2))

func _cobble(gx: int, y: int, wet: bool) -> Color:
	var cx = floori(float(gx) / COBBLE_CELL.x)
	var cy = floori(float(y) / COBBLE_CELL.y)
	var d1 = INF
	var d2 = INF
	var best = Vector2.ZERO
	var best_cell = Vector2i.ZERO
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var c = _cobble_center(cx + dx, cy + dy)
			var d = (gx - c.x) * (gx - c.x) * 0.7 + (y - c.y) * (y - c.y) * 1.3
			if d < d1:
				d2 = d1
				d1 = d
				best = c
				best_cell = Vector2i(cx + dx, cy + dy)
			elif d < d2:
				d2 = d
	if sqrt(d2) - sqrt(d1) < 1.1 or (y == 0 and _noise(gx, 0) % 5 == 0):
		return COBBLE_EARTH.darkened(0.25) if wet else COBBLE_EARTH
	var stone: Color = COBBLES[_noise(best_cell.x, best_cell.y) % COBBLES.size()]
	if wet:
		stone = stone.darkened(0.35)
	if gx < best.x and y < best.y:
		stone = stone.lightened(0.12)
	elif y > best.y:
		stone = stone.darkened(0.15)
	return stone.darkened(clampf((y - 3) / 30.0, 0, 0.3))

# ------------------------------------------------------------------ plataformas
func _put(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, color)

func _rect(image: Image, x0: int, y0: int, w: int, h: int, color: Color) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			_put(image, x, y, color)

func _post(image: Image, x: int, top: int, color: Color) -> void:
	for y in range(top, image.get_height()):
		_put(image, x, y, color)
		_put(image, x + 1, y, color.darkened(0.25))

func _prop_image(kind: String, w: int, depth: int) -> Image:
	var h = maxi(5, depth)
	var image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var wood = Color("8a5a32")
	var wood_hi = Color("c08a4e")
	var straw = Color("d6ac52")
	var straw_hi = Color("f0d278")
	match kind:
		"fardo":
			_rect(image, 0, 0, w, h, straw)
			for y in range(h):
				for x in range(w):
					if _noise(x, y) > 225:
						_put(image, x, y, straw_hi)
					elif (x + y * 2) % 7 == 0:
						_put(image, x, y, straw.darkened(0.15))
			for x in [int(w * 0.3), int(w * 0.7)]:
				for y in range(h):
					_put(image, x, y, Color("6a4026"))     # amarrilhos
			_rect(image, 0, 0, w, 1, straw_hi)
		"viga", "passarela", "torre", "andaime", "sino":
			var color = Color("7a6450") if kind == "andaime" else wood
			var top_color = Color("a48a6a") if kind == "andaime" else wood_hi
			var thick = 4 if kind == "viga" else 3
			var step = 30 if kind == "viga" else (w - 3)
			var x = 2
			while x < w - 1:
				_post(image, x, thick, color.darkened(0.15))
				x += step
			_post(image, w - 4, thick, color.darkened(0.15))
			if kind in ["torre", "andaime"] and h > thick + 4:
				# Travessas em X entre os postes.
				for i in range(h - thick):
					var t = float(i) / maxf(1, h - thick)
					_put(image, 2 + int(t * (w - 6)), thick + i, color.darkened(0.3))
					_put(image, w - 4 - int(t * (w - 6)), thick + i, color.darkened(0.3))
			_rect(image, 0, 0, w, thick, color)
			_rect(image, 0, 0, w, 1, top_color)
			for px in range(0, w, 10):
				_put(image, px, 1, OUT)                    # juntas das tábuas
			if kind == "viga":
				for px in range(3, w, 7):                  # palha pendurada do palheiro
					for k in range(1 + _noise(px, 9) % 3):
						_put(image, px, thick + k, straw)
			if kind == "passarela":
				_rect(image, 0, thick + 3, w, 1, color.darkened(0.2))
		"cerca":
			for px in range(1, w, 9):
				_post(image, px, 0, wood.darkened(0.1))
			_rect(image, 0, 0, w, 2, wood)
			_rect(image, 0, 0, w, 1, wood_hi)
			_rect(image, 0, 6, w, 1, wood.darkened(0.2))
		"abrigo":
			_post(image, 3, 5, wood.darkened(0.15))
			_post(image, w - 5, 5, wood.darkened(0.15))
			for y in range(5):
				var inset = 4 - y
				_rect(image, inset - 2 if y > 0 else 0, y, w - (inset - 2 if y > 0 else 0) * 2, 1, straw if y % 2 else straw.darkened(0.12))
			for px in range(0, w, 3):
				_put(image, px, 5, straw.darkened(0.25))      # franja do telhado de palha
			_rect(image, 0, 0, w, 1, straw_hi)
		"forno":
			var clay = Color("b06a48")
			for y in range(h):
				var half = int(w * 0.5 * sqrt(clampf(0.35 + y / maxf(1, h) * 0.65, 0, 1)))
				_rect(image, w / 2 - half, y, half * 2, 1, clay if (y + _noise(y, 3)) % 5 else clay.darkened(0.15))
			_rect(image, w / 2 - 5, h - 7, 10, 7, OUT)
			_rect(image, w / 2 - 3, h - 4, 6, 3, Color("f2a24a"))   # brasa
			_rect(image, 0, 0, w, 2, Color("8a5040"))
			_rect(image, 0, 0, w, 1, Color("d08a60"))
		"carroca":
			_rect(image, 0, 0, w, 4, wood)
			_rect(image, 0, 0, w, 1, wood_hi)
			for px in range(2, w, 6):
				_put(image, px, 2, OUT)
			for cx in [int(w * 0.22), int(w * 0.78)]:
				var r = mini(5, maxi(2, h - 6))
				for y in range(-r, r + 1):
					for x in range(-r, r + 1):
						var d = sqrt(float(x * x + y * y))
						if d <= r and d > r - 1.5:
							_put(image, cx + x, h - r - 1 + y, Color("4a3024"))
				_put(image, cx, h - r - 1, Color("c08a4e"))
		_:
			_rect(image, 0, 0, w, 3, wood)
	# Contorno escuro nas bordas opacas (leitura contra o fundo).
	var outlined = image.duplicate()
	for y in range(h):
		for x in range(w):
			if image.get_pixel(x, y).a == 0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q = Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and image.get_pixel(q.x, q.y).a > 0:
						outlined.set_pixel(x, y, OUT)
						break
	return outlined

# ------------------------------------------------------------------ móveis e tábuas (por quadro)
func _draw_dynamic(canvas: Node2D) -> void:
	if world == null or mode != "trail":
		return
	for mover in world.movers:
		var at: Vector2 = mover.body.position - mover.rect.size * 0.5
		var w = mover.rect.size.x
		if mover.kind == "elevador":
			# Cordas até a roldana no alto do moinho.
			var top_y = mover.rect.position.y + mover.offset.y - 70
			canvas.draw_rect(Rect2(at.x + 8, top_y, 4, at.y - top_y), Color("6a4026"))
			canvas.draw_rect(Rect2(at.x + w - 12, top_y, 4, at.y - top_y), Color("6a4026"))
			canvas.draw_rect(Rect2(at.x - 8, top_y - 8, w + 16, 8), Color("4a3024"))
			canvas.draw_rect(Rect2(at.x, at.y, w, 12), Color("7a6450"))
			canvas.draw_rect(Rect2(at.x, at.y, w, 4), Color("a48a6a"))
			canvas.draw_rect(Rect2(at.x, at.y + 12, w, 4), OUT)
		else:
			# Carroça de feno pendurada num cabo sobre a vala.
			var rope_y = mover.rect.position.y - 150
			canvas.draw_rect(Rect2(mover.rect.position.x - 20, rope_y, mover.rect.size.x + mover.offset.x + 40, 4), Color("4a3024"))
			canvas.draw_rect(Rect2(at.x + w * 0.5 - 2, rope_y, 4, at.y - rope_y), Color("6a4026"))
			canvas.draw_rect(Rect2(at.x, at.y, w, 16), Color("8a5a32"))
			canvas.draw_rect(Rect2(at.x, at.y, w, 4), Color("c08a4e"))
			canvas.draw_rect(Rect2(at.x + 8, at.y - 12, w - 16, 12), Color("d6ac52"))
			canvas.draw_rect(Rect2(at.x, at.y + 16, w, 4), OUT)
	for plank in world.planks:
		if plank.state == "broken":
			continue
		var shake = Vector2(roundf(sin(world.clock * 70) * 1.5) * 2, 0) if plank.state == "cracking" else Vector2.ZERO
		var r: Rect2 = plank.rect
		var at = r.position + shake
		canvas.draw_rect(Rect2(at, Vector2(r.size.x, 12)), Color("6e5038"))
		canvas.draw_rect(Rect2(at, Vector2(r.size.x, 4)), Color("9a7a58"))
		canvas.draw_rect(Rect2(at + Vector2(0, 12), Vector2(r.size.x, 4)), OUT)
		for k in range(3):
			var cx = at.x + 16 + k * 30
			canvas.draw_rect(Rect2(cx, at.y + 4, 4, 8), OUT)          # rachaduras
		canvas.draw_rect(Rect2(at.x + 4, at.y + 16, 4, 20), Color("4a3024"))
		canvas.draw_rect(Rect2(at.x + r.size.x - 8, at.y + 16, 4, 20), Color("4a3024"))
