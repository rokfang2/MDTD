extends Node2D
## Phalloides & Pantherina, as Irmãs Amanita (GDD v2 §7.4, chefe duplo do paladar/olfato).
## Um só nó para o mundo (mesmo contrato de sinais de scripts/boss.gd), com duas irmãs dentro.
## Elas agem em turnos alternados; quem não age fica em guarda. O druida escolhe quem atacar primeiro:
##  - Phalloides (isca pura): BOTE com aviso curto (o som avisa, o corpo quase não) e ISCA, que
##    planta frutos falsos perto do druida;
##  - Pantherina (confusão, sem intenção letal): VERRUGAS em arco, NUVEM que inverte os controles
##    e OFERTA, que deixa cair dois frutos — um verdadeiro e um falso (ela mente sobre o que solta).
## Quando uma cai (fase II), a outra fica mais rápida e herda um golpe da irmã.
## O mundo (world_mercado.gd) trata golpes, frutos, nuvens e verrugas; aqui ficam turnos e corpos.

const Art = preload("res://scripts/parte4/mercado_art.gd")

signal defeated
signal death_started
signal phase_changed
signal collapse_step(frame: int)
signal cue(text: String)
signal attack(kind: String, target: Vector2, phase: int)
signal tell_started(pattern: int, duration: float)

const SISTER_HP = 110
const PATTERNS = {
	"phalloides": ["bote", "isca"],
	"pantherina": ["verrugas", "nuvem", "oferta"],
}
# Fase II: a sobrevivente herda um golpe da irmã.
const PATTERNS_ALONE = {
	"phalloides": ["bote", "isca", "verrugas"],
	"pantherina": ["verrugas", "nuvem", "bote"],
}
const TELLS = {"bote": 0.55, "isca": 0.8, "verrugas": 0.95, "nuvem": 0.9, "oferta": 0.8}
const STRIKES = {"bote": 0.45, "isca": 0.35, "verrugas": 0.4, "nuvem": 0.4, "oferta": 0.35}
const BOTE_SPEED = 900.0
const DEATH_DURATION = 2.6
const DEATH_FRAME_ENDS = [0.18, 0.46, 0.88, 1.38, 2.0, 2.6]
const BODY_REACH = 70.0

var hp = SISTER_HP * 2
var max_hp = SISTER_HP * 2
var active = false
var phase = 1
var state = "intro"          # intro | fight | phase_shift | dying | defeated
var timer = 1.8
var pattern = -1
var target = Vector2.ZERO
var player: CharacterBody2D
var sprite: Sprite2D
var tell_duration = 1.0
var actor = 0
var clock = 0.0
var death_elapsed = 0.0
var death_frame = 0
var sisters: Array = []
var rng = RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.seed = 4404
	position = Vector2.ZERO
	for data in [["phalloides", 860.0], ["pantherina", 1080.0]]:
		var s = Sprite2D.new()
		s.texture = Art.texture(data[0] + "_idle0")
		s.scale = Vector2.ONE * Art.SCALE
		var material = ShaderMaterial.new()
		material.shader = preload("res://scripts/hit_flash.gdshader")
		s.material = material
		add_child(s)
		sisters.append({"name": data[0], "pos": Vector2(data[1], 590), "hp": SISTER_HP, "state": "guard", "timer": 0.0,
			"kind": "", "cycle": -1, "flash": 0.0, "sprite": s, "dir": -1.0, "goal": data[1], "dead_time": 0.0})
	sprite = sisters[0].sprite
	_place_sprites()

## Índices das irmãs vivas.
func alive() -> Array:
	var out: Array = []
	for i in range(sisters.size()):
		if sisters[i].hp > 0:
			out.append(i)
	return out

## Golpe em preparo da irmã que age (vazio fora do aviso/golpe).
func kind() -> String:
	if sisters.is_empty() or actor >= sisters.size():
		return ""
	return String(sisters[actor].kind)

