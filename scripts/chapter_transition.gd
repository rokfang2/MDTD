extends CanvasLayer
## Travessia entre fases: mapa do reino em pixel art, o druida andando de uma região à outra e
## falas no mesmo estilo da introdução (caixa preta, borda branca, texto letra a letra).
## Regiões que ainda não estão em Chapters.ORDER aparecem cobertas de névoa e o caminho as contorna;
## quando a parte 2 entrar em ORDER, a travessia 1 → 2 → 3 passa por ela sem outra mudança.
## Enter / Espaço / E / clique: completa e avança. Esc: pula.

signal finished

const Chapters = preload("res://scripts/chapters.gd")
const FONT_PATH = "res://assets/fonts/press_start_2p.ttf"
const BOX = Rect2(90, 520, 1100, 170)
const CHARS_PER_SECOND = 30.0
const TRAVEL_TIME = 5.5
const INPUT_GUARD = 0.35
# As cinco regiões do GDD v2 (§7), na ordem da jornada.
const NODES = {
	1: {"name": "Raízes Profundas", "boss": "Cordyceps", "pos": Vector2(230, 400), "biome": "raizes"},
	2: {"name": "Floresta Distorcida", "boss": "Psilocybe", "pos": Vector2(470, 210), "biome": "floresta",
		"sealed": "A Floresta Distorcida está coberta por uma névoa que nenhuma luz atravessa. O druida a contorna pela estrada dos lavradores."},
	3: {"name": "Campos de Cultivo", "boss": "Claviceps", "pos": Vector2(760, 360), "biome": "campo"},
	4: {"name": "Antigo Mercado", "boss": "Irmãs Amanita", "pos": Vector2(1010, 200), "biome": "mercado"},
	5: {"name": "O Centro", "boss": "Amanita", "pos": Vector2(1080, 420), "biome": "centro"},
}
const DETOUR = {2: Vector2(470, 470)}   # estrada ao redor de uma região selada

var from_id = 1
var to_id = 3
var lines: Array[String] = []
var line_index = 0
var shown = 0
var wait = 0.0
var age = 0.0
var travel = 0.0
var state = "starting"            # starting | typing | waiting | title | done
var path: Array[Vector2] = []
var font: FontFile
var map: Node2D
var box: Panel
var label: Label
var arrow: Label
var title: Label
var subtitle: Label
var fade: ColorRect
var fade_tween: Tween

func setup(from_chapter: int, to_chapter: int) -> void:
	from_id = from_chapter
	to_id = to_chapter
	lines.clear()
	var leaving: Dictionary = Chapters.data(from_id)
	lines.append(String(leaving.get("leaving_line", "O druida guarda a gema no amuleto e segue viagem.")))
	for id in range(from_id + 1, to_id):
		if not Chapters.ORDER.has(id) and NODES.has(id) and NODES[id].has("sealed"):
			lines.append(String(NODES[id]["sealed"]))
	for line in Chapters.data(to_id).get("arrival_lines", []):
		lines.append(String(line))
	path = [NODES[from_id]["pos"]]
	for id in range(from_id + 1, to_id):
		path.append(DETOUR.get(id, NODES[id]["pos"]) if not Chapters.ORDER.has(id) else NODES[id]["pos"])
	path.append(NODES[to_id]["pos"])

