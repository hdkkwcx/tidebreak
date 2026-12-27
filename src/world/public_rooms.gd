class_name PublicRooms
extends Interiors
## Two rooms where people go for company or for help: the lobby of St. Elmo Hospital and the Pilot's Rest, a bar that
## keeps late hours. Room space is that of Interiors.

const PLACES: Array[StringName] = [&"hospital", &"bar"]
const WHITE := Color(0.88, 0.89, 0.86)
const MINT := Color(0.50, 0.66, 0.62)
const BOTTLE := [Color(0.10, 0.30, 0.18), Color(0.42, 0.20, 0.07), Color(0.62, 0.66, 0.62), Color(0.16, 0.24, 0.38), Color(0.55, 0.38, 0.12), Color(0.36, 0.08, 0.08)]


func _fit_out() -> void:
	match kind(_lot.place):
		&"hospital": _hospital()
		&"bar": _bar()


# --- St. Elmo Hospital -------------------------------------------------------------------------------------------

func _hospital() -> void:
	_shell(Color(0.86, 0.87, 0.85))
	var back := _deep - 0.02
	# A line on the floor leads from the door to the desk, and another on to the wards.
	_box(Vector3(-0.09, 0.012, 0.9), Vector3(0.09, 0.018, 6.4), TEAL, 11, 4)
	_box(Vector3(0.09, 0.012, 6.22), Vector3(6.4, 0.018, 6.4), RUST, 11, 4)
	_box(Vector3(6.22, 0.012, 6.4), Vector3(6.4, 0.018, back - 0.1), RUST, 11, 4)
	_box(Vector3(-1.1, 0.012, 0.45), Vector3(1.1, 0.03, 1.9), Color(0.17, 0.18, 0.18), 11, 63 - 8)
	# The desk: a high front to lean on, a low top behind it, and a cross on the panel.
	var z := 7.3
	_wall(Vector3(-3.2, 0, z), Vector3(3.2, 1.12, z + 0.85))
	_box(Vector3(-3.2, 0.0, z + 0.06), Vector3(3.2, 0.1, z + 0.3), IRON)
	_box(Vector3(-3.2, 0.1, z), Vector3(3.2, 1.08, z + 0.24), MINT)
	_box(Vector3(-3.28, 1.08, z - 0.08), Vector3(3.28, 1.13, z + 0.32), WHITE)
	_box(Vector3(-3.2, 0.7, z + 0.24), Vector3(3.2, 0.75, z + 0.85), PINE)
	for side: float in [-1.0, 1.0]:
		_block(Vector3(minf(side * 3.2, side * 2.96), 0.1, z), Vector3(maxf(side * 3.2, side * 2.96), 1.08, z + 2.0), MINT)
		_box(Vector3(minf(side * 3.28, side * 2.9), 1.08, z - 0.08), Vector3(maxf(side * 3.28, side * 2.9), 1.13, z + 2.04), WHITE)
	for i in 8:
		_box(Vector3(-3.1 + i * 0.79, 0.16, z - 0.012), Vector3(-2.42 + i * 0.79, 1.0, z), MINT.lightened(0.12), 11, 63 - 16)
	_box(Vector3(-0.09, 0.32, z - 0.03), Vector3(0.09, 0.86, z - 0.012), WHITE)
	_box(Vector3(-0.27, 0.50, z - 0.03), Vector3(0.27, 0.68, z - 0.012), WHITE)
	_screen(Vector3(-1.5, 0.75, z + 0.6), 0.0)
	_screen(Vector3(1.7, 0.75, z + 0.6), 0.0)
	_box(Vector3(-0.35, 0.75, z + 0.4), Vector3(0.1, 0.77, z + 0.72), CREAM)
	_box(Vector3(2.4, 1.13, z - 0.02), Vector3(2.75, 1.17, z + 0.22), RUST)
	_drum(Vector3(-2.3, 1.13, z + 0.12), 0.07, 0.16, TEAL, 10)
	for i in 5:
		var a := i * 1.3
		_rod(Vector3(-2.3, 1.26, z + 0.12), Vector3(-2.3 + cos(a) * 0.12, 1.55 + 0.04 * (i % 2), z + 0.12 + sin(a) * 0.1), 0.007, Color(0.18, 0.40, 0.18), 3)
		_drum(Vector3(-2.3 + cos(a) * 0.12, 1.54 + 0.04 * (i % 2), z + 0.12 + sin(a) * 0.1), 0.035, 0.03, [RUST, Color(0.85, 0.7, 0.25), WHITE][i % 3], 7, 0.02)
	# Files behind the desk, and the doors to the wards with a lit panel over them.
	for i in 2:
		_shelving(Vector3(-1.6 + i * 3.2, 0, back), 0.0, 3.0, 2.3, 0.4, 6, WHITE.darkened(0.15), _files)
	_ward_doors(6.3, back)
	# Rows of joined chairs to wait on, either side of the way in.
	for side: float in [-1.0, 1.0]:
		for row in 2:
			_chairs(Vector3(side * 5.9, 0, 2.5 + row * 2.3), 4, TEAL if side < 0.0 else Color(0.62, 0.36, 0.20))
	_block(Vector3(-3.4, 0.0, 2.7), Vector3(-2.7, 0.42, 3.5), PINE)
	for i in 4:
		_box(Vector3(-3.3 + 0.02 * i, 0.42 + i * 0.012, 2.8 + i * 0.03), Vector3(-3.02 + 0.02 * i, 0.43 + i * 0.012, 3.18 + i * 0.03), [CREAM, RUST, TEAL, WHITE][i])
	# A stretcher and a stand along the right wall, and a curtained bay behind them.
	_stretcher(Vector3(-_half + 0.95, 0, 7.6))
	_rod(Vector3(-_half + 0.5, 0.05, 9.0), Vector3(-_half + 0.5, 1.95, 9.0), 0.014, STEEL, 6)
	_drum(Vector3(-_half + 0.5, 0, 9.0), 0.2, 0.05, STEEL, 10)
	_rod(Vector3(-_half + 0.36, 1.95, 9.0), Vector3(-_half + 0.64, 1.95, 9.0), 0.01, STEEL, 4)
	_box(Vector3(-_half + 0.32, 1.62, 8.96), Vector3(-_half + 0.44, 1.9, 9.02), Color(0.72, 0.80, 0.78))
	_rod(Vector3(-_half, 2.35, 9.6), Vector3(-5.4, 2.35, 9.6), 0.018, STEEL, 6)
	for i in 22:
		var x := -_half + 0.1 + i * 0.185
		_box(Vector3(x, 0.22, 9.56 + 0.05 * (i % 2)), Vector3(x + 0.185, 2.33, 9.60 + 0.05 * (i % 2)), MINT.lightened(0.25 if i % 2 else 0.35))
	_wall(Vector3(-_half, 0, 9.5), Vector3(-5.4, 2.35, 9.68))
	# Machines, plants, notices and a clock.
	_block(Vector3(_half - 0.95, 0, 7.7), Vector3(_half - 0.05, 1.85, 8.8), TEAL)
	_parts.light(_xf, Vector3(_half - 0.965, 0.75, 7.8), Vector3(_half - 0.95, 1.7, 8.45), Color(0.85, 0.95, 1.0), 1.5, 1.7, 2)
	for i in 15:
		_box(Vector3(_half - 0.985, 0.82 + (i / 5) * 0.3, 7.84 + (i % 5) * 0.12), Vector3(_half - 0.968, 1.02 + (i / 5) * 0.3, 7.92 + (i % 5) * 0.12), [RUST, BRASS, MINT, CREAM][i % 4])
	_block(Vector3(_half - 0.42, 0, 6.6), Vector3(_half - 0.06, 0.95, 6.98), WHITE)
	_drum(Vector3(_half - 0.24, 0.95, 6.79), 0.14, 0.36, Color(0.55, 0.72, 0.80), 12)
	for spot: Vector3 in [Vector3(_half - 0.5, 0, 0.9), Vector3(-_half + 0.5, 0, 0.9), Vector3(3.9, 0, back - 0.5)]:
		_plant(spot)
	for i in 4:
		_poster_side(-_half + 0.012, 1.25, 1.9 + i * 1.15, [2, 7, 9, 12][i])
	_drum_flat(Vector3(0, 2.85, back - 0.03), 0.27, IRON)
	_drum_flat(Vector3(0, 2.85, back - 0.05), 0.24, WHITE)
	_box(Vector3(-0.012, 2.85, back - 0.08), Vector3(0.012, 3.03, back - 0.06), IRON)
	_box(Vector3(-0.012, 2.84, back - 0.08), Vector3(0.12, 2.86, back - 0.06), IRON)
	for x: float in [-6.2, 0.0, 6.2]:
		for lamp: float in [2.6, 6.2, 9.8]:
			_panel(x, lamp)


