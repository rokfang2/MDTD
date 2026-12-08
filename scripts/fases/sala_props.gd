extends Node2D
## Pintor base de chão e plataformas das fases em salas (pixel art gerada, grade nativa ×4).
## A fase estende e implementa _ground_color(...) e _prop_image(...); o resto (texturas em cache
## por sala, contorno escuro, plataformas móveis e tábuas por quadro) fica aqui.
## As colisões continuam sendo as da sala: isto só desenha.

const S = 4.0
const OUT = Color("1a0f24")

var mode = "trail"
var room: Dictionary = {}
var world
var textures: Array = []   # [Texture2D, Rect2]
# Cache por (script da fase, sala, modo): trocar de sala ou renascer não regenera os pixels.
static var cache: Dictionary = {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var dynamic = Node2D.new()
	dynamic.name = "Dynamic"
	dynamic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dynamic.draw.connect(_draw_dynamic.bind(dynamic))
	add_child(dynamic)
	var key = "%s|%s|%s" % [get_script().resource_path, String(room.get("id", "arena")), mode]
	if cache.has(key):
		textures = cache[key]
		return
	var ground: Array = room.get("ground", []) if mode == "trail" else [Rect2(-50, 590, 1380, 230)]
	# Plataformas antes do chão: postes que descem até o piso mais baixo ficam atrás do chão alto.
	if mode == "trail":
		for prop in room.get("props", []):
			var rect: Rect2 = prop["rect"]
			var floor_y = _floor_below(rect, ground)
			var image = _prop_image(String(prop["kind"]), int(rect.size.x / S), int((floor_y - rect.position.y) / S))
			_outline(image)
			textures.append([ImageTexture.create_from_image(image), Rect2(rect.position, Vector2(image.get_width(), image.get_height()) * S)])
	for i in range(ground.size()):
		var rect: Rect2 = ground[i]
		var left_top = ground[i - 1].position.y if i > 0 else rect.position.y
		var right_top = ground[i + 1].position.y if i + 1 < ground.size() else rect.position.y
		textures.append([_ground_texture(rect, left_top, right_top), rect])
	for rect in room.get("ceiling", []):
		textures.append([_ground_texture(rect, rect.position.y, rect.position.y), rect])
	cache[key] = textures

func _process(_dt: float) -> void:
	get_node("Dynamic").queue_redraw()

func _draw() -> void:
	for item in textures:
		draw_texture_rect(item[0], item[1], false)

static func _noise(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (x * y * 83492791)) % 256

func _floor_below(rect: Rect2, ground: Array) -> float:
	var lowest = -1.0
	for g in ground:
		if g.end.x > rect.position.x and g.position.x < rect.end.x:
			lowest = maxf(lowest, g.position.y)
	return lowest if lowest > rect.position.y else rect.position.y + 60

func _ground_texture(rect: Rect2, left_top: float, right_top: float) -> Texture2D:
	var w = maxi(1, int(rect.size.x / S))
	var h = maxi(1, int(rect.size.y / S))
	var image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var left_exposed = int(maxf(0, left_top - rect.position.y) / S)
	var right_exposed = int(maxf(0, right_top - rect.position.y) / S)
	var ox = int(rect.position.x / S)
	for y in range(h):
		for x in range(w):
			var color = _ground_color(ox + x, y, rect)
			if (x == 0 and y < left_exposed + 2) or (x == w - 1 and y < right_exposed + 2):
				color = OUT
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

## Cor do pixel de chão (gx: coluna nativa global da sala; y: linha a partir do topo do chão).
func _ground_color(_gx: int, y: int, _rect: Rect2) -> Color:
	return Color("4a3024").darkened(clampf(y / 80.0, 0, 0.45))

## Imagem nativa de uma plataforma: w colunas, depth linhas até o piso abaixo.
func _prop_image(_kind: String, w: int, depth: int) -> Image:
	var image = Image.create(w, maxi(4, depth), false, Image.FORMAT_RGBA8)
	_rect(image, 0, 0, w, 3, Color("8a5a32"))
	return image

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

## Contorno escuro de 1 px em volta do que é opaco (leitura contra o fundo, estilo A).
func _outline(image: Image) -> void:
	var source = image.duplicate()
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if source.get_pixel(x, y).a == 0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q = Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < image.get_width() and q.y < image.get_height() and source.get_pixel(q.x, q.y).a > 0:
						image.set_pixel(x, y, OUT)
						break

## Plataformas móveis e tábuas podres, desenhadas por quadro a partir do estado do mundo.
func _draw_dynamic(canvas: Node2D) -> void:
	if world == null or mode != "trail":
		return
	for mover in world.movers:
		_draw_mover(canvas, mover)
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
			canvas.draw_rect(Rect2(at.x + 16 + k * 30, at.y + 4, 4, 8), OUT)

func _draw_mover(canvas: Node2D, mover: Dictionary) -> void:
	var at: Vector2 = mover.body.position - mover.rect.size * 0.5
	canvas.draw_rect(Rect2(at, Vector2(mover.rect.size.x, 12)), Color("8a5a32"))
	canvas.draw_rect(Rect2(at, Vector2(mover.rect.size.x, 4)), Color("c08a4e"))
	canvas.draw_rect(Rect2(at + Vector2(0, 12), Vector2(mover.rect.size.x, 4)), OUT)
