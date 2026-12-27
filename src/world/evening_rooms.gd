class_name EveningRooms
extends PublicRooms
## Three rooms for an evening out: Third Bell Noodles, the Sundry Arcade and Ostler Barbers. Room space is that of Interiors.

const EVENING: Array[StringName] = [&"noodles", &"arcade", &"barber"]
const LACQUER := Color(0.44, 0.12, 0.08)
const PAPER := Color(1.0, 0.72, 0.42)
const PLUM := Color(0.15, 0.08, 0.17)
const NEON := [Color(1.0, 0.36, 0.30), Color(0.25, 0.95, 0.85), Color(1.0, 0.72, 0.25), Color(0.72, 0.45, 1.0)]


func _fit_out() -> void:
	match kind(_lot.place):
		&"noodles": _noodles()
		&"arcade": _arcade()
		&"barber": _barber()


## Lettering in the room. A turn of 0 is read by someone who walks in.
func _letters(text: String, at: Vector3, height: float, colour: Color, shine := 0.0, degrees := 0.0, face := &"strong") -> void:
	_parts.words.append([text, _xf * Transform3D(Basis(Vector3.UP, PI + deg_to_rad(degrees)), at), height, colour, shine, face])


## Something round that shines by itself.
func _glow_drum(at: Vector3, radius: float, tall: float, colour: Color, day: float, night: float, top := -1.0, sides := 12) -> void:
	var from := _parts.glow.points.size()
	_parts.glow.column(Transform3D(_xf.basis, _xf * at), radius, radius if top < 0.0 else top, 0.0, tall, sides, colour, true)
	for i in range(from, _parts.glow.points.size()):
		_parts.glow.uvs[i] = Vector2(day, night)


# --- Third Bell Noodles ------------------------------------------------------------------------------------------

