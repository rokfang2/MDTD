extends Node2D

const Druid = preload("res://scripts/player.gd")
const Guardian = preload("res://scripts/boss.gd")
const Art = preload("res://scripts/art.gd")
const PixelArt = preload("res://scripts/pixel_art.gd")
const AudioCues = preload("res://scripts/audio_cues.gd")
signal entered_arena
signal entered_trail
signal room_exited(exit: Dictionary)
signal checkpoint_activated(at: Vector2)
signal memory_found(id: String, text: String)
signal reward_claimed
signal toast(text: String)
signal sound(name: String)
signal speech(text: String)
signal dash_gained
signal guardian_fallen(x: float)   # chefe vencido numa arena sem recompensa na hora (capítulo 1)
signal calendula_found

var mode = "trail"
# Fase conectável (capítulos em scripts/chapters.gd). A fase 1 usa os valores abaixo;
# outras fases estendem este script e trocam os dados, o chefe e os textos antes de _ready.
var Level = preload("res://scripts/level_data.gd")
const Sanctuary = preload("res://scripts/sanctuary_data.gd")
var boss_script = Guardian
var boss_intro = "CORDYCEPS  ·  o hospedeiro da Rede"
var boss_death_text = "O HOSPEDEIRO CEDE  ·  a Rede perde sua voz"
var boss_pain_cue = "cordyceps_dor"
var memory_prompt = "E  ·  escutar a memória na seiva"
var portal_prompt = "E  ·  entrar no ninho do Cordyceps"
var map_title = "RAÍZES DO REINO  ·  Tab para voltar"
var map_portal_label = "próxima fase"
var boss_dying_prompt = "O MICÉLIO SE DESFAZ"
var boss_silence_text = "O GUARDIÃO SILENCIA  ·  aproxime-se da luz"
# Desenhos de aviso específicos do Cordyceps (marca laranja e barras do pulso) na arena.
var cordyceps_tells = true
var level_region_audio = AudioCues.REGION_AUDIO
var arena_audio = {"music": "cordyceps", "ambience": "ninho", "roar": "cordyceps_rugido", "space": "ninho"}
# Lavanda (flor da audição, parte 3): revela a direção real dos avisos por alguns segundos.
var lavanda = false
# Coroa-de-Cristo (parte 4): R ativa espinhos que refletem o próximo golpe.
var coroa = false
var coroa_cooldown = 0.0
var lavanda_time = 0.0
var lavanda_cooldown = 0.0
var player
var boss
var camera: Camera2D
var clock = 0.0
var shake = 0.0
var enemies: Array = []
var shots: Array = []
# Respingos do cuspe ao acertar (4 quadros de impacto).
var spit_hits: Array = []
var hazards: Array = []
var particles: Array = []
var platforms: Array[Rect2] = []
var sanctuary_npcs: Array = []
var memories: Array[String] = []
var checkpoint = Vector2(130, 490)
var checkpoint_lit = false
# Salas conectadas (fase 1): o mundo carrega uma sala por vez. Fases sem
# salas (parte 3) usam use_rooms = false e o caminho linear antigo.
var room_id = "entrada"
var use_rooms = true
var room: Dictionary = {}
var darkness_veil: ColorRect = null
# Copas (fase 1): impulso da Rede. Sem a Calêndula, o vento empurra o druida para a esquerda
# e, perto demais, a Rede toma o corpo dele e o leva de volta ao buraco.
var rede_strength = 0.0
var rede_controlling = false
var dash_emitted = false
var checkpoint_room = "entrada"
var spawn_point = Vector2.ZERO
# Arena: onde o druida e o chefe começam, e o fundo pintado opcional (recorte 1280x720 de uma cena).
var arena_player_spawn = Vector2(220, 590)
var arena_boss_x = 990.0
var arena_bg = ""
var arena_reward = true        # false: a recompensa não está na arena (a Calêndula fica nas Ruínas)
var corpse_tex: Texture2D = null
var calendula_frames: Array = []
var ninho_corpse_x = -1.0      # Ninho calmo: onde ficou o corpo do Hospedeiro (x da sala)
var arena_bg_region = Rect2()
var has_spawn = false
var spawn_facing = 1.0
var spawn_vy = 0.0            # velocidade vertical de chegada (main passa a da saída)
var exit_grace = 0.0          # após trocar de sala, saídas não disparam por 0,8 s
var transitioning = false
var room_lotus = Vector2.ZERO
var room_has_lotus = false
var reward_ready = false
var reward_position = Vector2(990,590)
var pulse_time = 0.0
var pulse_echo = 0.0      # segundo pulso da Rede (fase II do chefe 1)
var flower = false
var flower_cooldown = 0.0
var prompt = ""
var rng = RandomNumberGenerator.new()
var camera_target = 640.0
# Fator de zoom da câmera (teste): < 1 afasta a câmera e mostra mais mundo, com
# personagens, lótus e plataformas menores na tela. Vale para o santuário e a
# trilha da parte 1; as fases com outra câmera (partes 3 a 5) voltam para 1.0.
var view_zoom = 0.8
var camera_target_y = 360.0
var enemy_art = PixelArt.actor(6)
var branches: Array[Rect2] = []
var prayer_at = Vector2.ZERO
var prayer_elapsed = 0.0
var praying = false
var map_open = false
var lotus_art = PixelArt.actor(7)
# Pontos de salvamento: raios de luz do topo da tela. Orar num raio faz nascer uma
# lótus branca FECHADA; ela só se abre quando o druida renasce ali depois de morrer.
const RAY_ALPHA = 0.6            # raios um pouco transparentes
const LOTUS_FORM_TIME = 0.5      # botão surgindo do chão após a oração
const LOTUS_OPEN_DELAY = 0.45    # pausa antes de abrir, já com o druida de pé no ponto
const LOTUS_OPEN_TIME = 1.2      # abertura dos seis quadros
var lotus_state = "none"         # none | closed | opening | open
var lotus_at = Vector2.ZERO
var lotus_timer = 0.0
var respawn_hold = false         # druida oculto e parado até a lótus chegar ao último quadro
# Recompensa do chefe: uma luz aparece ao derrotá-lo; orar nela faz nascer a lótus dourada.
const GOLDEN_BLOOM_TIME = 1.6    # a lótus dourada fica à mostra antes da tela de vitória
var golden_lotus = false
var golden_timer = 0.0
var reward_claim_pending = false
# Diretor de áudio de Main; nulo em testes que criam o mundo sozinho (tudo abaixo tolera isso).
var audio = null
var memory_emitters: Dictionary = {}
var lotus_emitters: Array = []
# Nascimento no santuário: luz desce, o broto vira lótus dourada, o druida sobe
# de dentro dela e sai; a luz some e a lótus fica aberta, brilhando, para sempre.
const BIRTH_LIGHT_IN = 1.4    # a luz desce sobre o ponto e o broto cresce até virar botão
const BIRTH_OPEN = 1.2        # nove quadros de abertura
const BIRTH_GLOW = 2.6        # druida sobe de dentro da lótus e sai
const BIRTH_CLOSE = 1.4       # a luz some (a lótus continua aberta)
const BIRTH_RISE_START = 0.2  # segundos de brilho antes de o capuz aparecer
const BIRTH_RISE = 1.4        # tempo da subida
const BIRTH_STEP_OUT = 2.0    # quando ele sai da flor e vira o druida jogável
const BIRTH_FRONT_ROW = 44    # linha da lótus (pixel nativo) onde fica o corte do druida, atrás das pétalas da frente
const BIRTH_LOTUS_BASE = 578.0
var birth_t = -1.0
var birth_lotus: Sprite2D
var birth_light: Sprite2D
var birth_druid: Sprite2D     # druida de frente subindo (só a parte acima do quadril)
var birth_front: Sprite2D     # pétalas da frente, por cima do druida
var lotus_mote_t = 0.0   # partículas da lótus depois do nascimento
var birth_frames = {"broto": [], "abre": [], "brilho": [], "frente": []}
const BIRTH_FRAME_COUNT = {"broto": 6, "abre": 9, "brilho": 3, "frente": 3}
const BIRTH_GLOW_ORDER = [0, 1, 2, 1]   # o brilho pulsa e volta
const BIRTH_GLOW_FPS = 3.0              # quadros de brilho por segundo (menor = pulsa mais devagar)
var fly_emitters: Dictionary = {}

# Largura do mundo atual: a sala, na fase 1; o mapa linear, nas outras fases.
func _zoom() -> float:
	return view_zoom if mode == "sanctuary" or mode == "trail" else 1.0

func _sx(x: float) -> float:
	# Santuário: posição em pixels da imagem -> posição no mundo. A imagem é
	# ampliada pelo zoom da câmera para continuar enchendo a tela na altura.
	return x / _zoom()

func _sanctuary_center_y() -> float:
	# Centro da imagem do santuário no mundo: a linha do chão da imagem cai no y do chão.
	return Sanctuary.GROUND.position.y - (Sanctuary.IMG_GROUND_Y - 360.0 + Sanctuary.BACKDROP_LIFT) / _zoom()

## Altura que a pintura da sala cobre no mundo (topo, base), com a mesma conta do terrain.gd.
# Luzes da sala escura: o druida, os cogumelos (pulsando de leve) e a lótus.
func _update_darkness() -> void:
	var cfg: Dictionary = room["dark"]
	var origin = darkness_veil.position
	var lights: Array[Vector4] = []
	lights.append(Vector4(player.position.x - origin.x, player.position.y - 40.0 - origin.y, float(cfg.get("player_radius", 190.0)), 1.0))
	if room_has_lotus:
		lights.append(Vector4(room_lotus.x - origin.x, room_lotus.y - 40.0 - origin.y, 150.0, 0.9))
	var i = 0
	for at in cfg.get("lights", []):
		if lights.size() >= 32:
			break
		var pulse = 0.85 + 0.15 * sin(clock * 1.7 + i * 1.3)
		lights.append(Vector4(at.x - origin.x, at.y - origin.y, float(cfg.get("light_radius", 95.0)) * pulse, 0.8))
		i += 1
	var mat = darkness_veil.material as ShaderMaterial
	var packed: Array[Vector4] = lights.duplicate()
	while packed.size() < 32:
		packed.append(Vector4.ZERO)
	mat.set_shader_parameter("lights", packed)
	mat.set_shader_parameter("count", lights.size())
	mat.set_shader_parameter("darkness", float(cfg.get("darkness", 0.93)))

func _painted_span() -> Vector2:
	var tex = load(String(room["bg"])) as Texture2D
	if tex == null:
		return Vector2(-90, 810)
	var room_width = float(room["width"])
	var fit = maxf((room_width + 1280.0 / _zoom() - 1280.0) / tex.get_width(), 720.0 / _zoom() / tex.get_height())
	var top = float(room["bg_top"]) if room.has("bg_top") else 360.0 - tex.get_height() * fit * 0.5
	return Vector2(top, top + tex.get_height() * fit)