func _files(y: float, x0: float, x1: float, depth: float) -> void:
	var x := x0
	while x < x1 - 0.05:
		if _random.randf() < 0.9:
			var c: Color = [CREAM, MINT, Color(0.72, 0.50, 0.34), Color(0.58, 0.66, 0.72)][_random.randi_range(0, 3)]
			_box(Vector3(x, y, -depth + 0.05), Vector3(x + 0.045, y + _random.randf_range(0.26, 0.31), -0.05), c, 11, 1 + 2 + 4 + 32)
		x += 0.055


## A flat screen on a foot, its back to the visitor.
func _screen(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_drum(Vector3.ZERO, 0.11, 0.02, IRON, 10)
		_box(Vector3(-0.02, 0.0, -0.02), Vector3(0.02, 0.14, 0.02), IRON)
		_box(Vector3(-0.27, 0.12, -0.03), Vector3(0.27, 0.46, 0.0), IRON)
		_parts.light(_xf, Vector3(-0.25, 0.14, 0.0), Vector3(0.25, 0.44, 0.004), Color(0.62, 0.80, 0.85), 1.0, 1.1, 16)
		_box(Vector3(-0.2, 0.0, 0.1), Vector3(0.2, 0.02, 0.24), WHITE.darkened(0.2)))


func _ward_doors(x: float, back: float) -> void:
	_box(Vector3(x - 1.12, 0, back - 0.08), Vector3(x + 1.12, 2.35, back), WHITE.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		var a := minf(x + side * 0.02, x + side * 1.02)
		_box(Vector3(a, 0.02, back - 0.12), Vector3(a + 1.0, 2.25, back - 0.08), MINT)
		_box(Vector3(a, 0.02, back - 0.126), Vector3(a + 1.0, 0.34, back - 0.12), STEEL)
		_drum_flat(Vector3(a + 0.5, 1.55, back - 0.125), 0.2, IRON)
		_drum_flat(Vector3(a + 0.5, 1.55, back - 0.13), 0.165, Color(0.72, 0.82, 0.82))
		_box(Vector3(x + side * 0.12 - 0.03, 0.95, back - 0.15), Vector3(x + side * 0.12 + 0.03, 1.25, back - 0.12), STEEL)
	_parts.light(_xf, Vector3(x - 0.7, 2.45, back - 0.1), Vector3(x + 0.7, 2.68, back - 0.02), Color(0.45, 0.95, 0.75), 1.4, 1.8, 32 + 8)
	_wall(Vector3(x - 1.1, 0, back - 0.14), Vector3(x + 1.1, 2.3, back))


## A round plate standing against the back wall.
func _drum_flat(at: Vector3, radius: float, colour: Color) -> void:
	_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at), radius, radius, 0.0, 0.02, 20, paint(colour), true, 4.0)


