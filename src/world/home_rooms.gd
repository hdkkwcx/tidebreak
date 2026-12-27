class_name HomeRooms
extends LawRooms
## Somewhere to live: Dovecote Rentals, Greywater Laundry, and the shells of two homes that stand bare until Ines furnishes
## them. Room space is that of Interiors. What she puts into a home is drawn by HomePieces.

const PLACES_OF: Array[StringName] = [&"dovecote", &"laundry", &"flat", &"cottage"]
const BURNING := {&"dovecote": [Vector2(0.0, 5.0), Vector2(-3.4, 2.6), Vector2(3.4, 2.6)], &"laundry": [Vector2(2.4, 5.4), Vector2(-3.4, 3.2), Vector2(-3.4, 6.8)],
	&"flat": [Vector2(2.2, 3.6), Vector2(-2.8, 3.4), Vector2(-1.6, 7.8), Vector2(3.6, 8.0)], &"cottage": [Vector2(2.6, 3.4), Vector2(-3.0, 3.2), Vector2(-1.8, 6.6), Vector2(3.4, 6.8), Vector2(-1.0, 10.6)]}
const STONE := Color(0.46, 0.46, 0.45)
const WASHER_Z := [2.3, 3.45, 4.6, 5.75, 6.9]  # middles of the machines at Greywater
## The cottage's cellar lies behind this wall; the hatch in the floor is the only way.
const CELLAR_Z := 8.7
const HATCH := Vector3(-0.2, 0, 7.6)
const LADDER := Vector3(-0.2, 0, 11.75)


func _fit_out() -> void:
	match _lot.place:
		&"dovecote": _dovecote()
		&"laundry": _laundry()
		&"flat": _flat()
		&"cottage": _cottage()
	_lamps.assign(BURNING[_lot.place].map(func(spot: Vector2) -> Vector3: return Vector3(spot.x, _tall - (0.7 if _lot.place in [&"flat", &"cottage"] else 0.6), spot.y)))


# --- Dovecote Rentals ----------------------------------------------------------------------------------------------

