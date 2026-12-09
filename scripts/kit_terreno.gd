extends Node2D
## Chão e plataformas desenhados com um KIT de peças (arte nova da fase 1).
## Só desenho: a colisão continua vindo de level_data (ground e branches).
## As peças estão na grade nativa da arte (assets/textures/kit_<nome>/) e são
## ampliadas para que 1 pixel da arte vire 3 pixels na tela, o mesmo dos fundos,
## qualquer que seja o zoom da câmera.

const KITS = {
	"floresta": {
		"dir": "res://assets/textures/kit_floresta/",
		"walk": 3,             # linha da arte onde o druida pisa (abaixo dela é chão)
		"ponta_esq_top": 21,   # coluna onde começa o topo plano da ponta esquerda
		"ponta_dir_top": 34,   # coluna onde termina o topo plano da ponta direita
		"fundo": Color("29151e"),   # terra funda, abaixo do bloco de chão
		"plat_walk": {"plat_p": 2, "plat_m": 2, "plat_g": 2},
	},
}

var room: Dictionary = {}
var kit_name = "floresta"
var view_zoom = 1.0
var kit: Dictionary
var tex: Dictionary = {}
var S = 3.0   # pixels de mundo por pixel da arte

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Espelhar ao repetir esconde a emenda do bloco de chão.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	kit = KITS[kit_name]
	S = 3.0 / view_zoom
	for name in ["chao", "ponta_esq", "ponta_dir", "plat_p", "plat_m", "plat_g"]:
		tex[name] = load(String(kit["dir"]) + name + ".png") as Texture2D

func _draw() -> void:
	var ground: Array[Rect2] = []
	for rect in room.get("ground", []):
		if not ground.is_empty() and is_equal_approx(ground.back().end.x, rect.position.x) and is_equal_approx(ground.back().position.y, rect.position.y):
			var previous: Rect2 = ground.pop_back()
			ground.append(Rect2(previous.position, Vector2(previous.size.x + rect.size.x, maxf(previous.size.y, rect.size.y))))
		else:
			ground.append(rect)
	# Os mais baixos primeiro: as pontas dos mais altos ficam por cima deles.
	var order = ground.duplicate()
	order.sort_custom(func(a, b): return a.position.y > b.position.y)
	for rect in order:
		_draw_ground(rect)
	for rect in order:
		_draw_ends(rect, ground)
	for rect in room.get("ceiling", []):
		_draw_ground(rect)
	for rect in room.get("branches", []):
		_draw_platform(rect)

func _draw_ground(rect: Rect2) -> void:
	var chao: Texture2D = tex["chao"]
	var top = rect.position.y - float(kit["walk"]) * S
	var block_h = chao.get_height() * S
	# Terra funda até bem abaixo da tela, sob o bloco.
	draw_rect(Rect2(rect.position.x, top + block_h - S, rect.size.x, 1400), kit["fundo"])
	draw_set_transform(Vector2(rect.position.x, top), 0.0, Vector2(S, S))
	draw_texture_rect(chao, Rect2(0, 0, rect.size.x / S, chao.get_height()), true)
	draw_set_transform(Vector2.ZERO)

func _draw_ends(rect: Rect2, ground: Array[Rect2]) -> void:
	var width = float(room.get("width", 1280.0))
	var top = rect.position.y - float(kit["walk"]) * S
	# Ponta à mostra quando o vizinho está mais baixo ou não existe (dentro da sala).
	var left_open = rect.position.x > 0.0
	var right_open = rect.end.x < width
	for other in ground:
		if is_equal_approx(other.end.x, rect.position.x) and other.position.y <= rect.position.y:
			left_open = false
		if is_equal_approx(other.position.x, rect.end.x) and other.position.y <= rect.position.y:
			right_open = false
	if left_open:
		var x = rect.position.x - float(kit["ponta_esq_top"]) * S
		_blit("ponta_esq", Vector2(x, top))
	if right_open:
		var x = rect.end.x - (float(kit["ponta_dir_top"]) + 1.0) * S
		_blit("ponta_dir", Vector2(x, top))

func _draw_platform(rect: Rect2) -> void:
	# Três partes: ponta esquerda e direita da peça, miolo repetido no meio.
	var native = maxi(1, roundi(rect.size.x / S))
	var name = "plat_p" if native <= 60 else ("plat_m" if native <= 90 else "plat_g")
	var t: Texture2D = tex[name]
	var w = t.get_width()
	var h = t.get_height()
	var cap = mini(16, w / 3)
	var top = rect.position.y - float(kit["plat_walk"][name]) * S
	var x = rect.position.x
	draw_set_transform(Vector2(x, top), 0.0, Vector2(S, S))
	if native <= w:
		# Plataforma estreita: a peça inteira, centrada (sem esticar).
		draw_texture(t, Vector2((native - w) / 2.0, 0))
	else:
		draw_texture_rect_region(t, Rect2(0, 0, cap, h), Rect2(0, 0, cap, h))
		var middle = native - cap * 2
		var src = Rect2(cap, 0, w - cap * 2, h)
		var at = cap
		while middle > 0:
			var step = mini(middle, int(src.size.x))
			draw_texture_rect_region(t, Rect2(at, 0, step, h), Rect2(src.position, Vector2(step, h)))
			at += step
			middle -= step
		draw_texture_rect_region(t, Rect2(native - cap, 0, cap, h), Rect2(w - cap, 0, cap, h))
	draw_set_transform(Vector2.ZERO)

func _blit(name: String, at: Vector2) -> void:
	var t: Texture2D = tex[name]
	draw_set_transform(at, 0.0, Vector2(S, S))
	draw_texture(t, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