func _cam_x(x: float) -> float:
	var half = 640.0 / _zoom()
	var width = _world_width()
	if width <= half * 2.0:
		return width * 0.5
	return clampf(x, half, width - half)

func _world_width() -> float:
	if mode == "sanctuary":
		return Sanctuary.IMG_WIDTH / _zoom()
	if use_rooms:
		if not room.is_empty():
			return float(room["width"])
		return 1280.0
	return float(Level.WIDTH)

func _room_memories() -> Array:
	if use_rooms:
		if not room.is_empty():
			return room["memories"]
		return []
	return Level.MEMORIES

func _room_has_portal() -> bool:
	return use_rooms and not room.is_empty() and bool(room.get("portal", false))

func all_memories() -> Array:
	if use_rooms:
		return Level.all_memories()
	return Level.MEMORIES

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.seed = 8261
	if mode == "trail":
		var terrain = preload("res://scripts/terrain.gd").new()
		terrain.mode = mode
		terrain.view_zoom = _zoom()
		terrain.Level = Level
		if use_rooms:
			room = Level.room(room_id)
			terrain.room = room
			room_has_lotus = room.get("lotus") != null
			if room_has_lotus:
				room_lotus = room["lotus"]
			platforms.assign(room["ground"])
			# Teto com boca de poço (fungo/nicho): sólido como chão, fora da
			# cadeia de chão — o druida cai por ele vindo da sala de cima.
			for c in room.get("ceiling", []):
				platforms.append(c)
			branches.assign(room["branches"])
			for data in room["enemies"]:
				enemies.append({"x":float(data[0]),"y":float(data[1]),"home":float(data[0]),"base_y":float(data[1]),"hp":24,"t":0.0,"kind":data[2],"state":"patrol","timer":1.0,"direction":-1.0,"flash":0.0,"aim":Vector2.ZERO,"moving":false,"tag":str(data[3]) if data.size() > 3 else ""})
		else:
			for data in Level.ENEMIES:
				enemies.append({"x":float(data[0]),"y":float(data[1]),"home":float(data[0]),"base_y":float(data[1]),"hp":24,"t":0.0,"kind":data[2],"state":"patrol","timer":1.0,"direction":-1.0,"flash":0.0,"aim":Vector2.ZERO,"moving":false,"tag":str(data[3]) if data.size() > 3 else ""})
			platforms = Level.ground()
			branches = Level.branches()
		terrain.z_index = -5
		add_child(terrain)
	elif mode == "sanctuary":
		# Santuário do Lótus: a imagem do santuário como pano de fundo, chão
		# plano, a lótus dourada no centro e as plantas ajoelhadas em volta.
		var backdrop_tex = load(Sanctuary.BACKDROP) as Texture2D
		if backdrop_tex == null:
			push_error("santuario: imagem de fundo ausente: " + Sanctuary.BACKDROP)
		else:
			var backdrop = Sprite2D.new()
			backdrop.texture = backdrop_tex
			# A imagem pode ser maior que a tela (ex.: 1672x941): reduz
			# uniformemente até caber em 1280x720, mantendo o chão alinhado.
			var fit = 720.0 / backdrop_tex.get_height()
			backdrop.scale = Vector2.ONE * fit / _zoom()
			backdrop.position = Vector2(_sx(backdrop_tex.get_width() * fit / 2.0), _sanctuary_center_y())
			backdrop.z_index = -5
			# Teste: imagem já em 1280x720 com o enquadramento final: desenhada 1:1, sem embaçar.
			backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(backdrop)
		# Teste: o chão já faz parte da imagem do santuário; sem faixa de solo por cima.
		platforms = [Rect2(_sx(Sanctuary.GROUND.position.x), Sanctuary.GROUND.position.y, Sanctuary.GROUND.size.x / _zoom(), Sanctuary.GROUND.size.y)]
		# Teste: lótus dourada em pixel art (quadros já ampliados 3x, desenhados 1:1).
		for kind in BIRTH_FRAME_COUNT:
			for i in range(BIRTH_FRAME_COUNT[kind]):
				birth_frames[kind].append(load("res://assets/textures/lotus/dourada_%s_%d.png" % [kind, i]))
		birth_light = Sprite2D.new()
		birth_light.texture = _birth_light_texture()
		birth_light.centered = false
		birth_light.scale = Vector2(2.6, 1.2)
		birth_light.position = Vector2(_sx(Sanctuary.LOTUS_POS.x) - 64 * 2.6, BIRTH_LOTUS_BASE + 20 - 512 * 1.2)
		var glow_mat = CanvasItemMaterial.new()
		glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		birth_light.material = glow_mat
		birth_light.modulate.a = 0.0
		birth_light.z_index = 3
		add_child(birth_light)
		birth_lotus = Sprite2D.new()
		birth_lotus.centered = false
		birth_lotus.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		birth_lotus.z_index = 6
		add_child(birth_lotus)
		birth_druid = Sprite2D.new()
		birth_druid.texture = load("res://assets/textures/lotus/druida_subindo.png")
		birth_druid.centered = false
		birth_druid.region_enabled = true
		birth_druid.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		birth_druid.z_index = 7
		birth_druid.visible = false
		add_child(birth_druid)
		birth_front = Sprite2D.new()
		birth_front.centered = false
		birth_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		birth_front.z_index = 8
		birth_front.visible = false
		add_child(birth_front)
		_show_birth_frame(birth_frames["broto"][0])
		birth_lotus.modulate.a = 0.0
		birth_t = 0.0
		for i in range(Sanctuary.NPCS.size()):
			var data = Sanctuary.NPCS[i]
			# Teste: oradores em pixel (folha de 6); "art" escolhe o desenho, todos virados para a direita na arte.
			var npc_tex = load("res://assets/textures/orador_pixel_%d.png" % int(data.get("art", int(data["variant"]) + 1))) as Texture2D
			var npc = Sprite2D.new()
			npc.texture = npc_tex
			npc.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			# Imagem já no tamanho final (escala 1), reduzida fora do jogo com boa qualidade: sem embaçar.
			var npc_scale = 1.0   # Teste: oradores em pixel já no tamanho final (mesma escala para os seis)
			npc.scale = Vector2.ONE * npc_scale
			npc.position = Vector2(_sx(float(data["x"])), 574 - npc_tex.get_height() * npc_scale / 2.0)
			npc.flip_h = bool(data["flip"])
			npc.z_index = 5
			add_child(npc)
			sanctuary_npcs.append({"x": _sx(float(data["x"])), "line": String(data["line"]), "variant": int(data["variant"])})
	else:
		var terrain = preload("res://scripts/terrain.gd").new()
		terrain.mode = mode
		terrain.view_zoom = _zoom()
		terrain.Level = Level
		terrain.z_index = -5
		if mode == "arena" and arena_bg != "":
			terrain.arena_bg = load(arena_bg) as Texture2D
			terrain.arena_bg_region = arena_bg_region
		add_child(terrain)
		platforms = [Rect2(-50, 590, 1380, 200), Rect2(-60, -500, 60, 1200), Rect2(1280, -500, 60, 1200)]
	# Chão "oneway" (ex.: lajes do Formigueiro): piso para os inimigos, mas atravessável por baixo.
	var thru: Array = room.get("oneway", []) if mode == "trail" else []
	for rect in platforms + branches:
		var ground = StaticBody2D.new()
		var pass_under = rect in branches or rect in thru
		ground.collision_layer = 4 if pass_under else 1
		var shape = CollisionShape2D.new()
		var box = RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.one_way_collision = pass_under
		shape.one_way_collision_margin = 5
		ground.position = rect.get_center()
		ground.add_child(shape)
		add_child(ground)
	# Rampas das salas pintadas: cada trecho [a, b] vira um bloco inclinado até bem abaixo da tela.
	if mode == "trail" and not room.is_empty():
		for seg in room.get("slopes", []):
			var a: Vector2 = seg[0]
			var b: Vector2 = seg[1]
			var bottom = maxf(a.y, b.y) + 400.0
			var slope = StaticBody2D.new()
			slope.collision_layer = 1
			var poly = CollisionPolygon2D.new()
			poly.polygon = PackedVector2Array([a, b, Vector2(b.x, bottom), Vector2(a.x, bottom)])
			slope.add_child(poly)
			add_child(slope)
		# Sólidos de forma livre (ex.: lajes com rampa no Formigueiro): polígonos fechados.
		for pts in room.get("solids", []):
			var solid = StaticBody2D.new()
			solid.collision_layer = 1
			var shape_poly = CollisionPolygon2D.new()
			shape_poly.polygon = PackedVector2Array(pts)
			solid.add_child(shape_poly)
			add_child(solid)
		# Sala escura: um véu por cima de tudo (menos do HUD) com furos de luz.
		if room.has("dark"):
			var veil_rect: Rect2 = room["dark"]["rect"]
			darkness_veil = ColorRect.new()
			darkness_veil.position = veil_rect.position
			darkness_veil.size = veil_rect.size
			darkness_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			darkness_veil.z_index = 20
			var mat = ShaderMaterial.new()
			mat.shader = preload("res://scripts/escuridao.gdshader")
			darkness_veil.material = mat
			add_child(darkness_veil)
	player = Druid.new()
	if mode == "sanctuary":
		player.min_x = _sx(Sanctuary.LAKE_EDGE_X)
	player.z_index = 10
	# Escadas íngremes pintadas (ex.: a escada da entrada das Ruínas) andam como rampa.
	if mode == "trail" and room.has("max_slope"):
		player.floor_max_angle = deg_to_rad(float(room["max_slope"]))
	player.has_fragment = flower
	if mode == "trail":
		# Transição de sala: o druida entra no ponto da saída; senão, no checkpoint.
		# Chegadas verticais mantêm a velocidade da saída (caindo do topo ou
		# subindo da boca do poço) e ganham carência para não redisparar a
		# saída de retorno ao atravessá-la.
		player.position = spawn_point if has_spawn else checkpoint
		player.facing = spawn_facing
		if has_spawn:
			player.velocity = Vector2(0, spawn_vy)
			exit_grace = 0.8
	elif mode == "sanctuary":
		player.position = Vector2(_sx(Sanctuary.SPAWN.x), Sanctuary.SPAWN.y)
		if birth_t >= 0.0:
			respawn_hold = true
			player.enabled = false
	else:
		player.position = arena_player_spawn
		player.facing = signf(arena_boss_x - arena_player_spawn.x)
	if mode == "trail" and checkpoint_lit and (not use_rooms or checkpoint_room == room_id):
		# Renascimento (ou Continuar): a lótus guardada no ponto se abre.
		# Só na sala do checkpoint — noutra sala o ponto não está aqui.
		lotus_state = "opening"
		lotus_at = checkpoint
		lotus_timer = 0.0
		# O druida só surge quando a lótus termina de abrir.
		respawn_hold = true
		player.enabled = false
		player.visible = false
	player.slash.connect(_on_slash)
	player.hurt.connect(func(): shake = 9; sound.emit("druida_dano"))
	player.dashed.connect(func(): sound.emit("dash"))
	player.jumped.connect(func(): sound.emit("pulo"))
	player.attack_started.connect(func(): sound.emit("espinho_brota"))
	player.dash_refused.connect(func(): sound.emit("fome_vazia" if player.dash_hunger and not player.dash_fed else "dash_bloqueado"))
	player.thorned.connect(_on_thorned)
	player.stepped.connect(_on_step)
	player.landed.connect(_on_land)
	add_child(player)
	camera = Camera2D.new()
	camera.position = Vector2(640, 360)
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2.ONE * _zoom()
	add_child(camera)
	camera_target = _cam_x(player.position.x) if mode == "trail" or mode == "sanctuary" else 640.0
	if mode == "sanctuary":
		# A imagem ampliada em volta do chão: a câmera enquadra a imagem inteira.
		camera_target_y = _sanctuary_center_y()
		camera.position.y = camera_target_y
	camera.position.x = camera_target
	if mode == "arena":
		boss = boss_script.new()
		boss.position = Vector2(arena_boss_x, 590)
		boss.player = player
		boss.active = true
		boss.cue.connect(func(message): toast.emit(message))
		boss.attack.connect(_boss_attack)
		boss.defeated.connect(_boss_defeated)
		boss.death_started.connect(_boss_death_started)
		boss.phase_changed.connect(_boss_phase_changed)
		boss.collapse_step.connect(_boss_collapse_step)
		boss.tell_started.connect(_boss_tell)
		add_child(boss)
		toast.emit(boss_intro)
	_setup_audio()