## Seats in a row facing the desk's side of the room, on one beam.
func _chairs(at: Vector3, count: int, colour: Color) -> void:
	var wide := count * 0.6
	_wall(at + Vector3(-wide * 0.5, 0, -0.3), at + Vector3(wide * 0.5, 0.45, 0.25))
	_box(at + Vector3(-wide * 0.5, 0.3, -0.05), at + Vector3(wide * 0.5, 0.36, 0.01), IRON)
	for i in count:
		var x := at.x - wide * 0.5 + 0.04 + i * 0.6
		_box(Vector3(x, 0.40, at.z - 0.26), Vector3(x + 0.52, 0.45, at.z + 0.22), colour)
		_box(Vector3(x, 0.52, at.z - 0.30), Vector3(x + 0.52, 0.86, at.z - 0.26), colour)
		_box(Vector3(x + 0.22, 0.36, at.z - 0.28), Vector3(x + 0.30, 0.55, at.z - 0.24), IRON)
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * (wide * 0.5 - 0.35)
		_rod(Vector3(x, 0.3, at.z), Vector3(x, 0.02, at.z - 0.26), 0.018, STEEL, 5)
		_rod(Vector3(x, 0.3, at.z), Vector3(x, 0.02, at.z + 0.2), 0.018, STEEL, 5)


