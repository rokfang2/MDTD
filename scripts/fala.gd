extends CanvasLayer

# Fala do druida durante o jogo: a mesma caixa da introdução (fundo preto, borda branca,
# fonte pixel, texto letra por letra com "blip"), mas pequena, embaixo, e sem parar o jogo.
# Some sozinha depois de alguns segundos.

const FONT_PATH = "res://assets/fonts/press_start_2p.ttf"
const BOX = Rect2(190, 548, 900, 128)
const CHARS_PER_SECOND = 30.0

var text = ""
var shown = 0.0
var hold = 0.0
var font: FontFile
var box: Panel
var label: Label
var blip: AudioStreamPlayer
var last_count = 0

func _ready() -> void:
	layer = 30
	font = load(FONT_PATH)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	box = Panel.new()
	box.position = BOX.position
	box.size = BOX.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.92)
	style.border_color = Color.WHITE
	style.set_border_width_all(5)
	style.set_corner_radius_all(0)
	box.add_theme_stylebox_override("panel", style)
	add_child(box)
	label = Label.new()
	label.position = Vector2(28, 24)
	label.size = Vector2(BOX.size.x - 56, BOX.size.y - 40)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_constant_override("line_spacing", 12)
	label.visible_characters = 0
	box.add_child(label)
	var Intro = load("res://scripts/intro.gd")
	blip = AudioStreamPlayer.new()
	var maker = Intro.new()
	blip.stream = maker._make_blip()
	maker.free()
	blip.volume_db = -11.0
	blip.bus = "UI" if AudioServer.get_bus_index("UI") >= 0 else "Master"
	add_child(blip)
	box.visible = false

var queue: Array = []

## Várias falas em sequência: cada uma aparece depois que a anterior some.
func say_all(messages: Array, duration: float = 3.5) -> void:
	queue = messages.duplicate()
	say(String(queue.pop_front()), duration)

## Some na hora e esquece o que faltava (cenas com caixa própria, como a do dash).
func stop() -> void:
	queue.clear()
	text = ""
	box.visible = false

func say(message: String, duration: float = 3.5) -> void:
	text = message
	label.text = message
	shown = 0.0
	last_count = 0
	label.visible_characters = 0
	hold = duration
	box.visible = true
	box.modulate.a = 1.0

func _process(dt: float) -> void:
	if not box.visible:
		return
	if shown < text.length():
		shown += dt * CHARS_PER_SECOND
		var count = mini(int(shown), text.length())
		if count > last_count and count % 2 == 0 and text[count - 1] != " ":
			blip.play()
		last_count = count
		label.visible_characters = count
		return
	hold -= dt
	if hold <= 0.0:
		box.modulate.a = maxf(0.0, box.modulate.a - dt * 3.0)
		if box.modulate.a <= 0.0:
			box.visible = false
			if not queue.is_empty():
				say(String(queue.pop_front()), maxf(2.5, label.text.length() / 22.0))
