extends SceneTree

# Parte 3 · Campos de Cultivo → Claviceps, o Coro Envenenado (GDD v2, chefe da audição).
# Confere os dados da fase (regiões, memórias com objeto/texto/som, lótus, alturas percorríveis),
# o que a trilha ensina (coristas mentem a direção; chuva de esporão com marca verdadeira),
# o ciclo do chefe nas duas fases, o som mentiroso da ceifa e a correção da Lavanda,
# a falsa calma do grande coro com zona segura, e a vitória que entrega a Lavanda.
# Não grava progresso (persist_progress=false). Rodar só pela cópia de tools/check_project.py.
const Chapters = preload("res://scripts/chapters.gd")
const LevelCampos = preload("res://scripts/parte3/level_campos.gd")
const Claviceps = preload("res://scripts/parte3/boss_claviceps.gd")
const AudioCues = preload("res://scripts/audio_cues.gd")
const ClavicepsArt = preload("res://scripts/parte3/claviceps_art.gd")

var game
var checks = 0
var failures = 0
var kinds_seen: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, label: String) -> void:
	checks += 1
	print("PASS: " if value else "FAIL: ", label)
	if not value:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func until(condition: Callable, limit: int) -> bool:
	for i in range(limit):
		if condition.call():
			return true
		await frames(1)
	return condition.call()

func keep_alive(world) -> void:
	world.player.hp = 999

func _run() -> void:
	_check_level()
	game = load("res://scenes/main.tscn").instantiate()
	game.persist_progress = false
	root.add_child(game)
	await frames(3)
	check(Chapters.next_after(1) == 3 and Chapters.ORDER.has(3), "capítulos: a parte 3 vem depois da 1 (a 2 entra entre elas)")
	await _check_travel()
	await _check_trail()
	await _check_arena()
	game.show_menu()
	await frames(3)
	game.queue_free()
	await frames(2)
	print("RESULT: ", checks - failures, "/", checks, " parte 3 checks passed")
	quit(0 if failures == 0 else 1)

func _check_level() -> void:
	var regions = LevelCampos.REGIONS
	check(regions.size() == 4 and regions[0].start == 0 and regions[3].end == LevelCampos.WIDTH, "quatro regiões cobrem a fase inteira")
	var contiguous = true
	for i in range(1, regions.size()):
		contiguous = contiguous and regions[i].start == regions[i - 1].end
	check(contiguous, "regiões contíguas")
	check(AudioCues.PART3_REGION_AUDIO.size() == regions.size(), "um perfil de áudio por região")
	var ground = LevelCampos.ground()
	var steps_ok = true
	for i in range(1, ground.size()):
		if absf(ground[i].position.y - ground[i - 1].position.y) > 72 or not is_equal_approx(ground[i].position.x, ground[i - 1].end.x):
			steps_ok = false
	check(steps_ok, "chão contínuo com degraus de até 72 px (percorrível nos dois sentidos)")
	var memories_ok = true
	var sounds_ok = true
	for item in LevelCampos.MEMORIES:
		memories_ok = memories_ok and item.has("object") and ClavicepsArt.SPRITES.has("mem_" + item.object) and "\n" in item.text
		memories_ok = memories_ok and _on_surface(item.pos)
		sounds_ok = sounds_ok and AudioCues.MEMORY_LOOP.has(item.id) and AudioCues.LOOPS.has(AudioCues.MEMORY_LOOP[item.id])
	check(LevelCampos.MEMORIES.size() == 6 and memories_ok, "seis memórias como objetos do cenário, com texto e apoiadas numa superfície (ata 2.3)")
	check(sounds_ok, "cada memória tem sinal sonoro próprio")
	var lotus_ok = true
	for at in LevelCampos.LOTUSES:
		lotus_ok = lotus_ok and _on_surface(at)
	check(LevelCampos.LOTUSES.size() == 4 and lotus_ok, "quatro focos de luz para orar, todos sobre o chão")
	var calm = true
	for at in LevelCampos.LOTUSES:
		for data in LevelCampos.ENEMIES:
			if data[2] != "fly" and absf(data[1] - at.y) < 2 and absf(data[0] - at.x) < 420 and _same_floor(data[0], at.x, at.y):
				calm = false
	check(calm, "nenhum inimigo de chão perto de um foco de luz (orar em paz)")
	var coristas = 0
	for data in LevelCampos.ENEMIES:
		if data.size() > 3 and data[3] == "corista":
			coristas += 1
	check(coristas >= 4, "coristas espalhados para ensinar o som mentiroso")
	check(LevelCampos.PORTAL_X < LevelCampos.WIDTH and _on_surface(Vector2(LevelCampos.PORTAL_X, LevelCampos.PORTAL_Y)), "passagem para a eira sobre o chão")

