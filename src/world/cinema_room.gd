class_name CinemaRoom
extends LawRooms
## Lamplight Cinema: a foyer with the ticket counter, the projection room standing in the middle of it like a boat, and
## behind the curtains the hall. The sheet, the door of the projection room and the roof belong to Cinema.

const LAMPS_AT: Array[Vector2] = [Vector2(-6.6, 3.2), Vector2(6.6, 3.2), Vector2(0.0, 2.2), Vector2(0.0, 5.1), Vector2(-8.6, 10.2), Vector2(8.6, 10.2), Vector2(0.0, 13.6)]
const HALL_Z := 6.4  # the wall between foyer and hall
const PLUSH := Color(0.34, 0.07, 0.08)
const ROWS := [8.7, 10.2, 11.7, 13.2]


func _fit_out() -> void:
	_shell(Color(0.24, 0.20, 0.20))
	_foyer()
	_projection_room()
	_hall()
	for i in LAMPS_AT.size():
		var at := LAMPS_AT[i]
		if i < 3:
			_pendant(at.x, at.y, 0.9, Color(0.70, 0.50, 0.24), 0.34)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - (1.15 if at.y < HALL_Z else 1.7), at.y)))


func _partition(low: Vector3, high: Vector3) -> void:
	_block(low, Vector3(high.x, 1.2, high.z), Color(0.14, 0.07, 0.07))
	_block(Vector3(low.x, 1.2, low.z), high, Color(0.36, 0.12, 0.13))
	_box(Vector3(low.x - 0.01, 1.17, low.z - 0.02), Vector3(high.x + 0.01, 1.23, high.z + 0.02), BRASS)


func _curtain(x0: float, x1: float, z: float, high: float, colour := PLUSH) -> void:
	var folds := maxi(roundi((x1 - x0) / 0.17), 2)
	for i in folds:
		var a := lerpf(x0, x1, float(i) / folds)
		var b := lerpf(x0, x1, (i + 1.0) / folds)
		_box(Vector3(a, 0.03, z - 0.05 - 0.045 * (i % 2)), Vector3(b, high, z + 0.05 - 0.045 * (i % 2)), colour.lightened(0.05 * (i % 2)))