func _dovecote() -> void:
	_shell(Color(0.78, 0.76, 0.70))
	var back := _deep - 0.02
	_box(Vector3(-0.9, 0.012, 0.5), Vector3(0.9, 0.028, 1.7), Color(0.20, 0.27, 0.24), 11, 63 - 8)
	# The desk, broad and low, with two chairs before it that nobody has ever moved.
	var z := 6.05
	_wall(Vector3(-2.0, 0, z), Vector3(2.0, 0.8, z + 0.85))
	_box(Vector3(-2.0, 0.74, z), Vector3(2.0, 0.8, z + 0.85), OAK)
	_box(Vector3(-1.95, 0, z + 0.06), Vector3(-1.2, 0.74, z + 0.8), DARK_OAK)
	_box(Vector3(1.2, 0, z + 0.06), Vector3(1.95, 0.74, z + 0.8), DARK_OAK)
	_box(Vector3(-1.2, 0.2, z + 0.1), Vector3(1.2, 0.74, z + 0.14), DARK_OAK.lightened(0.05))
	for i in 3:
		for x: float in [-1.9, 1.25]:
			_box(Vector3(x, 0.06 + i * 0.22, z + 0.04), Vector3(x + 0.65, 0.24 + i * 0.22, z + 0.06), OAK.darkened(0.12), 11, 32)
	_book(Vector3(-0.5, 0.8, z + 0.3), 1)
	_book(Vector3(-0.48, 0.845, z + 0.31), 3)
	_box(Vector3(0.1, 0.8, z + 0.25), Vector3(0.55, 0.806, z + 0.6), CREAM)
	_lamp_stand(Vector3(1.55, 0.8, z + 0.5))
	# Behind it the wall the house has its name from: a dovecote's holes, with a key in most of them.
	_box(Vector3(-3.0, 0.9, back - 0.3), Vector3(3.0, 2.9, back), PINE.darkened(0.1))
	for row in 5:
		for i in 12:
			var x := -2.86 + i * 0.48
			var y := 1.0 + row * 0.37
			_box(Vector3(x, y, back - 0.315), Vector3(x + 0.4, y + 0.3, back - 0.3), DARK_OAK.darkened(0.4), 11, 32)
			_box(Vector3(x, y + 0.255, back - 0.32), Vector3(x + 0.4, y + 0.3, back - 0.3), PINE, 11, 63 - 16)
			if (i * 5 + row * 3) % 7 != 0:
				_rod(Vector3(x + 0.2, y + 0.24, back - 0.33), Vector3(x + 0.2, y + 0.10, back - 0.33), 0.012, BRASS, 5)
				_box(Vector3(x + 0.2, y + 0.09, back - 0.335), Vector3(x + 0.25, y + 0.13, back - 0.325), BRASS)
	for at: Vector3 in [Vector3(-2.3, 2.9, back - 0.16), Vector3(2.0, 2.9, back - 0.16), Vector3(2.3, 2.9, back - 0.14)]:
		_dove(at)
	_block(Vector3(-3.0, 0, back - 0.45), Vector3(3.0, 0.9, back), DARK_OAK)
	_letters("DOVECOTE", Vector3(0, 3.14, back - 0.03), 0.3, BRASS.darkened(0.25), 0.0, 0.0, &"title")
	# Left: the town as a model, one house to a block of limewood. Right: what is to let.
	_block(Vector3(_half - 2.5, 0, 2.6), Vector3(_half - 0.5, 0.78, 4.6), DARK_OAK)
	_box(Vector3(_half - 2.55, 0.78, 2.55), Vector3(_half - 0.45, 0.82, 4.65), Color(0.32, 0.46, 0.50))
	for i in 90:
		var a := _random.randf_range(-2.2, 1.0)
		var r := _random.randf_range(0.42, 0.95)
		var at := Vector3(_half - 1.5 + cos(a) * r, 0.82, 3.6 + sin(a) * r)
		if absf(at.x - _half + 1.5) > 0.94 or absf(at.z - 3.6) > 0.94:
			continue
		var high := _random.randf_range(0.03, 0.08) + maxf(r - 0.6, 0.0) * 0.25
		_box(at - Vector3(0.035, 0, 0.03), at + Vector3(0.035, high, 0.03), PINE.lightened(0.1) if i % 9 else RUST)
	_drum(Vector3(_half - 0.75, 0.82, 4.35), 0.03, 0.2, CREAM, 8, 0.02)
	_box(Vector3(-_half, 1.05, 2.3), Vector3(-_half + 0.04, 2.35, 5.3), Color(0.36, 0.26, 0.18))
	for i in 8:
		var low := Vector3(-_half + 0.04, 1.15 + (i / 4) * 0.6, 2.42 + (i % 4) * 0.72)
		_box(low, low + Vector3(0.008, 0.5, 0.56), CREAM)
		_box(low + Vector3(0.008, 0.2, 0.06), low + Vector3(0.012, 0.44, 0.5), [Color(0.62, 0.70, 0.72), Color(0.72, 0.46, 0.34), Color(0.80, 0.72, 0.52), Color(0.46, 0.56, 0.50)][i % 4])
		_box(low + Vector3(0.012, 0.2, 0.18), low + Vector3(0.014, 0.32, 0.36), DARK_OAK)
	_block(Vector3(-_half + 0.05, 0, 6.2), Vector3(-_half + 0.65, 1.35, 7.7), TEAL)
	for i in 4:
		for k in 2:
			_box(Vector3(-_half + 0.65, 0.06 + i * 0.32, 6.25 + k * 0.75), Vector3(-_half + 0.665, 0.35 + i * 0.32, 6.92 + k * 0.75), TEAL.lightened(0.08))
			_box(Vector3(-_half + 0.665, 0.2 + i * 0.32, 6.5 + k * 0.75), Vector3(-_half + 0.68, 0.23 + i * 0.32, 6.68 + k * 0.75), BRASS)
	for x: float in [-1.0, 1.0]:
		_seat_at(Vector3(x, 0, 5.0), 180.0, Color(0.34, 0.40, 0.30))
	for x: float in [-3.4, 0.0, 3.4]:
		_pendant(x, 2.6 if x != 0.0 else 5.0, 0.55, TEAL, 0.28)


