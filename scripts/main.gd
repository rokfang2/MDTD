extends Node2D

const World = preload("res://scripts/world.gd")
const Chapters = preload("res://scripts/chapters.gd")
const AudioDirector = preload("res://scripts/audio_director.gd")
const AudioCues = preload("res://scripts/audio_cues.gd")
const OriginalMenu = preload("res://scenes/main_menu.tscn")
const Intro = preload("res://scripts/intro.gd")
const ChapterTransition = preload("res://scripts/chapter_transition.gd")
const EndingArt = preload("res://scripts/parte5/ending_art.gd")
const DialogFrame = preload("res://scripts/dialog_frame.gd")
const SAVE_PATH = "user://progress.json"
const CREAM = Color("f4e8ca")
const MINT = Color("a5d9bc")
var state = "menu"
var world
var layer: CanvasLayer
var ui: Control
var hud: Control
var health_label: Label
var status_label: Label
var prompt_label: Label
var notice_label: Label
var boss_bar: ProgressBar
var boss_name: Label
var notice_time = 0.0
var clock = 0.0
var save_data: Dictionary = {}
var checkpoint = Vector2(130, 490)
var memories: Array[String] = []
# Sala atual da fase 1 e sala do checkpoint (o save guarda as duas).
var room_id = "entrada"
var checkpoint_room = "entrada"
var checkpoint_lit = false
var flower = false
var chefe1 = false          # o Hospedeiro do Ninho foi vencido (capítulo 1)
var corpse_x = 1668.0       # onde o corpo dele ficou, em x da sala do Ninho
var carry_hp = -1           # vida do druida levada de uma sala para a outra (-1: nasce cheio)
const NINHO_ARENA_BG = "res://assets/textures/cena_ninho.png"
const NINHO_ARENA_REGION = Rect2(1440, 232, 1280, 720)   # câmara do Ninho, faixa de terra em y 590
# Dash: na fase 1 só existe depois do Mirante (cena de ganho); nas outras fases vem liberado.
var dash = true
var fala
const DASH_SLIDES = [
	{"image": "res://assets/intro/dash_1_copas.png", "text": "No alto das copas, o vento da Rede já não prende o druida. Ele vê a floresta inteira de cima."},
	{"image": "res://assets/intro/dash_2_impulso.png", "text": "O vento entra no seu corpo e vira impulso. Agora ele avança num salto de ar.  (Shift: dash)"},
]
# Capítulo atual (scripts/chapters.gd) e flor da parte 3.
var chapter = 1
var lavanda = false
var coroa = false
# Frutos da trilha já comidos nesta vida (partes com frutos); limpa ao morrer e ao trocar de capítulo.
var eaten_fruits: Array = []
# Oxalis Roxa (parte 5, secreta) e o final alcançado ("bom"/"ruim").
var oxalis = false
var ending = ""
var title_font: SystemFont
var sfx: AudioStreamPlayer
var ambience: AudioStreamPlayer
var audio
var muted = false
var captures: Array[String] = []
var shutting_down = false
var persist_progress = true
var region_label: Label
var menu_scene
var intro
var travel

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_setup_inputs()
	title_font = SystemFont.new()
	title_font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	title_font.font_weight = 700
	layer = CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	layer.add_child(hud)
	ui = Control.new()
	layer.add_child(ui)
	# Áudio responsivo (ata 27/10): buses, trilhas por zona, avisos, lótus, memórias e falas.
	audio = AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)
	sfx = audio.sfx_player()
	ambience = audio.ambience_player()
	_read_save()
	show_menu()
	var args = OS.get_cmdline_user_args()
	if "--parte3-arena" in args:
		chapter = 3
		start_world("arena")
	elif "--parte3" in args:
		chapter = 3
		checkpoint = Chapters.data(3).start
		start_world("trail")
	elif "--parte4" in args or "--parte4-arena" in args or "--parte5" in args or "--parte5-arena" in args:
		# Atalho de teste: entra direto na parte 4 ou 5 com as flores das fases anteriores.
		chapter = 5 if ("--parte5" in args or "--parte5-arena" in args) else 4
		flower = true
		lavanda = true
		coroa = chapter == 5
		checkpoint = Chapters.data(chapter).start
		room_id = _start_room(chapter)
		checkpoint_room = room_id
		checkpoint_lit = false
		start_world("arena" if ("--parte4-arena" in args or "--parte5-arena" in args) else "trail")
	elif "--arena" in args:
		start_world("arena")
	elif "--trail" in args:
		start_world("trail")
	elif "--santuario" in args:
		start_world("sanctuary")
	for arg in args:
		if arg.begins_with("--capture="):
			captures.append(arg.trim_prefix("--capture="))
	if not captures.is_empty():
		_capture.call_deferred()

func _setup_inputs() -> void:
	var bindings = {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE, KEY_W, KEY_UP], "dash": [KEY_SHIFT, KEY_K], "attack": [KEY_J, KEY_X], "down": [KEY_S, KEY_DOWN], "map": [KEY_TAB], "interact": [KEY_E], "flower": [KEY_F], "lavanda": [KEY_Q], "coroa": [KEY_R], "oxalis": [KEY_C], "pause": [KEY_ESCAPE], "mute": [KEY_M]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	var mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mouse)

