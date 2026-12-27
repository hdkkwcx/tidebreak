class_name FireRoom
extends LawRooms
## The room of Ashworks Fire House. Room space is that of Interiors. The Bellman in the middle of it is a real one, see FireHouse,
## and stands on the painted bay between 2.6 and 10.6 m from the gate.

const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 6.0), Vector2(-7.4, 4.4), Vector2(7.4, 4.4), Vector2(-7.4, 12.0), Vector2(7.4, 12.6)]
const RED := Color(0.50, 0.11, 0.08)
const YELLOW := Color(0.78, 0.58, 0.14)
const CANVAS := Color(0.62, 0.57, 0.43)
const COAT := Color(0.16, 0.15, 0.14)
const POLE := Vector3(-5.2, 0, 12.0)


func _fit_out() -> void:
	_shell(Color(0.60, 0.60, 0.58))
	var back := _deep - 0.02
	_trusses()
	_bay()
	_watch_desk()
	_coats()
	_hoses(back)
	_pole()
	_mess(back)
	_lockers(back)
	_dressing_box()
	_letters("ASHWORKS FIRE HOUSE", Vector3(0, 4.25, back - 0.03), 0.42, RED, 0.0, 0.0, &"title")
	_letters("aim low", Vector3(0, 3.86, back - 0.03), 0.2, Color(0.36, 0.34, 0.30), 0.0, 0.0, &"script")
	for at in LAMPS_AT:
		_pendant(at.x, at.y, 1.0, RED.darkened(0.25), 0.4)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - 1.05, at.y)))


func _trusses() -> void:
	for i in 4:
		var z := 2.4 + i * 4.1
		_box(Vector3(-_half, _tall - 0.62, z - 0.06), Vector3(_half, _tall - 0.50, z + 0.06), IRON)
		for k in 14:
			var x := -_half + k * _half / 7.0
			var next := x + _half / 7.0
			_rod(Vector3(x, _tall - 0.55, z), Vector3((x + next) * 0.5, _tall - 0.04, z), 0.028, IRON, 4)
			_rod(Vector3((x + next) * 0.5, _tall - 0.04, z), Vector3(next, _tall - 0.55, z), 0.028, IRON, 4)


## Painted lines, stops for the wheels, a tray for what drips, and the pipe that takes the smoke away.
func _bay() -> void:
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 1.95 - 0.06, 0.012, 1.0), Vector3(side * 1.95 + 0.06, 0.018, 11.0), YELLOW, 11, 4)
		for i in 9:
			_box(Vector3(side * 2.3 - 0.2, 0.012, 1.2 + i * 1.12), Vector3(side * 2.3 + 0.2, 0.017, 1.36 + i * 1.12), YELLOW.darkened(0.25), 11, 4)
		_block(Vector3(side * 0.92 - 0.26, 0, 11.05), Vector3(side * 0.92 + 0.26, 0.16, 11.25), YELLOW)
	_box(Vector3(-1.95, 0.012, 10.94), Vector3(1.95, 0.018, 11.06), YELLOW, 11, 4)
	_box(Vector3(-0.4, 0.012, 3.4), Vector3(0.4, 0.028, 5.0), STEEL.darkened(0.4), 11, 63 - 8)
	_rod(Vector3(-1.75, 3.75, 11.6), Vector3(-1.75, _tall, 11.6), 0.09, STEEL, 10)
	_rod(Vector3(-1.75, 3.75, 11.6), Vector3(-1.45, 3.35, 11.0), 0.08, IRON, 10)
	_letters("KEEP CLEAR", Vector3(0, 3.42, _deep - 0.05), 0.2, YELLOW.darkened(0.2), 0.0, 0.0, &"strong")
	# The town in red and green pins: where it burnt, and where it only smelt of toast.
	_box(Vector3(-2.3, 1.15, _deep - 0.08), Vector3(2.3, 3.15, _deep - 0.02), DARK_OAK)
	_box(Vector3(-2.22, 1.23, _deep - 0.09), Vector3(2.22, 3.07, _deep - 0.08), Color(0.66, 0.68, 0.58))
	_box(Vector3(-2.22, 1.23, _deep - 0.095), Vector3(-0.5, 1.95, _deep - 0.09), Color(0.36, 0.50, 0.54))
	for i in 11:
		var y := 1.4 + 0.145 * i
		_box(Vector3(-0.45 + 0.09 * (i % 4), y, _deep - 0.095), Vector3(2.1 - 0.13 * (i % 3), y + 0.02, _deep - 0.09), Color(0.46, 0.44, 0.38))
		_box(Vector3(-2.0 + 0.36 * i, 2.02 + 0.1 * (i % 3), _deep - 0.095), Vector3(-1.98 + 0.36 * i, 3.0, _deep - 0.09), Color(0.46, 0.44, 0.38))
	for i in 34:
		var at := Vector3(_random.randf_range(-1.9, 2.0), _random.randf_range(2.0, 2.95) if i % 3 else _random.randf_range(1.4, 2.6), _deep - 0.1)
		_drum(at, 0.018, 0.03, RED if i % 4 else Color(0.20, 0.45, 0.25), 6)