func _dove(at: Vector3) -> void:
	_drum(at, 0.05, 0.09, Color(0.80, 0.80, 0.80), 8, 0.075)
	_drum(at + Vector3(0, 0.09, 0), 0.075, 0.06, Color(0.84, 0.84, 0.83), 8, 0.03)
	_drum(at + Vector3(-0.05, 0.13, 0), 0.03, 0.05, Color(0.70, 0.73, 0.76), 8, 0.02)


## A plain chair; at a turn of 0 whoever sits in it looks at the street.
func _seat_at(at: Vector3, degrees: float, cloth: Color) -> void:
	_turned(at, degrees, func() -> void:
		_box(Vector3(-0.22, 0.40, -0.22), Vector3(0.22, 0.46, 0.22), cloth)
		_box(Vector3(-0.22, 0.60, 0.19), Vector3(0.22, 0.92, 0.23), cloth)
		for x: float in [-0.21, 0.17]:
			_box(Vector3(x, 0, -0.21), Vector3(x + 0.04, 0.40, -0.17), DARK_OAK)
			_box(Vector3(x, 0, 0.19), Vector3(x + 0.04, 0.92, 0.23), DARK_OAK))


# --- Greywater Laundry ---------------------------------------------------------------------------------------------

func _laundry() -> void:
	_shell(Color(0.84, 0.85, 0.80))
	var back := _deep - 0.02
	_box(Vector3(-0.9, 0.012, 0.5), Vector3(0.9, 0.028, 1.6), Color(0.16, 0.18, 0.18), 11, 63 - 8)
	# Five drums along the right wall, on one plinth and under one pipe.
	_wall(Vector3(-_half, 0, 1.7), Vector3(-_half + 0.95, 1.3, 7.5))
	_box(Vector3(-_half, 0, 1.7), Vector3(-_half + 0.98, 0.12, 7.5), STONE)
	for i in WASHER_Z.size():
		_washer(Vector3(-_half + 0.92, 0.12, WASHER_Z[i]), i)
	_rod(Vector3(-_half + 0.2, 1.62, 1.7), Vector3(-_half + 0.2, 1.62, 7.5), 0.045, Color(0.60, 0.34, 0.22), 8)
	for z: float in WASHER_Z:
		_rod(Vector3(-_half + 0.2, 1.62, z), Vector3(-_half + 0.2, 1.24, z), 0.03, Color(0.60, 0.34, 0.22), 6)
	# The counter on the left, with parcels behind it.
	var z := 6.5
	_block(Vector3(0.9, 0, z), Vector3(_half - 0.05, 0.98, z + 0.6), Color(0.40, 0.54, 0.54))
	_box(Vector3(0.85, 0.98, z - 0.05), Vector3(_half - 0.05, 1.03, z + 0.65), CREAM)
	for i in 9:
		_box(Vector3(0.96 + i * 0.54, 0.1, z - 0.02), Vector3(1.42 + i * 0.54, 0.9, z), Color(0.46, 0.60, 0.60), 11, 32)
	_box(Vector3(1.3, 1.03, z + 0.15), Vector3(1.7, 1.2, z + 0.5), IRON)
	_drum(Vector3(3.8, 1.03, z + 0.3), 0.05, 0.05, BRASS, 10, 0.02)
	for i in 2:
		_parcel(Vector3(4.5 + i * 0.5, 1.03, z + 0.3), i)
	_shelving(Vector3(2.9, 0, back), 0.0, 4.6, 2.3, 0.42, 5, PINE, func(y: float, x0: float, x1: float, _depth: float) -> void:
		var x := x0 + 0.25
		while x < x1 - 0.2:
			if _random.randf() < 0.85:
				_parcel(Vector3(x, y, -0.22), _random.randi_range(0, 5))
			x += 0.5)
	_letters("GREYWATER", Vector3(2.9, 2.62, back - 0.03), 0.3, TEAL, 0.0, 0.0, &"title")
	# The mangle in the back corner, and lines of other people's shirts under the ceiling.
	_block(Vector3(-2.9, 0, back - 0.85), Vector3(-1.1, 0.75, back - 0.1), IRON)
	for y: float in [0.92, 1.16]:
		_solid.column(_xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-1.15, y, back - 0.45)), 0.12, 0.12, 0.0, 1.7, 14, paint(CREAM), true, 4.0)
	for x: float in [-2.95, -1.12]:
		_box(Vector3(x, 0.75, back - 0.62), Vector3(x + 0.09, 1.4, back - 0.28), Color(0.20, 0.34, 0.34))
	for line: float in [3.4, 5.0]:
		_rod(Vector3(-4.6, 2.95, line), Vector3(4.6, 2.95, line), 0.008, CREAM, 4)
		var x := -4.2
		while x < 4.2:
			if absf(x) > 0.5:
				_shirt(Vector3(x, 2.94, line), Interiors.CLOTH[_random.randi_range(0, 7)])
			x += _random.randf_range(0.62, 0.95)
	# A table to fold on, a basket on it, and a bench under the window for those who wait.
	_wall(Vector3(1.5, 0, 3.3), Vector3(3.7, 0.86, 4.3))
	_table(Vector3(1.5, 0, 3.3), Vector3(3.7, 0.86, 4.3))
	_basket(Vector3(3.2, 0.86, 3.8))
	for i in 3:
		_folded(Vector3(1.85 + i * 0.42, 0.86, 3.8), 2 + i)
	_wall(Vector3(2.4, 0, 0.75), Vector3(5.0, 0.44, 1.2))
	_box(Vector3(2.4, 0.38, 0.75), Vector3(5.0, 0.44, 1.2), PINE)
	for x: float in [2.5, 4.8]:
		_box(Vector3(x, 0, 0.8), Vector3(x + 0.1, 0.38, 1.15), DARK_OAK)
	for i in 3:
		_basket(Vector3(-0.4 - i * 0.02, 0.012 + i * 0.2, back - 0.5))
	for x: float in [-3.4, 2.4]:
		_pendant(x, 5.4 if x > 0.0 else 3.2, 0.5, CREAM, 0.3)
	_pendant(-3.4, 6.8, 0.5, CREAM, 0.3)


