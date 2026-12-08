extends SceneTree

# Parte 4 · Antigo Mercado → Phalloides & Pantherina, as Irmãs Amanita (GDD v2 §7.4).
# Confere: salas (grafo, memórias-objeto, frutos verdadeiros e iscas, sala faminta, pratos da
# balança e tábuas), a travessia 3 → 4, o que a trilha ensina (frutos com cheiro honesto; dash
# faminto que recarrega acertando), a Coroa-de-Cristo refletindo o golpe, o chefe duplo em turnos,
# a fase II quando uma irmã cai, a oferta com um fruto de cada e a vitória que entrega a Coroa.
# Não grava progresso (persist_progress=false). Rodar só pela cópia de tools/check_project.py.
const Chapters = preload("res://scripts/chapters.gd")
const LevelMercado = preload("res://scripts/parte4/level_mercado.gd")
const Irmas = preload("res://scripts/parte4/boss_irmas.gd")
const AudioCues = preload("res://scripts/audio_cues.gd")
const Art = preload("res://scripts/parte4/mercado_art.gd")

var game
var checks = 0
var failures = 0
var kinds_seen: Array[String] = []
var actors_seen: Array[String] = []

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

## Espera a condição; com `world`, mantém o druida vivo a cada quadro (o teste não joga).
func until(condition: Callable, limit: int, world = null) -> bool:
	for i in range(limit):
		if world != null and is_instance_valid(world):
			world.player.hp = 999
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
	check(Chapters.next_after(3) == 4 and Chapters.data(4).reward == "coroa", "capítulos: a parte 4 vem depois da 3 e dá a Coroa-de-Cristo")
	await _check_travel()
	await _check_trail()
	await _check_hunger_and_thorns()
	await _check_arena()
	game.show_menu()
	await frames(3)
	game.queue_free()
	await frames(2)
	print("RESULT: ", checks - failures, "/", checks, " parte 4 checks passed")
	quit(0 if failures == 0 else 1)

func _check_level() -> void:
	var ids = LevelMercado.room_ids()
	check(ids.size() == 6 and ids[0] == LevelMercado.START_ROOM, "seis salas, começando no portão")
	check(LevelMercado.all_memories().size() == 6 and LevelMercado.all_lotuses().size() == 3, "seis memórias e três focos de luz")
	var objects_ok = true
	var sounds_ok = true
	for item in LevelMercado.all_memories():
		var raw = {}
		for r in LevelMercado.ROOMS:
			for m in r["memories"]:
				if m["id"] == item.id:
					raw = m
		objects_ok = objects_ok and raw.has("object") and Art.SPRITES.has("mem_" + String(raw["object"])) and "\n" in String(item.text)
		sounds_ok = sounds_ok and AudioCues.MEMORY_LOOP.has(item.id) and AudioCues.LOOPS.has(AudioCues.MEMORY_LOOP[item.id])
	check(objects_ok, "memórias são objetos do cenário com texto (ata 2.3)")
	check(sounds_ok, "cada memória tem sinal sonoro")
	var real = 0
	var fake = 0
	var hunger_rooms = 0
	for r in LevelMercado.ROOMS:
		for f in r.get("fruits", []):
			if f["real"]:
				real += 1
			else:
				fake += 1
		if r.get("hunger", false):
			hunger_rooms += 1
	check(real >= 5 and fake >= 5, "frutos verdadeiros e iscas espalhados pela trilha")
	check(hunger_rooms == 1, "uma sala ensina a fome do dash (porão)")
	var room = LevelMercado.room("praca")
	check(room["movers"].size() == 2 and room["branches"].size() == room["props"].size(), "praça com os dois pratos da balança e colisão vinda das plataformas tipadas")
	check(LevelMercado.room("galeria")["planks"].size() == 2, "galeria com tábuas que cedem")
	check(AudioCues.PART4_REGION_AUDIO.size() == LevelMercado.REGIONS.size(), "um perfil de áudio por sala")

