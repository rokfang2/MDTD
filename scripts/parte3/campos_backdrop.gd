extends Node2D
## Fundo da parte 3: céu de fim de tarde, colinas de centeio e o moinho ao longe, em blocos
## de 4 px (estilo A). Fica entre o fundo do reino (z -7) e o solo (z -5) e o cobre por inteiro.

var mode = "trail"
var width = 8688.0
var clock = 0.0

const SKY = [Color("2a1b3d"), Color("4a2a52"), Color("7a3f5c"), Color("b8645a"), Color("e09a62")]
const HILL_FAR = Color("5a3a4a")
const HILL_MID = Color("7d5a3e")
const HILL_NEAR = Color("9c7a40")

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
	# Céu em faixas (sem gradiente suave: leitura pixel art).
	for i in range(SKY.size()):
		draw_rect(Rect2(left, -400 + i * 140, 1400, 140 if i < SKY.size() - 1 else 1400), SKY[i])
	# Sol baixo e velado pelo esporão no ar.
	var sun = Vector2(cx + 260 - cx * 0.02, 300).snapped(Vector2(4, 4))
	draw_rect(Rect2(sun + Vector2(-40, -24), Vector2(80, 48)), Color("f2c27a"))
	draw_rect(Rect2(sun + Vector2(-24, -40), Vector2(48, 80)), Color("f2c27a"))
	_hills(cx, 0.15, 360.0, 60.0, HILL_FAR, 0.004)
	_mill(cx)
	_hills(cx, 0.35, 420.0, 44.0, HILL_MID, 0.007)
	_hills(cx, 0.6, 480.0, 30.0, HILL_NEAR, 0.011)
	_landmarks(cx)
	# Pólen e esporão flutuando.
	for i in range(28):
		var x = fposmod(i * 211.0 + clock * (6 + i % 5) - cx * 0.6, 1400.0) + left
		var y = fposmod(i * 97.0 + sin(clock * 0.7 + i) * 20, 520.0) + 40
		draw_rect(Rect2(Vector2(x, y).snapped(Vector2(4, 4)), Vector2(4, 4)), Color(0.85, 0.6, 0.88, 0.35) if i % 3 == 0 else Color(1, 0.86, 0.55, 0.3))

func _hills(cx: float, parallax: float, base_y: float, amplitude: float, color: Color, frequency: float) -> void:
	var left = cx - 700
	var shift = cx * parallax
	var x = floorf(left / 8.0) * 8.0
	while x < cx + 700:
		var u = x - shift
		var h = base_y - amplitude * (0.6 + 0.4 * sin(u * frequency) + 0.25 * sin(u * frequency * 2.7 + 1.3))
		var top = roundf(h / 4.0) * 4.0
		draw_rect(Rect2(x, top, 8, 900), color)
		x += 8.0

func _mill(cx: float) -> void:
	# Moinho distante, parado (o vento parou quando o coro começou).
	# Paralaxe 0,25: fica no centro da tela quando a câmera passa pelo Moinho Silencioso.
	var at = Vector2(cx + (5900.0 - cx) * 0.25, 300.0) if mode == "trail" else Vector2(cx + 380, 300)
	at = at.snapped(Vector2(4, 4))
	var tone = HILL_FAR.darkened(0.25)
	draw_rect(Rect2(at + Vector2(-16, -8), Vector2(32, 72)), tone)
	draw_rect(Rect2(at + Vector2(-12, -20), Vector2(24, 12)), tone)
	for k in range(4):
		var angle = k * PI / 2 + 0.4
		for r in range(1, 9):
			var p = at + Vector2(0, -14) + Vector2(cos(angle), sin(angle)) * r * 8
			draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(8, 4)), tone)

# Silhuetas por região (paralaxe 0,5): cada trecho tem um horizonte próprio.
const LANDMARKS = [
	[300.0, "celeiro"], [1250.0, "celeiro_ruina"], [1900.0, "palheiros"],
	[2700.0, "palheiros"], [3300.0, "cerca"], [4000.0, "palheiros"],
	[4800.0, "casa"], [6300.0, "casa"],
	[6900.0, "estacas"], [7600.0, "arvore"], [8300.0, "estacas"],
]

func _landmarks(cx: float) -> void:
	if mode != "trail":
		_estacas(Vector2(cx - 420, 470), Color("4a2e3c"))
		_estacas(Vector2(cx + 360, 470), Color("4a2e3c"))
		return
	var tone = Color("4a2e3c")
	for item in LANDMARKS:
		var x = item[0] + (cx - item[0]) * 0.5
		if absf(x - cx) > 900:
			continue
		var at = Vector2(x, 476).snapped(Vector2(4, 4))
		match item[1]:
			"celeiro", "celeiro_ruina":
				var ruin = item[1] == "celeiro_ruina"
				draw_rect(Rect2(at + Vector2(-90, -110), Vector2(180, 110)), tone)
				for i in range(12):
					var w = 200 - i * 16
					if ruin and i > 7:
						continue
					draw_rect(Rect2(at + Vector2(-w * 0.5, -110 - i * 8), Vector2(w, 8)), tone)
				draw_rect(Rect2(at + Vector2(-20, -56), Vector2(40, 56)), tone.darkened(0.3))
				if ruin:
					draw_rect(Rect2(at + Vector2(20, -150), Vector2(24, 40)), SKY[3])
			"palheiros":
				for k in range(3):
					var p = at + Vector2(k * 70 - 70, 0)
					for i in range(6):
						var w = 56 - i * 8
						draw_rect(Rect2(p + Vector2(-w * 0.5, -8 - i * 8), Vector2(w, 8)), tone.lightened(0.05))
			"cerca":
				for k in range(10):
					draw_rect(Rect2(at + Vector2(-200 + k * 40, -36), Vector2(8, 36)), tone)
				draw_rect(Rect2(at + Vector2(-200, -28), Vector2(368, 6)), tone)
			"casa":
				draw_rect(Rect2(at + Vector2(-60, -60), Vector2(120, 60)), tone)
				for i in range(8):
					draw_rect(Rect2(at + Vector2(-70 + i * 9, -68 - i * 8), Vector2(140 - i * 18, 8)), tone)
				draw_rect(Rect2(at + Vector2(-12, -40), Vector2(16, 16)), Color("e8a85a"))
			"estacas":
				_estacas(at, tone)
			"arvore":
				draw_rect(Rect2(at + Vector2(-8, -140), Vector2(16, 140)), tone)
				for i in range(5):
					var y = -60 - i * 18
					var side = 1 if i % 2 else -1
					for k in range(6):
						draw_rect(Rect2(at + Vector2(side * (8 + k * 8), y - k * 4), Vector2(8, 4)), tone)

## Estacas de debulha com fitas (a eira onde o coro canta).
func _estacas(at: Vector2, tone: Color) -> void:
	for k in range(4):
		var p = at + Vector2(k * 56 - 84, 0)
		draw_rect(Rect2(p + Vector2(-4, -96), Vector2(8, 96)), tone)
		var flutter = roundf(sin(clock * 2.0 + k) * 2) * 4
		draw_rect(Rect2(p + Vector2(4, -92 + flutter), Vector2(16, 6)), Color("8a4a6a"))