## A front-loading drum; its glass looks to +x.
func _washer(at: Vector3, number: int) -> void:
	_box(at + Vector3(-0.88, 0, -0.52), at + Vector3(0, 1.12, 0.52), Color(0.80, 0.82, 0.79))
	_box(at + Vector3(0, 0.92, -0.48), at + Vector3(0.012, 1.08, 0.48), TEAL)
	_drum(at + Vector3(0.03, 1.0, 0.3), 0.035, 0.03, BRASS, 8)
	var side := Basis(Vector3.BACK, -PI * 0.5)
	_solid.column(_xf * Transform3D(side, at + Vector3(0.0, 0.5, 0)), 0.33, 0.33, 0.0, 0.04, 20, paint(STEEL), true, 4.0)
	_solid.column(_xf * Transform3D(side, at + Vector3(0.0, 0.5, 0)), 0.26, 0.26, 0.0, 0.05, 20, paint(Color(0.12, 0.17, 0.19)), true, 4.0)
	_solid.column(_xf * Transform3D(side, at + Vector3(0.0, 0.42, 0.02)), 0.17, 0.12, 0.0, 0.055, 9, paint(Interiors.CLOTH[number * 3 % 8]), true, 4.0)


func _parcel(at: Vector3, number: int) -> void:
	var brown := Color(0.62, 0.48, 0.32) * (0.9 + 0.05 * (number % 4))
	var high := 0.12 + 0.035 * (number % 3)
	_box(at + Vector3(-0.19, 0, -0.14), at + Vector3(0.19, high, 0.14), brown, 11, 63 - 8)
	_box(at + Vector3(-0.012, 0, -0.145), at + Vector3(0.012, high + 0.004, 0.145), CREAM, 11, 63 - 8)


func _basket(at: Vector3) -> void:
	_drum(at, 0.22, 0.24, Color(0.66, 0.50, 0.30), 12, 0.28)
	_drum(at + Vector3(0, 0.2, 0), 0.24, 0.07, CREAM, 10, 0.12)


func _shirt(at: Vector3, colour: Color) -> void:
	_box(at + Vector3(-0.2, -0.62, -0.012), at + Vector3(0.2, 0, 0.012), colour)
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(side * 0.27 - 0.07, -0.4, -0.01), at + Vector3(side * 0.27 + 0.07, -0.02, 0.01), colour.darkened(0.1))


