extends Area2D

const TICK_INTERVAL = 1.0
const SPREAD_START = 0.35
const SPREAD_TIME = 2.0

@export var default_duration = 5.0
@export var default_radius = 64.0

var spell_data = {}
var damage = 0.0
var spell_effects = []
var duration = 0.0
var area_size = 64.0
var max_size = 64.0
var tick_timer = 0.0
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

func setup(data: Dictionary, spell_damage: float, effects: Array) -> void:
	spell_data = data.duplicate(true)
	damage = spell_damage * data.get("damage_multiplier", 1.0)
	spell_effects = effects.duplicate()
	duration = data.get("duration", default_duration) * data.get("duration_multiplier", 1.0)
	max_size = data.get("radius", default_radius) * data.get("radius_multiplier", 1.0)
	area_size = max_size
	damage_type = data.get("damage_type", "normal")
	shapes = data.get("areas", []).duplicate()
	chain = data.get("modifier", "") == "chain"
	slow = data.get("slow", 0.0)
	pushback = data.get("pushback", 0.0)
	echo_hits = data.get("echo_hits", 0)
	echo_multiplier = data.get("echo_multiplier", 0.0)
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

func build_visuals() -> void:
	var shape_list = get_shape_list()
	for i in range(1, visual_nodes.size()):
		visual_nodes[i].queue_free()
	visual_nodes.clear()
	
	var main_visual = $Visual
	visual_nodes.append(main_visual)
	for i in range(1, shape_list.size()):
		var extra = main_visual.duplicate()
		add_child(extra)
		visual_nodes.append(extra)
	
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
	$CollisionShape2D.shape = collision_shape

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
	return SpellShapes.contains_any(shapes, world_position - global_position, area_size)
	
	
	
func _process(delta: float) -> void:
	if spreading and area_size < max_size:
		area_size = min(max_size, area_size + spread_rate * delta)
		update_polygons()
		
	if slow > 0.0:
		apply_slow()
		
	tick_timer -= delta
	if tick_timer <= 0.0:
		tick_timer = TICK_INTERVAL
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
		enemy.receiveSpell(roundi(damage), spell_effects, damage_type, {"chain": chain, "source": self})
		if pushback > 0.0 and not enemy.is_dead:
			var id = enemy.get_instance_id()
			if not pushed.has(id):
				pushed[id] = true
				enemy.pushBack(pushback)
