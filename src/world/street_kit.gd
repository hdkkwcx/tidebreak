class_name StreetKit
extends PropKit
## The things that make one district's streets differ from another's: stalls, tables, pots, bikes, fishing gear, yard clutter
## and what hangs on walls. Every prop is centred on its own footprint with its back to +Z, so it can stand against a wall.

## Hung on walls or too small to matter, so hidden sooner than the rest.
const SMALL: Array[StringName] = [&"flowerbox", &"aircon", &"dish", &"wall_lamp", &"laundry", &"pots", &"board", &"produce", &"hydrant", &"bike", &"postbox",
	&"lobster", &"surfboards", &"bistro", &"pallet_lean", &"gas", &"driftwood", &"bench", &"bin", &"bollard", &"grate", &"cabinet", &"nets", &"flowerbed"]
## Too close to a wall or the ground for their shadows to be missed.
const FLAT: Array[StringName] = [&"flowerbox", &"aircon", &"dish", &"wall_lamp", &"grate", &"driftwood"]
const PAINTED: Array[StringName] = [&"container", &"skip", &"bike"]

const TERRACOTTA := Color(0.66, 0.36, 0.24)


func _init(materials: CityMaterials) -> void:
	super(materials)
	solid_size.merge({
		&"stall": Vector3(2.4, 2.2, 1.0), &"bistro": Vector3(1.5, 0.8, 0.55), &"pots": Vector3(0.9, 0.5, 0.36), &"board": Vector3(0.5, 0.95, 0.4),
		&"produce": Vector3(1.3, 0.75, 0.55), &"bike": Vector3(1.6, 0.9, 0.3), &"lobster": Vector3(1.3, 1.0, 0.75), &"surfboards": Vector3(2.2, 1.9, 0.5),
		&"pallets": Vector3(1.2, 0.95, 1.0), &"pallet_lean": Vector3(1.2, 1.1, 0.3), &"gas": Vector3(1.2, 1.5, 0.4), &"drum": Vector3(1.4, 1.4, 0.9),
		&"skip": Vector3(3.4, 1.3, 1.7), &"pipes": Vector3(6.0, 0.9, 1.3), &"boulder": Vector3(1.6, 1.0, 1.4), &"rowboat": Vector3(1.4, 0.6, 3.4),
		&"hydrant": Vector3(0.3, 0.75, 0.3), &"postbox": Vector3(0.5, 1.4, 0.4), &"pole": Vector3(0.28, 8.0, 0.28), &"nets": Vector3(1.6, 0.6, 0.8),
	})
	_stall()
	_bistro()
	_pots()
	_flowerbox()
	_board()
	_produce()
	_bike()
	_laundry()
	_aircon()
	_dish()
	_wall_lamp()
	_lobster()
	_nets()
	_surfboards()
	_pallets()
	_gas()
	_drum()
	_skip()
	_pipes()
	_boulder()
	_driftwood()
	_rowboat()
	_sunshade()
	_hydrant()
	_postbox()
	_pole()
	GardenProps.add(self)


func _paint(colour: Color) -> Color:
	return MeshBatch.tint(colour, 11)


func _stick(a: Vector3, b: Vector3, radius: float, colour: Color, sides := 5) -> void:
	_solid.rod(a, b, radius, colour, sides)


func _tub(at: Vector3, low: float, high: float, tall: float, colour: Color, sides := 10) -> void:
	_solid.column(_at(at), low, high, 0.0, tall, sides, colour, true, 3.0)


## Leaves, and flowers as small bright blocks among them.
func _plant(at: Vector3, size: float, flower: Color, blooms: int) -> void:
	for i in 4:
		var p := at + Vector3(_random.randf_range(-0.2, 0.2), _random.randf_range(0.1, 0.5), _random.randf_range(-0.2, 0.2)) * size
		_card(p, at, size, size, i % 2, Color(0.95, 1.1, 0.75) * _random.randf_range(0.7, 1.1), 0.2)
	for i in blooms:
		var p := at + Vector3(_random.randf_range(-0.42, 0.42), _random.randf_range(0.3, 0.72), _random.randf_range(-0.42, 0.3)) * size
		_solid.box(_at(p) * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3.ZERO), Vector3.ONE * -0.028, Vector3.ONE * 0.028, _paint(flower), 63 - 8, 3.0)