## Where somebody always sits: the bell, the book, the telephone, and the brass that is polished whether it needs it or not.
func _watch_desk() -> void:
	var z := 6.2
	_wall(Vector3(6.5, 0, z), Vector3(11.3, 1.06, z + 0.62))
	_box(Vector3(6.5, 0, z), Vector3(11.3, 1.0, z + 0.6), RED)
	_box(Vector3(6.42, 1.0, z - 0.08), Vector3(11.38, 1.06, z + 0.66), OAK)
	for i in 5:
		_box(Vector3(6.62 + i * 0.94, 0.12, z - 0.02), Vector3(7.42 + i * 0.94, 0.9, z), RED.lightened(0.05), 11, 32)
	# The bell hangs in a frame of its own at the end of the desk.
	for x: float in [6.86, 7.74]:
		_box(Vector3(x - 0.04, 1.06, z + 0.2), Vector3(x + 0.04, 2.02, z + 0.3), DARK_OAK)
	_box(Vector3(6.8, 1.96, z + 0.17), Vector3(7.8, 2.06, z + 0.33), DARK_OAK)
	var hub := Vector3(7.3, 1.42, z + 0.25)
	_drum(hub, 0.21, 0.05, BRASS, 18, 0.18)
	_drum(hub + Vector3.UP * 0.05, 0.18, 0.18, BRASS, 18, 0.13)
	_drum(hub + Vector3.UP * 0.23, 0.13, 0.08, BRASS, 18, 0.04)
	_rod(hub + Vector3.UP * 0.3, hub + Vector3.UP * 0.54, 0.02, IRON, 6)
	_rod(hub + Vector3.UP * 0.02, hub + Vector3.DOWN * 0.10, 0.012, IRON, 5)
	_rod(hub + Vector3.DOWN * 0.10, hub + Vector3(0.05, -0.34, -0.03), 0.009, CANVAS, 4)
	_drum(hub + Vector3(0.05, -0.36, -0.03), 0.02, 0.05, RED, 6)
	# The log, open at today, a telephone, a lamp and a mug.
	_box(Vector3(9.0, 1.06, z + 0.02), Vector3(9.72, 1.085, z + 0.48), DARK_OAK)
	for x: float in [9.03, 9.38]:
		_box(Vector3(x, 1.085, z + 0.05), Vector3(x + 0.32, 1.10, z + 0.45), CREAM)
		for i in 7:
			_box(Vector3(x + 0.03, 1.10, z + 0.09 + i * 0.05), Vector3(x + 0.28 - 0.03 * (i % 3), 1.102, z + 0.10 + i * 0.05), IRON, 11, 4)
	_box(Vector3(8.3, 1.06, z + 0.16), Vector3(8.56, 1.18, z + 0.4), IRON)
	_rod(Vector3(8.27, 1.23, z + 0.28), Vector3(8.59, 1.23, z + 0.28), 0.028, IRON, 7)
	_drum(Vector3(10.2, 1.06, z + 0.2), 0.04, 0.09, CREAM, 10)
	_rod(Vector3(10.85, 1.06, z + 0.3), Vector3(10.85, 1.46, z + 0.3), 0.016, BRASS, 6)
	_glow_drum(Vector3(10.85, 1.46, z + 0.3), 0.13, 0.13, Color(1.0, 0.76, 0.48), 1.0, 1.8, 0.07)
	# Behind it a low screen with last year's logs, and a clock that is right.
	_block(Vector3(6.5, 0, 8.55), Vector3(11.8, 2.3, 8.67), Color(0.70, 0.68, 0.61))
	_box(Vector3(6.45, 2.3, 8.51), Vector3(11.85, 2.37, 8.71), RED)
	_shelving(Vector3(10.4, 0, 8.53), 0.0, 2.5, 2.0, 0.3, 5, OAK, _cartons([RED, CREAM, TEAL, DARK_OAK], 0.27))
	_round(Vector3(7.6, 1.85, 8.53), 0.24, BRASS, 0.03)
	_round(Vector3(7.6, 1.85, 8.51), 0.21, CREAM, 0.02)
	_hands(Vector3(7.6, 1.85, 8.48), 0.17, 4.2)
	_letters("4 minutes", Vector3(7.6, 1.42, 8.53), 0.13, RED, 0.0, 0.0, &"script")
	_brass()


