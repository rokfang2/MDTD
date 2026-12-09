extends SceneTree

# A sombra (rastro) do dash precisa ficar junto do personagem nos dois sentidos.
# Bug: ao dar dash para a esquerda a sombra era desenhada uma largura de sprite à direita.

const PixelArt = preload("res://scripts/pixel_art.gd")
var checks = 0
var failures = 0

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func check(value: bool, label: String) -> void:
	checks += 1
	print("PASS: " if value else "FAIL: ", label)
	if not value:
		failures += 1

func span(rect: Rect2) -> Vector2:
	# draw_texture_rect com largura negativa espelha, mas ocupa [position.x, position.x + |largura|].
	return Vector2(rect.position.x, rect.position.x + absf(rect.size.x))

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.persist_progress = false
	game.start_world("trail")
	await frames(2)
	var player = game.world.player
	var texture = PixelArt.motion("dash", 0)
	var right = {"pos": player.position, "life": 0.1, "texture": texture, "flip": false}
	var left = {"pos": player.position, "life": 0.1, "texture": texture, "flip": true}
	var span_right = span(player.ghost_rect(right))
	var span_left = span(player.ghost_rect(left))
	check(is_equal_approx(span_right.x, span_left.x) and is_equal_approx(span_right.y, span_left.y), "sombra do dash para a esquerda ocupa o mesmo lugar do sprite (%s vs %s)" % [span_left, span_right])
	var centre = (span_left.x + span_left.y) * 0.5
	check(absf(centre) < 1.0, "sombra de dash criada na posição do druida fica centrada nele (centro %.1f)" % centre)
	check(player.ghost_rect(left).size.x < 0.0 and player.ghost_rect(right).size.x > 0.0, "só o dash para a esquerda espelha a sombra")
	# Sombra deixada 40 px para a direita do druida (dash para a esquerda): fica ~40 px à direita, não uma largura inteira.
	var trail = {"pos": player.position + Vector2(40,0), "life": 0.1, "texture": texture, "flip": true}
	var trail_centre = (span(player.ghost_rect(trail)).x + span(player.ghost_rect(trail)).y) * 0.5
	check(absf(trail_centre - 40.0) < 1.0, "rastro do dash à esquerda fica a 40 px, perto do personagem (centro %.1f)" % trail_centre)
	# Druida em pixel art: o rastro é o próprio quadro do sprite, no mesmo lugar em que ele estava.
	for dir in [1.0, -1.0]:
		player.velocity = Vector2.ZERO
		player.dash_cooldown = 0
		player.facing = dir
		await frames(4)
		player.ghosts.clear()
		player.try_dash()
		await frames(1)
		var ghost = player.ghosts[0] if not player.ghosts.is_empty() else {}
		var ok = ghost.has("offset")
		var expected = Rect2(ghost.get("pos", Vector2.ZERO) - player.position + ghost.get("offset", Vector2.ZERO), ghost.texture.get_size() if ghost.has("texture") else Vector2.ZERO)
		var got = player.ghost_rect(ghost) if ghost.has("texture") else Rect2()
		var same = is_equal_approx(span(got).x, expected.position.x) and is_equal_approx(span(got).y, expected.end.x) and is_equal_approx(got.position.y, expected.position.y)
		check(ok and same and (got.size.x < 0.0) == (dir < 0.0), "rastro em pixel art é o próprio quadro, no lugar do druida (dash %s)" % ("esquerda" if dir < 0 else "direita"))
		await frames(30)
	game.queue_free()
	await frames(2)
	print("RESULT: ",checks-failures,"/",checks," dash ghost checks passed")
	quit(0 if failures == 0 else 1)
