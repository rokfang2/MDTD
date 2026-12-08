extends SceneTree

# Salas conectadas (Hollow Knight): grafo de salas, transições nas bordas e
# nas zonas, ciclo, sala escondida e sala opcional. A travessia usa input
# real no jogo (main.tscn), com as transições de fade do main.

const Level = preload("res://scripts/level_data.gd")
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

func wait_for(condition: Callable, max_frames: int = 180) -> bool:
	for i in range(max_frames):
		if condition.call():
			return true
		await frames(1)
	return condition.call()

func setup_at(at: Vector2) -> void:
	for action in ["left","right","jump","down","dash","attack","interact"]:
		Input.action_release(action)
	world._cancel_prayer()
	player.restore(at)
	player.invulnerable = 1000
	await frames(8)

func interact() -> void:
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	await frames(2)

func go_room(id: String, spawn: Vector2, facing: float = 1.0) -> void:
	game.start_room(id, spawn, facing)
	world = game.world
	player = world.player
	player.invulnerable = 1000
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
	var success = is_instance_valid(player) and player.enabled and player.is_on_floor() and absf(player.position.x - target) < 25
	if not success and is_instance_valid(player):
		print("ROUTE_FAILURE: room=", room_id, " target=", target, " actual=", player.position, " jump_index=", next_jump)
	return success

func walk_point(target: Vector2) -> bool:
	# Anda até o alvo por input: a direção acompanha a posição atual, pula
	# sempre que o alvo está acima e o druida está no chão (não só no
	# começo da perna — depois de cair num nível mais baixo ele precisa
	# pular de novo), e atravessa o galho para baixo (agachar+pular, como
	# em player.gd) quando o alvo está logo abaixo e o druida está em pé
	# sobre um galho one-way. Sem isso, descer de um galho empilhado sobre
	# outro no mesmo x (topo da escada de fungo/nicho) seria impossível.
	var held = 0
	var dropped = false
	for tick in range(240):
		await frames(1)
		var dx = target.x - player.position.x
		if absf(dx) < 10:
			Input.action_release("left")
			Input.action_release("right")
		elif dx > 0:
			Input.action_release("left")
			Input.action_press("right")
		else:
			Input.action_release("right")
			Input.action_press("left")
		if player.is_on_floor() and target.y > player.position.y + 10 and absf(dx) < 25 and not dropped:
			var r = Level.room(game.room_id)
			for b in r["branches"]:
				if player.position.x > b.position.x and player.position.x < b.end.x and absf(player.position.y - b.position.y) < 1:
					Input.action_press("down")
					Input.action_press("jump")
					await frames(2)
					Input.action_release("jump")
					Input.action_release("down")
					dropped = true
					break
		if player.is_on_floor() and target.y < player.position.y - 10 and held == 0:
			Input.action_press("jump")
			held = 25
		if held > 0:
			held -= 1
			if held == 0:
				Input.action_release("jump")
		if player.is_on_floor() and absf(dx) < 25 and absf(player.position.y - target.y) < 5:
			break
	Input.action_release("left")
	Input.action_release("right")
	Input.action_release("jump")
	await frames(12)
	var success = player.enabled and player.is_on_floor() and player.position.distance_to(target) < 30
	if not success:
		print("LOOP_FAILURE: target=", target, " actual=", player.position)
	return success

# Anda até a borda e espera a transição para a sala esperada.
func exit_room(expected: String, direction: String) -> bool:
	Input.action_press(direction)
	var ok = await wait_for(func(): return game.room_id == expected, 300)
	Input.action_release(direction)
	if ok:
		world = game.world
		player = world.player
		player.invulnerable = 1000
		await frames(8)
	else:
		print("EXIT_FAILURE: expected=", expected, " room=", game.room_id)
	return ok

# Cai no poço (sem pular) e espera a transição para a sala de baixo.
func drop_pit(expected: String) -> bool:
	return await exit_room(expected, "right")

