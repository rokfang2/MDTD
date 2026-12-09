extends CharacterBody2D

const PixelArt = preload("res://scripts/pixel_art.gd")

signal hurt
signal died
signal slash(origin: Vector2, direction: float)
signal dashed
# Ganchos de áudio (ata 27/10): não alteram física nem a escolha de quadros.
signal stepped
signal jumped
signal landed(impact: float)
signal attack_started
signal dash_refused
# Coroa-de-Cristo (parte 4): com espinhos ativos, o próximo golpe recebido é refletido.
signal thorned(source: Vector2)

const SPEED = 310.0
const GRAVITY = 1800.0
const JUMP = -620.0
const GROUND_ACCEL = 2800.0
const AIR_ACCEL = 1850.0
const BRAKE = 3400.0
const DASH_SPEED = 840.0
const DASH_DURATION = 0.21
const GHOST_LIFE = 0.3       # quanto tempo cada cópia do rastro do dash leva para sumir
const GHOST_ALPHA = 0.35      # opacidade inicial do rastro (quase transparente)
# Tempos só da apresentação; o dano continua no término de attack_windup.
const ATTACK_DURATION = 0.23
const ATTACK_RECOVERY = 0.085
const ATTACK_WINDUP_DURATION = 0.045
# Combo da espada de lótus: golpe 1 (corte na horizontal) e golpe 2 (arco subindo), alternando.
# O golpe 1 tem preparação mais longa (ele junta a luz nas mãos); o 2 já sai girando.
const COMBO_WINDUP = [0.12, 0.045]
const COMBO_WINDOW = 0.25   # segundos depois do fim de um golpe em que o próximo ainda é a continuação
const SWORD_END_STEP = 0.08 # parou no golpe 1: cada quadro da espada se desfazendo (pixel_espada_fim)
# Doze poses em184px: ~1.68ciclos/s a310px/s, sem alterar a física.
const RUN_CYCLE_DISTANCE = 184.0
# Ponta da raiz medida a partir do pivô; margens dos alvos ficam no mundo.
const SLASH_REACH = 160.0
const SLASH_CENTER_Y = -60
var praying = false
var crouching = false
var dropping = 0.0
var hp = 5
var facing = 1.0
var visual_scale = 1.0   # só o desenho (ex.: delírio da parte 5); colisão e golpe não mudam
var min_x = -INF   # parede da cena (ex.: margem do lago): encostado nela, "esquerda" não faz nada
var invulnerable = 0.0
var dash_time = 0.0
var dash_cooldown = 0.0
var attack_time = 0.0
var attack_cooldown = 0.0
var numb = 0.0
var inverted = 0.0
var coyote = 0.0
var jump_buffer = 0.0
var clock = 0.0
var enabled = true
var has_fragment = false
# Copas (fase 1): o impulso da Rede controla o druida. controlled faz ele andar sozinho
# (controlled_axis) e ignorar pulo/dash/ataque; wind empurra (velocidade somada ao alvo).
var controlled = false
var controlled_axis = 0.0
var wind = 0.0
# O dash só existe depois do Mirante (fase 1); nas outras fases ele vem liberado.
var can_dash = true
var dash_direction = 1.0
var attack_facing = 1.0
var dash_buffer = 0.0
var attack_buffer = 0.0
var hurt_lock = 0.0
var attack_pending = false
var attack_windup = 0.0
var run_distance = 0.0
var ghost_timer = 0.0
var motion_state = "idle"
var motion_elapsed = 0.0
var land_pulse = 0.0
var run_frames: Array[Texture2D] = []
var idle_frame: Texture2D
var jump_frame: Texture2D
var sprite: Sprite2D
var combo_step = 0          # 0 = golpe 1, 1 = golpe 2
var combo_until = -1.0      # até quando (em clock) o próximo golpe continua o combo
var attack_windup_total = ATTACK_WINDUP_DURATION
var sword_end_start = -1.0  # clock em que o golpe 1 acabou sem continuação
var ghosts: Array = []
# Fome (Irmãs Amanita, parte 4): com dash_hunger, o dash só recarrega acertando um alvo.
var dash_hunger = false
var dash_fed = true
# Espinhos da Coroa-de-Cristo (segundos restantes).
var thorns = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 5
	var shape = CollisionShape2D.new()
	var capsule = CapsuleShape2D.new()
	capsule.radius = 15
	capsule.height = 76
	shape.shape = capsule
	shape.position.y = -38
	add_child(shape)
	for i in range(PixelArt.motion_count("run")):
		run_frames.append(PixelArt.motion("run", i))
	# Preparar a paleta de todas as poses antes do primeiro comando em jogo.
	for pose in PixelArt.MOTION_NAMES:
		for frame in range(PixelArt.motion_count(pose)):
			PixelArt.motion(pose,frame)
	PixelArt.prayer()
	idle_frame = PixelArt.motion("idle")
	jump_frame = PixelArt.motion("rise")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # rastro do dash (desenhado aqui) nítido como o sprite
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = idle_frame
	var material = ShaderMaterial.new()
	material.shader = preload("res://scripts/eyes.gdshader")
	material.set_shader_parameter("faith", 0.55 if has_fragment else 1.0)
	sprite.material = material
	sprite.scale = Vector2.ONE * PixelArt.SCALE
	sprite.position.y = PixelArt.offset_y(sprite.texture)
	add_child(sprite)
	floor_snap_length = 7.0
	floor_stop_on_slope = true