func _check_travel() -> void:
	game.chapter = 3
	game.start_travel(4)
	await frames(5)
	check(game.state == "travel" and game.chapter == 4 and game.travel.path.size() == 2, "vitória da parte 3 leva à travessia até o mercado")
	game.travel.skip()
	await frames(40)
	var world = game.world
	check(game.state == "playing" and world != null and world.Level == LevelMercado and world.room["id"] == "portao", "fim da travessia começa o mercado no portão")

func _check_trail() -> void:
	var world = game.world
	var audio = game.audio
	await frames(5)
	check(audio.current_music == "mercado" and audio.current_ambience == "mercado", "trilha e ambiente do mercado")
	check(world.has_node("SalaProps") and not _terrain_visible(world), "chão e plataformas com arte própria (raízes ocultas)")
	check(game.region_label.text == "PORTÃO DO MERCADO", "HUD mostra a sala")
	# Fruto verdadeiro: cura, cheiro dourado e fungada doce.
	world.enemies.clear()
	world.player.hp = 3
	var fruit = world.fruits[0]
	check(fruit.real, "o primeiro fruto do portão é verdadeiro (ensina a cura)")
	world.player.position = fruit.pos + Vector2(-140, 0)
	await frames(3)
	check(audio.heard("cue:fungada_doce"), "de perto, o fruto verdadeiro tem cheiro doce")
	world.player.position = fruit.pos
	await frames(3)
	check(world.player.hp == 4 and audio.heard("cue:fruta_real"), "fruto verdadeiro cura 1")
	# Rua das barracas: um par verdadeiro e isca lado a lado.
	game.start_room("barracas", Vector2(80, 506))
	await frames(4)
	world = game.world
	world.enemies.clear()
	check(world.room["id"] == "barracas" and world.player.position.x < 120, "troca de sala pela borda chega do lado certo")
	var bait = null
	for f in world.fruits:
		if not f.real:
			bait = f
	world.player.hp = 3
	world.player.invulnerable = 0
	world.player.position = bait.pos + Vector2(150, 0)
	await frames(3)
	check(audio.heard("cue:fungada_azeda"), "a isca tem cheiro azedo")
	world.player.position = bait.pos
	await frames(3)
	check(world.player.hp == 2 and audio.heard("cue:fruta_falsa"), "fruto-isca fere 1")

func _terrain_visible(world) -> bool:
	for child in world.get_children():
		if child.get_script() == load("res://scripts/terrain.gd"):
			return child.visible
	return false

func _check_hunger_and_thorns() -> void:
	game.start_room("porao", Vector2(885, 90), 1.0, 300.0)
	await frames(60)
	var world = game.world
	var audio = game.audio
	keep_alive(world)
	check(world.room["id"] == "porao" and world.player.dash_hunger and world.player.dash_fed, "no porão o dash fica faminto (começa pronto)")
	await until(func(): return world.player.is_on_floor(), 120)
	# Só um inimigo, longe, para o golpe que sacia a fome (nenhum ataque no meio do teste).
	var keep = world.enemies[0]
	world.enemies.clear()
	world.enemies.append(keep)
	keep.x = 200.0
	keep.home = 200.0
	world.player.velocity = Vector2.ZERO
	check(world.player.try_dash(), "primeiro dash sai")
	await frames(45)
	check(not world.player.dash_fed and not world.player.try_dash(), "sem acertar ninguém, o dash não recarrega")
	await frames(2)
	check(audio.heard("cue:fome_vazia"), "dash faminto tem som próprio")
	# Um acerto num inimigo sacia a fome.
	var enemy = world.enemies[0]
	enemy.hp = 24
	world.player.position = Vector2(enemy.x - 100, enemy.y)
	world._on_slash(world.player.position + Vector2(0, -40), 1.0)
	check(world.player.dash_fed and audio.heard("cue:fome_saciada"), "acertar um inimigo devolve o dash")
	# Coroa-de-Cristo: espinhos refletem o próximo golpe.
	world.coroa = true
	check(world.use_coroa() and world.player.thorns > 0, "R cobre o druida de espinhos")
	var hp_before = world.player.hp
	enemy.hp = 24
	world.player.invulnerable = 0
	world.player.take_damage(1, Vector2(enemy.x, enemy.y - 40))
	await frames(2)
	check(world.player.hp == hp_before and enemy.hp < 24 and audio.heard("cue:coroa_reflete"), "o golpe volta para quem bateu")
	check(not world.use_coroa(), "a Coroa tem recarga")
	world.coroa = false

