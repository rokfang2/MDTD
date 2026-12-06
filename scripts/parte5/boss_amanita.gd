extends Node2D
## Amanita, Mãe de Todos os Sonhos (GDD v2 §7.5, chefe final, sinestesia).
## Mesmo contrato de sinais de scripts/boss.gd, mais a FALA e a ESCOLHA do §8:
##  - fase I (300→200): delírio de escala (o corpo do druida cresce e encolhe; o hitbox, não);
##  - fase II (200→100): eco de input (o que o druida fez 3 s atrás se repete sozinho);
##  - fase III (<100): sinestesia (leve rotação da arena, escurecimento em pulsos, eco sonoro);
##  - com 20% de vida ela PARA e fala. Atacar interrompe e fecha a janela de poupá-la para sempre;
##    deixar a fala terminar revela a escolha (poupar ou golpear). Com muita percepção (memórias
##    escutadas), a fala é mais longa e vulnerável e há uma visão antes da luta (§5 e §8).
## Golpes: ANEL (onda no chão, pule), ESPOROS de sonho (perseguem devagar; o golpe os desfaz),
## PINTAS (caem nas marcas) e RAIZ (irrompe onde o druida estava, depois da marca).

const Art = preload("res://scripts/parte5/centro_art.gd")

signal defeated
signal death_started
signal phase_changed
signal collapse_step(frame: int)
signal cue(text: String)
signal attack(kind: String, target: Vector2, phase: int)
signal tell_started(pattern: int, duration: float)
signal speech_line(text: String)
signal choice_offered
signal speech_interrupted
signal spared_out
signal speech_started

const KINDS = ["anel", "esporos", "pintas", "raiz"]
const TELLS = [[1.0, 1.0, 1.0, 0.9], [0.9, 0.9, 0.9, 0.8], [0.8, 0.8, 0.8, 0.7]]
const RECOVER = [1.2, 1.0, 0.9]
const STRIKE_DURATION = 0.5
const DEATH_DURATION = 2.6
const DEATH_FRAME_ENDS = [0.18, 0.46, 0.88, 1.38, 2.0, 2.6]
const SPEECH_AT = 60
const LINE_TIME = 3.4
const SPARE_TIME = 2.4

const SPEECH_LOW = [
	"Pare.",
	"Você veio de tão longe para terminar o que as plantas começaram.",
	"Se eu cair, ninguém mais devolve a terra ao reino.",
]
const SPEECH_HIGH = [
	"Pare. Só por um momento.",
	"Você ouviu as memórias. Então sabe quem cruzou a fronteira primeiro.",
	"Nós não atacamos. Só guardamos o que era nosso, e o que morria lá em cima.",
	"Se eu cair, o solo do seu reino apodrece comigo.",
	"Existe outra terra, longe do reino. Deixe a Rede ir para lá.",
	"A escolha é sua, pequena semente.",
]
const VISION = [
	"Uma visão atravessa o amuleto: raízes verdes descendo, cortando fios dourados.",
	"Plantas carregando cestos de cogumelos para o mercado.",
	"A Rede recuando, anel por anel, até este último lugar.",
]

var hp = 300
var max_hp = 300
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
var rain_xs: Array[float] = []
var perception = 0.0          # 0..1, passado pelo mundo
var high_perception = false
var speech: Array = []
var speech_index = 0
var speech_done = false        # a fala terminou (escolha revelada)
var speech_closed = false      # a fala foi interrompida: não há mais como poupar
var death_elapsed = 0.0
var death_frame = 0
var rng = RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.seed = 5505
	position = Vector2(1000, 590)
	sprite = Sprite2D.new()
	sprite.scale = Vector2.ONE * Art.SCALE
	var material = ShaderMaterial.new()
	material.shader = preload("res://scripts/hit_flash.gdshader")
	sprite.material = material
	add_child(sprite)
	_set_frame("amanita_idle0")
	# A percepção vem do mundo (memórias escutadas em toda a jornada / total).
	var parent = get_parent()
	if parent != null and parent.get("perception") != null:
		perception = float(parent.get("perception"))
	high_perception = perception >= 0.6
	if high_perception:
		# Visão antes da luta (só para quem prestou atenção ao mundo).
		state = "vision"
		speech = VISION.duplicate()
		speech_index = 0
		timer = 0.8

func kind() -> String:
	return KINDS[pattern] if pattern >= 0 else ""

func _set_frame(frame_name: String) -> void:
	sprite.texture = Art.texture(frame_name)
	sprite.position = Art.floor_rect(frame_name, Vector2.ZERO).get_center()