func acting() -> Dictionary:
	return sisters[actor]

func _frame_name(i: int) -> String:
	var s: Dictionary = sisters[i]
	if s.hp <= 0:
		var frame = death_frame if state in ["dying", "defeated"] and i == actor else 5
		if s.dead_time < 1.2 and state not in ["dying", "defeated"]:
			frame = mini(5, int(s.dead_time / 0.2))
		return "%s_death_%d" % [s.name, frame]
	match String(s.state):
		"tell":
			return s.name + "_tell"
		"strike":
			return s.name + "_strike"
	return "%s_idle%d" % [s.name, int(clock * 3 + (0 if s.name == "phalloides" else 1)) % 2]

func _place_sprites() -> void:
	for i in range(sisters.size()):
		var s = sisters[i]
		var frame = _frame_name(i)
		s.sprite.texture = Art.texture(frame)
		s.sprite.position = Art.floor_rect(frame, s.pos).get_center() - position
		s.sprite.flip_h = s.dir > 0
		s.sprite.material.set_shader_parameter("flash", minf(1, s.flash * 7))
		s.sprite.modulate = Color("ffd0d8") if phase == 2 and s.hp > 0 else (Color(0.75, 0.7, 0.75) if s.hp <= 0 and state != "dying" else Color.WHITE)

func _physics_process(dt: float) -> void:
	clock += dt
	for s in sisters:
		s.flash = maxf(0, s.flash - dt)
		if s.hp <= 0:
			s.dead_time += dt
	if state == "dying" or state == "defeated":
		_tick_death(dt)
		_place_sprites()
		queue_redraw()
		return
	if not active:
		_place_sprites()
		queue_redraw()
		return
	timer -= dt
	match state:
		"intro", "phase_shift":
			if timer <= 0:
				state = "fight"
				_next_turn()
		"fight":
			_tick_sisters(dt)
	_place_sprites()
	queue_redraw()

func _tick_sisters(dt: float) -> void:
	for i in range(sisters.size()):
		var s = sisters[i]
		if s.hp <= 0:
			continue
		if player != null and s.state in ["guard", "tell", "recover"]:
			s.dir = signf(player.position.x - s.pos.x) if absf(player.position.x - s.pos.x) > 8 else s.dir
		if i != actor:
			# Em guarda: anda devagar para não ficar colada à irmã.
			var other = sisters[1 - i]
			var away = signf(s.pos.x - other.pos.x) if other.hp > 0 else 0.0
			if away == 0.0:
				away = 1.0 if s.pos.x < 640 else -1.0
			if other.hp > 0 and absf(s.pos.x - other.pos.x) < 220:
				s.pos.x = clampf(s.pos.x + away * 60 * dt, 120, 1160)
			continue
		s.timer -= dt
		if s.state == "strike" and s.kind == "bote":
			s.pos.x = move_toward(s.pos.x, s.goal, BOTE_SPEED * dt)
		if s.timer > 0:
			continue
		match String(s.state):
			"tell":
				s.state = "strike"
				s.timer = STRIKES[s.kind]
				var at = target
				if s.kind == "bote":
					s.goal = clampf(target.x, 100, 1180)
					at = Vector2(s.goal, 590)
				elif s.kind == "oferta":
					at = s.pos
				attack.emit(String(s.kind), at, phase)
			"strike":
				s.state = "recover"
				s.timer = 1.1 if phase == 1 else 0.85
			"recover":
				s.state = "guard"
				s.kind = ""
				_next_turn()

func _next_turn() -> void:
	var living = alive()
	if living.is_empty():
		return
	if living.size() == 2:
		actor = 1 - actor if pattern >= 0 else 0
	else:
		actor = living[0]
	var s = sisters[actor]
	var list: Array = (PATTERNS if phase == 1 else PATTERNS_ALONE)[s.name]
	s.cycle = (s.cycle + 1) % list.size()
	s.kind = list[s.cycle]
	pattern = s.cycle
	s.state = "tell"
	tell_duration = TELLS[s.kind] * (1.0 if phase == 1 else 0.85)
	s.timer = tell_duration
	target = player.position if player != null else Vector2(640, 590)
	tell_started.emit(pattern, tell_duration)

