extends "res://scripts/fases/world_salas.gd"
## Parte 5 · O Centro → Amanita, Mãe de Todos os Sonhos (sinestesia, chefe final).
## O que esta fase acrescenta ao mundo em salas:
##  - DELÍRIO DE ESCALA: o corpo do druida cresce e encolhe na tela; a sombra nos pés mostra o
##    tamanho real (o hitbox não muda). Nos Anéis do Micélio e em toda a luta;
##  - ECO DE INPUT: pulo, dash e golpe de 3 s atrás se repetem sozinhos (o golpe repetido é um
##    fantasma no lugar original e também acerta). No Salão dos Ecos e a partir da fase II;
##  - OXALIS ROXA (C, secreta): por 10 s, cada ação deixa uma folha fechada no lugar; ela ABRE meio
##    segundo antes do eco disparar, dizendo onde e quando (GDD §6);
##  - SINESTESIA (fase III): leve rotação da arena, escurecimento em pulsos e eco sonoro;
##  - a FALA e a ESCOLHA (GDD §8): atacar durante a fala fecha a janela de poupar; se ela
##    termina, o Main mostra a escolha. Os finais saem por ending_chosen("bom"/"ruim").

const LevelCentro = preload("res://scripts/parte5/level_centro.gd")
const Amanita = preload("res://scripts/parte5/boss_amanita.gd")
const CentroArt = preload("res://scripts/parte5/centro_art.gd")
const CentroProps = preload("res://scripts/parte5/centro_props.gd")
const Backdrop = preload("res://scripts/parte5/centro_backdrop.gd")

signal ending_chosen(kind: String)
signal choice_offered
signal oxalis_found

const ECHO_DELAY = 3.0
const OXALIS_OPEN = 0.5
const THREAD = Color("78e6d2")
const DOT = Color("f4ecdc")
const LEAF = Color("a070d8")

var perception = 0.0
var oxalis = false
var oxalis_time = 0.0
var oxalis_cooldown = 0.0
var echoes: Array = []        # {kind, pos, facing, t}
var echo_log: Array = []      # ecos disparados (testes): {kind, pos}
var replaying = false
var delirium = 0.0            # fator visual atual (1 = tamanho real)
var waves: Array = []
var spores: Array = []
var grains: Array = []
var interrupted = false

func _init() -> void:
	super._init()
	Level = LevelCentro
	room_id = LevelCentro.START_ROOM
	checkpoint_room = LevelCentro.START_ROOM
	checkpoint = LevelCentro.START
	props_script = CentroProps
	boss_script = Amanita
	boss_intro = "AMANITA  ·  Mãe de Todos os Sonhos"
	boss_death_text = "A RAIZ DE TUDO SE CALA"
	boss_pain_cue = "amanita_dor"
	memory_prompt = "E  ·  escutar o que a raiz guardou"
	portal_prompt = "E  ·  descer ao coração da Rede"
	map_title = "O CENTRO  ·  Tab para voltar"
	map_portal_label = "coração"
	boss_dying_prompt = "O CHAPÉU VERMELHO TOMBA"
	boss_silence_text = ""
	cordyceps_tells = false
	level_region_audio = AudioCues.PART5_REGION_AUDIO
	arena_audio = {"music": "amanita", "ambience": "centro", "roar": "amanita_canto", "space": "coracao"}

func _ready() -> void:
	super._ready()
	var backdrop = Backdrop.new()
	backdrop.mode = mode
	backdrop.theme = String(room.get("theme", "raiz")) if mode == "trail" else "camara"
	backdrop.z_index = -6
	add_child(backdrop)
	player.jumped.connect(_record.bind("jump"))
	player.dashed.connect(_record.bind("dash"))
	player.attack_started.connect(_record.bind("attack"))
	player.attack_started.connect(_on_attack_started)
	if mode == "arena":
		boss.speech_line.connect(func(line): toast.emit(line); sound.emit("amanita_fala"))
		boss.choice_offered.connect(func(): choice_offered.emit())
		boss.speech_interrupted.connect(_on_speech_interrupted)
		boss.spared_out.connect(func(): ending_chosen.emit("bom"))
		# A fala começa com a arena limpa: ninguém precisa se defender (e perder a chance de poupá-la).
		boss.speech_started.connect(_clear_attacks)
		# A rotação leve da fase III precisa aparecer (a câmera ignora rotação por padrão).
		camera.ignore_rotation = false

func delirium_active() -> bool:
	if mode == "arena":
		return boss != null and boss.state not in ["dying", "defeated", "spared", "gone"]
	return mode == "trail" and bool(room.get("delirio", false))

