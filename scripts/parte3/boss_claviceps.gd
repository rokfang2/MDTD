extends Node2D
## Claviceps, o Coro Envenenado (GDD v2, chefe da audição, parte 3).
## Mesmo contrato de sinais do Cordyceps (scripts/boss.gd): o mundo trata ataques, avisos e colapso.
## Ciclo: coro (ondas no chão) → chuva (grãos de esporão nas marcas) → ceifa (foice rasteira vinda
## de uma borda) → salto (fase I) ou grande coro (fase II, falsa calma).
## Na fase II o som da ceifa vem do lado errado; o pulso visual na borda real nunca mente.

const ClavicepsArt = preload("res://scripts/parte3/claviceps_art.gd")

signal defeated
signal death_started
signal phase_changed
signal collapse_step(frame: int)
signal cue(text: String)
signal attack(kind: String, target: Vector2, phase: int)
signal tell_started(pattern: int, duration: float)

const KINDS_1 = ["coro", "chuva", "ceifa", "salto"]
const KINDS_2 = ["coro", "chuva", "ceifa", "grande_coro"]
const TELLS_1 = [1.0, 1.0, 1.1, 0.9]
const TELLS_2 = [0.85, 0.85, 0.95, 1.8]
const STRIKE_DURATION = 0.5
const LEAP_DURATION = 0.6
const LEAP_HEIGHT = 190.0
const DEATH_DURATION = 2.6
const DEATH_FRAME_ENDS = [0.18, 0.46, 0.88, 1.38, 2.0, 2.6]
const SAFE_RADIUS = 70.0

var hp = 200
var max_hp = 200
var active = false
var phase = 1
var state = "intro"
var timer = 1.8
var pattern = -1
var clock = 0.0
var flash = 0.0
var target = Vector2.ZERO
var player: CharacterBody2D
var sprite: Sprite2D
var tell_duration = 1.0
var strike_duration = STRIKE_DURATION
var death_elapsed = 0.0
var death_frame = 0
# Dados do golpe em preparo, lidos pelo mundo para desenhar marcas verdadeiras.
var rain_xs: Array[float] = []
var sweep_from = 1           # -1: a foice nasce na borda esquerda; 1: na direita
var leap_from = 990.0
var leap_goal = 990.0
var safe_xs: Array[float] = []
var rng = RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.seed = 3313
	sprite = Sprite2D.new()
	sprite.texture = ClavicepsArt.texture("boss_idle0")
	sprite.scale = Vector2.ONE * ClavicepsArt.SCALE
	var material = ShaderMaterial.new()
	material.shader = preload("res://scripts/hit_flash.gdshader")
	sprite.material = material
	add_child(sprite)
	_set_frame("boss_idle0")

func kind() -> String:
	if pattern < 0:
		return ""
	return (KINDS_1 if phase == 1 else KINDS_2)[pattern]

## Pés do quadro (última linha opaca) assentados na origem do nó, sobre o chão da arena.
func _set_frame(frame_name: String) -> void:
	sprite.texture = ClavicepsArt.texture(frame_name)
	var rect = ClavicepsArt.floor_rect(frame_name, Vector2.ZERO)
	sprite.position = rect.get_center()

func _physics_process(dt: float) -> void:
	clock += dt
	flash = maxf(0, flash - dt)
	sprite.material.set_shader_parameter("flash", minf(1, flash * 7))
	if state in ["dying", "defeated"]:
		_tick_death(dt)
		queue_redraw()
		return
	sprite.modulate = Color("e6c8ff") if phase == 2 else Color.WHITE
	var frame_name = "boss_idle%d" % (int(clock * 3) % 2)
	if state == "tell":
		frame_name = "boss_sing"
	elif state == "strike":
		frame_name = "boss_strike"
	_set_frame(frame_name)
	if not active:
		queue_redraw()
		return
	timer -= dt
	if timer <= 0:
		match state:
			"phase_shift":
				state = "recover"
				timer = 0.5
			"intro", "recover":
				_begin_tell()
			"tell":
				state = "strike"
				strike_duration = LEAP_DURATION if kind() == "salto" else STRIKE_DURATION
				timer = strike_duration
				var at = target
				match kind():
					"ceifa":
						at = Vector2(0.0 if sweep_from < 0 else 1280.0, 590)
					"salto":
						at = Vector2(leap_goal, 590)
					"coro", "grande_coro":
						at = position
				attack.emit(kind(), at, phase)
			"strike":
				if kind() == "salto":
					position = Vector2(leap_goal, 590)
				state = "recover"
				timer = 1.2 if phase == 1 else 1.0
				cue.emit("O coro respira. Aproxime-se e ataque.")
	if state == "strike" and kind() == "salto":
		var t = clampf(1.0 - timer / LEAP_DURATION, 0, 1)
		position = Vector2(lerpf(leap_from, leap_goal, t), 590 - sin(t * PI) * LEAP_HEIGHT)
	queue_redraw()

