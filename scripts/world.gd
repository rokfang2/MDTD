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
var map_portal_label = "ninho"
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
var checkpoint_room = "entrada"
var spawn_point = Vector2.ZERO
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
var flower = false
var flower_cooldown = 0.0
var prompt = ""
var rng = RandomNumberGenerator.new()
var camera_target = 640.0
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
var birth_frames = {"broto": [], "abre": [], "brilho": [], "frente": []}
const BIRTH_FRAME_COUNT = {"broto": 6, "abre": 9, "brilho": 3, "frente": 3}
const BIRTH_GLOW_ORDER = [0, 1, 2, 1]   # o brilho pulsa e volta
const BIRTH_GLOW_FPS = 3.0              # quadros de brilho por segundo (menor = pulsa mais devagar)
var fly_emitters: Dictionary = {}

# Largura do mundo atual: a sala, na fase 1; o mapa linear, nas outras fases.
func _world_width() -> float:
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
			var fit = minf(1280.0 / backdrop_tex.get_width(), 720.0 / backdrop_tex.get_height())
			backdrop.scale = Vector2.ONE * fit
			backdrop.position = Vector2(640, 360 - Sanctuary.BACKDROP_LIFT)
			backdrop.z_index = -5
			# Teste: imagem já em 1280x720 com o enquadramento final: desenhada 1:1, sem embaçar.
			backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(backdrop)
		# Teste: o chão já faz parte da imagem do santuário; sem faixa de solo por cima.
		platforms = [Sanctuary.GROUND]
		# Teste: lótus dourada em pixel art (quadros já ampliados 3x, desenhados 1:1).
		for kind in BIRTH_FRAME_COUNT:
			for i in range(BIRTH_FRAME_COUNT[kind]):
				birth_frames[kind].append(load("res://assets/textures/lotus/dourada_%s_%d.png" % [kind, i]))
		birth_light = Sprite2D.new()
		birth_light.texture = _birth_light_texture()
		birth_light.centered = false
		birth_light.scale = Vector2(2.6, 1.2)
		birth_light.position = Vector2(Sanctuary.LOTUS_POS.x - 64 * 2.6, BIRTH_LOTUS_BASE + 20 - 512 * 1.2)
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
			npc.position = Vector2(float(data["x"]), 574 - npc_tex.get_height() * npc_scale / 2.0)
			npc.flip_h = bool(data["flip"])
			npc.z_index = 5
			add_child(npc)
			sanctuary_npcs.append({"x": float(data["x"]), "line": String(data["line"]), "variant": int(data["variant"])})
	else:
		var terrain = preload("res://scripts/terrain.gd").new()
		terrain.mode = mode
		terrain.Level = Level
		terrain.z_index = -5
		add_child(terrain)
		platforms = [Rect2(-50, 590, 1380, 200), Rect2(-60, -500, 60, 1200), Rect2(1280, -500, 60, 1200)]
	for rect in platforms + branches:
		var ground = StaticBody2D.new()
		ground.collision_layer = 4 if rect in branches else 1
		var shape = CollisionShape2D.new()
		var box = RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.one_way_collision = rect in branches
		shape.one_way_collision_margin = 5
		ground.position = rect.get_center()
		ground.add_child(shape)
		add_child(ground)
	player = Druid.new()
	if mode == "sanctuary":
		player.min_x = Sanctuary.LAKE_EDGE_X
	player.z_index = 10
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
		player.position = Sanctuary.SPAWN
		if birth_t >= 0.0:
			respawn_hold = true
			player.enabled = false
	else:
		player.position = Vector2(220, 590)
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
	add_child(camera)
	camera_target = clampf(player.position.x, 640, _world_width() - 640) if mode == "trail" else 640.0
	camera.position.x = camera_target
	if mode == "arena":
		boss = boss_script.new()
		boss.position = Vector2(990, 590)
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
	_tick_lotus(dt)
	shake = maxf(0, shake - dt * 25)
	var desired_x = clampf(player.position.x + player.facing * 65, 640, _world_width() - 640) if mode == "trail" else 640.0
	camera_target = lerpf(camera_target, desired_x, 1.0 - exp(-7.0 * dt))
	if mode == "trail":
		# Zona neutra: a câmera acompanha a descida para as galerias sem
		# subir e descer a cada passada ou salto dentro da mesma plataforma.
		var desired_y = clampf(camera_target_y, player.position.y - 210, player.position.y + 180)
		desired_y = clampf(desired_y,360,480)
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
		_show_birth_glow(clock)   # depois do nascimento a lótus fica aberta, brilhando
	# O lago fecha o lado esquerdo: o druida para na margem.
	player.position.x = clampf(player.position.x, Sanctuary.LAKE_EDGE_X, 1255)
	if player.position.x <= Sanctuary.LAKE_EDGE_X and player.velocity.x < 0:
		player.velocity.x = 0.0   # parou na margem: sem correr contra parede invisível
	if player.position.x < Sanctuary.LAKE_EDGE_X + 20 and player.is_on_floor():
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
	if player.position.x >= Sanctuary.EXIT_X:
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
		birth_druid.position = Vector2(Sanctuary.LOTUS_POS.x - roundf(w / 6.0) * 3.0, birth_lotus.position.y + BIRTH_FRONT_ROW * 3 - h)
		birth_front.visible = not out
		birth_front.texture = birth_frames["frente"][k]
		birth_front.position = birth_lotus.position
		if out and respawn_hold:
			# Ele sai da flor: vira o druida jogável, de pé na frente dela.
			respawn_hold = false
			burst(Vector2(Sanctuary.LOTUS_POS.x, BIRTH_LOTUS_BASE - 60), Color("ffdfa0"), 18)
			sound.emit("lotus_renascimento")
		player.modulate.a = clampf((g - BIRTH_STEP_OUT) / 0.25, 0.0, 1.0)
	elif t < t_close + BIRTH_CLOSE:
		_show_birth_glow(t)
		birth_druid.visible = false
		birth_front.visible = false
		player.modulate.a = 1.0
	else:
		birth_light.visible = false
		player.modulate.a = 1.0
		player.enabled = true
		birth_t = -1.0