func _setup_audio() -> void:
	if audio == null:
		return
	if mode == "sanctuary":
		# Santuário: música calma da flor, sem trilha de combate nem
		# pistas posicionais da trilha.
		audio.set_music("flor", 1.5)
		return
	audio.configure_level(Level, level_region_audio)
	if mode == "trail":
		if use_rooms:
			audio.room_region = int(room["region"])
			# Memórias são pistas sonoras: um sinal posicional por memória ainda não ouvida (ata 2.3).
			for item in room["memories"]:
				if item.id not in memories:
					memory_emitters[item.id] = audio.make_emitter(self, AudioCues.MEMORY_LOOP.get(item.id, "memoria_seiva"), item.pos + Vector2(0, -30))
			if room_has_lotus:
				lotus_emitters.append(audio.make_emitter(self, "lotus_foco", room_lotus + Vector2(0, -30)))
		else:
			# Memórias são pistas sonoras: um sinal posicional por memória ainda não ouvida (ata 2.3).
			for item in Level.MEMORIES:
				if item.id not in memories:
					memory_emitters[item.id] = audio.make_emitter(self, AudioCues.MEMORY_LOOP.get(item.id, "memoria_seiva"), item.pos + Vector2(0, -30))
			for at in Level.LOTUSES:
				lotus_emitters.append(audio.make_emitter(self, "lotus_foco", at + Vector2(0, -30)))
		_refresh_lotus_audio()
		for i in range(enemies.size()):
			if enemies[i].kind == "fly":
				fly_emitters[i] = audio.make_emitter(self, "mosca_zumbido", Vector2(enemies[i].x, enemies[i].y - 30))
		audio.enter_trail()
	else:
		audio.enter_arena(arena_audio)

func _refresh_lotus_audio() -> void:
	# O foco de luz ativo soa mais presente que os demais.
	if use_rooms:
		if lotus_emitters.is_empty() or not is_instance_valid(lotus_emitters[0]):
			return
		var lit = checkpoint_lit and checkpoint == room_lotus and checkpoint_room == room_id
		lotus_emitters[0].volume_db = float(AudioCues.LOOPS["lotus_foco"]["db"]) + (5.0 if lit else 0.0)
		return
	for i in range(lotus_emitters.size()):
		if is_instance_valid(lotus_emitters[i]):
			var lit = checkpoint_lit and checkpoint == Level.LOTUSES[i]
			lotus_emitters[i].volume_db = float(AudioCues.LOOPS["lotus_foco"]["db"]) + (5.0 if lit else 0.0)

func _on_step() -> void:
	if audio != null:
		audio.footstep()

func _on_land(impact: float) -> void:
	if audio != null:
		audio.land(impact)

func _on_branch() -> bool:
	if not player.is_on_floor():
		return false
	for rect in branches:
		if player.position.x >= rect.position.x and player.position.x <= rect.end.x and absf(player.position.y - rect.position.y) < 6.0:
			return true
	return false

func _danger_level() -> float:
	if not player.enabled:
		return 0.0
	for enemy in enemies:
		if enemy.hp > 0 and enemy.state in ["chase", "tell", "strike"] and absf(enemy.x - player.position.x) < 760 and absf(enemy.y - player.position.y) < 260:
			return 1.0
	return 0.0

func _enemy_audio(enemy: Dictionary, what: String) -> void:
	if audio == null:
		return
	var cue = AudioCues.ENEMY_SOUNDS[enemy.kind][what]
	var at = Vector2(enemy.x, enemy.y - 40)
	if what == "tell":
		audio.telegraph(cue, 0.65, at, -3.0)
	else:
		audio.play(cue, at)

func _physics_process(dt: float) -> void:
	clock += dt
	if Input.is_action_just_pressed("map"):
		map_open = not map_open
		sound.emit("mapa_abrir" if map_open else "mapa_fechar")
	if audio != null:
		audio.set_sensory(player.inverted > 0, player.numb > 0)
	if darkness_veil != null:
		_update_darkness()
	player.visible = not map_open and not respawn_hold
	player.set_physics_process(not map_open)
	if map_open:
		queue_redraw()
		return
	flower_cooldown = maxf(0, flower_cooldown - dt)
	exit_grace = maxf(0, exit_grace - dt)
	lavanda_time = maxf(0, lavanda_time - dt)
	lavanda_cooldown = maxf(0, lavanda_cooldown - dt)
	coroa_cooldown = maxf(0, coroa_cooldown - dt)
	pulse_time = maxf(0,pulse_time-dt)
	if pulse_echo > 0:
		pulse_echo -= dt
		if pulse_echo <= 0 and boss != null and boss.active:
			pulse_time = 0.65
			if player.is_on_floor() and player.invulnerable <= 0:
				player.inverted = 2.0
				sound.emit("controles_invertidos")
			else:
				sound.emit("pulso_evitado")
	_tick_lotus(dt)
	shake = maxf(0, shake - dt * 25)
	var desired_x = _cam_x(player.position.x + player.facing * 65) if mode == "trail" or mode == "sanctuary" else 640.0
	camera_target = lerpf(camera_target, desired_x, 1.0 - exp(-7.0 * dt))
	if mode == "trail":
		# Zona neutra: a câmera acompanha a descida para as galerias sem
		# subir e descer a cada passada ou salto dentro da mesma plataforma.
		var desired_y = clampf(camera_target_y, player.position.y - 210, player.position.y + 180)
		if _zoom() < 1.0:
			# Câmera afastada: o druida fica no terço de baixo da tela e o solo
			# não toma a metade de baixo (mostra mais o fundo da sala).
			desired_y = clampf(camera_target_y, player.position.y - 260, player.position.y - 150)
		desired_y = clampf(desired_y,360,480)
		if bool(room.get("painted", false)):
			# Cena pintada: a câmera segue o druida, mas nunca mostra além da pintura.
			var span = _painted_span()
			desired_y = clampf(camera_target_y, player.position.y - 260, player.position.y - 120)
			desired_y = clampf(desired_y, span.x + 450.0, maxf(span.x + 450.0, span.y - 450.0))
		camera_target_y = lerpf(camera_target_y,desired_y,1.0-exp(-5.0*dt))
	camera.position = Vector2(roundf(camera_target / 2) * 2, roundf(camera_target_y / 2) * 2)
	camera.offset = (Vector2(sin(clock * 101), cos(clock * 87)) * minf(shake, 5)).snapped(Vector2(2, 2))
	prompt = ""
	if player.position.y > 850 and player.enabled:
		player.invulnerable = 0
		player.take_damage(5, player.position)
	if mode == "trail":
		_tick_trail(dt)
	elif mode == "sanctuary":
		_tick_sanctuary(dt)
	else:
		_tick_arena(dt)
	_tick_shots(dt)
	_tick_hazards(dt)
	for p in particles:
		p.pos += p.vel * dt
		p.vel.y += 100 * dt
		p.life -= dt
	particles = particles.filter(func(p): return p.life > 0)
	if Input.is_action_just_pressed("flower") and player.enabled:
		use_flower()
	if InputMap.has_action("lavanda") and Input.is_action_just_pressed("lavanda") and player.enabled:
		use_lavanda()
	if InputMap.has_action("coroa") and Input.is_action_just_pressed("coroa") and player.enabled:
		use_coroa()
	queue_redraw()

func _tick_sanctuary(dt: float) -> void:
	if birth_t >= 0.0:
		_tick_birth(dt)
		return
	if birth_lotus:
		_show_lotus_open()
		_lotus_motes(dt)
	# O lago fecha o lado esquerdo: o druida para na margem.
	player.position.x = clampf(player.position.x, _sx(Sanctuary.LAKE_EDGE_X), _sx(Sanctuary.RIGHT_X))
	if player.position.x <= _sx(Sanctuary.LAKE_EDGE_X) and player.velocity.x < 0:
		player.velocity.x = 0.0   # parou na margem: sem correr contra parede invisível
	if player.position.x < _sx(Sanctuary.LAKE_EDGE_X) + 20 and player.is_on_floor():
		prompt = "E  ·  contemplar as águas"
		if Input.is_action_just_pressed("interact") and player.enabled:
			toast.emit(Sanctuary.LAKE_LINE)
		return
	for npc in sanctuary_npcs:
		if absf(player.position.x - float(npc["x"])) < 70 and player.is_on_floor():
			prompt = "E  ·  ouvir a planta"
			if Input.is_action_just_pressed("interact") and player.enabled:
				toast.emit(String(npc["line"]))
			return
	if player.position.x >= _sx(Sanctuary.EXIT_X):
		prompt = "E  ·  seguir para a trilha"
		if Input.is_action_just_pressed("interact") and player.enabled:
			entered_trail.emit()