func _stall() -> void:
	# A trestle of fruit under a striped awning, open to the street.
	_start()
	for x: float in [-1.15, 1.15]:
		_stick(Vector3(x, 0, -0.45), Vector3(x, 2.05, -0.45), 0.028, _iron)
		_stick(Vector3(x, 0, 0.45), Vector3(x, 2.4, 0.45), 0.028, _iron)
	var u := Vector2(3, 1)
	for i in 10:
		var x0 := lerpf(-1.3, 1.3, i / 10.0)
		var x1 := lerpf(-1.3, 1.3, (i + 1) / 10.0)
		var cloth := _paint(Color(0.86, 0.82, 0.70) if i % 2 else Color(0.62, 0.26, 0.18))
		var a := Vector3(x1, 2.0, -0.72)
		var b := Vector3(x0, 2.0, -0.72)
		var c := Vector3(x0, 2.45, 0.5)
		var d := Vector3(x1, 2.45, 0.5)
		_solid.quad(a, b, c, d, cloth, u, u, u, u)
		_solid.quad(b, a, d, c, cloth, u, u, u, u)
		_solid.quad(a + Vector3.DOWN * 0.2, b + Vector3.DOWN * 0.2, b, a, cloth, u, u, u, u)
		_solid.quad(b + Vector3.DOWN * 0.2, a + Vector3.DOWN * 0.2, a, b, cloth, u, u, u, u)
	_box(Vector3(-1.15, 0.0, -0.3), Vector3(1.15, 0.62, 0.45), _paint(Color(0.24, 0.36, 0.34)), 63 - 4)
	var goods := [Color(0.80, 0.42, 0.12), Color(0.36, 0.52, 0.18), Color(0.70, 0.16, 0.12), Color(0.80, 0.68, 0.22), Color(0.36, 0.18, 0.34)]
	for i in 5:
		var x := -1.12 + i * 0.45
		var tray := Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(x, 0.66, -0.34))
		_solid.box(tray, Vector3(0, 0, 0), Vector3(0.43, 0.14, 0.72), _wood, 63 - 8, 3.0)
		for k in 15:
			var p := tray * Vector3(0.07 + (k % 3) * 0.145, 0.17, 0.08 + (k / 3) * 0.14)
			_solid.column(_at(p), 0.045, 0.06, -0.04, 0.0, 6, _paint(goods[i] * _random.randf_range(0.85, 1.15)), false, 3.0)
			_solid.column(_at(p), 0.06, 0.025, 0.0, 0.045, 6, _paint(goods[i] * _random.randf_range(0.85, 1.15)), true, 3.0)
	_light(Vector3(-0.7, 2.17, -0.05), Vector3(0.7, 2.2, 0.02), Color(1.0, 0.76, 0.46), 0.3, 4.0)
	_finish(&"stall")


func _bistro() -> void:
	_start()
	_tub(Vector3(0, 0.70, 0), 0.30, 0.30, 0.03, _pale, 12)
	_stick(Vector3.ZERO, Vector3(0, 0.7, 0), 0.022, _iron)
	_tub(Vector3.ZERO, 0.17, 0.04, 0.04, _iron, 8)
	_tub(Vector3(0.09, 0.73, -0.08), 0.028, 0.034, 0.07, _white, 8)
	_tub(Vector3(-0.1, 0.73, 0.06), 0.03, 0.02, 0.16, _paint(Color(0.16, 0.34, 0.26)), 7)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.58
		_box(Vector3(x - 0.18, 0.43, -0.19), Vector3(x + 0.18, 0.46, 0.19), _paint(Color(0.24, 0.44, 0.42)))
		for z: float in [-0.17, 0.17]:
			_stick(Vector3(x - 0.16 * side, 0, z), Vector3(x - 0.16 * side, 0.44, z), 0.011, _iron, 4)
			_stick(Vector3(x + 0.17 * side, 0, z), Vector3(x + 0.21 * side, 0.86, z), 0.011, _iron, 4)
		for y: float in [0.6, 0.74]:
			_box(Vector3(x + side * 0.19 - 0.012, y, -0.18), Vector3(x + side * 0.19 + 0.012, y + 0.09, 0.18), _paint(Color(0.24, 0.44, 0.42)))
	_finish(&"bistro")


