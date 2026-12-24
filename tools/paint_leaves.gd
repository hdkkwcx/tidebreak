extends SceneTree
## Paints the city's foliage sheet: two broadleaf sprays from Poly Haven leaf scans, a needle spray and a palm frond.
## godot --headless --path . --script tools/paint_leaves.gd

const CELL := 512
const LEAVES: Array[Rect2i] = [Rect2i(10, 20, 145, 395), Rect2i(165, 18, 185, 385), Rect2i(365, 30, 135, 345), Rect2i(525, 45, 145, 330),
	Rect2i(705, 20, 135, 405), Rect2i(12, 640, 180, 335), Rect2i(215, 588, 155, 420), Rect2i(428, 615, 150, 390)]

var _sheet := Image.create(CELL * 2, CELL * 2, false, Image.FORMAT_RGBA8)
var _random := RandomNumberGenerator.new()


func _init() -> void:
	_random.seed = 5
	var source := Image.load_from_file(ProjectSettings.globalize_path("res://assets/models/island_tree_01/textures/island_tree_01_leaves_diff_1k.jpg"))
	for variant in 2:
		var middle := Vector2(CELL * (variant + 0.5), CELL * 0.5)
		for i in (330 if variant == 0 else 190):
			var angle := _random.randf() * TAU
			var out := sqrt(_random.randf()) * CELL * 0.42
			var at := middle + Vector2.from_angle(angle) * out
			_leaf(source, LEAVES[i % LEAVES.size()], at, angle + PI * 0.5 + _random.randfn(0.0, 0.5), _random.randf_range(0.11, 0.17) * (1.0 if variant == 0 else 1.2),
					_random.randf_range(0.55, 1.05) * (0.6 + 0.5 * i / (330.0 if variant == 0 else 190.0)), Rect2(CELL * variant, 0, CELL, CELL))
	_needles(Vector2(CELL * 0.5, CELL * 1.5))
	_frond(Vector2(CELL * 1.5, CELL * 1.98))
	_sheet.fix_alpha_edges()
	assert(_sheet.save_png("res://assets/city/leaves.png") == OK)
	quit()


func _leaf(source: Image, from: Rect2i, at: Vector2, angle: float, scale: float, light: float, bounds: Rect2) -> void:
	var half := Vector2(from.size) * 0.5
	var reach := int(half.length() * scale) + 1
	for y in range(-reach, reach):
		for x in range(-reach, reach):
			var p := at + Vector2(x, y)
			if not bounds.has_point(p):
				continue
			var local := Vector2(x, y).rotated(-angle) / scale + half
			if local.x < 0 or local.y < 0 or local.x >= from.size.x or local.y >= from.size.y:
				continue
			var c := source.get_pixelv(from.position + Vector2i(local))
			if c.r + c.g + c.b < 0.16:
				continue
			_sheet.set_pixelv(Vector2i(p), Color(c.r * light * 0.72, c.g * light * 0.95, c.b * light * 0.9, 1.0))


func _stroke(a: Vector2, b: Vector2, wide_a: float, wide_b: float, colour: Color) -> void:
	var steps := int(a.distance_to(b)) + 1
	for i in steps + 1:
		var t := float(i) / steps
		var p := a.lerp(b, t)
		var w := lerpf(wide_a, wide_b, t)
		for y in range(floori(-w), ceili(w) + 1):
			for x in range(floori(-w), ceili(w) + 1):
				if Vector2(x, y).length() <= w + 0.3:
					var at := Vector2i(p) + Vector2i(x, y)
					if at.x >= 0 and at.y >= 0 and at.x < CELL * 2 and at.y < CELL * 2:
						_sheet.set_pixelv(at, colour)


## Fans of fine needles with sky between them.
func _needles(middle: Vector2) -> void:
	for fan in 60:
		var out := Vector2.from_angle(fan * 2.399) * sqrt((fan + 0.5) / 60.0)
		var root := middle + out * CELL * 0.36
		var angle := out.angle()
		_stroke(root - out * 34.0, root, 2.0, 1.2, Color(0.2, 0.15, 0.1))
		for i in 26:
			var green := Color(0.1, 0.2, 0.1).lerp(Color(0.3, 0.41, 0.19), _random.randf())
			var end := root + Vector2.from_angle(angle + _random.randfn(0.0, 0.75)) * _random.randf_range(24.0, 48.0)
			if Rect2(4, CELL + 4, CELL - 8, CELL - 8).has_point(end):
				_stroke(root, end, 1.6, 0.5, green)


## Narrow leaflets, each a tapering blade, set far enough apart to see through.
func _frond(root: Vector2) -> void:
	var tip := root - Vector2(0, CELL * 0.86)
	for i in 30:
		var t := i / 29.0
		var at := root.lerp(tip, 0.1 + 0.9 * t)
		var reach := CELL * 0.45 * pow(sin(PI * clampf(0.16 + t * 0.76, 0.0, 1.0)), 0.7)
		for side: float in [-1.0, 1.0]:
			var green := Color(0.14, 0.25, 0.09).lerp(Color(0.34, 0.42, 0.16), _random.randf())
			var end := at + Vector2(side * reach * _random.randf_range(0.9, 1.0), -reach * 0.4 + _random.randf_range(-7, 7))
			end.y = maxf(end.y, CELL + 4.0)
			var belly := at.lerp(end, 0.4)
			_stroke(at, belly, 2.6, 4.6, green)
			_stroke(belly, end, 4.6, 0.7, green)
	_stroke(root, tip, 5.0, 2.0, Color(0.42, 0.4, 0.2))