func _tick_birth(dt: float) -> void:
	birth_t += dt
	var t = birth_t
	if not respawn_hold:
		player.show_idle_hd()
	var t_open = BIRTH_LIGHT_IN
	var t_glow = t_open + BIRTH_OPEN
	var t_close = t_glow + BIRTH_GLOW
	var opens: Array = birth_frames["abre"]
	# A luz cresce no começo e some enquanto a lótus fecha.
	var light = clampf(t / BIRTH_LIGHT_IN, 0.0, 1.0) if t < t_close else 1.0 - clampf((t - t_close) / BIRTH_CLOSE, 0.0, 1.0)
	birth_light.modulate.a = light * (0.9 + 0.1 * sin(clock * 3.0))
	if t < t_open:
		# O broto aparece e cresce até virar botão enquanto a luz desce.
		var sprouts: Array = birth_frames["broto"]
		var grow = clampf((t - 0.3) / (BIRTH_LIGHT_IN - 0.3), 0.0, 0.999)
		_show_birth_frame(sprouts[int(grow * sprouts.size())])
		birth_lotus.modulate.a = clampf((t - 0.2) / 0.3, 0.0, 1.0)
	elif t < t_glow:
		birth_lotus.modulate.a = 1.0
		_show_birth_frame(opens[mini(opens.size() - 1, int((t - t_open) / BIRTH_OPEN * opens.size()))])
	elif t < t_close:
		var g = t - t_glow
		var k = _show_birth_glow(g)
		var out = g >= BIRTH_STEP_OUT
		# O druida sobe de dentro da flor: mostra só o topo do desenho, cortado atrás das pétalas da frente.
		var rise = clampf((g - BIRTH_RISE_START) / BIRTH_RISE, 0.0, 1.0)
		rise = 1.0 - pow(1.0 - rise, 2.0)
		var w = float(birth_druid.texture.get_width())
		var h = roundf(birth_druid.texture.get_height() * rise / 3.0) * 3.0
		birth_druid.visible = not out and h > 0.0
		birth_druid.region_rect = Rect2(0, 0, w, h)
		birth_druid.position = Vector2(_sx(Sanctuary.LOTUS_POS.x) - roundf(w / 6.0) * 3.0, birth_lotus.position.y + BIRTH_FRONT_ROW * 3 - h)
		birth_front.visible = not out
		birth_front.texture = birth_frames["frente"][k]
		birth_front.position = birth_lotus.position
		if out and respawn_hold:
			# Ele sai da flor: vira o druida jogável, de pé na frente dela.
			respawn_hold = false
			burst(Vector2(_sx(Sanctuary.LOTUS_POS.x), BIRTH_LOTUS_BASE - 60), Color("ffdfa0"), 18)
			sound.emit("lotus_renascimento")
		player.modulate.a = clampf((g - BIRTH_STEP_OUT) / 0.25, 0.0, 1.0)
	elif t < t_close + BIRTH_CLOSE:
		_show_lotus_open()   # a luz some e a lótus para de brilhar: fica só aberta
		_lotus_motes(dt)
		birth_druid.visible = false
		birth_front.visible = false
		player.modulate.a = 1.0
	else:
		birth_light.visible = false
		player.modulate.a = 1.0
		player.enabled = true
		birth_t = -1.0

func _show_lotus_open() -> void:
	# Depois do nascimento: lótus aberta, sem brilho (o brilho chamava atenção demais).
	_show_birth_frame(birth_frames["abre"][birth_frames["abre"].size() - 1])

func _lotus_motes(dt: float) -> void:
	# Partículas douradas subindo devagar da lótus aberta.
	lotus_mote_t += dt
	while lotus_mote_t >= 0.3:
		lotus_mote_t -= 0.3
		var at = Vector2(_sx(Sanctuary.LOTUS_POS.x) + rng.randf_range(-36, 36), BIRTH_LOTUS_BASE - rng.randf_range(20, 50))
		particles.append({"pos": at, "vel": Vector2(rng.randf_range(-12, 12), rng.randf_range(-75, -50)), "life": rng.randf_range(1.0, 1.6), "color": Color("ffdf8a")})

func _show_birth_glow(time: float) -> int:
	# Lótus aberta pulsando; devolve o quadro usado (para as pétalas da frente acompanharem).
	var k = BIRTH_GLOW_ORDER[int(time * BIRTH_GLOW_FPS) % BIRTH_GLOW_ORDER.size()]
	_show_birth_frame(birth_frames["brilho"][k])
	return k

func _show_birth_frame(texture: Texture2D) -> void:
	# Base da flor no chão, centrada no ponto da lótus.
	birth_lotus.texture = texture
	birth_lotus.position = Vector2(_sx(Sanctuary.LOTUS_POS.x) - texture.get_width() / 2.0, BIRTH_LOTUS_BASE - texture.get_height() + 3)