# --- What both homes come with --------------------------------------------------------------------------------------

## A cupboard built into the house, its doors toward the street.
func _cupboard(x: float, wide: float, back: float) -> void:
	_block(Vector3(x, 0, back - 0.58), Vector3(x + wide, 2.15, back), PINE.darkened(0.12))
	for i in 2:
		var from := x + 0.05 + i * (wide - 0.05) * 0.5
		_box(Vector3(from, 0.1, back - 0.6), Vector3(from + wide * 0.5 - 0.07, 2.05, back - 0.58), PINE)
		_box(Vector3(from + 0.08, 0.2, back - 0.61), Vector3(from + wide * 0.5 - 0.15, 1.95, back - 0.6), PINE.darkened(0.07))
	for side: float in [-0.05, 0.03]:
		_box(Vector3(x + wide * 0.5 + side, 0.98, back - 0.64), Vector3(x + wide * 0.5 + side + 0.02, 1.14, back - 0.61), BRASS)


## Dovecote's catalogue on a narrow stand by the door.
func _catalogue(x: float) -> void:
	_block(Vector3(x - 0.4, 0.76, WALL + 0.02), Vector3(x + 0.4, 0.8, WALL + 0.34), PINE)
	_wall(Vector3(x - 0.4, 0, WALL + 0.02), Vector3(x + 0.4, 0.76, WALL + 0.34))
	for leg: float in [-0.38, 0.33]:
		_box(Vector3(x + leg, 0, WALL + 0.04), Vector3(x + leg + 0.05, 0.76, WALL + 0.32), PINE.darkened(0.2))
	_book(Vector3(x - 0.12, 0.8, WALL + 0.1), 1)


func _bare_lamps() -> void:
	for spot: Vector2 in BURNING[_lot.place]:
		if spot.y < CELLAR_Z or _lot.place != &"cottage":
			_pendant(spot.x, spot.y, 0.65, CREAM, 0.27)


# --- The flat on the Terraces ---------------------------------------------------------------------------------------

func _flat() -> void:
	_shell(Color(0.80, 0.78, 0.72))
	var back := _deep - 0.02
	_shower(Vector3(_half - 1.15, 0, back - 1.2), Vector3(_half, 0, back))
	_cupboard(-2.9, 1.5, back)
	_trunk(Vector3(-0.55, 0, back))
	_catalogue(-1.95)
	# A basin by the shower, and the marks of the last tenant's pictures.
	_box(Vector3(2.95, 0.72, back - 0.42), Vector3(3.55, 0.88, back), CREAM)
	_drum(Vector3(3.25, 0, back - 0.2), 0.06, 0.72, CREAM, 10)
	_rod(Vector3(3.25, 0.88, back - 0.06), Vector3(3.25, 1.02, back - 0.18), 0.014, BRASS, 6)
	_wall(Vector3(2.95, 0, back - 0.42), Vector3(3.55, 0.88, back))
	_box(Vector3(2.95, 1.25, back - 0.02), Vector3(3.55, 1.95, back), Color(0.66, 0.72, 0.74), 11, 32)
	_bare_lamps()


# --- Quayle Cottage ------------------------------------------------------------------------------------------------