func _process(dt: float) -> void:
	if shutting_down:
		return
	clock += dt
	if Input.is_action_just_pressed("mute"):
		muted = not muted
		AudioServer.set_bus_mute(0, muted)
	if Input.is_action_just_pressed("pause"):
		if state == "playing":
			show_pause()
		elif state in ["paused", "memory"]:
			resume_game()
		elif state == "controls":
			show_menu()
	if world != null and is_instance_valid(world) and state == "playing":
		_update_hud(dt)
	queue_redraw()

func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _label(parent: Node, text: String, at: Vector2, size: int = 20, color: Color = CREAM, width: float = 650, serif: bool = false) -> Label:
	var label = Label.new()
	label.text = text
	label.position = at
	label.size.x = width
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if parent == hud:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 2)
	if serif:
		label.add_theme_font_override("font", title_font)
	parent.add_child(label)
	return label

# Texto que quebra linha. O autowrap precisa ser ligado ANTES de definir o tamanho: sem ele a largura
# mínima do Label é a do texto inteiro, e o Control ignora uma largura menor (o texto vazava da caixa).
func _wrapped_label(parent: Node, text: String, at: Vector2, size: int, color: Color, box: Vector2) -> Label:
	var label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 5)
	label.custom_minimum_size = Vector2(box.x, 0)
	label.position = at
	label.size = box
	parent.add_child(label)
	return label

func _panel(parent: Node, rect: Rect2, color: Color = Color("101e25")) -> Panel:
	var panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("49635c")
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _button(parent: Node, text: String, at: Vector2, callback: Callable, primary: bool = false, width: float = 310) -> Button:
	var button = Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 48)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	for style_name in ["normal", "hover", "pressed", "focus"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("dce5bf") if primary else Color(0.04, 0.1, 0.12, 0.9)
		if style_name in ["hover", "focus"]:
			style.bg_color = Color("f2e8cc") if primary else Color("29453e")
		style.border_color = Color("c8d9ad") if primary else Color("698675")
		style.set_border_width_all(1)
		style.set_corner_radius_all(0)
		button.add_theme_stylebox_override(style_name, style)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, Color("172a28") if primary else CREAM)
	button.pressed.connect(callback)
	parent.add_child(button)
	audio.bind_button(button)
	return button

func show_menu() -> void:
	state = "menu"
	if is_instance_valid(fala):
		fala.stop()
	if world != null and is_instance_valid(world):
		remove_child(world)
		world.queue_free()
		world = null
	_clear(ui)
	_clear(hud)
	_remove_menu()
	_remove_intro()
	_remove_travel()
	menu_scene = OriginalMenu.instantiate()
	menu_scene.start_requested.connect(start_intro)
	menu_scene.continue_requested.connect(continue_game)
	menu_scene.controls_requested.connect(show_controls)
	menu_scene.exit_requested.connect(shutdown)
	add_child(menu_scene)
	menu_scene.configure_save(save_data.has("checkpoint"))
	audio.enter_menu()
	audio.connect_ui(menu_scene)

func _remove_menu() -> void:
	if is_instance_valid(menu_scene):
		remove_child(menu_scene)
		menu_scene.queue_free()
	menu_scene = null

func start_intro() -> void:
	# Start / Novo jogo: a introdução em imagens vem antes da jornada. Continuar vai direto ao jogo.
	_remove_menu()
	_remove_intro()
	state = "intro"
	intro = Intro.new()
	intro.finished.connect(_intro_finished)
	add_child(intro)

func _intro_finished() -> void:
	_remove_intro()
	new_game()

func _remove_intro() -> void:
	if is_instance_valid(intro):
		remove_child(intro)
		intro.queue_free()
	intro = null

func show_controls() -> void:
	_remove_menu()
	state = "controls"
	_clear(ui)
	_panel(ui, Rect2(230, 75, 820, 575), Color(0.035, 0.075, 0.1, 0.97))
	_label(ui, "A memória do corpo", Vector2(280, 105), 38, CREAM, 720, true)
	_label(ui, "Cada movimento é uma escolha. Cada luz, um retorno.", Vector2(282, 165), 18, MINT)
	var rows = [["A / D   ou   ← / →", "Mover"], ["Espaço / W / ↑", "Pular · solte antes para um salto curto"], ["Shift / K", "Dash · invulnerabilidade breve"], ["J / X / clique esquerdo", "Lâmina de espinho"], ["E", "Luz de oração, memórias e passagem"], ["F", "Calêndula · após derrotar o guardião"], ["Q", "Lavanda · após derrotar o Claviceps (parte 3)"], ["Esc   /   M", "Pausa   /   ativar ou silenciar som"]]
	for i in range(rows.size()):
		_label(ui, rows[i][0], Vector2(285, 214 + i * 38), 17, CREAM, 280)
		_label(ui, rows[i][1], Vector2(565, 214 + i * 38), 17, Color("b5c7be"), 460)
	_button(ui, "Voltar", Vector2(282, 557), show_menu, true, 230).grab_focus()

