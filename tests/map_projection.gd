extends SceneTree

var checks = 0
var failures = 0
var entered = 0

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

func make_world(room_id: String):
	var world = load("res://scripts/world.gd").new()
	world.room_id = room_id
	root.add_child(world)
	world.enemies.clear()
	world.entered_arena.connect(func(): entered += 1)
	return world

func _run() -> void:
	var setup = load("res://scripts/main.gd").new()
	setup._setup_inputs()
	setup.free()
	var level = load("res://scripts/level_data.gd")
	check(level.ROOMS.size() == 9 and level.REGIONS.size() == 6, "nove salas e seis setores nomeados")
	# Marcadores de cada sala cabem no painel do mapa, com a câmera no centro da sala.
	for r in level.ROOMS:
		var world = make_world(String(r["id"]))
		var center = Vector2(float(r["width"]) * 0.5, 360)
		world.camera.position = center
		var panel = Rect2(center + Vector2(-580, -260), Vector2(1160, 420)).grow(-8)
		var points: Array = [Vector2(0, 0), Vector2(float(r["width"]), 650)]
		if bool(r.get("portal", false)):
			points.append(Vector2(float(r["width"]) - 66.0, 506))
		if r["lotus"] != null:
			points.append(r["lotus"])
		for memory in r["memories"]:
			points.append(memory["pos"])
		var inside = true
		for at in points:
			inside = inside and panel.has_point(world.map_point(at) - Vector2(6, 6)) and panel.has_point(world.map_point(at) + Vector2(6, 6))
		check(inside, "marcadores da sala %s cabem no painel" % r["id"])
		world.queue_free()
		await frames(2)
	# Sem portal na entrada: interagir na borda não entrega a arena.
	var world = make_world("entrada")
	world.player.restore(Vector2(1200, 490))
	await frames(8)
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	check(entered == 0 and world.player.position.x < 1255, "entrada não tem portal: interação na borda não entrega a arena")
	world.queue_free()
	await frames(2)
	# Câmera acompanha o piso baixo das galerias sem ocultar o personagem.
	world = make_world("galerias")
	world.player.restore(Vector2(1200, 650))
	await frames(60)
	check(world.player.is_on_floor() and world.camera.position.y >= 430 and world.camera.position.y <= 480, "câmera acompanha o piso baixo sem ocultar o personagem")
	var camera_y = world.camera.position.y
	Input.action_press("jump")
	await frames(16)
	Input.action_release("jump")
	await frames(5)
	check(absf(world.camera.position.y - camera_y) <= 4, "zona neutra não sobe junto de cada salto na galeria")
	world.queue_free()
	await frames(2)
	print("RESULT: ", checks - failures, "/", checks, " enlarged map projection checks passed")
	quit(0 if failures == 0 else 1)
