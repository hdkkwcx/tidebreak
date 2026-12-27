class_name DealerRoom
extends LawRooms
## The room of Copperline Motors. Room space is that of Interiors. The cars belong to CarDealer, which sells them.

const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 8.6), Vector2(-6.6, 3.6), Vector2(6.2, 3.8), Vector2(-7.4, 11.4), Vector2(7.4, 11.8)]
const SOFA := Vector3(9.45, 0, 6.0)
const KEYS := Vector3(3.9, 1.7, 16.9)
const DISC := Vector3(0.0, 0, 9.6)  # the raised round floor for the dearest
const COPPER := Color(0.72, 0.38, 0.20)


func _fit_out() -> void:
	_shell(Color(0.86, 0.85, 0.80))
	var back := _deep - 0.02
	_copper_line(back)
	_disc()
	_desk(back)
	_key_board()
	_corner_to_wait_in()
	_side_wall(back)
	_letters("COPPERLINE", Vector3(-1.6, 3.62, back - 0.05), 0.62, COPPER, 0.0, 0.0, &"title")
	_letters("cars with their faults told", Vector3(-1.6, 3.2, back - 0.05), 0.2, TEAL, 0.0, 0.0, &"script")
	for at in LAMPS_AT:
		_pendant(at.x, at.y, 1.1, COPPER, 0.4)
	for x: float in [-10.6, -3.2, 3.2, 10.6]:  # strips over the window, which light the paint and not the floor
		_parts.light(_xf, Vector3(x - 1.1, _tall - 0.12, 1.5), Vector3(x + 1.1, _tall - 0.06, 1.62), Color(1.0, 0.95, 0.86), 1.4, 2.6, 63)
		_box(Vector3(x - 1.16, _tall - 0.07, 1.44), Vector3(x + 1.16, _tall, 1.68), IRON)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - 1.15, at.y)))


## The house's mark: one line of copper that runs round the walls, down, and over the floor to the desk.
func _copper_line(back: float) -> void:
	for x: float in [-_half + 0.03, _half - 0.03]:
		_box(Vector3(x - 0.02, 2.62, 0.5), Vector3(x + 0.02, 2.72, back), COPPER)
	_box(Vector3(-_half, 2.62, back - 0.04), Vector3(_half, 2.72, back), COPPER)
	_box(Vector3(1.9, 0.0, back - 0.04), Vector3(2.0, 2.66, back), COPPER)
	_box(Vector3(1.9, 0.011, 14.6), Vector3(2.0, 0.016, back), COPPER, 11, 4)
	_box(Vector3(1.9, 0.011, 14.55), Vector3(4.6, 0.016, 14.65), COPPER, 11, 4)
	_box(Vector3(4.55, 0.011, 11.9), Vector3(4.65, 0.016, 14.65), COPPER, 11, 4)
	_box(Vector3(4.55, 0.011, 11.85), Vector3(7.4, 0.016, 11.95), COPPER, 11, 4)


func _disc() -> void:
	_drum(DISC, 3.1, 0.08, Color(0.20, 0.22, 0.22), 40)
	_drum(DISC + Vector3(0, 0.078, 0), 3.02, 0.004, Color(0.33, 0.35, 0.35), 40)
	for i in 40:  # a copper rim, piece by piece
		_turned(DISC, i * 9.0, func() -> void: _box(Vector3(-0.245, 0.02, -3.13), Vector3(0.245, 0.075, -3.09), COPPER, 11, 32))
	for i in 4:
		_turned(DISC, i * 22.5, func() -> void: _wall(Vector3(-2.18, 0, -2.18), Vector3(2.18, 0.08, 2.18)))