func _cottage() -> void:
	_shell(Color(0.82, 0.80, 0.74))
	var wall := CELLAR_Z
	_block(Vector3(-_half, 0, wall - 0.1), Vector3(_half, _tall, wall + 0.1), _spec.wall)
	_box(Vector3(-_half, 0, wall - 0.125), Vector3(_half, 0.14, wall - 0.1), (_spec.wall as Color).darkened(0.45), 11, 32 + 4)
	var back := wall - 0.1
	_shower(Vector3(_half - 1.15, 0, back - 1.2), Vector3(_half, 0, back))
	_cupboard(2.7, 1.5, back)
	_trunk(Vector3(1.85, 0, back))
	_catalogue(1.95)
	for beam: float in [2.2, 4.6, 7.0]:  # the ship's timbers it was roofed with
		_box(Vector3(-_half, _tall - 0.16, beam - 0.09), Vector3(_half, _tall, beam + 0.09), DARK_OAK, 11, 63 - 4)
	# The keeper's plate beside the window, and the hatch with its dial.
	_box(Vector3(2.7, 1.4, WALL), Vector3(3.1, 1.66, WALL + 0.02), BRASS)
	_box(HATCH + Vector3(-0.5, 0.012, -0.45), HATCH + Vector3(0.5, 0.04, 0.45), DARK_OAK)
	for i in 4:
		_box(HATCH + Vector3(-0.46 + i * 0.235, 0.04, -0.41), HATCH + Vector3(-0.25 + i * 0.235, 0.05, 0.41), OAK.darkened(0.2))
	_drum(HATCH + Vector3(0.25, 0.05, -0.2), 0.09, 0.02, BRASS, 16)
	_drum(HATCH + Vector3(0.25, 0.07, -0.2), 0.035, 0.02, IRON, 10)
	_bare_lamps()
	_cellar(wall + 0.1)


## Cut into the rock, one supposes: one comes down to it by a ladder in the dark.
func _cellar(front: float) -> void:
	var back := _deep - 0.02
	for wall: Array in [[Vector3(-_half, 0, front), Vector3(_half, _tall, front + 0.03)], [Vector3(-_half, 0, back - 0.03), Vector3(_half, _tall, back)],
			[Vector3(-_half, 0, front), Vector3(-_half + 0.03, _tall, back)], [Vector3(_half - 0.03, 0, front), Vector3(_half, _tall, back)]]:
		_box(wall[0], wall[1], STONE, 16)
	_box(Vector3(-_half, 0.012, front), Vector3(_half, 0.03, back), STONE.darkened(0.25), 16, 4)
	_box(Vector3(-_half, _tall - 0.03, front), Vector3(_half, _tall, back), STONE.darkened(0.3), 16, 8)
	for x: float in [-0.24, 0.24]:
		_rod(LADDER + Vector3(x, 0, 0), LADDER + Vector3(x, _tall, 0.25), 0.03, PINE.darkened(0.3), 6)
	for i in 9:
		_rod(LADDER + Vector3(-0.24, 0.25 + i * 0.3, 0.02 + i * 0.025), LADDER + Vector3(0.24, 0.25 + i * 0.3, 0.02 + i * 0.025), 0.02, PINE.darkened(0.3), 5)
	_wall(LADDER + Vector3(-0.3, 0, 0.05), LADDER + Vector3(0.3, _tall, 0.4))
	# A bunk, a desk with her last book, and the shelves a keeper filled over forty years.
	_block(Vector3(-_half + 0.05, 0, back - 1.0), Vector3(-_half + 2.05, 0.42, back - 0.05), DARK_OAK)
	_box(Vector3(-_half + 0.1, 0.42, back - 0.95), Vector3(-_half + 2.0, 0.55, back - 0.1), Color(0.30, 0.36, 0.38))
	_box(Vector3(-_half + 0.12, 0.55, back - 0.9), Vector3(-_half + 0.5, 0.65, back - 0.15), CREAM.darkened(0.1))
	_wall(Vector3(1.5, 0, back - 0.7), Vector3(3.1, 0.78, back))
	_table(Vector3(1.5, 0, back - 0.7), Vector3(3.1, 0.78, back))
	_book(Vector3(2.1, 0.78, back - 0.5), 0)
	_lamp_stand(Vector3(2.8, 0.78, back - 0.3))
	_shelving(Vector3(_half - 0.05, 0, front + 1.75), 90.0, 2.2, 2.1, 0.36, 5, DARK_OAK, _tins([CREAM, TEAL, RUST, BRASS]))
	_block(Vector3(-3.6, 0, front + 0.1), Vector3(-2.6, 0.5, front + 0.7), RUST.darkened(0.2))
	_box(Vector3(-3.62, 0.5, front + 0.08), Vector3(-2.58, 0.6, front + 0.72), RUST.darkened(0.35))
	_box(Vector3(-3.15, 0.38, front + 0.7), Vector3(-3.05, 0.56, front + 0.73), BRASS)
	_pendant(-1.0, 10.6, 0.7, BRASS, 0.24)