func _physics_process(dt: float) -> void:
	clock += dt
	flash = maxf(0, flash - dt)
	sprite.material.set_shader_parameter("flash", minf(1, flash * 7))
	if state in ["dying", "defeated"]:
		_tick_death(dt)
		queue_redraw()
		return
	var frame_name = "amanita_idle%d" % (int(clock * 2.5) % 2)
	match state:
		"tell":
			frame_name = "amanita_tell"
		"strike":
			frame_name = "amanita_strike"
		"speech", "choice", "vision":
			frame_name = "amanita_speak"
	_set_frame(frame_name)
	sprite.modulate = [Color.WHITE, Color("ffd8e8"), Color("e8d0ff")][phase - 1]
	if state == "spared":
		timer -= dt
		var t = clampf(1.0 - timer / SPARE_TIME, 0, 1)
		sprite.modulate.a = 1.0 - t
		sprite.position.y += t * 40
		if timer <= 0:
			state = "gone"
			spared_out.emit()
		return
	if state == "gone" or not active:
		queue_redraw()
		return
	timer -= dt
	if timer > 0:
		queue_redraw()
		return
	match state:
		"vision", "speech":
			if speech_index < speech.size():
				speech_line.emit(String(speech[speech_index]))
				speech_index += 1
				timer = LINE_TIME
			elif state == "vision":
				state = "recover"
				timer = 0.8
			else:
				state = "choice"
				speech_done = true
				choice_offered.emit()
		"phase_shift":
			state = "recover"
			timer = 0.5
		"intro", "recover":
			_begin_tell()
		"tell":
			state = "strike"
			timer = STRIKE_DURATION
			attack.emit(kind(), target if kind() != "anel" else position, phase)
		"strike":
			state = "recover"
			timer = RECOVER[phase - 1]
	queue_redraw()

func _begin_tell() -> void:
	state = "tell"
	pattern = (pattern + 1) % KINDS.size()
	target = player.position if player != null else Vector2(640, 590)
	tell_duration = TELLS[phase - 1][pattern]
	timer = tell_duration
	if kind() == "pintas":
		rain_xs.clear()
		var count = 4 + phase
		var spacing = 120.0
		var center = clampf(target.x, 80 + spacing * (count - 1) * 0.5, 1200 - spacing * (count - 1) * 0.5)
		for i in range(count):
			rain_xs.append(roundf(center + (i - (count - 1) * 0.5) * spacing + rng.randf_range(-12, 12)))
	tell_started.emit(pattern, tell_duration)

func receive_hit(amount: int) -> void:
	if not active or hp <= 0 or state in ["speech", "choice", "vision", "spared", "gone", "phase_shift"]:
		return
	hp = maxi(0, hp - amount)
	flash = 0.13
	if hp == 0:
		_start_death()
		return
	if hp <= SPEECH_AT and not speech_done and not speech_closed:
		# Ela para e fala. Atacar agora fecha a janela de poupá-la.
		state = "speech"
		speech = (SPEECH_HIGH if high_perception else SPEECH_LOW).duplicate()
		speech_index = 0
		timer = 0.6
		speech_started.emit()
		return
	var next_phase = 1 if hp > 200 else (2 if hp > 100 else 3)
	if next_phase != phase:
		phase = next_phase
		state = "phase_shift"
		timer = 0.9
		pattern = -1
		phase_changed.emit()

## O druida atacou durante a fala: a janela de poupá-la se fecha e a luta volta, na fase III.
func interrupt_speech() -> void:
	if state != "speech":
		return
	speech_closed = true
	phase = 3
	state = "phase_shift"
	timer = 0.9
	pattern = -1
	speech_interrupted.emit()

## Escolha revelada: poupar (ela recua para a terra prometida) ou golpear (o fim da Rede).
func choose(spare: bool) -> void:
	if state != "choice":
		return
	if spare:
		state = "spared"
		active = false
		timer = SPARE_TIME
	else:
		hp = 0
		_start_death()

func _start_death() -> void:
	active = false
	state = "dying"
	death_elapsed = 0.0
	death_frame = 0
	death_started.emit()
	collapse_step.emit(0)

func _tick_death(dt: float) -> void:
	if state == "defeated":
		_set_frame("amanita_death_5")
		return
	death_elapsed = minf(DEATH_DURATION, death_elapsed + dt)
	var next_frame = 0
	while next_frame < DEATH_FRAME_ENDS.size() - 1 and death_elapsed >= DEATH_FRAME_ENDS[next_frame]:
		next_frame += 1
	if next_frame != death_frame:
		death_frame = next_frame
		collapse_step.emit(death_frame)
	_set_frame("amanita_death_%d" % death_frame)
	if death_elapsed >= DEATH_DURATION:
		state = "defeated"
		defeated.emit()

func _draw() -> void:
	if state == "tell":
		var fill = clampf(1.0 - timer / tell_duration, 0, 1)
		for i in range(22):
			if float(i) / 22 > fill:
				continue
			var angle = -PI + i * PI / 21
			draw_rect(Rect2((Vector2(0, -170) + Vector2(cos(angle), sin(angle)) * 170).snapped(Vector2(4, 4)), Vector2(8, 8)), Color("78e6d2"))
	if state in ["speech", "choice"]:
		# Halo calmo: ela não ataca enquanto fala.
		for i in range(16):
			var angle = i * TAU / 16 + clock * 0.4
			draw_rect(Rect2((Vector2(0, -190) + Vector2(cos(angle), sin(angle) * 0.5) * 150).snapped(Vector2(4, 4)), Vector2(8, 8)), Color(0.94, 0.66, 0.82, 0.6))