## Nozzles, couplings and one helmet in a row on the left wall.
func _brass() -> void:
	var x := _half
	_box(Vector3(x - 0.05, 1.0, 1.7), Vector3(x, 2.5, 4.7), DARK_OAK)
	for y: float in [1.22, 1.9]:
		_box(Vector3(x - 0.26, y - 0.04, 1.75), Vector3(x - 0.02, y, 4.65), OAK)
	for i in 6:
		var at := Vector3(x - 0.15, 1.22, 2.0 + i * 0.46)
		_drum(at, 0.055, 0.05, BRASS, 12)
		_drum(at + Vector3.UP * 0.05, 0.045, 0.34 + 0.05 * (i % 3), BRASS.lightened(0.08), 12, 0.022)
		_drum(at + Vector3.UP * (0.39 + 0.05 * (i % 3)), 0.028, 0.03, BRASS, 10)
	for i in 5:
		var at := Vector3(x - 0.15, 1.9, 2.05 + i * 0.32)
		_drum(at, 0.075, 0.07, BRASS, 14)
		_drum(at + Vector3.UP * 0.07, 0.06, 0.03, IRON, 12)
	var helmet := Vector3(x - 0.16, 1.9, 4.2)
	_drum(helmet, 0.17, 0.015, BRASS, 18)
	_drum(helmet + Vector3.UP * 0.015, 0.125, 0.08, BRASS, 18, 0.115)
	_drum(helmet + Vector3.UP * 0.095, 0.115, 0.06, BRASS, 18, 0.04)
	_box(helmet + Vector3(-0.02, 0.05, -0.012), helmet + Vector3(0.02, 0.2, 0.012), BRASS.lightened(0.1))
	_box(Vector3(x - 0.7, 0, 5.2), Vector3(x - 0.1, 0.42, 5.75), Color(0.30, 0.24, 0.16))  # rags and polish
	_wall(Vector3(x - 0.7, 0, 5.2), Vector3(x - 0.1, 0.42, 5.75))
	for i in 4:
		_box(Vector3(x - 0.64 + i * 0.13, 0.42, 5.28), Vector3(x - 0.53 + i * 0.13, 0.47 + 0.03 * (i % 2), 5.62), [CREAM, RUST, CANVAS, TEAL][i])


