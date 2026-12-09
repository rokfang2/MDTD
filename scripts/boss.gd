extends Node2D
## Azurescens, a Pele Dormente, pilotando o Hospedeiro (formiga gigante tomada pelo micélio).
## Arte: assets/chefe/ (folhas do Gemini recortadas por docs/arte_ia/27_chefe/recortar.py), desenhada
## em escala 1, ancorada pela formiga (ponta do abdômen e linha dos pés, ver chefe.json).
## Fase II: o Hospedeiro se rompe e Azurescens se ergue de dentro dele.
## Difícil de propósito: ordem sorteada, avisos curtos, punição curta, golpes encadeados na fase II,
## salto do Hospedeiro e mordida em quem fica colado.

signal defeated
signal death_started
signal phase_changed
signal collapse_step(frame: int)
signal cue(text: String)
signal attack(kind: String, target: Vector2, phase: int)
# Início de cada aviso, com a duração real: o áudio alinha o clímax ao golpe.
signal tell_started(pattern: int, duration: float)

const ART_DIR = "res://assets/chefe/"
const ANIMS = ["andar", "raizes", "esporos", "investida", "pulso", "ruptura", "fase2", "morte"]
const BODY_BACK = 165.0          # da ponta do abdômen até o centro do corpo (px do mundo)
# Golpes: 0 raízes, 1 esporos, 2 pulso da Rede, 3 investida, 4 mordida, 5 salto do Hospedeiro.
const TELL_P1 = [0.9, 0.85, 1.0, 0.8, 0.45, 0.85]
const TELL_P2 = [0.7, 0.65, 0.85, 0.6, 0.38, 0.7]
const TELL_SOUND = [0, 1, 2, 3, 3, 0]   # índice em AudioCues.BOSS_TELLS
const STRIKE_DURATION = 0.48
const LEAP_TIME = 0.75
const PHASE_SHIFT = 1.4
const CHAIN_CHANCE = 0.45
const DEATH_DURATION = 2.6
const DEATH_FRAME_ENDS = [0.18, 0.46, 0.88, 1.38, 2.0, 2.6]

var hp = 300
var max_hp = 300
var active = false
var phase = 1
var state = "intro"
var timer = 1.8
var pattern = 0
var clock = 0.0
var flash = 0.0
var target = Vector2.ZERO
var player: CharacterBody2D
var sprite: Sprite2D
var charge_goal = 990.0
var tell_duration = 0.9
var death_elapsed = 0.0
var death_frame = 0
var floor_y = 590.0
var frames = {}
var meta = {}
var bag: Array = []
var chained = false
var leap_from = Vector2.ZERO
var hug_time = 0.0          # quanto tempo o druida ficou colado (mordida)
var bite_cooldown = 0.0

func _ready() -> void:
	meta = JSON.parse_string(FileAccess.get_file_as_string(ART_DIR + "chefe.json"))
	for anim in ANIMS:
		frames[anim] = []
		for i in range(6):
			frames[anim].append(load(ART_DIR + "%s_%d.png" % [anim, i]))
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # pixel grande (4x4), sem suavizar
	var material = ShaderMaterial.new()
	material.shader = preload("res://scripts/hit_flash.gdshader")
	sprite.material = material
	add_child(sprite)
	floor_y = position.y
	_show("andar", 0)

func _show(anim: String, index: int) -> void:
	sprite.texture = frames[anim][clampi(index, 0, 5)]
	var m: Dictionary = meta[anim]
	var center = float(m["ax"]) - BODY_BACK   # x do centro do corpo dentro do quadro
	sprite.position = Vector2(-(float(m["w"]) - center) if sprite.flip_h else -center, -float(m["ay"]))

## Corpo para acerto e contato (o mundo usa isto quando existe).
func body_rect() -> Rect2:
	var height = 200.0 if phase == 1 and state != "phase_shift" else 320.0
	return Rect2(position.x - 165, position.y - height, 330, height)

func _physics_process(dt: float) -> void:
	clock += dt
	flash = maxf(0, flash - dt)
	bite_cooldown = maxf(0, bite_cooldown - dt)
	sprite.material.set_shader_parameter("flash", minf(1, flash * 7))
	if state in ["dying", "defeated"]:
		_tick_death(dt)
		queue_redraw()
		return
	if not active:
		_animate()
		queue_redraw()
		return
	timer -= dt
	if state == "recover":
		# Ficar colado ao Hospedeiro é punido com uma mordida rápida.
		var close = absf(player.position.x - position.x) < 230 and player.position.y > floor_y - 160
		hug_time = hug_time + dt if close else 0.0
		if hug_time > 0.35 and bite_cooldown <= 0:
			hug_time = 0.0
			bite_cooldown = 3.5
			_start_tell(4)
		elif phase == 2 and absf(player.position.x - position.x) > 280:
			# Na fase II ele vai atrás do druida entre os golpes.
			sprite.flip_h = player.position.x > position.x
			position.x = clampf(move_toward(position.x, player.position.x, dt * 85), 170, 1110)
	if timer <= 0:
		match state:
			"phase_shift":
				state = "recover"
				timer = 0.45
			"intro", "recover":
				_start_tell(_next_pattern())
			"tell":
				state = "strike"
				timer = LEAP_TIME if pattern == 5 else STRIKE_DURATION
				leap_from = position
				if pattern == 4:
					attack.emit("bite", position + Vector2(170 * _side(), 0), phase)
				elif pattern != 5:
					attack.emit(["roots", "spores", "invert", "charge"][pattern], target, phase)
			"strike":
				if pattern == 5:
					position.y = floor_y
					attack.emit("quake", position, phase)
				if phase == 2 and not chained and randf() < CHAIN_CHANCE:
					chained = true
					_start_tell(_next_pattern())
				else:
					chained = false
					state = "recover"
					timer = 0.85 if phase == 1 else 0.6
	if state == "strike":
		if pattern == 3:
			position.x = move_toward(position.x, charge_goal, dt * (720 if phase == 1 else 860))
		elif pattern == 5:
			var t = clampf(1.0 - timer / LEAP_TIME, 0, 1)
			position.x = lerpf(leap_from.x, target.x, t)
			position.y = floor_y - sin(PI * t) * 230
	_animate()
	queue_redraw()

