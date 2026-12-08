extends Node2D
## Fundo do Antigo Mercado em blocos de 4 px (estilo A): noite azul-arroxeada, telhados e
## barracas vazias em silhueta, lanternas apagadas e algumas ainda acesas; no porão, parede de
## tijolos com prateleiras. Fica atrás do chão e cobre o fundo da floresta.

var mode = "trail"
var theme = "praca"
var clock = 0.0

const SKY = [Color("161a33"), Color("222443"), Color("33294f"), Color("4a3258"), Color("6a3c5a")]
const ROOF = Color("2a2340")
const ROOF_NEAR = Color("3a2c48")
const LANTERN = Color("f2b860")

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
	if theme == "porao" and mode == "trail":
		_cellar(cx)
		return
	for i in range(SKY.size()):
		draw_rect(Rect2(left, -400 + i * 150, 1400, 150 if i < SKY.size() - 1 else 1400), SKY[i])
	# Estrelas e a lua minguante (fixas, sem granulado).
	for i in range(24):
		var p = Vector2(left + fposmod(i * 263.0 - cx * 0.05, 1400.0), 40 + (i * 71) % 240)
		draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(1, 0.95, 0.85, 0.35 + 0.25 * sin(clock + i)))
	var moon = Vector2(cx - 380 - cx * 0.02, 140).snapped(Vector2(4, 4))
	draw_rect(Rect2(moon, Vector2(48, 48)), Color("f0e2c0"))
	draw_rect(Rect2(moon + Vector2(16, -4), Vector2(44, 48)), SKY[1])
	_roofs(cx, 0.25, 360.0, ROOF, 3)
	_roofs(cx, 0.5, 430.0, ROOF_NEAR, 7)
	_lanterns(cx)

## Telhados e toldos em silhueta: casas de duas águas e barracas com mastro.
func _roofs(cx: float, parallax: float, base_y: float, tone: Color, seed: int) -> void:
	var left = cx - 700
	var spacing = 150.0
	var shift = cx * parallax
	var start = floorf((left - shift) / spacing) - 1
	for k in range(int(start), int(start) + 12):
		var x = k * spacing + shift
		var n = absi((k * 7919 + seed * 31) % 97)
		var w = 90 + n % 50
		var h = 60 + n % 70
		if n % 3 == 0:
			# Barraca: mastro e toldo triangular.
			draw_rect(Rect2(Vector2(x + w * 0.5 - 4, base_y - h - 30), Vector2(8, h + 30)), tone)
			for i in range(6):
				draw_rect(Rect2(Vector2(x + i * 8, base_y - h - 24 + i * 8), Vector2(w - i * 16, 8)), tone)
		else:
			draw_rect(Rect2(Vector2(x, base_y - h), Vector2(w, h + 400)), tone)
			for i in range(7):
				draw_rect(Rect2(Vector2(x - 8 + i * 7, base_y - h - 8 - i * 8), Vector2(w + 16 - i * 14, 8)), tone)
			if n % 4 == 1:
				draw_rect(Rect2(Vector2(x + w * 0.3, base_y - h * 0.6), Vector2(12, 16)), LANTERN.darkened(0.35))

## Lanternas penduradas num varal: a maioria apagada, algumas piscando.
func _lanterns(cx: float) -> void:
	var left = cx - 700
	var y = 250.0
	draw_rect(Rect2(left, y, 1400, 4), Color("4a3a4a"))
	for k in range(int(floorf((left - cx * 0.7) / 120.0)), int(floorf((left - cx * 0.7) / 120.0)) + 14):
		var x = k * 120.0 + cx * 0.7
		var lit = absi(k) % 4 == 1
		var flicker = 0.75 + 0.25 * sin(clock * 6 + k)
		var color = LANTERN if lit else Color("5a4050")
		if lit:
			color.a = flicker
		draw_rect(Rect2(Vector2(x, y + 4).snapped(Vector2(4, 4)), Vector2(4, 12)), Color("4a3a4a"))
		draw_rect(Rect2(Vector2(x - 8, y + 16).snapped(Vector2(4, 4)), Vector2(20, 24)), color)

func _cellar(cx: float) -> void:
	var left = cx - 700
	draw_rect(Rect2(left, -400, 1400, 1400), Color("2a1e24"))
	for row in range(30):
		var y = row * 24.0
		var shift = 24.0 if row % 2 else 0.0
		var x = floorf((left - shift) / 48.0) * 48.0 + shift
		while x < cx + 700:
			draw_rect(Rect2(x + 2, y + 2, 44, 20), Color("3a2a2e") if (int(x / 48) + row) % 3 else Color("33262a"))
			x += 48.0
	# Prateleiras vazias e um feixe de luz vindo do alçapão.
	for k in range(4):
		var p = Vector2(cx - 600 + k * 330, 260 + (k % 2) * 60)
		draw_rect(Rect2(p, Vector2(220, 8)), Color("4a3428"))
	draw_rect(Rect2(840, 0, 90, 600), Color(1, 0.9, 0.7, 0.06))