## Coats on hooks along the right wall, each with its boots under it, in the trousers, ready to be stepped into.
func _coats() -> void:
	var x := -_half
	_box(Vector3(x, 1.86, 1.6), Vector3(x + 0.05, 2.02, 8.6), OAK)
	_box(Vector3(x, 2.22, 1.6), Vector3(x + 0.34, 2.26, 8.6), OAK)
	for i in 6:
		var z := 2.1 + i * 1.2
		_rod(Vector3(x + 0.05, 1.94, z), Vector3(x + 0.17, 1.98, z), 0.012, BRASS, 5)
		if i != 4:  # that one is out
			var coat := COAT.lightened(0.03 * (i % 3))
			_box(Vector3(x + 0.06, 1.05, z - 0.25), Vector3(x + 0.24, 1.88, z + 0.25), coat)
			_box(Vector3(x + 0.08, 0.98, z - 0.29), Vector3(x + 0.26, 1.10, z + 0.29), coat)
			for side: float in [-1.0, 1.0]:
				_box(Vector3(x + 0.08, 1.18, z + side * 0.31 - 0.06), Vector3(x + 0.20, 1.82, z + side * 0.31 + 0.06), coat.darkened(0.1))
			for y: float in [1.16, 1.62]:
				_box(Vector3(x + 0.055, y, z - 0.256), Vector3(x + 0.247, y + 0.06, z + 0.256), YELLOW)
			for side: float in [-0.12, 0.12]:
				_box(Vector3(x + 0.12, 0, z + side - 0.06), Vector3(x + 0.40, 0.09, z + side + 0.06), Color(0.05, 0.05, 0.05))
				_drum(Vector3(x + 0.20, 0.09, z + side), 0.07, 0.26, Color(0.06, 0.06, 0.06), 9)
				_drum(Vector3(x + 0.20, 0.33, z + side), 0.095, 0.14, COAT.lightened(0.08), 9)
		_drum(Vector3(x + 0.17, 2.26, z), 0.155, 0.02, RED if i else BRASS, 16)
		_drum(Vector3(x + 0.17, 2.28, z), 0.115, 0.12, RED if i else BRASS, 16, 0.05)
		_box(Vector3(x + 0.05, 2.06, z - 0.16), Vector3(x + 0.056, 2.17, z + 0.16), CREAM)
	_wall(Vector3(x, 0, 1.7), Vector3(x + 0.36, 1.9, 8.5))
	_long_bench(Vector3(-11.2, 0, 3.4), 2.6)
	# Two extinguishers, and a bucket of sand with one cigarette end in it.
	for z: float in [9.1, 9.42]:
		_drum(Vector3(x + 0.18, 0.5, z), 0.09, 0.5, RED, 12)
		_drum(Vector3(x + 0.18, 1.0, z), 0.09, 0.07, RED, 12, 0.03)
		_rod(Vector3(x + 0.18, 1.06, z), Vector3(x + 0.30, 0.86, z), 0.012, IRON, 4)
	_drum(Vector3(x + 0.25, 0, 9.9), 0.13, 0.28, RED, 12, 0.16)
	_drum(Vector3(x + 0.25, 0.25, 9.9), 0.15, 0.02, Color(0.62, 0.52, 0.36), 12)


