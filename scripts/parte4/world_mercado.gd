extends "res://scripts/fases/world_salas.gd"
## Parte 4 · Antigo Mercado → Phalloides & Pantherina, as Irmãs Amanita (paladar/olfato).
## O que esta fase acrescenta ao mundo em salas:
##  - FRUTOS: verdadeiros curam 1; iscas ferem 1. Parecem iguais; o cheiro não mente (fumaça
##    dourada reta = verdadeiro, fumaça lilás em onda = isca) e a fungada ao chegar perto soa
##    doce ou azeda. Mesma regra na trilha e na arena (GDD §9: a trilha ensina o chefe);
##  - FOME: na arena (e no porão da trilha) o dash só recarrega acertando um alvo;
##  - o chefe duplo: golpe na irmã mais próxima, contato com qualquer uma, verrugas em arco,
##    nuvem que inverte os controles e frutos plantados (isca) ou oferecidos (um de cada).
## Sem textos narrando golpes (boa prática da main): os avisos são visuais e sonoros.

const LevelMercado = preload("res://scripts/parte4/level_mercado.gd")
const Irmas = preload("res://scripts/parte4/boss_irmas.gd")
const MercadoArt = preload("res://scripts/parte4/mercado_art.gd")
const MercadoProps = preload("res://scripts/parte4/mercado_props.gd")
const Backdrop = preload("res://scripts/parte4/mercado_backdrop.gd")

const LILAC = Color("c8a0e0")
const GOLD = Color("ffd98a")
const WART = Color("efeadb")
const PICK_RADIUS = 36.0
const SNIFF_RADIUS = 170.0
const WART_GRAVITY = 900.0
const CLOUD_RADIUS = 110.0

var fruits: Array = []      # {pos, real, source, life, sniffed, taken}
var warts: Array = []       # {pos, vel, hit}
var clouds: Array = []      # {x, delay, life}
var fruit_log: Array = []   # registro (testes): {real, healed, hurt}
# Frutos da trilha já comidos ("sala:índice"). O Main passa a mesma lista a cada sala, então
# atravessar a borda de novo não renova a cura; ela volta ao morrer ou ao começar o capítulo.
var eaten_fruits: Array = []

func _init() -> void:
	super._init()
	Level = LevelMercado
	room_id = LevelMercado.START_ROOM
	checkpoint_room = LevelMercado.START_ROOM
	checkpoint = LevelMercado.START
	props_script = MercadoProps
	boss_script = Irmas
	boss_intro = "AS IRMÃS AMANITA  ·  Phalloides e Pantherina"
	boss_death_text = "AS IRMÃS SE CALAM  ·  o mercado esvazia de vez"
	boss_pain_cue = "irmas_dor"
	memory_prompt = "E  ·  examinar o que o mercado guardou"
	portal_prompt = "E  ·  entrar no átrio das Irmãs"
	map_title = "ANTIGO MERCADO  ·  Tab para voltar"
	map_portal_label = "átrio"
	boss_dying_prompt = "OS CHAPÉUS TOMBAM"
	boss_silence_text = "O MERCADO SILENCIA  ·  aproxime-se da luz"
	cordyceps_tells = false
	level_region_audio = AudioCues.PART4_REGION_AUDIO
	arena_audio = {"music": "irmas", "ambience": "mercado", "roar": "irmas_rugido", "space": "praca"}

func _ready() -> void:
	super._ready()
	var backdrop = Backdrop.new()
	backdrop.mode = mode
	backdrop.theme = String(room.get("theme", "praca")) if mode == "trail" else "praca"
	backdrop.z_index = -6
	add_child(backdrop)
	if mode == "trail":
		var list: Array = room.get("fruits", [])
		for i in range(list.size()):
			var id = "%s:%d" % [room_id, i]
			if id not in eaten_fruits:
				_add_fruit(list[i]["pos"], bool(list[i]["real"]), "trilha")
				fruits.back()["id"] = id
	elif mode == "arena":
		player.dash_hunger = true
		player.dash_fed = true

func _add_fruit(at: Vector2, real: bool, source: String, life: float = -1.0) -> void:
	fruits.append({"pos": at, "real": real, "source": source, "life": life, "sniffed": false, "taken": false})