func _pots() -> void:
	_start()
	for i in 3:
		var x := -0.34 + i * 0.33
		var tall: float = [0.36, 0.26, 0.31][i]
		_tub(Vector3(x, 0, 0.02 * i), tall * 0.34, tall * 0.48, tall, _paint([TERRACOTTA, Color(0.24, 0.40, 0.44), TERRACOTTA.darkened(0.15)][i]))
		_plant(Vector3(x, tall, 0.02 * i), 0.42, [Color(0.86, 0.22, 0.24), Color(0.92, 0.84, 0.90), Color(0.92, 0.55, 0.16)][i], 7)
	_finish(&"pots")


func _flowerbox() -> void:
	_start()
	_box(Vector3(-0.58, 0, -0.12), Vector3(0.58, 0.2, 0.12), _paint(Color(0.42, 0.27, 0.18)))
	for x: float in [-0.42, 0.42]:
		_stick(Vector3(x, -0.14, 0.12), Vector3(x, 0.02, -0.1), 0.012, _iron, 4)
	for i in 4:
		_plant(Vector3(-0.44 + i * 0.29, 0.14, 0), 0.34, Color(0.88, 0.20, 0.26) if i % 2 else Color(0.94, 0.80, 0.86), 6)
	_finish(&"flowerbox")


func _board() -> void:
	# A chalkboard on the pavement.
	_start()
	for side: float in [-1.0, 1.0]:
		var lean := Transform3D(Basis(Vector3.RIGHT, side * 0.16), Vector3(0, 0.0, side * 0.17))
		_solid.box(lean, Vector3(-0.27, 0.0, -0.015), Vector3(0.27, 0.95, 0.015), _wood, 63, 3.0)
		_solid.box(lean, Vector3(-0.22, 0.2, -0.018), Vector3(0.22, 0.9, 0.018), _paint(Color(0.10, 0.13, 0.12)), 16 + 32, 3.0)
		for i in 5:
			_solid.box(lean, Vector3(-0.17, 0.78 - i * 0.12, -0.021), Vector3(-0.17 + [0.32, 0.2, 0.27, 0.16, 0.24][i], 0.80 - i * 0.12, 0.021), _paint(Color(0.80, 0.80, 0.74) if i else Color(0.90, 0.70, 0.36)), 16 + 32, 3.0)
	_finish(&"board")


func _produce() -> void:
	_start()
	var goods := [Color(0.80, 0.42, 0.12), Color(0.70, 0.62, 0.40), Color(0.36, 0.52, 0.18), Color(0.70, 0.16, 0.12)]
	for i in 4:
		var low := Vector3(-0.64 + (i % 2) * 0.65, 0.0 if i < 2 else 0.34, -0.25 if i < 2 else -0.12)
		_box(low, low + Vector3(0.6, 0.28, 0.4), _wood)
		for k in 12:
			var p := low + Vector3(0.08 + (k % 4) * 0.147, 0.27, 0.08 + (k / 4) * 0.12)
			if i < 2 and p.z > -0.12:
				continue
			_solid.column(_at(p), 0.065, 0.025, 0.0, 0.055, 6, _paint(goods[i] * _random.randf_range(0.85, 1.15)), true, 3.0)
	_finish(&"produce")


