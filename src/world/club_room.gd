class_name ClubRoom
extends LawRooms
## The Basalt Room: dark panels, one round table under one lamp, and at the back the rock the house was built against.
## Room space is that of Interiors.

const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 8.9), Vector2(-4.4, 6.0), Vector2(4.6, 4.2), Vector2(4.8, 11.6), Vector2(-4.8, 11.6)]
const TABLE := Vector3(0.0, 0.0, 8.9)
const BASALT := Color(0.21, 0.22, 0.24)
const BAIZE := Color(0.09, 0.22, 0.21)


func _fit_out() -> void:
	_shell(Color(0.20, 0.17, 0.15))
	var back := _deep - 0.02
	_box(Vector3(-1.1, 0.012, 0.5), Vector3(1.1, 0.026, 5.4), Color(0.22, 0.07, 0.07), 11, 63 - 8)
	_box(Vector3(-2.9, 0.012, 6.1), Vector3(2.9, 0.028, 11.7), Color(0.20, 0.08, 0.08), 11, 63 - 8)
	_box(Vector3(-2.6, 0.028, 6.4), Vector3(2.6, 0.031, 11.4), Color(0.13, 0.17, 0.18), 11, 4)
	_rock(back)
	_table_for_four()
	_bar_counter()
	# Heavy curtains, so that the street sees a light and nothing else.
	for side: float in [-1.0, 1.0]:
		for i in 11:
			var x := side * (1.5 + i * 0.36)
			_box(Vector3(x - 0.17, 0.05, 0.36 + 0.05 * (i % 2)), Vector3(x + 0.19, 1.35, 0.42 + 0.05 * (i % 2)), Color(0.27, 0.07, 0.08).lightened(0.04 * (i % 2)))
		_rod(Vector3(side * 1.3, 1.38, 0.42), Vector3(side * 5.5, 1.38, 0.42), 0.018, BRASS, 6)
	# Two corners to wait in, or to have lost in.
	for spot: Vector3 in [Vector3(4.6, 0, 4.2), Vector3(4.9, 0, 12.0)]:
		_drum(spot, 0.05, 0.6, IRON, 8)
		_drum(spot + Vector3(0, 0.6, 0), 0.38, 0.04, DARK_OAK, 18)
		_candle(spot + Vector3(0.1, 0.64, 0.05))
		_drum(spot + Vector3(-0.12, 0.64, -0.08), 0.035, 0.09, Color(0.42, 0.24, 0.08), 8)
		_armchair(spot + Vector3(1.0, 0, 0.1), 90.0)
		_armchair(spot + Vector3(-0.1, 0, 1.0), 0.0)
	for z: float in [2.2, 5.6, 8.4]:
		_frame(z)
	_letters("The tide decides", Vector3(0.0, 3.1, back - 0.62), 0.26, BRASS, 0.0, 0.0, &"script")
	_pendant(TABLE.x, TABLE.z, 1.35, Color(0.07, 0.20, 0.16), 0.46)
	for at in LAMPS_AT.slice(1):
		_pendant(at.x, at.y, 1.0, Color(0.30, 0.10, 0.06), 0.2)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - (1.4 if at.x == 0.0 else 1.05), at.y)))


## Columns of basalt, six-sided, broken off at different heights. The back wall of the house leans on them.
func _rock(back: float) -> void:
	_wall(Vector3(-_half, 0, back - 0.62), Vector3(_half, 3.0, back))
	var x := -_half + 0.2
	while x < _half:
		for row in 2:
			var tall := _random.randf_range(2.3, 3.75) if row == 0 else _random.randf_range(0.35, 2.4)
			_drum(Vector3(x + row * 0.23, 0, back - 0.12 - row * 0.3), 0.27, minf(tall, _tall - 0.05), BASALT.lightened(_random.randf() * 0.12), 6)
		x += 0.46


func _frame(z: float) -> void:
	_box(Vector3(_half - 0.05, 1.6, z - 0.45), Vector3(_half - 0.01, 2.3, z + 0.45), BRASS.darkened(0.45))
	_box(Vector3(_half - 0.06, 1.67, z - 0.38), Vector3(_half - 0.05, 2.23, z + 0.38), Color(0.12, 0.16, 0.20))
	_box(Vector3(_half - 0.065, 1.67, z - 0.38), Vector3(_half - 0.06, 1.86, z + 0.38), Color(0.24, 0.30, 0.30))