func _ready() -> void:
	layer = 40
	if path.is_empty():
		setup(from_id, to_id)
	font = load(FONT_PATH)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var black = ColorRect.new()
	black.color = Color("120a18")
	black.size = Vector2(1280, 720)
	root.add_child(black)
	map = Node2D.new()
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map.draw.connect(_draw_map)
	root.add_child(map)
	box = Panel.new()
	box.position = BOX.position
	box.size = BOX.size
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.94)
	style.border_color = Color.WHITE
	style.set_border_width_all(6)
	box.add_theme_stylebox_override("panel", style)
	box.visible = false
	root.add_child(box)
	label = _pixel_label(box, Vector2(34, 26), 20, Color.WHITE)
	label.size = Vector2(BOX.size.x - 68, BOX.size.y - 44)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 14)
	arrow = _pixel_label(box, Vector2(BOX.size.x - 60, BOX.size.y - 46), 18, Color.WHITE)
	arrow.text = "▼"
	var hint = _pixel_label(root, Vector2(1060, 22), 12, Color(1, 1, 1, 0.55))
	hint.text = "ESC  pular"
	title = _pixel_label(root, Vector2(0, 250), 40, Color("f4e8ca"))
	subtitle = _pixel_label(root, Vector2(0, 320), 20, Color("d79be0"))
	for l in [title, subtitle]:
		l.size.x = 1280
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.visible = false
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.size = Vector2(1280, 720)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	fade_tween = create_tween()
	fade_tween.tween_property(fade, "color:a", 0.0, 0.8)
	fade_tween.tween_callback(_start_line.bind(0))

func _pixel_label(parent: Node, at: Vector2, size: int, color: Color) -> Label:
	var l = Label.new()
	l.position = at
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _start_line(i: int) -> void:
	if state == "done" or state == "title":
		return
	line_index = i
	label.text = lines[i]
	shown = 0
	label.visible_characters = 0
	wait = 0.2
	box.visible = true
	arrow.visible = false
	state = "typing"

func _process(dt: float) -> void:
	age += dt
	travel = minf(1.0, travel + dt / TRAVEL_TIME)
	map.queue_redraw()
	if state == "typing":
		wait -= dt
		while wait <= 0.0 and shown < label.text.length():
			shown += 1
			label.visible_characters = shown
			wait += 0.35 if label.text[shown - 1] in [".", "!", "?"] else 1.0 / CHARS_PER_SECOND
		if shown >= label.text.length():
			state = "waiting"
	elif state == "waiting":
		arrow.visible = fmod(age, 0.9) < 0.6

func advance() -> void:
	if age < INPUT_GUARD:
		return
	if state == "typing":
		shown = label.text.length()
		label.visible_characters = shown
		state = "waiting"
	elif state == "waiting":
		if line_index + 1 < lines.size():
			_start_line(line_index + 1)
		else:
			_show_title()

func _show_title() -> void:
	state = "title"
	travel = 1.0
	box.visible = false
	var info: Dictionary = Chapters.data(to_id)
	var parts = String(info.title).split(" · ", true, 1)
	title.text = parts[0].to_upper()
	subtitle.text = parts[1] if parts.size() > 1 else ""
	title.visible = true
	subtitle.visible = true
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_interval(1.8)
	fade_tween.tween_property(fade, "color:a", 1.0, 0.6)
	fade_tween.tween_callback(_finish)

func skip() -> void:
	if state == "done":
		return
	state = "title"
	box.visible = false
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	fade_tween.tween_property(fade, "color:a", 1.0, 0.3)
	fade_tween.tween_callback(_finish)

func _finish() -> void:
	if state == "done":
		return
	state = "done"
	finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if state == "done":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			skip()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_E]:
			advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ mapa
## Ponto do caminho no progresso t (0..1), por comprimento.
func path_point(t: float) -> Vector2:
	var total = 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	var goal = total * clampf(t, 0, 1)
	for i in range(1, path.size()):
		var seg = path[i - 1].distance_to(path[i])
		if goal <= seg:
			return path[i - 1].lerp(path[i], goal / maxf(seg, 0.01))
		goal -= seg
	return path.back()

func _block(at: Vector2, size: Vector2, color: Color) -> void:
	map.draw_rect(Rect2(at.snapped(Vector2(4, 4)), size), color)