func _side() -> float:
	return 1.0 if sprite.flip_h else -1.0

func _next_pattern() -> int:
	if bag.is_empty():
		bag = [0, 1, 2, 3, 5]
		bag.shuffle()
		if bag[0] == pattern and bag.size() > 1:
			bag.push_back(bag.pop_front())
	return bag.pop_front()

func _start_tell(next: int) -> void:
	state = "tell"
	pattern = next
	target = player.position
	if pattern == 3:
		charge_goal = move_toward(position.x, clampf(target.x, 160, 1120), (720 if phase == 1 else 860) * STRIKE_DURATION)
	if pattern == 5:
		target.x = clampf(target.x, 170, 1110)
	if pattern != 4:
		sprite.flip_h = target.x > position.x
	if pattern == 0:
		# A marca precisa anunciar o centro já limitado, antes do golpe.
		target.x = clampf(target.x, 80, 1170)
	tell_duration = (TELL_P1 if phase == 1 else TELL_P2)[pattern] * (0.8 if chained else 1.0)
	timer = tell_duration
	tell_started.emit(TELL_SOUND[pattern], tell_duration)

func _animate() -> void:
	var base = "andar" if phase == 1 else "fase2"
	match state:
		"phase_shift":
			_show("ruptura", int(clampf(1.0 - timer / PHASE_SHIFT, 0, 0.999) * 6))
		"tell":
			var p = clampf(1.0 - timer / tell_duration, 0, 0.999)
			if phase == 2:
				_show("fase2", 1 + int(clock * 10) % 3)   # os fios azuis acendem
			else:
				match pattern:
					3, 4:
						_show("investida", int(p * 2))       # empina e abre as mandíbulas
					_:
						_show(["raizes", "esporos", "pulso", "", "", "raizes"][pattern], int(p * 3))
		"strike":
			var q = clampf(1.0 - timer / (LEAP_TIME if pattern == 5 else STRIKE_DURATION), 0, 0.999)
			if phase == 2:
				_show("fase2", int(clock * 12) % 6)
			else:
				match pattern:
					3, 4, 5:
						_show("investida", 2 + int(clock * 10) % 4)
					_:
						_show(["raizes", "esporos", "pulso"][pattern], 3 + int(q * 3))
		_:
			_show(base, int(clock * 7) % 6)

func receive_hit(amount: int) -> void:
	if not active or hp <= 0:
		return
	hp = maxi(0, hp - amount)
	flash = 0.13
	if hp == 0:
		active = false
		state = "dying"
		position.y = floor_y
		death_elapsed = 0.0
		death_frame = 0
		death_started.emit()
		collapse_step.emit(0)
	elif hp <= max_hp / 2 and phase == 1:
		phase = 2
		state = "phase_shift"
		position.y = floor_y
		chained = false
		timer = PHASE_SHIFT
		phase_changed.emit()
	queue_redraw()

func _tick_death(dt: float) -> void:
	sprite.visible = true
	sprite.modulate = Color.WHITE
	if state == "defeated":
		_show("morte", 5)
		return
	death_elapsed = minf(DEATH_DURATION, death_elapsed + dt)
	var next_frame = 0
	while next_frame < DEATH_FRAME_ENDS.size() - 1 and death_elapsed >= DEATH_FRAME_ENDS[next_frame]:
		next_frame += 1
	if next_frame != death_frame:
		death_frame = next_frame
		collapse_step.emit(death_frame)
	_show("morte", death_frame)
	if death_elapsed >= DEATH_DURATION:
		state = "defeated"
		defeated.emit()

func _draw() -> void:
	if state in ["dying", "defeated"]:
		return
	if state == "phase_shift":
		for i in range(14):
			var at = Vector2((i - 7) * 26, -260 - absf(i - 7) * 10).snapped(Vector2(4, 4))
			draw_rect(Rect2(at, Vector2(8, 8)), Color("7fd8ff"))
	if state == "tell":
		if pattern == 3:
			var end_x = charge_goal
			for x in range(int(minf(position.x, end_x)), int(maxf(position.x, end_x)), 16):
				draw_rect(Rect2(x - position.x, -12, 8, 4), Color("f5a32b"))
		if pattern == 5:
			# Marca do pouso do salto, no chão.
			var land = Vector2(target.x - position.x, floor_y - position.y)
			for i in range(9):
				draw_rect(Rect2(land + Vector2(-130 + i * 32, -6), Vector2(16, 6)), Color("f5a32b"))
		var color = Color("ffb768") if pattern != 1 else Color("82e7ff")
		var fill = clampf(1.0 - timer / tell_duration, 0, 1)
		var top = -190.0 if phase == 1 else -300.0
		for i in range(20):
			if float(i) / 20 > fill:
				continue
			var angle = -PI + i * PI / 19
			var at = (Vector2(0, top * 0.5) + Vector2(cos(angle) * 230, sin(angle) * -top * 0.6)).snapped(Vector2(4, 4))
			draw_rect(Rect2(at, Vector2(8, 8)), color)
