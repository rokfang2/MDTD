extends Node2D

var Level = preload("res://scripts/level_data.gd")
const Atlas = preload("res://scripts/style_atlas.gd")
const EnvironmentArt = preload("res://scripts/style_environment.gd")
var mode = "trail"
var view_zoom = 1.0   # o fundo cobre a área maior quando a câmera se afasta
var room: Dictionary = {}
var root_art: Texture2D
var stone_art: Texture2D
var branch_art: Texture2D
var branch_variants: Dictionary = {}
var branch_sources: Array[Image] = []
# Arena com fundo pintado (ex.: a câmara do Ninho): recorte 1280x720 desenhado 1:1, chão já na imagem.
var arena_bg: Texture2D = null
var arena_bg_region = Rect2()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	var platforms = preload("res://assets/style_a_terrain_candidate_v4.png").get_image()
	var pixels = platforms.get_region(Rect2i(74,938,988,132))
	pixels.resize(128,16,Image.INTERPOLATE_NEAREST)
	Atlas.simplify(pixels)
	root_art = ImageTexture.create_from_image(pixels)
	# Each source is a finished silhouette, not a seamless tile. Preserve its
	# ends and root tips instead of cutting rectangular repeat regions from it.
	for region in [Rect2i(74,134,444,157), Rect2i(74,343,856,154), Rect2i(74,559,1084,125), Rect2i(34,755,1387,117)]:
		branch_sources.append(platforms.get_region(region))
	branch_art = _branch_texture(400)
	# Salas de ruínas usam plataforma de pedra em vez de galho de raiz.
	# O PNG ainda pode não estar no projeto (o usuário sobe depois do push):
	# sem ele, o desenho volta para a raiz sem quebrar o jogo.
	if mode == "trail" and not room.is_empty() and String(room.get("platform_style", "root")) == "stone":
		var stone_tex = load("res://assets/textures/platform_stone.png") as Texture2D
		if stone_tex == null:
			push_error("sala: plataforma de pedra ausente: res://assets/textures/platform_stone.png — usando raiz")
		else:
			var stone_pixels = stone_tex.get_image()
			stone_pixels.resize(128,16,Image.INTERPOLATE_NEAREST)
			Atlas.simplify(stone_pixels)
			stone_art = ImageTexture.create_from_image(stone_pixels)
	if _painted():
		pass   # cena pintada: chão e plataformas já estão na imagem de fundo
	elif _kit() != "":
		# Sala com kit de peças novo: ele desenha chão, solo e plataformas.
		var kit_node = preload("res://scripts/kit_terreno.gd").new()
		kit_node.room = room
		kit_node.kit_name = _kit()
		kit_node.view_zoom = view_zoom
		kit_node.z_index = -1
		add_child(kit_node)
	else:
		var soil = preload("res://scripts/soil_layer.gd").new()
		soil.mode = mode
		soil.Level = Level
		soil.room = room
		soil.z_index = -1
		add_child(soil)
	# No santuário o fundo é a imagem própria (ver world.gd): não desenha
	# o fundo da trilha por cima dela, só o chão e o solo.
	if mode != "sanctuary":
		var room_width = float(room["width"]) if mode == "trail" and not room.is_empty() else 1280.0
		var room_bg: Texture2D = null
		if mode == "trail" and not room.is_empty() and String(room.get("bg", "")) != "":
			room_bg = load(String(room["bg"])) as Texture2D
			if room_bg == null:
				push_error("sala: fundo ausente: " + String(room["bg"]) + " — usando fundo gerado")
		if arena_bg != null:
			var scene = Sprite2D.new()
			scene.texture = arena_bg
			scene.centered = false
			scene.region_enabled = true
			scene.region_rect = arena_bg_region
			scene.z_index = -2
			scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(scene)
		elif room_bg != null:
			# O fundo da sala cobre a tela inteira, centrado na sala.
			var backdrop = Sprite2D.new()
			backdrop.texture = room_bg
			var fit = maxf((room_width + 1280.0 / view_zoom - 1280.0) / room_bg.get_width(), 720.0 / view_zoom / room_bg.get_height())
			backdrop.scale = Vector2.ONE * fit
			backdrop.position = Vector2(room_width * 0.5, 360)
			if room.has("bg_top"):
				# Cena pintada mais alta que a tela: a sala diz onde fica o topo da imagem.
				backdrop.position.y = float(room["bg_top"]) + room_bg.get_height() * fit * 0.5
			backdrop.z_index = -2
			backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(backdrop)
		else:
			var background = Sprite2D.new()
			background.texture = EnvironmentArt.background_world()
			background.centered = false
			background.scale = Vector2.ONE*4
			background.region_enabled = true
			background.region_rect = Rect2(0,0,room_width/4.0,240)
			background.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
			background.z_index = -2
			add_child(background)

func _kit() -> String:
	return String(room.get("kit", "")) if mode == "trail" and not room.is_empty() else ""

func _painted() -> bool:
	return (mode == "trail" and not room.is_empty() and bool(room.get("painted", false))) or arena_bg != null

