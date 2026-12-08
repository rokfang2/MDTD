extends SceneTree

# Mapa ampliado em salas: travessia contínua, câmera por sala, rotas altas,
# lótus, mapa, IA e renascimento — tudo por input real no jogo (main.tscn).

const Level = preload("res://scripts/level_data.gd")
var game
var world
var player
var checks = 0
var failures: Array[String] = []
var entered = 0
var collected = ""

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func check(value: bool, message: String) -> void:
	checks += 1
	print("PASS: " if value else "FAIL: ", message)
	if not value:
		failures.append(message)

func interact() -> void:
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	await frames(2)

func walk_point(target: Vector2) -> bool:
	var action = "right" if target.x > player.position.x else "left"
	var jumped = target.y < player.position.y - 10
	Input.action_press(action)
	if jumped:
		Input.action_press("jump")
	for tick in range(180):
		await frames(1)
		if tick == 25:
			Input.action_release("jump")
		if absf(player.position.x - target.x) < 10:
			Input.action_release(action)
		if player.is_on_floor() and absf(player.position.x - target.x) < 25 and absf(player.position.y - target.y) < 5:
			break
	Input.action_release(action)
	Input.action_release("jump")
	await frames(12)
	return player.enabled and player.is_on_floor() and player.position.distance_to(target) < 30

func go_room(id: String, spawn: Vector2, facing: float = 1.0) -> void:
	game.start_room(id, spawn, facing)
	world = game.world
	player = world.player
	player.invulnerable = 100
	await frames(8)

func setup_at(at: Vector2) -> void:
	for action in ["left","right","jump","down","dash","attack","interact"]:
		Input.action_release(action)
	world._cancel_prayer()
	player.restore(at)
	player.invulnerable = 100
	await frames(8)

# Percurso principal dentro de UMA sala, por input, com os pontos de salto da sala.
func travel_room(target: float, room_id: String) -> bool:
	var r = Level.room(room_id)
	var direction = 1.0 if target > player.position.x else -1.0
	var action = "right" if direction > 0 else "left"
	var key = "right" if direction > 0 else "left"
	var jumps: Array = []
	for point in r["jumps"][key]:
		if direction * (point - player.position.x) > 0 and direction * (target - point) > 0:
			jumps.append(point)
	var next_jump = 0
	var held = 0
	Input.action_press(action)
	var changed = false
	for tick in range(5000):
		if game.room_id != room_id or not is_instance_valid(player):
			changed = true
			break
		if next_jump < jumps.size() and direction * (player.position.x - jumps[next_jump]) >= 0 and player.is_on_floor():
			Input.action_press("jump")
			held = 25
			next_jump += 1
		if held > 0:
			held -= 1
			if held == 0:
				Input.action_release("jump")
		await frames(1)
		if game.room_id != room_id or not is_instance_valid(player):
			changed = true
			break
		if direction * (target - player.position.x) < 10 or not player.enabled:
			break
	Input.action_release(action)
	Input.action_release("jump")
	await frames(12)
	if changed:
		return false
	return is_instance_valid(player) and player.enabled and player.is_on_floor() and absf(player.position.x - target) < 25

func exit_room(expected: String, direction: String) -> bool:
	Input.action_press(direction)
	var ok = false
	for i in range(300):
		if game.room_id == expected:
			ok = true
			break
		await frames(1)
	Input.action_release(direction)
	if ok:
		world = game.world
		player = world.player
		player.invulnerable = 100
		await frames(8)
	return ok

