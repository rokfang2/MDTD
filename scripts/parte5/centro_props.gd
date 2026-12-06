extends "res://scripts/fases/sala_props.gd"
## Chão e plataformas do Centro: solo roxo-escuro atravessado por fios de micélio luminosos,
## anéis concêntricos nas salas dos anéis/ecos e a câmara vermelho-violeta funda.
## Plataformas: chapéus de Amanita (vermelho com pintas) e raízes grossas.

const SOIL = [Color("3a2440"), Color("2e1c36"), Color("44284a")]
const THREAD = Color("78e6d2")
const CAP = Color("c4282c")
const CAP_HI = Color("e85446")
const DOT = Color("f4ecdc")
const ROOT = Color("5a3a44")
const ROOT_HI = Color("8a5a5e")

func _ground_color(gx: int, y: int, rect: Rect2) -> Color:
	var theme = String(room.get("theme", "raiz")) if mode == "trail" else "camara"
	var n = _noise(gx, y)
	var band = (y + int(sin(gx * 0.17) * 2.0) + (n % 3)) / 5
	var color: Color = SOIL[band % SOIL.size()]
	if theme == "camara":
		color = color.lerp(Color("4a1c2c"), 0.45)
	if y < 2:
		color = Color("6a4a7a") if theme != "camara" else Color("7a3a4a")
	elif y < 4:
		color = Color("4e3460")
	# Fios de micélio: curvas finas que brilham (a Rede está viva sob o chão).
	var wave = int(roundf(sin(gx * 0.11 + y * 0.05) * 3.0 + sin(gx * 0.031) * 4.0))
	if y > 4 and (y + wave) % 13 == 0 and n % 5 != 0:
		color = THREAD.darkened(clampf(y / 60.0, 0.1, 0.6))
	if theme == "aneis" and y > 3:
		# Anéis concêntricos que se repetem ao longo do chão.
		var cx = int(rect.position.x / S) + 40
		var d = Vector2(fposmod(gx - cx, 80) - 40, (y - 2) * 1.6).length()
		if int(d) % 9 == 0:
			color = Color("5a3a6a")
	if n > 248:
		color = DOT.darkened(0.5)
	return color.darkened(clampf((y - 12) / 90.0, 0, 0.4))

func _prop_image(kind: String, w: int, depth: int) -> Image:
	var h = maxi(6, depth)
	var image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	match kind:
		"chapeu":
			# Chapéu de Amanita: domo vermelho com pintas, lamelas e um pé até o chão.
			var stem_w = maxi(4, w / 6)
			_rect(image, w / 2 - stem_w / 2, 5, stem_w, h - 5, DOT.darkened(0.08))
			_rect(image, w / 2 - stem_w / 2 + stem_w - 1, 5, 1, h - 5, Color("c4baa6"))
			for x in range(w):
				var t = absf(x - w * 0.5) / (w * 0.5)
				var top = int(t * t * 3)
				_rect(image, x, top, 1, 5 - top, CAP)
				if top == 0 or (x < w * 0.4 and top <= 1):
					_put(image, x, top, CAP_HI)
			_rect(image, 0, 5, w, 1, DOT)                      # lamelas
			for x in range(3, w - 3, 7):
				_put(image, x + (_noise(x, 1) % 3), 2 + _noise(x, 2) % 2, DOT)
		"raiz":
			_rect(image, 0, 0, w, 4, ROOT)
			_rect(image, 0, 0, w, 1, ROOT_HI)
			for x in range(0, w, 9):
				_put(image, x, 2, Color("3a2430"))
			# Raízes que descem até o chão, tortas.
			for x0 in [2, w - 4]:
				var x = x0
				for y in range(4, h):
					x = clampi(x + (1 if _noise(x0, y) % 7 == 0 else (-1 if _noise(x0, y) % 7 == 1 else 0)), 0, w - 2)
					_put(image, x, y, ROOT.darkened(0.15))
					_put(image, x + 1, y, ROOT.darkened(0.35))
			# Fio de micélio pendurado.
			for x in range(5, w - 5, 13):
				for k in range(1 + _noise(x, 5) % 4):
					_put(image, x, 4 + k, THREAD.darkened(0.3))
		_:
			_rect(image, 0, 0, w, 4, ROOT)
	return image

func _draw_mover(canvas: Node2D, mover: Dictionary) -> void:
	var at: Vector2 = mover.body.position - mover.rect.size * 0.5
	var w = mover.rect.size.x
	# Elevador de raiz: uma raiz grossa que cresce do chão e empurra a plataforma.
	var floor_y = 506.0
	canvas.draw_rect(Rect2(at.x + w * 0.5 - 8, at.y + 12, 16, floor_y - at.y - 12), ROOT.darkened(0.2))
	canvas.draw_rect(Rect2(at, Vector2(w, 12)), ROOT)
	canvas.draw_rect(Rect2(at, Vector2(w, 4)), ROOT_HI)
	canvas.draw_rect(Rect2(at + Vector2(0, 12), Vector2(w, 4)), OUT)
	canvas.draw_rect(Rect2(at + Vector2(w * 0.5 - 2, -4), Vector2(4, 4)), THREAD)