func _bike() -> void:
	_start()
	var lean := Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, 0, -0.04))
	var tyre := _paint(Color(0.08, 0.08, 0.08))
	var part := func(a: Vector3, b: Vector3, r: float, c: Color) -> void: _solid.rod(lean * a, lean * b, r, c, 5)
	for x: float in [-0.52, 0.52]:
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			part.call(Vector3(x + cos(a) * 0.32, 0.34 + sin(a) * 0.32, 0), Vector3(x + cos(b) * 0.32, 0.34 + sin(b) * 0.32, 0), 0.02, tyre)
			if i % 2 == 0:
				part.call(Vector3(x, 0.34, 0), Vector3(x + cos(a) * 0.32, 0.34 + sin(a) * 0.32, 0), 0.003, _pale)
	var frame := _white
	var saddle := Vector3(-0.2, 0.86, 0)
	var crank := Vector3(-0.06, 0.31, 0)
	var head := Vector3(0.36, 0.78, 0)
	for line: Array in [[crank, saddle], [crank, head], [Vector3(-0.17, 0.74, 0), head], [Vector3(-0.52, 0.34, 0), crank], [Vector3(-0.52, 0.34, 0), Vector3(-0.17, 0.74, 0)], [Vector3(0.52, 0.34, 0), Vector3(0.33, 0.93, 0)]]:
		part.call(line[0], line[1], 0.016, frame)
	part.call(Vector3(0.34, 0.95, -0.24), Vector3(0.34, 0.95, 0.24), 0.013, _iron)
	_solid.box(lean, Vector3(-0.32, 0.86, -0.07), Vector3(-0.07, 0.91, 0.07), tyre, 63, 3.0)
	_solid.box(lean, Vector3(0.42, 0.72, -0.15), Vector3(0.7, 0.92, 0.15), _wood, 63, 3.0)
	_finish(&"bike")


func _laundry() -> void:
	# Two arms and three lines under a window. The wall is at +Z.
	_start()
	for x: float in [-0.95, 0.95]:
		_stick(Vector3(x, 0, 0.36), Vector3(x, 0.06, -0.36), 0.014, _iron, 4)
	var cloths := [Color(0.88, 0.86, 0.80), Color(0.36, 0.48, 0.56), Color(0.76, 0.40, 0.30), Color(0.88, 0.80, 0.56), Color(0.90, 0.90, 0.90), Color(0.40, 0.44, 0.34), Color(0.66, 0.72, 0.76)]
	var u := Vector2(3, 1)
	for line in 3:
		var z := -0.3 + line * 0.24
		var y := 0.05 - line * 0.02
		_stick(Vector3(-0.95, y, z), Vector3(0.95, y, z), 0.004, _pale, 3)
		var x := -0.9 + 0.1 * line
		while x < 0.7:
			var wide := _random.randf_range(0.22, 0.5)
			var long := _random.randf_range(0.35, 0.85)
			var c := _paint(cloths[_random.randi_range(0, 6)])
			var a := Vector3(x, y - long, z + 0.03)
			var b := Vector3(minf(x + wide, 0.92), y - long * _random.randf_range(0.94, 1.0), z - 0.02)
			var d := Vector3(x, y, z)
			var e := Vector3(b.x, y, z)
			_solid.quad(a, b, e, d, c, u, u, u, u)
			_solid.quad(b, a, d, e, c, u, u, u, u)
			x += wide + _random.randf_range(0.04, 0.2)
	_finish(&"laundry")


func _aircon() -> void:
	_start()
	_box(Vector3(-0.42, 0, -0.17), Vector3(0.42, 0.56, 0.14), _paint(Color(0.80, 0.80, 0.77)))
	_solid.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.1, 0.28, -0.17)), 0.22, 0.22, 0.0, 0.015, 14, _paint(Color(0.16, 0.17, 0.17)), true, 3.0)
	for i in 5:
		_box(Vector3(-0.32, 0.1 + i * 0.085, -0.195), Vector3(0.12, 0.115 + i * 0.085, -0.185), _pale)
	for x: float in [-0.3, 0.3]:
		_box(Vector3(x - 0.02, -0.05, -0.17), Vector3(x + 0.02, 0.0, 0.2), _iron)
	_stick(Vector3(0.36, 0.0, 0.17), Vector3(0.36, -1.3, 0.17), 0.018, _pale, 4)
	_finish(&"aircon")