func _same_floor(x0: float, x1: float, y: float) -> bool:
	for rect in LevelCampos.ground():
		if absf(rect.position.y - y) < 2 and x0 >= rect.position.x and x0 < rect.end.x and x1 >= rect.position.x and x1 < rect.end.x:
			return true
	return false

func _on_surface(at: Vector2) -> bool:
	for rect in LevelCampos.ground() + LevelCampos.branches():
		if at.x >= rect.position.x and at.x <= rect.end.x and absf(rect.position.y - at.y) < 2:
			return true
	return false

func _check_travel() -> void:
	game.chapter = 1
	game.start_travel(3)
	await frames(5)
	check(game.state == "travel" and is_instance_valid(game.travel) and game.chapter == 3, "vitória da parte 1 leva à travessia, não direto à fase")
	var sealed_line = false
	for line in game.travel.lines:
		sealed_line = sealed_line or "névoa" in line
	check(sealed_line and game.travel.path.size() == 3, "a travessia contorna a região da parte 2, ainda coberta de névoa")
	check(game.travel.path_point(0.0) == game.travel.NODES[1]["pos"] and game.travel.path_point(1.0) == game.travel.NODES[3]["pos"], "trajeto vai das Raízes aos Campos")
	game.travel.skip()
	await frames(40)
	check(game.state == "playing" and game.world != null and game.world.Level == LevelCampos and not is_instance_valid(game.travel), "fim da travessia começa a parte 3")