func _show_birth_glow(time: float) -> int:
	# Lótus aberta pulsando; devolve o quadro usado (para as pétalas da frente acompanharem).
	var k = BIRTH_GLOW_ORDER[int(time * BIRTH_GLOW_FPS) % BIRTH_GLOW_ORDER.size()]
	_show_birth_frame(birth_frames["brilho"][k])
	return k

func _show_birth_frame(texture: Texture2D) -> void:
	# Base da flor no chão, centrada no ponto da lótus.
	birth_lotus.texture = texture
	birth_lotus.position = Vector2(Sanctuary.LOTUS_POS.x - texture.get_width() / 2.0, BIRTH_LOTUS_BASE - texture.get_height() + 3)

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
		if room_has_lotus and player.position.distance_to(room_lotus) < 90 and not respawn_hold:
			prompt = "E  ·  ajoelhar na luz, orar e salvar"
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
		return
	for at in Level.LOTUSES:
		if player.position.distance_to(at) < 90 and not respawn_hold:
			prompt = "E  ·  ajoelhar na luz, orar e salvar"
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
	lotus_state = "closed"   # orar sempre deixa a lótus branca fechada, mesmo ao reafirmar
	lotus_at = at
	lotus_timer = 0.0
	checkpoint_activated.emit(checkpoint)
	toast.emit("ORAÇÃO CONCLUÍDA  ·  progresso salvo")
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
				shots.append({"pos":Vector2(enemy.x+enemy.direction*50,enemy.y-40),"vel":Vector2(enemy.direction*240,0),"life":2.4,"radius":10.0})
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
	return boss.active and boss.state != "phase_shift" and player.position.distance_to(boss.position + Vector2(0, -50)) < 80

func _boss_attack(kind: String, target: Vector2, phase: int) -> void:
	if not player.enabled:
		return
	match kind:
		"roots":
			hazards.append({"x": clampf(target.x, 80, 1170), "delay": 0.08, "life": 0.5, "width": 85.0, "hit": false})
			if phase == 2:
				hazards.append({"x": clampf(target.x - 180, 80, 1170), "delay": 0.55, "life": 0.5, "width": 65.0, "hit": false})
		"spores":
			var count = 3 if phase == 1 else 5
			var side = signf(target.x-boss.position.x)
			if side == 0:
				side = 1 if boss.sprite.flip_h else -1
			var start = boss.position + Vector2(side*95,-110)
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
			sound.emit("esporo_impacto")
			sound.emit("dormencia_inicio")
			# Sem texto: a dormência já aparece na linha de status do HUD.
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
	var reward_x = clampf(boss.position.x+side*260,140,1140)
	if absf(reward_x-boss.position.x) < 220:
		reward_x = clampf(boss.position.x-side*260,140,1140)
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
	reward_ready = true
	burst(reward_position+Vector2(0,-65),Color("ffc677"),24)
	toast.emit(boss_silence_text)
	if audio != null:
		audio.boss_defeated()

func burst(at: Vector2, color: Color, amount: int) -> void:
	for i in range(amount):
		particles.append({"pos": at, "vel": Vector2(rng.randf_range(-150, 150), rng.randf_range(-210, 20)), "life": rng.randf_range(0.3, 1), "color": color})