func _desk(back: float) -> void:
	var x: float = _spec.counter[0]
	var z: float = _spec.counter[1] + 0.8
	_wall(Vector3(x - 1.9, 0, z), Vector3(x + 1.9, 1.02, z + 0.75))
	_box(Vector3(x - 1.9, 0, z + 0.06), Vector3(x + 1.9, 0.94, z + 0.7), OAK)
	for i in 6:
		_box(Vector3(x - 1.84 + i * 0.62, 0.1, z + 0.035), Vector3(x - 1.28 + i * 0.62, 0.86, z + 0.06), OAK.darkened(0.14), 11, 32)
	_box(Vector3(x - 1.96, 0.94, z), Vector3(x + 1.96, 1.0, z + 0.76), DARK_OAK)
	_box(Vector3(x - 1.96, 0.9, z - 0.005), Vector3(x + 1.96, 0.94, z + 0.02), COPPER)
	# Two books: the thin one has the prices, the thick one the faults.
	_book(Vector3(x - 1.5, 1.0, z + 0.2), 1)
	for i in 4:
		_book(Vector3(x + 1.0 + 0.015 * i, 1.0 + i * 0.047, z + 0.22), 0)
	_letters("PRICES", Vector3(x - 1.37, 1.02, z + 0.165), 0.04, CREAM, 0.0, 0.0, &"strong")
	_letters("FAULTS", Vector3(x + 1.14, 1.07, z + 0.165), 0.06, CREAM, 0.0, 0.0, &"strong")
	_box(Vector3(x - 0.5, 1.0, z + 0.2), Vector3(x + 0.1, 1.006, z + 0.6), CREAM)
	_rod(Vector3(x + 0.2, 1.012, z + 0.3), Vector3(x + 0.34, 1.012, z + 0.45), 0.007, RUST, 5)
	_lamp_stand(Vector3(x - 0.85, 1.0, z + 0.5))
	_drum(Vector3(x + 0.6, 1.0, z + 0.3), 0.055, 0.04, BRASS, 12, 0.03)  # a bell nobody needs to ring
	# Behind her: files, and a photograph of a pick-up.
	_shelving(Vector3(x + 0.9, 0, back), 0.0, 3.4, 2.3, 0.4, 5, OAK, _files)
	_painting(Vector3(x - 1.9, 1.95, back - 0.02), 0.9, 0.66)
	_letters("not for sale", Vector3(x - 1.9, 1.53, back - 0.03), 0.07, DARK_OAK, 0.0, 0.0, &"script")


## Hooks in rows, a key on most of them, and a label on each.
func _key_board() -> void:
	var z := KEYS.z
	_box(Vector3(KEYS.x - 0.75, 1.05, z - 0.05), Vector3(KEYS.x + 0.75, 2.35, z), DARK_OAK)
	_box(Vector3(KEYS.x - 0.69, 1.11, z - 0.06), Vector3(KEYS.x + 0.69, 2.29, z - 0.05), Color(0.30, 0.36, 0.33))
	for row in 4:
		for i in 6:
			var at := Vector3(KEYS.x - 0.56 + i * 0.225, 2.14 - row * 0.27, z - 0.06)
			_rod(at, at + Vector3(0, 0, -0.04), 0.006, BRASS, 5)
			_box(at + Vector3(-0.055, 0.03, -0.006), at + Vector3(0.055, 0.075, 0), CREAM)
			if (i * 3 + row * 5) % 7 < 5:
				_rod(at + Vector3(0, -0.01, -0.03), at + Vector3(0, -0.11, -0.03), 0.007, STEEL, 5)
				_box(at + Vector3(-0.025, -0.055, -0.034), at + Vector3(0.025, -0.005, -0.028), [COPPER, TEAL, RUST][(i + row) % 3])
	_letters("KEYS", Vector3(KEYS.x, 2.41, z - 0.03), 0.12, CREAM.darkened(0.5), 0.0, 0.0, &"strong")