func _stretcher(at: Vector3) -> void:
	_wall(at + Vector3(-0.36, 0, -1.0), at + Vector3(0.36, 0.85, 1.0))
	_box(at + Vector3(-0.34, 0.68, -0.98), at + Vector3(0.34, 0.74, 0.98), STEEL)
	_box(at + Vector3(-0.32, 0.74, -0.95), at + Vector3(0.32, 0.84, 0.95), WHITE)
	_box(at + Vector3(-0.33, 0.76, -0.95), at + Vector3(0.33, 0.855, 0.35), MINT)
	_box(at + Vector3(-0.22, 0.84, 0.52), at + Vector3(0.22, 0.93, 0.86), WHITE)
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.8, 0.8]:
			_rod(at + Vector3(x, 0.1, z), at + Vector3(x, 0.68, z), 0.018, STEEL, 5)
			_box(at + Vector3(x - 0.02, 0.0, z - 0.05), at + Vector3(x + 0.02, 0.1, z + 0.05), IRON)
		_rod(at + Vector3(x * 1.12, 0.98, -0.5), at + Vector3(x * 1.12, 0.98, 0.4), 0.012, STEEL, 5)
		for z: float in [-0.5, 0.4]:
			_rod(at + Vector3(x * 1.12, 0.7, z), at + Vector3(x * 1.12, 0.98, z), 0.01, STEEL, 4)


func _plant(at: Vector3) -> void:
	_drum(at, 0.2, 0.42, Color(0.55, 0.52, 0.47), 12, 0.27)
	_wall(at + Vector3(-0.2, 0, -0.2), at + Vector3(0.2, 0.45, 0.2))
	for i in 13:
		var a := TAU * i / 13.0 * 2.0
		var out := 0.2 + 0.24 * float(i % 4) / 3.0
		var top := at + Vector3(cos(a) * out, 0.95 + 0.42 * float((i * 5) % 7) / 6.0, sin(a) * out)
		var foot := at + Vector3(cos(a) * 0.05, 0.4, sin(a) * 0.05)
		var over := Vector3(-sin(a), 0, cos(a)) * 0.06
		var tone := paint(Color(0.12, 0.30, 0.13).lightened(0.08 * float(i % 3)))
		var waist := foot.lerp(top, 0.62)
		for way: float in [-1.0, 1.0]:  # a leaf, seen from both sides
			_solid.quad(_xf * foot, _xf * (waist + over * way), _xf * top, _xf * (waist - over * way), tone)


## A poster on the wall at the right of the way in.
func _poster_side(x: float, y: float, z: float, index: int) -> void:
	_box(Vector3(x - 0.01, y - 0.03, z - 0.03), Vector3(x, y + 1.03, z + 0.78), WHITE)
	_turned(Vector3(x, 0, z), 90.0, _poster.bind(Vector3(-0.75, y, 0.004), Vector3(0.0, y + 1.0, 0.0), index, 1.0))


