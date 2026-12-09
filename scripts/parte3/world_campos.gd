extends "res://scripts/world.gd"
## Parte 3 · Campos de Cultivo → Claviceps, o Coro Envenenado (audição).
## Estende o mundo base: troca dados, chefe, textos e áudio, e acrescenta o que a fase ensina:
##  - coristas (cuspidores com coroa de esporão) cujo aviso SOA do lado oposto ao real;
##    o brilho visual sobre eles nunca mente (GDD §9: a trilha ensina a mecânica do chefe);
##  - campos de chuva de esporão: marcas lilás no chão e grãos que param na primeira superfície,
##    então passarelas e galhos protegem;
##  - memórias como objetos do cenário (ata 2.3): objeto + texto + sinal sonoro, sem brilho extra.

const LevelCampos = preload("res://scripts/parte3/level_campos.gd")
const Claviceps = preload("res://scripts/parte3/boss_claviceps.gd")
const ClavicepsArt = preload("res://scripts/parte3/claviceps_art.gd")
const Backdrop = preload("res://scripts/parte3/campos_backdrop.gd")
const Props = preload("res://scripts/parte3/campos_props.gd")
const PLANK_HOLD = 0.55      # tábua podre cede depois de pisada por este tempo
const PLANK_RETURN = 3.0

const LILAC = Color("d79be0")
const ERGOT = Color("3b1f4f")
const GOLD = Color("ffd98a")
const WAVE_SPEED = 520.0
const LAND_WAVE_SPEED = 460.0
const SWEEP_SPEED = 900.0
const GRAIN_SPEED = 900.0
const RAIN_TELL = 0.9

var waves: Array = []        # ondas do coro no chão da arena
var grains: Array = []       # grãos de esporão caindo (trilha e arena)
var sweeps: Array = []       # foice rasteira
var rain_marks: Array = []   # marcas lilás da trilha: {x, y, time}
var rain_timers: Array = []
var tell_log: Array = []     # avisos: cue, posição do Telegraph (null = centrado), eco falso e posição real
var movers: Array = []       # plataformas móveis: {rect, kind, offset, period, pause, body, time}
var planks: Array = []       # tábuas podres: {rect, body, shape, state, timer}
var region_index = -1
var corista_taught = false
var calm_playing = false

func _init() -> void:
	Level = LevelCampos
	view_zoom = 1.0   # parte 3: câmera sem o zoom de teste da parte 1
	use_rooms = false   # parte 3 mantém o mapa linear antigo, sem salas
	boss_script = Claviceps
	boss_intro = "CLAVICEPS  ·  o Coro Envenenado"
	boss_death_text = "O CORO SE CALA  ·  o campo volta a respirar"
	boss_pain_cue = "claviceps_dor"
	memory_prompt = "E  ·  escutar o que o campo lembra"
	portal_prompt = "E  ·  entrar na eira do Claviceps"
	map_title = "CAMPOS DE CULTIVO  ·  Tab para voltar"
	map_portal_label = "eira"
	boss_dying_prompt = "O CENTEIO TOMBA"
	boss_silence_text = "O CORO SILENCIA  ·  aproxime-se da luz"
	cordyceps_tells = false
	level_region_audio = AudioCues.PART3_REGION_AUDIO
	arena_audio = {"music": "claviceps", "ambience": "campo", "roar": "claviceps_rugido", "space": "eira"}
	checkpoint = LevelCampos.START

func _ready() -> void:
	super._ready()
	var backdrop = Backdrop.new()
	backdrop.mode = mode
	backdrop.width = Level.WIDTH if mode == "trail" else 1280.0
	backdrop.z_index = -6
	add_child(backdrop)
	# Chão e plataformas próprios da fase substituem o desenho de raízes da floresta.
	for child in get_children():
		if child.get_script() == preload("res://scripts/terrain.gd"):
			child.visible = false
	var props = Props.new()
	props.name = "CamposProps"
	props.mode = mode
	props.level = Level
	props.world = self
	props.z_index = -4
	add_child(props)
	if mode == "trail":
		_build_platforms()
	for i in range(Level.RAIN_FIELDS.size()):
		rain_timers.append(1.2)