func _dish() -> void:
	_start()
	_stick(Vector3(0, 0, 0.3), Vector3(0, 0.1, 0), 0.02, _iron)
	var face := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.5), Vector3(0, 0.16, -0.02))
	_solid.column(face, 0.12, 0.36, 0.0, 0.09, 14, _pale, true, 3.0)
	_stick(face * Vector3.ZERO, face * Vector3(0, 0.42, 0.05), 0.01, _iron, 4)
	_finish(&"dish")


func _wall_lamp() -> void:
	_start()
	_stick(Vector3(0, 0, 0.3), Vector3(0, 0.12, -0.18), 0.016, _iron)
	_tub(Vector3(0, -0.05, -0.18), 0.17, 0.05, 0.17, _iron, 10)
	_light(Vector3(-0.07, -0.08, -0.25), Vector3(0.07, -0.04, -0.11), Color(1.0, 0.70, 0.40), 0.2, 6.0)
	_finish(&"wall_lamp")


func _lobster() -> void:
	# Stacked creels with a coil of line and a pair of floats.
	_start()
	var net := _paint(Color(0.20, 0.30, 0.28))
	for i in 5:
		var low := Vector3([-0.62, 0.02, -0.6, 0.05, -0.3][i], [0.0, 0.0, 0.42, 0.42, 0.84][i], -0.32)
		_box(low, low + Vector3(0.58, 0.05, 0.62), _wood)
		for x: float in [0.02, 0.28, 0.54]:
			var last := low + Vector3(x, 0.05, 0.02)
			for k in 5:
				var a := PI * (k + 1) / 5.0
				var next := low + Vector3(x, 0.05 + sin(a) * 0.34, 0.31 - cos(a) * 0.29)
				_stick(last, next, 0.014, _wood, 4)
				last = next
		for k in 7:
			var a := PI * k / 6.0
			_stick(low + Vector3(0.02, 0.05 + sin(a) * 0.33, 0.31 - cos(a) * 0.28), low + Vector3(0.56, 0.05 + sin(a) * 0.33, 0.31 - cos(a) * 0.28), 0.007, net, 3)
	for i in 2:
		_tub(Vector3(0.45 + i * 0.12, 0.9 - i * 0.02, -0.1 + i * 0.2), 0.05, 0.1, 0.1, _paint([Color(0.85, 0.42, 0.14), Color(0.86, 0.80, 0.62)][i]), 8)
	_finish(&"lobster")


func _nets() -> void:
	_start()
	for i in 9:
		var at := Vector3(_random.randf_range(-0.6, 0.6), 0, _random.randf_range(-0.25, 0.25))
		_tub(at, _random.randf_range(0.28, 0.42), 0.12, _random.randf_range(0.2, 0.5), _paint(Color(0.13, 0.32, 0.30) * _random.randf_range(0.7, 1.3)), 8)
	for i in 8:
		_tub(Vector3(_random.randf_range(-0.7, 0.7), 0.2 + _random.randf() * 0.2, _random.randf_range(-0.35, 0.35)), 0.06, 0.06, 0.08, _paint(Color(0.82, 0.44, 0.16)), 7)
	_finish(&"nets")


func _surfboards() -> void:
	_start()
	_box(Vector3(-1.1, 0.0, -0.1), Vector3(1.1, 0.1, 0.24), _wood)
	_box(Vector3(-1.1, 0.95, 0.14), Vector3(1.1, 1.03, 0.22), _wood)
	for x: float in [-1.08, 1.02]:
		_box(Vector3(x, 0, 0.14), Vector3(x + 0.06, 1.0, 0.22), _wood)
	var paints := [Color(0.90, 0.88, 0.80), Color(0.24, 0.50, 0.52), Color(0.88, 0.62, 0.24), Color(0.74, 0.30, 0.22)]
	for i in 4:
		var stand := Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(-0.78 + i * 0.52, 0.1, -0.12))
		var tall: float = [1.95, 1.7, 2.1, 1.8][i]
		var last := 0.05
		for k in 8:
			var t := (k + 1) / 8.0
			var wide := 0.05 + 0.2 * pow(sin(PI * clampf(0.12 + t * 0.86, 0.0, 1.0)), 0.6)
			var y0 := tall * k / 8.0
			for face: float in [-1.0, 1.0]:
				var c := _paint(paints[i] if absf(k - 3.5) > 1.0 else paints[(i + 1) % 4])
				var a := stand * Vector3(-last * face, y0, face * -0.03)
				var b := stand * Vector3(last * face, y0, face * -0.03)
				var d := stand * Vector3(-wide * face, tall * t, face * -0.03)
				var e := stand * Vector3(wide * face, tall * t, face * -0.03)
				var u := Vector2(3, 1)
				_solid.quad(b, a, d, e, c, u, u, u, u)
			last = wide
	_finish(&"surfboards")


