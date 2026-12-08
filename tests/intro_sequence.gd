extends SceneTree

# Introdução em imagens: aparece ao clicar em Start / Novo jogo, com caixa de texto estilo Undertale
# e texto digitado letra por letra. Continuar não passa pela introdução.

const Intro = preload("res://scripts/intro.gd")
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

func wait_for(predicate: Callable, max_frames: int) -> bool:
	for i in range(max_frames):
		if predicate.call():
			return true
		await frames(1)
	return predicate.call()

func _run() -> void:
	# --- conteúdo -------------------------------------------------------------
	check(Intro.SLIDES.size() == 6, "a introdução tem os 6 quadros do roteiro")
	var starts = ["Há muito tempo", "Mas das profundezas", "A praga se espalhou", "Na escuridão", "Os que restaram", "Das preces"]
	var order_ok = true
	var images_ok = true
	var seen = {}
	for i in range(Intro.SLIDES.size()):
		if not Intro.SLIDES[i].text.begins_with(starts[i]):
			order_ok = false
		if not ResourceLoader.exists(Intro.SLIDES[i].image):
			images_ok = false
		else:
			var image = (load(Intro.SLIDES[i].image) as Texture2D).get_image()
			# O quadro é exibido num TextureRect 1280x720 com STRETCH_SCALE,
			# então a imagem só precisa cobrir a tela (a do ritual é 1672x941).
			if image.get_size().x < 1280 or image.get_size().y < 720:
				images_ok = false
			seen[image.get_pixel(640, 360).to_html() + image.get_pixel(200, 600).to_html()] = true
	check(order_ok, "os textos seguem a ordem do roteiro")
	check(images_ok and seen.size() == 6, "as 6 imagens existem, cobrem a tela e são diferentes entre si")

	# --- Start abre a introdução ------------------------------------------
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.persist_progress = false
	await frames(3)
	game.menu_scene.start_requested.emit()
	await frames(2)
	check(game.state == "intro" and is_instance_valid(game.intro) and game.world == null, "Start abre a introdução antes do jogo")
	check(not is_instance_valid(game.menu_scene), "o menu sai de cena durante a introdução")
	var intro = game.intro
	check(intro.index == 0 and intro.label.text == Intro.SLIDES[0].text, "começa pelo quadro 1")
	check(intro.label.get_theme_font("font") == intro.font and intro.font.resource_path == Intro.FONT_PATH and intro.label.get_theme_font_size("font_size") == Intro.FONT_SIZE, "texto em fonte pixel")
	check(intro.box.get_theme_stylebox("panel").border_color == Color.WHITE and intro.box.get_theme_stylebox("panel").bg_color.r == 0.0 and intro.box.get_theme_stylebox("panel").get_border_width(SIDE_LEFT) >= 4, "caixa preta com borda branca, estilo Undertale")

	# --- texto aparece gradativamente -----------------------------------------
	check(not intro.box.visible and intro.label.visible_characters == 0, "a caixa só abre depois do fade da imagem")
	await wait_for(func(): return intro.state == "typing" and intro.shown > 3, 240)
	var partial = intro.label.visible_characters
	check(partial > 0 and partial < intro.text.length(), "o texto aparece letra por letra (%d de %d)" % [partial, intro.text.length()])
	await frames(30)
	check(intro.label.visible_characters > partial, "mais letras surgem com o tempo")
	await wait_for(func(): return intro.state == "waiting", 600)
	check(intro.label.visible_characters == intro.text.length() and intro.arrow.visible or intro.state == "waiting", "ao terminar, a fala fica completa e aguarda o jogador")

	# --- avançar: primeiro completa a fala, depois muda de quadro ---------------
	intro.age = 1.0
	await frames(1)
	intro.index = 0
	intro.state = "typing"
	intro.shown = 5
	intro.label.visible_characters = 5
	intro.advance()
	check(intro.state == "waiting" and intro.label.visible_characters == intro.text.length() and intro.index == 0, "apertar durante a digitação completa a fala sem trocar de quadro")
	intro.advance()
	await wait_for(func(): return intro.index == 1, 120)
	check(intro.index == 1 and intro.picture.texture.resource_path == Intro.SLIDES[1].image, "apertar com a fala completa vai ao quadro seguinte")

	# --- todos os quadros cabem em até 3 linhas -------------------------------
	var fits = true
	for i in range(Intro.SLIDES.size()):
		intro.label.text = Intro.SLIDES[i].text
		intro.label.visible_characters = -1
		await frames(2)
		if intro.label.get_line_count() > 3:
			fits = false
	check(fits, "nenhuma fala passa de 3 linhas na caixa")

	# --- percorrer tudo e começar o jogo --------------------------------------
	intro.label.text = intro.text
	for i in range(intro.index, Intro.SLIDES.size()):
		await wait_for(func(): return intro.state in ["typing", "waiting"], 300)
		intro.complete_text()
		await frames(1)
		intro.advance()
		await frames(2)
		if i < Intro.SLIDES.size() - 1:
			await wait_for(func(): return intro.index == i + 1 or intro.state == "done", 200)
	await wait_for(func(): return game.state == "playing", 200)
	check(game.state == "playing" and game.world != null and game.world.mode == "trail" and game.checkpoint == Vector2(130, 490), "depois do último quadro começa a jornada do início")
	check(game.intro == null, "a introdução é removida ao terminar")

	# --- Esc pula ------------------------------------------------------------
	game.show_menu()
	await frames(3)
	game.menu_scene.start_requested.emit()
	await frames(2)
	check(game.state == "intro", "Novo jogo mostra a introdução de novo")
	game.intro.age = 1.0
	game.intro.skip()
	await wait_for(func(): return game.state == "playing", 120)
	check(game.state == "playing" and game.world != null, "Esc pula a introdução e inicia o jogo")

	# --- Continuar não passa pela introdução -----------------------------------
	game.show_menu()
	await frames(3)
	game.save_data = {"version": 1, "checkpoint": [1490.0, 506.0], "memories": [], "flower": false}
	game.continue_game()
	await frames(2)
	check(game.state == "playing" and game.intro == null, "Continuar vai direto ao jogo, sem introdução")
	check(game.checkpoint == Vector2(700, 450) and game.room_id == "ponte", "save do mapa linear antigo encaixa na lótus da ponte")

	game.persist_progress = false
	game.queue_free()
	await frames(2)
	print("RESULT: ",checks-failures,"/",checks," intro sequence checks passed")
	quit(0 if failures == 0 else 1)