func _build_platforms() -> void:
	for data in Level.MOVERS:
		var body = AnimatableBody2D.new()
		body.sync_to_physics = true
		body.collision_layer = 4
		body.collision_mask = 0
		var shape = CollisionShape2D.new()
		var box = RectangleShape2D.new()
		box.size = data.rect.size
		shape.shape = box
		shape.one_way_collision = true
		shape.one_way_collision_margin = 5
		body.add_child(shape)
		body.position = data.rect.get_center()
		add_child(body)
		movers.append({"rect": data.rect, "kind": data.kind, "offset": data.offset, "period": data.period, "pause": data.pause, "body": body, "time": 0.0})
	for rect in Level.PLANKS:
		var body = StaticBody2D.new()
		body.collision_layer = 4
		var shape = CollisionShape2D.new()
		var box = RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.one_way_collision = true
		shape.one_way_collision_margin = 5
		body.add_child(shape)
		body.position = rect.get_center()
		add_child(body)
		planks.append({"rect": rect, "body": body, "shape": shape, "state": "solid", "timer": 0.0})

## Vai e volta com pausa nas pontas (curva suave), em fase com o relógio da fase.
static func mover_progress(time: float, period: float, pause: float) -> float:
	var half = period * 0.5
	var t = fposmod(time, period)
	var leg = clampf((fmod(t, half) - pause * 0.5) / maxf(0.01, half - pause), 0, 1)
	var eased = leg * leg * (3 - 2 * leg)
	return eased if t < half else 1.0 - eased

func _tick_platforms(dt: float) -> void:
	for mover in movers:
		mover.time += dt
		var progress = mover_progress(mover.time, mover.period, mover.pause)
		mover.body.position = mover.rect.get_center() + mover.offset * progress
	for plank in planks:
		match plank.state:
			"solid":
				if _standing_on(plank.rect):
					plank.state = "cracking"
					plank.timer = PLANK_HOLD
					sound.emit("colapso_estalo")
			"cracking":
				plank.timer -= dt
				if plank.timer <= 0:
					plank.state = "broken"
					plank.timer = PLANK_RETURN
					plank.shape.set_deferred("disabled", true)
					burst(plank.rect.get_center(), Color("9a7a58"), 8)
			"broken":
				plank.timer -= dt
				# Só volta se o druida não estiver ocupando o lugar da tábua.
				if plank.timer <= 0 and not plank.rect.grow(24).has_point(player.position):
					plank.state = "solid"
					plank.shape.set_deferred("disabled", false)

func _standing_on(rect: Rect2) -> bool:
	return player.is_on_floor() and player.position.x >= rect.position.x and player.position.x <= rect.end.x and absf(player.position.y - rect.position.y) < 6

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if mode == "trail" and not map_open:
		_tick_platforms(dt)

# ------------------------------------------------------------------ trilha
func _tick_trail(dt: float) -> void:
	super._tick_trail(dt)
	# Nome da região ao entrar nela: cada trecho tem cara e função próprias.
	var index = 0
	for i in range(Level.REGIONS.size()):
		if player.position.x >= float(Level.REGIONS[i]["start"]):
			index = i
	if index != region_index:
		if region_index >= 0:
			toast.emit("—  " + String(Level.REGIONS[index]["name"]).to_upper() + "  —")
		region_index = index
	_tick_rain(dt)
	_tick_grains(dt)

func _enemy_audio(enemy: Dictionary, what: String) -> void:
	var cue = AudioCues.ENEMY_SOUNDS[enemy.kind][what]
	var real = Vector2(enemy.x, enemy.y - 40)
	if what == "tell" and enemy.get("tag", "") == "corista":
		if not corista_taught:
			corista_taught = true
			# Sem texto: o eco mentiroso já é audível e o brilho marca o lado real.
		_lying_tell(cue, 0.65, real, true, -3.0, player.position.x)
		return
	super._enemy_audio(enemy, what)