## A square lamp let into the ceiling.
func _panel(x: float, z: float) -> void:
	_box(Vector3(x - 0.62, _tall - 0.05, z - 0.62), Vector3(x + 0.62, _tall, z + 0.62), WHITE)
	_parts.light(_xf, Vector3(x - 0.55, _tall - 0.06, z - 0.55), Vector3(x + 0.55, _tall - 0.05, z + 0.55), Color(0.96, 0.98, 1.0), 1.5, 1.5, 8)
	_lamps.append(Vector3(x, _tall - 0.1, z))


# --- The Pilot's Rest --------------------------------------------------------------------------------------------

func _bar() -> void:
	_shell(Color(0.30, 0.24, 0.18))
	var back := _deep - 0.02
	for i in 4:  # beams
		var z := 1.6 + i * 2.6
		_box(Vector3(-_half, _tall - 0.2, z - 0.1), Vector3(_half, _tall, z + 0.1), DARK_OAK)
	# The bar itself, with a brass rail to put a foot on and three taps.
	var z := 7.0
	_wall(Vector3(-0.6, 0, z), Vector3(5.3, 1.1, z + 0.62))
	_box(Vector3(-0.6, 0.0, z + 0.06), Vector3(5.3, 1.04, z + 0.6), DARK_OAK)
	for i in 6:
		_box(Vector3(-0.52 + i * 0.97, 0.2, z + 0.035), Vector3(0.33 + i * 0.97, 0.92, z + 0.06), OAK, 11, 63 - 16)
	_box(Vector3(-0.72, 1.04, z - 0.1), Vector3(5.42, 1.11, z + 0.66), Color(0.38, 0.20, 0.10))
	_rod(Vector3(-0.6, 0.2, z - 0.12), Vector3(5.3, 0.2, z - 0.12), 0.024, BRASS, 8)
	for i in 5:
		_box(Vector3(-0.5 + i * 1.43, 0.18, z - 0.12), Vector3(-0.47 + i * 1.43, 0.22, z + 0.06), BRASS)
	for i in 3:
		var x := 3.9 + i * 0.24  # clear of whoever serves
		_rod(Vector3(x, 1.11, z + 0.34), Vector3(x, 1.42, z + 0.34), 0.025, BRASS, 8)
		_rod(Vector3(x, 1.36, z + 0.34), Vector3(x, 1.34, z + 0.2), 0.014, BRASS, 6)
		_rod(Vector3(x, 1.42, z + 0.34), Vector3(x, 1.62, z + 0.34), 0.017, [RUST, TEAL, CREAM][i], 6)
	for i in 4:
		_drum(Vector3(0.1 + i * 0.13, 1.11, z + 0.45), 0.034, 0.1, Color(0.70, 0.78, 0.76), 8, 0.04)
	for x: float in [0.2, 1.2, 3.4, 4.4]:
		_high_stool(Vector3(x, 0, z - 0.55))
	# Bottles against a mirror, lit from under the shelves.
	_box(Vector3(-0.6, 0, back - 0.5), Vector3(5.6, 0.95, back), DARK_OAK)
	_box(Vector3(-0.6, 0.95, back - 0.52), Vector3(5.6, 1.0, back), OAK)
	_wall(Vector3(-0.6, 0, back - 0.5), Vector3(5.6, 2.6, back))
	_box(Vector3(-0.4, 1.1, back - 0.03), Vector3(5.4, 2.55, back), Color(0.30, 0.33, 0.31))
	for row in 3:
		var y := 1.0 + row * 0.5
		if row > 0:
			_box(Vector3(-0.5, y - 0.035, back - 0.3), Vector3(5.5, y, back), DARK_OAK)
			_parts.light(_xf, Vector3(-0.4, y - 0.05, back - 0.27), Vector3(5.4, y - 0.04, back - 0.24), Color(1.0, 0.68, 0.34), 1.6, 1.8, 8 + 32)
		var x := -0.34
		while x < 5.35:
			if _random.randf() < 0.88:
				_bottle(Vector3(x, y, back - _random.randf_range(0.12, 0.2)), _random.randf_range(0.2, 0.3), BOTTLE[_random.randi_range(0, BOTTLE.size() - 1)])
			x += _random.randf_range(0.1, 0.17)
	for x: float in [-0.6, 2.45, 5.5]:
		_box(Vector3(x, 1.0, back - 0.32), Vector3(x + 0.1, 2.62, back), DARK_OAK)
	_box(Vector3(-0.66, 2.6, back - 0.4), Vector3(5.66, 2.74, back), DARK_OAK)
	# Booths down the right wall, a table in each.
	for i in 2:
		var at := 2.0 + i * 2.5
		for side: float in [-1.0, 1.0]:
			var seat := at + side * 0.78
			_block(Vector3(-_half + 0.03, 0, seat - 0.26), Vector3(-_half + 1.75, 0.46, seat + 0.26), Color(0.33, 0.11, 0.09))
			var spine := seat + side * 0.26
			_block(Vector3(-_half + 0.03, 0, minf(spine, spine + side * 0.1)), Vector3(-_half + 1.8, 1.3, maxf(spine, spine + side * 0.1)), DARK_OAK)
			_box(Vector3(-_half + 0.1, 0.56, minf(spine - side * 0.07, spine)), Vector3(-_half + 1.7, 1.18, maxf(spine - side * 0.07, spine)), Color(0.38, 0.13, 0.10))
		_block(Vector3(-_half + 0.05, 0.70, at - 0.34), Vector3(-_half + 1.55, 0.75, at + 0.34), OAK)
		_rod(Vector3(-_half + 1.2, 0, at), Vector3(-_half + 1.2, 0.7, at), 0.035, IRON, 8)
		_candle(Vector3(-_half + 0.4, 0.75, at))
		_drum(Vector3(-_half + 1.0, 0.75, at + 0.14), 0.036, 0.13, Color(0.60, 0.36, 0.10), 8, 0.042)
	# Round tables by the window.
	for spot: Vector3 in [Vector3(2.4, 0, 2.6), Vector3(4.7, 0, 4.0)]:
		_drum(spot + Vector3.UP * 0.70, 0.42, 0.04, OAK, 18)
		_rod(spot, spot + Vector3.UP * 0.7, 0.035, IRON, 8)
		_drum(spot, 0.24, 0.03, IRON, 12)
		_wall(spot + Vector3(-0.3, 0, -0.3), spot + Vector3(0.3, 0.74, 0.3))
		_candle(spot + Vector3(0.1, 0.74, 0.05))
		for a: float in [0.4, 2.5, 4.5]:
			_stool(spot + Vector3(cos(a) * 0.75, 0, sin(a) * 0.75))
	# The piano in the corner nobody has tuned since the last one who could play it.
	_piano(Vector3(-4.2, 0, back - 0.02))
	_dartboard(Vector3(-2.72, 1.72, back))
	# What people have left on the walls: a ring buoy, floats in a net, a chart, and pictures of ships.
	_ring_buoy(Vector3(-1.75, 1.95, back - 0.07))
	_net(Vector3(_half - 0.05, 2.75, 1.6), 3.6)
	_box(Vector3(-_half, 1.55, 6.3), Vector3(-_half + 0.03, 2.35, 7.5), DARK_OAK)
	_box(Vector3(-_half + 0.03, 1.6, 6.36), Vector3(-_half + 0.035, 2.3, 7.44), Color(0.78, 0.74, 0.60))
	for i in 9:  # soundings and a coast on the chart
		_box(Vector3(-_half + 0.035, 1.68 + 0.06 * ((i * 4) % 9), 6.45 + i * 0.105), Vector3(-_half + 0.038, 1.70 + 0.06 * ((i * 4) % 9), 6.53 + i * 0.105), TEAL)
	for i in 4:
		var y := 1.7 + 0.12 * (i % 2)
		var at := 5.4 + i * 0.62
		_box(Vector3(_half - 0.035, y, at), Vector3(_half, y + 0.42, at + 0.5), DARK_OAK)
		_box(Vector3(_half - 0.04, y + 0.04, at + 0.04), Vector3(_half - 0.035, y + 0.38, at + 0.46), Color(0.50, 0.58, 0.58))
		_box(Vector3(_half - 0.044, y + 0.14, at + 0.1), Vector3(_half - 0.04, y + 0.2, at + 0.4), IRON)
		_box(Vector3(_half - 0.044, y + 0.2, at + 0.2), Vector3(_half - 0.04, y + 0.28, at + 0.27), RUST)
	_box(Vector3(-0.9, 0.012, 0.45), Vector3(0.9, 0.028, 1.4), Color(0.20, 0.17, 0.12), 11, 63 - 8)
	_block(Vector3(5.55, 0, 7.0), Vector3(_half - 0.03, 1.1, 7.12), DARK_OAK)  # the gate at the end
	for spot: Array in [[-4.9, 2.0], [-4.9, 4.5], [2.4, 2.6], [4.7, 4.0], [0.6, 6.6], [2.4, 6.6], [4.2, 6.6], [2.9, 8.15], [-4.2, 8.6]]:
		_pendant(spot[0], spot[1], 0.95, Color(0.12, 0.26, 0.20), 0.2)