# ------------------------------------------------------------------ frutos (trilha e arena)
func _tick_fruits(dt: float) -> void:
	for fruit in fruits:
		if fruit.taken:
			continue
		if fruit.life > 0:
			fruit.life -= dt
			if fruit.life <= 0:
				fruit.taken = true
				burst(fruit.pos + Vector2(0, -12), LILAC if not fruit.real else GOLD, 5)
				continue
		var distance = player.position.distance_to(fruit.pos)
		if not fruit.sniffed and distance < SNIFF_RADIUS:
			fruit.sniffed = true
			if audio != null:
				audio.play("fungada_doce" if fruit.real else "fungada_azeda", fruit.pos + Vector2(0, -20))
		if distance < PICK_RADIUS and player.enabled:
			fruit.taken = true
			if fruit.has("id"):
				eaten_fruits.append(fruit["id"])
			if fruit.real:
				var healed = player.hp < 5
				player.hp = mini(5, player.hp + 1)
				fruit_log.append({"real": true, "healed": healed, "hurt": false})
				burst(fruit.pos + Vector2(0, -16), GOLD, 12)
				sound.emit("fruta_real")
			else:
				var before = player.hp
				player.take_damage(1, fruit.pos)
				# A isca de Pantherina também confunde (sem intenção letal); a de Phalloides só fere.
				if fruit.source == "oferta" and player.hp < before:
					player.inverted = maxf(player.inverted, 1.0)
				fruit_log.append({"real": false, "healed": false, "hurt": player.hp < before})
				burst(fruit.pos + Vector2(0, -16), LILAC, 14)
				sound.emit("fruta_falsa")
	fruits = fruits.filter(func(f): return not f.taken)

func _tick_trail(dt: float) -> void:
	super._tick_trail(dt)
	_tick_fruits(dt)

# ------------------------------------------------------------------ arena
func _tick_arena(dt: float) -> void:
	super._tick_arena(dt)
	_tick_fruits(dt)
	for wart in warts:
		wart.vel.y += WART_GRAVITY * dt
		wart.pos += wart.vel * dt
		if not wart.hit and player.enabled and player.invulnerable <= 0 and wart.pos.distance_to(player.position + Vector2(0, -40)) < 26:
			wart.hit = true
			player.take_damage(1, wart.pos)
		if wart.pos.y >= 588:
			wart.hit = true
			burst(Vector2(wart.pos.x, 586), WART, 4)
	warts = warts.filter(func(w): return not w.hit and w.pos.x > -40 and w.pos.x < 1320)
	for cloud in clouds:
		if cloud.delay > 0:
			cloud.delay -= dt
			continue
		cloud.life -= dt
		if player.enabled and absf(player.position.x - cloud.x) < CLOUD_RADIUS and player.position.y > 590 - CLOUD_RADIUS * 1.3:
			player.inverted = maxf(player.inverted, 0.6)
	clouds = clouds.filter(func(c): return c.life > 0)

func _slash_boss(origin: Vector2, direction: float) -> void:
	for i in range(boss.sisters.size()):
		var s = boss.sisters[i]
		if s.hp <= 0:
			continue
		var diff = s.pos + Vector2(0, -70) - origin
		if absf(diff.y) < 110 and diff.x * direction > 0 and diff.x * direction < Druid.SLASH_REACH + 40:
			boss.hit_sister(i, 12)
			burst(origin + Vector2(direction * 70, 0), Color("e0ffc0"), 12)
			sound.emit("golpe_pesado")
			if s.hp > 0 and int(s.hp / 12.0) % 3 == 0:
				sound.emit("phalloides_dor" if s.name == "phalloides" else "pantherina_dor")
			shake = 3
			_on_hit_landed()
			return

func _boss_touches_player() -> bool:
	var i = boss.touching(player.position + Vector2(0, -38))
	if i >= 0:
		player.take_damage(1, boss.sisters[i].pos)
	return false

func _reflect_to_boss(source: Vector2) -> void:
	var i = boss.nearest(source)
	if i >= 0:
		boss.hit_sister(i, 12)
		burst(boss.sisters[i].pos + Vector2(0, -80), Color("e8506a"), 14)

func _boss_tell(_pattern: int, duration: float) -> void:
	if audio == null:
		return
	var s = boss.acting()
	var at: Variant = s.pos + Vector2(0, -90)
	if s.kind == "oferta":
		at = null
	audio.telegraph(AudioCues.PART4_TELLS.get(String(s.kind), "tell_bote"), duration, at, -4.0)