func new_game() -> void:
	chapter = Chapters.ORDER[0]
	checkpoint = Chapters.data(chapter).start
	room_id = _start_room(chapter)
	checkpoint_room = room_id
	checkpoint_lit = false
	eaten_fruits.clear()
	memories.clear()
	flower = false
	chefe1 = false
	corpse_x = 1668.0
	dash = chapter != 1
	lavanda = false
	coroa = false
	oxalis = false
	# Novo jogo nasce no Santuário do Lótus; a saída dele leva à trilha.
	start_world("sanctuary")
	audio.play("lotus_renascimento")

## Sala inicial de um capítulo com salas (fases lineares ignoram).
func _start_room(id: int) -> String:
	return String(Chapters.data(id).get("start_room", "entrada"))

## Travessia até o próximo capítulo: mapa do reino com o trajeto e falas; depois começa a fase.
func start_travel(id: int) -> void:
	var leaving = chapter
	chapter = id
	if id != 1:
		dash = true
	checkpoint = Chapters.data(id).start
	room_id = _start_room(id)
	checkpoint_room = room_id
	checkpoint_lit = false
	eaten_fruits.clear()
	_write_save()
	if world != null and is_instance_valid(world):
		remove_child(world)
		world.queue_free()
		world = null
	_clear(ui)
	_clear(hud)
	state = "travel"
	audio.set_focus("")
	audio.stop_speech()
	audio.set_music(String(Chapters.data(id).get("travel_music", "flor")), 1.5)
	audio.set_ambience("", 1.5)
	_remove_travel()
	travel = ChapterTransition.new()
	travel.setup(leaving, id)
	travel.finished.connect(_travel_finished.bind(id))
	add_child(travel)

func _travel_finished(id: int) -> void:
	_remove_travel()
	start_chapter(id)

func _remove_travel() -> void:
	if is_instance_valid(travel):
		remove_child(travel)
		travel.queue_free()
	travel = null

## Começa um capítulo do início (ex.: da tela de vitória da parte 1 para a parte 3) e salva.
func start_chapter(id: int) -> void:
	chapter = id
	checkpoint = Chapters.data(id).start
	room_id = _start_room(id)
	checkpoint_room = room_id
	checkpoint_lit = false
	eaten_fruits.clear()
	_write_save()
	start_world("trail")
	audio.play("lotus_renascimento")
	if String(Chapters.data(id).intro_notice) != "":
		show_notice(Chapters.data(id).intro_notice, 5)

func continue_game() -> void:
	var saved = save_data.get("checkpoint", [130, 490])
	checkpoint = Vector2(float(saved[0]), float(saved[1]))
	memories.assign(save_data.get("memories", []))
	flower = bool(save_data.get("flower", false))
	chefe1 = bool(save_data.get("chefe1", flower))
	corpse_x = float(save_data.get("corpse_x", 1668.0))
	dash = bool(save_data.get("dash", int(save_data.get("chapter", 1)) != 1))
	lavanda = bool(save_data.get("lavanda", false))
	coroa = bool(save_data.get("coroa", false))
	oxalis = bool(save_data.get("oxalis", false))
	ending = str(save_data.get("ending", ""))
	# Saves antigos não têm capítulo: são da parte 1.
	var saved_chapter = int(save_data.get("chapter", 1))
	chapter = saved_chapter if Chapters.has(saved_chapter) else 1
	# Sem o campo novo, um checkpoint diferente do início é uma lótus.
	checkpoint_lit = bool(save_data.get("checkpoint_lit", checkpoint.distance_to(Chapters.data(chapter).start) > 1.0))
	if chapter == 1:
		# Sala do checkpoint salva; saves do mapa linear antigo caem na
		# lótus da sala correspondente à lótus antiga mais próxima.
		var lotuses: Array = load(Chapters.data(1).level).all_lotuses()
		checkpoint_room = str(save_data.get("room", ""))
		var valid = false
		for entry in lotuses:
			if checkpoint_room == entry["room"] and checkpoint == entry["pos"]:
				valid = true
		if not valid:
			if checkpoint.distance_to(Chapters.data(1).start) > 1.0:
				var old_lotuses = [1490.0, 5310.0, 8470.0]
				var best = 0
				for i in range(old_lotuses.size()):
					if absf(checkpoint.x - old_lotuses[i]) < absf(checkpoint.x - old_lotuses[best]):
						best = i
				checkpoint = lotuses[best]["pos"]
				checkpoint_room = lotuses[best]["room"]
			else:
				checkpoint_room = "entrada"
		room_id = checkpoint_room
	elif Chapters.data(chapter).has("start_room"):
		# Capítulos com salas (parte 4+): a sala e o foco salvos precisam existir;
		# senão o druida volta ao início do capítulo.
		var lotuses: Array = load(Chapters.data(chapter).level).all_lotuses()
		checkpoint_room = str(save_data.get("room", ""))
		var valid = false
		for entry in lotuses:
			if checkpoint_room == entry["room"] and checkpoint == entry["pos"]:
				valid = true
		if not valid:
			checkpoint = Chapters.data(chapter).start
			checkpoint_room = _start_room(chapter)
			checkpoint_lit = false
		room_id = checkpoint_room
	else:
		# Parte 3: um ponto salvo que não é mais um foco de luz (layout mudou) vai para o mais próximo.
		var lotuses: Array = load(Chapters.data(chapter).level).LOTUSES
		if checkpoint.distance_to(Chapters.data(chapter).start) > 1.0 and not lotuses.has(checkpoint):
			var nearest = lotuses[0]
			for at in lotuses:
				if at.distance_to(checkpoint) < nearest.distance_to(checkpoint):
					nearest = at
			checkpoint = nearest
	start_world("trail")
	audio.play("lotus_renascimento")