func _pallet(xf: Transform3D) -> void:
	for x: float in [-0.56, -0.06, 0.44]:
		_solid.box(xf, Vector3(x, 0.02, -0.5), Vector3(x + 0.12, 0.12, 0.5), _wood, 63, 3.0)
	for i in 7:
		_solid.box(xf, Vector3(-0.6, 0.12, -0.5 + i * 0.147), Vector3(0.6, 0.145, -0.39 + i * 0.147), _paint(Color(0.60, 0.47, 0.32) * (0.85 + 0.05 * (i * 3 % 5))), 63, 3.0)


func _pallets() -> void:
	_start()
	for i in 6:
		_pallet(Transform3D(Basis(Vector3.UP, 0.05 * sin(i * 2.4)), Vector3(0.02 * sin(i * 1.9), i * 0.15, 0)))
	_finish(&"pallets")
	_start()
	_pallet(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.14), Vector3(0, 0.5, 0.02)))
	_finish(&"pallet_lean")


func _gas() -> void:
	_start()
	for i in 4:
		var x := -0.45 + i * 0.3
		var c := _paint([Color(0.62, 0.30, 0.18), Color(0.30, 0.42, 0.46), Color(0.62, 0.30, 0.18), Color(0.70, 0.66, 0.52)][i])
		_tub(Vector3(x, 0, 0), 0.125, 0.125, 1.2, c)
		_tub(Vector3(x, 1.2, 0), 0.125, 0.045, 0.12, c)
		_tub(Vector3(x, 1.32, 0), 0.04, 0.04, 0.1, _iron, 6)
	_box(Vector3(-0.6, 0.8, -0.15), Vector3(0.6, 0.84, -0.135), _iron)
	_finish(&"gas")


func _drum() -> void:
	# A cable drum on its rims, axle along z.
	_start()
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	for z: float in [-0.4, 0.34]:
		_solid.column(Transform3D(turn, Vector3(0, 0.7, z)), 0.7, 0.7, 0.0, 0.06, 18, _wood, true, 3.0)
		_solid.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.7, z + 0.06)), 0.7, 0.7, 0.0, 0.06, 18, _wood, true, 3.0)
	_solid.column(Transform3D(turn, Vector3(0, 0.7, -0.36)), 0.5, 0.5, 0.0, 0.72, 16, _paint(Color(0.10, 0.10, 0.11)), false, 3.0)
	_finish(&"drum")


func _skip() -> void:
	_start()
	var u := Vector2(1, 1)
	var low := [Vector3(-1.15, 0.12, -0.75), Vector3(1.15, 0.12, -0.75), Vector3(1.15, 0.12, 0.75), Vector3(-1.15, 0.12, 0.75)]
	var high := [Vector3(-1.7, 1.2, -0.85), Vector3(1.7, 1.2, -0.85), Vector3(1.7, 1.2, 0.85), Vector3(-1.7, 1.2, 0.85)]
	for i in 4:
		var k := (i + 1) % 4
		_solid.quad(low[k], low[i], high[i], high[k], _white, u, u, u, u)
		_solid.quad(low[i], low[k], high[k], high[i], _paint(Color(0.4, 0.38, 0.36)), u, u, u, u)
		_stick(high[i], high[k], 0.05, _white, 4)
	for x: float in [-0.9, 0.0, 0.9]:
		for z: float in [-0.84, 0.8]:
			_box(Vector3(x - 0.05, 0.15, z), Vector3(x + 0.05, 1.18, z + 0.04), _white)
	_solid.quad(Vector3(-1.5, 0.9, 0.8), Vector3(1.5, 0.95, 0.8), Vector3(1.5, 0.85, -0.8), Vector3(-1.5, 1.0, -0.8), _paint(Color(0.34, 0.30, 0.26)), u, u, u, u)
	for i in 8:
		var turn := Transform3D(Basis.from_euler(Vector3(_random.randf_range(-0.5, 0.5), _random.randf() * TAU, _random.randf_range(-0.5, 0.5))), Vector3(_random.randf_range(-1.2, 1.2), 0.98, _random.randf_range(-0.5, 0.5)))
		_solid.box(turn, Vector3(-0.4, -0.05, -0.1), Vector3(0.4, 0.05, 0.1), [_wood, _pale, _paint(Color(0.5, 0.3, 0.22))][i % 3], 63, 3.0)
	_finish(&"skip")


