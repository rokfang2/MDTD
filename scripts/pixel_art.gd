extends RefCounted

# Estilo A: desenhos novos em grade baixa, ampliados por fator inteiro.
const SCALE = 4.0
const Atlas = preload("res://scripts/style_atlas.gd")
static var cache: Dictionary = {}
static var baselines: Dictionary = {}
# Ampliação por textura, para artes novas em grade mais fina que a do atlas (padrão SCALE).
static var scales: Dictionary = {}
# Formiga nova (teste): 4 quadros de caminhada, olhando para a esquerda, desenhados 3x.
const NEW_ANT = "res://assets/inimigos/formiga/q%02d.png"
const NEW_ANT_SCALE = 3.0
static var hero_palette: Array[Color] = []

# Atlas de movimento tem canvas e origem comuns; nunca recortar cada pose
# pelo alpha, pois pés suspensos e espada mudam o retângulo usado.
const MOTION_NAMES = ["attack", "dash", "rise", "fall", "land", "idle", "hurt", "crouch", "pray"]
# arquivo, colunas, primeiro quadro, quantidade. Nenhum clip recorta pelo alpha.
const MOTION_CLIPS = {
	"run": ["res://assets/run_native_v4.png",4,0,12],
	"attack": ["res://assets/attack_native_v5.png",3,0,6],
	"dash": ["res://assets/actions_native_v3.png",4,0,3],
	"rise": ["res://assets/actions_native_v3.png",4,3,3],
	"fall": ["res://assets/actions_native_v3.png",4,6,2],
	"land": ["res://assets/actions_native_v3.png",4,8,3],
	"idle": ["res://assets/idle_native_v3.png",4,0,4],
	"hurt": ["res://assets/actions_native_v3.png",4,11,2],
	"crouch": ["res://assets/actions_native_v3.png",4,13,2],
	"pray": ["res://assets/prayer_native_v3.png",4,0,4]
}

# Pontos de salvamento: raios de luz do topo da tela e a lótus branca que
# nasce fechada na oração e se abre quando o druida renasce ali.
# Arte nativa em 4x (estilo A): sem quantização pela paleta compartilhada, para
# manter o branco e o dourado da lótus e o creme dos raios.
const LOTUS_SHEET = "res://assets/lotus_branca_v1.png"
const LOTUS_CELL = Vector2i(40, 30)   # 6 quadros lado a lado, vistos de frente, com a base reta na última linha
const LOTUS_FRAMES = 6                # 0 = botão fechado … 5 = totalmente aberta
const LOTUS_BASE_ROW = 30             # a base reta da flor é a última linha da célula, igual em TODOS os quadros
const LOTUS_SINK_ROWS = 1             # a base do corpo afunda 1 px nativo (4 px) no piso: flor plantada, não flutuando
const GOLDEN_LOTUS = "res://assets/lotus_dourada_v1.png"   # mesmo quadro aberto da lótus branca, em ouro
const RAY_FILES = ["res://assets/raio_luz_a_v1.png", "res://assets/raio_luz_b_v1.png"]   # a = diagonal, b = vertical
const RAY_ANCHORS = [Vector2(23, 175), Vector2(20, 175)]   # meio da base reta do raio (embaixo, no chão), em pixels nativos

static func motion_count(name: String) -> int:
	assert(MOTION_CLIPS.has(name), "Clip desconhecido: " + name)
	return MOTION_CLIPS[name][3]

static func motion(name: String, frame: int = 0) -> Texture2D:
	# Compatibilidade com ferramentas de captura das fases anteriores.
	if name == "attack_windup":
		name = "attack"
		frame = 0
	elif name == "attack_active":
		name = "attack"
		frame = 1 if motion_count(name) == 3 else 2
	elif name == "attack_recover":
		name = "attack"
		frame = motion_count(name) - 1
	var clip = MOTION_CLIPS[name]
	frame = posmod(frame, motion_count(name))
	var index: int = clip[2] + frame
	var columns: int = clip[1]
	var key = "motion_%s_%d" % [name,frame]
	if cache.has(key):
		return cache[key]
	var sheet = load(clip[0]) as Texture2D
	# Canvas96x40, pivô(48,36): a margem extra acomoda a raiz sem
	# redimensionar o corpo e mantém o espelhamento centrado no mesmo apoio.
	var pixels = sheet.get_image().get_region(Rect2i((index % columns) * 96, (index / columns) * 40, 96, 40))
	_clean_alpha(pixels)
	var texture = _remember(key, pixels, true)
	baselines[texture.get_instance_id()] = 36
	return texture