func _draw() -> void:
	if root_art == null or _kit() != "" or _painted():
		return
	var ground: Array[Rect2] = []
	if mode == "trail" and not room.is_empty():
		ground.assign(room["ground"])
	else:
		ground.append(Rect2(-50,590,1380,260))
	var joined: Array[Rect2] = []
	for rect in ground:
		if not joined.is_empty() and is_equal_approx(joined.back().end.x,rect.position.x) and is_equal_approx(joined.back().position.y,rect.position.y):
			var previous: Rect2 = joined.pop_back()
			joined.append(Rect2(previous.position,Vector2(previous.size.x+rect.size.x,maxf(previous.size.y,rect.size.y))))
		else:
			joined.append(rect)
	for rect in joined:
		_draw_root(rect,16)
	# Teto com boca de poço (fungo/nicho): desenha como solo, sem o
	# preenchimento de solo profundo — só a faixa rochosa do teto.
	if mode == "trail" and not room.is_empty():
		for rect in room.get("ceiling", []):
			_draw_root(rect,16)
	if mode == "trail":
		for rect in _joined_branches():
			_draw_branch(rect)

func _joined_branches() -> Array[Rect2]:
	# Drawing only: Level remains the sole owner of collision geometry.
	# The gallery's overlapping supports form one continuous organic surface.
	var joined: Array[Rect2] = []
	if room.is_empty():
		return joined
	for rect in room["branches"]:
		var combined = rect
		var i = 0
		while i < joined.size():
			var previous = joined[i]
			if is_equal_approx(previous.position.y,combined.position.y) and previous.end.x >= combined.position.x and combined.end.x >= previous.position.x:
				var left = minf(previous.position.x,combined.position.x)
				var right = maxf(previous.end.x,combined.end.x)
				combined = Rect2(left,combined.position.y,right-left,maxf(previous.size.y,combined.size.y))
				joined.remove_at(i)
				i = 0
			else:
				i += 1
		joined.append(combined)
	return joined

func _branch_texture(width: float) -> Texture2D:
	var native_width = ceili(width/4.0)
	if not branch_variants.has(native_width):
		var source_index = 0 if width <= 260 else (1 if width <= 480 else 2)
		# The canopy's710px route uses the broader, less densely rooted piece;
		# compressing the long fringe here made its hanging roots look finer.
		if width > 720:
			source_index = 3
		var pixels = branch_sources[source_index].duplicate()
		pixels.resize(native_width,16,Image.INTERPOLATE_NEAREST)
		Atlas.simplify(pixels)
		# One transparent row protects the full tip even at the texture boundary.
		var padded = Image.create(native_width,17,false,Image.FORMAT_RGBA8)
		padded.blit_rect(pixels,Rect2i(0,0,native_width,16),Vector2i.ZERO)
		branch_variants[native_width] = ImageTexture.create_from_image(padded)
	return branch_variants[native_width]

func _draw_branch(rect: Rect2) -> void:
	# Wider routes have authored wider silhouettes with more root motifs.
	# Preserve the whole artwork, with no source slicing or overlapping ends.
	var texture = _branch_texture(rect.size.x)
	var x = rect.position.x + floorf((rect.size.x-texture.get_width()*4)/2)
	# Row1 is the solid moss surface; row0 contains decorative tufts. Align
	# that surface to the collider so its highlight no longer floats above it.
	draw_texture_rect(texture,Rect2(Vector2(x,rect.position.y-4),texture.get_size()*4),false)
	draw_rect(Rect2(rect.position+Vector2(4,0),Vector2(rect.size.x-8,4)),Color("79c91c"))

func _draw_root(rect: Rect2, native_depth: int) -> void:
	# Sem deformação UV ou escala fracionária: cada texel ocupa 4x4.
	# O topo desenhado começa exatamente na superfície de colisão.
	# Keep one world-aligned phase across steps, with mirrored authored ends.
	# Every source row remains visible; no horizontal cut through root tips.
	# At native15/35 the source's dangling roots have already ended; native8
	# would bisect the first root. Keep the entire end motif on each side.
	var cap_width = 60.0
	var center = Rect2(rect.position+Vector2(cap_width,-4),Vector2(rect.size.x-cap_width*2,native_depth*4))
	if stone_art != null:
		# Plataforma de pedra: o mesmo desenho, com a faixa de pedra
		# (topo de musgo) no centro e nas pontas.
		draw_texture_rect_region(stone_art,center,Rect2((rect.position.x+cap_width)/4.0,0,center.size.x/4.0,native_depth),Color.WHITE,false,false)
		draw_texture_rect_region(stone_art,Rect2(rect.position+Vector2(0,-4),Vector2(cap_width,64)),Rect2(0,0,15,16))
		draw_texture_rect_region(stone_art,Rect2(Vector2(rect.end.x-cap_width,rect.position.y-4),Vector2(cap_width,64)),Rect2(113,0,15,16))
	else:
		draw_texture_rect_region(root_art,center,Rect2((rect.position.x+cap_width)/4.0,0,center.size.x/4.0,native_depth),Color.WHITE,false,false)
		# The strip has no natural side endings. Borrow the complete outer ends
		# of the matching authored short platform, retaining every source row.
		var caps = _branch_texture(200)
		draw_texture_rect_region(caps,Rect2(rect.position+Vector2(0,-4),Vector2(cap_width,68)),Rect2(0,0,15,17))
		draw_texture_rect_region(caps,Rect2(Vector2(rect.end.x-cap_width,rect.position.y-4),Vector2(cap_width,68)),Rect2(35,0,15,17))
	draw_rect(Rect2(rect.position+Vector2(4,0),Vector2(rect.size.x-8,4)),Color("79c91c"))