func _bottle(at: Vector3, tall: float, colour: Color) -> void:
	_drum(at, 0.036, tall * 0.62, colour, 8)
	_drum(at + Vector3.UP * tall * 0.62, 0.036, tall * 0.14, colour, 8, 0.013)
	_drum(at + Vector3.UP * tall * 0.76, 0.013, tall * 0.24, colour, 6)
	_drum(at + Vector3.UP * tall * 0.18, 0.0375, tall * 0.26, CREAM, 8)


func _candle(at: Vector3) -> void:
	_drum(at, 0.045, 0.06, Color(0.55, 0.22, 0.10), 10, 0.05)
	_parts.light(_xf, at + Vector3(-0.012, 0.06, -0.012), at + Vector3(0.012, 0.1, 0.012), Color(1.0, 0.62, 0.25), 3.5, 4.5)


func _high_stool(at: Vector3) -> void:
	_drum(at + Vector3(0, 0.74, 0), 0.18, 0.06, Color(0.38, 0.13, 0.10), 14)
	_rod(at, at + Vector3.UP * 0.74, 0.028, BRASS, 8)
	_drum(at, 0.19, 0.03, IRON, 14)
	_wall(at + Vector3(-0.13, 0, -0.13), at + Vector3(0.13, 0.78, 0.13))