## The sofa, still in its film, and papers from last spring.
func _corner_to_wait_in() -> void:
	var hide := Color(0.52, 0.26, 0.15)
	_wall(SOFA + Vector3(-1.25, 0, -0.3), SOFA + Vector3(1.25, 0.42, 0.5))
	_wall(SOFA + Vector3(-1.25, 0.42, 0.25), SOFA + Vector3(1.25, 0.86, 0.5))
	_box(SOFA + Vector3(-1.25, 0.08, -0.38), SOFA + Vector3(1.25, 0.30, 0.5), hide.darkened(0.15))
	for i in 3:
		_box(SOFA + Vector3(-1.04 + i * 0.70, 0.30, -0.40), SOFA + Vector3(-0.36 + i * 0.70, 0.43, 0.28), hide)
		_box(SOFA + Vector3(-1.04 + i * 0.70, 0.43, 0.24), SOFA + Vector3(-0.36 + i * 0.70, 0.86, 0.46), hide.lightened(0.04))
	for x: float in [-1.25, 1.05]:
		_box(SOFA + Vector3(x, 0.08, -0.38), SOFA + Vector3(x + 0.2, 0.62, 0.5), hide)
	for x: float in [-1.15, 1.07]:
		_box(SOFA + Vector3(x, 0, -0.3), SOFA + Vector3(x + 0.08, 0.08, 0.42), DARK_OAK)
	_parts.clear.box(_xf, SOFA + Vector3(-1.27, 0.07, -0.41), SOFA + Vector3(1.27, 0.44, -0.40), GLASSY, 32)
	var table := SOFA + Vector3(0.1, 0, -1.95)
	_wall(table + Vector3(-0.6, 0, -0.32), table + Vector3(0.6, 0.42, 0.32))
	_box(table + Vector3(-0.6, 0.38, -0.32), table + Vector3(0.6, 0.42, 0.32), OAK)
	for x: float in [-0.54, 0.48]:
		for z: float in [-0.27, 0.21]:
			_box(table + Vector3(x, 0, z), table + Vector3(x + 0.06, 0.38, z + 0.06), DARK_OAK)
	for i in 3:
		_box(table + Vector3(-0.4 + i * 0.07, 0.42 + i * 0.012, -0.16 + i * 0.03), table + Vector3(-0.1 + i * 0.07, 0.432 + i * 0.012, 0.2 + i * 0.03), [CREAM, TEAL, RUST][i])
	_drum(table + Vector3(0.36, 0.42, 0.05), 0.09, 0.05, TILE, 14, 0.11)
	_box(SOFA + Vector3(-1.5, 0.011, -2.7), SOFA + Vector3(1.6, 0.022, 0.6), Color(0.24, 0.32, 0.32), 11, 4)
	_plant(Vector3(_half - 0.55, 0, 7.6))
	_plant(Vector3(_half - 0.55, 0, 1.1))
	_plant(Vector3(-_half + 0.6, 0, 7.4))


## Left of the way in: what she says about cars, hung on the wall.
func _side_wall(back: float) -> void:
	# The floor of her first car, with the hole through which she saw the island go by.
	var x := -_half + 0.03
	var frame := Vector3(x, 1.75, 10.6)
	_box(frame + Vector3(0, -0.72, -1.15), frame + Vector3(0.05, 0.72, 1.15), DARK_OAK)
	for part: Array in [[-1.05, -0.62, 1.05, -0.18], [-1.05, 0.22, 1.05, 0.62], [-1.05, -0.18, -0.22, 0.22], [0.30, -0.18, 1.05, 0.22]]:
		_box(frame + Vector3(0.05, part[1], part[0]), frame + Vector3(0.075, part[3], part[2]), Color(0.36, 0.42, 0.34))
	for i in 9:  # its ragged edge
		var a := TAU * i / 9.0
		_box(frame + Vector3(0.052, sin(a) * 0.19 - 0.05, cos(a) * 0.26 - 0.02), frame + Vector3(0.082, sin(a) * 0.19 + 0.05, cos(a) * 0.26 + 0.09), RUST.darkened(0.1 * (i % 3)))
	_letters("MY FIRST. THE VIEW WAS EXTRA.", frame + Vector3(0.09, -0.86, 0), 0.1, COPPER, 0.0, -90.0, &"strong")
	for i in 4:
		_side_view(-_half + 0.03, 1.9 + i * 1.75, i)
		_side_view(_half - 0.03, 9.2 + i * 1.75, i + 4)
	# An engine on its stand, opened up for anybody who asks, and tyres to kick instead of those on the cars.
	_engine(Vector3(-8.8, 0, 14.2))
	_letters("ASK ME ANYTHING", Vector3(-8.8, 1.35, 14.7), 0.1, TEAL, 0.0, 0.0, &"strong")
	_rod(Vector3(-9.35, 0, 14.75), Vector3(-9.35, 1.5, 14.75), 0.014, BRASS, 6)
	_rod(Vector3(-8.25, 0, 14.75), Vector3(-8.25, 1.5, 14.75), 0.014, BRASS, 6)
	_box(Vector3(-9.36, 1.26, 14.73), Vector3(-8.24, 1.5, 14.77), CREAM)
	for i in 4:
		_tyre(Vector3(-10.6 + 0.02 * (i % 2), i * 0.215, 12.6))
	_wall(Vector3(-10.95, 0, 12.25), Vector3(-10.25, 0.86, 12.95))
	_letters("KICK THESE", Vector3(-_half + 0.05, 1.12, 12.6), 0.13, RUST, 0.0, -90.0, &"strong")
	# Tins and a coffee pot on a low cupboard along the back.
	_block(Vector3(-6.6, 0, back - 0.5), Vector3(-3.0, 0.92, back), TEAL)
	_box(Vector3(-6.66, 0.92, back - 0.55), Vector3(-2.94, 0.97, back), OAK)
	for i in 5:
		_box(Vector3(-6.54 + i * 0.71, 0.08, back - 0.52), Vector3(-5.9 + i * 0.71, 0.86, back - 0.5), TEAL.lightened(0.07))
		_rod(Vector3(-6.02 + i * 0.71, 0.44, back - 0.54), Vector3(-6.02 + i * 0.71, 0.56, back - 0.54), 0.01, COPPER, 5)
	_drum(Vector3(-6.1, 0.97, back - 0.28), 0.1, 0.24, STEEL, 14, 0.075)
	_rod(Vector3(-5.98, 1.02, back - 0.28), Vector3(-5.9, 1.16, back - 0.28), 0.012, STEEL, 5)
	for i in 4:
		_drum(Vector3(-5.6 + i * 0.17, 0.97, back - 0.3 + 0.05 * (i % 2)), 0.042, 0.09, [CREAM, COPPER, TILE, RUST][i], 10, 0.048)
	for i in 6:
		_drum(Vector3(-4.6 + i * 0.26, 0.97, back - 0.25), 0.085, 0.2 + 0.05 * (i % 3), [RUST, CREAM, TEAL.lightened(0.2)][i % 3], 12)
	_poster(Vector3(-6.4, 1.35, back - 0.03), Vector3(-5.4, 2.5, back - 0.03), 2)
	_poster(Vector3(-4.6, 1.35, back - 0.03), Vector3(-3.6, 2.5, back - 0.03), 4)
	_round(Vector3(-0.3, 2.0, back - 0.03), 0.34, COPPER, 0.04)
	_round(Vector3(-0.3, 2.0, back - 0.07), 0.29, CREAM, 0.01)
	_hands(Vector3(-0.3, 2.0, back - 0.09), 0.24, 9.0)
	_letters("DAYS WITHOUT A COMPLAINT: 1", Vector3(-0.3, 1.42, back - 0.03), 0.12, RUST, 0.0, 0.0, &"strong")


