extends SceneTree

var game
var world
var directory = "res://docs/review/large_map/captures"
var trace: FileAccess

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func snap(label: String) -> void:
	# Invulnerabilidade isola os cenários; só o piscar é suprimido na foto.
	world.player.sprite.modulate = Color.WHITE
	await RenderingServer.frame_post_draw
	var result = root.get_texture().get_image().save_png(directory.path_join(label+".png"))
	if result != OK:
		push_error("Capture failed: "+label)
		quit(1)
	trace.store_csv_line(PackedStringArray([label,str(world.player.position.x),str(world.player.position.y),str(world.camera.position.x),str(world.camera.position.y),game.region_label.text]))
	trace.flush()
	print("CAPTURE: ",label," player=",world.player.position," camera=",world.camera.position)

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			directory = arg.trim_prefix("--capture-dir=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	DisplayServer.window_set_position(Vector2i(-32000,-32000))
	AudioServer.set_bus_mute(0,true)
	game = load("res://scenes/main.tscn").instantiate()
	game.persist_progress = false
	root.add_child(game)
	await process_frame
	game.ambience.stop()
	game.ambience.stream = null
	game.start_world("trail")
	world = game.world
	world.sound.disconnect(game.play_sound)
	trace = FileAccess.open(directory.path_join("positions.csv"),FileAccess.WRITE)
	trace.store_csv_line(PackedStringArray(["capture","x","y","camera_x","camera_y","region"]))
	var scenes = [
		["01_entrada", "entrada", Vector2(650, 490)],
		["02_ponte_viva", "ponte", Vector2(900, 282)],
		["03_poco_bacia", "poco", Vector2(1000, 650)],
		["04_fungo", "fungo", Vector2(640, 590)],
		["05_galerias_lotus", "galerias", Vector2(300, 578)],
		["06_galerias_alto", "galerias", Vector2(1200, 278)],
		["07_jardim", "jardim_alto", Vector2(1000, 354)],
		["08_copas_alto", "copas", Vector2(1380, 220)],
		["09_copas_vao", "copas", Vector2(850, 650)],
		["10_nicho", "nicho", Vector2(300, 490)],
		["11_vestibulo_bacia", "vestibulo", Vector2(750, 610)],
		["12_vestibulo_alto", "vestibulo", Vector2(990, 222)],
		["13_vestibulo_lotus", "vestibulo", Vector2(1700, 506)],
		["14_nest_portal", "vestibulo", Vector2(2494, 506)]
	]
	for scene in scenes:
		game.start_room(String(scene[1]), scene[2], 1.0)
		world = game.world
		world.player.invulnerable = 100
		world.player.facing = 1
		world.shots.clear()
		world.hazards.clear()
		world.camera_target = clampf(scene[2].x, 640, world._world_width() - 640)
		world.camera_target_y = clampf(scene[2].y - 210, 360, 480)
		await frames(10)
		await snap(scene[0])
	# Tab usa o mesmo caminho de input do jogo; o portal e as nove salas
	# devem caber no painel mesmo com a câmera no extremo novo da fase.
	game.start_room("vestibulo", Vector2(820, 298), 1.0)
	world = game.world
	await frames(5)
	Input.action_press("map")
	await frames(2)
	Input.action_release("map")
	await frames(2)
	await snap("15_complete_map")
	Input.action_press("map")
	await frames(2)
	Input.action_release("map")
	trace.close()
	trace = null
	print("CAPTURE_COMPLETE: 15 scenes")
	await game.shutdown()