## An upright with its back to the wall; at is the middle of that back.
func _piano(at: Vector3) -> void:
	_wall(at + Vector3(-0.78, 0, -0.62), at + Vector3(0.78, 1.28, 0))
	_box(at + Vector3(-0.76, 0.08, -0.34), at + Vector3(0.76, 1.24, 0), Color(0.15, 0.09, 0.06))
	_box(at + Vector3(-0.8, 1.24, -0.38), at + Vector3(0.8, 1.29, 0), Color(0.19, 0.11, 0.07))
	_box(at + Vector3(-0.76, 0.62, -0.62), at + Vector3(0.76, 0.72, -0.34), Color(0.15, 0.09, 0.06))
	_box(at + Vector3(-0.68, 0.72, -0.59), at + Vector3(0.68, 0.735, -0.42), Color(0.90, 0.87, 0.78))
	for i in 35:
		if i % 7 not in [2, 6]:
			_box(at + Vector3(-0.665 + i * 0.0388, 0.735, -0.52), at + Vector3(-0.645 + i * 0.0388, 0.746, -0.42), Color(0.03, 0.03, 0.03))
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(minf(side * 0.76, side * 0.68), 0.0, -0.6), at + Vector3(maxf(side * 0.76, side * 0.68), 0.62, -0.52), Color(0.15, 0.09, 0.06))
	_box(at + Vector3(-0.3, 0.86, -0.38), at + Vector3(0.3, 1.14, -0.36), CREAM)
	_box(at + Vector3(-0.4, 0.44, -1.18), at + Vector3(0.4, 0.5, -0.84), Color(0.33, 0.11, 0.09))
	_wall(at + Vector3(-0.38, 0, -1.16), at + Vector3(0.38, 0.5, -0.86))
	for x: float in [-0.36, 0.32]:
		for z: float in [-1.15, -0.91]:
			_box(at + Vector3(x, 0, z), at + Vector3(x + 0.04, 0.44, z + 0.04), DARK_OAK)
	_lamp_stand(at + Vector3(0.55, 1.29, -0.18))


