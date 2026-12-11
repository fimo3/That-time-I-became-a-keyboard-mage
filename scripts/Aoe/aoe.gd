extends Area2D
@onready var line_c: CollisionShape2D = $LineC
@onready var line_v: CollisionShape2D = $LineV
@onready var triangle_e: CollisionPolygon2D = $TriangleE
@onready var triangle_r: CollisionPolygon2D = $TriangleR
@onready var circle_4: CollisionShape2D = $Circle4
@onready var square_3: CollisionShape2D = $Square3
@onready var rect_d: CollisionShape2D = $RectD
@onready var rect_f: CollisionShape2D = $RectF
@onready var default: CollisionShape2D = $Default

var effect:Effect
var key: String

func getShape(key:String)->Node2D:
	match key:
		"C":return line_c
		"V":return line_v
		"E":return triangle_e
		"R":return triangle_r
		"4":return circle_4
		"3":return square_3
		"D":return rect_d
		"F":return rect_f
		_: return default

func aoeConst(_key: String) -> void:
	getShape(_key).disabled = false
	key = _key

func _ready() -> void:
	effect = Effect.new(2, "slowness", 100, Color(10,0,0))
	aoeConst("C")

func _on_body_entered(body: Node2D) -> void:
	if body is Enemy:
		body.applyEffect(effect)
	self.queue_free()

func _draw() -> void:
	var active := getShape(key)
	if active == null:
		return
	draw_set_transform_matrix(active.transform)        # the shape node's own position and rotation
	if active is CollisionShape2D:
		active.shape.draw(get_canvas_item(), effect._color)
	elif active is CollisionPolygon2D:
		draw_colored_polygon(active.polygon, effect._color)
	draw_set_transform_matrix(Transform2D.IDENTITY)