func echo_active() -> bool:
	if mode == "arena":
		return boss != null and boss.phase >= 2 and boss.state not in ["speech", "choice", "dying", "defeated", "spared", "gone"]
	return mode == "trail" and bool(room.get("eco", false))

# ------------------------------------------------------------------ eco de input
func _record(kind: String) -> void:
	if replaying or not echo_active():
		return
	echoes.append({"kind": kind, "pos": player.position, "facing": player.facing, "t": clock + ECHO_DELAY})

func _tick_echoes() -> void:
	if not echo_active():
		echoes.clear()
		return
	for echo in echoes:
		if clock < echo.t:
			continue
		echo.t = INF
		replaying = true
		match String(echo.kind):
			"jump":
				player.force_jump()
			"dash":
				var keep = player.facing
				player.facing = echo.facing
				player.try_dash()
				if player.dash_time <= 0:
					player.facing = keep
			"attack":
				# Golpe fantasma no lugar e na direção originais: também acerta (dano dobrado bem usado).
				_on_slash(echo.pos + Vector2(0, -40), echo.facing)
				for k in range(6):
					particles.append({"pos": echo.pos + Vector2(echo.facing * (30 + k * 20), -40), "vel": Vector2(echo.facing * 60, -20), "life": 0.35, "color": LEAF})
		replaying = false
		echo_log.append({"kind": echo.kind, "pos": echo.pos})
		sound.emit("eco_repete")
	echoes = echoes.filter(func(e): return e.t != INF)

func use_oxalis() -> bool:
	if not oxalis or oxalis_cooldown > 0:
		return false
	oxalis_time = 10.0
	oxalis_cooldown = 14.0
	burst(player.position + Vector2(0, -40), LEAF, 24)
	sound.emit("oxalis_abre")
	return true

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if map_open:
		return
	oxalis_time = maxf(0, oxalis_time - dt)
	oxalis_cooldown = maxf(0, oxalis_cooldown - dt)
	if InputMap.has_action("oxalis") and Input.is_action_just_pressed("oxalis") and player.enabled:
		use_oxalis()
	_tick_echoes()
	# Delírio: só o desenho muda de tamanho; colisão, golpe e dano seguem o corpo real.
	delirium = 1.0
	if delirium_active():
		delirium = 1.0 + 0.32 * sin(clock * 1.25) + 0.12 * sin(clock * 3.1)
	player.visual_scale = delirium   # o player aplica sobre o tamanho do desenho em uso (pixel art ou antigo)
	if mode == "arena":
		_tick_sinestesia(dt)

# ------------------------------------------------------------------ trilha
func _tick_trail(dt: float) -> void:
	super._tick_trail(dt)
	if room.has("oxalis") and not oxalis and not praying:
		var altar: Vector2 = room["oxalis"]
		if player.position.distance_to(altar) < 80:
			prompt = "E  ·  colher a Oxalis Roxa"
			if Input.is_action_just_pressed("interact") and player.enabled:
				take_oxalis()

func take_oxalis() -> void:
	oxalis = true
	burst(room["oxalis"] + Vector2(0, -30), LEAF, 30)
	sound.emit("bencao_oxalis")
	oxalis_found.emit()

# ------------------------------------------------------------------ arena
func _on_attack_started() -> void:
	if mode == "arena" and boss != null and boss.state == "speech":
		boss.interrupt_speech()

func _clear_attacks() -> void:
	waves.clear()
	spores.clear()
	grains.clear()
	hazards.clear()
	echoes.clear()

func _on_speech_interrupted() -> void:
	interrupted = true
	sound.emit("fala_interrompida")
	shake = 5

func choose(spare: bool) -> void:
	if boss != null:
		_clear_attacks()
		boss.choose(spare)

func _tick_sinestesia(dt: float) -> void:
	var final_phase = boss.phase == 3 and boss.state not in ["dying", "defeated", "spared", "gone", "speech", "choice"]
	camera.rotation = lerpf(camera.rotation, sin(clock * 0.6) * 0.03 if final_phase else 0.0, 1.0 - exp(-3.0 * dt))
	if audio != null:
		audio.space_name = "caverna" if final_phase else "coracao"