func _pipes() -> void:
	_start()
	for x: float in [-2.2, 2.2]:
		_box(Vector3(x - 0.1, 0, -0.65), Vector3(x + 0.1, 0.12, 0.65), _wood)
	var rust := MeshBatch.tint(Color(0.9, 0.85, 0.8), 9)
	for row in 3:
		for i in 4 - row:
			var at := Vector3(-3.0, 0.29 + row * 0.27, -0.48 + row * 0.16 + i * 0.32)
			_stick(at, at + Vector3(6.0, 0, 0), 0.16, rust, 10)
			_solid.column(Transform3D(Basis(Vector3.BACK, PI * 0.5), at), 0.13, 0.13, 0.0, 0.005, 10, _paint(Color(0.03, 0.03, 0.03)), true, 1.0)
			_solid.column(Transform3D(Basis(Vector3.BACK, -PI * 0.5), at + Vector3(6.0, 0, 0)), 0.13, 0.13, 0.0, 0.005, 10, _paint(Color(0.03, 0.03, 0.03)), true, 1.0)
	_finish(&"pipes")


func _boulder() -> void:
	# A lump of basalt: a squashed sphere with its corners pushed about.
	_start()
	var rings := 5
	var sides := 9
	var grid: Array[PackedVector3Array] = []
	for j in rings + 1:
		var line := PackedVector3Array()
		for i in sides:
			var a := TAU * i / sides
			var t := PI * j / rings
			var push := 1.0 + _random.randf_range(-0.2, 0.2) if j > 0 and j < rings else 1.0
			line.append(Vector3(cos(a) * sin(t) * 0.95 * push, 0.35 + cos(t) * 0.72 * (1.0 if j else 0.94), sin(a) * sin(t) * 0.8 * push))
		grid.append(line)
	var u := Vector2(2, 1)
	for j in rings:
		for i in sides:
			var k := (i + 1) % sides
			_solid.quad(grid[j + 1][k], grid[j + 1][i], grid[j][i], grid[j][k], MeshBatch.tint(Color(0.8, 0.92, 1.15) * 1.6, 15), u, u, u, u)
	_finish(&"boulder")


func _driftwood() -> void:
	_start()
	var bleached := _paint(Color(0.62, 0.58, 0.52))
	_stick(Vector3(-1.3, 0.08, 0), Vector3(0.2, 0.13, 0.1), 0.12, bleached, 7)
	_stick(Vector3(0.2, 0.13, 0.1), Vector3(1.3, 0.2, -0.25), 0.09, bleached, 6)
	_stick(Vector3(0.3, 0.14, 0.1), Vector3(0.75, 0.6, 0.45), 0.045, bleached, 5)
	_stick(Vector3(-0.6, 0.1, 0), Vector3(-0.9, 0.42, -0.4), 0.04, bleached, 5)
	_finish(&"driftwood")


func _rowboat() -> void:
	_start()
	_hull(3.4, 1.35, 0.42, 0.1, _paint(Color(0.24, 0.46, 0.46)), _paint(Color(0.78, 0.74, 0.62)))
	for z: float in [-0.5, 0.5]:
		_box(Vector3(-0.55, 0.3, z - 0.12), Vector3(0.55, 0.34, z + 0.12), _wood)
	_stick(Vector3(-0.3, 0.42, -1.2), Vector3(0.2, 0.42, 1.3), 0.02, _wood)
	_stick(Vector3(0.35, 0.42, -1.1), Vector3(-0.1, 0.45, 1.3), 0.02, _wood)
	_finish(&"rowboat")