func _tick_rain(dt: float) -> void:
	for i in range(Level.RAIN_FIELDS.size()):
		var field = Level.RAIN_FIELDS[i]
		if not player.enabled or player.position.x < field.start or player.position.x > field.end:
			rain_timers[i] = minf(rain_timers[i], 1.0)
			continue
		rain_timers[i] -= dt
		if rain_timers[i] > 0:
			continue
		rain_timers[i] = field.period
		var xs: Array[float] = [player.position.x]
		var attempts = 0
		while xs.size() < int(field.count) and attempts < 64:
			attempts += 1
			var x = clampf(player.position.x + rng.randf_range(-300, 300), field.start, field.end)
			var spaced = true
			for other in xs:
				if absf(other - x) < 90:
					spaced = false
			if spaced:
				xs.append(x)
		for x in xs:
			var y = Level.top_surface(x)
			rain_marks.append({"x": roundf(x), "y": y, "time": RAIN_TELL})
			# Cada grão chega à sua marca exatamente no fim do aviso.
			var start_y = camera.position.y - 420
			grains.append({"x": roundf(x), "y": start_y, "target_y": y, "delay": RAIN_TELL - (y - start_y) / GRAIN_SPEED, "hit": false, "landed": false})
		if audio != null:
			audio.telegraph("tell_chuva", RAIN_TELL, Vector2(player.position.x, player.position.y - 200), -2.0)
	for mark in rain_marks:
		mark.time -= dt
	rain_marks = rain_marks.filter(func(m): return m.time > -0.25)

func _tick_grains(dt: float) -> void:
	for grain in grains:
		if grain.delay > 0:
			grain.delay -= dt
			continue
		grain.y = minf(grain.y + GRAIN_SPEED * dt, grain.target_y)
		# Quem está abaixo da superfície onde o grão para (sob um galho) fica protegido.
		var exposed = player.position.y <= grain.target_y + 2
		if exposed and not grain.hit and player.enabled and player.invulnerable <= 0 and absf(player.position.x - grain.x) < 26 and grain.y > player.position.y - 80 and grain.y < player.position.y + 4:
			grain.hit = true
			player.take_damage(1, Vector2(grain.x, grain.y))
			sound.emit("esporao_impacto")
		if grain.y >= grain.target_y:
			grain["landed"] = true
			burst(Vector2(grain.x, grain.target_y - 4), Color("5e3478"), 3)
	grains = grains.filter(func(g): return not g["landed"])

# ------------------------------------------------------------------ arena
func _tick_arena(dt: float) -> void:
	super._tick_arena(dt)
	_tick_grains(dt)
	for wave in waves:
		if wave.delay > 0:
			wave.delay -= dt
			if wave.delay <= 0 and wave.has("sound"):
				sound.emit(wave.sound)
			continue
		wave.x += wave.dir * wave.speed * dt
		if not wave.hit and player.enabled and player.invulnerable <= 0 and absf(player.position.x - wave.x) < 26 and player.position.y > 560:
			wave.hit = true
			player.take_damage(1, Vector2(wave.x, 590))
	waves = waves.filter(func(w): return w.x > -40 and w.x < 1320)
	for sweep in sweeps:
		if sweep.delay > 0:
			sweep.delay -= dt
			continue
		sweep.x += sweep.dir * SWEEP_SPEED * dt
		if not sweep.hit and player.enabled and player.invulnerable <= 0 and absf(player.position.x - sweep.x) < 40 and player.position.y > 545:
			sweep.hit = true
			player.take_damage(1, Vector2(sweep.x, 590))
	sweeps = sweeps.filter(func(s): return s.x > -80 and s.x < 1360)