static func actor(index: int) -> Texture2D:
	if cache.has(index):
		return cache[index]
	var mapping = [0,1,2,3,4,2,8,6]
	var pixels = Atlas.pixels(mapping[index])
	if index < 6:
		# A mesma escala do desenho mantém cabeça/membros entre as poses.
		pixels.resize(roundi(pixels.get_width()*0.14),roundi(pixels.get_height()*0.14),Image.INTERPOLATE_NEAREST)
	else:
		var width = 32 if index == 7 else 36
		pixels.resize(width,roundi(pixels.get_height()*float(width)/pixels.get_width()),Image.INTERPOLATE_NEAREST)
	_clean_alpha(pixels)
	return _remember(index,pixels)

static func white_lotus(frame: int) -> Texture2D:
	frame = clampi(frame, 0, LOTUS_FRAMES - 1)
	var key = "white_lotus_%d" % frame
	if cache.has(key):
		return cache[key]
	var sheet = load(LOTUS_SHEET) as Texture2D
	var pixels = sheet.get_image().get_region(Rect2i(frame * LOTUS_CELL.x, 0, LOTUS_CELL.x, LOTUS_CELL.y))
	_clean_alpha(pixels)
	var texture = ImageTexture.create_from_image(pixels)
	cache[key] = texture
	# A base do corpo (não a ponta da pétala da frente) assenta no chão, igual em todos os quadros.
	baselines[texture.get_instance_id()] = LOTUS_BASE_ROW - LOTUS_SINK_ROWS
	return texture

static func golden_lotus() -> Texture2D:
	var key = "golden_lotus"
	if cache.has(key):
		return cache[key]
	var pixels = (load(GOLDEN_LOTUS) as Texture2D).get_image()
	_clean_alpha(pixels)
	var texture = ImageTexture.create_from_image(pixels)
	cache[key] = texture
	baselines[texture.get_instance_id()] = LOTUS_BASE_ROW - LOTUS_SINK_ROWS
	return texture

static func light_ray(variant: int) -> Texture2D:
	variant = posmod(variant, RAY_FILES.size())
	var key = "light_ray_%d" % variant
	if cache.has(key):
		return cache[key]
	var pixels = (load(RAY_FILES[variant]) as Texture2D).get_image()
	_clean_alpha(pixels)
	var texture = ImageTexture.create_from_image(pixels)
	cache[key] = texture
	return texture

static func light_ray_rect(variant: int, at: Vector2) -> Rect2:
	# O raio termina numa base reta, assentada na linha do piso do ponto de oração.
	var texture = light_ray(variant)
	var anchor: Vector2 = RAY_ANCHORS[posmod(variant, RAY_FILES.size())]
	return Rect2(at - anchor * SCALE, texture.get_size() * SCALE)

static func guardian(striking: bool = false) -> Texture2D:
	var key = "boss_strike" if striking else "boss_idle"
	if cache.has(key):
		return cache[key]
	var pixels = Atlas.pixels(17 if striking else 16)
	# Mesma escala entre poses: a investida abre a silhueta sem encolher o corpo.
	pixels.resize(roundi(pixels.get_width()*80.0/281.0),roundi(pixels.get_height()*80.0/281.0),Image.INTERPOLATE_NEAREST)
	_clean_alpha(pixels)
	return _remember(key,pixels)

static func guardian_death(frame: int) -> Texture2D:
	frame = clampi(frame,0,5)
	var key = "boss_death_%d" % frame
	if cache.has(key):
		return cache[key]
	var sheet = preload("res://assets/cordyceps_death_sheet_v1.png").get_image()
	# One fifth scale for every pose, never fit the changing silhouette.
	var upper = frame < 3
	var region = Rect2i(32+(frame%3)*512,133 if upper else 620,480,450 if upper else 400)
	var pixels = sheet.get_region(region)
	pixels.resize(96,90 if upper else 80,Image.INTERPOLATE_NEAREST)
	_clean_alpha(pixels)
	var canvas = Image.create(112,96,false,Image.FORMAT_RGBA8)
	canvas.blit_rect(pixels,Rect2i(Vector2i.ZERO,pixels.get_size()),Vector2i(8,0 if upper else 23))
	var texture = _remember(key,canvas)
	baselines[texture.get_instance_id()] = 88
	return texture

