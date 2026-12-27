class_name BooksRoom
extends LawRooms
## Tidewrack Books: shelves on every wall that has room for one, a chest of charts, and a corner behind it for the winter.
## Room space is that of Interiors.

const TITLES := 90.0  # turns lettering to face the room from its left wall
const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 3.4), Vector2(3.4, 6.2), Vector2(-4.4, 5.6), Vector2(-5.6, 10.0), Vector2(3.6, 10.4)]
const SPINES: Array[Color] = [Color(0.36, 0.22, 0.18), Color(0.24, 0.31, 0.30), Color(0.46, 0.39, 0.27), Color(0.27, 0.28, 0.33), Color(0.60, 0.56, 0.48), Color(0.29, 0.32, 0.25), Color(0.32, 0.26, 0.25), Color(0.40, 0.31, 0.22)]


func _fit_out() -> void:
	_shell(Color(0.66, 0.62, 0.52))
	var back := _deep - 0.02
	_box(Vector3(-0.9, 0.012, 0.5), Vector3(0.9, 0.028, 1.7), Color(0.24, 0.16, 0.10), 11, 63 - 8)
	# Along both sides, up to where a ladder is needed.
	for side: float in [-1.0, 1.0]:
		for z: float in [2.7, 5.5, 8.3]:
			if side > 0.0 and z > 5.0 and z < 6.0:
				continue  # the counter runs to the wall here
			_shelving(Vector3(side * (_half - 0.02), 0, z), 90.0 * side, 2.7, 2.9, 0.34, 7, DARK_OAK, _spines)
	for x: float in [-2.9, 0.0, 2.9]:
		_shelving(Vector3(x, 0, back), 0.0, 2.8, 2.9, 0.34, 7, DARK_OAK, _spines)
	_ladder(Vector3(-_half + 0.95, 0, 6.6))
	_letters("PRACTICAL", Vector3(_half - 0.03, 3.12, 2.7), 0.24, DARK_OAK, 0.0, TITLES, &"title")
	_letters("TRUE", Vector3(-_half + 0.03, 3.12, 4.1), 0.24, DARK_OAK, 0.0, -TITLES, &"title")
	_letters("What the sea gave back", Vector3(0.0, 3.12, back - 0.03), 0.26, DARK_OAK, 0.0, 0.0, &"script")
	_counter(5.75)
	_front_table(Vector3(-3.3, 0, 2.5))
	_chart_chest()
	_corner(back)
	# A free-standing case with its back to the counter, so that the rear of the shop is a room of its own.
	_shelving(Vector3(2.9, 0, 9.0), 180.0, 3.0, 2.0, 0.34, 5, DARK_OAK, _spines)
	_stove(Vector3(0.6, 0, back - 0.95))
	for i in 7:  # whatever came in last week and has not been looked at
		_pile(Vector3([1.6, 2.1, 4.9, 5.4, -1.7, -2.2, 6.2][i], 0, [10.9, 11.2, 10.8, 11.1, 11.2, 10.9, 1.0][i]), 5 + i * 3 % 8)
	for at in LAMPS_AT:
		_pendant(at.x, at.y, 0.7, Color(0.16, 0.30, 0.22), 0.26)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - 0.75, at.y)))


## Books standing on a board, leaning where one is out. In runs of a few boxes, not one for each leaf.
func _spines(y: float, x0: float, x1: float, depth: float) -> void:
	var x := x0
	while x < x1 - 0.05:
		if _random.randf() < 0.1:
			x += _random.randf_range(0.06, 0.2)
			continue
		var wide := _random.randf_range(0.03, 0.075)
		var tall := _random.randf_range(0.2, 0.31)
		var colour := SPINES[_random.randi_range(0, SPINES.size() - 1)].darkened(_random.randf() * 0.25)
		var front := -depth + _random.randf_range(0.03, 0.09)
		_box(Vector3(x, y, front), Vector3(minf(x + wide, x1), y + tall, -0.04), colour, 11, 63 - 8 - 32)
		if wide > 0.055:
			_box(Vector3(x, y + tall * 0.7, front - 0.003), Vector3(minf(x + wide, x1), y + tall * 0.78, front), BRASS, 11, 16)
		x += wide + 0.004


func _pile(at: Vector3, count: int) -> void:
	for i in count:
		_book(at + Vector3(_random.randf_range(-0.03, 0.03), i * 0.045, _random.randf_range(-0.03, 0.03)), i + int(at.x * 3.0) + 9)