func _noodles() -> void:
	_shell(Color(0.34, 0.22, 0.15))
	var back := _deep - 0.02
	for i in 5:  # beams
		_box(Vector3(-_half, _tall - 0.18, 1.2 + i * 2.1), Vector3(_half, _tall, 1.38 + i * 2.1), DARK_OAK)
	# The long counter, with a raised shelf for finished bowls.
	var z := 6.4
	_wall(Vector3(-1.6, 0, z), Vector3(_half, 1.04, z + 0.62))
	_box(Vector3(-1.6, 0, z + 0.06), Vector3(_half, 0.98, z + 0.6), LACQUER)
	for i in 15:
		_box(Vector3(-1.52 + i * 0.54, 0.1, z + 0.035), Vector3(-1.06 + i * 0.54, 0.9, z + 0.06), DARK_OAK, 11, 32)
	_box(Vector3(-1.7, 0.98, z - 0.12), Vector3(_half, 1.05, z + 0.66), PINE)
	_box(Vector3(-1.6, 1.05, z + 0.42), Vector3(_half, 1.09, z + 0.66), OAK)
	for x: float in [-0.6, 0.6, 3.4, 4.6, 5.8]:
		_high_stool(Vector3(x, 0, z - 0.55))
	for x: float in [0.0, 1.2, 2.9, 4.0, 5.2]:
		_drum(Vector3(x, 1.05, z + 0.12), 0.035, 0.13, TEAL, 8)  # sticks in a pot
		for k in 5:
			_rod(Vector3(x, 1.12, z + 0.12), Vector3(x - 0.03 + 0.015 * k, 1.29, z + 0.10 + 0.012 * (k % 3)), 0.004, PINE, 3)
		_drum(Vector3(x + 0.12, 1.05, z + 0.14), 0.03, 0.09, RUST, 8, 0.018)
	for i in 6:
		_noodle_bowl(Vector3(-1.3 + i * 0.19, 1.09, z + 0.54), CREAM if i % 2 else TEAL, false)
	# The three bells, on their beam over the counter.
	_box(Vector3(0.9, 2.42, z + 0.2), Vector3(3.1, 2.54, z + 0.32), DARK_OAK)
	for x: float in [0.95, 2.97]:
		_rod(Vector3(x + 0.04, 2.5, z + 0.26), Vector3(x + 0.04, _tall, z + 0.26), 0.014, IRON, 5)
	for i in 3:
		var hub := Vector3(1.4 + i * 0.6, 2.12, z + 0.26)
		var size: float = [0.85, 1.0, 1.25][i]
		_drum(hub, 0.13 * size, 0.05, BRASS, 14, 0.105 * size)
		_drum(hub + Vector3.UP * 0.05, 0.105 * size, 0.13, BRASS, 14, 0.055 * size)
		_rod(hub + Vector3.UP * 0.16, hub + Vector3.UP * 0.32, 0.01, IRON, 5)
		_rod(hub + Vector3.DOWN * 0.02, hub + Vector3.DOWN * 0.16, 0.006, RUST, 4)
	# Sailcloth strips hang at the kitchen's edge.
	for i in 13:
		var x := 3.45 + i * 0.235
		_box(Vector3(x, 2.28 + 0.03 * (i % 3), z + 0.5), Vector3(x + 0.22, 2.84, z + 0.512), LACQUER if i % 4 != 2 else CREAM, 11, 48)
	_rod(Vector3(3.4, 2.84, z + 0.5), Vector3(_half, 2.84, z + 0.5), 0.02, DARK_OAK)
	# The kitchen: a range with three great pots, a hood, and bowls in piles.
	_wall(Vector3(-0.2, 0, back - 0.8), Vector3(5.4, 0.86, back))
	_box(Vector3(-0.2, 0, back - 0.8), Vector3(5.4, 0.82, back), STEEL)
	_box(Vector3(-0.24, 0.82, back - 0.84), Vector3(5.4, 0.88, back), IRON)
	for i in 3:
		var hub := Vector3(0.6 + i * 1.7, 0.88, back - 0.42)
		_drum(hub, 0.36, 0.5, STEEL if i < 2 else PINE, 18)
		_drum(hub + Vector3.UP * 0.44, 0.33, 0.065, [Color(0.72, 0.56, 0.30), Color(0.60, 0.13, 0.05), Color(0.80, 0.70, 0.50)][i], 18)
		_parts.light(_xf, hub + Vector3(-0.3, -0.04, -0.41), hub + Vector3(0.3, -0.015, -0.4), Color(1.0, 0.42, 0.12), 2.4, 3.0, 32)
		for side: float in [-1.0, 1.0]:
			_rod(hub + Vector3(side * 0.36, 0.38, -0.08), hub + Vector3(side * 0.44, 0.38, 0.08), 0.014, IRON, 5)
		_rod(hub + Vector3(0.1, 0.4, -0.1), hub + Vector3(0.3, 0.86, -0.22), 0.012, PINE, 5)
	_box(Vector3(-0.1, 2.0, back - 0.95), Vector3(5.3, 2.1, back), STEEL)
	_box(Vector3(0.2, 2.1, back - 0.75), Vector3(5.0, 2.6, back), Color(0.42, 0.44, 0.45))
	_box(Vector3(2.2, 2.6, back - 0.55), Vector3(3.0, _tall, back - 0.05), Color(0.42, 0.44, 0.45))
	_shelving(Vector3(_half - 0.62, 0, back), 0.0, 1.1, 2.1, 0.4, 5, DARK_OAK, func(y: float, x0: float, x1: float, depth: float) -> void:
		var x := x0 + 0.1
		while x < x1:
			for k in _random.randi_range(1, 4):
				_drum(Vector3(x, y + k * 0.035, -depth * 0.5), 0.06, 0.05, [CREAM, TEAL, LACQUER][k % 3], 10, 0.09)
			x += 0.21)
	_shelving(Vector3(-0.95, 0, back), 0.0, 1.2, 2.1, 0.4, 5, DARK_OAK, _tins([RUST, CREAM, BRASS, TEAL]))
	_block(Vector3(-2.02, 0, z), Vector3(-1.9, 2.3, back), LACQUER)  # the kitchen's end wall
	_box(Vector3(-2.06, 2.3, z - 0.04), Vector3(-1.86, 2.38, back), DARK_OAK)
	# What there is, chalked up beside the kitchen.
	_box(Vector3(-5.9, 1.2, back - 0.05), Vector3(-2.5, 2.75, back), DARK_OAK)
	_box(Vector3(-5.8, 1.28, back - 0.06), Vector3(-2.6, 2.67, back - 0.05), Color(0.07, 0.10, 0.09))
	_letters("THIRD BELL", Vector3(-4.2, 2.42, back - 0.07), 0.24, Color(0.93, 0.80, 0.52), 0.0, 0.0, &"title")
	for i in NoodleBar.DISHES.size():
		var dish: Dictionary = NoodleBar.DISHES.values()[i]
		_letters("%s   %d" % [dish.title, dish.price], Vector3(-4.2, 2.1 - i * 0.2, back - 0.07), 0.115, Color(0.86, 0.88, 0.82), 0.0, 0.0, &"script")
	# Booths along the right wall.
	for at: float in [2.2, 4.7, 7.2]:
		_booth(at, Color(0.17, 0.30, 0.30))
		_noodle_bowl(Vector3(-_half + 1.0, 0.75, at + 0.12), CREAM, true)
	# A long table for whoever comes in from the cranes, with benches.
	_block(Vector3(1.9, 0.70, 3.2), Vector3(4.9, 0.77, 3.95), PINE)
	for x: float in [2.0, 4.65]:
		_block(Vector3(x, 0, 3.3), Vector3(x + 0.14, 0.7, 3.85), DARK_OAK)
	for side: float in [2.72, 4.2]:
		_block(Vector3(2.0, 0.40, side), Vector3(4.8, 0.45, side + 0.28), PINE)
		for x: float in [2.15, 4.5]:
			_box(Vector3(x, 0, side + 0.04), Vector3(x + 0.1, 0.4, side + 0.24), DARK_OAK)
	_noodle_bowl(Vector3(3.0, 0.77, 3.42), TEAL, true)
	_noodle_bowl(Vector3(4.1, 0.77, 3.72), CREAM, true)
	# A shelf along the window, to eat at and watch the street.
	_block(Vector3(2.4, 0.98, 0.72), Vector3(6.2, 1.04, 1.1), PINE)
	for x: float in [2.5, 4.3, 6.05]:
		_rod(Vector3(x, 0, 0.9), Vector3(x, 0.98, 0.9), 0.03, IRON, 8)
	for x: float in [3.0, 4.3, 5.6]:
		_high_stool(Vector3(x, 0, 1.55))
	_noodle_bowl(Vector3(5.6, 1.04, 0.92), LACQUER, true)
	# Three ships in frames, whose bells these are.
	for i in 3:
		var at := 2.4 + i * 1.05
		_box(Vector3(_half - 0.035, 1.6, at), Vector3(_half, 2.2, at + 0.86), DARK_OAK)
		_box(Vector3(_half - 0.04, 1.64, at + 0.04), Vector3(_half - 0.035, 2.16, at + 0.82), Color(0.62, 0.64, 0.56))
		_box(Vector3(_half - 0.044, 1.76, at + 0.14), Vector3(_half - 0.04, 1.84, at + 0.72), IRON)
		_box(Vector3(_half - 0.044, 1.84, at + 0.3 + 0.08 * i), Vector3(_half - 0.04, 1.98, at + 0.44 + 0.08 * i), LACQUER)
	_box(Vector3(-0.9, 0.012, 0.45), Vector3(0.9, 0.028, 1.4), Color(0.24, 0.17, 0.10), 11, 63 - 8)
	for spot: Array in [[-4.8, 2.2, 0], [-4.8, 4.7, 1], [-4.8, 7.2, 0], [0.2, 2.6, 1], [3.4, 3.6, 0], [-0.3, 5.6, 0], [4.4, 5.6, 1], [2.6, 8.4, 0]]:
		_paper_lamp(spot[0], spot[1], 0.95, spot[2] == 1)


