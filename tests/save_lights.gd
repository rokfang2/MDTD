extends SceneTree

# Pontos de salvamento: raios de luz do topo da tela no lugar das flores.
# Orar num raio faz nascer uma lótus branca fechada; ela abre quando o druida renasce ali.
# Grava progresso: exige o namespace isolado MushroomsStationaryPrayerQA (tools/check_project.py).

const PixelArt = preload("res://scripts/pixel_art.gd")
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

func reset(at: Vector2) -> void:
	for action in ["left","right","down","jump","dash","attack","interact"]:
		Input.action_release(action)
	world._cancel_prayer()
	player.restore(at)
	await frames(8)

func pray_at(room_id: String, lotus: Vector2) -> void:
	if game.room_id != room_id:
		game.start_room(room_id, lotus + Vector2(-40,0), 1.0)
		world = game.world
		player = world.player
		world.enemies.clear()
		await frames(8)
		# Renascimento na lótus: esperar a abertura terminar antes de orar.
		var waited = 0
		while not player.enabled and waited < 150:
			await frames(1)
			waited += 1
	await reset(lotus + Vector2(-40,0))
	player.hp = 2
	Input.action_press("interact")
	await frames(1)
	Input.action_release("interact")

func opaque_bounds(texture: Texture2D) -> Rect2i:
	return texture.get_image().get_used_rect()