## Índice da irmã viva mais perto de um ponto (golpes e espinhos acertam a mais próxima).
func nearest(at: Vector2) -> int:
	var best = -1
	for i in range(sisters.size()):
		if sisters[i].hp > 0 and (best < 0 or sisters[i].pos.distance_to(at) < sisters[best].pos.distance_to(at)):
			best = i
	return best

func receive_hit(amount: int) -> void:
	if player != null:
		var i = nearest(player.position)
		if i >= 0:
			hit_sister(i, amount)

func hit_sister(i: int, amount: int) -> void:
	if not active or i < 0 or sisters[i].hp <= 0:
		return
	var s = sisters[i]
	s.hp = maxi(0, s.hp - amount)
	s.flash = 0.13
	hp = 0
	for other in sisters:
		hp += other.hp
	if s.hp > 0:
		return
	s.state = "dead"
	s.dead_time = 0.0
	var living = alive()
	if living.is_empty():
		active = false
		state = "dying"
		actor = i
		position = s.pos
		death_elapsed = 0.0
		death_frame = 0
		death_started.emit()
		collapse_step.emit(0)
	else:
		# A primeira cai: a outra assume, mais rápida, depois de um respiro.
		phase = 2
		state = "phase_shift"
		timer = 0.9
		for k in living:
			sisters[k].state = "guard"
			sisters[k].kind = ""
			sisters[k].cycle = -1
		actor = living[0]
		pattern = -1
		phase_changed.emit()

func _tick_death(dt: float) -> void:
	if state == "defeated":
		return
	death_elapsed = minf(DEATH_DURATION, death_elapsed + dt)
	var next_frame = 0
	while next_frame < DEATH_FRAME_ENDS.size() - 1 and death_elapsed >= DEATH_FRAME_ENDS[next_frame]:
		next_frame += 1
	if next_frame != death_frame:
		death_frame = next_frame
		collapse_step.emit(death_frame)
	if death_elapsed >= DEATH_DURATION:
		state = "defeated"
		defeated.emit()

## Contato com o corpo de uma irmã viva (a guarda também fere: elas são venenosas).
func touching(body: Vector2) -> int:
	if not active or state == "phase_shift":
		return -1
	for i in range(sisters.size()):
		var s = sisters[i]
		if s.hp > 0 and absf(body.x - s.pos.x) < 34 and absf(body.y - (s.pos.y - 70)) < BODY_REACH:
			return i
	return -1

func _draw() -> void:
	if state != "fight":
		return
	var s = sisters[actor]
	if s.state != "tell":
		return
	# Arco de preparo sobre a irmã que vai agir (mesma leitura dos outros chefes).
	var fill = clampf(1.0 - s.timer / tell_duration, 0, 1)
	var color = Color("c8d0a0") if s.name == "phalloides" else Color("e8b0a0")
	var center = s.pos - position + Vector2(0, -150)
	for i in range(16):
		if float(i) / 16 > fill:
			continue
		var angle = -PI + i * PI / 15
		draw_rect(Rect2((center + Vector2(cos(angle), sin(angle)) * 110).snapped(Vector2(4, 4)), Vector2(8, 8)), color)
	if s.kind == "bote":
		# Marca no chão até onde o bote vai (o corpo quase não avisa; o chão e o som avisam).
		var goal = clampf(target.x, 100, 1180) - position.x
		draw_rect(Rect2(Vector2(goal - 24, 586 - position.y).snapped(Vector2(4, 4)), Vector2(48, 4)), Color(0.78, 0.82, 0.62, 0.5 + fill * 0.5))