## A board of twelve on a cork square, with a line on the floor to throw from.
func _dartboard(at: Vector3) -> void:
	_box(at + Vector3(-0.36, -0.36, -0.03), at + Vector3(0.36, 0.36, 0), Color(0.40, 0.27, 0.16))
	var facing := _xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0, -0.03))
	_solid.column(facing, 0.27, 0.27, 0.0, 0.02, 24, paint(Color(0.06, 0.06, 0.055)), true, 4.0)
	for i in 12:
		var a: float = TAU * (i - 0.5) / 12.0
		var b: float = TAU * (i + 0.5) / 12.0
		for band: Array in [[0.03, 0.115, 0], [0.115, 0.138, 1], [0.138, 0.207, 0], [0.207, 0.23, 1]]:
			var tone: Color = ([Color(0.12, 0.20, 0.20), Color(0.80, 0.72, 0.54)] if band[2] == 0 else [Color(0.62, 0.22, 0.12), Color(0.18, 0.42, 0.40)])[i % 2]
			var ring: Array[Vector3] = []
			for spot: Vector2 in [Vector2(a, band[0]), Vector2(b, band[0]), Vector2(b, band[1]), Vector2(a, band[1])]:
				ring.append(_xf * (at + Vector3(-sin(spot.x) * float(spot.y), cos(spot.x) * float(spot.y), -0.052)))
			_solid.quad(ring[0], ring[1], ring[2], ring[3], paint(tone))
			_solid.quad(ring[3], ring[2], ring[1], ring[0], paint(tone))
	_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0, -0.05)), 0.03, 0.03, 0.0, 0.004, 10, paint(BRASS), true, 4.0)
	_box(Vector3(at.x - 0.4, 0.013, at.z - 2.45), Vector3(at.x + 0.4, 0.018, at.z - 2.39), CREAM, 11, 4)


func _ring_buoy(at: Vector3) -> void:
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		_rod(at + Vector3(cos(a), sin(a), 0) * 0.3, at + Vector3(cos(b), sin(b), 0) * 0.3, 0.065, RUST if (i / 2) % 2 else CREAM, 8)


## A net slung along the left wall with glass floats caught in it.
func _net(at: Vector3, long: float) -> void:
	var drop := func(t: float, row: int) -> Vector3:
		return at + Vector3(-0.03 - 0.05 * row, -0.25 * row - 0.3 * sin(t * PI) * (0.4 + 0.3 * row), t * long)
	for row in 4:
		for i in 14:
			_rod(drop.call(i / 14.0, row), drop.call((i + 1) / 14.0, row), 0.006, Color(0.45, 0.40, 0.28), 3)
	for i in 15:
		for row in 3:
			_rod(drop.call(i / 14.0, row), drop.call(clampf((i + (0.5 if row % 2 else -0.5)) / 14.0, 0.0, 1.0), row + 1), 0.005, Color(0.45, 0.40, 0.28), 3)
	for spot: Array in [[0.22, 2, 0.11, Color(0.16, 0.42, 0.36)], [0.45, 3, 0.14, Color(0.14, 0.34, 0.42)], [0.68, 2, 0.1, Color(0.50, 0.36, 0.12)]]:
		var hub: Vector3 = drop.call(spot[0], spot[1])
		var r: float = spot[2]
		for k in 4:
			var low := -cos(PI * k / 4.0)
			var high := -cos(PI * (k + 1) / 4.0)
			_drum(hub + Vector3(-r * 0.5, low * r, 0), sin(PI * k / 4.0) * r, (high - low) * r, spot[3], 12, sin(PI * (k + 1) / 4.0) * r)