func _boss_attack(kind: String, target: Vector2, phase: int) -> void:
	_restore_music()
	if not player.enabled:
		return
	match kind:
		"coro":
			var pulses = 1 if phase == 1 else 2
			for i in range(pulses):
				for side in [-1, 1]:
					waves.append({"x": boss.position.x + side * 60, "dir": side, "speed": WAVE_SPEED, "delay": i * 0.8, "hit": false})
		"chuva":
			for x in boss.rain_xs:
				grains.append({"x": x, "y": 40.0, "target_y": 590.0, "delay": 0.0, "hit": false, "landed": false})
		"ceifa":
			var from = boss.sweep_from
			sweeps.append({"x": -40.0 if from < 0 else 1320.0, "dir": -from, "delay": 0.0, "hit": false})
		"salto":
			for side in [-1, 1]:
				var wave = {"x": target.x + side * 50, "dir": side, "speed": LAND_WAVE_SPEED, "delay": Claviceps.LEAP_DURATION, "hit": false}
				if side > 0:
					wave["sound"] = "claviceps_pouso"  # o estrondo soa no pouso, não na decolagem
				waves.append(wave)
		"grande_coro":
			burst(boss.position + Vector2(0, -120), LILAC, 24)
			shake = 6
			var safe = boss.in_safe_zone(player.position.x) or not player.is_on_floor()
			if safe or player.invulnerable > 0:
				# Sem texto: a recuperação do coro já é visível no chefe.
				pass
			else:
				player.take_damage(2, boss.position)
				# Sem texto: a luz dourada segura já é visível no chão.
	if kind != "salto":
		sound.emit(AudioCues.PART3_STRIKES.get(kind, "fase_dois"))

func _boss_tell(_pattern: int, duration: float) -> void:
	var kind = boss.kind()
	var cue = AudioCues.PART3_TELLS.get(kind, "tell_coro")
	if kind == "ceifa":
		var edge = Vector2(0.0 if boss.sweep_from < 0 else 1280.0, 560)
		_lying_tell(cue, duration, edge, boss.phase == 2, -4.0, 640.0)
		return
	var at: Variant = boss.position + Vector2(0, -120)
	if kind in ["chuva", "grande_coro"]:
		at = null
	_log_tell({"cue": cue, "at": at, "decoy": null, "true": at})
	if kind == "grande_coro":
		# Falsa calma (GDD): a trilha vira uma cantiga tranquila; o aviso continua no bus
		# Telegraph com o clímax no golpe, e o pulso visual marca o mesmo instante.
		calm_playing = true
		if audio != null:
			audio.set_music("claviceps_calma", 0.6)
	if audio != null:
		audio.telegraph(cue, duration, at, -4.0)

## Aviso com direção mentirosa sem quebrar a regra do projeto (o bus Telegraph nunca mente):
## o Telegraph toca CENTRADO, com o clímax no golpe, e um eco do coro (bus SFX) canta do lado
## espelhado, no mesmo instante. Com a Lavanda, o eco some e o Telegraph soa do lugar real.
## O eco é espelhado em torno de `pivot_x` (o druida na trilha, o centro da arena na eira),
## a pelo menos 200 px do lugar real, para a mentira ser audível.
func _lying_tell(cue: String, duration: float, real: Vector2, lying: bool, duck: float, pivot_x: float) -> void:
	var entry = {"cue": cue, "at": real, "decoy": null, "true": real}
	if lying and lavanda_time <= 0:
		var offset = real.x - pivot_x
		if absf(offset) < 200:
			offset = 200.0 * (signf(offset) if offset != 0 else 1.0)
		entry["at"] = null
		entry["decoy"] = Vector2(pivot_x - offset, real.y)
	_log_tell(entry)
	if audio == null:
		return
	audio.telegraph(cue, duration, entry["at"], duck)
	if entry["decoy"] != null:
		var climax = float(AudioCues.CUES["coro_eco"].get("climax", 0.0))
		audio.play("coro_eco", entry["decoy"], 0.0, maxf(0.0, climax - duration))

func _log_tell(entry: Dictionary) -> void:
	tell_log.append(entry)
	if tell_log.size() > 64:
		tell_log.pop_front()

func _restore_music() -> void:
	if calm_playing:
		calm_playing = false
		if audio != null:
			audio.set_music("claviceps", 0.3)

func _boss_phase_changed() -> void:
	super._boss_phase_changed()
	waves.clear()
	grains.clear()
	sweeps.clear()
	burst(boss.position + Vector2(0, -200), LILAC, 16)

func _boss_death_started() -> void:
	waves.clear()
	grains.clear()
	sweeps.clear()
	calm_playing = false
	super._boss_death_started()