func _draw_map() -> void:
	# Pergaminho escuro com textura de blocos.
	map.draw_rect(Rect2(60, 60, 1160, 440), Color("2a1d2e"))
	for i in range(220):
		var p = Vector2(60 + (i * 211) % 1160, 60 + (i * 97) % 440)
		_block(p, Vector2(8, 4), Color("33243a"))
	map.draw_rect(Rect2(60, 60, 1160, 4), Color("f4e8ca"))
	map.draw_rect(Rect2(60, 496, 1160, 4), Color("f4e8ca"))
	map.draw_rect(Rect2(60, 60, 4, 440), Color("f4e8ca"))
	map.draw_rect(Rect2(1216, 60, 4, 440), Color("f4e8ca"))
	# Estradas entre todas as regiões (tracejadas), e o trajeto desta travessia em destaque.
	var order = [1, 2, 3, 4, 5]
	for i in range(1, order.size()):
		var a: Vector2 = NODES[order[i - 1]]["pos"]
		var b: Vector2 = NODES[order[i]]["pos"]
		for k in range(0, 20, 2):
			_block(a.lerp(b, k / 20.0), Vector2(8, 4), Color("5a4660"))
	for id in NODES:
		_draw_region(id)
	var steps = 60
	for k in range(steps):
		var t = float(k) / steps
		if t > travel:
			break
		if k % 2 == 0:
			_block(path_point(t), Vector2(8, 8), Color("f2c27a"))
	_draw_druid(path_point(travel))

func _draw_region(id: int) -> void:
	var node: Dictionary = NODES[id]
	var at: Vector2 = node.pos
	var sealed = not Chapters.ORDER.has(id)
	var done = id < to_id and Chapters.ORDER.has(id)
	match node.biome:
		"raizes":
			for k in range(6):
				_block(at + Vector2(-60 + k * 20, 20 + (k % 2) * 8), Vector2(8, 28), Color("6a3c7a"))
		"floresta":
			for k in range(7):
				var p = at + Vector2(-72 + k * 24, (k % 3) * 10)
				for r in range(4):
					_block(p + Vector2(-r * 4, -24 + r * 8), Vector2(8 + r * 8, 8), Color("2f5a3a"))
		"campo":
			for r in range(4):
				_block(at + Vector2(-70, 16 + r * 10), Vector2(140, 4), Color("d6ac52"))
			_block(at + Vector2(50, -36), Vector2(12, 40), Color("8a5a32"))
		"mercado":
			for k in range(3):
				_block(at + Vector2(-50 + k * 36, -10), Vector2(28, 24), Color("8a4a3a"))
				_block(at + Vector2(-54 + k * 36, -18), Vector2(36, 8), Color("b06a48"))
		"centro":
			_block(at + Vector2(-10, -10), Vector2(20, 40), Color("c8b8d8"))
			_block(at + Vector2(-40, -30), Vector2(80, 20), Color("b04a6a"))
	if sealed and id != to_id:
		# Névoa: blocos claros e translúcidos que cobrem a região.
		for k in range(14):
			var p = at + Vector2(-80 + (k * 37) % 160, -40 + (k * 23) % 70)
			_block(p + Vector2(roundf(sin(age * 0.8 + k) * 2) * 4, 0), Vector2(32, 16), Color(0.85, 0.85, 0.9, 0.5))
	var color = Color("ffd98a") if done else (Color("d79be0") if id == to_id else Color("8a7a90"))
	_block(at + Vector2(-8, -8), Vector2(16, 16), color)
	var text = node.name + ("  ·  névoa" if sealed and id != to_id else "")
	map.draw_string(font, at + Vector2(-90, 74), text, HORIZONTAL_ALIGNMENT_CENTER, 180, 10, color)

func _draw_druid(at: Vector2) -> void:
	var bob = roundf(sin(age * 10) * 1) * 4 if travel < 1.0 else 0.0
	var p = at + Vector2(-8, -36 + bob)
	_block(p + Vector2(4, 0), Vector2(8, 8), Color("e8c9a0"))        # rosto
	_block(p + Vector2(0, -4), Vector2(16, 4), Color("4a3024"))      # capuz
	_block(p + Vector2(0, 8), Vector2(16, 16), Color("5a7a3a"))      # manto
	_block(p + Vector2(0, 24), Vector2(4, 8), Color("3c2620"))
	_block(p + Vector2(12, 24), Vector2(4, 8), Color("3c2620"))
	_block(p + Vector2(16, 4), Vector2(4, 28), Color("8a5a32"))      # cajado