## Rolled hoses on a rack, and wet ones hung up over their pulleys.
func _hoses(back: float) -> void:
	var at := Vector3(-10.6, 0, 7.4)
	_wall(at + Vector3(-1.5, 0, -0.35), at + Vector3(1.5, 1.7, 0.35))
	for x: float in [-1.5, 0.0, 1.5]:
		for z: float in [-0.3, 0.3]:
			_box(at + Vector3(x - 0.03, 0, z - 0.03), at + Vector3(x + 0.03, 1.72, z + 0.03), RED.darkened(0.2))
	for y: float in [0.18, 0.72, 1.26]:
		for z: float in [-0.3, 0.3]:
			_rod(at + Vector3(-1.5, y, z), at + Vector3(1.5, y, z), 0.02, STEEL, 5)
		for i in 9:
			if (i + int(y * 10.0)) % 7 == 3:
				continue  # that one is on the engine
			_roll(at + Vector3(-1.32 + i * 0.33, y + 0.24, 0), 0.23, CANVAS if i % 3 else RUST.lerp(CANVAS, 0.4))
	# The drying tower, or what the money ran to: a beam with pulleys.
	_box(Vector3(-5.95, 4.0, back - 0.75), Vector3(-4.05, 4.12, back - 0.6), DARK_OAK)
	for i in 5:
		var x := -5.8 + i * 0.38
		var low := 0.5 + 0.35 * (i * 2 % 3)
		_box(Vector3(x - 0.045, low, back - 0.72), Vector3(x + 0.045, 4.06, back - 0.70), CANVAS.darkened(0.05 * i))
		_box(Vector3(x - 0.045, low + 0.4, back - 0.64), Vector3(x + 0.045, 4.06, back - 0.62), CANVAS.darkened(0.05 * i))
		_drum(Vector3(x, low - 0.1, back - 0.71), 0.04, 0.1, BRASS, 8)
	_box(Vector3(-6.0, 0.012, back - 1.0), Vector3(-4.0, 0.022, back - 0.4), Color(0.20, 0.21, 0.21), 11, 4)


## A hose in its roll, standing on edge and seen from the front as a disc.
func _roll(at: Vector3, radius: float, colour: Color) -> void:
	var lie := _xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), at)
	_solid.column(lie, radius, radius, -0.05, 0.05, 14, paint(colour), true, 4.0)
	_solid.column(lie, radius * 0.7, radius * 0.7, -0.054, 0.054, 12, paint(colour.darkened(0.22)), true, 4.0)
	_solid.column(lie, radius * 0.25, radius * 0.25, -0.058, 0.058, 10, paint(BRASS), true, 4.0)


## Polished above, dull at the height of a hand: nobody uses it.
func _pole() -> void:
	_rod(POLE, POLE + Vector3.UP * _tall, 0.045, BRASS, 12)
	_rod(POLE + Vector3.UP * 0.9, POLE + Vector3.UP * 1.9, 0.047, BRASS.darkened(0.4), 12)
	_wall(POLE + Vector3(-0.08, 0, -0.08), POLE + Vector3(0.08, _tall, 0.08))
	_drum(POLE, 0.75, 0.09, Color(0.17, 0.27, 0.31), 20, 0.70)
	_solid.column(Transform3D(_xf.basis, _xf * (POLE + Vector3.UP * (_tall - 0.05))), 0.72, 0.72, 0.0, 0.05, 20, paint(Color(0.03, 0.03, 0.03)), true, 4.0)
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		_rod(POLE + Vector3(cos(a) * 0.74, _tall - 0.06, sin(a) * 0.74), POLE + Vector3(cos(b) * 0.74, _tall - 0.06, sin(b) * 0.74), 0.035, OAK, 5)
	# The card on its string.
	_rod(POLE + Vector3(0, 1.75, -0.05), POLE + Vector3(-0.13, 1.6, -0.06), 0.004, CREAM, 3)
	_rod(POLE + Vector3(0, 1.75, -0.05), POLE + Vector3(0.13, 1.6, -0.06), 0.004, CREAM, 3)
	_box(POLE + Vector3(-0.2, 1.36, -0.07), POLE + Vector3(0.2, 1.6, -0.06), CREAM)
	_letters("DO NOT", POLE + Vector3(0, 1.48, -0.075), 0.085, RED, 0.0, 0.0, &"strong")