func _foyer() -> void:
	# The counter: a rounded brass rail, a roll of tickets, paper cones of roasted chickpeas in a lit case.
	_block(Vector3(-7.05, 0, 1.5), Vector3(-6.4, 1.02, 4.9), Color(0.22, 0.10, 0.09))
	for i in 9:
		_box(Vector3(-6.4, 0.12, 1.62 + i * 0.37), Vector3(-6.375, 0.9, 1.80 + i * 0.37), Color(0.40, 0.17, 0.12))
	_box(Vector3(-7.1, 1.02, 1.45), Vector3(-6.34, 1.06, 4.95), BRASS)
	_box(Vector3(-6.95, 1.06, 2.5), Vector3(-6.6, 1.27, 2.85), IRON)  # the till
	_drum(Vector3(-6.75, 1.06, 3.75), 0.09, 0.13, Color(0.78, 0.44, 0.26), 14)
	_box(Vector3(-6.98, 1.06, 4.15), Vector3(-6.5, 1.1, 4.85), BRASS)
	_box(Vector3(-6.98, 1.66, 4.15), Vector3(-6.5, 1.72, 4.85), BRASS)
	_glow_box(Vector3(-6.9, 1.64, 4.25), Vector3(-6.58, 1.66, 4.75), Color(1.0, 0.78, 0.42), 1.0)
	for i in 8:
		var at := Vector3(-6.86 + 0.22 * (i % 2), 1.1, 4.27 + 0.15 * (i / 2))
		_drum(at, 0.025, 0.17, [CREAM, Color(0.62, 0.24, 0.16)][i % 2], 9, 0.06)
		_drum(at + Vector3(0, 0.17, 0), 0.055, 0.03, Color(0.70, 0.52, 0.28), 9, 0.02)
	for z: float in [1.9, 3.2, 4.5]:  # bills behind the counter
		_side_poster(Vector3(-_half + 0.03, 1.35, z), -90.0, int(z) + 1)
	_letters("TICKETS", Vector3(-_half + 0.04, 3.2, 3.2), 0.32, BRASS, 0.5, -90.0, &"title")
	# The front of the projection room and the wall of the hall carry this week's bills.
	for i in 2:
		_side_poster(Vector3(-1.2 + i * 2.4, 1.3, 3.88), 0.0, i)
	_letters("LAMPLIGHT", Vector3(0, 3.45, 3.86), 0.4, Color(1.0, 0.74, 0.36), 1.6, 0.0, &"title")
	for i in 2:
		_side_poster(Vector3(6.2 + i * 4.4, 1.35, HALL_Z - 0.02), 0.0, i + 2)
	# The board with the hours, between two bills.
	_box(Vector3(7.75, 1.0, HALL_Z - 0.06), Vector3(9.05, 2.5, HALL_Z), DARK_OAK)
	_box(Vector3(7.83, 1.08, HALL_Z - 0.07), Vector3(8.97, 2.42, HALL_Z - 0.06), Color(0.07, 0.08, 0.08))
	_letters("TODAY", Vector3(8.4, 2.24, HALL_Z - 0.09), 0.15, CREAM, 0.3, 0.0, &"title")
	for i in 6:
		_box(Vector3(8.0, 1.92 - i * 0.14, HALL_Z - 0.075), Vector3(8.8 - 0.1 * (i * 3 % 4), 1.95 - i * 0.14, HALL_Z - 0.07), CREAM.darkened(0.25))
	_turned(Vector3(_half - 0.5, 0, 3.0), 90.0, func() -> void:  # to wait for somebody who is late
		_block(Vector3(-1.3, 0.12, -0.35), Vector3(1.3, 0.44, 0.38), PLUSH)
		_box(Vector3(-1.3, 0.44, 0.2), Vector3(1.3, 1.0, 0.4), PLUSH.lightened(0.04))
		for x: float in [-0.43, 0.43]:
			_box(Vector3(x - 0.012, 0.44, 0.185), Vector3(x + 0.012, 0.96, 0.2), BRASS))
	_plant(Vector3(_half - 0.55, 0, 0.9))
	_plant(Vector3(-4.6, 0, 0.9))
	for x: float in [-2.6, 2.6]:  # brass posts with a rope, beside the way in
		_drum(Vector3(x, 0, 2.9), 0.14, 0.03, BRASS, 14)
		_drum(Vector3(x, 0.03, 2.9), 0.025, 0.95, BRASS, 8)
		_drum(Vector3(x, 0.98, 2.9), 0.05, 0.05, BRASS, 10)
	# Two ways into the hall, between curtains.
	_partition(Vector3(-_half, 0, HALL_Z), Vector3(-5.0, _tall, HALL_Z + 0.2))
	_partition(Vector3(5.0, 0, HALL_Z), Vector3(_half, _tall, HALL_Z + 0.2))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(minf(side * 2.5, side * 5.0), 2.7, HALL_Z), Vector3(maxf(side * 2.5, side * 5.0), _tall, HALL_Z + 0.2), Color(0.36, 0.12, 0.13))
		_curtain(minf(side * 2.55, side * 2.95), maxf(side * 2.55, side * 2.95), HALL_Z + 0.05, 2.7)
		_curtain(minf(side * 4.55, side * 4.98), maxf(side * 4.55, side * 4.98), HALL_Z + 0.05, 2.7)
		_letters("HALL", Vector3(side * 3.75, 2.95, HALL_Z - 0.03), 0.2, BRASS, 0.6, 0.0, &"title")


## A bill for one of the films: a coloured sheet with a picture in three shapes and a brass frame. At 0 it faces the street.
func _side_poster(at: Vector3, degrees: float, number: int) -> void:
	_turned(at, degrees, _print_bill.bind(number % 4))


