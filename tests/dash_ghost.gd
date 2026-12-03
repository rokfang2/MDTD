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
	game.queue_free()
	await frames(2)
	print("RESULT: ",checks-failures,"/",checks," dash ghost checks passed")
	quit(0 if failures == 0 else 1)
