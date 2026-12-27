class_name VinylRoom
extends LawRooms
## Cinder Street Vinyl: bins to flick through, sleeves on every wall, a post to listen at, and the counter with what is
## under it. Room space is that of Interiors.

const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 3.2), Vector2(2.8, 6.2), Vector2(-4.6, 6.0)]
const SLEEVES: Array[Color] = [Color(0.62, 0.32, 0.16), Color(0.20, 0.30, 0.40), Color(0.70, 0.52, 0.22), Color(0.38, 0.42, 0.44), Color(0.20, 0.42, 0.40), Color(0.20, 0.20, 0.23),
	Color(0.44, 0.21, 0.22), Color(0.58, 0.50, 0.36), Color(0.76, 0.72, 0.62), Color(0.32, 0.36, 0.26)]


func _fit_out() -> void:
	_shell(Color(0.48, 0.48, 0.46))
	var back := _deep - 0.02
	_box(Vector3(-1.0, 0.012, 0.5), Vector3(1.0, 0.028, 1.6), Color(0.16, 0.17, 0.18), 11, 63 - 8)
	_drum(Vector3(0.6, 0.012, 3.9), 1.5, 0.01, Color(0.06, 0.06, 0.065), 40)  # a rug: a record, naturally
	_drum(Vector3(0.6, 0.022, 3.9), 0.5, 0.003, Color(0.62, 0.30, 0.14), 28)
	_drum(Vector3(0.6, 0.025, 3.9), 0.07, 0.002, CREAM, 12)
	_bin(Vector3(-2.75, 0, 3.0), 0)
	_bin(Vector3(-2.75, 0, 4.75), 1)
	_bin(Vector3(3.2, 0, 1.55), 2)
	_counter_with_sleeves(6.25)
	_post()
	# Sleeves on ledges: the right wall, the back wall, and beside the window.
	for row in 3:
		var y := 1.25 + row * 0.55
		_box(Vector3(-_half, y - 0.03, 1.0), Vector3(-_half + 0.1, y, 5.0), PINE)
		for i in 9:
			_cover(Vector3(-_half + 0.05, y, 1.25 + i * 0.44), -90.0, row * 4 + i)
		_box(Vector3(-0.6, y - 0.03, back - 0.1), Vector3(_half - 0.3, y, back), PINE)
		for i in 14:
			_cover(Vector3(-0.35 + i * 0.44, y, back - 0.05), 0.0, row * 3 + i * 7)
	_box(Vector3(_half - 0.03, 1.05, 1.5), Vector3(_half, 2.55, 3.6), Color(0.52, 0.38, 0.24))  # the wall to read
	for i in 11:
		var z := 1.62 + (i % 4) * 0.48
		var y := 1.12 + (i / 4) * 0.47
		_box(Vector3(_half - 0.036, y, z), Vector3(_half - 0.03, y + _random.randf_range(0.2, 0.36), z + _random.randf_range(0.2, 0.36)), [CREAM, Color(0.74, 0.62, 0.36), Color(0.58, 0.64, 0.64), Color(0.62, 0.36, 0.24)][i % 4])
	_letters("CINDER STREET", Vector3(2.7, 2.98, back - 0.03), 0.26, CREAM.darkened(0.1), 0.0, 0.0, &"title")
	_letters("by the edges", Vector3(2.7, 1.02, back - 0.03), 0.13, BRASS, 0.0, 0.0, &"script")
	# A sofa for those who say they are only looking.
	_turned(Vector3(-_half + 0.55, 0, 8.6), -90.0, func() -> void:
		_block(Vector3(-0.8, 0.1, -0.4), Vector3(0.8, 0.42, 0.45), Color(0.52, 0.24, 0.12))
		_box(Vector3(-0.8, 0.42, 0.22), Vector3(0.8, 0.86, 0.45), Color(0.52, 0.24, 0.12))
		_box(Vector3(-0.5, 0.42, 0.0), Vector3(-0.1, 0.72, 0.2), Color(0.70, 0.54, 0.24)))
	_plant(Vector3(-_half + 0.5, 0, 0.7))
	for i in 4:  # boxes not yet sorted
		_block(Vector3(-2.4 + (i % 2) * 0.5, (i / 2) * 0.36, back - 0.5), Vector3(-1.98 + (i % 2) * 0.5, 0.35 + (i / 2) * 0.36, back - 0.08), Color(0.58, 0.44, 0.28))
	for at in LAMPS_AT:
		_pendant(at.x, at.y, 0.65, Color(0.66, 0.30, 0.12), 0.28)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - 0.7, at.y)))


## A sleeve standing on a ledge. At 0 it faces the street.
func _cover(at: Vector3, degrees: float, number: int) -> void:
	_turned(at, degrees, _print_cover.bind(number))