## The long table, laid for one more than there are, and a stove with a kettle that is always about to boil.
func _mess(back: float) -> void:
	_box(Vector3(5.0, 0.012, 11.0), Vector3(12.4, 0.02, 15.0), Color(0.24, 0.13, 0.11), 11, 4)
	_block(Vector3(5.6, 0.70, 12.55), Vector3(11.4, 0.78, 13.45), OAK)
	for x: float in [5.8, 11.05]:
		_block(Vector3(x, 0, 12.7), Vector3(x + 0.15, 0.7, 13.3), DARK_OAK)
	for z: float in [11.78, 13.95]:
		_block(Vector3(5.8, 0.40, z), Vector3(11.2, 0.45, z + 0.3), PINE)
		for x: float in [6.0, 8.45, 10.9]:
			_box(Vector3(x, 0, z + 0.04), Vector3(x + 0.1, 0.4, z + 0.26), DARK_OAK)
	for i in 6:
		var at := Vector3(6.3 + (i % 3) * 2.0, 0.78, 12.78 if i < 3 else 13.22)
		_drum(at, 0.12, 0.012, CREAM, 14)
		_drum(at + Vector3(0.2, 0, 0.02), 0.038, 0.085, [RED, TEAL, CREAM][i % 3], 9)
	# A hand of cards, face down and in a hurry.
	for i in 5:
		_box(Vector3(7.3 + 0.07 * i, 0.782 + 0.001 * i, 12.95 + 0.03 * (i % 2)), Vector3(7.36 + 0.07 * i, 0.784 + 0.001 * i, 13.04 + 0.03 * (i % 2)), [RED, CREAM][int(i == 2)], 11, 4)
	_drum(Vector3(9.0, 0.78, 13.0), 0.10, 0.16, STEEL, 12, 0.07)
	# Kitchen along the back wall.
	_block(Vector3(6.2, 0, back - 0.62), Vector3(9.4, 0.9, back), TEAL)
	_box(Vector3(6.15, 0.9, back - 0.66), Vector3(9.45, 0.95, back), OAK)
	for i in 4:
		_box(Vector3(6.28 + i * 0.79, 0.1, back - 0.64), Vector3(6.97 + i * 0.79, 0.82, back - 0.62), TEAL.lightened(0.05), 11, 32)
	_box(Vector3(7.0, 0.95, back - 0.5), Vector3(7.7, 0.96, back - 0.14), STEEL)
	_rod(Vector3(7.35, 0.95, back - 0.08), Vector3(7.35, 1.25, back - 0.2), 0.014, STEEL, 5)
	_block(Vector3(9.6, 0, back - 0.7), Vector3(10.6, 0.95, back), IRON)
	_parts.light(_xf, Vector3(9.75, 0.3, back - 0.71), Vector3(10.1, 0.34, back - 0.70), Color(1.0, 0.42, 0.12), 2.0, 2.6, 32)
	_drum(Vector3(9.88, 0.95, back - 0.36), 0.13, 0.15, RED, 14, 0.08)
	_rod(Vector3(9.78, 1.04, back - 0.36), Vector3(9.70, 1.13, back - 0.36), 0.018, RED, 5)
	_drum(Vector3(10.32, 0.95, back - 0.36), 0.17, 0.2, STEEL, 14)
	_box(Vector3(6.2, 1.6, back - 0.28), Vector3(9.4, 1.64, back), OAK)
	for i in 8:
		_drum(Vector3(6.4 + i * 0.38, 1.64, back - 0.15), 0.07, 0.16 + 0.04 * (i % 3), [CREAM, RED, TEAL, BRASS][i % 4], 10)
	_letters("Whoever finishes the jam", Vector3(7.8, 2.12, back - 0.03), 0.12, IRON, 0.0, 0.0, &"script")
	_letters("washes the hose", Vector3(7.8, 1.92, back - 0.03), 0.12, IRON, 0.0, 0.0, &"script")
	_poster(Vector3(11.4, 1.3, back - 0.005), Vector3(12.3, 2.55, back), 3)