func _birth_light_texture() -> Texture2D:
	# Coluna de luz quente: forte no meio e embaixo, some nas bordas e no alto.
	var image = Image.create(128, 512, false, Image.FORMAT_RGBA8)
	for y in range(512):
		var v = float(y) / 511.0
		for x in range(128):
			var u = absf(float(x) - 63.5) / 63.5
			var a = pow(1.0 - u, 2.2) * (0.25 + 0.75 * v * v) + pow(1.0 - u, 6.0) * 0.35 * v
			image.set_pixel(x, y, Color(1.0, 0.86, 0.55, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)

func _tick_trail(dt: float) -> void:
	player.position.x = clampf(player.position.x, 25, _world_width() - 25)
	_tick_enemies(dt)
	if audio != null:
		audio.update_position(player.position, _on_branch())
		audio.set_danger(_danger_level())
	if _tick_prayer(dt):
		return
	if use_rooms:
		if room.has("rede"):
			_tick_rede(room["rede"], dt)
		if room.has("dash_at") and flower and not player.can_dash and not dash_emitted and player.position.x >= float(room["dash_at"]):
			dash_emitted = true
			dash_gained.emit()
		if room.has("calendula") and not flower and player.position.distance_to(room["calendula"]) < 90:
			prompt = "E  ·  colher a Calêndula"
			if Input.is_action_just_pressed("interact") and player.enabled and player.is_on_floor():
				flower = true
				player.has_fragment = true
				burst(Vector2(room["calendula"]) + Vector2(0, -40), Color("ffb35c"), 30)
				calendula_found.emit()
		if room_has_lotus and player.position.distance_to(room_lotus) < 90 and not respawn_hold:
			prompt = "E  ·  fazer a lótus brotar e salvar"
			if Input.is_action_just_pressed("interact") and player.enabled and player.is_on_floor():
				activate_lotus(room_lotus)
		for item in room["memories"]:
			if item.id not in memories and player.position.distance_to(item.pos) < 70:
				prompt = memory_prompt
				if Input.is_action_just_pressed("interact") and player.enabled:
					memories.append(item.id)
					if memory_emitters.has(item.id):
						audio.remove_emitter(memory_emitters[item.id])
						memory_emitters.erase(item.id)
					memory_found.emit(item.id, item.text)
					sound.emit("memoria_revelada")
		if _room_has_portal() and absf(player.position.x - (_world_width() - 66.0)) < 90:
			prompt = portal_prompt
			if Input.is_action_just_pressed("interact") and player.enabled:
				entered_arena.emit()
		# Saídas da sala: bordas (direita avança, esquerda volta) e zonas
		# (poços para baixo, portas no alto). A borda só dispara com o
		# druida no chão do corredor de saída — nunca no ar, antes da
		# hora. A carência pós-transição impede o retorno imediato quando
		# a chegada atravessa a zona de saída (caindo do topo ou subindo
		# da boca do poço). Poços disparam no FUNDO do shaft, depois de
		# cair ~110px dentro dele — nunca na linha do chão.
		if not transitioning and player.enabled and not respawn_hold and exit_grace <= 0:
			if player.position.x >= _world_width() - 25 and player.is_on_floor():
				for e in room["exits"]:
					if e["trigger"] == "right":
						_exit_room(e)
						return
			elif player.position.x <= 25 and player.is_on_floor():
				for e in room["exits"]:
					if e["trigger"] == "left":
						_exit_room(e)
						return
			for e in room["exits"]:
				if e["trigger"] == "zone" and e["zone"].has_point(player.position):
					_exit_room(e)
					return
				# Porta: só entra apertando E dentro da zona (ex.: a escada da ruína no meio do caminho do Bosque).
				if e["trigger"] == "door" and e["zone"].has_point(player.position):
					prompt = String(e.get("prompt", "E  ·  entrar"))
					if Input.is_action_just_pressed("interact") and player.is_on_floor():
						_exit_room(e)
						return
		return
	for at in Level.LOTUSES:
		if player.position.distance_to(at) < 90 and not respawn_hold:
			prompt = "E  ·  fazer a lótus brotar e salvar"
			if Input.is_action_just_pressed("interact") and player.enabled and player.is_on_floor():
				activate_lotus(at)
	for item in Level.MEMORIES:
		if item.id not in memories and player.position.distance_to(item.pos) < 70:
			prompt = memory_prompt
			if Input.is_action_just_pressed("interact") and player.enabled:
				memories.append(item.id)
				if memory_emitters.has(item.id):
					audio.remove_emitter(memory_emitters[item.id])
					memory_emitters.erase(item.id)
				memory_found.emit(item.id, item.text)
				sound.emit("memoria_revelada")
	if absf(player.position.x - Level.PORTAL_X) < 90:
		prompt = portal_prompt
		if Input.is_action_just_pressed("interact") and player.enabled:
			entered_arena.emit()

func _exit_room(e: Dictionary) -> void:
	transitioning = true
	player.enabled = false
	room_exited.emit({"to": String(e["to"]), "spawn": e["spawn"], "facing": float(e.get("facing", 1.0)), "spawn_vy": float(e.get("spawn_vy", 0.0))})

func _tick_prayer(dt: float) -> bool:
	if not praying:
		return false
	if player.hurt_lock > 0 or not player.enabled or player.position.distance_to(prayer_at) > 105:
		_cancel_prayer()
		if audio != null:
			audio.prayer_end(false)
	else:
		prayer_elapsed += dt
		if audio != null:
			audio.prayer_progress(prayer_elapsed / 1.4)
		prompt = "ORANDO  ·  %d%%" % mini(100,int(prayer_elapsed/1.4*100))
		if prayer_elapsed >= 1.4:
			_cancel_prayer()
			if audio != null:
				audio.prayer_end(true)
			if mode == "arena":
				# A lótus dourada só nasce depois da oração; a vitória espera ela se mostrar.
				reward_ready = false
				golden_lotus = true
				golden_timer = 0.0
				reward_claim_pending = true
				burst(reward_position + Vector2(0,-45), Color("ffd36a"), 22)
			else:
				_complete_lotus(prayer_at)
	return true

func activate_lotus(at: Vector2 = Vector2(700,450)) -> void:
	if praying or not player.enabled or not player.is_on_floor():
		return
	# Salvar não ajoelha: a lótus brota na hora e o progresso é salvo. Só o altar dourado
	# do chefe (arena) mantém a oração.
	if mode != "arena":
		if lotus_state == "opening" and lotus_at == at:
			return
		if audio != null:
			audio.play("lotus_plantar")
		_complete_lotus(at)
		return
	prayer_at = at
	prayer_elapsed = 0
	praying = true
	# Ajoelhar no apoio atual; o checkpoint continua sendo a posição do lótus.
	var toward_lotus = signf(at.x - player.position.x)
	if toward_lotus != 0:
		player.facing = toward_lotus
	player.praying = true
	player.velocity = Vector2.ZERO
	player.attack_pending = false
	player.attack_time = 0
	player.dash_time = 0
	if audio != null:
		audio.prayer_start()

func _cancel_prayer() -> void:
	praying = false
	player.praying = false
	player.jump_buffer = 0
	player.attack_buffer = 0
	player.dash_buffer = 0

func _complete_lotus(at: Vector2) -> void:
	var revisit = checkpoint_lit and checkpoint == at
	checkpoint_lit = true
	checkpoint = at
	player.hp = 5
	# A lótus dourada brota: broto e abertura.
	lotus_state = "opening"
	lotus_at = at
	lotus_timer = 0.0
	checkpoint_activated.emit(checkpoint)
	toast.emit("A LÓTUS BROTOU  ·  progresso salvo")
	sound.emit("lotus_reafirmado" if revisit else "lotus_salvo")
	_refresh_lotus_audio()
	burst(at + Vector2(0,-31), Color("ffdfa0"), 30)

func _tick_lotus(dt: float) -> void:
	if lotus_state == "none":
		return
	lotus_timer += dt
	if lotus_state == "opening" and lotus_timer >= LOTUS_OPEN_DELAY + LOTUS_OPEN_TIME:
		lotus_state = "open"   # último quadro: é agora que o druida aparece
		burst(lotus_at + Vector2(0,-31), Color("ffdfa0"), 14)
		if respawn_hold:
			respawn_hold = false
			player.enabled = true
			player.visible = not map_open
			player.invulnerable = maxf(player.invulnerable, 0.6)

func lotus_frame() -> int:
	# 0 = botão fechado; 5 = aberta. Só avança no estado "opening".
	if lotus_state == "opening":
		var t = clampf((lotus_timer - LOTUS_OPEN_DELAY) / LOTUS_OPEN_TIME, 0.0, 1.0)
		# Durante a abertura mostra só os quadros 0 a 4; o último (5) é o estado "open".
		return mini(PixelArt.LOTUS_FRAMES - 2, int(t * (PixelArt.LOTUS_FRAMES - 1)))
	if lotus_state == "open":
		return PixelArt.LOTUS_FRAMES - 1
	return 0

func _enemy_floor(enemy: Dictionary) -> Rect2:
	for floor_rect in platforms:
		if enemy.home >= floor_rect.position.x and enemy.home < floor_rect.end.x and absf(floor_rect.position.y-enemy.base_y) < 5:
			return floor_rect
	return Rect2(0,enemy.base_y,_world_width(),20)

func _tick_enemies(dt: float) -> void:
	for enemy in enemies:
		if enemy.hp <= 0:
			continue
		enemy.t += dt
		enemy.flash = maxf(0,enemy.flash-dt)
		enemy.timer -= dt
		var before = Vector2(enemy.x,enemy.y)
		var diff = player.position-before
		var flying = enemy.kind == "fly"
		var surface = _enemy_floor(enemy)
		var reachable = flying or (player.position.x >= surface.position.x and player.position.x <= surface.end.x and absf(player.position.y-enemy.base_y) < 85)
		var detected = reachable and absf(diff.x) < 420 and absf(diff.y) < 190 and player.enabled
		var attack_range = 145.0 if flying else (340.0 if enemy.kind == "spitter" else 175.0)
		if enemy.state in ["patrol","chase"]:
			if detected:
				enemy.direction = signf(diff.x) if diff.x != 0 else enemy.direction
				if absf(diff.x) <= attack_range and absf(diff.y) < 100:
					if enemy.timer <= 0:
						enemy.state = "tell"
						enemy.timer = 0.65
						enemy.aim = player.position+Vector2(0,-10 if flying else 0)
						_enemy_audio(enemy, "tell")
				else:
					enemy.state = "chase"
					if flying:
						var next = before.move_toward(player.position+Vector2(0,-18),dt*150)
						enemy.x = next.x
						enemy.y = next.y
					else:
						enemy.x = move_toward(enemy.x,player.position.x,dt*115)
			else:
				enemy.state = "patrol"
				var destination = enemy.home+sin(enemy.t*1.2)*48
				enemy.direction = signf(destination-enemy.x) if absf(destination-enemy.x)>1 else enemy.direction
				enemy.x = move_toward(enemy.x,destination,dt*50)
				if flying:
					enemy.y = move_toward(enemy.y,enemy.base_y-18+sin(enemy.t*3)*9,dt*70)
		elif enemy.state == "tell" and enemy.timer <= 0:
			enemy.state = "strike"
			enemy.timer = 0.3
			_enemy_audio(enemy, "strike")
			if enemy.kind == "spitter":
				shots.append({"pos":Vector2(enemy.x+enemy.direction*95,enemy.y-46),"vel":Vector2(enemy.direction*240,0),"life":2.4,"radius":10.0})
		elif enemy.state == "strike":
			if flying:
				var next = before.move_toward(enemy.aim,dt*390)
				enemy.x = next.x
				enemy.y = next.y
			elif enemy.kind != "spitter":
				enemy.x += enemy.direction*340*dt
			if enemy.timer <= 0:
				enemy.state = "recover"
				enemy.timer = 1.1
		elif enemy.state == "recover":
			if flying:
				enemy.y = move_toward(enemy.y,enemy.base_y-42,dt*45)
			if enemy.timer <= 0:
				enemy.state = "patrol"
				enemy.timer = 0.65
		if not flying:
			enemy.x = clampf(enemy.x,surface.position.x+40,surface.end.x-40)
			enemy.y = surface.position.y
		enemy.moving = before.distance_to(Vector2(enemy.x,enemy.y)) > 0.2
		var body = Vector2(enemy.x,enemy.y-40)
		var player_body = player.position+Vector2(0,-38)
		if absf(player_body.x-body.x)<64 and absf(player_body.y-body.y)<46:
			player.take_damage(1,body)
	for i in fly_emitters.keys():
		# Testes podem esvaziar a lista de inimigos: o zumbido sem dono é descartado.
		if i >= enemies.size() or enemies[i].hp <= 0:
			if audio != null:
				audio.remove_emitter(fly_emitters[i])
			fly_emitters.erase(i)
		elif is_instance_valid(fly_emitters[i]):
			fly_emitters[i].position = Vector2(enemies[i].x, enemies[i].y - 30)

func _tick_arena(dt: float) -> void:
	if audio != null:
		audio.set_danger(1.0 if boss.phase == 2 and boss.state not in ["dying", "defeated"] else 0.0)
	if golden_lotus:
		golden_timer += dt
		if reward_claim_pending and golden_timer >= GOLDEN_BLOOM_TIME:
			reward_claim_pending = false
			reward_claimed.emit()
	if _tick_prayer(dt):
		return
	if _boss_touches_player():
		player.take_damage(1, boss.position)
	if boss.state == "dying":
		prompt = boss_dying_prompt
	if reward_ready and player.position.distance_to(reward_position) < 140:
		prompt = "E  ·  orar, acolher o fragmento e salvar"
		if Input.is_action_just_pressed("interact") and player.enabled:
			activate_lotus(reward_position)

func _on_slash(origin: Vector2, direction: float) -> void:
	sound.emit("ataque_espinho")
	for i in range(enemies.size()):
		var enemy = enemies[i]
		var diff = Vector2(enemy.x, enemy.y - 28) - origin
		# Ponta160px mais6px de tolerância ao centro dos inimigos pequenos.
		if enemy.hp > 0 and absf(diff.y) < 65 and diff.x * direction > 0 and diff.x * direction < Druid.SLASH_REACH + 6:
			enemy.hp -= 12
			enemy.flash = 0.14
			enemy.state = "recover"
			enemy.timer = 0.65
			burst(Vector2(enemy.x, enemy.y - 30), Color("b6c4f9"), 10)
			sound.emit("golpe_acerta")
			_on_hit_landed()
			if audio != null:
				audio.play("formiga_morte" if enemy.hp <= 0 else "formiga_dano", Vector2(enemy.x, enemy.y - 40))
				if enemy.hp <= 0 and fly_emitters.has(i):
					audio.remove_emitter(fly_emitters[i])
					fly_emitters.erase(i)
	if boss != null and boss.active:
		_slash_boss(origin, direction)

## Golpe no chefe. Fases com chefe de outra forma (ex.: duas irmãs) sobrescrevem.
func _slash_boss(origin: Vector2, direction: float) -> void:
	if boss.has_method("body_rect"):
		# Chefe grande: o golpe acerta se o alcance da lâmina toca o corpo.
		var body: Rect2 = boss.body_rect()
		var reach = Rect2(origin.x - (Druid.SLASH_REACH if direction < 0 else 0.0), origin.y - 70, Druid.SLASH_REACH, 140)
		if reach.intersects(body):
			boss.receive_hit(12)
			burst(origin + Vector2(direction * 70, 0), Color("e0ffc0"), 12)
			sound.emit("golpe_pesado")
			if boss.hp > 0 and int(boss.hp / 12.0) % 3 == 0:
				sound.emit(boss_pain_cue)
			shake = 3
			_on_hit_landed()
		return
	var diff = boss.position + Vector2(0, -70) - origin
	# A silhueta larga do guardião projeta76px além do centro do alvo.
	if absf(diff.y) < 110 and diff.x * direction > 0 and diff.x * direction < Druid.SLASH_REACH + 76:
		boss.receive_hit(12)
		burst(origin + Vector2(direction * 70, 0), Color("e0ffc0"), 12)
		sound.emit("golpe_pesado")
		if boss.hp > 0 and int(boss.hp / 12.0) % 3 == 0:
			sound.emit(boss_pain_cue)
		shake = 3
		_on_hit_landed()

## Todo acerto (inimigo ou chefe) sacia a fome do dash, quando ela está ativa.
func _on_hit_landed() -> void:
	if player.dash_hunger and not player.dash_fed:
		player.feed_dash()
		sound.emit("fome_saciada")

## Contato com o corpo do chefe. Fases com chefe de outra forma sobrescrevem.
func _boss_touches_player() -> bool:
	if boss.has_method("body_rect"):
		return boss.active and boss.state != "phase_shift" and boss.body_rect().grow(-20).has_point(player.position + Vector2(0, -38))
	return boss.active and boss.state != "phase_shift" and player.position.distance_to(boss.position + Vector2(0, -50)) < 80

func _boss_attack(kind: String, target: Vector2, phase: int) -> void:
	if not player.enabled:
		return
	match kind:
		"roots":
			hazards.append({"x": clampf(target.x, 80, 1170), "delay": 0.08, "life": 0.5, "width": 85.0, "hit": false})
			if phase == 2:
				# Fileira de raízes: brotam do chefe até além do druida, uma atrás da outra.
				var row_side = signf(target.x - boss.position.x)
				if row_side == 0:
					row_side = 1
				for k in range(5):
					var x = boss.position.x + row_side * (190 + k * 150)
					if x > 60 and x < 1220:
						hazards.append({"x": x, "delay": 0.35 + k * 0.2, "life": 0.45, "width": 60.0, "hit": false})
		"spores":
			var count = 3 if phase == 1 else 5
			var side = signf(target.x-boss.position.x)
			if side == 0:
				side = 1 if boss.sprite.flip_h else -1
			var start = boss.position + (Vector2(side*40,-200) if boss.has_method("body_rect") else Vector2(side*95,-110))
			if phase == 2 and boss.has_method("body_rect"):
				# Chuva de esporos: caem do teto em volta do druida.
				for k in range(4):
					var rx = clampf(target.x + (k - 1.5) * 140 + randf_range(-30, 30), 40, 1240)
					shots.append({"pos": Vector2(rx, -40 - k * 70), "vel": Vector2(0, 300), "life": 4.0, "radius": 12.0})
			for i in range(count):
				var direction = (target + Vector2(0,-35)-start).normalized().rotated((i-(count-1)*0.5)*0.13)
				shots.append({"pos": start, "vel": direction * (235 + phase * 25), "life": 5.5, "radius": 12.0})
		"invert":
			pulse_time = 0.65
			if player.is_on_floor() and player.invulnerable <= 0:
				player.inverted = 1.2 if phase == 1 else 1.6
				# Sem texto: a inversão já aparece na linha de status do HUD.
				sound.emit("controles_invertidos")
			else:
				# Sem "pulso evitado": a recuperação do chefe já é visível.
				sound.emit("pulso_evitado")
			hazards.append({"x": clampf(target.x, 80, 1170), "delay": 0.7, "life": 0.38, "width": 100.0, "hit": false})
			if phase == 2 and boss.has_method("body_rect"):
				pulse_echo = 0.55   # pulso duplo: a Rede bate de novo logo depois
		"bite":
			# Mordida de perto: só pega quem ficou colado na frente do Hospedeiro.
			if absf(player.position.x - target.x) < 130 and player.position.y > target.y - 170 and player.invulnerable <= 0:
				player.take_damage(1, boss.position)
			shake = 3
		"quake":
			# Pouso do salto: ondas de raízes dos dois lados (pule).
			shake = 6
			for side in [-1, 1]:
				for k in range(2):
					var x = target.x + side * (150 + k * 160)
					if x > 40 and x < 1240:
						hazards.append({"x": x, "delay": 0.05 + k * 0.2, "life": 0.4, "width": 70.0, "hit": false})
	sound.emit(AudioCues.BOSS_STRIKES.get(kind, "fase_dois"))

func _boss_tell(pattern: int, duration: float) -> void:
	if audio != null:
		audio.telegraph(AudioCues.BOSS_TELLS[pattern], duration)

func _tick_shots(dt: float) -> void:
	for shot in shots:
		shot.pos += shot.vel * dt
		shot.life -= dt
		if player.enabled and shot.pos.distance_to(player.position + Vector2(0, -40)) < 31 and player.invulnerable <= 0:
			player.take_damage(1, shot.pos)
			player.numb = 1.7
			shot.life = 0
			spit_hits.append({"pos": shot.pos, "t": 0.0, "dir": signf(shot.vel.x)})
			sound.emit("esporo_impacto")
			sound.emit("dormencia_inicio")
			# Sem texto: a dormência já aparece na linha de status do HUD.
	for hit in spit_hits:
		hit.t += dt
	spit_hits = spit_hits.filter(func(h): return h.t < 0.32)
	shots = shots.filter(func(s): return s.life > 0 and s.pos.x > -60 and s.pos.x < (_world_width() + 60 if mode == "trail" else 1340))

func _tick_hazards(dt: float) -> void:
	for hazard in hazards:
		if hazard.delay > 0:
			hazard.delay -= dt
			continue
		hazard.life -= dt
		if player.enabled and not hazard.hit and absf(player.position.x - hazard.x) < hazard.width and player.position.y > 520 and player.invulnerable <= 0:
			player.take_damage(1, Vector2(hazard.x, 590))
			hazard.hit = true
	hazards = hazards.filter(func(h): return h.life > 0)

func use_flower() -> bool:
	if not flower or flower_cooldown > 0:
		return false
	player.numb = 0
	flower_cooldown = 6.0
	burst(player.position + Vector2(0, -40), Color("ffc875"), 24)
	sound.emit("calendula_cura")
	toast.emit("CALÊNDULA  ·  o tato desperta")
	return true

func use_lavanda() -> bool:
	if not lavanda or lavanda_cooldown > 0:
		return false
	lavanda_time = 5.0
	lavanda_cooldown = 12.0
	burst(player.position + Vector2(0, -40), Color("b9a2ff"), 24)
	sound.emit("lavanda_revela")
	toast.emit("LAVANDA  ·  o som não engana por 5 s")
	return true

func use_coroa() -> bool:
	if not coroa or coroa_cooldown > 0:
		return false
	player.thorns = 4.0
	coroa_cooldown = 14.0
	burst(player.position + Vector2(0, -40), Color("e8506a"), 24)
	sound.emit("coroa_ativa")
	return true

## Espinhos refletem o golpe: fere o inimigo mais próximo da origem ou o chefe.
func _on_thorned(source: Vector2) -> void:
	sound.emit("coroa_reflete")
	shake = 4
	for k in range(10):
		var angle = k * TAU / 10
		particles.append({"pos": player.position + Vector2(0, -40), "vel": Vector2(cos(angle), sin(angle)) * 260, "life": 0.4, "color": Color("e8506a")})
	if boss != null and boss.active:
		_reflect_to_boss(source)
		return
	var best = -1
	for i in range(enemies.size()):
		if enemies[i].hp > 0 and Vector2(enemies[i].x, enemies[i].y - 30).distance_to(source) < 220:
			if best < 0 or Vector2(enemies[i].x, enemies[i].y).distance_to(source) < Vector2(enemies[best].x, enemies[best].y).distance_to(source):
				best = i
	if best >= 0:
		enemies[best].hp -= 24
		enemies[best].flash = 0.2
		burst(Vector2(enemies[best].x, enemies[best].y - 30), Color("e8506a"), 12)

func _reflect_to_boss(_source: Vector2) -> void:
	boss.receive_hit(12)
	burst(boss.position + Vector2(0, -80), Color("e8506a"), 14)

## Posição do eco de um aviso. Uma fase pode mentir sobre a direção (Claviceps): o eco vai
## para o lado espelhado em torno da câmera. O bus Telegraph não usa isto para mentir.
## Com a Lavanda ativa, a posição volta a ser a real.
func tell_audio_position(true_position: Vector2, lying: bool) -> Vector2:
	if not lying or lavanda_time > 0:
		return true_position
	return Vector2(2.0 * camera.position.x - true_position.x, true_position.y)

func _boss_death_started() -> void:
	shots.clear()
	hazards.clear()
	pulse_time = 0
	player.numb = 0
	player.inverted = 0
	# Let the lotus grow beside the remains, keeping the authored collapse
	# visible rather than covering it with the reward artwork.
	var side = signf(player.position.x-boss.position.x)
	if side == 0:
		side = -1
	# O corpo do Hospedeiro é largo: a recompensa fica fora dele.
	var gap = 330.0 if boss.has_method("body_rect") else 260.0
	var reward_x = clampf(boss.position.x+side*gap,140,1140)
	if absf(reward_x-boss.position.x) < gap - 40:
		reward_x = clampf(boss.position.x-side*gap,140,1140)
	reward_position = Vector2(reward_x,590)
	shake = 5
	toast.emit(boss_death_text)
	if audio != null:
		audio.boss_dying()

func _boss_phase_changed() -> void:
	shots.clear()
	hazards.clear()
	pulse_time = 0
	shake = 4
	burst(boss.position+Vector2(0,-120),Color("ffb82b"),16)
	sound.emit("fase_dois")

func _boss_collapse_step(frame: int) -> void:
	if frame in [2,3,4]:
		sound.emit("colapso_estalo")
		burst(boss.position+Vector2(0,-12),Color("996044"),12 if frame == 3 else 6)
		shake = 4 if frame == 3 else 2
	if frame == 5:
		burst(boss.position+Vector2(0,-65),Color("31e5f3"),12)

func _boss_defeated() -> void:
	player.hp = 5
	if not arena_reward:
		toast.emit(boss_silence_text)
		if audio != null:
			audio.boss_defeated()
		guardian_fallen.emit(boss.position.x)
		return
	reward_ready = true
	burst(reward_position+Vector2(0,-65),Color("ffc677"),24)
	toast.emit(boss_silence_text)
	if audio != null:
		audio.boss_defeated()

func burst(at: Vector2, color: Color, amount: int) -> void:
	for i in range(amount):
		particles.append({"pos": at, "vel": Vector2(rng.randf_range(-150, 150), rng.randf_range(-210, 20)), "life": rng.randf_range(0.3, 1), "color": color})

func _tick_rede(rede: Dictionary, dt: float) -> void:
	if flower:
		# Com a Calêndula o druida sente o próprio corpo: os fios só passam, fracos.
		player.wind = 0.0
		rede_strength = lerpf(rede_strength, 0.18, 1.0 - exp(-2.0 * dt))
		queue_redraw()
		return
	var from = float(rede["wind_from"])
	var turn = float(rede["turn_at"])
	if rede_controlling:
		player.wind = -140.0
		rede_strength = lerpf(rede_strength, 1.0, 1.0 - exp(-4.0 * dt))
	else:
		var depth = clampf((player.position.x - from) / (turn - from), 0.0, 1.0)
		player.wind = -270.0 * depth
		rede_strength = lerpf(rede_strength, 0.25 + 0.75 * depth, 1.0 - exp(-4.0 * dt))
		if player.position.x >= turn and player.enabled:
			rede_controlling = true
			player.controlled = true
			player.controlled_axis = -1.0
			player.dash_time = 0.0
			speech.emit(String(rede["text"]))
			sound.emit("dormencia_inicio")
	queue_redraw()

# Fios ciano e violeta da Rede correndo para a esquerda pela tela (o vento das copas).
func _draw_rede() -> void:
	if rede_strength < 0.02:
		return
	var half = Vector2(640, 360) / _zoom()
	var view = Rect2(camera.position - half, half * 2)
	var count = int(10 + 34 * rede_strength)
	for i in range(count):
		var seed_y = fmod(float(i) * 97.31, 1.0)
		var speed = 520.0 + fmod(float(i) * 53.7, 380.0)
		var length = 60.0 + fmod(float(i) * 31.3, 140.0)
		var y = view.position.y + 60 + fmod(float(i) * 173.9, view.size.y - 120) + sin(clock * 2.0 + i) * 10.0
		var x = view.end.x - fmod(clock * speed + float(i) * 211.0, view.size.x + length)
		var color = Color("58d7dd") if i % 3 != 0 else Color("b48cff")
		color.a = 0.25 + 0.5 * rede_strength * (0.6 + 0.4 * seed_y)
		var p = Vector2(x, y).snapped(Vector2(4, 4))
		draw_rect(Rect2(p, Vector2(length, 4).snapped(Vector2(4, 4))), color)
		draw_rect(Rect2(p + Vector2(-8, 0), Vector2(8, 4)), Color(color.r, color.g, color.b, color.a * 1.4))

func _draw() -> void:
	if mode == "trail":
		if room.has("rede"):
			_draw_rede()
		_draw_save_lights()
		for memory in _room_memories():
			if memory.id not in memories:
				_draw_memory(memory)
		for enemy in enemies:
			if enemy.hp > 0:
				_draw_enemy(enemy)
		# A passagem se abre dentro do território, sem ataque fora da arena.
		if _room_has_portal() or not use_rooms:
			var portal_at = Vector2(_world_width() - 66.0, 506.0) if use_rooms else Vector2(Level.PORTAL_X, Level.PORTAL_Y)
			for i in range(8):
				var p = portal_at + Vector2(0, -42) + Vector2(cos(i * PI / 7 + PI), sin(i * PI / 7 + PI)) * 52
				draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(8, 12)), Color("58d7dd"))
	elif mode == "sanctuary":
		# Luz dourada da saída, à direita. (A joia acesa sobre a lótus saiu: a lótus só solta partículas.)
		for i in range(6):
			var p = Vector2(_sx(Sanctuary.EXIT_X), 590 - 42) + Vector2(cos(i * PI / 5 + PI), sin(i * PI / 5 + PI)) * 40
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(8, 12)), Color("ffd36a"))
	else:
		if cordyceps_tells and pulse_time > 0:
			var reach = (1.0-pulse_time/0.65)*1350
			for side in [-1,1]:
				var x = clampf(boss.position.x+side*reach,0,1280)
				draw_rect(Rect2(Vector2(x,574).snapped(Vector2(4,4)),Vector2(12,16)),Color("d630c9"))
		if cordyceps_tells and boss != null and boss.state == "tell" and boss.pattern == 2:
			for x in range(20,1260,40):
				draw_rect(Rect2(x,582,16,4),Color("d630c9"))
		if cordyceps_tells and boss != null and boss.state == "tell" and boss.pattern == 0:
			_draw_warning(boss.target.x, 85, 0.4)
		for hazard in hazards:
			if hazard.delay > 0:
				_draw_warning(hazard.x, hazard.width, 0.6)
			else:
				for i in range(9):
					var x = roundf((hazard.x - hazard.width + i * hazard.width / 4) / 4) * 4
					var height = 60 + (i % 3) * 12
					for step in range(5):
						draw_rect(Rect2(x - 8 + step * 2, 590 - height + step * height / 5, 8 + step * 4, height / 5 + 4), Color("e9a263").darkened(step * 0.09))
		if reward_ready or golden_lotus:
			_draw_reward_light()
		if golden_lotus:
			_draw_golden_lotus()
	for shot in shots:
		var spit = PixelArt.enemy_frame("cuspe", "voo", int(clock * 12.0) % 4)
		if spit != null:
			var head = shot.pos.snapped(Vector2(2, 2))
			draw_set_transform(head, 0, Vector2(-1 if shot.vel.x > 0 else 1, 1))
			draw_texture_rect(spit, Rect2(Vector2(-spit.get_height() * 0.5, -spit.get_height() * 0.5), spit.get_size()), false)
			draw_set_transform(Vector2.ZERO)
			continue
		var at = shot.pos.snapped(Vector2(4, 4))
		draw_rect(Rect2(at + Vector2(-12, -8), Vector2(24, 16)), Color("1c255f"))
		draw_rect(Rect2(at + Vector2(-8, -12), Vector2(16, 24)), Color("1c255f"))
		draw_rect(Rect2(at + Vector2(-8, -8), Vector2(16, 16)), Color("39d8ee"))
		draw_rect(Rect2(at + Vector2(-4, -4), Vector2(8, 8)), Color("d6fff5"))
	for hit in spit_hits:
		var splash = PixelArt.enemy_frame("cuspe", "impacto", mini(3, int(hit.t / 0.08)))
		if splash != null:
			draw_set_transform(hit.pos.snapped(Vector2(2, 2)), 0, Vector2(-1 if hit.dir > 0 else 1, 1))
			draw_texture_rect(splash, Rect2(-splash.get_size() * 0.5, splash.get_size()), false)
			draw_set_transform(Vector2.ZERO)
	for p in particles:
		var color = p.color
		color.a = clampf(p.life, 0, 1)
		draw_rect(Rect2(p.pos.snapped(Vector2(4, 4)), Vector2(4, 4)), color)
	for i in range(ceili(_world_width()/144.0) if mode == "trail" else 45):
		var w = int(_world_width()) if mode == "trail" else 1280
		var pos = Vector2(fposmod(i * 137.0 + sin(clock * 0.3 + i) * 30, w), fposmod(i * 71.0 - clock * (5 + i % 4), 590))
		draw_rect(Rect2(pos.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(0.7, 1, 0.8, 0.18 + sin(clock + i) * 0.15))

	if mode == "trail" and use_rooms:
		_draw_room_items()
	_draw_level_extras()
	if mode == "trail" and map_open:
		_draw_map()

## Ninho calmo: o corpo do Hospedeiro. Ruínas: a Calêndula, logo depois da saída do Ninho.
func _draw_room_items() -> void:
	if room_id == "ninho" and ninho_corpse_x >= 0:
		# Guardado na cena: uma textura só local é liberada antes do desenho e sai como quadrado branco.
		if corpse_tex == null:
			corpse_tex = load("res://assets/chefe/morte_5.png") as Texture2D
		var corpse = corpse_tex
		var k = 0.87890625   # a cena da sala é desenhada a 0,879 do tamanho da arena
		var size = corpse.get_size() * k
		draw_texture_rect(corpse, Rect2(Vector2(ninho_corpse_x - (318 - 165) * k, 628 - 322 * k), size), false)
	if room.has("calendula") and not flower:
		var at: Vector2 = room["calendula"]
		var ray = PixelArt.light_ray(1)
		draw_texture_rect(ray, PixelArt.light_ray_rect(1, at), false, Color(1.0, 0.8, 0.45, 0.45 + sin(clock * 1.6) * 0.06))
		# A Calêndula (MDTD/art/flowers/calendula_sprites): 6 quadros dela parada, brilhando.
		if calendula_frames.is_empty():
			for i in range(6):
				calendula_frames.append(load("res://assets/textures/calendula/calendula_%d.png" % i))
		var tex: Texture2D = calendula_frames[int(clock * 6.0) % calendula_frames.size()]
		var size2 = tex.get_size()
		draw_texture_rect(tex, Rect2(Vector2(roundf(at.x - size2.x / 2.0), at.y - size2.y + 4), size2), false)
		for i in range(5):
			var p = at + Vector2(sin(clock + i * 2) * 34, -30 - fposmod(clock * 14 + i * 19, 70))
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1.0, 0.7, 0.3))