func _physics_process(dt: float) -> void:
	clock += dt
	invulnerable = maxf(0, invulnerable - dt)
	dash_cooldown = maxf(0, dash_cooldown - dt)
	attack_cooldown = maxf(0, attack_cooldown - dt)
	var was_attacking = attack_time > 0
	attack_time = maxf(0, attack_time - dt)
	if was_attacking and attack_time == 0 and combo_step == 0:
		sword_end_start = clock
	hurt_lock = maxf(0, hurt_lock - dt)
	land_pulse = maxf(0, land_pulse - dt)
	numb = maxf(0, numb - dt)
	inverted = maxf(0, inverted - dt)
	thorns = maxf(0, thorns - dt)
	for ghost in ghosts:
		ghost.life -= dt
	ghosts = ghosts.filter(func(g): return g.life > 0)
	if not enabled:
		queue_redraw()
		return
	dropping = maxf(0,dropping-dt)
	set_collision_mask_value(3, dropping <= 0)
	if praying:
		sprite.modulate = Color.WHITE
		motion_elapsed = motion_elapsed + dt if motion_state == "pray" else 0.0
		motion_state = "pray"
		velocity = Vector2.ZERO
		sprite.texture = PixelArt.prayer(int(motion_elapsed/0.35) % PixelArt.motion_count("pray"))
		sprite.position.y = PixelArt.offset_y(sprite.texture)
		sprite.flip_h = facing < 0
		_apply_hd_sprite()
		queue_redraw()
		return
	crouching = Input.is_action_pressed("down") and is_on_floor() and not controlled
	if crouching and hurt_lock <= 0:
		# Agachar planta os pés imediatamente; recuo de dano mantém prioridade.
		velocity.x = 0
		dash_time = 0
	if crouching and Input.is_action_just_pressed("jump"):
		dropping = 0.3
		velocity.y = 120
		set_collision_mask_value(3,false)
		position.y += 8
		coyote = 0
		jump_buffer = 0
	if attack_pending:
		attack_windup -= dt
		if attack_windup <= 0:
			attack_pending = false
			slash.emit(position + Vector2(0, -40), attack_facing)
	var axis = Input.get_axis("left", "right")
	if inverted > 0:
		axis *= -1
	if controlled:
		axis = controlled_axis
	var at_left_wall = position.x <= min_x + 0.5
	if at_left_wall and axis < 0:
		axis = 0.0
	if axis != 0 and dash_time <= 0 and attack_time <= 0 and hurt_lock <= 0:
		facing = signf(axis)
	coyote = 0.0 if dropping > 0 else (0.12 if is_on_floor() else maxf(0, coyote - dt))
	jump_buffer = 0.0 if dropping > 0 or controlled else (0.13 if Input.is_action_just_pressed("jump") else maxf(0, jump_buffer - dt))
	dash_buffer = 0.0 if controlled else (0.12 if Input.is_action_just_pressed("dash") else maxf(0, dash_buffer - dt))
	if Input.is_action_just_pressed("dash") and numb > 0:
		dash_refused.emit()
	if crouching or (at_left_wall and facing < 0):
		dash_buffer = 0
	attack_buffer = 0.0 if controlled else (0.12 if Input.is_action_just_pressed("attack") else maxf(0, attack_buffer - dt))
	if jump_buffer > 0 and not crouching and coyote > 0 and dash_time <= 0 and hurt_lock <= 0:
		velocity.y = JUMP
		coyote = 0
		jump_buffer = 0
		jumped.emit()
	if Input.is_action_just_released("jump") and velocity.y < -230:
		velocity.y = -230
	if dash_buffer > 0 and try_dash():
		dash_buffer = 0
	if attack_buffer > 0 and try_attack():
		attack_buffer = 0
	var was_on_floor = is_on_floor()
	var was_dashing = dash_time > 0
	if dash_time > 0:
		dash_time = maxf(0, dash_time - dt)
		velocity = Vector2(dash_direction * DASH_SPEED, 0)
		ghost_timer -= dt
		if ghost_timer <= 0:
			if sprite.centered:
				ghosts.append({"pos": position, "life": GHOST_LIFE, "texture": PixelArt.motion("dash", timed_frame("dash",DASH_DURATION-dash_time,DASH_DURATION)), "flip": dash_direction < 0})
			else:
				# Druida em pixel art: o rastro é o próprio quadro atual, parado onde ele passou.
				ghosts.append({"pos": position, "life": GHOST_LIFE, "texture": sprite.texture, "flip": sprite.flip_h, "offset": sprite.offset})
			ghost_timer = 0.035
	else:
		if hurt_lock <= 0:
			var acceleration = GROUND_ACCEL if was_on_floor else AIR_ACCEL
			if axis == 0 and was_on_floor:
				acceleration = BRAKE
			velocity.x = 0 if crouching else move_toward(velocity.x, axis * SPEED + wind, dt * acceleration)
		var gravity_scale = 1.35 if velocity.y > 0 else 1.0
		if absf(velocity.y) < 110 and Input.is_action_pressed("jump"):
			gravity_scale = 0.62
		velocity.y = minf(velocity.y + GRAVITY * gravity_scale * dt, 1000)
	var before_move = position
	var fall_speed = velocity.y
	move_and_slide()
	if was_dashing and (dash_time <= 0 or is_on_wall()):
		dash_time = 0
		velocity.x = dash_direction * SPEED if not is_on_wall() else 0.0
	if not was_on_floor and is_on_floor():
		land_pulse = 0.1
		landed.emit(fall_speed)
	sprite.flip_h = facing < 0
	var previous_motion = motion_state
	motion_state = "idle"
	if hurt_lock > 0:
		motion_state = "hurt"
	elif dash_time > 0:
		motion_state = "dash"
	elif attack_time > 0:
		motion_state = "attack"
	elif not is_on_floor():
		motion_state = "rise" if velocity.y < 0 else "fall"
	elif axis == 0 and absf(velocity.x) > 20:
		motion_state = "brake"
	elif land_pulse > 0.02:
		motion_state = "land"
	elif axis != 0 and absf(velocity.x) > 20:
		motion_state = "run"
	if crouching and hurt_lock <= 0 and dash_time <= 0 and attack_time <= 0:
		motion_state = "crouch"
	motion_elapsed = motion_elapsed + dt if motion_state == previous_motion else 0.0
	if motion_state == "brake":
		sprite.texture = PixelArt.motion("land",0)
	elif motion_state == "land":
		sprite.texture = PixelArt.motion("land",timed_frame("land",0.1-land_pulse,0.08))
	elif motion_state == "crouch":
		sprite.texture = PixelArt.motion("crouch",timed_frame("crouch",motion_elapsed,0.1))
	elif motion_state == "run":
		# Deslocamento real não avança o ciclo ao pressionar contra uma parede.
		var previous_frame = int(run_distance / RUN_CYCLE_DISTANCE * run_frames.size()) % run_frames.size()
		run_distance += absf(position.x - before_move.x)
		var run_frame = int(run_distance / RUN_CYCLE_DISTANCE * run_frames.size()) % run_frames.size()
		# Passo nos contatos0/6 (pé apoiado), seguindo o deslocamento real como a animação.
		if previous_motion != "run" or (run_frame != previous_frame and run_frame in [0, int(run_frames.size() * 0.5)]):
			stepped.emit()
		sprite.texture = run_frames[run_frame]
	elif motion_state == "rise":
		sprite.texture = PixelArt.motion("rise",timed_frame("rise",motion_elapsed,0.15))
	elif motion_state == "dash":
		sprite.texture = PixelArt.motion("dash",timed_frame("dash",DASH_DURATION-dash_time,DASH_DURATION))
		sprite.flip_h = dash_direction < 0
	elif motion_state == "attack":
		sprite.texture = PixelArt.motion("attack",attack_frame())
		sprite.flip_h = attack_facing < 0
	elif motion_state == "fall":
		sprite.texture = PixelArt.motion("fall",timed_frame("fall",motion_elapsed,0.14))
	elif motion_state == "hurt":
		sprite.texture = PixelArt.motion("hurt",timed_frame("hurt",0.18-hurt_lock,0.18))
	else:
		sprite.texture = PixelArt.motion("idle",int(motion_elapsed/0.22) % PixelArt.motion_count("idle"))
		run_distance = 0.0
	sprite.position.y = PixelArt.offset_y(sprite.texture)
	_apply_hd_sprite()
	sprite.rotation = 0
	sprite.modulate = Color(0.6, 0.9, 1) if numb > 0 else Color.WHITE
	if invulnerable > 0 and dash_time <= 0:
		sprite.modulate.a = 0.35 if int(clock * 18) % 2 == 0 else 1.0
	queue_redraw()

