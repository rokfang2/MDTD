extends Node2D
## Fundo do Centro em blocos de 4 px: profundezas roxas, silhuetas de Amanitas gigantes,
## fios de micélio luminosos que pulsam devagar e esporos de sonho subindo.

var mode = "trail"
var theme = "raiz"
var clock = 0.0

const DEEP = [Color("120a1c"), Color("1a0f28"), Color("221434"), Color("2a1838")]
const SHAPE = Color("2e1a3a")
const SHAPE_NEAR = Color("3a2046")
const THREAD = Color("78e6d2")

func _process(dt: float) -> void:
	clock += dt
	queue_redraw()

func _view_x() -> float:
	var world = get_parent()
	if world != null and world.get("camera") != null:
		return world.camera.position.x
	return 640.0

func _draw() -> void:
	var cx = _view_x()
	var left = cx - 700
	for i in range(DEEP.size()):
		draw_rect(Rect2(left, -400 + i * 200, 1400, 200 if i < DEEP.size() - 1 else 1400), DEEP[i])
	if theme == "camara":
		draw_rect(Rect2(left, -400, 1400, 1400), Color(0.35, 0.05, 0.12, 0.25))
	_mushrooms(cx, 0.25, 470.0, SHAPE, 260.0, 5)
	_threads(cx)
	_mushrooms(cx, 0.5, 500.0, SHAPE_NEAR, 190.0, 11)
	for i in range(30):
		var x = left + fposmod(i * 173.0 - cx * 0.4, 1400.0)
		var y = fposmod(600 - clock * (10 + i % 6) - i * 47.0, 620.0)
		var c = THREAD if i % 3 else Color("f0a8d0")
		c.a = 0.25 + 0.2 * sin(clock * 2 + i)
		draw_rect(Rect2(Vector2(x, y).snapped(Vector2(4, 4)), Vector2(4, 4)), c)

## Amanitas gigantes em silhueta: pé e chapéu em degraus de 8 px.
func _mushrooms(cx: float, parallax: float, base_y: float, tone: Color, spacing: float, seed: int) -> void:
	var left = cx - 700
	var shift = cx * parallax
	var start = int(floorf((left - shift) / spacing)) - 1
	for k in range(start, start + int(1500 / spacing) + 3):
		var x = k * spacing + shift
		var n = absi((k * 7919 + seed * 131) % 97)
		var h = 120 + n % 140
		var cap = 80 + n % 70
		draw_rect(Rect2(Vector2(x - 10 - n % 8, base_y - h), Vector2(20 + n % 16, h + 400)), tone)
		for i in range(6):
			var w = cap - i * (cap / 6.0)
			draw_rect(Rect2(Vector2(x - w * 0.5, base_y - h - 8 - i * 8), Vector2(w, 8)), tone)
		if n % 3 == 0:
			draw_rect(Rect2(Vector2(x - cap * 0.2, base_y - h - 24), Vector2(8, 4)), tone.lightened(0.15))

## Fios de micélio que cruzam o fundo e pulsam (a Rede respira).
func _threads(cx: float) -> void:
	var left = cx - 700
	for line in range(5):
		var base = 140.0 + line * 90.0
		var pulse = 0.25 + 0.2 * sin(clock * 0.9 + line * 1.3)
		var c = THREAD
		c.a = pulse
		var x = floorf(left / 8.0) * 8.0
		while x < cx + 700:
			var y = base + sin((x - cx * 0.3) * 0.006 + line) * 40
			draw_rect(Rect2(Vector2(x, y).snapped(Vector2(4, 4)), Vector2(8, 4)), c)
			x += 8.0