## Ganchos para fases que estendem este script.
func _draw_level_extras() -> void:
	pass

func _draw_memory(memory: Dictionary) -> void:
	var p = memory.pos + Vector2(0, -30 + sin(clock * 3) * 5)
	_draw_pixel_gem(p, Color("ffe4a4"))

func _draw_enemy(enemy: Dictionary) -> void:
	if _draw_enemy_sheet(enemy):
		return
	var frame = int(enemy.t*(12 if enemy.kind == "fly" else 9))%4 if enemy.moving or enemy.kind == "fly" else 0
	var texture = PixelArt.insect(enemy.kind == "fly",frame,enemy.kind == "spitter")
	var at = Vector2(enemy.x,enemy.y).snapped(Vector2(2,2))
	draw_set_transform(at,0,Vector2(-1 if enemy.direction > 0 else 1,1))
	draw_texture_rect(texture,PixelArt.floor_rect(texture,Vector2.ZERO),false,Color("fff4cd") if enemy.flash > 0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if enemy.state == "tell":
		_draw_pixel_gem(at+Vector2(0,-144),Color("ffbd72"))

# Inimigo com folha nova: andar/voar em ciclo de 6; o aviso ("tell") e o golpe usam a linha de ataque.
func _draw_enemy_sheet(enemy: Dictionary) -> bool:
	var sheet = String(PixelArt.ENEMY_SHEETS.get(enemy.kind, ""))
	if sheet == "":
		return false
	var move = "voar" if enemy.kind == "fly" else "andar"
	var base = PixelArt.enemy_frame(sheet, move, 0)
	if base == null:
		return false
	var anim = move
	var frame = int(enemy.t * 10.0) % 6 if enemy.moving or enemy.kind == "fly" else 0
	if enemy.state == "tell":
		anim = "ataque"
		frame = int(clampf((0.65 - enemy.timer) / 0.65, 0.0, 0.999) * 3.0)
	elif enemy.state == "strike":
		anim = "ataque"
		frame = 3 + int(clampf((0.3 - enemy.timer) / 0.3, 0.0, 0.999) * 2.0)
	elif enemy.state == "recover" and enemy.timer > 0.85:
		anim = "ataque"
		frame = 5
	var texture = PixelArt.enemy_frame(sheet, anim, frame)
	if texture == null:
		texture = base
	var at = Vector2(enemy.x, enemy.y).snapped(Vector2(2, 2))
	# Âncora: a traseira (borda direita do quadro) fica fixa, assim o golpe e o cuspe crescem para a frente.
	var rect = Rect2(Vector2(base.get_width() * 0.5 - texture.get_width(), -texture.get_height()), texture.get_size())
	draw_set_transform(at, 0, Vector2(-1 if enemy.direction > 0 else 1, 1))
	draw_texture_rect(texture, rect, false, Color("fff4cd") if enemy.flash > 0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	return true

func _draw_map() -> void:
	var left = camera.position.x - 580
	var top = camera.position.y - 260
	draw_rect(Rect2(left,top,1160,420),Color("120a28"))
	draw_string(ThemeDB.fallback_font,Vector2(left+20,top+27),map_title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("f4e8ca"))
	if use_rooms:
		var visible = _map_rooms()
		# Centraliza o desenho das salas no painel.
		var bounds = Rect2(Level.room(visible[0])["map_rect"])
		for id in visible:
			bounds = bounds.merge(Rect2(Level.room(id)["map_rect"]))
		var origin = Vector2(left + 580 - bounds.get_center().x, top + 60 - bounds.position.y)
		# Conexões entre salas (uma linha por par).
		var drawn: Array = []
		for r in Level.ROOMS:
			if String(r["id"]) not in visible:
				continue
			for e in r["exits"]:
				if String(e["to"]).begins_with("@"):
					continue
				var pair = [String(r["id"]), String(e["to"])]
				pair.sort()
				var key = pair[0] + "|" + pair[1]
				if key in drawn:
					continue
				drawn.append(key)
				draw_line(_map_room_center(origin, String(r["id"])), _map_room_center(origin, String(e["to"])), Color("6aab22"), 3)
		for r in Level.ROOMS:
			if String(r["id"]) not in visible:
				continue
			var box = _map_room_box(origin, String(r["id"]))
			var here = String(r["id"]) == room_id
			draw_rect(box, Color("1d2f1d") if here else Color("14202a"))
			draw_rect(box, Color("6aab22") if here else Color("35234f"), false, 2)
			draw_string(ThemeDB.fallback_font, box.position + Vector2(6,16), String(r["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 10, 11, Color("bac5bd"))
			for m in r["memories"]:
				if String(m["id"]) not in memories:
					_draw_map_marker(_map_room_point(origin, String(r["id"]), m["pos"]), Color("ff78e7"), 4)
			if r["lotus"] != null:
				_draw_map_marker(_map_room_point(origin, String(r["id"]), r["lotus"]), Color("ffeab0"), 5)
			# Saída que leva à próxima fase (o poço das Ruínas): marcador branco no lugar dela.
			for e in r["exits"]:
				if String(e["to"]) == "@proxima_fase":
					_draw_map_marker(_map_room_point(origin, String(r["id"]), Rect2(e["zone"]).get_center()), Color("f4e8ca"), 6)
			if bool(r.get("portal", false)):
				_draw_map_marker(_map_room_point(origin, String(r["id"]), Vector2(float(r["width"]) - 66.0, 506.0)), Color("f4e8ca"), 6)
		_draw_map_marker(_map_room_point(origin, room_id, player.position), Color("24d9e2"), 6)
	else:
		var sx = 1120.0/Level.WIDTH
		for region in Level.REGIONS:
			var x = left+20+region.start*sx
			draw_line(Vector2(x,top+60),Vector2(x,top+350),Color("35234f"),2)
			draw_string(ThemeDB.fallback_font,Vector2(x+3,top+51),region.name,HORIZONTAL_ALIGNMENT_LEFT,maxf(30,(region.end-region.start)*sx-8),12,Color("bac5bd"))
		for rect in platforms + branches:
			var start = Vector2(clampf(rect.position.x,0,Level.WIDTH),rect.position.y)
			var end = clampf(rect.end.x,0,Level.WIDTH)
			draw_rect(Rect2(map_point(start),Vector2(maxf(2,(end-start.x)*sx),4)),Color("6aab22") if rect in platforms else Color("a9e326"))
		for memory in Level.MEMORIES:
			if memory.id not in memories:
				_draw_map_marker(map_point(memory.pos),Color("ff78e7"),4)
		for at in Level.LOTUSES:
			_draw_map_marker(map_point(at),Color("ffeab0"),5)
		_draw_map_marker(map_point(Vector2(Level.PORTAL_X,Level.PORTAL_Y)),Color("f4e8ca"),6)
		_draw_map_marker(map_point(player.position),Color("24d9e2"),6)
	draw_string(ThemeDB.fallback_font,Vector2(left+20,top+389),"CIANO  você     DOURADO  luz de oração     ROSA  memória     BRANCO  " + map_portal_label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("bac5bd"))

## Salas do mapa: só as que se alcançam a partir da primeira (as antigas, fora do caminho, somem).
func _map_rooms() -> Array:
	var seen: Array = [String(Level.ROOMS[0]["id"])]
	var i = 0
	while i < seen.size():
		for e in Level.room(seen[i])["exits"]:
			var to = String(e["to"])
			if not to.begins_with("@") and to not in seen:
				seen.append(to)
		i += 1
	return seen

func _map_room_box(origin: Vector2, id: String) -> Rect2:
	var r = Level.room(id)
	return Rect2(origin + Vector2(r["map_rect"].position), r["map_rect"].size)

func _map_room_center(origin: Vector2, id: String) -> Vector2:
	return _map_room_box(origin, id).get_center()

func _map_room_point(origin: Vector2, id: String, at: Vector2) -> Vector2:
	var r = Level.room(id)
	var box = _map_room_box(origin, id)
	return box.position + Vector2(clampf(at.x, 0, float(r["width"])) / float(r["width"]) * box.size.x, clampf(at.y, 0, 720) / 720.0 * box.size.y)

func map_point(at: Vector2) -> Vector2:
	if use_rooms:
		return _map_room_point(Vector2(camera.position.x - 560, camera.position.y - 200), room_id, at)
	return Vector2(camera.position.x-560+clampf(at.x,0,Level.WIDTH)*1120.0/Level.WIDTH,camera.position.y-186+clampf(at.y,0,720)*0.36)

func _draw_map_marker(at: Vector2, color: Color, radius: int) -> void:
	draw_rect(Rect2(at-Vector2.ONE*(radius+2),Vector2.ONE*(radius+2)*2),Color("120a28"))
	draw_rect(Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2),color)

func _draw_pixel_gem(at: Vector2, color: Color) -> void:
	var center = at.snapped(Vector2(4, 4))
	for row in range(-3, 4):
		var half = (3 - absi(row)) * 4 + 4
		draw_rect(Rect2(center + Vector2(-half, row * 4), Vector2(half * 2, 4)), color.darkened(maxf(0, row) * 0.12))
	draw_rect(Rect2(center + Vector2(-4, -8), Vector2(4, 8)), Color("fff4cd"))

func _draw_warning(x: float, width: float, alpha: float) -> void:
	draw_rect(Rect2(x - width, 581, width * 2, 9), Color(1, 0.6, 0.3, alpha + sin(clock * 18) * 0.15))
	for i in range(5):
		draw_line(Vector2(x - width + i * width / 2, 572), Vector2(x - width + i * width / 2 + 8, 560), Color("ffbd72"), 2)

func _draw_save_lights() -> void:
	if use_rooms:
		if room_has_lotus:
			var at = room_lotus
			var here = lotus_state != "none" and lotus_at == at
			var alpha = RAY_ALPHA + sin(clock * 1.6) * 0.05 + (0.06 if here else 0.0)
			if praying and prayer_at == at:
				# A luz se intensifica enquanto o druida reza.
				alpha += 0.22 * clampf(prayer_elapsed / 1.4, 0.0, 1.0)
			var ray = PixelArt.light_ray(0)
			draw_texture_rect(ray, PixelArt.light_ray_rect(0, at), false, Color(1, 1, 1, clampf(alpha, 0.0, 0.9)))
			# Fagulhas sobem dentro do raio.
			for k in range(4):
				var p = at + Vector2(sin(clock * 0.9 + k * 1.9) * 34, -14 - fposmod(clock * 16 + k * 37, 150))
				draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1.0, 0.91, 0.65, 0.55))
		if lotus_state != "none":
			_draw_white_lotus()
		return
	for i in range(Level.LOTUSES.size()):
		var at = Level.LOTUSES[i]
		var here = lotus_state != "none" and lotus_at == at
		var alpha = RAY_ALPHA + sin(clock * 1.6 + i * 1.7) * 0.05 + (0.06 if here else 0.0)
		if praying and prayer_at == at:
			# A luz se intensifica enquanto o druida reza.
			alpha += 0.22 * clampf(prayer_elapsed / 1.4, 0.0, 1.0)
		var ray = PixelArt.light_ray(i % PixelArt.RAY_FILES.size())
		draw_texture_rect(ray, PixelArt.light_ray_rect(i % PixelArt.RAY_FILES.size(), at), false, Color(1, 1, 1, clampf(alpha, 0.0, 0.9)))
		# Fagulhas sobem dentro do raio.
		for k in range(4):
			var p = at + Vector2(sin(clock * 0.9 + i * 2.3 + k * 1.9) * 34, -14 - fposmod(clock * 16 + k * 37 + i * 11, 150))
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1.0, 0.91, 0.65, 0.55))
	if lotus_state != "none":
		_draw_white_lotus()