func _print_bill(number: int) -> void:
	var ground: Color = [Color(0.12, 0.17, 0.24), Color(0.78, 0.62, 0.34), Color(0.16, 0.20, 0.22), Color(0.22, 0.44, 0.44)][number]
	_box(Vector3(-0.56, -0.05, -0.02), Vector3(0.56, 1.55, 0.0), BRASS)
	_box(Vector3(-0.51, 0, -0.03), Vector3(0.51, 1.5, -0.02), ground)
	_box(Vector3(-0.42, 0.08, -0.034), Vector3(0.42, 0.2, -0.03), CREAM)
	match number:
		0:  # a lighthouse and its beam
			_box(Vector3(-0.09, 0.3, -0.036), Vector3(0.09, 1.0, -0.03), CREAM)
			_box(Vector3(-0.12, 1.0, -0.037), Vector3(0.12, 1.12, -0.03), Color(1.0, 0.80, 0.40))
			_box(Vector3(0.12, 1.03, -0.035), Vector3(0.5, 1.1, -0.03), Color(0.80, 0.66, 0.36))
		1:  # a clock at twenty past four
			_round(Vector3(0, 0.85, -0.03), 0.36, CREAM, 0.008)
			_hands(Vector3(0, 0.85, -0.045), 0.3, 4.0 + 20.0 / 60.0)
		2:  # a door in the rain
			_box(Vector3(-0.24, 0.3, -0.036), Vector3(0.24, 1.2, -0.03), Color(0.05, 0.05, 0.06))
			_box(Vector3(-0.14, 0.92, -0.04), Vector3(0.14, 0.99, -0.036), Color(1.0, 0.84, 0.50))
		_:  # a sail
			_box(Vector3(-0.51, 0.3, -0.035), Vector3(0.51, 0.55, -0.03), Color(0.10, 0.24, 0.27))
			for i in 7:
				_box(Vector3(0.0, 0.6 + i * 0.1, -0.036), Vector3(0.36 - i * 0.05, 0.69 + i * 0.1, -0.03), CREAM)
			_box(Vector3(-0.26, 0.5, -0.037), Vector3(0.4, 0.58, -0.03), Color(0.42, 0.18, 0.12))


func _projection_room() -> void:
	var red := Color(0.36, 0.12, 0.13)
	_partition(Vector3(-2.5, 0, 3.9), Vector3(2.5, _tall, 4.05))
	_partition(Vector3(-2.5, 0, 4.05), Vector3(-2.38, _tall, HALL_Z + 0.2))
	_partition(Vector3(2.38, 0, 4.05), Vector3(2.5, _tall, DOOR_FROM))
	_partition(Vector3(2.38, 0, DOOR_FROM + 1.2), Vector3(2.5, _tall, HALL_Z + 0.2))
	_box(Vector3(2.38, 2.18, DOOR_FROM), Vector3(2.5, _tall, DOOR_FROM + 1.2), red)
	_partition(Vector3(-2.38, 0, HALL_Z), Vector3(2.38, _tall, HALL_Z + 0.2))
	# The projector on its iron foot, looking through a small window into the hall.
	var at := Vector3(-0.45, 0, 6.0)
	_wall(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 1.7, 0.3))
	_drum(at, 0.26, 0.05, IRON, 14)
	_drum(at + Vector3(0, 0.05, 0), 0.06, 1.1, IRON, 10)
	_box(at + Vector3(-0.15, 1.15, -0.26), at + Vector3(0.15, 1.5, 0.24), Color(0.20, 0.27, 0.27))
	_glow_box(at + Vector3(0.151, 1.25, -0.12), at + Vector3(0.155, 1.38, 0.02), Color(1.0, 0.80, 0.45), 1.6)
	_rod(at + Vector3(0, 1.33, 0.24), at + Vector3(0, 1.33, 0.38), 0.05, BRASS, 12)
	for reel: Vector3 in [Vector3(-0.02, 1.78, 0.08), Vector3(-0.02, 0.86, -0.16)]:
		_turned(at + reel, 90.0, func() -> void:
			_round(Vector3(0, 0, -0.02), 0.25, Color(0.52, 0.53, 0.52), 0.012)
			_round(Vector3(0, 0, 0.0), 0.2, Color(0.10, 0.07, 0.06), 0.03)
			_round(Vector3(0, 0, 0.03), 0.25, Color(0.52, 0.53, 0.52), 0.012))
	_glow_box(Vector3(-0.62, 1.95, HALL_Z + 0.2), Vector3(-0.28, 2.17, HALL_Z + 0.205), Color(1.0, 0.86, 0.62), 2.0)
	# The ladder, and a square of night above it.
	for z: float in [4.7, 5.18]:
		_rod(Vector3(-2.25, 0, z), Vector3(-2.25, _tall, z), 0.025, STEEL, 6)
	for i in 14:
		_rod(Vector3(-2.25, 0.3 + i * 0.29, 4.7), Vector3(-2.25, 0.3 + i * 0.29, 5.18), 0.016, STEEL, 6)
	_box(Vector3(-2.36, _tall - 0.03, 4.55), Vector3(-1.6, _tall - 0.005, 5.35), Color(0.04, 0.05, 0.08))
	# Tins of film, and a stool with a cushion.
	_box(Vector3(-2.0, 1.2, 4.05), Vector3(2.0, 1.24, 4.4), OAK)
	for i in 8:
		for k in 1 + (i * 3) % 4:
			_drum(Vector3(-1.75 + i * 0.5, 1.24 + k * 0.05, 4.22), 0.16, 0.046, [STEEL, RUST, Color(0.30, 0.42, 0.42)][(i + k) % 3], 16)
	_stool(Vector3(0.6, 0, 6.05))