func _begin_tell() -> void:
	state = "tell"
	pattern = (pattern + 1) % 4
	target = player.position
	tell_duration = (TELLS_1 if phase == 1 else TELLS_2)[pattern]
	timer = tell_duration
	sprite.flip_h = target.x > position.x
	match kind():
		"coro":
			cue.emit("CORO  ·  ondas no chão: pule cada uma")
		"chuva":
			rain_xs.clear()
			var count = 5 if phase == 1 else 7
			var spacing = 130.0 if phase == 1 else 112.0
			var center = clampf(target.x + rng.randf_range(-40, 40), 80 + spacing * (count - 1) * 0.5, 1200 - spacing * (count - 1) * 0.5)
			for i in range(count):
				rain_xs.append(roundf(center + (i - (count - 1) * 0.5) * spacing))
			cue.emit("CHUVA DE ESPORÃO  ·  saia das marcas lilás")
		"ceifa":
			# A foice nasce na borda mais distante do druida: há tempo de ver o pulso e pular.
			sweep_from = -1 if target.x > 640 else 1
			if phase == 1:
				cue.emit("CEIFA  ·  pule a foice rasteira")
			else:
				cue.emit("CEIFA  ·  o canto mente: siga o pulso de luz")
		"salto":
			leap_from = position.x
			leap_goal = clampf(target.x, 160, 1120)
			if absf(leap_goal - leap_from) < 200:
				leap_goal = clampf(leap_from + (300 if leap_from < 640 else -300), 160, 1120)
			cue.emit("SALTO  ·  saia da sombra e pule a onda do pouso")
		"grande_coro":
			safe_xs.clear()
			var first = rng.randf_range(140, 560)
			safe_xs.append(roundf(first))
			safe_xs.append(roundf(clampf(first + rng.randf_range(380, 560), 640, 1150)))
			cue.emit("GRANDE CORO  ·  a calma é falsa: luz dourada ou salto no pulso")
	tell_started.emit(pattern, tell_duration)

## Zona segura do grande coro: o druida resiste se estiver numa luz dourada.
func in_safe_zone(x: float) -> bool:
	for safe in safe_xs:
		if absf(x - safe) <= SAFE_RADIUS:
			return true
	return false

func receive_hit(amount: int) -> void:
	if not active or hp <= 0:
		return
	hp = maxi(0, hp - amount)
	flash = 0.13
	if hp == 0:
		active = false
		state = "dying"
		position.y = 590
		death_elapsed = 0.0
		death_frame = 0
		death_started.emit()
		collapse_step.emit(0)
	elif hp <= max_hp / 2 and phase == 1:
		phase = 2
		state = "phase_shift"
		timer = 0.9
		if position.y < 590:
			position = Vector2(leap_goal, 590)
		pattern = -1
		phase_changed.emit()
		cue.emit("FASE II  ·  o coro desafina. O som pode mentir; a luz, não.")
	queue_redraw()

func _tick_death(dt: float) -> void:
	sprite.modulate = Color.WHITE
	if state == "defeated":
		_set_frame("boss_death_5")
		return
	death_elapsed = minf(DEATH_DURATION, death_elapsed + dt)
	var next_frame = 0
	while next_frame < DEATH_FRAME_ENDS.size() - 1 and death_elapsed >= DEATH_FRAME_ENDS[next_frame]:
		next_frame += 1
	if next_frame != death_frame:
		death_frame = next_frame
		collapse_step.emit(death_frame)
	_set_frame("boss_death_%d" % death_frame)
	if death_elapsed >= DEATH_DURATION:
		state = "defeated"
		defeated.emit()

func _draw() -> void:
	if state in ["dying", "defeated"]:
		return
	if state == "phase_shift":
		for i in range(12):
			var at = Vector2((i - 6) * 20, -250 - absf(i - 6) * 8).snapped(Vector2(4, 4))
			draw_rect(Rect2(at, Vector2(8, 8)), Color("d79be0"))
	if state == "tell":
		# Arco de preparo: mesma leitura do Cordyceps, em lilás.
		var fill = clampf(1.0 - timer / tell_duration, 0, 1)
		for i in range(20):
			if float(i) / 20 > fill:
				continue
			var angle = -PI + i * PI / 19
			var at = (Vector2(0, -130) + Vector2(cos(angle) * 150, sin(angle) * 150)).snapped(Vector2(4, 4))
			draw_rect(Rect2(at, Vector2(8, 8)), Color("d79be0"))
		if kind() == "salto":
			# Sombra do pouso no chão, em coordenadas locais.
			var dx = leap_goal - position.x
			for i in range(7):
				draw_rect(Rect2(Vector2(dx - 60 + i * 20, -4).snapped(Vector2(4, 4)), Vector2(12, 4)), Color(0.23, 0.12, 0.31, 0.5 + fill * 0.5))