func try_dash() -> bool:
	if not can_dash:
		return false
	if praying or not enabled or numb > 0 or dash_cooldown > 0 or hurt_lock > 0 or dash_time > 0 or (is_on_floor() and Input.is_action_pressed("down")):
		return false
	if dash_hunger and not dash_fed:
		# Uma recusa por toque (o buffer de 0,12 s não repete o aviso a cada quadro).
		if dash_buffer > 0:
			dash_buffer = 0
			dash_refused.emit()
		elif not Input.is_action_pressed("dash"):
			dash_refused.emit()
		return false
	if dash_hunger:
		dash_fed = false
	dash_direction = facing
	attack_pending = false
	attack_time = 0
	dash_time = DASH_DURATION
	dash_cooldown = 0.65
	ghost_timer = 0
	velocity.y = 0
	invulnerable = maxf(invulnerable, DASH_DURATION + 0.03)
	dashed.emit()
	return true

func try_attack() -> bool:
	if praying or not enabled or attack_cooldown > 0 or dash_time > 0 or hurt_lock > 0:
		return false
	combo_step = 1 if combo_step == 0 and clock <= combo_until else 0
	attack_windup_total = COMBO_WINDUP[combo_step]
	attack_time = attack_windup_total + ATTACK_DURATION - ATTACK_WINDUP_DURATION
	attack_cooldown = 0.29
	attack_facing = facing
	attack_pending = true
	attack_windup = attack_windup_total
	combo_until = clock + attack_time + COMBO_WINDOW
	attack_started.emit()
	return true

