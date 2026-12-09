extends CanvasLayer

# Introdução em imagens, exibida ao iniciar uma jornada nova (Start / Novo jogo).
# Cada quadro tem uma ideia visual e poucas linhas, numa caixa de texto no estilo Undertale:
# fundo preto, borda branca, fonte pixel e texto que aparece letra por letra com um "blip".
# Enter / Espaço / Z / E / clique: completa a fala e, depois, avança. Esc: pula a introdução.

signal finished

const FONT_PATH = "res://assets/fonts/press_start_2p.ttf"
const SLIDES = [
	{"image": "res://assets/intro/intro_1_equilibrio.png", "text": "Há muito tempo, as plantas viviam na superfície e a Rede, o micélio, vivia em silêncio sob o solo."},
	{"image": "res://assets/intro/intro_2_ruptura.png", "text": "Mas das profundezas, uma praga fúngica despertou e começou a devorar a floresta."},
	{"image": "res://assets/intro/intro_3_corrupcao.png", "text": "A praga se espalhou pela floresta, corrompendo os sentidos e devorando tudo o que encontrava."},
	{"image": "res://assets/intro/intro_4_refugio.png", "text": "Na escuridão, um único ponto de luz dourada resistiu: um lótus, onde a fé ainda não tinha morrido."},
	{"image": "res://assets/intro/intro_5_esperanca.png", "text": "Os que restaram se reuniram em prece, pedindo à planta ancestral um guerreiro para vingá-los."},
	{"image": "res://assets/intro/Ritual Dourado na Floresta Pixelada.png", "text": "Das preces, ele nasceu. Do lótus, o druida ergueu-se, com uma só pétala e uma só promessa: vingança."},
]
const CHARS_PER_SECOND = 28.0
const PAUSES = {",": 0.2, ".": 0.4, ";": 0.3, "!": 0.4, "?": 0.4}
const FADE_IN = 0.9
const FADE_OUT = 0.5
const INPUT_GUARD = 0.35          # ignora o clique que acabou de abrir a introdução
const FONT_SIZE = 24
const BOX = Rect2(90, 496, 1100, 190)

var index = -1
# Quadros desta sequência: a introdução usa SLIDES; outras cenas (ex.: o dash no Mirante) trocam antes de entrar na árvore.
var slides: Array = SLIDES
var state = "starting"            # starting | fading_in | typing | waiting | fading_out | done
var text = ""
var shown = 0
var wait = 0.0
var blip_count = 0
var age = 0.0
var font: FontFile
var picture: TextureRect
var fade: ColorRect
var box: Panel
var label: Label
var arrow: Label
var hint: Label
var blip: AudioStreamPlayer
var zoom_tween: Tween
var fade_tween: Tween

func _ready() -> void:
	layer = 40
	font = load(FONT_PATH)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE            # pixel nítido, sem suavização
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var black = ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(1280, 720)
	root.add_child(black)
	picture = TextureRect.new()
	picture.size = Vector2(1280, 720)
	picture.pivot_offset = Vector2(640, 360)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # zoom lento sem tremer o pixel
	root.add_child(picture)
	box = Panel.new()
	box.position = BOX.position
	box.size = BOX.size
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.94)
	style.border_color = Color.WHITE
	style.set_border_width_all(6)
	style.set_corner_radius_all(0)
	box.add_theme_stylebox_override("panel", style)
	box.visible = false
	root.add_child(box)
	label = Label.new()
	label.position = Vector2(34, 28)
	label.size = Vector2(BOX.size.x - 68, BOX.size.y - 50)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_constant_override("line_spacing", 16)
	label.visible_characters = 0
	box.add_child(label)
	arrow = Label.new()
	arrow.text = "▼"
	arrow.position = Vector2(BOX.size.x - 62, BOX.size.y - 52)
	arrow.add_theme_font_override("font", font)
	arrow.add_theme_font_size_override("font_size", 20)
	arrow.add_theme_color_override("font_color", Color.WHITE)
	arrow.visible = false
	box.add_child(arrow)
	hint = Label.new()
	hint.text = "ESC  pular"
	hint.position = Vector2(1060, 22)
	hint.add_theme_font_override("font", font)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	hint.add_theme_color_override("font_shadow_color", Color.BLACK)
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(hint)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.size = Vector2(1280, 720)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	blip = AudioStreamPlayer.new()
	blip.stream = _make_blip()
	blip.volume_db = -9.0
	blip.bus = "UI" if AudioServer.get_bus_index("UI") >= 0 else "Master"
	add_child(blip)
	_show_slide(0)