func _boss_collapse_step(frame: int) -> void:
	if frame in [2, 3, 4]:
		sound.emit("colapso_estalo")
		burst(boss.position + Vector2(0, -12), Color("d6ac52"), 12 if frame == 3 else 6)
		shake = 4 if frame == 3 else 2
	if frame == 5:
		burst(boss.position + Vector2(0, -65), LILAC, 12)

# ------------------------------------------------------------------ desenho
func _draw_memory(memory: Dictionary) -> void:
	var texture = ClavicepsArt.texture("mem_" + memory.object)
	draw_texture_rect(texture, ClavicepsArt.floor_rect("mem_" + memory.object, memory.pos), false)
	# Sinal de interação discreto (sem brilho): três pontos que só aparecem de perto.
	if player != null and player.position.distance_to(memory.pos) < 160:
		var top = ClavicepsArt.floor_rect("mem_" + memory.object, memory.pos).position.y - 16
		for i in range(3):
			var lift = 4 if int(clock * 3) % 3 == i else 0
			draw_rect(Rect2(Vector2(memory.pos.x - 14 + i * 12, top - lift).snapped(Vector2(4, 4)), Vector2(4, 4)), Color("f4e8ca"))

func _draw_enemy(enemy: Dictionary) -> void:
	super._draw_enemy(enemy)
	if enemy.get("tag", "") == "corista":
		# Coroa de esporão: identifica quem canta do lado errado.
		var at = Vector2(enemy.x, enemy.y).snapped(Vector2(2, 2))
		for i in range(3):
			draw_rect(Rect2(at + Vector2(-16 + i * 12, -104 - (i % 2) * 8), Vector2(4, 12)), ERGOT)
			draw_rect(Rect2(at + Vector2(-16 + i * 12, -108 - (i % 2) * 8), Vector2(4, 4)), LILAC)

func _draw_level_extras() -> void:
	if mode == "trail":
		for mark in rain_marks:
			var fill = clampf(1.0 - mark.time / RAIN_TELL, 0, 1)
			_draw_mark(mark.x, mark.y, fill)
	else:
		_draw_arena_tells()
		for wave in waves:
			if wave.delay <= 0:
				for k in range(4):
					draw_rect(Rect2(Vector2(wave.x - 4 - wave.dir * k * 10, 590 - 28 + k * 6).snapped(Vector2(4, 4)), Vector2(8, 28 - k * 6)), LILAC.darkened(k * 0.15))
		for sweep in sweeps:
			var at = Vector2(sweep.x, 574).snapped(Vector2(4, 4))
			draw_rect(Rect2(at + Vector2(-36, 0), Vector2(72, 8)), Color("d6ac52"))
			draw_rect(Rect2(at + Vector2(sweep.dir * 28, -12), Vector2(12, 12)), ERGOT)
			draw_rect(Rect2(at + Vector2(sweep.dir * 36, -20), Vector2(8, 8)), LILAC)
	for grain in grains:
		if mode == "arena":
			_draw_mark(grain.x, grain.target_y, 1.0)
		if grain.delay <= 0:
			var at = Vector2(grain.x, grain.y).snapped(Vector2(4, 4))
			draw_rect(Rect2(at + Vector2(-4, -20), Vector2(8, 20)), ERGOT)
			draw_rect(Rect2(at + Vector2(-4, -24), Vector2(8, 4)), LILAC)
	_draw_rye()
	_draw_lavanda_hint()

func _draw_mark(x: float, y: float, fill: float) -> void:
	var color = LILAC
	color.a = 0.45 + fill * 0.55
	var half = 12 + int(fill * 3) * 4
	draw_rect(Rect2(Vector2(x - half, y - 4).snapped(Vector2(4, 4)), Vector2(half * 2, 4)), color)
	draw_rect(Rect2(Vector2(x - 4, y - 12 - fill * 8).snapped(Vector2(4, 4)), Vector2(8, 8)), color)