func take_damage(amount: int, source: Vector2) -> void:
	if not enabled or invulnerable > 0:
		return
	if thorns > 0:
		# Espinhos: o golpe volta para quem bateu e o druida não sofre dano.
		thorns = 0
		invulnerable = 0.6
		thorned.emit(source)
		return
	praying = false
	hp = maxi(0, hp - amount)
	invulnerable = 1.15
	# Dano sem animação: nada de pose de dor, empurrão ou golpe cortado; o druida só pisca
	# durante a invencibilidade (ver o piscar em _physics_process).
	hurt.emit()
	if hp == 0:
		enabled = false
		died.emit()

## Eco de input (Amanita, parte 5): um pulo feito 3 s atrás se repete sozinho.
func force_jump() -> bool:
	if praying or not enabled or hurt_lock > 0 or dash_time > 0 or not (is_on_floor() or coyote > 0):
		return false
	velocity.y = JUMP
	coyote = 0
	jumped.emit()
	return true

## Fome saciada: um acerto devolve o dash.
func feed_dash() -> void:
	dash_fed = true

func restore(at: Vector2) -> void:
	praying = false
	crouching = false
	dropping = 0
	set_collision_mask_value(3,true)
	position = at
	velocity = Vector2.ZERO
	hp = 5
	numb = 0
	inverted = 0
	dash_time = 0
	dash_cooldown = 0
	attack_time = 0
	attack_cooldown = 0
	attack_pending = false
	attack_windup = 0
	attack_buffer = 0
	combo_step = 0
	combo_until = -1.0
	sword_end_start = -1.0
	dash_buffer = 0
	jump_buffer = 0
	coyote = 0
	hurt_lock = 0
	run_distance = 0
	motion_elapsed = 0
	land_pulse = 0
	ghosts.clear()
	invulnerable = 1.0
	enabled = true

