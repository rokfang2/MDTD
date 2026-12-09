extends "res://scripts/world.gd"
## Base das fases em salas com arte própria (parte 4 em diante).
## Usa o sistema de salas da fase 1 (use_rooms, saídas, fade, Tab com o grafo) e acrescenta:
##  - chão e plataformas desenhados por um "pintor" da fase (props_script), no lugar das raízes;
##  - plataformas móveis ("movers": vai e volta com pausa, com defasagem "phase") e tábuas podres
##    ("planks": cedem 0,55 s depois de pisadas e voltam em 3 s), ambas por sala;
##  - fome do dash por sala ("hunger": true), como ensino da mecânica do chefe.
## A fase define Level (com room(id), all_memories(), all_lotuses()) e props_script em _init().

const PLANK_HOLD = 0.55
const PLANK_RETURN = 3.0

var props_script: Script
var movers: Array = []       # {rect, kind, offset, period, pause, phase, body, time}
var planks: Array = []       # {rect, body, shape, state, timer}
var props_node: Node2D

func _init() -> void:
	use_rooms = true
	view_zoom = 1.0   # fases 4 e 5: câmera sem o zoom de teste da parte 1

func _ready() -> void:
	super._ready()
	# O desenho de raízes da floresta dá lugar ao chão e às plataformas da fase.
	for child in get_children():
		if child.get_script() == preload("res://scripts/terrain.gd"):
			child.visible = false
	if props_script != null and mode in ["trail", "arena"]:
		props_node = props_script.new()
		props_node.name = "SalaProps"
		props_node.mode = mode
		props_node.room = room
		props_node.world = self
		props_node.z_index = -4
		add_child(props_node)
	if mode == "trail":
		_build_platforms()
		player.dash_hunger = bool(room.get("hunger", false))
		player.dash_fed = true

func _build_platforms() -> void:
	for data in room.get("movers", []):
		var body = AnimatableBody2D.new()
		body.sync_to_physics = true
		body.collision_layer = 4
		body.collision_mask = 0
		body.add_child(_one_way_shape(data["rect"].size))
		body.position = data["rect"].get_center()
		add_child(body)
		movers.append({"rect": data["rect"], "kind": data["kind"], "offset": data["offset"], "period": float(data["period"]),
			"pause": float(data["pause"]), "phase": float(data.get("phase", 0.0)), "body": body, "time": 0.0})
	for rect in room.get("planks", []):
		var body = StaticBody2D.new()
		body.collision_layer = 4
		var shape = _one_way_shape(rect.size)
		body.add_child(shape)
		body.position = rect.get_center()
		add_child(body)
		planks.append({"rect": rect, "body": body, "shape": shape, "state": "solid", "timer": 0.0})

func _one_way_shape(size: Vector2) -> CollisionShape2D:
	var shape = CollisionShape2D.new()
	var box = RectangleShape2D.new()
	box.size = size
	shape.shape = box
	shape.one_way_collision = true
	shape.one_way_collision_margin = 5
	return shape

## Vai e volta com pausa nas pontas (curva suave).
static func mover_progress(time: float, period: float, pause: float) -> float:
	var half = period * 0.5
	var t = fposmod(time, period)
	var leg = clampf((fmod(t, half) - pause * 0.5) / maxf(0.01, half - pause), 0, 1)
	var eased = leg * leg * (3 - 2 * leg)
	return eased if t < half else 1.0 - eased

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if mode == "trail" and not map_open:
		_tick_platforms(dt)

func _tick_platforms(dt: float) -> void:
	for mover in movers:
		mover.time += dt
		mover.body.position = mover.rect.get_center() + mover.offset * mover_progress(mover.time + mover.phase, mover.period, mover.pause)
	for plank in planks:
		match plank.state:
			"solid":
				if _standing_on(plank.rect):
					plank.state = "cracking"
					plank.timer = PLANK_HOLD
					sound.emit("colapso_estalo")
			"cracking":
				plank.timer -= dt
				if plank.timer <= 0:
					plank.state = "broken"
					plank.timer = PLANK_RETURN
					plank.shape.set_deferred("disabled", true)
					burst(plank.rect.get_center(), Color("9a7a58"), 8)
			"broken":
				plank.timer -= dt
				if plank.timer <= 0 and not plank.rect.grow(24).has_point(player.position):
					plank.state = "solid"
					plank.shape.set_deferred("disabled", false)

func _standing_on(rect: Rect2) -> bool:
	return player.is_on_floor() and player.position.x >= rect.position.x and player.position.x <= rect.end.x and absf(player.position.y - rect.position.y) < 6