func _run() -> void:
	var user_dir = OS.get_user_data_dir()
	print("ISOLATED_USER_DIR: ",user_dir)
	if not user_dir.ends_with("MushroomsStationaryPrayerQA"):
		check(false,"teste de save exige namespace exclusivo MushroomsStationaryPrayerQA")
		quit(1)
		return

	# --- arte -----------------------------------------------------------------
	for variant in range(PixelArt.RAY_FILES.size()):
		var ray = PixelArt.light_ray(variant)
		var image = ray.get_image()
		check(image.get_pixel(0,0).a == 0.0 and image.get_pixel(image.get_width()-1,0).a == 0.0, "raio %d tem fundo transparente (sem o preto da imagem original)" % variant)
		# Base reta, sem poça elíptica: as últimas linhas têm praticamente a mesma largura e terminam em corte horizontal.
		var bottom = image.get_height() - 1
		var row_widths = []
		for y in [bottom, bottom - 2, bottom - 5]:
			var count = 0
			for x in range(image.get_width()):
				if image.get_pixel(x, y).a > 0.5:
					count += 1
			row_widths.append(count)
		check(row_widths[0] >= 30 and row_widths[0] - row_widths[2] <= 3 and row_widths[0] >= row_widths[1], "raio %d termina numa base reta, sem elipse %s" % [variant, row_widths])
		check(image.get_used_rect().size.y >= 160, "raio %d é alto o bastante para vir do topo da tela" % variant)
		var solid = 0
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a == 1.0:
					solid += 1
		check(solid > 1000, "raio %d tem feixe e poça de luz opacos para a transparência ser aplicada no desenho" % variant)
	var widths = []
	var all_grounded = true
	for frame in range(PixelArt.LOTUS_FRAMES):
		var texture = PixelArt.white_lotus(frame)
		var used = opaque_bounds(texture)
		widths.append(used.size.x)
		var floor_at = Vector2(1000, 500)
		var drawn = PixelArt.floor_rect(texture, floor_at)
		var image = texture.get_image()
		var widest = 0
		for y in range(image.get_height()):
			var count = 0
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a > 0.5:
					count += 1
			widest = maxi(widest, count)
		var base_count = 0
		for x in range(image.get_width()):
			if image.get_pixel(x, PixelArt.LOTUS_BASE_ROW - 1).a > 0.5:
				base_count += 1
		# Base reta no chão: em TODOS os quadros a última linha da célula é opaca (base plana) e assenta
		# 4 px abaixo da linha do piso (flor plantada).
		var base_edge = drawn.position.y + PixelArt.LOTUS_BASE_ROW * PixelArt.SCALE
		if base_count < 4 or PixelArt.foot(texture) != PixelArt.LOTUS_BASE_ROW - PixelArt.LOTUS_SINK_ROWS or not is_equal_approx(base_edge, floor_at.y + PixelArt.LOTUS_SINK_ROWS * PixelArt.SCALE):
			all_grounded = false
	check(widths.size() == 6 and widths[0] < widths[5] and widths[0] <= 16, "lótus tem 6 quadros: botão fechado estreito até flor aberta larga %s" % [widths])
	var monotonic = true
	for i in range(1,widths.size()):
		if widths[i] < widths[i-1]:
			monotonic = false
	check(monotonic, "a abertura só cresce de um quadro ao seguinte")
	check(all_grounded, "todos os quadros da lótus pousam na mesma base do chão")

	# --- jogo -----------------------------------------------------------------
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.start_world("trail")
	world = game.world
	player = world.player
	world.enemies.clear()
	check(world.RAY_ALPHA < 1.0 and world.RAY_ALPHA > 0.3, "raios são um pouco transparentes (%s)" % world.RAY_ALPHA)
	check(world.lotus_state == "none", "jornada nova: nenhuma lótus antes da primeira oração")
	var lotuses = Level.all_lotuses()
	for i in range(lotuses.size()):
		var at = lotuses[i]["pos"]
		var rect = PixelArt.light_ray_rect(i % PixelArt.RAY_FILES.size(), at)
		check(rect.position.y <= 0.0 and rect.end.y >= at.y - 10.0 and rect.position.x < at.x and rect.end.x > at.x, "raio %d desce do topo da tela até o ponto de oração" % i)

	# --- orar: nasce a lótus fechada -----------------------------------------
	var first = lotuses[0]["pos"]
	var first_room = String(lotuses[0]["room"])
	await pray_at(first_room, first)
	check(world.praying and world.lotus_state == "none", "durante a oração ainda não há lótus")
	await frames(90)
	check(not world.praying and world.lotus_state == "closed" and world.lotus_at == first and world.lotus_frame() == 0, "oração concluída gera a lótus branca fechada no ponto")
	await frames(150)
	check(world.lotus_state == "closed" and world.lotus_frame() == 0, "a lótus permanece fechada enquanto o druida não morre")

	# --- morrer e renascer: a lótus abre -------------------------------------
	game.checkpoint = first
	game.start_world("trail")
	await frames(2)
	world = game.world
	player = world.player
	world.enemies.clear()
	check(world.checkpoint_lit and world.lotus_state == "opening" and world.lotus_at == first and player.position.is_equal_approx(first), "renascer no ponto começa a abrir a lótus")
	check(world.lotus_frame() == 0, "a abertura começa pelo botão fechado")
	check(world.respawn_hold and not player.visible and not player.enabled, "druida fica oculto e parado enquanto a lótus abre")
	await frames(60)
	var middle = world.lotus_frame()
	check(world.lotus_state == "opening" and middle > 0 and middle < PixelArt.LOTUS_FRAMES - 1, "no meio do tempo a lótus está parcialmente aberta (quadro %d)" % middle)
	check(not player.visible and not player.enabled and player.position.is_equal_approx(first), "no meio da abertura o druida continua oculto e no ponto")
	var hp_before = player.hp
	player.take_damage(1, first + Vector2(40,0))
	check(player.hp == hp_before, "oculto, o druida não recebe dano")
	var early_frame = false
	var early_visible = false
	for i in range(200):
		await frames(1)
		if world.lotus_state == "opening":
			if world.lotus_frame() == PixelArt.LOTUS_FRAMES - 1:
				early_frame = true
			if player.visible:
				early_visible = true
		else:
			break
	check(not early_frame, "o último quadro só aparece quando a abertura termina")
	check(not early_visible, "druida nunca aparece antes do último quadro")
	check(world.lotus_state == "open" and world.lotus_frame() == PixelArt.LOTUS_FRAMES - 1, "ao fim da abertura a lótus está totalmente aberta")
	check(not world.respawn_hold and player.visible and player.enabled, "no último quadro o druida aparece e volta a ser controlável")

	# --- orar de novo fecha; outro raio move a lótus --------------------------
	await pray_at(first_room, first)
	await frames(90)
	check(world.lotus_state == "closed" and world.lotus_frame() == 0, "orar de novo no mesmo raio fecha a lótus outra vez")
	var second = lotuses[1]["pos"]
	var second_room = String(lotuses[1]["room"])
	await pray_at(second_room, second)
	await frames(90)
	check(world.lotus_state == "closed" and world.lotus_at == second and world.checkpoint == second and game.checkpoint_room == second_room, "orar em outro raio leva a lótus fechada para lá")

	# --- sem ponto ativo: nada abre -------------------------------------------
	game.checkpoint = Vector2(130,490)
	game.checkpoint_room = "entrada"
	game.checkpoint_lit = false
	game.room_id = "entrada"
	game.start_world("trail")
	await frames(130)
	check(game.world.lotus_state == "none" and not game.world.checkpoint_lit, "nascer no início, sem oração, não cria lótus")

	game.persist_progress = false
	game.queue_free()
	await frames(2)
	print("RESULT: ",checks-failures,"/",checks," save light checks passed")
	quit(0 if failures == 0 else 1)