func start_world(mode: String) -> void:
	_create_world(mode)

# Transição de sala: reconstrói o mundo na sala de destino, com o druida
# entrando pelo lado da saída (esquerda ao avançar, direita ao voltar).
# spawn_vy é a velocidade vertical de chegada (caindo do topo ou subindo
# da boca do poço); nas bordas é zero.
func start_room(id: String, spawn: Vector2, facing: float = 1.0, spawn_vy: float = 0.0) -> void:
	# Ninho (capítulo 1): sem a Calêndula, a câmara ainda tem o guardião — vira a luta.
	if id == "ninho" and chapter == 1 and not chefe1:
		_create_world("arena")
		return
	room_id = id
	_create_world("trail", spawn, true, facing, spawn_vy)

func _on_room_exited(exit: Dictionary) -> void:
	if state != "playing" or world == null or not is_instance_valid(world):
		return
	# Saída que avança de fase (ex.: o poço das Ruínas): vai para a travessia do próximo capítulo.
	if String(exit["to"]) == "@proxima_fase":
		var next = Chapters.next_after(chapter)
		if next != 0:
			start_travel(next)
			return
	state = "transition"
	world.process_mode = Node.PROCESS_MODE_DISABLED
	# Fade de saída sobre o HUD (filho de layer, não de ui, para _clear não removê-lo).
	var fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.size = Vector2(1280, 720)
	layer.add_child(fade)
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.25)
	await tween.finished
	if not is_instance_valid(fade):
		return
	# A vida não reseta ao trocar de sala: só a lótus (salvar) e a morte a restauram.
	carry_hp = world.player.hp if is_instance_valid(world) else -1
	start_room(String(exit["to"]), exit["spawn"], float(exit.get("facing", 1.0)), float(exit.get("spawn_vy", 0.0)))
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var tween2 = create_tween()
	tween2.tween_property(fade, "color:a", 0.0, 0.25)
	await tween2.finished
	if is_instance_valid(world):
		world.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(fade):
		fade.queue_free()
	state = "playing"

func _on_checkpoint_activated(at: Vector2) -> void:
	checkpoint = at
	checkpoint_room = room_id
	checkpoint_lit = true
	_write_save()

func _create_world(mode: String, spawn: Vector2 = Vector2.ZERO, has_spawn: bool = false, facing: float = 1.0, spawn_vy: float = 0.0) -> void:
	_remove_menu()
	if world != null and is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	var info = Chapters.data(chapter)
	world = load(info.world).new()
	world.mode = mode
	world.audio = audio
	world.checkpoint = checkpoint
	world.checkpoint_lit = checkpoint_lit
	world.memories.assign(memories)
	world.flower = flower
	world.lavanda = lavanda
	world.coroa = coroa
	if "eaten_fruits" in world:
		world.eaten_fruits = eaten_fruits
	if "oxalis" in world:
		world.oxalis = oxalis
	if "perception" in world:
		world.perception = perception()
	if world.has_signal("ending_chosen"):
		world.ending_chosen.connect(_ending)
		world.choice_offered.connect(_show_choice)
		world.oxalis_found.connect(func(): oxalis = true; _build_hud(world.mode))
	if mode == "trail" and world.use_rooms:
		world.room_id = room_id
		world.checkpoint_room = checkpoint_room
		world.spawn_point = spawn
		world.has_spawn = has_spawn
		world.spawn_facing = facing
		world.spawn_vy = spawn_vy
	if mode == "arena" and chapter == 1:
		# A luta do capítulo 1 é na câmara do Ninho: o druida chega pelo túnel da direita.
		world.arena_bg = NINHO_ARENA_BG
		world.arena_bg_region = NINHO_ARENA_REGION
		world.arena_player_spawn = Vector2(1080, 590)
		world.arena_boss_x = 300.0
		world.arena_reward = false
		world.guardian_fallen.connect(_guardian_fallen)
	if mode == "trail" and chapter == 1:
		world.ninho_corpse_x = corpse_x if chefe1 else -1.0
		world.calendula_found.connect(_calendula_found)
	world.entered_arena.connect(func(): start_world.call_deferred("arena"))
	world.entered_trail.connect(func(): start_world.call_deferred("trail"))
	world.room_exited.connect(_on_room_exited)
	world.checkpoint_activated.connect(_on_checkpoint_activated)
	world.memory_found.connect(_memory_found)
	world.reward_claimed.connect(_victory)
	world.toast.connect(show_notice)
	world.sound.connect(play_sound)
	state = "playing"
	_clear(ui)
	_build_hud(mode)
	add_child(world)
	world.player.died.connect(_death)
	if carry_hp > 0:
		world.player.hp = carry_hp
	carry_hp = -1
	world.player.can_dash = dash
	if world.has_signal("speech"):
		world.speech.connect(show_speech)
		world.dash_gained.connect(_dash_cutscene)
	if mode == "arena":
		show_notice(info.arena_notice, 3)