func _print_cover(number: int) -> void:
	var colour := SLEEVES[number % SLEEVES.size()]
	_box(Vector3(-0.17, 0, -0.015), Vector3(0.17, 0.34, 0.0), colour)
	match number % 4:
		0:
			_box(Vector3(-0.17, 0.24, -0.018), Vector3(0.17, 0.29, -0.015), CREAM, 11, 32)
		1:
			_box(Vector3(-0.09, 0.08, -0.018), Vector3(0.09, 0.26, -0.015), colour.lightened(0.35), 11, 32)
		2:
			for i in 3:
				_box(Vector3(-0.13, 0.07 + i * 0.07, -0.018), Vector3(0.13 - i * 0.06, 0.1 + i * 0.07, -0.015), BRASS, 11, 32)
		_:
			_box(Vector3(0.02, 0.0, -0.018), Vector3(0.17, 0.34, -0.015), colour.darkened(0.4), 11, 32)


## A double bin on legs, sleeves leaning in it, with cards between them.
func _bin(at: Vector3, number: int) -> void:
	_wall(at + Vector3(-0.72, 0, -0.68), at + Vector3(0.72, 1.0, 0.68))
	for x: float in [-0.7, 0.64]:
		for z: float in [-0.66, 0.6]:
			_box(at + Vector3(x, 0, z), at + Vector3(x + 0.06, 0.6, z + 0.06), IRON)
	_box(at + Vector3(-0.72, 0.55, -0.68), at + Vector3(0.72, 0.6, 0.68), PINE)
	for x: float in [-0.72, -0.02, 0.68]:
		_box(at + Vector3(x, 0.6, -0.68), at + Vector3(x + 0.04, 0.8, 0.68), PINE)
	for z: float in [-0.68, 0.64]:
		_box(at + Vector3(-0.72, 0.6, z), at + Vector3(0.72, 0.8, z + 0.04), PINE)
	for side in 2:
		for i in 22:
			var x := at.x - 0.68 + side * 0.7
			var z := at.z - 0.6 + i * 0.053
			var up := 0.31 + 0.012 * ((i * 7 + number) % 4)
			if i % 7 == 3:
				_box(Vector3(x + 0.1, 0.62, z), Vector3(x + 0.34, 0.62 + 0.40, z + 0.006), CREAM)
			else:
				_box(Vector3(x + 0.01, 0.61, z), Vector3(x + 0.63, 0.61 + up, z + 0.022), SLEEVES[(i * 3 + side + number * 5) % SLEEVES.size()].darkened(_random.randf() * 0.2))


func _counter_with_sleeves(z: float) -> void:
	_block(Vector3(0.9, 0, z), Vector3(_half - 0.9, 0.98, z + 0.62), DARK_OAK)
	_box(Vector3(0.85, 0.98, z - 0.05), Vector3(_half - 0.88, 1.02, z + 0.66), OAK)
	for i in 9:
		_cover(Vector3(1.18 + i * 0.42, 0.3, z - 0.002), 0.0, i * 3 + 1)
	_box(Vector3(1.3, 1.02, z + 0.12), Vector3(1.7, 1.24, z + 0.5), IRON)  # the till
	_box(Vector3(1.34, 1.24, z + 0.3), Vector3(1.66, 1.36, z + 0.34), CREAM)
	_box(Vector3(2.2, 1.02, z + 0.12), Vector3(2.75, 1.03, z + 0.5), CREAM)
	for i in 6:
		_box(Vector3(3.5, 1.02 + i * 0.012, z + 0.14 + 0.01 * (i % 2)), Vector3(3.83, 1.03 + i * 0.012, z + 0.47 + 0.01 * (i % 2)), SLEEVES[i])
	_drum(Vector3(4.4, 1.02, z + 0.3), 0.04, 0.09, RUST, 10)


## The shop's own turntable, on a cabinet between two loudspeakers.
func _post() -> void:
	var at := Vector3(-_half + 0.35, 0, RecordShop.POST.z)
	_block(at + Vector3(-0.3, 0, -0.5), at + Vector3(0.3, 0.86, 0.5), OAK)
	_box(at + Vector3(-0.24, 0.86, -0.3), at + Vector3(0.28, 0.96, 0.3), IRON)
	_drum(at + Vector3(0.02, 0.96, -0.04), 0.17, 0.014, Color(0.04, 0.04, 0.045), 26)
	_drum(at + Vector3(0.02, 0.974, -0.04), 0.055, 0.003, RUST, 16)
	_rod(at + Vector3(-0.12, 1.0, 0.22), at + Vector3(0.06, 0.995, 0.08), 0.008, STEEL, 6)
	for z: float in [-0.86, 0.86]:
		_block(at + Vector3(-0.3, 0, z - 0.25), at + Vector3(0.2, 1.15, z + 0.25), DARK_OAK)
		for y: float in [0.42, 0.88]:
			_turned(at + Vector3(0.2, y, z), -90.0, func() -> void:
				_round(Vector3(0, 0, 0), 0.17 if y < 0.5 else 0.1, Color(0.07, 0.07, 0.075), 0.015)
				_round(Vector3(0, 0, -0.012), 0.05, STEEL.darkened(0.4), 0.012))
	_letters("LISTEN", Vector3(-_half + 0.03, 2.0, RecordShop.POST.z), 0.2, CREAM.darkened(0.1), 0.0, BooksRoom.TITLES * -1.0, &"title")