# ---------------------------------------------------------------- druida em pixel art
# Quadros em assets/druida_hd/pixel_*, já ampliados 3x. Oração e dano ainda
# usam as poses de PixelArt; todo o resto vem destes conjuntos.
const HD_ROOT = "res://assets/druida_hd/"
# Pivô em pixels da tela, já ampliado: no chão, os pés; no ar, o capuz mais a
# altura do corpo. Todos alinhados entre si para o druida não pular de lugar.
const PIXEL_PIVOTS = {"pixel_idle": Vector2(84, 187.5), "pixel_idle_piscar": Vector2(84, 187.5), "pixel_dash": Vector2(111, 181.5),
	"pixel_agachar": Vector2(93, 181.5), "pixel_subida": Vector2(75, 178.5), "pixel_queda": Vector2(105, 178.5),
	"pixel_pouso": Vector2(105, 181.5), "pixel_arranque": Vector2(102, 184.5), "pixel_corrida": Vector2(117, 181.5),
	"pixel_freada": Vector2(114, 181.5), "pixel_espada": Vector2(73.5, 211.5), "pixel_espada_fim": Vector2(73.5, 211.5)}
# Quadros da espada (q01..q10 = índices 0..9). q01 e q10 são de pé; ficam de fora (o idle cobre).
const SWORD_WINDUP_1 = [1, 2, 3, 4]   # golpe 1: junta a luz, a espada surge, recua
const SWORD_HIT_1 = 5                 # golpe 1: corte na horizontal (segura até acabar)
const SWORD_AFTER_2 = [6, 7, 8]       # golpe 2: arco subindo, lâmina embaixo, espada se desfaz
const PIXEL_FPS = 12.0          # subida e queda
const PIXEL_IDLE_FPS = 5.0      # idle (respiração mais lenta)
# Piscada do idle: quadro em pixel_idle_piscar, mostrado por PIXEL_IDLE_BLINK_TIME a cada ~PIXEL_IDLE_BLINK_EVERY segundos parado.
const PIXEL_IDLE_BLINK_EVERY = 20.0
const PIXEL_IDLE_BLINK_TIME = 0.15
const PIXEL_FAST_FPS = 20.0     # arranque, freada, pouso e agachar: curtos para não atrasar o controle
const PIXEL_DASH_FRAMES = 16    # só o impulso e o deslize do dash; o resto do vídeo é a volta a ficar de pé
var px_previous_state = "idle"
var px_start_time = -1.0
var px_brake_time = -1.0
var px_land_time = -1.0
var px_idle_time = 0.0
var px_blink_at = 0.0  # px_idle_time da última piscada do idle
var px_run_offset = 0.0
static var hd_sets: Dictionary = {}