func _tick_arena(dt: float) -> void:
	super._tick_arena(dt)
	# A camada de perigo segue nas fases II e III (o mundo base só a liga na II).
	if audio != null:
		audio.set_danger(1.0 if boss.phase >= 2 and boss.state not in ["dying", "defeated", "spared", "gone"] else 0.0)
	for wave in waves:
		if wave.delay > 0:
			wave.delay -= dt
			continue
		wave.x += wave.dir * 480.0 * dt
		if not wave.hit and player.enabled and player.invulnerable <= 0 and absf(player.position.x - wave.x) < 26 and player.position.y > 560:
			wave.hit = true
			player.take_damage(1, Vector2(wave.x, 590))
	waves = waves.filter(func(w): return w.x > -40 and w.x < 1320)
	for spore in spores:
		spore.life -= dt
		var to = (player.position + Vector2(0, -40)) - spore.pos
		spore.pos += to.normalized() * 140.0 * dt
		if not spore.hit and player.enabled and player.invulnerable <= 0 and to.length() < 28:
			spore.hit = true
			player.take_damage(1, spore.pos)
	spores = spores.filter(func(s): return s.life > 0 and not s.hit)
	for grain in grains:
		if grain.delay > 0:
			grain.delay -= dt
			continue
		grain.y = minf(grain.y + 900.0 * dt, 590.0)
		if not grain.hit and player.enabled and player.invulnerable <= 0 and absf(player.position.x - grain.x) < 26 and grain.y > player.position.y - 80 and grain.y < player.position.y + 4:
			grain.hit = true
			player.take_damage(1, Vector2(grain.x, grain.y))
		if grain.y >= 590.0:
			grain["landed"] = true
			burst(Vector2(grain.x, 586), DOT, 3)
	grains = grains.filter(func(g): return not g["landed"])

func _on_slash(origin: Vector2, direction: float) -> void:
	super._on_slash(origin, direction)
	# O golpe desfaz esporos de sonho no alcance.
	for spore in spores:
		var diff = spore.pos - origin
		if absf(diff.y) < 70 and diff.x * direction > -10 and diff.x * direction < Druid.SLASH_REACH + 10:
			spore.hit = true
			burst(spore.pos, Color("f0a8d0"), 6)

func _boss_touches_player() -> bool:
	if boss.state in ["speech", "choice", "vision", "spared", "gone"]:
		return false
	return super._boss_touches_player()

func _boss_tell(_pattern: int, duration: float) -> void:
	if audio == null:
		return
	var kind = boss.kind()
	var at: Variant = boss.position + Vector2(0, -160)
	if kind in ["pintas", "esporos"]:
		at = null
	audio.telegraph(AudioCues.PART5_TELLS.get(kind, "tell_anel"), duration, at, -4.0)

func _boss_attack(kind: String, target: Vector2, phase: int) -> void:
	if not player.enabled:
		return
	match kind:
		"anel":
			for i in range(1 if phase == 1 else 2):
				for side in [-1, 1]:
					waves.append({"x": boss.position.x + side * 70, "dir": side, "delay": i * 0.7, "hit": false})
		"esporos":
			for k in range(2 + phase):
				var angle = -PI * 0.5 + (k - (1 + phase) * 0.5) * 0.5
				spores.append({"pos": boss.position + Vector2(0, -200) + Vector2(cos(angle), sin(angle)) * 60, "life": 5.0, "hit": false})
		"pintas":
			for x in boss.rain_xs:
				grains.append({"x": x, "y": 40.0, "delay": 0.0, "hit": false, "landed": false})
		"raiz":
			hazards.append({"x": clampf(target.x, 80, 1200), "delay": 0.6, "life": 0.45, "width": 80.0, "hit": false})
	sound.emit(AudioCues.PART5_STRIKES.get(kind, "fase_dois"))

func _boss_phase_changed() -> void:
	waves.clear()
	spores.clear()
	grains.clear()
	hazards.clear()
	echoes.clear()
	shake = 4
	sound.emit("fase_dois")
	burst(boss.position + Vector2(0, -200), THREAD, 18)

func _boss_death_started() -> void:
	waves.clear()
	spores.clear()
	grains.clear()
	echoes.clear()
	camera.rotation = 0
	super._boss_death_started()

func _boss_collapse_step(frame: int) -> void:
	if frame in [2, 3, 4]:
		sound.emit("colapso_estalo")
		burst(boss.position + Vector2(0, -12), Color("c4282c"), 12 if frame == 3 else 6)
		shake = 4 if frame == 3 else 2
	if frame == 5:
		burst(boss.position + Vector2(0, -65), DOT, 12)

## Matar a raiz de tudo não dá flor: leva ao final ruim (GDD §8).
func _boss_defeated() -> void:
	if audio != null:
		audio.boss_defeated()
	toast.emit("Sem a Rede, quem vai devolver a terra ao reino?")
	ending_chosen.emit("ruim")