func _table_for_four() -> void:
	var at := TABLE
	_solid_ring(at)
	_drum(at, 0.42, 0.06, DARK_OAK, 16)
	_drum(at + Vector3(0, 0.06, 0), 0.1, 0.64, DARK_OAK, 10)
	_drum(at + Vector3(0, 0.70, 0), 0.92, 0.06, OAK.darkened(0.25), 32)
	_drum(at + Vector3(0, 0.76, 0), 0.80, 0.006, BAIZE, 32)
	for i in 4:
		var a := TAU * i / 4.0
		var way := Vector3(sin(a), 0, -cos(a))
		for k in 3:  # three cards before each chair, and a few marks
			var spot := at + way * 0.55 + Vector3(cos(a), 0, sin(a)) * (k - 1) * 0.11
			_box(spot + Vector3(-0.035, 0.766 + k * 0.001, -0.045), spot + Vector3(0.035, 0.769 + k * 0.001, 0.045), CREAM if i == 0 else TEAL)
		var pile := at + way * 0.66 + Vector3(cos(a), 0, sin(a)) * 0.3
		_drum(pile + Vector3(0, 0.766, 0), 0.03, 0.02 + 0.012 * i, BRASS, 10)
		_chair_at(at + way * 1.15, rad_to_deg(-a) + 180.0)
	_box(at + Vector3(-0.05, 0.766, -0.07), at + Vector3(0.05, 0.80, 0.07), TEAL)
	_box(at + Vector3(0.14, 0.766, -0.06), at + Vector3(0.24, 0.772, 0.07), CREAM)


func _solid_ring(at: Vector3) -> void:
	_wall(at + Vector3(-0.66, 0, -0.66), at + Vector3(0.66, 0.78, 0.66))


## A low chair with arms; at 0 whoever sits in it looks at the street.
func _chair_at(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_box(Vector3(-0.25, 0.38, -0.24), Vector3(0.25, 0.46, 0.24), Color(0.28, 0.09, 0.08))
		_box(Vector3(-0.26, 0.46, 0.2), Vector3(0.26, 0.92, 0.26), Color(0.24, 0.07, 0.07))
		for x: float in [-0.25, 0.2]:
			_box(Vector3(x, 0, -0.23), Vector3(x + 0.05, 0.38, -0.18), DARK_OAK)
			_box(Vector3(x, 0, 0.2), Vector3(x + 0.05, 0.38, 0.25), DARK_OAK))


func _bar_counter() -> void:
	var z := 5.95
	_block(Vector3(-_half + 0.4, 0, z), Vector3(-3.0, 1.02, z + 0.6), DARK_OAK)
	_box(Vector3(-_half + 0.35, 1.02, z - 0.06), Vector3(-2.95, 1.07, z + 0.65), Color(0.10, 0.11, 0.12))
	_rod(Vector3(-_half + 0.5, 0.2, z - 0.12), Vector3(-3.1, 0.2, z - 0.12), 0.022, BRASS, 8)
	for i in 5:
		_box(Vector3(-_half + 0.6 + i * 0.74, 0.12, z - 0.02), Vector3(-_half + 1.24 + i * 0.74, 0.92, z), DARK_OAK.lightened(0.06), 11, 32)
	_shelving(Vector3(-_half + 0.03, 0, 8.9), -90.0, 2.6, 2.4, 0.3, 5, DARK_OAK, func(y: float, x0: float, x1: float, _depth: float) -> void:
		var x := x0 + 0.1
		while x < x1:
			_bottle(Vector3(x, y, -0.16), _random.randf_range(0.2, 0.3), [Color(0.10, 0.22, 0.14), Color(0.34, 0.16, 0.05), Color(0.16, 0.20, 0.30), Color(0.44, 0.38, 0.24)][_random.randi_range(0, 3)])
			x += _random.randf_range(0.1, 0.17))
	_lamp_stand(Vector3(-3.4, 1.07, z + 0.3))
	_box(Vector3(-5.3, 1.07, z + 0.15), Vector3(-4.8, 1.09, z + 0.5), CREAM)  # who was here, in a hand nobody can read
	for i in 4:
		_drum(Vector3(-5.9 + i * 0.13, 1.07, z + 0.3), 0.035, 0.09, GLASSY, 8)
