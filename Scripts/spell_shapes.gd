class_name SpellShapes
extends RefCounted

const LINE_HALF_WIDTH = 10.0
const CIRCLE_POINTS = 24

const TYPE_IMAGES = {
	"magic missile": "res://Art/Spells/magic_missile.png",
	"earth": "res://Art/Spells/earth.png",
	"fire": "res://Art/Spells/fire.png",
	"light": "res://Art/Spells/light.png",
	"gas": "res://Art/Spells/gas.png",
	"lightning": "res://Art/Spells/lightning.png",
	"teleport": "res://Art/Spells/teleport.png",
	"metal": "res://Art/Spells/metal.png",
	"repair": "res://Art/Spells/repair.png",
	"ice": "res://Art/Spells/ice.png",
	"boulder": "res://Art/Spells/boulder.png",
	"water": "res://Art/Spells/water.png",
	"dark": "res://Art/Spells/dark.png",
	"wind": "res://Art/Spells/wind.png",
	"nature": "res://Art/Spells/nature.png",
	"crystal": "res://Art/Spells/crystal.png"
}

static var image_cache = {}
static func image_for(type_name: String) -> Texture2D:
	if image_cache.has(type_name):
		return image_cache[type_name]
	var texture = null
	var path = TYPE_IMAGES.get(type_name, "")
	if path != "" && ResourceLoader.exists(path):
		texture = load(path)
	image_cache[type_name] = texture
	return texture

static func contains(shape: String, p: Vector2, s: float) -> bool:
	match shape:
		"square":
			return absf(p.x) <= s && absf(p.y) <= s
		"triangle left":
			return p.x >= -s && p.x <= s && absf(p.y) <= (p.x + s) * 0.5
		"triangle right":
			return p.x >= -s && p.x <= s && absf(p.y) <= (s - p.x) * 0.5
		"rectangle long":
			return absf(p.x) <= s * 2.0 && absf(p.y) <= s * 0.5
		"rectangle tall":
			return absf(p.x) <= s * 0.5 && absf(p.y) <= s * 2.0
		"line x":
			return absf(p.x) <= s * 2.5 && absf(p.y) <= LINE_HALF_WIDTH
		"line y":
			return absf(p.y) <= s * 2.5 && absf(p.x) <= LINE_HALF_WIDTH
		_:
			return p.length() <= s

static func contains_any(shapes: Array, p: Vector2, s: float) -> bool:
	if shapes.is_empty():
		return contains("circle", p, s)
	for shape in shapes:
		if contains(shape, p, s):
			return true
	return false

static func polygon(shape: String, s: float) -> PackedVector2Array:
	match shape:
		"square":
			return PackedVector2Array([Vector2(-s, -s), Vector2(s, -s), Vector2(s, s), Vector2(-s, s)])
		"triangle left":
			return PackedVector2Array([Vector2(-s, 0), Vector2(s, -s), Vector2(s, s)])
		"triangle right":
			return PackedVector2Array([Vector2(s, 0), Vector2(-s, s), Vector2(-s, -s)])
		"rectangle long":
			return rect_polygon(s * 2.0, s * 0.5)
		"rectangle tall":
			return rect_polygon(s * 0.5, s * 2.0)
		"line x":
			return rect_polygon(s * 2.5, LINE_HALF_WIDTH)
		"line y":
			return rect_polygon(LINE_HALF_WIDTH, s * 2.5)
		_:
			var points = PackedVector2Array()
			for i in range(CIRCLE_POINTS):
				var angle = TAU * float(i) / float(CIRCLE_POINTS)
				points.append(Vector2(cos(angle), sin(angle)) * s)
			return points

static func rect_polygon(half_w: float, half_h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half_w, -half_h), Vector2(half_w, -half_h), Vector2(half_w, half_h), Vector2(-half_w, half_h)])
