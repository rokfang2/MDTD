extends SceneTree

# Combo da espada de lótus: golpe 1, golpe 2, golpe 1... e, se parar no golpe 1,
# a espada se desfaz (pixel_espada_fim) antes de o druida voltar ao idle.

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

func uses_set(player, set_name: String) -> bool:
	return player.sprite.texture in player.hd_frames(set_name)

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.persist_progress = false
	game.start_world("trail")
	await frames(20)
	var player = game.world.player
	player.velocity = Vector2.ZERO

	# Golpe 1, e logo em seguida o golpe 2.
	check(player.try_attack(), "primeiro ataque sai")
	check(player.combo_step == 0, "primeiro ataque é o golpe 1")
	await frames(2)
	check(uses_set(player, "pixel_espada"), "golpe 1 usa os quadros da espada")
	await frames(20)
	player.attack_cooldown = 0
	check(player.try_attack() and player.combo_step == 1, "atacar de novo logo depois é o golpe 2")
	await frames(30)
	player.attack_cooldown = 0
	check(player.try_attack() and player.combo_step == 0, "depois do golpe 2 volta ao golpe 1")

	# Para no golpe 1: a espada se desfaz antes do idle.
	var saw_end = false
	for i in range(60):
		await frames(1)
		if uses_set(player, "pixel_espada_fim"):
			saw_end = true
			break
	check(saw_end, "parar no golpe 1 mostra a espada se desfazendo")
	await frames(40)
	check(not uses_set(player, "pixel_espada_fim") and not uses_set(player, "pixel_espada"), "depois disso ele volta a ficar de pé")

	# Parar no golpe 2 não usa esses quadros (o golpe 2 já termina desfazendo a espada).
	player.attack_cooldown = 0
	player.try_attack()
	await frames(20)
	player.attack_cooldown = 0
	player.try_attack()
	var saw_end_after_2 = false
	for i in range(60):
		await frames(1)
		if uses_set(player, "pixel_espada_fim"):
			saw_end_after_2 = true
	check(player.combo_step == 1 and not saw_end_after_2, "parar no golpe 2 não repete o desfazer do golpe 1")

	game.queue_free()
	await frames(2)
	print("RESULT: ", checks - failures, "/", checks, " sword combo checks passed")
	quit(failures)