func _sunshade() -> void:
	# A beach umbrella over two low chairs.
	_start()
	_stick(Vector3(0, -0.3, 0), Vector3(0.12, 2.05, 0), 0.022, _pale)
	var u := Vector2(3, 1)
	for i in 10:
		var a := Vector3(cos(TAU * i / 10.0) * 1.25 + 0.1, 1.72, sin(TAU * i / 10.0) * 1.25)
		var b := Vector3(cos(TAU * (i + 1) / 10.0) * 1.25 + 0.1, 1.72, sin(TAU * (i + 1) / 10.0) * 1.25)
		var tip := Vector3(0.12, 2.12, 0)
		var cloth := _paint(Color(0.88, 0.84, 0.74) if i % 2 else Color(0.80, 0.44, 0.22))
		_solid.quad(b, a, tip, tip, cloth, u, u, u, u)
		_solid.quad(a, b, tip, tip, cloth, u, u, u, u)
	for x: float in [-0.75, 0.75]:
		var seat := _paint(Color(0.30, 0.50, 0.50))
		_box(Vector3(x - 0.28, 0.24, -0.6), Vector3(x + 0.28, 0.28, 0.35), seat)
		_solid.box(Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(x, 0.26, 0.35)), Vector3(-0.28, 0, -0.02), Vector3(0.28, 0.7, 0.02), seat, 63, 3.0)
		for z: float in [-0.5, 0.3]:
			_box(Vector3(x - 0.27, 0, z - 0.02), Vector3(x + 0.27, 0.24, z + 0.02), _wood)
	_finish(&"sunshade")


func _hydrant() -> void:
	_start()
	var c := _paint(Color(0.76, 0.56, 0.16))
	_tub(Vector3.ZERO, 0.15, 0.15, 0.05, c)
	_tub(Vector3(0, 0.05, 0), 0.1, 0.1, 0.48, c)
	_tub(Vector3(0, 0.53, 0), 0.13, 0.04, 0.16, c)
	_stick(Vector3(-0.17, 0.4, 0), Vector3(0.17, 0.4, 0), 0.05, c, 7)
	_finish(&"hydrant")


func _postbox() -> void:
	_start()
	var c := _paint(Color(0.15, 0.34, 0.38))
	_box(Vector3(-0.24, 0.12, -0.18), Vector3(0.24, 1.25, 0.18), c)
	_solid.column(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.24, 1.25, 0)), 0.18, 0.18, 0.0, 0.48, 14, c, true, 3.0)
	_box(Vector3(-0.17, 1.08, -0.2), Vector3(0.17, 1.12, -0.18), _paint(Color(0.03, 0.03, 0.03)))
	_box(Vector3(-0.15, 0.75, -0.19), Vector3(0.15, 0.95, -0.18), _pale)
	for x: float in [-0.18, 0.18]:
		_box(Vector3(x - 0.03, 0, -0.03), Vector3(x + 0.03, 0.12, 0.03), _iron)
	_finish(&"postbox")


## Timber pole for the overhead wires, which Dressing strings between them. The arm lies along x at 7.6 m.
func _pole() -> void:
	_start()
	_solid.column(_one, 0.14, 0.09, -0.4, 8.1, 8, _paint(Color(0.34, 0.27, 0.21)), true, 3.0)
	_box(Vector3(-0.85, 7.55, -0.06), Vector3(0.85, 7.67, 0.06), _wood)
	for x: float in [-0.75, 0.0, 0.75]:
		_tub(Vector3(x, 7.67, 0), 0.04, 0.03, 0.14, _pale, 6)
	_tub(Vector3(0.0, 6.3, -0.28), 0.19, 0.19, 0.75, _paint(Color(0.45, 0.48, 0.48)), 10)
	_finish(&"pole")