func _build_hud(mode: String) -> void:
	_clear(hud)
	# HUD com a aparência do popup de memória: a mesma moldura pixelada
	# (DialogFrame) de _overlay/_memory_found — musgo no topo, raízes na
	# base, lótus dourada e esporos — em vez do painel plano anterior.
	# O cartão ficou mais alto (104 px) para a lótus não cobrir o título
	# nem os losangos de vida.
	var frame = DialogFrame.new()
	frame.setup(Rect2(28, 24, 335, 104), DialogFrame.MOSS)
	hud.add_child(frame)
	var hud_title = _label(frame, "O INVOCADO", Vector2(17, 12), 12, MINT, 300)
	hud_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hud_title.add_theme_constant_override("shadow_offset_x", 1)
	hud_title.add_theme_constant_override("shadow_offset_y", 2)
	health_label = _label(frame, "", Vector2(17, 48), 26, CREAM, 300)
	health_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	health_label.add_theme_constant_override("shadow_offset_x", 1)
	health_label.add_theme_constant_override("shadow_offset_y", 2)
	status_label = _label(hud, "", Vector2(32, 138), 16, CREAM, 800)
	var info = Chapters.data(chapter)
	var region = info.trail_region if mode == "trail" else (String(info.get("sanctuary_region", "SANTUÁRIO DO LÓTUS")) if mode == "sanctuary" else info.arena_region)
	var label = _label(hud, region, Vector2(850, 30), 16, CREAM, 400)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	region_label = label
	var subtitle = info.trail_subtitle if mode == "trail" else (String(info.get("sanctuary_subtitle", "ONDE O DRUIDA NASCE")) if mode == "sanctuary" else info.arena_subtitle)
	label = _label(hud, subtitle, Vector2(830, 57), 12, MINT, 420)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice_label = _label(hud, "", Vector2(230, 162), 17, CREAM, 820)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	notice_label.add_theme_constant_override("shadow_offset_x", 2)
	notice_label.add_theme_constant_override("shadow_offset_y", 2)
	prompt_label = _label(hud, "", Vector2(200, 623), 18, CREAM, 880)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	var keys = "A D  mover     Espaço  pular     Shift  dash     J / clique  atacar     E  interagir     Esc  pausa"
	var extra = 0
	if lavanda:
		keys += "     Q  Lavanda"
		extra += 1
	if coroa:
		keys += "     R  Coroa"
		extra += 1
	if oxalis:
		keys += "     C  Oxalis"
		extra += 1
	_label(hud, keys, Vector2(280 - extra * 50, 687), 13, Color("bbd1c6"), 1040)
	if mode == "arena":
		boss_name = _label(hud, info.boss_name, Vector2(320, 624), 19, CREAM, 640, true)
		boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_bar = ProgressBar.new()
		boss_bar.position = Vector2(320, 659)
		boss_bar.size = Vector2(640, 10)
		boss_bar.max_value = info.boss_hp
		boss_bar.show_percentage = false
		var fill = StyleBoxFlat.new()
		fill.bg_color = Color("fcca49")
		fill.set_corner_radius_all(0)
		boss_bar.add_theme_stylebox_override("fill", fill)
		var back = StyleBoxFlat.new()
		back.bg_color = Color("11303a")
		back.set_corner_radius_all(0)
		boss_bar.add_theme_stylebox_override("background", back)
		hud.add_child(boss_bar)

func _update_hud(dt: float) -> void:
	health_label.text = _health_text()
	if world.mode == "trail":
		if world.use_rooms and not world.room.is_empty():
			region_label.text = String(world.room["name"]).to_upper()
		else:
			for region in world.Level.REGIONS:
				if world.player.position.x >= region.start:
					region_label.text = region.name.to_upper()
	var status = ""
	if world.player.numb > 0:
		status += "DORMÊNCIA %.1fs   " % world.player.numb
	elif not dash:
		pass
	elif world.player.dash_cooldown > 0:
		status += "Dash %.1fs   " % world.player.dash_cooldown
	else:
		status += "Dash pronto   "
	if world.player.inverted > 0:
		status += "← CONTROLES INVERTIDOS →   "
	if flower:
		status += "F · Calêndula " + ("pronta" if world.flower_cooldown <= 0 else "%.0fs" % world.flower_cooldown)
	if lavanda:
		status += "   Q · Lavanda " + ("ativa %.0fs" % world.lavanda_time if world.lavanda_time > 0 else ("pronta" if world.lavanda_cooldown <= 0 else "%.0fs" % world.lavanda_cooldown))
	if coroa:
		status += "   R · Coroa " + ("espinhos %.0fs" % world.player.thorns if world.player.thorns > 0 else ("pronta" if world.coroa_cooldown <= 0 else "%.0fs" % world.coroa_cooldown))
	if oxalis and "oxalis_time" in world:
		status += "   C · Oxalis " + ("aberta %.0fs" % world.oxalis_time if world.oxalis_time > 0 else ("pronta" if world.oxalis_cooldown <= 0 else "%.0fs" % world.oxalis_cooldown))
	if world.player.dash_hunger:
		status += "   DASH " + ("pronto" if world.player.dash_fed else "faminto · acerte um alvo")
	if world.mode == "trail":
		status += "   Tab · mapa   S + Espaço · descer raiz"
	if world.map_open:
		status = "" # A legenda fica no painel do mapa, sem cobrir os setores.
	status_label.text = status
	prompt_label.text = world.prompt
	if world.mode == "arena" and world.boss != null:
		boss_bar.value = world.boss.hp
		boss_bar.visible = world.boss.hp > 0
		boss_name.visible = world.boss.hp > 0
		prompt_label.position.y = 600 if world.reward_ready else 194
	notice_time = maxf(0, notice_time - dt)
	notice_label.modulate.a = minf(1, notice_time)