func _draw_arena_tells() -> void:
	if boss == null or boss.state != "tell":
		return
	var fill = clampf(1.0 - boss.timer / boss.tell_duration, 0, 1)
	match boss.kind():
		"chuva":
			for x in boss.rain_xs:
				_draw_mark(x, 590, fill)
		"ceifa":
			# Pulso visual verdadeiro: a borda de onde a foice vem pisca no ritmo do golpe.
			var edge = 12.0 if boss.sweep_from < 0 else 1252.0
			var beat = 1.0 if fmod(boss.timer, 0.24) < 0.12 else 0.55
			for i in range(int(2 + fill * 6)):
				var color = LILAC
				color.a = beat
				draw_rect(Rect2(Vector2(edge - 8, 578 - i * 16).snapped(Vector2(4, 4)), Vector2(16, 12)), color)
		"grande_coro":
			for safe in boss.safe_xs:
				var light = GOLD
				light.a = 0.18 + fill * 0.25
				draw_rect(Rect2(Vector2(safe - Claviceps.SAFE_RADIUS, 0), Vector2(Claviceps.SAFE_RADIUS * 2, 590)), light)
				draw_rect(Rect2(Vector2(safe - Claviceps.SAFE_RADIUS, 586), Vector2(Claviceps.SAFE_RADIUS * 2, 4)), GOLD)
			# Três anéis no ritmo real: o último fecha no instante do golpe.
			for beat in range(3):
				var beat_end = boss.tell_duration * (2 - beat) / 3.0
				var span = boss.tell_duration / 3.0
				var t = clampf(1.0 - (boss.timer - beat_end) / span, 0, 1)
				if t <= 0 or t >= 1:
					continue
				var radius = lerpf(420, 40, t)
				for k in range(24):
					var angle = k * TAU / 24
					var at = boss.position + Vector2(0, -120) + Vector2(cos(angle), sin(angle) * 0.6) * radius
					draw_rect(Rect2(at.snapped(Vector2(4, 4)), Vector2(8, 8)), LILAC if beat < 2 else Color.WHITE)

func _draw_rye() -> void:
	# Colmos de centeio à frente do chão próximo da câmera (decoração, sem colisão).
	var left = camera.position.x - 680 if camera != null else 0.0
	var right = left + 1360
	var rects: Array = []
	if mode == "trail":
		# Centeio só na lavoura e na eira (o celeiro tem assoalho; o moinho, pedras).
		for rect in platforms:
			var x = rect.position.x + 1
			if (x >= 2172 and x < 4344) or x >= 6516:
				rects.append(rect)
	else:
		rects.append(Rect2(0, 590, 1280, 200))
	for rect in rects:
		if rect.size.y > 1000:
			continue
		var x = maxf(rect.position.x, left)
		x = ceilf(x / 24.0) * 24.0
		while x < minf(rect.end.x, right):
			var noise = posmod(int(x) * 7919, 97)
			var height = 16 + noise % 4 * 4
			var sway = roundf(sin(clock * 1.6 + x * 0.013) * 1.5) * 4
			var base = Vector2(x + noise % 3 * 4, rect.position.y)
			draw_rect(Rect2(base + Vector2(0, -height), Vector2(4, height)), Color("b08a3c"))
			draw_rect(Rect2(base + Vector2(sway, -height - 8), Vector2(4, 8)), Color("e8c66e"))
			x += 24.0

func _draw_lavanda_hint() -> void:
	if lavanda_time <= 0 or player == null:
		return
	var real_x = INF
	if mode == "arena":
		if boss != null and boss.state == "tell" and boss.kind() == "ceifa":
			real_x = 0.0 if boss.sweep_from < 0 else 1280.0
	else:
		for enemy in enemies:
			if enemy.hp > 0 and enemy.state == "tell" and enemy.get("tag", "") == "corista" and absf(enemy.x - player.position.x) < 700:
				real_x = enemy.x
	if real_x == INF:
		return
	var side = signf(real_x - player.position.x)
	var at = player.position + Vector2(side * 44, -120)
	# Seta lilás (chevron) apontando para o lado real do golpe.
	for i in range(4):
		var offset = Vector2(side * (3 - i) * 8, 0)
		draw_rect(Rect2((at + offset + Vector2(0, -i * 8)).snapped(Vector2(4, 4)), Vector2(8, 8)), Color("b9a2ff"))
		draw_rect(Rect2((at + offset + Vector2(0, i * 8)).snapped(Vector2(4, 4)), Vector2(8, 8)), Color("b9a2ff"))