static func hd_frames(set_name: String) -> Array:
	if not hd_sets.has(set_name):
		var frames: Array = []
		var index = 1
		while ResourceLoader.exists(HD_ROOT + "%s/q%02d.png" % [set_name, index]):
			frames.append(load(HD_ROOT + "%s/q%02d.png" % [set_name, index]))
			index += 1
		hd_sets[set_name] = frames
	return hd_sets[set_name]

func show_idle_hd() -> void:
	# Druida parado (sem controle), ex.: no nascimento na lótus.
	motion_state = "idle"
	_apply_hd_sprite()

func _apply_hd_sprite() -> void:
	var set_name = ""
	var index = 0
	if motion_state == "attack":
		# Espada de lótus: o dano continua no fim de attack_windup; aqui é só a apresentação.
		if not hd_frames("pixel_espada").is_empty():
			set_name = "pixel_espada"
			var after_hit = clampf(1.0 - attack_time / (ATTACK_DURATION - ATTACK_WINDUP_DURATION), 0.0, 0.999)
			if combo_step == 0:
				if attack_pending:
					var prep = clampf(1.0 - attack_windup / attack_windup_total, 0.0, 0.999)
					index = SWORD_WINDUP_1[int(prep * SWORD_WINDUP_1.size())]
				else:
					index = SWORD_HIT_1
			else:
				index = SWORD_AFTER_2[0] if attack_pending else SWORD_AFTER_2[int(after_hit * SWORD_AFTER_2.size())]
	elif motion_state == "idle" and sword_end_start >= 0.0 and clock - sword_end_start < SWORD_END_STEP * hd_frames("pixel_espada_fim").size():
		# Parou depois do golpe 1: a espada se desfaz na mão antes de ele voltar a ficar de pé.
		set_name = "pixel_espada_fim"
		index = int((clock - sword_end_start) / SWORD_END_STEP)
	elif motion_state not in ["pray", "hurt"]:
		# Oração e dano ainda não têm versão em pixel: mantêm as poses de PixelArt.
		var pick = _pixel_video_frame()
		set_name = pick[0]
		index = pick[1]
	var frames: Array = hd_frames(set_name) if set_name != "" else []
	if frames.is_empty():
		sprite.centered = true
		sprite.offset = Vector2.ZERO
		sprite.scale = Vector2.ONE * PixelArt.SCALE * visual_scale
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		return
	var texture: Texture2D = frames[clampi(index, 0, frames.size() - 1)]
	var pivot: Vector2 = PIXEL_PIVOTS[set_name]
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = Vector2.ONE * visual_scale   # quadros já ampliados; o offset escala junto, os pés ficam no lugar
	sprite.position = Vector2.ZERO
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Espelhado, o pé fica do outro lado do quadro.
	var pivot_x = texture.get_width() - pivot.x if sprite.flip_h else pivot.x
	sprite.offset = Vector2(-pivot_x, -pivot.y)