# Sobe do caminho alto (y 278) até a porta no alto: a zona fica ACIMA do
# galho do alçapão (y 202), não sobre ele — andar por cima do galho não
# basta. Anda até o x da porta pulando de novo a cada pouso (o jogo só
# pula no pressionar, segurar não pula de novo) até a transição disparar.
func climb_zone(expected: String, x: float) -> bool:
	var direction = "right" if x > player.position.x else "left"
	Input.action_press(direction)
	var ok = false
	for i in range(8):
		Input.action_press("jump")
		ok = await wait_for(func(): return game.room_id == expected, 30)
		Input.action_release("jump")
		if ok:
			break
		await frames(5)
	Input.action_release(direction)
	if ok:
		world = game.world
		player = world.player
		player.invulnerable = 1000
		await frames(8)
	else:
		print("ZONE_FAILURE: expected=", expected, " room=", game.room_id, " pos=", player.position)
	return ok

func jump_to_x(x: float) -> void:
	var direction = "right" if player.position.x < x else "left"
	Input.action_press(direction)
	Input.action_press("jump")
	for i in range(60):
		if absf(player.position.x - x) < 12:
			Input.action_release(direction)
		await frames(1)
	Input.action_release(direction)
	Input.action_release("jump")
	await frames(5)

# Sobe os degraus do laço da sala atual até a porta no alto da sala de cima.
# A zona fica ACIMA do último galho, não sobre ele: no topo da escada,
# anda até o centro da zona pulando até a transição disparar.
func climb_back(expected: String) -> bool:
	var r = Level.room(game.room_id)
	var loop = r["loops"][0]
	for i in range(1, loop["points"].size()):
		await jump_to_x(loop["points"][i].x)
	var zone_x = 0.0
	for e in r["exits"]:
		if String(e["trigger"]) == "zone":
			zone_x = float(e["zone"].position.x + e["zone"].size.x * 0.5)
	var direction = "right" if zone_x > player.position.x else "left"
	Input.action_press(direction)
	var ok = false
	for i in range(8):
		Input.action_press("jump")
		ok = await wait_for(func(): return game.room_id == expected, 30)
		Input.action_release("jump")
		if ok:
			break
		await frames(5)
	Input.action_release(direction)
	if ok:
		world = game.world
		player = world.player
		player.invulnerable = 1000
		await frames(8)
	else:
		print("CLIMB_FAILURE: expected=", expected, " room=", game.room_id, " pos=", player.position)
	return ok

# Atravessa a sala em direção a target (com os saltos da sala) até cair
# num vão e mudar para a sala esperada. Usado no jardim suspenso, que não
# tem saída de borda: só os dois vãos no chão. Anda sem sair do lugar
# (preso num degrau) também pula, como um jogador faria; perto dos vãos
# não há ponto de salto, para não pular por cima da saída.
func fall_through(expected: String, target: float, room_id: String) -> bool:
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
	var last_x = player.position.x
	var stuck = 0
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
		if player.is_on_floor() and absf(player.position.x - last_x) < 2.0:
			stuck += 1
		else:
			stuck = 0
		last_x = player.position.x
		if stuck >= 12 and held == 0 and player.is_on_floor():
			Input.action_press("jump")
			held = 25
			stuck = 0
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
	var ok = changed and game.room_id == expected
	if ok:
		world = game.world
		player = world.player
		player.invulnerable = 1000
		await frames(8)
	else:
		print("STAIR_FAILURE: expected=", expected, " room=", game.room_id, " pos=", player.position if is_instance_valid(player) else null)
	return ok

func collect_memory(id: String, room_id: String, at: Vector2) -> bool:
	game.start_room(room_id, at, 1.0)
	world = game.world
	player = world.player
	player.invulnerable = 1000
	await frames(8)
	await interact()
	await frames(5)
	var ok = id in game.memories
	if game.state == "memory":
		game.resume_game()
		await frames(5)
	return ok