func _health_text() -> String:
	var text = ""
	for i in range(5):
		text += "◆  " if i < world.player.hp else "◇  "
	return text

## Fala do druida no jogo (caixa embaixo, sem pausar).
func show_speech(message: String, duration: float = 3.5) -> void:
	if not is_instance_valid(fala):
		fala = load("res://scripts/fala.gd").new()
		add_child(fala)
	# Fala nova substitui a sequência antiga (quem quer sequência põe a fila depois desta chamada).
	fala.queue.clear()
	fala.visible = true
	fala.process_mode = Node.PROCESS_MODE_INHERIT
	fala.say(message, duration)

## Ninho: o Hospedeiro caiu. A fala conta o que houve e o druida segue na sala calma do Ninho
## (a arena é a câmara do meio da cena: x da arena -> x da sala).
func _guardian_fallen(boss_x: float) -> void:
	chefe1 = true
	corpse_x = (NINHO_ARENA_REGION.position.x + boss_x) * 0.87890625 - 160.0
	_write_save()
	show_speech("O Hospedeiro caiu. Os fios que o moviam se soltam do teto... e algo brilha além do arco de pedra.", 3.5)
	await get_tree().create_timer(4.5).timeout
	if world == null or not is_instance_valid(world) or world.mode != "arena" or state != "playing":
		return
	var px = (NINHO_ARENA_REGION.position.x + world.player.position.x) * 0.87890625 - 160.0
	_on_room_exited({"to": "ninho", "spawn": Vector2(px, 628), "facing": world.player.facing, "spawn_vy": 0.0})

## Ruínas: o druida colhe a Calêndula, a 1ª flor sagrada.
func _calendula_found() -> void:
	flower = true
	world.flower = true
	_build_hud(world.mode)
	_write_save()
	audio.play(String(Chapters.data(chapter).get("victory_sound", "bencao_calendula")))
	if is_instance_valid(fala):
		fala.queue.clear()
	show_speech("A Calêndula... o Hospedeiro a guardava aqui, logo depois do ninho.", 3.0)
	fala.queue = [
		"O tato desperta. Sinto meu corpo de novo: a Rede não manda mais em mim.",
		"F  ·  a Calêndula cura a dormência. Agora as copas não vão me segurar.",
	]

## Mirante: o druida ganha o dash. Pausa o mundo, mostra a sequência no estilo da introdução
## e libera o dash ao terminar (o save guarda na próxima oração, como o resto).
func _dash_cutscene() -> void:
	if dash or world == null:
		return
	state = "cutscene"
	world.process_mode = Node.PROCESS_MODE_DISABLED
	# A cena tem a própria caixa de texto: a fala do jogo não pode ficar por cima dela.
	if is_instance_valid(fala):
		fala.stop()
	var scene = Intro.new()
	scene.slides = DASH_SLIDES
	scene.finished.connect(func():
		if is_instance_valid(scene):
			remove_child(scene)
			scene.queue_free()
		dash = true
		if world != null and is_instance_valid(world):
			world.player.can_dash = true
			world.process_mode = Node.PROCESS_MODE_INHERIT
		state = "playing"
		show_notice("Shift · dash", 4))
	add_child(scene)

func show_notice(message: String, duration: float = 3.0) -> void:
	if is_instance_valid(notice_label):
		notice_label.text = message
		notice_time = duration

func _overlay(title: String, subtitle: String, accent: Color = DialogFrame.MOSS) -> void:
	_clear(ui)
	var shade = ColorRect.new()
	shade.color = Color(0.015, 0.035, 0.05, 0.83)
	shade.size = Vector2(1280, 720)
	ui.add_child(shade)
	var frame = DialogFrame.new()
	frame.setup(Rect2(300, 160, 680, 410), accent)
	ui.add_child(frame)
	_label(ui, title, Vector2(344, 198), 36, CREAM, 600, true)
	# O texto quebra linha dentro da caixa: 580 px de largura, entre as margens de 47 px.
	_wrapped_label(ui, subtitle, Vector2(347, 266), 19, Color("c0d1c3"), Vector2(586, 150))