func _check_trail() -> void:
	game.chapter = 3
	game.checkpoint = Chapters.data(3).start
	game.lavanda = false
	game.start_world("trail")
	await frames(10)
	var world = game.world
	var audio = game.audio
	check(world.boss_script == Claviceps and world.Level == LevelCampos, "mundo da parte 3 usa os dados e o chefe próprios")
	check(audio.current_music == "campos" and audio.current_ambience == "campo", "trilha e ambiente do campo")
	check(game.region_label.text == "CELEIRO EM RUÍNAS", "HUD mostra a região da parte 3")
	# Corista: o aviso soa espelhado em torno da câmera; o lugar real fica registrado.
	var corista = null
	for enemy in world.enemies:
		if enemy.get("tag", "") == "corista":
			corista = enemy
			break
	check(corista != null, "coristas viram inimigos com marca própria")
	world.player.position = Vector2(corista.x - 260, corista.y)
	world.camera.position.x = corista.x - 260
	world._enemy_audio(corista, "tell")
	var entry = world.tell_log.back()
	check(entry.at == null and entry.decoy != null and entry.decoy.x < entry.true.x - 400, "corista: Telegraph centrado e eco do coro do lado oposto")
	check(audio.heard("telegraph:cuspidor_aviso") and audio.heard("cue:coro_eco"), "o aviso real segue no Telegraph; a mentira é o eco")
	check(not world.use_lavanda(), "Lavanda não funciona antes de ser conquistada")
	world.lavanda = true
	check(world.use_lavanda() and audio.heard("cue:lavanda_revela"), "Lavanda revela com som próprio")
	world._enemy_audio(corista, "tell")
	entry = world.tell_log.back()
	check(entry.at == entry.true and entry.decoy == null, "com Lavanda o eco some e o aviso soa do lugar real")
	check(not world.use_lavanda(), "Lavanda tem recarga")
	world.lavanda_time = 0
	world.lavanda = false
	# Chuva de esporão: marcas na primeira superfície e grão que chega no fim do aviso.
	world.enemies.clear()
	keep_alive(world)
	world.player.position = Vector2(3250, 202)
	world.player.velocity = Vector2.ZERO
	var rained = await until(func(): return not world.rain_marks.is_empty(), 240)
	check(rained and audio.heard("telegraph:tell_chuva"), "campo de chuva marca o chão e avisa com som verdadeiro")
	var marks_ok = true
	for mark in world.rain_marks:
		marks_ok = marks_ok and is_equal_approx(mark.y, LevelCampos.top_surface(mark.x))
	check(marks_ok, "grãos param na primeira superfície (passarelas protegem)")
	var player_mark = false
	for mark in world.rain_marks:
		player_mark = player_mark or absf(mark.x - world.player.position.x) < 30
	check(player_mark, "uma marca cai sobre o druida: ficar parado não é seguro")
	var hp_before = world.player.hp
	world.player.invulnerable = 0
	await frames(70)
	check(world.player.hp < hp_before, "grão de esporão fere quem fica na marca")
	# Plataformas com função: tábua podre cede e volta; elevador de grãos sobe e desce.
	world.rain_marks.clear()
	world.grains.clear()
	keep_alive(world)
	var plank = world.planks[0]
	world.player.position = Vector2(plank.rect.get_center().x, plank.rect.position.y - 2)
	world.player.velocity = Vector2.ZERO
	await until(func(): return plank.state != "solid", 40)
	check(plank.state == "cracking", "tábua podre range ao ser pisada")
	await frames(55)
	check(plank.state == "broken" and world.player.position.y > plank.rect.position.y + 30, "tábua cede e o druida cai no poço")
	await frames(200)
	check(plank.state == "solid", "tábua volta depois de alguns segundos")
	var lift = null
	for mover in world.movers:
		if mover.kind == "elevador":
			lift = mover
	var low = INF
	var high = -INF
	for i in range(320):
		await frames(1)
		low = minf(low, lift.body.position.y)
		high = maxf(high, lift.body.position.y)
	check(high - low > 140, "elevador de grãos percorre o caminho até o topo do moinho")
	check(world.has_node("CamposProps"), "chão e plataformas com arte própria da fase")
	var kinds = {}
	for prop in LevelCampos.PROPS:
		kinds[prop.kind] = true
	check(kinds.size() >= 8, "plataformas de vários tipos (fardo, viga, cerca, torre, abrigo, forno...)")
	# Memória: objeto no cenário, texto e sinal sonoro.
	var memory = LevelCampos.MEMORIES[0]
	world.player.position = memory.pos
	world.player.velocity = Vector2.ZERO
	await frames(2)
	check(world.prompt == world.memory_prompt, "memória oferece interação de perto")
	world.memories.append(memory.id)
	world.memory_found.emit(memory.id, memory.text)
	await frames(2)
	check(game.state == "memory" and memory.id in game.memories, "memória abre o texto e é guardada")
	game.resume_game()
	await frames(2)