func _lockers(back: float) -> void:
	_wall(Vector3(-13.2, 0, back - 0.5), Vector3(-6.2, 2.0, back))
	for i in 10:
		var x := -13.2 + i * 0.7
		_box(Vector3(x, 0, back - 0.48), Vector3(x + 0.68, 2.0, back), RED.darkened(0.1))
		_box(Vector3(x + 0.03, 0.08, back - 0.5), Vector3(x + 0.65, 1.96, back - 0.48), RED if i != 5 else RED.lightened(0.07))
		for k in 3:
			_box(Vector3(x + 0.18, 1.62 + k * 0.07, back - 0.505), Vector3(x + 0.5, 1.64 + k * 0.07, back - 0.5), IRON, 11, 32)
		_box(Vector3(x + 0.08, 0.98, back - 0.53), Vector3(x + 0.11, 1.14, back - 0.5), BRASS)
		_box(Vector3(x + 0.18, 1.36, back - 0.506), Vector3(x + 0.5, 1.46, back - 0.5), CREAM, 11, 32)
	# On top: a football, a suitcase, and a cake tin that rattles.
	_drum(Vector3(-12.4, 2.0, back - 0.25), 0.12, 0.2, OAK, 12, 0.09)
	_box(Vector3(-10.9, 2.0, back - 0.4), Vector3(-10.2, 2.24, back - 0.08), Color(0.36, 0.22, 0.14))
	_drum(Vector3(-8.1, 2.0, back - 0.25), 0.16, 0.12, TEAL, 14)
	# A ladder on its brackets, over their heads.
	for y: float in [2.75, 3.1]:
		_box(Vector3(-13.4, y, back - 0.2), Vector3(-6.0, y + 0.06, back - 0.12), PINE)
	for i in 19:
		_rod(Vector3(-13.2 + i * 0.39, 2.78, back - 0.16), Vector3(-13.2 + i * 0.39, 3.13, back - 0.16), 0.016, PINE, 5)
	_long_bench(Vector3(-12.0, 0, 13.6), 2.4)


## A white box on the left wall, with a chair before it for whoever says that it is nothing.
func _dressing_box() -> void:
	var x := _half
	_box(Vector3(x - 0.22, 1.25, 9.35), Vector3(x, 1.95, 10.05), WHITE)
	_box(Vector3(x - 0.226, 1.52, 9.64), Vector3(x - 0.22, 1.68, 9.76), Color(0.20, 0.45, 0.25))
	_box(Vector3(x - 0.226, 1.57, 9.59), Vector3(x - 0.22, 1.63, 9.81), Color(0.20, 0.45, 0.25))
	_box(Vector3(x - 0.42, 0.86, 9.2), Vector3(x, 0.9, 10.2), PINE)
	for z: float in [9.36, 9.54, 9.9]:
		_drum(Vector3(x - 0.2, 0.9, z), 0.045, 0.14, [Color(0.36, 0.20, 0.10), CREAM, TEAL][int(z * 10.0) % 3], 9)
	_wall(Vector3(x - 0.42, 0, 9.2), Vector3(x, 0.9, 10.2))
	_seat_block(Vector3(x - 0.55, 0, 11.0))


func _seat_block(at: Vector3) -> void:
	_box(at + Vector3(-0.22, 0.42, -0.22), at + Vector3(0.22, 0.47, 0.22), PINE)
	_box(at + Vector3(0.18, 0.47, -0.22), at + Vector3(0.22, 0.95, 0.22), PINE)
	for x: float in [-0.2, 0.16]:
		for z: float in [-0.2, 0.16]:
			_box(at + Vector3(x, 0, z), at + Vector3(x + 0.04, 0.42, z + 0.04), DARK_OAK)
	_wall(at + Vector3(-0.22, 0, -0.22), at + Vector3(0.22, 0.6, 0.22))