func _pixel_video_frame() -> Array:
	# Escolhe [conjunto, quadro] das animações do vídeo para o estado atual.
	# Só visual: física, dano e tempos de controle continuam os mesmos.
	var dt = get_physics_process_delta_time()
	var state = motion_state
	var was = px_previous_state
	px_previous_state = state
	if was in ["rise", "fall"] and state in ["land", "idle", "brake", "crouch"]:
		px_land_time = 0.0
	if state == "run" and was != "run":
		px_start_time = 0.0
		px_run_offset = run_distance
	if was == "run" and state in ["idle", "brake"]:
		px_brake_time = 0.0
	if state in ["rise", "fall", "dash", "hurt", "run"]:
		px_land_time = -1.0
	if state != "run":
		px_start_time = -1.0
	if state not in ["idle", "brake"]:
		px_brake_time = -1.0
	for timer in ["px_start_time", "px_brake_time", "px_land_time"]:
		if get(timer) >= 0.0:
			set(timer, get(timer) + dt)
	px_idle_time = px_idle_time + dt if state == "idle" else 0.0
	if state == "dash":
		return ["pixel_dash", int((DASH_DURATION - dash_time) / DASH_DURATION * PIXEL_DASH_FRAMES)]
	if state == "rise":
		return ["pixel_subida", mini(int(motion_elapsed * PIXEL_FPS), hd_frames("pixel_subida").size() - 1)]
	if state == "fall":
		return ["pixel_queda", mini(int(motion_elapsed * PIXEL_FPS), hd_frames("pixel_queda").size() - 1)]
	if state == "crouch":
		return ["pixel_agachar", mini(int(motion_elapsed * PIXEL_FAST_FPS), hd_frames("pixel_agachar").size() - 1)]
	if state == "run":
		var start_frames = hd_frames("pixel_arranque").size()
		if px_start_time >= 0.0 and px_start_time * PIXEL_FAST_FPS < start_frames:
			return ["pixel_arranque", int(px_start_time * PIXEL_FAST_FPS)]
		# 42 quadros = 2 passadas completas, avançando pela distância percorrida.
		var run_count = hd_frames("pixel_corrida").size()
		return ["pixel_corrida", int(maxf(0.0, run_distance - px_run_offset) / (RUN_CYCLE_DISTANCE * 2.0) * run_count) % run_count]
	if px_land_time >= 0.0 and px_land_time * PIXEL_FAST_FPS < hd_frames("pixel_pouso").size():
		return ["pixel_pouso", int(px_land_time * PIXEL_FAST_FPS)]
	if px_brake_time >= 0.0 and px_brake_time * PIXEL_FAST_FPS < hd_frames("pixel_freada").size():
		return ["pixel_freada", int(px_brake_time * PIXEL_FAST_FPS)]
	var idle_count = hd_frames("pixel_idle").size()
	if idle_count == 0:
		return ["", 0]
	var idle_index = int(px_idle_time * PIXEL_IDLE_FPS) % idle_count
	if not hd_frames("pixel_idle_piscar").is_empty():
		# A piscada é o quadro 1 de olhos fechados: só entra quando o loop está no quadro 1 ou no último (iguais a ela).
		if px_idle_time < px_blink_at:
			px_blink_at = 0.0
		if px_idle_time - px_blink_at >= PIXEL_IDLE_BLINK_EVERY and (idle_index == 0 or idle_index == idle_count - 1):
			px_blink_at = px_idle_time
		if px_blink_at > 0.0 and px_idle_time - px_blink_at < PIXEL_IDLE_BLINK_TIME:
			return ["pixel_idle_piscar", 0]
	return ["pixel_idle", idle_index]

func timed_frame(clip: String, elapsed: float, duration: float) -> int:
	return clampi(int(elapsed / duration * PixelArt.motion_count(clip)),0,PixelArt.motion_count(clip)-1)