func _counter(z: float) -> void:
	_block(Vector3(1.6, 0, z), Vector3(_half - 0.4, 0.96, z + 0.65), DARK_OAK)
	_box(Vector3(1.55, 0.96, z - 0.05), Vector3(_half - 0.4, 1.0, z + 0.7), OAK)
	for i in 6:
		_box(Vector3(1.7 + i * 0.92, 0.12, z - 0.02), Vector3(2.52 + i * 0.92, 0.86, z), OAK.darkened(0.2), 11, 32)
	_box(Vector3(2.0, 1.0, z + 0.15), Vector3(2.4, 1.26, z + 0.5), BRASS.darkened(0.35))  # the till
	_box(Vector3(2.04, 1.26, z + 0.3), Vector3(2.36, 1.38, z + 0.34), CREAM)
	_box(Vector3(3.0, 1.0, z + 0.14), Vector3(3.5, 1.02, z + 0.5), CREAM)  # the ledger, open
	_box(Vector3(3.24, 1.02, z + 0.14), Vector3(3.26, 1.024, z + 0.5), DARK_OAK)
	_pile(Vector3(4.3, 1.0, z + 0.2), 6)
	_pile(Vector3(6.1, 1.0, z + 0.22), 9)
	_lamp_stand(Vector3(5.5, 1.0, z + 0.32))
	_cat(Vector3(4.9, 1.0, z + 0.34))
	_letters("NO, IT IS NOT FOR SALE", Vector3(4.9, 0.88, z - 0.06), 0.055, CREAM, 0.0, 0.0, &"strong")


## Asleep on the desk since the morning. The notice is about it.
func _cat(at: Vector3) -> void:
	var fur := Color(0.30, 0.28, 0.27)
	_drum(at, 0.15, 0.05, fur, 16, 0.17)
	_drum(at + Vector3(0, 0.05, 0), 0.17, 0.05, fur, 16, 0.13)
	_drum(at + Vector3(0.01, 0.10, 0.01), 0.13, 0.03, fur, 16, 0.06)
	for i in 3:  # stripes over the back
		_rod(at + Vector3(0.02 + i * 0.045, 0.125 - i * 0.012, -0.07), at + Vector3(0.02 + i * 0.045, 0.125 - i * 0.012, 0.09), 0.009, fur.darkened(0.4), 5)
	var head := at + Vector3(-0.15, 0.02, -0.08)
	_drum(head, 0.05, 0.045, fur.lightened(0.08), 12, 0.068)
	_drum(head + Vector3(0, 0.045, 0), 0.068, 0.045, fur.lightened(0.08), 12, 0.03)
	_drum(head + Vector3(-0.03, 0.02, -0.055), 0.022, 0.025, CREAM, 8, 0.014)
	for z: float in [-0.04, 0.035]:
		_drum(head + Vector3(0.005, 0.07, z), 0.02, 0.045, fur.darkened(0.1), 4, 0.002)
	var last := at + Vector3(0.17, 0.03, 0.02)
	for i in 5:  # the tail comes round to the nose
		var a := -0.1 - i * 0.42
		var next := at + Vector3(cos(a) * 0.19, 0.03, sin(a) * 0.19)
		_rod(last, next, 0.02 - i * 0.002, fur.darkened(0.15) if i < 4 else CREAM, 6)
		last = next


func _front_table(at: Vector3) -> void:
	_wall(at + Vector3(-1.1, 0, -0.6), at + Vector3(1.1, 0.95, 0.6))
	_table(at + Vector3(-1.1, 0, -0.6), at + Vector3(1.1, 0.78, 0.6))
	for i in 10:
		_pile(at + Vector3(-1.0 + (i % 5) * 0.42, 0.78, -0.45 + (i / 5) * 0.55), 1 + (i * 5) % 4)
	_box(at + Vector3(-0.2, 0.78, -0.03), at + Vector3(0.2, 1.05, 0.0), CREAM)
	_letters("Washed ashore", at + Vector3(0.0, 0.9, -0.035), 0.06, DARK_OAK, 0.0, 0.0, &"script")


