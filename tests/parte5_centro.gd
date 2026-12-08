extends SceneTree

# Parte 5 · O Centro → Amanita, Mãe de Todos os Sonhos (GDD v2 §7.5, §6 Oxalis, §5 e §8 finais).
# Confere: salas (delírio, eco, câmara secreta da Oxalis atrás de uma tábua podre), a travessia
# 4 → 5, o delírio de escala (só o desenho muda, o corpo não), o eco de input (pulo e golpe
# repetidos 3 s depois; o golpe no lugar original), a Oxalis telegrafando o eco, a percepção que
# libera a visão e a fala longa, as três fases (eco a partir da II, sinestesia na III), a fala que
# se fecha ao ser interrompida e os dois finais (poupar = bom; golpear/matar = ruim).
# Não grava progresso (persist_progress=false). Rodar só pela cópia de tools/check_project.py.
const Chapters = preload("res://scripts/chapters.gd")
const LevelCentro = preload("res://scripts/parte5/level_centro.gd")
const Amanita = preload("res://scripts/parte5/boss_amanita.gd")
const AudioCues = preload("res://scripts/audio_cues.gd")
const Art = preload("res://scripts/parte5/centro_art.gd")
const PixelArt = preload("res://scripts/pixel_art.gd")

var game
var checks = 0
var failures = 0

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

func until(condition: Callable, limit: int, world = null) -> bool:
	for i in range(limit):
		if world != null and is_instance_valid(world):
			world.player.hp = 999
		if condition.call():
			return true
		await frames(1)
	return condition.call()

func _run() -> void:
	_check_level()
	game = load("res://scenes/main.tscn").instantiate()
	game.persist_progress = false
	root.add_child(game)
	await frames(3)
	check(Chapters.next_after(4) == 5 and Chapters.data(5).reward == "final" and Chapters.next_after(5) == 0, "capítulos: a parte 5 é a última e termina num final, não numa flor")
	await _check_travel()
	await _check_delirium()
	await _check_echo()
	await _check_secret()
	await _check_spare()
	await _check_kill()
	game.show_menu()
	await frames(3)
	game.queue_free()
	await frames(2)
	print("RESULT: ", checks - failures, "/", checks, " parte 5 checks passed")
	quit(0 if failures == 0 else 1)

func _check_level() -> void:
	check(LevelCentro.room_ids().size() == 6 and LevelCentro.all_memories().size() == 6 and LevelCentro.all_lotuses().size() == 3, "seis salas, seis memórias e três focos de luz")
	check(bool(LevelCentro.room("aneis").get("delirio", false)) and bool(LevelCentro.room("ecos").get("eco", false)), "salas que ensinam o delírio e o eco")
	var secret = LevelCentro.room("oxalis")
	check(secret.has("oxalis") and secret["exits"].size() == 1, "câmara da Oxalis é secreta (uma só ligação) e tem o altar")
	var raizes = LevelCentro.room("raizes")
	var hidden = false
	for plank in raizes["planks"]:
		for e in raizes["exits"]:
			if e["to"] == "oxalis" and plank.position.x <= e["zone"].position.x and plank.end.x >= e["zone"].end.x:
				hidden = true
	check(hidden, "uma tábua podre esconde o poço da câmara secreta")
	var sounds_ok = true
	for item in LevelCentro.all_memories():
		sounds_ok = sounds_ok and AudioCues.MEMORY_LOOP.has(item.id)
	check(sounds_ok and AudioCues.PART5_REGION_AUDIO.size() == LevelCentro.REGIONS.size(), "som de cada memória e perfil de áudio por sala")

func _check_travel() -> void:
	game.chapter = 4
	game.start_travel(5)
	await frames(5)
	check(game.state == "travel" and game.chapter == 5, "vitória da parte 4 leva à travessia até o Centro")
	game.travel.skip()
	await frames(40)
	check(game.state == "playing" and game.world.Level == LevelCentro and game.world.room["id"] == "borda", "fim da travessia começa na Borda da Raiz")
	check(game.audio.current_music == "centro", "trilha do Centro")

func _check_delirium() -> void:
	game.start_room("aneis", Vector2(80, 506))
	await frames(4)
	var world = game.world
	world.enemies.clear()
	var scales: Array[float] = []
	for i in range(300):
		await frames(1)
		scales.append(world.player.sprite.scale.x)
	# Mede a variação (vale para o desenho antigo, escala 4, e o pixel art novo, já ampliado).
	check(scales.max() / scales.min() > 1.35 and world.player.visual_scale != 1.0, "delírio: o desenho do druida cresce e encolhe")
	var shape: CollisionShape2D = null
	for child in world.player.get_children():
		if child is CollisionShape2D:
			shape = child
	check(shape != null and is_equal_approx((shape.shape as CapsuleShape2D).height, 76.0), "o corpo (colisão) não muda de tamanho")
	game.start_room("borda", Vector2(1200, 506), -1.0)
	await frames(3)
	var p = game.world.player
	check(is_equal_approx(p.visual_scale, 1.0) and (is_equal_approx(p.sprite.scale.x, 1.0) or is_equal_approx(p.sprite.scale.x, PixelArt.SCALE)), "fora das salas do delírio o desenho volta ao normal")