func _make_blip() -> AudioStreamWAV:
	var rate = 22050
	var count = int(rate * 0.05)
	var data = PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var envelope = 1.0 - float(i) / count
		var wave = 1.0 if fmod(float(i) / rate * 560.0, 1.0) < 0.5 else -1.0
		data.encode_s16(i * 2, int(wave * envelope * 0.3 * 32767.0))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func _show_slide(i: int) -> void:
	index = i
	text = slides[i].text
	shown = 0
	wait = 0.0
	blip_count = 0
	label.text = text
	label.visible_characters = 0
	box.visible = false
	arrow.visible = false
	var slide_tex = load(slides[i].image) as Texture2D
	if slide_tex == null:
		push_error("intro: imagem ausente: " + slides[i].image)
	picture.texture = slide_tex
	picture.scale = Vector2.ONE
	if zoom_tween:
		zoom_tween.kill()
	zoom_tween = create_tween()
	zoom_tween.tween_property(picture, "scale", Vector2(1.06, 1.06), 16.0)   # aproximação lenta
	state = "fading_in"
	fade.color.a = 1.0
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_property(fade, "color:a", 0.0, FADE_IN)
	fade_tween.tween_callback(_start_typing)

func _start_typing() -> void:
	if state != "fading_in":
		return
	box.visible = true
	state = "typing"
	wait = 0.25

func _process(dt: float) -> void:
	age += dt
	if state == "typing":
		wait -= dt
		while wait <= 0.0 and shown < text.length():
			shown += 1
			label.visible_characters = shown
			var letter = text[shown - 1]
			if letter != " ":
				blip_count += 1
				if blip_count % 2 == 1:
					blip.pitch_scale = 0.95 + 0.1 * float(blip_count % 3)
					blip.play()
			wait += PAUSES.get(letter, 1.0 / CHARS_PER_SECOND)
		if shown >= text.length():
			state = "waiting"
			arrow.visible = true
	elif state == "waiting":
		arrow.visible = fmod(age, 0.9) < 0.6

func complete_text() -> void:
	# Mostra a fala inteira de uma vez (como o Undertale ao apertar o botão).
	if state == "typing":
		shown = text.length()
		label.visible_characters = shown
		state = "waiting"
		arrow.visible = true

func advance() -> void:
	if age < INPUT_GUARD:
		return
	if state == "fading_in":
		# Antes da caixa aparecer: pula direto para a fala.
		if fade_tween:
			fade_tween.kill()
		fade.color.a = 0.0
		_start_typing()
	elif state == "typing":
		complete_text()
	elif state == "waiting":
		_leave_slide(index + 1)

func _leave_slide(next_index: int) -> void:
	state = "fading_out"
	box.visible = false
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_property(fade, "color:a", 1.0, FADE_OUT)
	if next_index >= slides.size():
		fade_tween.tween_callback(_finish)
	else:
		fade_tween.tween_callback(_show_slide.bind(next_index))

func skip() -> void:
	if state == "done":
		return
	state = "fading_out"
	box.visible = false
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_property(fade, "color:a", 1.0, 0.3)
	fade_tween.tween_callback(_finish)

func _finish() -> void:
	if state == "done":
		return
	state = "done"
	finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if state == "done":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE:
			skip()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_E]:
			advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		get_viewport().set_input_as_handled()