const DOOR_FROM := 4.35


func _hall() -> void:
	var back := _deep - 0.02
	# Curtains to both sides of the sheet, a border above it, and a low stage.
	_block(Vector3(-5.2, 0, back - 0.75), Vector3(5.2, 0.42, back), DARK_OAK)
	_box(Vector3(-5.25, 0.42, back - 0.8), Vector3(5.25, 0.46, back), Color(0.30, 0.18, 0.11))
	_box(Vector3(-3.15, 0.5, back - 0.12), Vector3(3.15, 4.1, back - 0.08), Color(0.03, 0.03, 0.03))
	for side: float in [-1.0, 1.0]:
		_curtain(minf(side * 3.1, side * 5.6), maxf(side * 3.1, side * 5.6), back - 0.3, _tall - 0.05)
		_curtain(minf(side * 5.6, side * (_half - 0.02)), maxf(side * 5.6, side * (_half - 0.02)), back - 0.1, _tall - 0.05, PLUSH.darkened(0.25))
	for i in 34:
		_box(Vector3(-5.6 + i * 0.33, _tall - 0.32 - 0.05 * (i % 2), back - 0.42), Vector3(-5.27 + i * 0.33, _tall, back - 0.36), PLUSH.lightened(0.06 * (i % 2)))
	# Rows of folding seats with an aisle in the middle.
	for r in ROWS.size():
		for side: float in [-1.0, 1.0]:
			var z: float = ROWS[r]
			_wall(Vector3(minf(side * 0.95, side * 7.3), 0, z - 0.28), Vector3(maxf(side * 0.95, side * 7.3), 0.92, z + 0.28))
			for i in 9:
				var x := side * (1.3 + i * 0.7)
				_box(Vector3(x - 0.27, 0.36, z - 0.2), Vector3(x + 0.27, 0.46, z + 0.26), PLUSH.lightened(0.03 * ((i + r) % 3)))
				_box(Vector3(x - 0.27, 0.42, z - 0.28), Vector3(x + 0.27, 0.98, z - 0.18), PLUSH.lightened(0.02 * ((i * 2 + r) % 3)))
			for i in 10:
				var x := side * (0.95 + i * 0.7)
				_box(Vector3(x - 0.03, 0, z - 0.24), Vector3(x + 0.03, 0.62, z + 0.2), DARK_OAK)
	for i in 5:  # lights at the foot of the aisle
		for side: float in [-1.0, 1.0]:
			_glow_box(Vector3(side * 0.9 - 0.02, 0.06, 7.6 + i * 1.5), Vector3(side * 0.9 + 0.02, 0.1, 7.7 + i * 1.5), Color(1.0, 0.66, 0.30), 1.2)
	# Panels and shell lamps along the walls.
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var z := 8.4 + i * 2.9
			var x := side * (_half - 0.03)
			_box(Vector3(minf(x, x - side * 0.03), 1.4, z - 0.9), Vector3(maxf(x, x - side * 0.03), 3.7, z + 0.9), Color(0.26, 0.09, 0.10))
			_box(Vector3(minf(x, x - side * 0.05), 2.38, z - 0.16), Vector3(maxf(x, x - side * 0.05), 2.44, z + 0.16), BRASS)
			for k in 4:
				_glow_box(Vector3(x - side * 0.09 - 0.03, 2.44, z - 0.14 + k * 0.075), Vector3(x - side * 0.09 + 0.03, 2.64 + 0.05 * (1 if k in [1, 2] else 0), z - 0.08 + k * 0.075), Color(1.0, 0.68, 0.36), 0.9)