func _boss_attack(kind: String, target: Vector2, phase: int) -> void:
	if not player.enabled:
		return
	var s = boss.acting()
	match kind:
		"isca":
			# Frutos falsos plantados perto do druida (somem em 8 s).
			for side in [-1, 1]:
				_add_fruit(Vector2(clampf(target.x + side * (110 + rng.randf_range(0, 50)), 60, 1220), 590), false, "isca", 8.0)
		"verrugas":
			var count = 3 if phase == 1 else 5
			for k in range(count):
				var dx = clampf(target.x + (k - (count - 1) * 0.5) * 90, 40, 1240) - s.pos.x
				var flight = 0.9
				warts.append({"pos": s.pos + Vector2(0, -120), "vel": Vector2(dx / flight, -0.5 * WART_GRAVITY * flight + 120 / flight), "hit": false})
		"nuvem":
			clouds.append({"x": clampf(target.x, 100, 1180), "delay": 0.3, "life": 2.5})
		"oferta":
			# Ela "oferece" dois frutos: um verdadeiro e um falso, sem dizer qual é qual.
			var real_left = rng.randf() < 0.5
			for side in [-1, 1]:
				var real = (side < 0) == real_left
				_add_fruit(Vector2(clampf(s.pos.x + side * 130, 60, 1220), 590), real, "oferta", 9.0)
	sound.emit(AudioCues.PART4_STRIKES.get(kind, "fase_dois"))

func _boss_phase_changed() -> void:
	warts.clear()
	clouds.clear()
	fruits = fruits.filter(func(f): return f.real)
	shake = 4
	sound.emit("fase_dois")
	for s in boss.sisters:
		if s.hp > 0:
			burst(s.pos + Vector2(0, -120), Color("e8b0a0"), 16)

func _boss_death_started() -> void:
	warts.clear()
	clouds.clear()
	fruits.clear()
	player.dash_hunger = false
	super._boss_death_started()

func _boss_collapse_step(frame: int) -> void:
	if frame in [2, 3, 4]:
		sound.emit("colapso_estalo")
		burst(boss.position + Vector2(0, -12), WART, 12 if frame == 3 else 6)
		shake = 4 if frame == 3 else 2
	if frame == 5:
		burst(boss.position + Vector2(0, -65), Color("e8506a"), 12)

# ------------------------------------------------------------------ desenho
func _draw_memory(memory: Dictionary) -> void:
	var sprite_name = "mem_" + String(memory.get("object", "placa"))
	draw_texture_rect(MercadoArt.texture(sprite_name), MercadoArt.floor_rect(sprite_name, memory.pos), false)
	if player != null and player.position.distance_to(memory.pos) < 160:
		var top = MercadoArt.floor_rect(sprite_name, memory.pos).position.y - 16
		for i in range(3):
			var lift = 4 if int(clock * 3) % 3 == i else 0
			draw_rect(Rect2(Vector2(memory.pos.x - 14 + i * 12, top - lift).snapped(Vector2(4, 4)), Vector2(4, 4)), Color("f4e8ca"))

func _draw_level_extras() -> void:
	for fruit in fruits:
		var sprite_name = "fruto_real" if fruit.real else "fruto_isca"
		var bob = roundf(sin(clock * 3 + fruit.pos.x) * 1) * 4
		draw_texture_rect(MercadoArt.texture(sprite_name), MercadoArt.floor_rect(sprite_name, fruit.pos + Vector2(0, bob - 4)), false)
		# Cheiro: dourado sobe reto (verdadeiro); lilás serpenteia (isca). É a pista honesta.
		for k in range(4):
			var rise = fposmod(clock * 22 + k * 13, 52)
			var sway = 0.0 if fruit.real else sin(clock * 4 + k * 1.7) * 10
			var color = GOLD if fruit.real else LILAC
			color.a = 0.75 * (1.0 - rise / 52.0)
			draw_rect(Rect2((fruit.pos + Vector2(sway - 2, -30 - rise)).snapped(Vector2(4, 4)), Vector2(4, 4)), color)
	if mode == "arena":
		for wart in warts:
			draw_rect(Rect2((wart.pos - Vector2(6, 6)).snapped(Vector2(4, 4)), Vector2(12, 12)), WART)
			draw_rect(Rect2((wart.pos - Vector2(6, 6)).snapped(Vector2(4, 4)), Vector2(12, 4)), Color.WHITE)
		for cloud in clouds:
			var grow = 1.0 if cloud.delay <= 0 else 1.0 - cloud.delay / 0.3
			for k in range(12):
				var angle = k * TAU / 12 + clock * 0.6
				var r = CLOUD_RADIUS * grow * (0.55 + 0.45 * absf(sin(k * 1.3)))
				var c = Color(0.78, 0.62, 0.88, 0.32 if cloud.delay <= 0 else 0.15)
				draw_rect(Rect2((Vector2(cloud.x, 560) + Vector2(cos(angle), sin(angle) * 0.6) * r).snapped(Vector2(4, 4)) - Vector2(12, 12), Vector2(24, 24)), c)