func show_pause() -> void:
	state = "paused"
	world.process_mode = Node.PROCESS_MODE_DISABLED
	# A fala espera escondida atrás da pausa e continua ao retomar.
	if is_instance_valid(fala):
		fala.visible = false
		fala.process_mode = Node.PROCESS_MODE_DISABLED
	audio.set_focus("pause")
	audio.play("pausa_abrir")
	_overlay("Entre uma respiração e outra", "O mundo espera. A luz permanece acesa.\n\nJ / clique: ataque · Shift: dash · E: interagir")
	_button(ui, "Retomar", Vector2(347, 432), resume_game, true, 270).grab_focus()
	_button(ui, "Menu", Vector2(637, 432), show_menu, false, 270)

func resume_game() -> void:
	var from_memory = state == "memory"
	_clear(ui)
	state = "playing"
	world.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(fala):
		fala.visible = true
		fala.process_mode = Node.PROCESS_MODE_INHERIT
	audio.stop_speech()
	audio.set_focus("")
	if not from_memory:
		audio.play("pausa_fechar")

func _memory_found(id: String, text: String) -> void:
	if id not in memories:
		memories.append(id)
	state = "memory"
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var parts = text.split("\n", true, 1)
	_overlay(parts[0].capitalize(), parts[1])
	# A memória fala com a voz da seiva enquanto a trilha recua (ata 4.1: sons de fala).
	audio.set_focus("memory")
	audio.speak("seiva", parts[1], id.hash())
	# Conta só as memórias desta fase (o save guarda as de todas).
	var heard = 0
	var phase_memories = world.all_memories()
	for item in phase_memories:
		if item.id in memories:
			heard += 1
	_label(ui, "PERCEPÇÃO  ·  %d / %d memórias escutadas" % [heard, phase_memories.size()], Vector2(347, 381), 14, MINT, 590)
	_button(ui, "Guardar a memória", Vector2(347, 470), resume_game, true, 330).grab_focus()

func _death() -> void:
	state = "dead"
	world.process_mode = Node.PROCESS_MODE_DISABLED
	audio.on_player_death()
	_overlay("A luz ainda se lembra", "O corpo se desfaz. A lótus fechada guarda o que resta.\n\nRenasça na última luz onde você orou. As memórias permanecem.", Color("b5652c"))
	_button(ui, "Renascer na luz", Vector2(347, 445), _respawn, true, 330).grab_focus()
	_button(ui, "Menu", Vector2(697, 445), show_menu, false, 205)

func _respawn() -> void:
	eaten_fruits.clear()
	room_id = checkpoint_room
	start_world("trail")
	audio.play("lotus_renascimento")

## Percepção acumulada (GDD §5): memórias escutadas sobre o total das fases jogáveis (0..1).
func perception() -> float:
	var total = 0
	var heard = 0
	for id in Chapters.ORDER:
		var level = load(String(Chapters.data(id).get("level", "")))
		if level == null:
			continue
		var items: Array = level.get_script_constant_map()["MEMORIES"] if level.get_script_constant_map().has("MEMORIES") else level.all_memories()
		for item in items:
			total += 1
			if String(item["id"]) in memories:
				heard += 1
	return float(heard) / maxf(1.0, float(total))

## A fala da Amanita terminou sem ser interrompida: a escolha aparece (GDD §8).
func _show_choice() -> void:
	if world == null or not is_instance_valid(world):
		return
	state = "choice"
	world.process_mode = Node.PROCESS_MODE_DISABLED
	_overlay("A escolha", "Ela terminou de falar. A raiz de tudo espera, sem se defender.\n\nVocê veio até aqui pela vingança. O que faz agora?", Color("f0a8d0"))
	_button(ui, "Poupar a Amanita", Vector2(347, 470), _choose.bind(true), true, 290).grab_focus()
	_button(ui, "Golpear", Vector2(657, 470), _choose.bind(false), false, 250)

func _choose(spare: bool) -> void:
	_clear(ui)
	state = "playing"
	world.process_mode = Node.PROCESS_MODE_INHERIT
	world.choose(spare)

const ENDINGS = {
	"bom": [
		["Um pacto de fronteira", "A Amanita recua para uma terra longe do reino. A Rede vai com ela, fio por fio.\n\nO druida guarda as gemas no amuleto e abre mão da vingança que o trouxe até aqui."],
		["O reino sobrevive", "O solo continua vivo: alguém ainda devolve à terra o que morre.\n\nNão é um final feliz barato. É agridoce, e foi escolhido."],
	],
	"ruim": [
		["A raiz de tudo", "A Amanita cai. Numa última visão, o druida vê as primeiras plantas descendo e cortando os fios dourados da Rede."],
		["O reino murcha", "Sem a Rede, nada mais decompõe o que morre. O solo do Reino Verdejante endurece, estéril.\n\nO herói destruiu a base de vida do reino que jurou proteger."],
	],
}