func _draw() -> void:
	if mode == "trail":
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
		# Luz dourada da saída, à direita, e brilho sobre a lótus do nascimento.
		for i in range(6):
			var p = Vector2(Sanctuary.EXIT_X, 590 - 42) + Vector2(cos(i * PI / 5 + PI), sin(i * PI / 5 + PI)) * 40
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(8, 12)), Color("ffd36a"))
		_draw_pixel_gem(Sanctuary.LOTUS_POS + Vector2(0, -60), Color("ffeab0"))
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
		var at = shot.pos.snapped(Vector2(4, 4))
		draw_rect(Rect2(at + Vector2(-12, -8), Vector2(24, 16)), Color("1c255f"))
		draw_rect(Rect2(at + Vector2(-8, -12), Vector2(16, 24)), Color("1c255f"))
		draw_rect(Rect2(at + Vector2(-8, -8), Vector2(16, 16)), Color("39d8ee"))
		draw_rect(Rect2(at + Vector2(-4, -4), Vector2(8, 8)), Color("d6fff5"))
	for p in particles:
		var color = p.color
		color.a = clampf(p.life, 0, 1)
		draw_rect(Rect2(p.pos.snapped(Vector2(4, 4)), Vector2(4, 4)), color)
	for i in range(ceili(_world_width()/144.0) if mode == "trail" else 45):
		var w = int(_world_width()) if mode == "trail" else 1280
		var pos = Vector2(fposmod(i * 137.0 + sin(clock * 0.3 + i) * 30, w), fposmod(i * 71.0 - clock * (5 + i % 4), 590))
		draw_rect(Rect2(pos.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(0.7, 1, 0.8, 0.18 + sin(clock + i) * 0.15))

	_draw_level_extras()
	if mode == "trail" and map_open:
		_draw_map()

## Ganchos para fases que estendem este script.
func _draw_level_extras() -> void:
	pass

func _draw_memory(memory: Dictionary) -> void:
	var p = memory.pos + Vector2(0, -30 + sin(clock * 3) * 5)
	_draw_pixel_gem(p, Color("ffe4a4"))

func _draw_enemy(enemy: Dictionary) -> void:
	var frame = int(enemy.t*(12 if enemy.kind == "fly" else 9))%4 if enemy.moving or enemy.kind == "fly" else 0
	var texture = PixelArt.insect(enemy.kind == "fly",frame,enemy.kind == "spitter")
	var at = Vector2(enemy.x,enemy.y).snapped(Vector2(2,2))
	draw_set_transform(at,0,Vector2(-1 if enemy.direction > 0 else 1,1))
	draw_texture_rect(texture,PixelArt.floor_rect(texture,Vector2.ZERO),false,Color("fff4cd") if enemy.flash > 0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if enemy.state == "tell":
		_draw_pixel_gem(at+Vector2(0,-144),Color("ffbd72"))

func _draw_map() -> void:
	var left = camera.position.x - 580
	var top = camera.position.y - 260
	draw_rect(Rect2(left,top,1160,420),Color("120a28"))
	draw_string(ThemeDB.fallback_font,Vector2(left+20,top+27),map_title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("f4e8ca"))
	if use_rooms:
		var origin = Vector2(left+20,top+60)
		# Conexões entre salas (uma linha por par).
		var drawn: Array = []
		for r in Level.ROOMS:
			for e in r["exits"]:
				var pair = [String(r["id"]), String(e["to"])]
				pair.sort()
				var key = pair[0] + "|" + pair[1]
				if key in drawn:
					continue
				drawn.append(key)
				draw_line(_map_room_center(origin, String(r["id"])), _map_room_center(origin, String(e["to"])), Color("6aab22"), 3)
		for r in Level.ROOMS:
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

func _draw_white_lotus() -> void:
	var texture = PixelArt.white_lotus(lotus_frame())
	var tint = Color.WHITE
	var rise = 0.0
	if lotus_state == "closed":
		var grow = clampf(lotus_timer / LOTUS_FORM_TIME, 0.0, 1.0)
		tint.a = grow
		rise = (1.0 - grow) * 12.0   # sobe do chão
	draw_texture_rect(texture, PixelArt.floor_rect(texture, lotus_at + Vector2(0, rise)), false, tint)
	if lotus_state == "open":
		for i in range(5):
			var p = lotus_at + Vector2(sin(clock + i * 2) * 38, -32 - fposmod(clock * 14 + i * 19, 58))
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color("ffe8a6"))

func _draw_lotus(at: Vector2, lit: bool) -> void:
	draw_texture_rect(lotus_art, PixelArt.floor_rect(lotus_art, at), false, Color.WHITE if lit else Color("d7d6c4"))
	if lit:
		for i in range(5):
			var p = at + Vector2(sin(clock + i * 2) * 38, -32 - fposmod(clock * 14 + i * 19, 58))
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color("ffe8a6"))

func _draw_mushroom(at: Vector2, time: float) -> void:
	# Os pés ficam ancorados; não flutuar o corpo inteiro sobre a superfície.
	draw_texture_rect(enemy_art, PixelArt.floor_rect(enemy_art, at.snapped(Vector2(4, 4))), false)