func _check_arena() -> void:
	game.start_world("arena")
	await frames(4)
	var world = game.world
	var audio = game.audio
	var boss = world.boss
	keep_alive(world)
	check(boss.get_script() == Irmas and boss.hp == 220 and game.boss_bar.max_value == 220, "arena com as duas irmãs e barra de 220")
	check(world.player.dash_hunger and audio.current_music == "irmas" and audio.heard("cue:irmas_rugido"), "fome do dash, trilha de combate e rugido")
	boss.tell_started.connect(func(_p, _d): kinds_seen.append(boss.kind()); actors_seen.append(String(boss.acting().name)))
	await until(func(): return kinds_seen.size() >= 4, 900, world)
	keep_alive(world)
	check(kinds_seen.slice(0, 4) == ["bote", "verrugas", "isca", "nuvem"], "turnos alternados: bote, verrugas, isca, nuvem")
	check(actors_seen.slice(0, 2) == ["phalloides", "pantherina"], "Phalloides abre, Pantherina responde")
	check(audio.heard("telegraph:tell_bote") and audio.heard("telegraph:tell_verrugas"), "avisos no bus Telegraph")
	await until(func(): return boss.kind() == "oferta" and boss.acting().state == "strike", 900, world)
	await frames(2)
	var offer = world.fruits.filter(func(f): return f.source == "oferta")
	check(offer.size() == 2 and offer.filter(func(f): return f.real).size() == 1, "a oferta de Pantherina tem um fruto verdadeiro e um falso")
	# A primeira irmã cai: fase II.
	await until(func(): return boss.state == "fight", 200, world)
	boss.hit_sister(0, 999)
	await frames(2)
	check(boss.phase == 2 and boss.state == "phase_shift" and boss.hp == boss.sisters[1].hp, "Phalloides cai: fase II e a barra mostra só a irmã viva")
	kinds_seen.clear()
	actors_seen.clear()
	await until(func(): return kinds_seen.size() >= 3, 900, world)
	keep_alive(world)
	check(actors_seen.filter(func(a): return a != "pantherina").is_empty() and kinds_seen.slice(0, 3) == ["verrugas", "nuvem", "bote"], "a sobrevivente age sozinha e herda o bote da irmã")
	# Espinhos na arena acertam a irmã mais próxima.
	world.coroa = true
	world.coroa_cooldown = 0
	world.use_coroa()
	var before = boss.sisters[1].hp
	world.player.invulnerable = 0
	world.player.take_damage(1, boss.sisters[1].pos)
	await frames(2)
	check(boss.sisters[1].hp == before - 12, "a Coroa reflete o golpe na irmã")
	# Vitória.
	boss.hit_sister(1, 999)
	await frames(3)
	check(boss.state == "dying" and audio.heard("cue:chefe_colapso") and not world.player.dash_hunger, "colapso da última irmã encerra a fome")
	await frames(175)
	check(world.reward_ready, "luz da recompensa após o colapso")
	world.player.position = Vector2(world.reward_position.x, 590)
	world.player.velocity = Vector2.ZERO
	await frames(6)
	world.activate_lotus(world.reward_position)
	await frames(220)
	check(game.state == "victory" and game.coroa and game.chapter == 4, "vitória entrega a Coroa-de-Cristo")
	check(audio.heard("cue:bencao_coroa"), "bênção da Coroa")
