extends SceneTree

# Recompensa do chefe: ao derrotá-lo aparece uma LUZ (sem flor). Orar sob a luz faz nascer
# a lótus dourada (mesmo sprite da lótus de salvamento aberta). Só então vem a tela de vitória.

const PixelArt = preload("res://scripts/pixel_art.gd")
var game
var world
var player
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

func _run() -> void:
	# Arte: a lótus dourada é o quadro aberto da lótus branca, só que em ouro.
	var gold = PixelArt.golden_lotus().get_image()
	var white = PixelArt.white_lotus(PixelArt.LOTUS_FRAMES - 1).get_image()
	check(gold.get_size() == white.get_size(), "lótus dourada tem o mesmo tamanho do quadro aberto da branca")
	var same_shape = true
	var gold_pixels = 0
	for y in range(gold.get_height()):
		for x in range(gold.get_width()):
			var g = gold.get_pixel(x,y)
			if (g.a > 0.5) != (white.get_pixel(x,y).a > 0.5):
				same_shape = false
			if g.a > 0.5 and g.r > g.b + 0.25:
				gold_pixels += 1
	check(same_shape, "mesma silhueta (mesmo sprite) da lótus aberta de salvamento")
	check(gold_pixels > 400, "a lótus dourada é de fato dourada (%d px quentes)" % gold_pixels)
	check(PixelArt.foot(PixelArt.golden_lotus()) == PixelArt.LOTUS_BASE_ROW - PixelArt.LOTUS_SINK_ROWS, "a base da lótus dourada também fica no chão")

	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.persist_progress = false
	game.start_world("arena")
	world = game.world
	player = world.player
	await frames(3)
	check(not world.reward_ready and not world.golden_lotus, "antes de derrotar o chefe não há luz nem lótus")
	world.boss.receive_hit(200)   # derrota de verdade: colapso e só depois a luz
	await frames(3)
	check(not world.reward_ready and not world.golden_lotus, "durante o colapso ainda não há luz nem lótus")
	await frames(190)
	check(world.reward_ready and not world.golden_lotus, "ao derrotar o chefe aparece a luz, mas ainda sem a lótus dourada")
	player.restore(world.reward_position + Vector2(-40, 0))
	await frames(8)
	player.invulnerable = 0
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	check(world.praying and not world.golden_lotus, "durante a oração sob a luz a lótus ainda não existe")
	await frames(90)
	check(world.golden_lotus and not world.reward_ready and not world.praying, "orar sob a luz faz nascer a lótus dourada")
	check(game.state != "victory", "a vitória espera a lótus dourada se mostrar")
	await frames(130)
	check(game.state == "victory" and game.flower, "depois de mostrar a lótus dourada vem a vitória")
	game.persist_progress = false
	game.queue_free()
	await frames(2)
	print("RESULT: ",checks-failures,"/",checks," boss golden lotus checks passed")
	quit(0 if failures == 0 else 1)