func _draw_reward_light() -> void:
	# Mesma luz dos pontos de oração, num tom dourado, caindo sobre o altar do chefe.
	var alpha = RAY_ALPHA + 0.08 + sin(clock * 1.6) * 0.05
	if praying and prayer_at == reward_position:
		alpha += 0.22 * clampf(prayer_elapsed / 1.4, 0.0, 1.0)
	draw_texture_rect(PixelArt.light_ray(1), PixelArt.light_ray_rect(1, reward_position), false, Color(1.0, 0.95, 0.76, clampf(alpha, 0.0, 0.9)))
	for k in range(5):
		var p = reward_position + Vector2(sin(clock * 0.9 + k * 1.9) * 34, -14 - fposmod(clock * 16 + k * 37, 150))
		draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1.0, 0.82, 0.4, 0.6))

func _draw_golden_lotus() -> void:
	var grow = clampf(golden_timer / 0.5, 0.0, 1.0)
	var texture = PixelArt.golden_lotus()
	draw_texture_rect(texture, PixelArt.floor_rect(texture, reward_position + Vector2(0, (1.0 - grow) * 12.0)), false, Color(1, 1, 1, grow))
	for i in range(6):
		var p = reward_position + Vector2(sin(clock + i * 2) * 40, -32 - fposmod(clock * 14 + i * 19, 64))
		draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1.0, 0.85, 0.42, grow))