func metadata_checks() -> void:
	check(Level.ROOMS.size() == 9, "nove salas conectadas")
	check(Level.room_ids() == ["entrada","ponte","poco","fungo","galerias","jardim_alto","copas","nicho","vestibulo"], "salas na ordem da espinha")
	# Grafo conexo por BFS a partir da entrada.
	var seen = {"entrada": true}
	var frontier = ["entrada"]
	while not frontier.is_empty():
		var current = frontier.pop_back()
		for e in Level.room(current)["exits"]:
			var to = String(e["to"])
			if not seen.has(to):
				seen[to] = true
				frontier.append(to)
	check(seen.size() == 9, "grafo conexo: todas as salas alcançáveis a partir da entrada")
	# Cada transição funciona nos dois sentidos.
	var two_way = true
	for r in Level.ROOMS:
		for e in r["exits"]:
			var back = false
			for e2 in Level.room(String(e["to"]))["exits"]:
				if String(e2["to"]) == String(r["id"]):
					back = true
			two_way = two_way and back
	check(two_way, "cada transição funciona nos dois sentidos")
	# Um ciclo: 9 arestas não dirigidas para 9 salas.
	var pairs: Array = []
	for r in Level.ROOMS:
		for e in r["exits"]:
			var pair = [String(r["id"]), String(e["to"])]
			pair.sort()
			var key = pair[0] + "|" + pair[1]
			if key not in pairs:
				pairs.append(key)
	check(pairs.size() == 9, "grafo tem um ciclo (9 arestas para 9 salas)")
	# Sala escondida e sala opcional.
	var nicho = Level.room("nicho")
	check(nicho["exits"].size() == 1 and nicho["memories"].size() == 1 and String(nicho["memories"][0]["id"]) == "canopy", "nicho é sala escondida de saída única, com a memória canopy")
	var fungo = Level.room("fungo")
	check(fungo["exits"].size() == 1 and fungo["memories"].is_empty() and not fungo["enemies"].is_empty(), "fungo é sala opcional de saída única, sem memória")
	# Três lótus em três salas diferentes.
	var lotuses = Level.all_lotuses()
	check(lotuses.size() == 3, "três lótus")
	var lotus_rooms: Array = []
	for l in lotuses:
		lotus_rooms.append(l["room"])
	check(lotus_rooms == ["ponte","galerias","vestibulo"] and lotuses[0]["pos"] == Vector2(700,450) and lotuses[1]["pos"] == Vector2(300,578) and lotuses[2]["pos"] == Vector2(1700,506), "lótus em ponte (700,450), galerias (300,578) e vestíbulo (1700,506)")
	# Oito memórias, mesmos ids, nas salas certas.
	var memories = Level.all_memories()
	var memory_ids: Array = []
	for m in memories:
		memory_ids.append(m["id"])
	check(memory_ids == ["roots","border","bridge","echo","sap","rings","canopy","threshold"], "oito memórias mantêm os ids")
	var memory_spots = {"roots": ["entrada", Vector2(820,444)], "border": ["ponte", Vector2(400,506)], "bridge": ["ponte", Vector2(900,282)], "echo": ["poco", Vector2(900,278)], "sap": ["galerias", Vector2(1200,278)], "rings": ["copas", Vector2(1380,220)], "canopy": ["nicho", Vector2(300,490)], "threshold": ["vestibulo", Vector2(820,298)]}
	var spots_ok = memories.size() == 8
	for m in memories:
		var spot = memory_spots[m["id"]]
		spots_ok = spots_ok and m["room"] == spot[0] and m["pos"] == spot[1]
	check(spots_ok, "memórias reposicionadas nas salas certas")
	# 21 inimigos na ordem histórica.
	var kinds = ["scout","scout","scout","scout","spitter","scout","spitter","scout","spitter","fly","fly","scout","scout","spitter","scout","spitter","fly","scout","scout","spitter","scout"]
	var enemies = Level.all_enemies()
	var order_ok = enemies.size() == kinds.size()
	for i in range(kinds.size()):
		order_ok = order_ok and enemies[i]["kind"] == kinds[i]
	check(order_ok, "21 inimigos mantêm a ordem histórica de tipos")
	# Regras por sala: cadeia de chão, galhos, apoios, distância ao lótus.
	var rooms_ok = true
	for r in Level.ROOMS:
		var ground: Array = r["ground"]
		var branches: Array = r["branches"]
		for i in range(1, ground.size()):
			rooms_ok = rooms_ok and absf(ground[i].position.y - ground[i-1].position.y) <= 90 and ground[i].position.x - ground[i-1].end.x <= 130
		for surface in ground:
			rooms_ok = rooms_ok and surface.position.y <= 650
		for surface in branches:
			rooms_ok = rooms_ok and surface.size.x <= 840
		var room_lotus = r["lotus"]
		for e in r["enemies"]:
			var supported = false
			for surface in ground + branches:
				if e[0] > surface.position.x and e[0] < surface.end.x and e[1] == surface.position.y:
					supported = true
			rooms_ok = rooms_ok and supported
			if room_lotus != null:
				rooms_ok = rooms_ok and Vector2(e[0], e[1]).distance_to(room_lotus) >= 140
		for m in r["memories"]:
			var m_supported = false
			for surface in ground + branches:
				if m["pos"].x > surface.position.x and m["pos"].x < surface.end.x and m["pos"].y == surface.position.y:
					m_supported = true
			rooms_ok = rooms_ok and m_supported
	check(rooms_ok, "cada sala mantém degraus<=90, vãos<=130, fundo<=650, galhos<=840, apoios válidos e inimigos a140px do lótus")
	# Portal só no vestíbulo, no fim da última sala.
	var vestibulo = Level.room("vestibulo")
	check(bool(vestibulo["portal"]) and float(vestibulo["width"]) - 66.0 == 2494.0, "portal no fim do vestíbulo (2494,506)")
	var portal_elsewhere = false
	for r in Level.ROOMS:
		if String(r["id"]) != "vestibulo" and bool(r.get("portal", false)):
			portal_elsewhere = true
	check(not portal_elsewhere, "só o vestíbulo tem portal")
	# Spawns das saídas: bordas caem sobre chão da sala de destino; chegadas
	# verticais caem do topo (descida, com velocidade para baixo, no mesmo
	# x do shaft) ou sobem da boca do poço (subida, com velocidade para
	# cima), com chão/galhos abaixo para pousar. A carência de 0,8 s do jogo
	# impede que um spawn dentro da boca da zona de volta redisparo a saída.
	var spawns_ok = true
	for r in Level.ROOMS:
		for e in r["exits"]:
			var target = Level.room(String(e["to"]))
			var spawn = e["spawn"]
			if String(e["trigger"]) == "left" or String(e["trigger"]) == "right":
				var on_floor = false
				for surface in target["ground"] + target["branches"]:
					if spawn.x > surface.position.x and spawn.x < surface.end.x and spawn.y == surface.position.y:
						on_floor = true
				spawns_ok = spawns_ok and on_floor
			else:
				var below = false
				for surface in target["ground"] + target["branches"]:
					if spawn.x > surface.position.x and spawn.x < surface.end.x and surface.position.y > spawn.y:
						below = true
				spawns_ok = spawns_ok and below and float(e.get("spawn_vy", 0.0)) != 0.0
				if float(e.get("spawn_vy", 0.0)) > 0.0:
					var zone_cx = float(e["zone"].position.x) + float(e["zone"].size.x) * 0.5
					spawns_ok = spawns_ok and spawn.y <= 150.0 and absf(spawn.x - zone_cx) <= 40.0
	check(spawns_ok, "spawns das saídas: bordas sobre chão, verticais com velocidade e pouso abaixo")
	check(Level.REGIONS.size() == 6, "seis regiões continuam")