## Final (GDD §8): cartões de texto com uma paisagem que floresce (bom) ou murcha (ruim).
func _ending(kind: String, card: int = 0) -> void:
	if card == 0:
		ending = kind
		state = "ending"
		if world != null and is_instance_valid(world):
			world.process_mode = Node.PROCESS_MODE_DISABLED
		_write_save()
		audio.set_focus("blessing")
		audio.set_music("final_bom" if kind == "bom" else "final_ruim", 2.0)
	var cards: Array = ENDINGS.get(kind, ENDINGS["ruim"])
	if card >= cards.size():
		_overlay("Obrigado por jogar", "Mushrooms Deserve to Die\n\nMemórias escutadas: %d%%  ·  final %s" % [roundi(perception() * 100), "bom" if kind == "bom" else "ruim"], Color("c9a227"))
		_button(ui, "Menu", Vector2(347, 470), show_menu, true, 290).grab_focus()
		return
	_overlay(cards[card][0], cards[card][1], Color("78e6d2") if kind == "bom" else Color("8a7a70"))
	var art = EndingArt.new()
	art.kind = kind
	art.step = card
	ui.add_child(art)
	_button(ui, "Continuar", Vector2(347, 470), _ending.bind(kind, card + 1), true, 290).grab_focus()

func _victory() -> void:
	var info = Chapters.data(chapter)
	if info.reward == "lavanda":
		lavanda = true
		world.lavanda = true
	elif info.reward == "coroa":
		coroa = true
		world.coroa = true
	else:
		flower = true
		world.flower = true
	_write_save()
	state = "victory"
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var blessing: String = info.victory_text
	_overlay(info.victory_title, blessing, Color(String(info.get("victory_color", "c9a227" if info.reward == "flower" else "9d7fd6"))))
	# Bênção da flor sagrada: a flor fala com voz própria sobre a trilha do encontro.
	audio.set_focus("blessing")
	audio.play(info.victory_sound)
	audio.speak("flor", blessing, 7)
	_label(ui, info.victory_footer, Vector2(347, 422), 13, MINT, 590)
	var next = Chapters.next_after(chapter)
	if chapter == 1:
		# A Calêndula brotou no Ninho: segue a pé (volta às copas pelo dash; o poço das Ruínas leva à fase 2).
		_button(ui, "Continuar", Vector2(347, 460), func(): start_room("ninho", Vector2(1640, 628), -1.0), true, 390).grab_focus()
		_button(ui, "Menu", Vector2(753, 460), show_menu, false, 150)
	elif next != 0:
		# A próxima fase pronta (a parte 2 entra aqui quando estiver em ORDER).
		_button(ui, "Seguir viagem · " + Chapters.data(next).title, Vector2(347, 460), func(): start_travel(next), true, 390).grab_focus()
		_button(ui, "Repetir luta", Vector2(753, 460), func(): start_world("arena"), false, 150)
		_button(ui, "Menu", Vector2(753, 512), show_menu, false, 150)
	else:
		_button(ui, info.retry_label, Vector2(347, 460), func(): start_world("arena"), true, 390).grab_focus()
		_button(ui, "Menu", Vector2(753, 460), show_menu, false, 150)

func _read_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary and parsed.get("version") == 1:
		var point = parsed.get("checkpoint", [])
		if point is Array and point.size() == 2 and point[0] is float and point[1] is float:
			save_data = parsed

func _write_save() -> void:
	if not persist_progress:
		return
	save_data = {"version": 1, "chapter": chapter, "checkpoint": [checkpoint.x, checkpoint.y], "room": checkpoint_room, "checkpoint_lit": checkpoint_lit, "memories": memories, "flower": flower, "chefe1": chefe1, "corpse_x": corpse_x, "dash": dash, "lavanda": lavanda, "coroa": coroa, "oxalis": oxalis, "ending": ending}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data))

func play_sound(name: String) -> void:
	# Contrato anterior de world.sound: nomes antigos continuam aceitos.
	audio.play(AudioCues.LEGACY.get(name, name))

func _draw() -> void:
	if state == "controls":
		draw_texture_rect(preload("res://scripts/style_environment.gd").background(), Rect2(0, 0, 1280, 720), false)
		for i in range(128):
			var alpha = 0.91 - float(i) / 128 * 0.79
			draw_rect(Rect2(i * 10, 0, 10, 720), Color(0.015, 0.055, 0.065, alpha))
		draw_rect(Rect2(0, 640, 1280, 80), Color(0.02, 0.05, 0.06, 0.4))
		for i in range(36):
			var at = Vector2(fposmod(i * 79 + sin(clock * 0.3 + i) * 20, 1280), fposmod(i * 83 - clock * 7, 720))
			draw_rect(Rect2(at.snapped(Vector2(4, 4)), Vector2(4, 4)), Color(0.7, 1, 0.8, 0.2 + sin(clock + i) * 0.15))

func _capture() -> void:
	# Teste: --capture-delay=SEGUNDOS para fotografar mais tarde (ex.: no meio do nascimento).
	var delay = 0.7
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-delay="):
			delay = float(arg.trim_prefix("--capture-delay="))
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(captures[0])
	await shutdown()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()

func shutdown() -> void:
	if shutting_down:
		return
	shutting_down = true
	audio.stop_all()
	sfx.stop()
	ambience.stop()
	sfx.stream = null
	ambience.stream = null
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()
