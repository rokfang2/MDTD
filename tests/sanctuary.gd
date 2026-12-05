extends SceneTree

# Santuário do Lótus: o novo jogo nasce aqui, com as plantas ajoelhadas em
# volta da lótus dourada; a saída à direita leva direto à primeira fase.
# O título do menu usa duas fontes: medieval_sharp (fungo) para "Mushrooms"
# e green_nature (planta) para "Deserve to Die", com o lema da dualidade.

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
	check(Sanctuary.NPCS.size() == 5, "santuário tem 5 plantas ajoelhadas")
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
	check(fem.get_width() > 0 and fem.get_height() == 40 and masc.get_height() == 40, "os sprites dos NPCs têm a altura do druida")
	check(Sanctuary.SPAWN == Sanctuary.LOTUS_POS, "o druida nasce sobre a lótus dourada")
	check(Sanctuary.EXIT_X > Sanctuary.LOTUS_POS.x, "a saída do santuário fica à direita da lótus")
	check(ResourceLoader.exists(Sanctuary.BACKDROP), "a imagem do santuário existe")
	var backdrop = load(Sanctuary.BACKDROP) as Texture2D
	# O fundo é reduzido uniformemente até caber em 1280x720, então só
	# precisa cobrir a tela (a imagem enviada é 1672x941).
	check(backdrop.get_image().get_size().x >= 1280 and backdrop.get_image().get_size().y >= 720, "a imagem do santuário cobre a tela")

	# --- título do menu: dualidade planta e fungo ------------------------------
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	var title = menu.find_child("Label", true, false) as RichTextLabel
	check(title != null and title.text.contains("Mushrooms") and title.text.contains("Deserve to Die"), "o título do menu mantém o nome do jogo")
	check(title != null and title.text.contains("Two kingdoms. One soil."), "o título traz o lema da dualidade")
	var bold_font = title.get_theme_font("bold_font") if title != null else null
	check(bold_font != null and bold_font.resource_path == "res://assets/fonts/medieval_sharp_regular.ttf", "Mushrooms usa a fonte afiada (fungo)")
	var normal_font = title.get_theme_font("normal_font") if title != null else null
	check(normal_font != null and normal_font.resource_path == "res://assets/fonts/green_nature.ttf", "Deserve to Die usa a fonte orgânica (planta)")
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
	check(game.world.sanctuary_npcs.size() == 5, "as 5 plantas aparecem no mundo")
	var player = game.world.player
	check(player.is_on_floor(), "o druida nasce sobre o chão do santuário")

	# --- falar com uma planta ---------------------------------------------------
	player.position = Vector2(180, 590)
	await frames(3)
	await press("interact")
	check(game.notice_label.text == String(Sanctuary.NPCS[0]["line"]), "ouvir a planta mostra a fala dela")

	# --- saída leva direto à primeira fase --------------------------------------
	player.position = Vector2(Sanctuary.EXIT_X, 590)
	await frames(3)
	await press("interact")
	check(wait_for(func(): return game.world.mode == "trail", 10), "a saída do santuário entra na trilha")
	player = game.world.player
	check(player.is_on_floor(), "o druida chega à trilha sobre o chão")
	print("RESULT: ", checks - failures, "/", checks, " sanctuary checks passed")
	quit(0 if failures == 0 else 1)