func _run() -> void:
	print("ISOLATED_USER_DIR: ", OS.get_user_data_dir())
	if not OS.get_user_data_dir().ends_with("MushroomsNewMapRoutesQA"):
		check(false, "ensaio exige namespace MushroomsNewMapRoutesQA")
		quit(1)
		return
	metadata_checks()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(2)
	game.new_game()
	await frames(20)
	check(game.world.mode == "sanctuary", "novo jogo nasce no santuário")
	# A saída do santuário leva direto à primeira sala.
	game.world.player.position = Vector2(1220, 590)
	await frames(3)
	await interact()
	check(await wait_for(func(): return game.world.mode == "trail" and game.room_id == "entrada", 120), "santuário leva direto à entrada verdejante")
	world = game.world
	player = world.player
	player.invulnerable = 1000
	await frames(8)
	# Espinha: entrada -> ponte -> poco -> galerias -> copas -> vestíbulo.
	check(await travel_room(1220.0, "entrada"), "entrada: chão leva à borda direita")
	check(await exit_room("ponte", "right"), "borda direita da entrada entrega a ponte, druida à esquerda")
	check(player.position.x < 200 and player.is_on_floor(), "druida aparece no lado esquerdo da ponte")
	check(await travel_room(1860.0, "ponte"), "ponte: chão leva à borda direita")
	check(await exit_room("poco", "right"), "borda direita da ponte entrega o poço")
	check(await travel_room(1860.0, "poco"), "poço: chão e salto do vão levam à borda direita")
	check(await exit_room("galerias", "right"), "borda direita do poço entrega as galerias")
	check(await travel_room(1860.0, "galerias"), "galerias: chão leva à borda direita")
	check(await exit_room("copas", "right"), "borda direita das galerias entrega as copas")
	check(await travel_room(1860.0, "copas"), "copas: chão e salto do vão levam à borda direita")
	check(await exit_room("vestibulo", "right"), "borda direita das copas entrega o vestíbulo")
	check(await travel_room(2500.0, "vestibulo"), "vestíbulo: chão leva ao portal")
	await interact()
	check(await wait_for(func(): return game.world.mode == "arena", 60), "interação no portal do vestíbulo entrega acesso ao altar do ninho")
	# Retorno pela espinha, sala por sala, aparecendo no lado direito.
	await go_room("vestibulo", Vector2(2400, 506), -1.0)
	check(await travel_room(60.0, "vestibulo"), "vestíbulo: retorno à borda esquerda")
	check(await exit_room("copas", "left"), "borda esquerda do vestíbulo volta às copas, druida à direita")
	check(player.position.x > 1700 and player.is_on_floor(), "druida aparece no lado direito das copas")
	check(await travel_room(60.0, "copas"), "copas: retorno à borda esquerda")
	check(await exit_room("galerias", "left"), "borda esquerda das copas volta às galerias")
	check(await travel_room(60.0, "galerias"), "galerias: retorno à borda esquerda")
	check(await exit_room("poco", "left"), "borda esquerda das galerias volta ao poço")
	check(await travel_room(60.0, "poco"), "poço: retorno à borda esquerda")
	check(await exit_room("ponte", "left"), "borda esquerda do poço volta à ponte")
	check(await travel_room(60.0, "ponte"), "ponte: retorno à borda esquerda")
	check(await exit_room("entrada", "left"), "borda esquerda da ponte volta à entrada")
	check(player.position.distance_to(Vector2(1200, 490)) < 30, "druida aparece no lado direito da entrada")
	# Ciclo: galerias -> jardim_alto -> copas -> jardim_alto -> galerias.
	# O jardim não tem borda: atravessa-se de um vão ao outro, e cada
	# chegada cai do topo (descida) ou sobe da boca do poço (subida), no
	# mesmo x de onde saiu — nunca no meio de um chão aberto.
	await go_room("galerias", Vector2(200, 506), 1.0)
	check(await walk_point(Vector2(260, 430)) and await walk_point(Vector2(480, 354)) and await walk_point(Vector2(700, 278)), "galerias: escada oeste alcança o caminho alto")
	check(await climb_zone("jardim_alto", 880.0), "porta no alto das galerias entrega o jardim suspenso")
	check(await wait_for(func(): return player.is_on_floor(), 90) and player.position.distance_to(Vector2(955, 430)) < 40, "chegada ao jardim é no patamar da escada leste")
	check(await fall_through("copas", 60.0, "jardim_alto"), "vão oeste do jardim desce para as copas")
	check(await wait_for(func(): return player.is_on_floor(), 90) and player.position.distance_to(Vector2(690, 278)) < 40, "chegada às copas é pelo caminho alto, no mesmo x do vão")
	check(await climb_zone("jardim_alto", 680.0), "porta no alto das copas volta ao jardim suspenso")
	check(await wait_for(func(): return player.is_on_floor(), 90) and player.position.distance_to(Vector2(750, 354)) < 40, "volta ao jardim é no patamar da escada oeste")
	check(await fall_through("galerias", 1860.0, "jardim_alto"), "vão leste do jardim desce para as galerias")
	check(await wait_for(func(): return player.is_on_floor(), 90) and player.position.distance_to(Vector2(890, 278)) < 40, "ciclo fecha nas galerias, no caminho alto, no mesmo x do vão")
	# Sala escondida: poço das copas -> nicho -> volta pela escada.
	await go_room("copas", Vector2(700, 650), 1.0)
	check(await drop_pit("nicho"), "poço das copas entrega o nicho escondido")
	check(await collect_memory("canopy", "nicho", Vector2(300, 490)), "nicho escondido guarda a memória canopy")
	await setup_at(Vector2(300, 590))
	check(await climb_back("copas"), "escada do nicho volta às copas")
	check(await wait_for(func(): return player.is_on_floor(), 90) and player.position.distance_to(Vector2(905, 650)) < 30, "volta do nicho sobe da boca do poço e pousa na bacia das copas")
	# Sala opcional: poço do poco -> fungo -> volta pela escada.
	await go_room("poco", Vector2(900, 650), 1.0)
	check(await drop_pit("fungo"), "poço da rede entrega a câmara fúngica opcional")
	await setup_at(Vector2(400, 590))
	check(await climb_back("poco"), "escada da câmara volta ao poço")
	check(await wait_for(func(): return player.is_on_floor(), 90) and player.position.distance_to(Vector2(1145, 650)) < 30, "volta da câmara sobe da boca do poço e pousa na bacia do poço")
	# Primeiro lótus: oração na ponte e renascimento na sala certa.
	await go_room("ponte", Vector2(400, 506), 1.0)
	check(await travel_room(700.0, "ponte"), "ponte: chão leva ao primeiro lótus")
	await interact()
	await frames(100)
	check(game.checkpoint == Vector2(700, 450) and game.checkpoint_room == "ponte" and player.hp == 5, "primeiro lótus conclui oração, checkpoint na ponte e cura")
	game._respawn()
	check(await wait_for(func(): return game.room_id == "ponte", 60), "renascimento volta à sala do checkpoint")
	world = game.world
	player = world.player
	await frames(10)
	check(player.is_on_floor() and player.position.distance_to(Vector2(700, 450)) < 5, "renascimento aparece sobre o lótus da ponte")
	await frames(120)
	check(player.enabled, "lótus se abre e devolve o controle")
	# Rotas altas por input real, ida e volta.
	for loop in [
		{"room": "entrada", "points": [Vector2(130,490),Vector2(360,414),Vector2(520,338),Vector2(700,262),Vector2(900,262),Vector2(1040,338),Vector2(1200,414),Vector2(1040,490)]},
		{"room": "ponte", "points": [Vector2(110,506),Vector2(290,430),Vector2(470,360),Vector2(900,282),Vector2(1350,360),Vector2(1500,430),Vector2(1680,466)]},
		{"room": "poco", "points": [Vector2(60,506),Vector2(240,430),Vector2(430,354),Vector2(900,278),Vector2(1320,354),Vector2(1510,430),Vector2(1700,506)]},
		{"room": "copas", "points": [Vector2(30,578),Vector2(150,500),Vector2(230,430),Vector2(450,354),Vector2(900,278),Vector2(1190,278),Vector2(1380,220)]},
		{"room": "vestibulo", "points": [Vector2(40,450),Vector2(160,374),Vector2(330,298),Vector2(550,222),Vector2(710,222),Vector2(830,298),Vector2(990,222),Vector2(1260,298),Vector2(1440,374),Vector2(1580,430),Vector2(1760,506)]}
	]:
		await go_room(String(loop["room"]), loop["points"][0], 1.0)
		var outward = true
		for i in range(1, loop["points"].size()):
			outward = await walk_point(loop["points"][i]) and outward
		check(outward, "rota alta %s: ida sem teleporte" % loop["room"])
		var returning = true
		for i in range(loop["points"].size() - 2, -1, -1):
			returning = await walk_point(loop["points"][i]) and returning
		check(returning, "rota alta %s: volta sem teleporte" % loop["room"])
	# Escada leste das galerias até o caminho alto.
	await go_room("galerias", Vector2(1940, 578), 1.0)
	var leste = true
	for p in [Vector2(1640,506),Vector2(1850,430),Vector2(1620,354),Vector2(1300,278)]:
		leste = await walk_point(p) and leste
	check(leste, "galerias: escada leste alcança o caminho alto")
	# Memórias restantes, por interação real em cada sala.
	check(await collect_memory("roots", "entrada", Vector2(820, 444)), "memória roots coletável na entrada")
	check(await collect_memory("border", "ponte", Vector2(400, 506)), "memória border coletável na ponte")
	check(await collect_memory("bridge", "ponte", Vector2(900, 282)), "memória bridge coletável na ponte")
	check(await collect_memory("echo", "poco", Vector2(900, 278)), "memória echo coletável no poço")
	check(await collect_memory("sap", "galerias", Vector2(1200, 278)), "memória sap coletável nas galerias")
	check(await collect_memory("rings", "copas", Vector2(1380, 220)), "memória rings coletável nas copas")
	check(await collect_memory("threshold", "vestibulo", Vector2(820, 298)), "memória threshold coletável no vestíbulo")
	check(game.memories.size() == 8, "oito memórias coletadas nas salas")
	game.queue_free()
	await frames(2)
	print("RESULT: ", checks - failures, "/", checks, " new map route checks passed")
	quit(0 if failures == 0 else 1)