# Inimigos novos (folhas do Gemini recortadas por docs/arte_ia/24_inimigos/recortar.py):
# quadros já no tamanho do mundo, desenhados em escala 1, todos virados para a esquerda.
const ENEMY_DIR = "res://assets/inimigos/novos/"
const ENEMY_SHEETS = {"scout": "chifruda", "spitter": "cuspidora", "fly": "voadora"}

static func enemy_frame(sheet: String, anim: String, frame: int) -> Texture2D:
	var path = ENEMY_DIR + "%s_%s_%d.png" % [sheet, anim, frame]
	if cache.has(path):
		return cache[path]
	var texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	cache[path] = texture
	return texture

static func insect(flying: bool = false, frame: int = 0, spitter: bool = false) -> Texture2D:
	frame = posmod(frame,4)
	var key = "insect_%s_%d_%s" % [flying,frame,spitter]
	if cache.has(key):
		return cache[key]
	if not flying and ResourceLoader.exists(NEW_ANT % (frame + 1)):
		return _new_ant(key, frame, spitter)
	var pixels = Atlas.pixels((12 if flying else 8)+frame)
	var ratio = minf(36.0/pixels.get_width(),32.0/pixels.get_height())
	pixels.resize(roundi(pixels.get_width()*ratio),roundi(pixels.get_height()*ratio),Image.INTERPOLATE_NEAREST)
	_clean_alpha(pixels)
	if spitter:
		for y in range(mini(12,pixels.get_height())):
			for x in range(pixels.get_width()):
				var color = pixels.get_pixel(x,y)
				if color.a > 0.5 and color.r > 0.5 and color.g > 0.18 and color.b < 0.4:
					pixels.set_pixel(x,y,Color("ff78e7") if color.g > 0.65 else Color("d630c9"))
	var canvas = Image.create(36,32,false,Image.FORMAT_RGBA8)
	canvas.blit_rect(pixels,Rect2i(Vector2i.ZERO,pixels.get_size()),Vector2i((36-pixels.get_width())/2,32-pixels.get_height()))
	return _remember(key,canvas)

static func _new_ant(key: String, frame: int, spitter: bool) -> Texture2D:
	var pixels = (load(NEW_ANT % (frame + 1)) as Texture2D).get_image()
	pixels.convert(Image.FORMAT_RGBA8)
	_clean_alpha(pixels)
	if spitter:
		# Cuspidora: os cogumelos laranja das costas viram magenta.
		for y in range(int(pixels.get_height() * 0.45)):
			for x in range(pixels.get_width()):
				var color = pixels.get_pixel(x,y)
				if color.a > 0.5 and color.r > 0.55 and color.g > 0.25 and color.b < 0.45 and color.r > color.g:
					pixels.set_pixel(x,y,Color("ff78e7") if color.g > 0.6 else Color("d630c9"))
	var texture = ImageTexture.create_from_image(pixels)
	cache[key] = texture
	baselines[texture.get_instance_id()] = pixels.get_used_rect().end.y
	scales[texture.get_instance_id()] = NEW_ANT_SCALE
	return texture

static func prayer(frame: int = 0) -> Texture2D:
	return motion("pray",frame)

# Plantas do santuário: invocadoras-planta inspiradas na referência do
# usuário (Sadida, Wakfu) — cabelo/folhagem verde, roupa de folhas, pele
# marrom — mas com desenho próprio, ajoelhadas em oração. Dois modelos:
# 0 = a de cabelo comprido com flor branca; 1 = o robusto de juba de folhas.
const NPC_FILES = ["res://assets/textures/npc_planta_fem.png", "res://assets/textures/npc_planta_masc.png"]

static func plant_npc(variant: int, tint: int = 0) -> Texture2D:
	variant = posmod(variant, NPC_FILES.size())
	tint = posmod(tint, 3)
	var key = "plant_npc_%d_%d" % [variant, tint]
	if cache.has(key):
		return cache[key]
	var loaded = load(NPC_FILES[variant]) as Texture2D
	if loaded == null:
		# Arquivo ainda não importado (ex.: PNG fora do projeto): usa a
		# oração do druida no lugar e avisa, em vez de quebrar o jogo.
		push_error("plant_npc: imagem ausente: " + NPC_FILES[variant])
		return prayer(0)
	var pixels = loaded.get_image()
	_clean_alpha(pixels)
	_tint_leaves(pixels, tint)
	pixels = _outline(pixels)
	return _remember(key, pixels)

