extends SceneTree

# Santuário do Lótus: o novo jogo nasce aqui, com as plantas ajoelhadas em
# volta da lótus dourada; a saída à direita leva direto à primeira fase.
# O título do menu é uma imagem (title_logo.png): "Mushrooms" em lilás
# apodrecido com cogumelos (fungo) e "Deserve to Die" em verde com vinhas
# e lótus dourada (planta), sem subtítulo.

const Sanctuary = preload("res://scripts/sanctuary_data.gd")
var game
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

func press(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)

func wait_for(predicate: Callable, max_frames: int) -> bool:
	for i in range(max_frames):
		if predicate.call():
			return true
		await frames(1)
	return predicate.call()

func _run() -> void:
	# --- dados do santuário ---------------------------------------------------
	check(Sanctuary.NPCS.size() == 4, "santuário tem 4 plantas ajoelhadas")
	var lines_ok = true
	var variants = {}
	for npc in Sanctuary.NPCS:
		if String(npc["line"]).is_empty():
			lines_ok = false
		variants[int(npc["variant"])] = true
	check(lines_ok, "todas as plantas do santuário têm uma fala")
	check(variants.has(0) and variants.has(1), "os dois modelos de invocadora-planta aparecem no santuário")
	var PixelArt = load("res://scripts/pixel_art.gd")
	var fem = PixelArt.plant_npc(0)
	var masc = PixelArt.plant_npc(1)
	check(fem != null and masc != null and fem != masc, "os dois modelos de NPC têm sprites diferentes")
	# Contorno preto de 1 px nativo, como no druida e nos inimigos: cada
	# sprite ganha 1 px de margem em cada lado e o contorno vira 100f29 na
	# quantização da paleta (o "preto" do jogo).
	var raw_fem = load("res://assets/textures/npc_planta_fem.png") as Texture2D
	var raw_masc = load("res://assets/textures/npc_planta_masc.png") as Texture2D
	check(fem.get_width() == raw_fem.get_width() + 2 and fem.get_height() == raw_fem.get_height() + 2 and masc.get_width() == raw_masc.get_width() + 2 and masc.get_height() == raw_masc.get_height() + 2, "os sprites dos NPCs têm 1 px de margem para o contorno")
	var outline_ok = true
	for variant in [0, 1]:
		var img = PixelArt.plant_npc(variant).get_image()
		var dark = 0
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				if img.get_pixel(x, y) == Color("100f29"):
					dark += 1
		if dark < 40:
			outline_ok = false
	check(outline_ok, "as plantas têm contorno preto em volta, como o druida e os inimigos")
	# Variedade de folhas: verde original, laranja e roxo geram sprites
	# diferentes, e o santuário usa os três tons sem pintar todas iguais.
	var green = PixelArt.plant_npc(0, 0)
	var orange = PixelArt.plant_npc(0, 1)
	var purple = PixelArt.plant_npc(0, 2)
	check(green.get_image().get_data() != orange.get_image().get_data() and green.get_image().get_data() != purple.get_image().get_data(), "verde, laranja e roxo geram plantas diferentes")
	var tints = {}
	for npc in Sanctuary.NPCS:
		tints[int(npc.get("tint", 0))] = true
	check(tints.has(0) and tints.has(1) and tints.has(2), "o santuário tem plantas verdes, laranjas e roxas")
	check(Sanctuary.SPAWN == Sanctuary.LOTUS_POS, "o druida nasce sobre a lótus dourada")
	check(Sanctuary.EXIT_X > Sanctuary.LOTUS_POS.x, "a saída do santuário fica à direita da lótus")
	check(ResourceLoader.exists(Sanctuary.BACKDROP), "a imagem do santuário existe")
	var backdrop = load(Sanctuary.BACKDROP) as Texture2D
	# Panorâmica no padrão dos fundos da fase 1: 720 de altura, mais larga que a tela.
	check(backdrop.get_image().get_size().x >= 1280 and backdrop.get_image().get_size().y >= 720, "a imagem do santuário cobre a tela")

	# --- título do menu: imagem com a dualidade planta e fungo --------------
	# "Mushrooms" em lilás apodrecido com cogumelos e esporos (fungo),
	# "Deserve to Die" em verde com vinhas e lótus dourada (planta).
	# Sem subtítulo: o logo carrega a dualidade sozinho.
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	var vbox = menu.get_node("UI/HBoxContainer/MarginContainer/Menu/VBoxContainer")
	var title = vbox.find_child("Title", true, false) as TextureRect
	check(title != null and title.texture != null, "o título do menu é uma imagem")
	check(title != null and title.texture.resource_path == "res://assets/textures/title_logo.png", "o título usa o logo com a dualidade planta e fungo")
	check(vbox.find_child("Label", true, false) == null, "o menu não tem mais título em texto nem subtítulo")
	menu.queue_free()

	# --- novo jogo nasce no santuário ------------------------------------------
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.persist_progress = false
	await frames(3)
	game.new_game()
	await frames(20)
	check(game.world.mode == "sanctuary", "novo jogo começa no santuário")
	check(game.world.enemies.is_empty(), "o santuário não tem inimigos")
	check(game.world.sanctuary_npcs.size() == 4, "as 4 plantas aparecem no mundo")
	var player = game.world.player
	# O druida nasce da lótus: fica parado até a lótus fechar (~6,6 s).
	check(not player.enabled, "o druida espera a lótus abrir antes de andar")
	check(await wait_for(func(): return game.world.birth_t < 0.0 and player.enabled, 900), "o nascimento na lótus termina e libera o druida")
	check(player.is_on_floor(), "o druida nasce sobre o chão do santuário")

	# --- chão e fundo -------------------------------------------------------------
	# O chão já faz parte da imagem panorâmica do santuário: não há terreno
	# desenhado por cima, só a colisão plana em y 590, onde os NPCs pisam. As
	# posições x da imagem passam pelo zoom da câmera (world._sx).
	var backdrop_sprite = null
	for child in game.world.get_children():
		if child is Sprite2D and child.texture != null and child.texture.resource_path == Sanctuary.BACKDROP:
			backdrop_sprite = child
	var world = game.world
	check(world.platforms.size() == 1 and is_equal_approx(world.platforms[0].position.y, Sanctuary.GROUND.position.y) and world.platforms[0].size.x >= world._world_width(), "o chão do santuário é uma faixa plana na largura toda da imagem")
	check(backdrop_sprite != null and is_equal_approx(backdrop_sprite.position.y + (Sanctuary.IMG_GROUND_Y - 360.0) * backdrop_sprite.scale.y, Sanctuary.GROUND.position.y), "a linha do chão da imagem cai no chão do santuário")
	check(is_equal_approx(world.camera.zoom.x, world.view_zoom), "a câmera do santuário usa o zoom da parte 1")

	# --- falar com uma planta ---------------------------------------------------
	# Fora da margem do lago (LAKE_EDGE_X), em frente à primeira planta.
	player.position = Vector2(world._sx(float(Sanctuary.NPCS[0]["x"])), 590)
	await frames(3)
	await press("interact")
	check(game.notice_label.text == String(Sanctuary.NPCS[0]["line"]), "ouvir a planta mostra a fala dela")

	# --- margem do lago: segurar "esquerda" não faz o druida correr nem virar ---
	player.position = Vector2(world._sx(Sanctuary.LAKE_EDGE_X), 590)
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	await frames(3)
	Input.action_press("left")
	await frames(10)
	var lake_vx = player.velocity.x
	var lake_facing = player.facing
	Input.action_release("left")
	check(lake_vx == 0.0 and lake_facing == 1.0 and player.position.x == world._sx(Sanctuary.LAKE_EDGE_X), "na margem do lago, 'esquerda' não move nem vira o druida")

	# --- saída leva direto à primeira fase --------------------------------------
	player.position = Vector2(world._sx(Sanctuary.EXIT_X), 590)
	await frames(3)
	await press("interact")
	check(await wait_for(func(): return game.world.mode == "trail", 10), "a saída do santuário entra na trilha")
	player = game.world.player
	check(player.is_on_floor(), "o druida chega à trilha sobre o chão")
	print("RESULT: ", checks - failures, "/", checks, " sanctuary checks passed")
	quit(0 if failures == 0 else 1)
