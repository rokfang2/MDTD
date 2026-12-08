extends Node2D
## Paisagem dos finais (acima do cartão de texto), em blocos de 4 px: no final bom o reino
## floresce e a Rede brilha ao longe; no ruim, a terra endurece e as árvores secam.

var kind = "bom"
var step = 0
var clock = 0.0

func _process(dt: float) -> void:
	clock += dt
	queue_redraw()

func _draw() -> void:
	var area = Rect2(300, 24, 680, 128)
	var good = kind == "bom"
	var sky = Color("3a5a7a") if good else Color("4a4448")
	draw_rect(area, sky)
	draw_rect(Rect2(area.position.x, area.position.y, area.size.x, 4), Color("f4e8ca"))
	draw_rect(Rect2(area.position.x, area.end.y - 4, area.size.x, 4), Color("f4e8ca"))
	# Sol (bom) ou sol velado (ruim).
	draw_rect(Rect2(880, 44, 32, 32), Color("ffd98a") if good else Color("8a8070"))
	# Colinas.
	var x = area.position.x
	while x < area.end.x:
		var h = 30 + sin(x * 0.02) * 10 + sin(x * 0.05) * 6
		var ground = Color("4a8a3a") if good else Color("6a5a4a")
		draw_rect(Rect2(Vector2(x, area.end.y - h).snapped(Vector2(4, 4)), Vector2(8, h)), ground)
		x += 8
	# Árvores: crescem a cada cartão no bom; perdem folhas no ruim.
	for k in range(7):
		var tx = 330 + k * 95
		var base = area.end.y - 34
		draw_rect(Rect2(Vector2(tx, base - 30), Vector2(8, 30)), Color("5a3a24"))
		if good:
			var crown = 18 + step * 8 + int(sin(clock * 2 + k) * 2)
			draw_rect(Rect2(Vector2(tx - crown * 0.5 + 4, base - 30 - crown).snapped(Vector2(4, 4)), Vector2(crown, crown)), Color("6ac24a"))
		else:
			for b in range(3):
				draw_rect(Rect2(Vector2(tx - 12 + b * 12, base - 40 - (b % 2) * 8), Vector2(4, 12)), Color("4a3a30"))
	if good:
		# A Rede, ao longe, num lugar só dela: fios dourados no horizonte.
		for i in range(20):
			draw_rect(Rect2(Vector2(340 + i * 16, area.end.y - 52 + int(sin(clock + i) * 2) * 4).snapped(Vector2(4, 4)), Vector2(8, 4)), Color(1, 0.85, 0.4, 0.7))
	else:
		for i in range(12):
			draw_rect(Rect2(Vector2(330 + i * 55, area.end.y - 10), Vector2(24, 4)), Color("3a3030"))
