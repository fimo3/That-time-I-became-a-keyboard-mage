extends Area2D

const TICK_INTERVAL = 1.0
const SPREAD_START = 0.35
const SPREAD_TIME = 2.0

@export var default_duration = 5.0
@export var default_radius = 64.0

var spell_data = {}
var damage = 10.0
var spell_effects = []
var duration = 0.0
var area_size = 64.0
var max_size = 64.0
var tick_timer = 0.0
var damage_interval: float = 1.0
var damage_over_time: bool = false
var damage_applied: bool = false
var damage_type = "normal"
var shapes = []
var chain = false
var slow = 0.0
var pushback = 0.0
var spreading = false
var spread_rate = 0.0
var echo_hits = 0
var echo_multiplier = 0.0
var pushed = {}
var visual_nodes = []
var texture: Texture2D = null
var collision_node: CollisionShape2D = null
var skip_enemy_id = 0 

func setup(data: Dictionary, spell_damage: float, effects: Array) -> void:
	spell_data = data.duplicate(true)
	damage = spell_damage * data.get("damage_multiplier", 1.0)
	spell_effects = effects.duplicate()
	duration = data.get("duration", default_duration) * data.get("duration_multiplier", 1.0)
	damage_interval = maxf(0.1, data.get("damage_interval", TICK_INTERVAL))
	damage_over_time = data.get("damage_over_time", duration > damage_interval)
	damage_applied = false
	tick_timer = 0.0
	max_size = data.get("radius", default_radius) * data.get("radius_multiplier", 1.0)
	area_size = max_size
	damage_type = data.get("damage_type", "normal")
	shapes = data.get("areas", []).duplicate()
	chain = data.get("modifier", "") == "chain"
	slow = data.get("slow", 0.0)
	pushback = data.get("pushback", 0.0)
	echo_hits = data.get("echo_hits", 0)
	echo_multiplier = data.get("echo_multiplier", 0.0)
	skip_enemy_id = data.get("skip_enemy_id", 0)
	texture = SpellShapes.image_for(data.get("image_type", ""))
	if data.get("spread", false):
		spreading = true
		area_size = max_size * SPREAD_START
		var spread_time = SPREAD_TIME / data.get("spread_multiplier", 1.0)
		spread_rate = max_size * (1.0 - SPREAD_START) / spread_time

	if echo_hits > 0:
		add_to_group("echo_zones")

	if is_node_ready():
		build_visuals()

func _ready() -> void:
	build_visuals()
	tick_timer = 0.0

func get_shape_list() -> Array:
	if shapes.is_empty():
		return ["circle"]
	return shapes

func _make_visual() -> Polygon2D:
	var p = Polygon2D.new()
	p.color = Color(1, 1, 1, 0.5)
	add_child(p)
	return p

func _get_collision_node() -> CollisionShape2D:
	if collision_node != null and is_instance_valid(collision_node):
		return collision_node
	var existing = get_node_or_null("Default")
	if existing is CollisionShape2D:
		collision_node = existing
	else:
		collision_node = CollisionShape2D.new()
		add_child(collision_node)
	return collision_node

func build_visuals() -> void:
	var shape_list = get_shape_list()
	for v in visual_nodes:
		if is_instance_valid(v):
			v.queue_free()
	visual_nodes.clear()

	for i in range(shape_list.size()):
		visual_nodes.append(_make_visual())

	if texture != null:
		for v in visual_nodes:
			v.texture = texture
			v.color = Color.WHITE

	update_polygons()

func update_polygons() -> void:
	var shape_list = get_shape_list()
	for i in range(visual_nodes.size()):
		var points = SpellShapes.polygon(shape_list[i], area_size)
		visual_nodes[i].polygon = points
		if texture != null:
			visual_nodes[i].uv = texture_uv(points)

	var collision_shape = ConvexPolygonShape2D.new()
	collision_shape.set_point_cloud(SpellShapes.polygon(shape_list[0], area_size))
	_get_collision_node().shape = collision_shape

func texture_uv(points: PackedVector2Array) -> PackedVector2Array:
	var low = points[0]
	var high = points[0]
	for p in points:
		low = Vector2(min(low.x, p.x), min(low.y, p.y))
		high = Vector2(max(high.x, p.x), max(high.y, p.y))
	var span = high - low
	var tex_size = texture.get_size()
	var result = PackedVector2Array()
	for p in points:
		result.append(Vector2((p.x - low.x) / span.x, (p.y - low.y) / span.y) * tex_size)
	return result

func contains_point(world_position: Vector2) -> bool:
	return SpellShapes.contains_any(get_shape_list(), world_position - global_position, area_size)

func _process(delta: float) -> void:
	if duration <= 0.0:
		queue_free()
		return
	if spreading and area_size < max_size:
		area_size = min(max_size, area_size + spread_rate * delta)
		update_polygons()
	if slow > 0.0:
		apply_slow()
	if damage_over_time:
		tick_timer -= delta
		if tick_timer <= 0.0:
			tick_timer = damage_interval
			damage_enemies()
	elif not damage_applied:
		damage_applied = true
		damage_enemies()
	duration -= delta
	if duration <= 0.0:
		queue_free()

func apply_slow() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		if contains_point(enemy.global_position):
			enemy.applySlow(slow, 0.25)

func damage_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		if not contains_point(enemy.global_position):
			continue
		if enemy.get_instance_id() == skip_enemy_id:
			continue
		enemy.receiveSpell(roundi(damage), spell_effects, damage_type, {"chain": chain, "source": self})
		if pushback > 0.0 and is_instance_valid(enemy) and not enemy.is_dead:
			var id = enemy.get_instance_id()
			if not pushed.has(id):
				pushed[id] = true
				enemy.pushBack(pushback)