func _wait_room(id: String) -> bool:
	for i in range(120):
		if game.world.mode == "trail" and game.room_id == id:
			return true
		await frames(1)
	return game.world.mode == "trail" and game.room_id == id

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(2)
	game.new_game()
	await frames(20)
	# A saída do santuário leva direto à primeira sala.
	game.world.player.position = Vector2(1220, 590)
	await frames(3)
	await interact()
	check(await _wait_room("entrada"), "santuário leva direto à primeira sala")
	world = game.world
	player = world.player
	player.invulnerable = 100
	await frames(8)
	# A borda da entrada continua o mapa (outra sala) em vez de entrar no chefe.
	await setup_at(Vector2(1200, 490))
	Input.action_press("right")
	var changed = false
	for i in range(300):
		if game.room_id == "ponte":
			changed = true
			break
		await frames(1)
	Input.action_release("right")
	check(changed and game.world.mode == "trail", "fim da primeira sala continua o mapa em vez de entrar no chefe")
	world = game.world
	player = world.player
	player.invulnerable = 100
	await frames(8)
	# Travessia contínua dentro da ponte e câmera acompanhando a sala.
	await setup_at(Vector2(950, 506))
	Input.action_press("right")
	await frames(60)
	Input.action_release("right")
	check(player.position.x > 1150 and player.is_on_floor(), "travessia contínua dentro da ponte")
	check(world.camera.position.x > 700, "câmera acompanha a sala além do limite anterior")
	# Salto sobre o vão do poço (o poço embaixo é outra sala, não morte):
	# andar até a beira e só então pular, para pousar além do vão.
	await go_room("poco", Vector2(900, 650), 1.0)
	Input.action_press("right")
	var jumped = false
	for i in range(120):
		if player.position.x >= 990:
			Input.action_press("jump")
			jumped = true
			break
		await frames(1)
	check(jumped, "salto do vão começa na beira do poço")
	await frames(25)
	Input.action_release("jump")
	await frames(35)
	Input.action_release("right")
	await frames(15)
	check(player.position.x > 1150 and player.is_on_floor() and player.enabled and game.room_id == "poco", "salto atravessa o vão do poço sem cair na sala de baixo")
	# Desvio elevado contém memória interativa.
	await go_room("ponte", Vector2(900, 282), 1.0)
	world.memory_found.connect(func(id, _text): collected = id)
	await frames(5)
	await interact()
	check(collected == "bridge", "desvio elevado contém memória interativa")
	game.resume_game()
	await frames(5)
	# Segundo lótus (galerias): oração visível, checkpoint e cura.
	await go_room("galerias", Vector2(260, 578), 1.0)
	await frames(5)
	await interact()
	check(world.player.motion_state == "pray" and world.checkpoint != Vector2(300, 578), "oração visível começa antes de salvar")
	await frames(100)
	check(world.checkpoint == Vector2(300, 578), "segundo lótus guarda checkpoint nas galerias")
	player.hp = 2
	await interact()
	check(player.motion_state == "pray" and player.hp == 2, "lótus já ativado exige nova oração antes de curar")
	await frames(100)
	check(player.hp == 5, "oração repetida conclui cura")
	# Dano cancela a oração no lótus da ponte sem tocar no checkpoint das galerias.
	await go_room("ponte", Vector2(660, 450), 1.0)
	await frames(5)
	await interact()
	player.invulnerable = 0
	player.take_damage(1, Vector2(600, 450))
	player.invulnerable = 100
	await frames(100)
	check(world.checkpoint == Vector2(300, 578) and player.hp == 4 and not world.praying, "dano cancela oração sem salvar nem curar")
	# Subida real pela rota alternativa e retorno pelo outro lado (entrada).
	await go_room("entrada", Vector2(300, 490), 1.0)
	check(await walk_point(Vector2(400, 414)) and await walk_point(Vector2(520, 338)) and await walk_point(Vector2(700, 262)), "entrada oeste alcança rota superior por saltos reais")
	Input.action_press("right")
	await frames(30)
	Input.action_release("right")
	check(player.position.x > 800 and player.is_on_floor() and player.position.y < 265, "rota superior percorre caminho alternativo conectado")
	await setup_at(Vector2(960, 262))
	Input.action_press("down")
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	Input.action_release("down")
	await frames(50)
	check(player.position.y > 430 and player.is_on_floor() and player.enabled, "S + pulo desce pela raiz sem prender o personagem")
	await setup_at(Vector2(1250, 490))
	check(await walk_point(Vector2(1150, 414)) and await walk_point(Vector2(1040, 338)) and await walk_point(Vector2(900, 262)), "entrada leste permite explorar rota superior no sentido contrário")
	# Rotas alternativas acessíveis por input em cada sala.
	for route in [
		{"room": "ponte", "start": Vector2(200, 506), "points": [Vector2(320, 430), Vector2(470, 360), Vector2(900, 282)]},
		{"room": "ponte", "start": Vector2(1600, 466), "points": [Vector2(1540, 430), Vector2(1350, 360), Vector2(900, 282)]},
		{"room": "poco", "start": Vector2(150, 506), "points": [Vector2(250, 430), Vector2(430, 354), Vector2(900, 278)]},
		{"room": "poco", "start": Vector2(1600, 506), "points": [Vector2(1510, 430), Vector2(1320, 354), Vector2(900, 278)]}
	]:
		await go_room(String(route["room"]), route["start"], 1.0)
		var route_ok = true
		for p in route["points"]:
			route_ok = await walk_point(p) and route_ok
		check(route_ok and absf(player.position.y - (282 if String(route["room"]) == "ponte" else 278)) < 3 and player.is_on_floor(), "rota alternativa acessível por input na sala %s a partir de x=%d" % [route["room"], route["start"].x])
	# Consultar o mapa interrompe a movimentação, e fechar devolve controle.
	var before = player.position
	Input.action_press("map")
	await frames(2)
	Input.action_release("map")
	Input.action_press("right")
	await frames(20)
	check(world.map_open and player.position == before, "mapa permite consultar rotas com mundo parado")
	Input.action_release("right")
	Input.action_press("map")
	await frames(2)
	Input.action_release("map")
	check(not world.map_open and player.is_physics_processing(), "fechar mapa devolve o controle")
	# IA de patrulha detecta, avisa, ataca e oferece recuperação (entrada).
	await go_room("entrada", Vector2(130, 490), 1.0)
	var scout = world.enemies[0]
	await setup_at(Vector2(scout.home + 160, scout.y))
	scout.state = "patrol"
	scout.timer = 0
	await frames(2)
	check(scout.state == "tell", "batedor anuncia ataque ao detectar jogador")
	await frames(41)
	check(scout.state == "strike", "batedor executa investida depois do aviso")
	await frames(22)
	check(scout.state == "recover", "investida possui janela de recuperação")
	# Lançador na ponte usa projétil após aviso.
	await go_room("ponte", Vector2(300, 506), 1.0)
	var spitter = world.enemies[2]
	await setup_at(Vector2(spitter.home - 160, spitter.y))
	spitter.state = "patrol"
	spitter.timer = 0
	world.shots.clear()
	await frames(45)
	check(not world.shots.is_empty(), "inimigo lançador usa projétil após aviso")
	# Renascimento no segundo lótus, na sala certa.
	game._respawn()
	await frames(10)
	world = game.world
	player = world.player
	check(game.room_id == "galerias" and absf(player.position.x - 300) < 2 and player.is_on_floor(), "renascimento no segundo lótus em solo válido")
	# Percurso principal completo por input, sala por sala.
	await go_room("entrada", Vector2(130, 490), 1.0)
	var path_ok = true
	for leg in [
		{"room": "entrada", "target": 1220.0, "next": "ponte"},
		{"room": "ponte", "target": 1860.0, "next": "poco"},
		{"room": "poco", "target": 1860.0, "next": "galerias"},
		{"room": "galerias", "target": 1860.0, "next": "copas"},
		{"room": "copas", "target": 1860.0, "next": "vestibulo"}
	]:
		path_ok = await travel_room(leg["target"], leg["room"]) and path_ok
		path_ok = await exit_room(leg["next"], "right") and path_ok
	check(path_ok, "percurso principal inteiro ampliado é atravessável por movimento e saltos")
	check(await travel_room(2500.0, "vestibulo"), "vestíbulo leva ao portal")
	entered = 0
	game.world.entered_arena.connect(func(): entered += 1)
	await interact()
	check(entered == 1, "portal final permite entrar na arena ao fim do mapa ampliado")
	game.queue_free()
	await frames(2)
	print("RESULT: ", checks - failures.size(), "/", checks, " map expansion checks passed")
	quit(0 if failures.is_empty() else 1)