func _check_arena() -> void:
	game.start_world("arena")
	await frames(4)
	var world = game.world
	var audio = game.audio
	var boss = world.boss
	keep_alive(world)
	check(boss.get_script() == Claviceps and boss.hp == 200 and game.boss_bar.max_value == 200, "arena com o Claviceps e barra de 200")
	check(audio.current_music == "claviceps" and audio.heard("cue:claviceps_rugido"), "trilha de combate e rugido do coro")
	check(game.boss_name.text == "Claviceps, o Coro Envenenado", "nome do chefe no HUD")
	boss.tell_started.connect(func(_pattern, _duration): kinds_seen.append(boss.kind()))
	await until(func(): return kinds_seen.size() >= 4, 900)
	keep_alive(world)
	check(kinds_seen.slice(0, 4) == ["coro", "chuva", "ceifa", "salto"], "fase I: coro, chuva, ceifa e salto")
	var first_ceifa = null
	for entry in world.tell_log:
		if entry.cue == "tell_ceifa":
			first_ceifa = entry
	check(first_ceifa != null and first_ceifa.at == first_ceifa.true, "fase I: a ceifa soa do lado real")
	await until(func(): return boss.state == "recover", 120)
	boss.receive_hit(110)
	await frames(2)
	check(boss.phase == 2 and world.waves.is_empty() and world.grains.is_empty(), "fase II limpa os golpes em curso")
	kinds_seen.clear()
	await until(func(): return boss.state == "tell" and boss.kind() == "ceifa", 900)
	keep_alive(world)
	var lie = world.tell_log.back()
	check(lie.cue == "tell_ceifa" and lie.at == null and is_equal_approx(lie.decoy.x, 1280.0 - lie.true.x), "fase II: o eco da ceifa canta da borda oposta")
	check(world.cordyceps_tells == false, "marcas do Cordyceps não aparecem na eira")
	await until(func(): return boss.state == "recover", 200)
	await until(func(): return boss.state == "tell" and boss.kind() == "grande_coro", 400)
	keep_alive(world)
	await frames(3)
	check(audio.current_music == "claviceps_calma" and audio.heard("telegraph:tell_grande_coro"), "grande coro: falsa calma na trilha, aviso real no Telegraph")
	check(boss.safe_xs.size() == 2, "grande coro mostra duas luzes douradas seguras")
	await until(func(): return boss.timer < 0.12, 200)
	world.player.position = Vector2(boss.safe_xs[0], 590)
	world.player.velocity = Vector2.ZERO
	world.player.invulnerable = 0
	var hp_before = world.player.hp
	await until(func(): return boss.state == "strike", 30)
	await frames(2)
	check(hp_before - world.player.hp <= 1 and audio.heard("cue:grande_coro_explode"), "na luz dourada o grande coro não fere")
	check(audio.current_music == "claviceps", "a trilha de combate volta no golpe")
	# Segunda volta: fora da luz e no chão, o grande coro fere 2.
	await until(func(): return boss.state == "tell" and boss.kind() == "ceifa", 900)
	world.lavanda = true
	world.lavanda_time = 0
	world.lavanda_cooldown = 0
	await until(func(): return boss.state == "recover", 200)
	await until(func(): return boss.state == "tell" and boss.kind() == "grande_coro", 400)
	keep_alive(world)
	await until(func(): return boss.timer < 0.12, 200)
	var away = 40.0
	while boss.in_safe_zone(away) or absf(away - boss.position.x) < 160:
		away += 40.0
	world.player.position = Vector2(away, 590)
	world.player.velocity = Vector2.ZERO
	world.player.invulnerable = 0
	hp_before = world.player.hp
	await until(func(): return boss.state == "strike", 30)
	await frames(2)
	check(hp_before - world.player.hp == 2, "fora da luz e no chão o grande coro fere 2")
	# Lavanda corrige a ceifa mentirosa.
	await until(func(): return boss.state == "recover", 200)
	await until(func(): return boss.state == "tell" and boss.kind() == "chuva", 600)
	world.use_lavanda()
	await until(func(): return boss.state == "tell" and boss.kind() == "ceifa", 300)
	var truth = world.tell_log.back()
	check(world.lavanda_time > 0 and truth.cue == "tell_ceifa" and truth.at == truth.true, "com Lavanda a ceifa da fase II soa do lado real")
	# Vitória: colapso, lótus dourada e Lavanda.
	boss.receive_hit(999)
	await frames(3)
	check(boss.state == "dying" and audio.heard("cue:chefe_colapso"), "colapso do Claviceps")
	await frames(175)
	check(world.reward_ready, "luz da recompensa após o colapso")
	world.player.position = Vector2(world.reward_position.x, 590)
	world.player.velocity = Vector2.ZERO
	await frames(6)
	world.activate_lotus(world.reward_position)
	await frames(220)
	check(game.state == "victory" and game.lavanda and game.chapter == 3, "vitória entrega a Lavanda na parte 3")
	check(audio.heard("cue:bencao_lavanda"), "bênção da Lavanda")