func _golden_frames(kind: String) -> Array:
	# Mesmos quadros da lótus dourada do santuário (já ampliados 3x), carregados sob demanda.
	if birth_frames[kind].is_empty():
		for i in range(BIRTH_FRAME_COUNT[kind]):
			birth_frames[kind].append(load("res://assets/textures/lotus/dourada_%s_%d.png" % [kind, i]))
	return birth_frames[kind]

func _draw_white_lotus() -> void:
	# Ponto de salvar: a lótus DOURADA brota (broto -> abertura) e fica aberta.
	var sprouts = _golden_frames("broto")
	var opens = _golden_frames("abre")
	var texture: Texture2D = opens[opens.size() - 1]
	var tint = Color.WHITE
	if lotus_state == "closed":
		texture = sprouts[sprouts.size() - 1]
	elif lotus_state == "opening":
		if lotus_timer < LOTUS_OPEN_DELAY:
			var grow = clampf(lotus_timer / LOTUS_OPEN_DELAY, 0.0, 0.999)
			texture = sprouts[int(grow * sprouts.size())]
			tint.a = clampf(lotus_timer / 0.15, 0.0, 1.0)
		else:
			var k = clampf((lotus_timer - LOTUS_OPEN_DELAY) / LOTUS_OPEN_TIME, 0.0, 0.999)
			texture = opens[int(k * opens.size())]
	var size = texture.get_size()
	draw_texture_rect(texture, Rect2(Vector2(lotus_at.x - size.x / 2.0, lotus_at.y - size.y + 3), size), false, tint)
	if lotus_state == "open":
		for i in range(5):
			var p = lotus_at + Vector2(sin(clock + i * 2) * 38, -32 - fposmod(clock * 14 + i * 19, 58))
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1.0, 0.85, 0.42))

func _draw_lotus(at: Vector2, lit: bool) -> void:
	draw_texture_rect(lotus_art, PixelArt.floor_rect(lotus_art, at), false, Color.WHITE if lit else Color("d7d6c4"))
	if lit:
		for i in range(5):
			var p = at + Vector2(sin(clock + i * 2) * 38, -32 - fposmod(clock * 14 + i * 19, 58))
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color("ffe8a6"))

func _draw_mushroom(at: Vector2, time: float) -> void:
	# Os pés ficam ancorados; não flutuar o corpo inteiro sobre a superfície.
	draw_texture_rect(enemy_art, PixelArt.floor_rect(enemy_art, at.snapped(Vector2(4, 4))), false)