func _noodle_bowl(at: Vector3, colour: Color, full: bool) -> void:
	_drum(at, 0.045, 0.075, colour, 12, 0.095)
	if full:
		_drum(at + Vector3.UP * 0.06, 0.082, 0.008, Color(0.66, 0.40, 0.16), 12)
		for k in 4:
			_rod(at + Vector3(-0.05 + 0.03 * k, 0.07, -0.04), at + Vector3(-0.04 + 0.025 * k, 0.074, 0.05), 0.006, Color(0.90, 0.80, 0.55), 3)


## A table for two or four between high-backed benches, against the right wall.
func _booth(at: float, cloth: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var seat := at + side * 0.78
		_block(Vector3(-_half + 0.03, 0, seat - 0.26), Vector3(-_half + 1.75, 0.46, seat + 0.26), cloth)
		var spine := seat + side * 0.26
		_block(Vector3(-_half + 0.03, 0, minf(spine, spine + side * 0.1)), Vector3(-_half + 1.8, 1.25, maxf(spine, spine + side * 0.1)), DARK_OAK)
		_box(Vector3(-_half + 0.1, 0.56, minf(spine - side * 0.07, spine)), Vector3(-_half + 1.7, 1.15, maxf(spine - side * 0.07, spine)), cloth.lightened(0.05))
	_block(Vector3(-_half + 0.05, 0.70, at - 0.34), Vector3(-_half + 1.55, 0.75, at + 0.34), PINE)
	_rod(Vector3(-_half + 1.2, 0, at), Vector3(-_half + 1.2, 0.7, at), 0.035, IRON, 8)


## A round lamp of oiled paper over hoops.
func _paper_lamp(x: float, z: float, drop: float, red: bool) -> void:
	var y := _tall - drop
	_rod(Vector3(x, y + 0.36, z), Vector3(x, _tall, z), 0.008, IRON, 4)
	var tint := Color(1.0, 0.34, 0.16) if red else PAPER
	var last := 0.1
	for k in 4:
		var next: float = [0.19, 0.21, 0.19, 0.1][k]
		_glow_drum(Vector3(x, y + k * 0.09, z), last, 0.09, tint, 1.1, 1.7, next)
		_drum(Vector3(x, y + k * 0.09 - 0.004, z), last + 0.004, 0.008, DARK_OAK, 12)
		last = next
	_lamps.append(Vector3(x, y - 0.05, z))


# --- Sundry Arcade -----------------------------------------------------------------------------------------------

func _arcade() -> void:
	_shell(Color(0.07, 0.05, 0.09))
	var back := _deep - 0.02
	for i in 6:  # lines of light under the ceiling, and one round the walls
		var z := 1.4 + i * 2.3
		_box(Vector3(-_half + 0.6, _tall - 0.1, z - 0.05), Vector3(_half - 0.6, _tall, z + 0.05), IRON)
		_parts.light(_xf, Vector3(-_half + 0.7, _tall - 0.13, z - 0.02), Vector3(_half - 0.7, _tall - 0.1, z + 0.02), NEON[i % 4], 1.2, 1.6, 8 + 16 + 32)
	for side: float in [-1.0, 1.0]:
		var x := side * (_half - 0.03)
		_parts.light(_xf, Vector3(minf(x, x - side * 0.03), 2.56, 1.0), Vector3(maxf(x, x - side * 0.03), 2.6, back - 0.4), NEON[0 if side < 0.0 else 1], 1.6, 2.2)
	_parts.light(_xf, Vector3(-_half + 0.4, 2.56, back - 0.06), Vector3(1.6, 2.6, back - 0.03), NEON[3], 1.6, 2.2)
	# Machines down both walls and in an island on the right.
	var colours := [Color(0.62, 0.16, 0.12), Color(0.10, 0.28, 0.40), Color(0.58, 0.42, 0.10), Color(0.16, 0.36, 0.24), Color(0.34, 0.14, 0.38)]
	for i in 9:
		_cabinet(Vector3(-_half + 0.46, 0, 2.6 + i * 1.12), -90.0, colours[i % 5], i)
	for i in 6:
		_cabinet(Vector3(_half - 0.46, 0, 2.6 + i * 1.12), 90.0, colours[(i + 2) % 5], i + 9)
	for i in 4:
		_cabinet(Vector3(-5.85, 0, 3.4 + i * 1.0), 90.0, colours[(i + 3) % 5], i + 15)
		_cabinet(Vector3(-5.0, 0, 3.4 + i * 1.0), -90.0, colours[(i + 1) % 5], i + 19)
	# The two the island is proud of, on a step of their own, facing the door.
	_box(Vector3(-3.9, 0.0, 9.35), Vector3(0.5, 0.05, 11.3), PLUM)
	_parts.light(_xf, Vector3(-3.9, 0.015, 9.33), Vector3(0.5, 0.035, 9.35), NEON[1], 1.8, 2.4, 32)
	_great_cabinet(Vector3(-2.8, 0.05, 10.2), Color(0.08, 0.26, 0.32), "SKERRY", NEON[1])
	_great_cabinet(Vector3(-0.7, 0.05, 10.2), Color(0.48, 0.20, 0.08), "DEADWEIGHT", NEON[2])
	# An air table for two, and a glass table where coins are pushed about.
	_block(Vector3(5.6, 0.0, 3.2), Vector3(6.9, 0.8, 5.6), Color(0.10, 0.12, 0.20))
	_box(Vector3(5.7, 0.8, 3.3), Vector3(6.8, 0.82, 5.5), Color(0.82, 0.86, 0.88), 11, 4)
	_box(Vector3(5.7, 0.82, 4.38), Vector3(6.8, 0.825, 4.42), NEON[0], 11, 4)
	for x: float in [5.6, 6.82]:
		_box(Vector3(x, 0.8, 3.2), Vector3(x + 0.08, 0.88, 5.6), colours[0])
	_drum(Vector3(6.1, 0.82, 3.7), 0.05, 0.05, NEON[0], 12)
	_drum(Vector3(6.4, 0.82, 5.1), 0.05, 0.05, NEON[1], 12)
	_block(Vector3(5.7, 0.0, 7.2), Vector3(7.1, 0.86, 8.4), colours[1])
	_box(Vector3(5.8, 0.86, 7.3), Vector3(7.0, 0.88, 8.3), BRASS, 11, 4)
	for i in 34:
		_drum(Vector3(5.9 + 0.13 * (i % 9) + _random.randf_range(-0.03, 0.03), 0.88 + 0.006 * (i % 3), 7.4 + 0.19 * (i / 9) + _random.randf_range(-0.05, 0.05)), 0.03, 0.006, BRASS.lightened(0.2), 8)
	for edge: Array in [[Vector3(7.1, 0.86, 7.2), Vector3(5.7, 0.86, 7.2)], [Vector3(5.7, 0.86, 8.4), Vector3(7.1, 0.86, 8.4)], [Vector3(5.7, 0.86, 7.2), Vector3(5.7, 0.86, 8.4)], [Vector3(7.1, 0.86, 8.4), Vector3(7.1, 0.86, 7.2)]]:
		_pane(edge[0], edge[1], Vector3.UP * 0.4)
	# Pim's counter, and the shelf everybody saves tickets for.
	var z := 11.4
	_wall(Vector3(2.4, 0, z), Vector3(_half, 1.05, z + 0.6))
	_box(Vector3(2.4, 0, z + 0.04), Vector3(_half, 1.0, z + 0.6), PLUM.lightened(0.06))
	for i in 12:
		_box(Vector3(2.5 + i * 0.7, 0.12, z + 0.02), Vector3(3.1 + i * 0.7, 0.9, z + 0.04), colours[i % 5].darkened(0.2), 11, 32)
	_box(Vector3(2.32, 1.0, z - 0.06), Vector3(_half, 1.07, z + 0.66), OAK)
	_parts.light(_xf, Vector3(2.4, 0.96, z - 0.03), Vector3(_half, 0.985, z - 0.01), NEON[2], 1.8, 2.4, 8 + 32)
	_box(Vector3(7.0, 1.07, z + 0.14), Vector3(7.44, 1.32, z + 0.5), TEAL)
	_drum(Vector3(4.3, 1.07, z + 0.3), 0.1, 0.16, BRASS, 14)  # tickets on a spool
	_shelving(Vector3(5.6, 0, back), 0.0, 6.0, 2.4, 0.4, 5, PLUM.lightened(0.1), _prizes)
	for i in 4:
		_parts.light(_xf, Vector3(2.7, 0.68 + i * 0.56, back - 0.39), Vector3(8.5, 0.69 + i * 0.56, back - 0.37), Color(1.0, 0.78, 0.5), 1.3, 1.6, 8 + 32)
	_letters("PRIZES", Vector3(5.6, 2.95, back - 0.05), 0.42, NEON[2], 1.0)
	_letters("SUNDRY", Vector3(-_half + 3.1, 3.1, back - 0.05), 0.55, NEON[0], 1.1, 0.0, &"title")
	# Change, by the door, and a bench for those who are out of it.
	_block(Vector3(3.6, 0, 0.5), Vector3(4.4, 1.5, 0.95), colours[2])
	_parts.light(_xf, Vector3(3.7, 1.1, 0.95), Vector3(4.3, 1.4, 0.96), NEON[2], 1.6, 2.0, 16)
	_box(Vector3(3.85, 0.7, 0.95), Vector3(4.15, 0.86, 0.99), STEEL)
	_block(Vector3(-3.6, 0.0, 0.6), Vector3(-1.6, 0.44, 1.1), Color(0.40, 0.12, 0.14))
	for spot: Array in [[-7.4, 4.5], [-7.4, 9.5], [-1.8, 5.0], [-1.8, 9.0], [3.8, 5.0], [6.2, 10.6], [8.4, 6.0]]:
		_lamps.append(Vector3(spot[0], _tall - 0.2, spot[1]))


func _prizes(y: float, x0: float, x1: float, depth: float) -> void:
	var x := x0 + 0.12
	while x < x1 - 0.1:
		var at := Vector3(x, y, -depth * 0.5)
		match _random.randi_range(0, 3):
			0:  # a tin ferry
				_box(at + Vector3(-0.1, 0.0, -0.035), at + Vector3(0.1, 0.05, 0.035), RUST)
				_box(at + Vector3(-0.05, 0.05, -0.025), at + Vector3(0.05, 0.1, 0.025), CREAM)
				_drum(at + Vector3(0.0, 0.1, 0.0), 0.012, 0.05, IRON, 6)
			1:  # a glass float
				_drum(at, 0.03, 0.05, Color(0.16, 0.46, 0.36), 10, 0.07)
				_drum(at + Vector3.UP * 0.05, 0.07, 0.06, Color(0.20, 0.52, 0.42), 10, 0.025)
			2:
				_box(at + Vector3(-0.07, 0, -0.06), at + Vector3(0.07, 0.17, 0.06), [TEAL, RUST, BRASS, PLUM.lightened(0.3)][_random.randi_range(0, 3)])
			3:  # a stuffed something
				var fur: Color = [Color(0.60, 0.44, 0.28), Color(0.62, 0.66, 0.68), Color(0.70, 0.40, 0.30)][_random.randi_range(0, 2)]
				_drum(at, 0.055, 0.1, fur, 9, 0.065)
				_drum(at + Vector3.UP * 0.1, 0.05, 0.08, fur, 9, 0.03)
		x += _random.randf_range(0.2, 0.32)


## A machine with its screen toward -z before turning; at is the middle of its foot.
func _cabinet(at: Vector3, degrees: float, colour: Color, number: int) -> void:
	_turned(at, degrees, func() -> void:
		_wall(Vector3(-0.36, 0, -0.42), Vector3(0.36, 1.85, 0.42))
		_box(Vector3(-0.34, 0.0, -0.36), Vector3(0.34, 0.88, 0.4), colour.darkened(0.25))
		for side: float in [-1.0, 1.0]:
			_box(Vector3(minf(side * 0.36, side * 0.32), 0.0, -0.40), Vector3(maxf(side * 0.36, side * 0.32), 1.85, 0.42), colour)
		_box(Vector3(-0.33, 0.88, -0.42), Vector3(0.33, 0.95, 0.0), IRON)  # the panel she would lean on
		_drum(Vector3(-0.16, 0.95, -0.24), 0.03, 0.015, colour.lightened(0.3), 8)
		_rod(Vector3(-0.16, 0.96, -0.24), Vector3(-0.16, 1.05, -0.25), 0.008, STEEL, 5)
		_drum(Vector3(-0.16, 1.04, -0.25), 0.022, 0.035, [RUST, BRASS, TEAL][number % 3], 8)
		for k in 3:
			_drum(Vector3(0.04 + k * 0.08, 0.95, -0.24 + 0.02 * (k % 2)), 0.02, 0.015, [Color(0.8, 0.2, 0.15), Color(0.85, 0.7, 0.2), Color(0.2, 0.6, 0.5)][k], 8)
		_box(Vector3(-0.32, 0.95, -0.02), Vector3(0.32, 1.56, 0.4), Color(0.03, 0.03, 0.04))
		_picture(number)
		_box(Vector3(-0.33, 1.56, -0.30), Vector3(0.33, 1.85, 0.4), colour.darkened(0.3))
		_parts.light(_xf, Vector3(-0.29, 1.60, -0.31), Vector3(0.29, 1.81, -0.30), NEON[number % 4], 1.0, 1.4, 32)
		_box(Vector3(-0.2, 1.67 + 0.02 * (number % 3), -0.316), Vector3(0.2, 1.73 + 0.02 * (number % 3), -0.312), PLUM, 11, 32))


## A game in full swing, each machine its own: ground, things on it, and a score.
func _picture(number: int) -> void:
	var z := -0.03
	var ground: Color = [Color(0.05, 0.10, 0.22), Color(0.16, 0.05, 0.14), Color(0.04, 0.16, 0.13), Color(0.16, 0.10, 0.04)][number % 4]
	_parts.light(_xf, Vector3(-0.28, 1.0, z), Vector3(0.28, 1.5, z + 0.01), ground, 1.1, 1.3, 32)
	var spots := RandomNumberGenerator.new()
	spots.seed = 77 + number
	for k in 9:
		var x := spots.randf_range(-0.25, 0.2)
		var y := 1.03 + 0.045 * spots.randi_range(0, 8)
		var wide := 0.02 * spots.randi_range(1, 4)
		_parts.light(_xf, Vector3(x, y, z - 0.004), Vector3(minf(x + wide, 0.27), y + 0.025, z), NEON[spots.randi_range(0, 3)], 1.8, 2.2, 32)
	_parts.light(_xf, Vector3(0.08, 1.455, z - 0.004), Vector3(0.25, 1.48, z), Color(1.0, 0.95, 0.8), 1.8, 2.2, 32)


## Skerry and Deadweight: half as big again, with a lit name.
func _great_cabinet(at: Vector3, colour: Color, name: String, shine: Color) -> void:
	_turned(at, 0.0, func() -> void:
		_wall(Vector3(-0.62, 0, -0.55), Vector3(0.62, 2.3, 0.6))
		_box(Vector3(-0.58, 0, -0.46), Vector3(0.58, 0.9, 0.58), colour.darkened(0.3))
		for side: float in [-1.0, 1.0]:
			_box(Vector3(minf(side * 0.62, side * 0.56), 0, -0.55), Vector3(maxf(side * 0.62, side * 0.56), 2.3, 0.6), colour)
			_parts.light(_xf, Vector3(minf(side * 0.6, side * 0.58), 0.1, -0.56), Vector3(maxf(side * 0.6, side * 0.58), 2.2, -0.55), shine, 1.6, 2.2, 32)
		_box(Vector3(-0.56, 0.9, -0.54), Vector3(0.56, 0.98, 0.0), IRON)
		_rod(Vector3(-0.2, 0.98, -0.32), Vector3(-0.2, 1.12, -0.33), 0.012, STEEL, 6)
		_drum(Vector3(-0.2, 1.1, -0.33), 0.034, 0.05, shine.darkened(0.2), 10)
		for k in 2:
			_drum(Vector3(0.1 + k * 0.16, 0.98, -0.3), 0.04, 0.02, shine, 10)
		_box(Vector3(-0.56, 0.98, 0.0), Vector3(0.56, 1.84, 0.58), Color(0.03, 0.03, 0.04))
		_parts.light(_xf, Vector3(-0.5, 1.04, -0.015), Vector3(0.5, 1.78, 0.0), Color(0.04, 0.16, 0.20) if name == "SKERRY" else Color(0.20, 0.10, 0.05), 1.3, 1.5, 32)
		if name == "SKERRY":
			for k in 6:
				var x := -0.42 + 0.15 * k
				var y := 1.2 + 0.09 * ((k * 3) % 5)
				_parts.light(_xf, Vector3(x, y, -0.02), Vector3(x + 0.09, y + 0.05, -0.015), Color(0.50, 0.62, 0.60), 1.6, 1.8, 32)
			_parts.light(_xf, Vector3(-0.05, 1.1, -0.022), Vector3(0.03, 1.2, -0.015), NEON[0], 2.0, 2.4, 32)
		else:
			_parts.light(_xf, Vector3(-0.36, 1.12, -0.02), Vector3(0.36, 1.18, -0.015), Color(0.62, 0.66, 0.64), 1.6, 1.8, 32)
			for k in 7:
				_parts.light(_xf, Vector3(-0.32 + 0.1 * (k % 5), 1.18 + 0.08 * (k / 5), -0.02), Vector3(-0.24 + 0.1 * (k % 5), 1.25 + 0.08 * (k / 5), -0.015), NEON[[2, 0, 1][k % 3]], 1.7, 2.0, 32)
		_box(Vector3(-0.57, 1.84, -0.42), Vector3(0.57, 2.3, 0.58), colour.darkened(0.45))
		_letters(name, Vector3(0, 2.07, -0.43), 0.10 if name.length() > 7 else 0.19, shine, 1.2, 0.0, &"title"))


# --- Ostler Barbers ----------------------------------------------------------------------------------------------

func _barber() -> void:
	_shell(Color(0.80, 0.78, 0.72))
	var back := _deep - 0.02
	# Three chairs before their mirrors along the left wall.
	for i in 3:
		var at := 2.1 + i * 1.85
		_box(Vector3(_half - 0.06, 1.0, at - 0.6), Vector3(_half, 2.35, at + 0.6), DARK_OAK)
		_box(Vector3(_half - 0.07, 1.06, at - 0.54), Vector3(_half - 0.06, 2.29, at + 0.54), Color(0.62, 0.69, 0.71), 11, 63)
		_box(Vector3(_half - 0.075, 1.1, at + 0.34), Vector3(_half - 0.07, 2.25, at + 0.37), Color(0.80, 0.86, 0.88))  # a line of light in the glass
		_block(Vector3(_half - 0.4, 0.80, at - 0.7), Vector3(_half - 0.03, 0.86, at + 0.7), CREAM)
		_box(Vector3(_half - 0.36, 0.45, at - 0.62), Vector3(_half - 0.03, 0.80, at + 0.62), DARK_OAK)
		for k in 6:
			var z := at - 0.5 + k * 0.19
			match (k + i) % 3:
				0: _bottle(Vector3(_half - 0.2, 0.86, z), 0.24, BOTTLE[(k + i * 2) % BOTTLE.size()])
				1: _drum(Vector3(_half - 0.2, 0.86, z), 0.04, 0.1, TEAL, 10)
				2:
					_drum(Vector3(_half - 0.2, 0.86, z), 0.035, 0.06, CREAM, 10)
					_rod(Vector3(_half - 0.2, 0.9, z), Vector3(_half - 0.17, 1.06, z + 0.03), 0.008, OAK, 5)
		_parts.light(_xf, Vector3(_half - 0.09, 2.40, at - 0.5), Vector3(_half - 0.03, 2.46, at + 0.5), Color(1.0, 0.88, 0.70), 2.2, 2.6)
		_barber_chair(Vector3(3.55, 0, at), [RUST, TEAL, Color(0.20, 0.12, 0.09)][i])
	# The till, and behind it what the shop has sold since the pilots.
	_block(Vector3(-1.3, 0, 6.25), Vector3(1.3, 1.0, 6.8), DARK_OAK)
	for i in 4:
		_box(Vector3(-1.22 + i * 0.63, 0.12, 6.23), Vector3(-0.68 + i * 0.63, 0.88, 6.25), OAK, 11, 32)
	_box(Vector3(-1.38, 1.0, 6.19), Vector3(1.38, 1.06, 6.86), CREAM)
	_box(Vector3(0.6, 1.06, 6.35), Vector3(1.05, 1.32, 6.7), BRASS)
	_box(Vector3(0.66, 1.32, 6.5), Vector3(0.99, 1.5, 6.56), IRON)
	_box(Vector3(-0.9, 1.06, 6.4), Vector3(-0.5, 1.08, 6.7), CREAM.darkened(0.1))
	_shelving(Vector3(0.0, 0, back), 0.0, 3.4, 2.3, 0.34, 6, DARK_OAK, func(y: float, x0: float, x1: float, depth: float) -> void:
		var x := x0 + 0.06
		while x < x1 - 0.05:
			_bottle(Vector3(x, y, -depth * 0.5), _random.randf_range(0.16, 0.26), BOTTLE[_random.randi_range(0, BOTTLE.size() - 1)])
			x += _random.randf_range(0.1, 0.16))
	_letters("OSTLER", Vector3(0, 2.72, back - 0.03), 0.36, Color(0.46, 0.13, 0.10), 0.0, 0.0, &"title")
	_letters("three generations, one pair of scissors", Vector3(0, 2.45, back - 0.03), 0.11, DARK_OAK, 0.0, 0.0, &"script")
	# Basins at the back, under a tap each.
	_block(Vector3(2.7, 0, back - 0.6), Vector3(4.9, 0.84, back), CREAM)
	for x: float in [3.3, 4.3]:
		_drum(Vector3(x, 0.84, back - 0.32), 0.24, 0.05, WHITE, 18, 0.26)
		_drum(Vector3(x, 0.87, back - 0.32), 0.21, 0.022, Color(0.40, 0.46, 0.46), 18)
		_rod(Vector3(x, 0.86, back - 0.06), Vector3(x, 1.12, back - 0.06), 0.014, BRASS, 6)
		_rod(Vector3(x, 1.12, back - 0.06), Vector3(x, 1.08, back - 0.26), 0.014, BRASS, 6)
	# A bench to wait on, with papers, a stand for coats, and the ships in bottles.
	_block(Vector3(-_half + 0.05, 0, 2.0), Vector3(-_half + 0.62, 0.45, 5.0), Color(0.30, 0.13, 0.10))
	_box(Vector3(-_half + 0.03, 0.55, 2.05), Vector3(-_half + 0.12, 1.05, 4.95), Color(0.33, 0.15, 0.11))
	_block(Vector3(-3.5, 0.34, 3.0), Vector3(-2.9, 0.40, 4.1), PINE)
	for corner: Vector2 in [Vector2(-3.46, 3.04), Vector2(-2.98, 3.04), Vector2(-3.46, 4.02), Vector2(-2.98, 4.02)]:
		_box(Vector3(corner.x, 0, corner.y), Vector3(corner.x + 0.04, 0.34, corner.y + 0.04), PINE)
	for i in 5:
		_turned(Vector3(-3.2 + 0.06 * (i % 3 - 1), 0.40 + i * 0.008, 3.5 + 0.14 * (i % 3 - 1)), 17.0 * i - 30.0, func() -> void:
			_box(Vector3(-0.13, 0, -0.18), Vector3(0.13, 0.008, 0.18), [CREAM, TEAL.lightened(0.3), BRASS.lightened(0.3)][i % 3]))
	_rod(Vector3(-4.8, 0, 5.8), Vector3(-4.8, 1.85, 5.8), 0.025, DARK_OAK, 8)
	_wall(Vector3(-4.95, 0, 5.65), Vector3(-4.65, 1.85, 5.95))
	for i in 5:
		var out := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		_rod(Vector3(-4.8, 1.66, 5.8), Vector3(-4.8, 1.78, 5.8) + out * 0.2, 0.012, BRASS, 5)
		_rod(Vector3(-4.8, 0.14, 5.8), Vector3(-4.8, 0.0, 5.8) + out * 0.28, 0.018, DARK_OAK, 5)
	_box(Vector3(-4.95, 0.85, 5.92), Vector3(-4.65, 1.66, 6.02), Color(0.22, 0.27, 0.32))
	_box(Vector3(-_half, 1.62, 2.1), Vector3(-_half + 0.24, 1.66, 4.9), DARK_OAK)
	for i in 4:
		var hub := Vector3(-_half + 0.13, 1.73, 2.45 + i * 0.7)
		_rod(hub + Vector3(0, 0, -0.17), hub + Vector3(0, 0, 0.13), 0.07, Color(0.42, 0.56, 0.52), 10)
		_rod(hub + Vector3(0, 0, 0.13), hub + Vector3(0, 0, 0.24), 0.025, Color(0.42, 0.56, 0.52), 8)
		_box(hub + Vector3(0.071, -0.03, -0.1), hub + Vector3(0.075, -0.012, 0.07), RUST)
		_box(hub + Vector3(0.071, -0.012, -0.03), hub + Vector3(0.075, 0.045, 0.03), CREAM)
	# The striped post in the window, in the island's three colours.
	_drum(Vector3(4.55, 0, 0.75), 0.16, 0.1, BRASS, 14)
	for i in 12:
		_drum(Vector3(4.55, 0.1 + i * 0.13, 0.75), 0.1, 0.13, [RUST, CREAM, TEAL][i % 3], 14)
	_drum(Vector3(4.55, 1.66, 0.75), 0.13, 0.12, BRASS, 14, 0.05)
	_wall(Vector3(4.4, 0, 0.6), Vector3(4.7, 1.7, 0.9))
	_plant(Vector3(-4.6, 0, 0.9))
	_box(Vector3(-0.7, 0.014, 0.45), Vector3(0.7, 0.03, 1.25), Color(0.30, 0.12, 0.10), 11, 63 - 8)
	for spot: Array in [[2.6, 2.1], [2.6, 3.95], [2.6, 5.8], [-2.6, 2.6], [-2.6, 5.4], [0.0, 4.4]]:
		_pendant(spot[0], spot[1], 0.7, CREAM, 0.22)


## A chair on a pillar that looks at the left wall. at is the middle of its foot.
func _barber_chair(at: Vector3, hide: Color) -> void:
	_wall(at + Vector3(-0.32, 0, -0.32), at + Vector3(0.34, 0.5, 0.32))
	_drum(at, 0.3, 0.05, STEEL, 18, 0.26)
	_drum(at + Vector3.UP * 0.05, 0.06, 0.32, STEEL, 12)
	_box(at + Vector3(-0.27, 0.36, -0.27), at + Vector3(0.30, 0.48, 0.27), hide)
	_box(at + Vector3(-0.36, 0.44, -0.25), at + Vector3(-0.26, 1.12, 0.25), hide)
	_box(at + Vector3(-0.36, 1.16, -0.12), at + Vector3(-0.27, 1.32, 0.12), hide)
	_rod(at + Vector3(-0.32, 1.1, 0), at + Vector3(-0.32, 1.2, 0), 0.015, STEEL, 5)
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(-0.28, 0.64, side * 0.31 - 0.035), at + Vector3(0.22, 0.69, side * 0.31 + 0.035), CREAM)
		_rod(at + Vector3(0.12, 0.46, side * 0.31), at + Vector3(0.12, 0.64, side * 0.31), 0.014, STEEL, 5)
	_box(at + Vector3(0.44, 0.14, -0.2), at + Vector3(0.66, 0.17, 0.2), STEEL)
	_rod(at + Vector3(0.26, 0.38, 0), at + Vector3(0.52, 0.16, 0), 0.02, STEEL, 6)