## A kind of car from the side, cut out of sheet metal and hung up: one of every kind she has sold.
func _side_view(x: float, z: float, number: int) -> void:
	var into := -signf(x)
	var y := 1.62
	var sheet: Color = [TEAL, RUST, COPPER, Color(0.24, 0.30, 0.42), BRASS, Color(0.36, 0.44, 0.34), TEAL.lightened(0.15), RUST.darkened(0.2)][number % 8]
	var long: float = [0.62, 0.56, 0.68, 0.70, 0.60, 0.70, 0.66, 0.58][number % 8]
	var cabin: Array = [[-0.18, 0.46, 0.20], [-0.30, 0.50, 0.24], [-0.05, 0.30, 0.14], [-0.34, 0.0, 0.26], [-0.60, 0.40, 0.36], [0.0, 0.40, 0.12], [-0.36, 0.62, 0.20], [-0.2, 0.36, 0.22]][number % 8]
	var plate := func(low: Vector3, high: Vector3, thick: float, colour: Color) -> void:
		_box(Vector3(minf(x, x + into * thick), low.y, low.z), Vector3(maxf(x, x + into * thick), high.y, high.z), colour)
	var from: float = z + cabin[0] * long * 1.4
	var to: float = z + cabin[1] * long * 1.4
	plate.call(Vector3(0, y - 0.13, z - long), Vector3(0, y + 0.08, z + long), 0.03, sheet)
	plate.call(Vector3(0, y + 0.08, from), Vector3(0, y + 0.08 + cabin[2], to), 0.03, sheet)
	plate.call(Vector3(0, y + 0.10, from + 0.05), Vector3(0, y + 0.05 + cabin[2], to - 0.05), 0.034, CREAM)
	var wheel := Basis(Vector3.BACK, -into * PI * 0.5)
	for side: float in [-0.62, 0.62]:
		_solid.column(_xf * Transform3D(wheel, Vector3(x, y - 0.13, z + side * long)), 0.12, 0.12, 0.0, 0.05, 14, paint(IRON), true, 4.0)
		_solid.column(_xf * Transform3D(wheel, Vector3(x + into * 0.05, y - 0.13, z + side * long)), 0.055, 0.055, 0.0, 0.006, 10, paint(STEEL), true, 4.0)