func _check_echo() -> void:
	game.start_room("ecos", Vector2(80, 506))
	await frames(10)
	var world = game.world
	var audio = game.audio
	world.enemies.clear()
	world.oxalis = true
	check(world.use_oxalis() and world.oxalis_time > 0, "Oxalis abre por 10 s")
	await until(func(): return world.player.is_on_floor(), 60)
	var start = world.player.position
	check(world.player.force_jump(), "pulo do druida")
	await frames(30)
	world.player.attack_cooldown = 0
	check(world.player.try_attack(), "golpe do druida")
	check(world.echoes.size() == 2, "no Salão dos Ecos as duas ações ficam guardadas")
	await frames(160)
	check(world.echo_log.size() >= 1 and world.echo_log[0].kind == "jump" and world.echo_log[0].pos.distance_to(start) < 4, "3 s depois o pulo se repete sozinho")
	await frames(40)
	var attack_echo = world.echo_log.filter(func(e): return e.kind == "attack")
	check(attack_echo.size() == 1 and audio.heard("cue:eco_repete"), "o golpe também se repete (no lugar original) e o eco tem som próprio")
	check(world.echoes.is_empty(), "um eco não gera outro")

func _check_secret() -> void:
	game.start_room("raizes", Vector2(80, 506))
	await frames(5)
	var world = game.world
	world.enemies.clear()
	var plank = world.planks[0]
	world.player.position = Vector2(plank.rect.get_center().x, plank.rect.position.y - 2)
	world.player.velocity = Vector2.ZERO
	await until(func(): return game.world != world and is_instance_valid(game.world) and game.world.room.get("id", "") == "oxalis" and game.state == "playing", 240)
	world = game.world
	check(world.room["id"] == "oxalis", "a tábua podre cede e o poço leva à câmara secreta")
	game.oxalis = false
	world.take_oxalis()
	check(game.oxalis and world.oxalis and game.audio.heard("cue:bencao_oxalis"), "a Oxalis Roxa é colhida")

func _arena() -> Node:
	game.start_world("arena")
	await frames(4)
	return game.world

func _check_spare() -> void:
	# Muita percepção: todas as memórias escutadas.
	game.memories.clear()
	for id in Chapters.ORDER:
		var level = load(String(Chapters.data(id).level))
		var items: Array = level.get_script_constant_map()["MEMORIES"] if level.get_script_constant_map().has("MEMORIES") else level.all_memories()
		for item in items:
			game.memories.append(String(item["id"]))
	check(is_equal_approx(game.perception(), 1.0), "percepção completa com todas as memórias")
	var world = await _arena()
	var boss = world.boss
	var audio = game.audio
	check(boss.get_script() == Amanita and boss.hp == 300 and game.boss_bar.max_value == 300 and audio.current_music == "amanita", "arena com a Amanita, barra de 300 e trilha final")
	check(boss.high_perception and boss.state == "vision", "com muita percepção há uma visão antes da luta")
	boss.receive_hit(50)
	check(boss.hp == 300, "durante a visão ela não recebe dano")
	await until(func(): boss.timer = minf(boss.timer, 0.05); return boss.state == "tell", 200, world)
	check(boss.state == "tell" and boss.speech_index == 3, "depois das três falas da visão a luta começa")
	boss.receive_hit(110)
	check(boss.phase == 2, "fase II com 190 de vida")
	await until(func(): return boss.state not in ["phase_shift"], 120, world)
	await until(func(): return world.echo_active(), 120, world)
	check(world.echo_active(), "na fase II o eco de input está ativo")
	boss.receive_hit(100)
	await until(func(): return boss.state not in ["phase_shift"], 120, world)
	await frames(30)
	check(boss.phase == 3 and audio.space_name == "caverna" and absf(world.camera.rotation) > 0.0, "fase III: sinestesia (eco sonoro e arena girando)")
	await until(func(): return boss.state in ["recover", "tell", "strike"], 200, world)
	boss.receive_hit(30)
	check(boss.state == "speech" and boss.speech.size() == 6, "com 20% ela para e fala (fala longa com muita percepção)")
	boss.receive_hit(50)
	check(boss.hp == 60, "ela não recebe dano enquanto fala")
	await until(func(): boss.timer = minf(boss.timer, 0.05); return game.state == "choice", 400, world)
	check(game.state == "choice" and boss.speech_done, "deixar a fala terminar revela a escolha")
	game._choose(true)
	await until(func(): return game.state == "ending", 240)
	check(game.ending == "bom" and boss.state == "gone", "poupar a Amanita leva ao final bom")
	check(audio.current_music == "final_bom", "música do final bom")
	game._ending("bom", 2)
	await frames(2)

func _check_kill() -> void:
	game.memories.clear()
	var world = await _arena()
	var boss = world.boss
	check(not boss.high_perception and boss.state == "intro", "sem memórias não há visão")
	await until(func(): return boss.state == "tell", 200, world)
	boss.receive_hit(240)
	check(boss.state == "speech" and boss.speech.size() == 3, "fala curta e seca com pouca percepção")
	await frames(2)
	world.player.attack_cooldown = 0
	world.player.try_attack()
	await frames(2)
	check(boss.speech_closed and world.interrupted and game.audio.heard("cue:fala_interrompida"), "atacar durante a fala fecha a janela de poupá-la")
	await until(func(): return boss.state not in ["phase_shift"], 120, world)
	boss.receive_hit(30)
	check(boss.state != "speech", "a fala não volta depois de interrompida")
	boss.receive_hit(999)
	check(boss.state == "dying", "golpe final")
	await until(func(): return game.state == "ending", 400, world)
	check(game.ending == "ruim" and game.audio.current_music == "final_ruim", "matar a Amanita leva ao final ruim")