func attack_frame() -> int:
	if attack_pending:
		return mini(1,int((ATTACK_DURATION-attack_time)/ATTACK_WINDUP_DURATION*2))
	if attack_time > ATTACK_RECOVERY:
		# O corte à frente coincide com a janela ativa. O braço atravessa o
		# torso nas poses seguintes, já sem dano nem trilha à frente.
		return 2
	return 3 + clampi(int((ATTACK_RECOVERY-attack_time)/ATTACK_RECOVERY*3),0,2)

func attack_trail_cells() -> Array[Rect2]:
	var cells: Array[Rect2] = []
	if attack_pending or attack_time <= ATTACK_RECOVERY:
		return cells
	# Rastro de deslocamento, atrás da madeira desenhada no sprite. A largura
	# domina a altura; extremidades afiladas evitam o antigo crescente vertical.
	for x in range(12, int(SLASH_REACH), 4):
		var half_height = 12
		if x < 28:
			half_height = 4 + int((x - 12) / 8) * 4
		elif x >= int(SLASH_REACH) - 24:
			half_height = maxi(4, 12 - int((x - (int(SLASH_REACH) - 24)) / 8) * 4)
		for y in range(SLASH_CENTER_Y - half_height, SLASH_CENTER_Y + half_height, 4):
			cells.append(Rect2(Vector2(x if attack_facing > 0 else -x - 4, y), Vector2(4, 4)))
	return cells

func ghost_rect(ghost: Dictionary) -> Rect2:
	if ghost.has("offset"):
		# Mesmo retângulo do sprite (offset já vem espelhado quando ele olha para a esquerda).
		var r = Rect2(ghost.pos - position + ghost.offset, ghost.texture.get_size())
		if ghost.flip:
			r.size.x *= -1
		return r
	var rect = PixelArt.floor_rect(ghost.texture, ghost.pos - position)
	if ghost.flip:
		# draw_texture_rect espelha com largura negativa e NÃO desloca a origem:
		# somar a largura aqui jogava a sombra do dash à esquerda para longe, à direita.
		rect.size.x *= -1
	return rect

func _draw() -> void:
	for ghost in ghosts:
		var fade = ghost.life / GHOST_LIFE
		var tint = Color(1, 1, 1, GHOST_ALPHA * fade) if ghost.has("offset") else Color(0.45, 1, 0.8, fade * 0.45)
		draw_texture_rect(ghost.texture, ghost_rect(ghost), false, tint)
	# O druida novo já traz o rastro verde no próprio sprite do golpe.
	for cell in ([] if not hd_frames("pixel_espada").is_empty() else attack_trail_cells()):
		var color = Color("594334")
		if cell.position.y in [float(SLASH_CENTER_Y - 4), float(SLASH_CENTER_Y)]:
			color = Color("66806d")
		elif cell.position.y in [float(SLASH_CENTER_Y - 8), float(SLASH_CENTER_Y + 4)]:
			color = Color("79604a")
		color.a = clampf((attack_time - ATTACK_RECOVERY) * 4, 0, 0.32)
		draw_rect(cell, color)
	if land_pulse > 0:
		for i in [-1, 1]:
			draw_rect(Rect2(Vector2(i * (18 + (0.1 - land_pulse) * 160), -4), Vector2(8, 4)), Color(0.65, 0.85, 0.56, land_pulse * 8))
	if inverted > 0:
		for i in range(8):
			var p = (Vector2(0, -104) + Vector2(cos(i * TAU / 8), sin(i * TAU / 8)) * 14).snapped(Vector2(4, 4))
			draw_rect(Rect2(p, Vector2(4, 4)), Color("ffb665"))
	if numb > 0:
		for i in range(3):
			for j in range(5):
				draw_rect(Rect2(-16 + i * 16 + (j % 2) * 4, -80 + j * 12, 4, 8), Color(0.5, 0.8, 1, 0.6))