# Variedade de folhas no santuário, como na história: 0 = verde original,
# 1 = folhas alaranjadas, 2 = folhas roxas. Só os pixels verdes e saturados
# mudam de matiz; pele marrom, flor branca e contorno preto ficam iguais.
# O laranja é contido (âmbar dourado, saturação limitada) para ficar perto
# das cores reais de folhas de outono, sem virar marrom.
static func _tint_leaves(pixels: Image, tint: int) -> void:
	if tint == 0:
		return
	var target_hue = 0.11 if tint == 1 else 0.78
	for y in range(pixels.get_height()):
		for x in range(pixels.get_width()):
			var c = pixels.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if c.g > c.r and c.g > c.b and c.s > 0.3:
				var sat = c.s
				var val = c.v
				if tint == 1:
					sat = minf(sat, 0.65)
					val = minf(val * 1.15, 1.0)
				pixels.set_pixel(x, y, Color.from_hsv(target_hue, sat, val, c.a))

# Contorno de 1 px nativo ao redor da silhueta, como o do druida e dos
# inimigos: a imagem ganha 1 px de margem em cada lado e os pixels
# transparentes vizinhos ao corpo viram preto. A quantização da paleta
# transforma o preto em 100f29, o "preto" do jogo.
static func _outline(pixels: Image) -> Image:
	var w = pixels.get_width()
	var h = pixels.get_height()
	var expanded = Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	expanded.blit_rect(pixels, Rect2i(0, 0, w, h), Vector2i(1, 1))
	var edge: Array[Vector2i] = []
	for y in range(expanded.get_height()):
		for x in range(expanded.get_width()):
			if expanded.get_pixel(x, y).a >= 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n = Vector2i(x, y) + d
				if n.x >= 0 and n.x < expanded.get_width() and n.y >= 0 and n.y < expanded.get_height() and expanded.get_pixel(n.x, n.y).a >= 0.5:
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		expanded.set_pixel(p.x, p.y, Color.BLACK)
	return expanded

static func _remember(key, pixels: Image, hero: bool = false) -> Texture2D:
	if hero:
		_simplify_hero(pixels)
	else:
		Atlas.simplify(pixels)
	var texture = ImageTexture.create_from_image(pixels)
	cache[key] = texture
	baselines[texture.get_instance_id()] = pixels.get_used_rect().end.y
	return texture

static func _simplify_hero(pixels: Image) -> void:
	if hero_palette.is_empty():
		# Inicializar a paleta compartilhada sem quantizar antes a casca original.
		Atlas.simplify(Image.create(1,1,false,Image.FORMAT_RGBA8))
		hero_palette.assign(Atlas.palette)
		for hex in ["35271f","594334","79604a","a18b69","c4b08a"]:
			hero_palette.append(Color(hex))
	for y in range(pixels.get_height()):
		for x in range(pixels.get_width()):
			var source = pixels.get_pixel(x,y)
			if source.a < 0.5:
				pixels.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var nearest = hero_palette[0]
			var distance = INF
			for candidate in hero_palette:
				var delta = Vector3(source.r-candidate.r,source.g-candidate.g,source.b-candidate.b).length_squared()
				if delta < distance:
					distance = delta
					nearest = candidate
			pixels.set_pixel(x,y,nearest)

static func _clean_alpha(pixels: Image) -> void:
	for y in range(pixels.get_height()):
		for x in range(pixels.get_width()):
			var color = pixels.get_pixel(x,y)
			color.a = 1.0 if color.a >= 0.5 else 0.0
			pixels.set_pixel(x,y,color)

static func foot(texture: Texture2D) -> float:
	return float(baselines.get(texture.get_instance_id(),texture.get_height()))

static func scale_of(texture: Texture2D) -> float:
	return float(scales.get(texture.get_instance_id(),SCALE))

static func offset_y(texture: Texture2D) -> float:
	return (texture.get_height()*0.5-foot(texture))*scale_of(texture)

static func floor_rect(texture: Texture2D, at: Vector2) -> Rect2:
	var s = scale_of(texture)
	return Rect2(at+Vector2(-texture.get_width()*s*0.5,-foot(texture)*s),texture.get_size()*s)