## Wide, shallow drawers for charts, and the one of secrets under glass on top.
func _chart_chest() -> void:
	var low := Vector3(-4.6, 0, 5.75)
	var high := Vector3(-1.9, 0.92, 6.75)
	_block(low, high, OAK.darkened(0.1))
	for i in 5:
		_box(Vector3(low.x + 0.06, 0.08 + i * 0.165, low.z - 0.015), Vector3(high.x - 0.06, 0.225 + i * 0.165, low.z), OAK.lightened(0.04), 11, 32)
		for x: float in [-4.1, -2.55]:
			_box(Vector3(x, 0.14 + i * 0.165, low.z - 0.035), Vector3(x + 0.16, 0.165 + i * 0.165, low.z - 0.015), BRASS)
	_box(Vector3(-3.7, 0.92, 5.85), Vector3(-2.3, 0.926, 6.6), Color(0.76, 0.70, 0.54))
	_box(Vector3(-3.3, 0.926, 6.05), Vector3(-2.8, 0.929, 6.42), Color(0.44, 0.54, 0.44))
	_box(Vector3(-2.9, 0.926, 5.95), Vector3(-2.6, 0.929, 6.15), Color(0.44, 0.54, 0.44))
	for i in 5:
		_box(Vector3(-3.55 + i * 0.26, 0.929, 5.95 + (i * 7 % 5) * 0.12), Vector3(-3.51 + i * 0.26, 0.932, 5.99 + (i * 7 % 5) * 0.12), Color(0.66, 0.14, 0.10))
	for i in 4:  # rolled ones in a basket at its side
		_rod(Vector3(-4.35 + i * 0.1, 0.92, 6.4), Vector3(-4.38 + i * 0.12, 0.98 + i * 0.03, 5.9), 0.03, CREAM.darkened(0.06 * i), 8)
	_globe(Vector3(-1.4, 0, 7.2))


## An armchair between the last shelf and the wall, a lamp, a blanket, and a cup that is still warm.
func _corner(back: float) -> void:
	var at := BookShop.CORNER
	_box(Vector3(-_half + 0.4, 0.012, 9.9), Vector3(-4.7, 0.026, back - 0.4), Color(0.34, 0.14, 0.12), 11, 63 - 8)
	_turned(at, 0.0, func() -> void:
		_box(Vector3(-0.36, 0.12, -0.3), Vector3(0.36, 0.42, 0.4), Color(0.42, 0.28, 0.16))
		_box(Vector3(-0.36, 0.42, 0.26), Vector3(0.36, 1.05, 0.42), Color(0.42, 0.28, 0.16))
		for x: float in [-0.42, 0.32]:
			_box(Vector3(x, 0.12, -0.3), Vector3(x + 0.1, 0.62, 0.42), Color(0.36, 0.23, 0.13))
		_box(Vector3(-0.37, 0.8, 0.22), Vector3(0.1, 1.07, 0.44), Color(0.60, 0.52, 0.34)))
	_block(Vector3(at.x - 1.05, 0, at.z - 0.1), Vector3(at.x - 0.6, 0.55, at.z + 0.35), PINE)
	_lamp_stand(Vector3(at.x - 0.9, 0.55, at.z + 0.2))
	_drum(Vector3(at.x - 0.72, 0.55, at.z), 0.04, 0.08, TEAL, 10)
	_shelving(Vector3(-4.3, 0, 8.6), 180.0, 2.4, 2.2, 0.34, 5, DARK_OAK, _spines)


func _ladder(foot: Vector3) -> void:
	for z: float in [-0.22, 0.22]:
		_rod(foot + Vector3(0, 0, z), foot + Vector3(-0.5, 2.75, z), 0.024, OAK, 6)
	for i in 8:
		var part := (i + 1) / 9.0
		_rod(foot + Vector3(-0.5 * part, 2.75 * part, -0.22), foot + Vector3(-0.5 * part, 2.75 * part, 0.22), 0.016, OAK, 5)
	_wall(foot + Vector3(-0.3, 0, -0.26), foot + Vector3(0.05, 1.6, 0.26))


func _stove(at: Vector3) -> void:
	_wall(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 1.1, 0.3))
	_drum(at + Vector3(0, 0.14, 0), 0.26, 0.72, IRON, 14, 0.22)
	_drum(at + Vector3(0, 0.86, 0), 0.28, 0.05, IRON.lightened(0.08), 14)
	for i in 3:
		var a := TAU * i / 3.0
		_rod(at + Vector3(cos(a) * 0.18, 0, sin(a) * 0.18), at + Vector3(cos(a) * 0.16, 0.16, sin(a) * 0.16), 0.02, IRON, 5)
	_rod(at + Vector3(0, 0.9, 0.05), at + Vector3(0, _tall, 0.05), 0.07, IRON, 10)
	_glow_box(at + Vector3(-0.1, 0.34, -0.262), at + Vector3(0.1, 0.44, -0.25), Color(1.0, 0.45, 0.16), 2.2)
	_drum(at + Vector3(0.05, 0.91, 0), 0.1, 0.13, RUST, 12, 0.07)