# ------------------------------------------------------------------ desenho
func _draw_memory(memory: Dictionary) -> void:
	var sprite_name = "mem_" + String(memory.get("object", "semente"))
	var rect = CentroArt.floor_rect(sprite_name, memory.pos)
	draw_texture_rect(CentroArt.texture(sprite_name), rect, false)
	if player != null and player.position.distance_to(memory.pos) < 160:
		for i in range(3):
			var lift = 4 if int(clock * 3) % 3 == i else 0
			draw_rect(Rect2(Vector2(memory.pos.x - 14 + i * 12, rect.position.y - 16 - lift).snapped(Vector2(4, 4)), Vector2(4, 4)), Color("f4e8ca"))

func _draw_level_extras() -> void:
	if mode == "trail" and room.has("oxalis") and not oxalis:
		var altar: Vector2 = room["oxalis"]
		draw_rect(Rect2(altar + Vector2(-28, -8), Vector2(56, 8)), Color("4a2a5a"))
		draw_texture_rect(CentroArt.texture("oxalis"), CentroArt.floor_rect("oxalis", altar + Vector2(0, -8)), false)
	# Sombra verdadeira: o tamanho real do druida, quando o corpo na tela mente.
	if delirium_active() and player != null:
		draw_rect(Rect2((player.position + Vector2(-16, -4)).snapped(Vector2(4, 4)), Vector2(32, 4)), Color(0, 0, 0, 0.55))
		draw_rect(Rect2((player.position + Vector2(-20, -2)).snapped(Vector2(4, 4)), Vector2(40, 4)), Color(0, 0, 0, 0.3))
	# Oxalis: folhas fechadas onde cada ação foi feita; abrem meio segundo antes do eco.
	if oxalis_time > 0:
		for echo in echoes:
			var open = clock >= echo.t - OXALIS_OPEN
			var at = echo.pos + Vector2(0, -16 if echo.kind != "attack" else -48)
			var size = 12 if open else 6
			var color = LEAF.lightened(0.25) if open else LEAF.darkened(0.2)
			for k in range(3):
				var angle = -PI * 0.5 + k * TAU / 3
				draw_rect(Rect2((at + Vector2(cos(angle), sin(angle)) * size * 0.6).snapped(Vector2(4, 4)) - Vector2(size, size) * 0.5, Vector2(size, size)), color)
	if mode != "arena":
		return
	if boss.phase == 3 and boss.state not in ["dying", "defeated", "spared", "gone", "speech", "choice"]:
		# Escurecimento em pulsos (eco leve da Psilocybe); o druida e os golpes ficam por cima.
		var dark = 0.3 * maxf(0.0, sin(clock * 1.1))
		draw_rect(Rect2(-100, -100, 1480, 920), Color(0.02, 0.0, 0.05, dark))
	# Marcas das pintas (verdadeiras) e golpes com rastro fluorescente (lê-se no escuro).
	if boss.state == "tell" and boss.kind() == "pintas":
		for x in boss.rain_xs:
			draw_rect(Rect2(Vector2(x - 16, 586).snapped(Vector2(4, 4)), Vector2(32, 4)), Color(0.96, 0.92, 0.86, 0.8))
	if boss.state == "tell" and boss.kind() == "raiz":
		_draw_warning(boss.target.x, 80, 0.5)
	for grain in grains:
		draw_rect(Rect2(Vector2(grain.x - 16, 586).snapped(Vector2(4, 4)), Vector2(32, 4)), Color(0.96, 0.92, 0.86, 0.6))
		draw_rect(Rect2(Vector2(grain.x - 6, grain.y - 12).snapped(Vector2(4, 4)), Vector2(12, 12)), DOT)
		draw_rect(Rect2(Vector2(grain.x - 2, grain.y - 40).snapped(Vector2(4, 4)), Vector2(4, 28)), Color(0.47, 0.9, 0.82, 0.35))
	for wave in waves:
		if wave.delay <= 0:
			for k in range(4):
				draw_rect(Rect2(Vector2(wave.x - 4 - wave.dir * k * 10, 562 + k * 6).snapped(Vector2(4, 4)), Vector2(8, 28 - k * 6)), THREAD.darkened(k * 0.15))
	for spore in spores:
		draw_rect(Rect2((spore.pos - Vector2(8, 8)).snapped(Vector2(4, 4)), Vector2(16, 16)), Color("f0a8d0"))
		draw_rect(Rect2((spore.pos - Vector2(4, 4)).snapped(Vector2(4, 4)), Vector2(8, 8)), Color.WHITE)
