class_name LawRooms
extends EveningRooms
## The wrong side of the counter: Vesper Jewellers, Penrose Antiques with what is behind it, and the hall of the
## constabulary with its cells. Room space is that of Interiors. What moves or breaks in them belongs to Heist, Curios and Jail.

const LAW: Array[StringName] = [&"vesper", &"penrose", &"police_station"]
## Each lamp that lights costs time, so a few do it for all that hang there.
const LIT := {&"vesper": [Vector2(0.0, 6.4), Vector2(-4.7, 4.4), Vector2(4.7, 4.4)], &"penrose": [Vector2(-3.4, 5.0), Vector2(3.4, 5.6), Vector2(0.6, 12.2)], &"police_station": [Vector2(0.0, 5.4), Vector2(-7.4, 9.0), Vector2(7.4, 9.0)]}
const VELVET := Color(0.10, 0.12, 0.26)
const GLASSY := Color(0.60, 0.74, 0.72)
## Middles of the glass cases at Vesper's, and where the safe and the alarm box are.
const CASES := [Vector3(-4.7, 0, 3.0), Vector3(-4.7, 0, 5.9), Vector3(4.7, 0, 3.0), Vector3(4.7, 0, 5.9)]
const SAFE := Vector3(5.4, 0, 10.35)
const ALARM := Vector3(-7.12, 1.45, 9.6)
## The wall in front of Penrose's hidden room, and the gap that the tall cabinet covers.
const SCREEN_Z := 10.0
const GAP := Vector2(2.95, 4.5)
## The cells: front bars at this depth, and each cell from x to x.
const BARS_Z := 9.6
const CELLS := [Vector2(5.6, 8.5), Vector2(8.7, 11.6)]
const CELL_GAP := 0.95


func _fit_out() -> void:
	match kind(_lot.place):
		&"vesper": _vesper()
		&"penrose": _penrose()
		&"police_station": _station()
	_lamps.assign(LIT[kind(_lot.place)].map(func(spot: Vector2) -> Vector3: return Vector3(spot.x, _tall - 0.5, spot.y)))


# --- Vesper Jewellers ----------------------------------------------------------------------------------------------

func _vesper() -> void:
	_shell(Color(0.60, 0.55, 0.45))
	var back := _deep - 0.02
	for x: float in [-_half + 0.02, _half - 0.02]:  # brass lines on the panelling
		for z in 5:
			_box(Vector3(minf(x, x - signf(x) * 0.02), 0.2, 0.8 + z * 2.0), Vector3(maxf(x, x - signf(x) * 0.02), 1.0, 2.5 + z * 2.0), DARK_OAK.lightened(0.05))
	_box(Vector3(-_half, _tall - 0.2, 0.0), Vector3(-_half + 0.14, _tall - 0.1, back), BRASS)
	_box(Vector3(_half - 0.14, _tall - 0.2, 0.0), Vector3(_half, _tall - 0.1, back), BRASS)
	_box(Vector3(-1.5, 0.012, 0.6), Vector3(1.5, 0.026, 6.0), Color(0.30, 0.08, 0.10), 11, 63 - 8)
	_box(Vector3(-1.32, 0.026, 0.8), Vector3(1.32, 0.029, 5.8), Color(0.40, 0.13, 0.13), 11, 4)
	for at: Vector3 in CASES:
		_case(at)
	# The long counter, its top of glass over velvet.
	var z := 6.95
	_wall(Vector3(-2.7, 0, z), Vector3(2.7, 1.02, z + 0.7))
	_box(Vector3(-2.7, 0, z + 0.04), Vector3(2.7, 0.72, z + 0.7), DARK_OAK)
	for i in 6:
		_box(Vector3(-2.6 + i * 0.88, 0.1, z + 0.02), Vector3(-1.8 + i * 0.88, 0.64, z + 0.04), OAK.darkened(0.15), 11, 32)
	_box(Vector3(-2.66, 0.72, z + 0.04), Vector3(2.66, 0.76, z + 0.66), VELVET)
	for i in 15:
		_jewel(Vector3(-2.45 + i * 0.35, 0.77, z + 0.3 + 0.08 * (i % 2)), i)
	_box(Vector3(-2.7, 0.98, z), Vector3(2.7, 1.02, z + 0.03), BRASS)
	_box(Vector3(-2.7, 0.98, z + 0.67), Vector3(2.7, 1.02, z + 0.7), BRASS)
	_parts.clear.box(_xf, Vector3(-2.7, 1.005, z + 0.02), Vector3(2.7, 1.02, z + 0.68), GLASSY, 63)
	_drum(Vector3(2.2, 1.02, z + 0.36), 0.07, 0.04, IRON, 12)  # a loupe on its stand, and the lamp to use it under
	_rod(Vector3(2.2, 1.05, z + 0.36), Vector3(2.05, 1.4, z + 0.36), 0.01, BRASS, 6)
	_glow_drum(Vector3(2.02, 1.34, z + 0.36), 0.07, 0.07, Color(1.0, 0.86, 0.6), 1.3, 2.0, 0.04)
	# The name on the back wall, over shelves of clocks.
	_letters("VESPER", Vector3(0, 2.86, back - 0.03), 0.44, BRASS.lightened(0.25), 0.0, 0.0, &"title")
	_letters("since the second harbour", Vector3(0, 2.55, back - 0.03), 0.12, BRASS, 0.0, 0.0, &"script")
	_shelving(Vector3(0, 0, back), 0.0, 4.6, 2.3, 0.4, 4, DARK_OAK, _mantel_clocks)
	# The safe, let into the corner, and a curtain half drawn before it.
	_block(SAFE + Vector3(-0.62, 0, -0.42), SAFE + Vector3(0.62, 1.5, 0.6), IRON)
	_box(SAFE + Vector3(-0.54, 0.08, -0.45), SAFE + Vector3(0.54, 1.42, -0.42), Color(0.20, 0.26, 0.25))
	_round(SAFE + Vector3(-0.12, 0.86, -0.45), 0.13, BRASS, 0.05)
	_round(SAFE + Vector3(-0.12, 0.86, -0.50), 0.05, STEEL, 0.05)
	for i in 3:
		var a := TAU * i / 3.0
		_rod(SAFE + Vector3(0.26, 0.86, -0.49), SAFE + Vector3(0.26 + cos(a) * 0.13, 0.86 + sin(a) * 0.13, -0.49), 0.012, STEEL, 5)
	for i in 9:
		_box(Vector3(3.75 + i * 0.09, 0.05, 9.25 + 0.04 * (i % 2)), Vector3(3.84 + i * 0.09, 2.5, 9.29 + 0.04 * (i % 2)), Color(0.34, 0.09, 0.11).lightened(0.05 * (i % 2)))
	_rod(Vector3(3.6, 2.52, 9.28), Vector3(_half, 2.52, 9.28), 0.02, BRASS, 6)
	# The alarm box, with its inspection card.
	_box(ALARM + Vector3(-0.06, -0.26, -0.2), ALARM + Vector3(0.08, 0.26, 0.2), STEEL.darkened(0.2))
	_box(ALARM + Vector3(0.08, -0.05, -0.15), ALARM + Vector3(0.085, 0.2, 0.05), CREAM)
	_glow_box(ALARM + Vector3(0.08, 0.1, 0.1), ALARM + Vector3(0.095, 0.16, 0.16), Color(1.0, 0.25, 0.18), 2.0)
	# A pair of chairs for those who take their time.
	for side: float in [-1.0, 1.0]:
		_armchair(Vector3(side * 2.5, 0, 1.5), 180.0 - side * 35.0)
	_plant(Vector3(-_half + 0.55, 0, 0.8))
	_plant(Vector3(_half - 0.55, 0, 0.8))
	for spot: Array in [[0.0, 7.2], [-4.7, 3.0], [4.7, 3.0], [-4.7, 6.2], [4.7, 6.2], [0.0, 3.0]]:
		_pendant(spot[0], spot[1], 0.8, BRASS, 0.18)


## A table of glass on four legs. The glass itself is added by Heist, which can break it.
func _case(at: Vector3) -> void:
	_wall(at + Vector3(-0.85, 0, -0.45), at + Vector3(0.85, 1.15, 0.45))
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.4, 0.4]:
			_box(at + Vector3(x - 0.035, 0, z - 0.035), at + Vector3(x + 0.035, 1.12, z + 0.035), DARK_OAK)
	_box(at + Vector3(-0.83, 0.62, -0.43), at + Vector3(0.83, 0.76, 0.43), DARK_OAK)
	_box(at + Vector3(-0.78, 0.76, -0.38), at + Vector3(0.78, 0.775, 0.38), VELVET)
	for x: float in [-0.83, 0.79]:
		_box(at + Vector3(x, 1.10, -0.43), at + Vector3(x + 0.04, 1.14, 0.43), BRASS)
	for z: float in [-0.43, 0.39]:
		_box(at + Vector3(-0.83, 1.10, z), at + Vector3(0.83, 1.14, z + 0.04), BRASS)


## Something small that shines, one of five kinds.
func _jewel(at: Vector3, number: int) -> void:
	var gold: Color = [BRASS.lightened(0.2), Color(0.82, 0.84, 0.86)][number % 2]
	var stone: Color = [Color(0.12, 0.55, 0.45), Color(0.62, 0.10, 0.14), Color(0.20, 0.35, 0.70), Color(0.90, 0.88, 0.80)][number % 4]
	match number % 5:
		0:
			_drum(at, 0.022, 0.012, gold, 10)
			_drum(at + Vector3.UP * 0.012, 0.012, 0.012, stone, 6, 0.004)
		1:
			for i in 9:
				var a := PI * i / 8.0
				_drum(at + Vector3(cos(a) * 0.09, 0, sin(a) * 0.07), 0.012, 0.012, stone, 6)
		2:
			_box(at + Vector3(-0.05, 0, -0.05), at + Vector3(0.05, 0.05, 0.05), CREAM)
			_drum(at + Vector3.UP * 0.05, 0.02, 0.01, gold, 8)
		3:
			_drum(at, 0.045, 0.012, gold, 14)
			_drum(at + Vector3.UP * 0.012, 0.036, 0.003, CREAM, 14)
		4:
			_rod(at + Vector3(-0.06, 0.01, 0), at + Vector3(0.06, 0.01, 0.02), 0.006, gold, 5)
			_drum(at + Vector3(0.06, 0.004, 0.02), 0.014, 0.014, stone, 7)


func _mantel_clocks(y: float, x0: float, x1: float, depth: float) -> void:
	var x := x0 + 0.3
	while x < x1 - 0.2:
		var wood: Color = [OAK, DARK_OAK.lightened(0.08), Color(0.30, 0.10, 0.10)][_random.randi_range(0, 2)]
		var at := Vector3(x, y, -depth * 0.5)
		_box(at + Vector3(-0.13, 0, -0.07), at + Vector3(0.13, 0.03, 0.07), wood.darkened(0.2))
		_box(at + Vector3(-0.1, 0.03, -0.06), at + Vector3(0.1, 0.26, 0.06), wood)
		_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.16, -0.06)), 0.065, 0.065, 0.0, 0.01, 14, paint(CREAM), true, 4.0)
		_box(at + Vector3(-0.004, 0.16, -0.075), at + Vector3(0.004, 0.21, -0.07), IRON)
		x += _random.randf_range(0.42, 0.6)


func _armchair(at: Vector3, degrees: float) -> void:
	_wall(at + Vector3(-0.38, 0, -0.38), at + Vector3(0.38, 0.75, 0.38))
	_turned(at, degrees, func() -> void:
		_box(Vector3(-0.36, 0.12, -0.36), Vector3(0.36, 0.42, 0.36), Color(0.20, 0.30, 0.27))
		_box(Vector3(-0.36, 0.42, 0.22), Vector3(0.36, 0.95, 0.38), Color(0.20, 0.30, 0.27))
		for x: float in [-0.38, 0.28]:
			_box(Vector3(x, 0.12, -0.36), Vector3(x + 0.1, 0.62, 0.36), Color(0.17, 0.26, 0.23)))


## A plate standing upright, facing the door.
func _round(at: Vector3, radius: float, colour: Color, thick := 0.02) -> void:
	_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at), radius, radius, 0.0, thick, 20, paint(colour), true, 4.0)


func _glow_box(low: Vector3, high: Vector3, colour: Color, shine: float) -> void:
	_parts.light(_xf, low, high, colour, shine, shine, 63)


# --- Penrose Antiques ----------------------------------------------------------------------------------------------

func _penrose() -> void:
	_shell(Color(0.52, 0.45, 0.36))
	var z := SCREEN_Z
	# The wall that customers take for the last one. The cabinet over its gap is Curios' to move.
	for part: Array in [[-_half, GAP.x], [GAP.y, _half]]:
		_wall(Vector3(part[0], 0, z), Vector3(part[1], _tall, z + 0.16))
		_box(Vector3(part[0], 0, z), Vector3(part[1], 1.0, z + 0.16), _spec.dado)
		_box(Vector3(part[0], 1.0, z), Vector3(part[1], _tall, z + 0.16), _spec.wall)
		_box(Vector3(part[0], 1.0, z - 0.03), Vector3(part[1], 1.06, z), DARK_OAK)
	_wall(Vector3(GAP.x, 2.25, z), Vector3(GAP.y, _tall, z + 0.16))
	_box(Vector3(GAP.x, 2.25, z), Vector3(GAP.y, _tall, z + 0.16), _spec.wall)
	# The counter: a sea chest and a door laid over it, with a brass till.
	_wall(Vector3(-5.6, 0, 6.85), Vector3(-1.7, 1.0, 7.5))
	_box(Vector3(-5.4, 0, 6.95), Vector3(-3.7, 0.93, 7.45), Color(0.30, 0.20, 0.13))
	_box(Vector3(-3.4, 0, 6.95), Vector3(-1.9, 0.93, 7.45), Color(0.18, 0.27, 0.29))
	for x: float in [-5.3, -3.9, -3.25, -2.1]:
		_box(Vector3(x, 0.05, 6.93), Vector3(x + 0.06, 0.9, 6.95), BRASS)
	_box(Vector3(-5.6, 0.93, 6.85), Vector3(-1.7, 1.0, 7.5), OAK)
	_block(Vector3(-2.5, 1.0, 7.0), Vector3(-2.1, 1.28, 7.35), BRASS)
	_box(Vector3(-2.44, 1.28, 7.2), Vector3(-2.16, 1.42, 7.24), BRASS.darkened(0.2))
	for i in 4:
		_book(Vector3(-5.35 + i * 0.03, 1.0 + i * 0.05, 7.1), i)
	# Three clocks on the wall that have stopped, each at an hour of its own, and the tall one that never went.
	for i in 3:
		var at := Vector3(-4.6 + i * 1.3, 2.35, z - 0.05)
		_round(at, 0.24, [DARK_OAK, BRASS, Color(0.16, 0.30, 0.33)][i], 0.05)
		_round(at + Vector3(0, 0, -0.04), 0.2, CREAM, 0.015)
		_hands(at + Vector3(0, 0, -0.065), 0.17, [9.75, 1.17, 6.5][i])
	_long_clock(Vector3(1.75, 0, z - 0.3))
	# Paintings, one of them with a title worth reading.
	_painting(Vector3(5.75, 1.9, z - 0.02), 1.7, 1.0)
	_letters("LOW WATER, TWENTY PAST FOUR", Vector3(5.75, 1.28, z - 0.03), 0.055, BRASS, 0.0, 0.0, &"strong")
	for i in 5:
		_hung(-_half + 0.02, 1.7 + 0.55 * (i % 2), 1.4 + i * 1.35, i)
	# Everything else, in narrow ways between.
	_wall(Vector3(-5.9, 0, 2.2), Vector3(-2.7, 0.95, 3.4))
	_table(Vector3(-5.9, 0, 2.2), Vector3(-2.7, 0.8, 3.4))
	_globe(Vector3(-5.3, 0.8, 2.8))
	_ship(Vector3(-3.6, 0.8, 2.8))
	for i in 5:
		_drum(Vector3(-4.75 + i * 0.13, 0.8, 2.5 + 0.12 * (i % 2)), 0.03, 0.16 + 0.04 * (i % 3), BRASS, 8, 0.02)
	_wall(Vector3(2.6, 0, 1.9), Vector3(5.7, 0.95, 3.1))
	_table(Vector3(2.6, 0, 1.9), Vector3(5.7, 0.8, 3.1))
	_drum(Vector3(3.2, 0.8, 2.5), 0.2, 0.12, DARK_OAK, 14)  # a gramophone
	_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(3.2, 1.05, 2.6)), 0.04, 0.3, 0.0, 0.45, 14, paint(BRASS), false, 4.0)
	for i in 6:
		_noodle_bowl(Vector3(4.0 + i * 0.26, 0.8, 2.4 + 0.2 * (i % 2)), [CREAM, TEAL, RUST][i % 3], false)
	_shelving(Vector3(_half - 0.02, 0, 6.6), 90.0, 4.4, 2.4, 0.42, 5, DARK_OAK, _oddments)
	_shelving(Vector3(-1.0, 0, z - 0.02), 0.0, 3.0, 1.55, 0.36, 3, DARK_OAK, _oddments)
	_figurehead(Vector3(-_half + 0.6, 0, 5.2))
	for i in 3:
		_armchair(Vector3(0.6 + i * 0.95, 0, 5.4 + 0.3 * (i % 2)), 160.0 + i * 22.0)
	_box(Vector3(-1.2, 0.012, 0.8), Vector3(1.2, 0.024, 4.4), Color(0.24, 0.10, 0.09), 11, 63 - 8)
	for i in 7:
		_box(Vector3(-1.05, 0.024, 1.0 + i * 0.5), Vector3(1.05, 0.026, 1.12 + i * 0.5), [BRASS, TEAL][i % 2], 11, 4)
	for spot: Array in [[-4.3, 2.8], [4.1, 2.5], [-3.6, 7.0], [2.4, 6.4], [5.4, 8.6]]:
		_pendant(spot[0], spot[1], 0.9, [RUST, TEAL, BRASS][int(spot[1]) % 3], 0.22)
	_back_room(z + 0.16)


## Where cargo waited that was on no list: a bunk, a wireless, charts, and a hatch nailed shut.
func _back_room(z: float) -> void:
	var back := _deep - 0.02
	_block(Vector3(-6.9, 0, back - 1.0), Vector3(-4.9, 0.45, back), DARK_OAK)
	_box(Vector3(-6.85, 0.45, back - 0.95), Vector3(-4.95, 0.58, back - 0.05), Color(0.34, 0.36, 0.30))
	_box(Vector3(-6.8, 0.58, back - 0.9), Vector3(-6.35, 0.68, back - 0.1), CREAM.darkened(0.1))
	_wall(Vector3(-2.8, 0, back - 0.75), Vector3(0.2, 0.9, back))
	_table(Vector3(-2.8, 0, back - 0.75), Vector3(0.2, 0.76, back))
	_box(Vector3(-2.6, 0.76, back - 0.6), Vector3(-1.8, 1.15, back - 0.15), Color(0.20, 0.24, 0.22))
	for i in 3:
		_round(Vector3(-2.45 + i * 0.22, 0.95, back - 0.62), 0.05, [CREAM, BRASS, IRON][i])
	_glow_box(Vector3(-1.95, 1.05, back - 0.61), Vector3(-1.88, 1.09, back - 0.6), Color(1.0, 0.6, 0.2), 1.6)
	_box(Vector3(-1.5, 0.76, back - 0.68), Vector3(0.0, 0.765, back - 0.1), CREAM.darkened(0.12))
	_box(Vector3(-2.7, 1.45, back - 0.02), Vector3(0.1, 2.75, back), Color(0.62, 0.66, 0.58))
	for i in 7:
		_rod(Vector3(-2.5 + i * 0.4, 1.6 + 0.13 * (i * 3 % 7), back - 0.03), Vector3(-2.1 + i * 0.4, 1.6 + 0.13 * ((i + 1) * 3 % 7), back - 0.03), 0.006, RUST, 3)
	for at: Vector3 in [Vector3(1.4, 0, back - 0.5), Vector3(1.4, 0.52, back - 0.5), Vector3(2.2, 0, back - 0.45), Vector3(5.9, 0, back - 0.6), Vector3(5.9, 0, z + 0.7)]:
		_block(at + Vector3(-0.36, 0, -0.36), at + Vector3(0.36, 0.5, 0.36), PINE.darkened(0.2))
		for x: float in [-0.36, 0.3]:
			_box(at + Vector3(x, 0, -0.375), at + Vector3(x + 0.06, 0.5, -0.36), DARK_OAK)
	_box(Vector3(3.4, 0.012, back - 1.5), Vector3(4.6, 0.05, back - 0.4), DARK_OAK)
	for i in 3:
		_box(Vector3(3.3, 0.05, back - 1.35 + i * 0.36), Vector3(4.7, 0.075, back - 1.22 + i * 0.36), PINE.darkened(0.25))
	_pendant(-1.2, back - 1.3, 1.1, IRON, 0.2)
	_pendant(4.0, back - 1.6, 1.1, IRON, 0.2)


func _table(low: Vector3, high: Vector3) -> void:
	_box(Vector3(low.x, high.y - 0.06, low.z), high, OAK.darkened(0.15))
	for x: float in [low.x + 0.08, high.x - 0.16]:
		for z: float in [low.z + 0.08, high.z - 0.16]:
			_box(Vector3(x, 0, z), Vector3(x + 0.08, high.y - 0.06, z + 0.08), DARK_OAK)


func _book(at: Vector3, number: int) -> void:
	_box(at, at + Vector3(0.24, 0.045, 0.17), [RUST, TEAL, DARK_OAK, BRASS.darkened(0.3)][number % 4])
	_box(at + Vector3(0.01, 0.006, -0.002), at + Vector3(0.235, 0.039, 0.165), CREAM)


## Hands on a clock face, for an hour from 0 to 12.
func _hands(at: Vector3, long: float, hour: float) -> void:
	for hand: Array in [[hour / 12.0, long * 0.6, 0.009], [fmod(hour, 1.0), long, 0.006]]:
		var a: float = hand[0] * TAU
		_rod(at, at + Vector3(-sin(a), cos(a), 0) * float(hand[1]), hand[2], IRON, 4)


func _long_clock(at: Vector3) -> void:
	_wall(at + Vector3(-0.32, 0, -0.24), at + Vector3(0.32, 2.3, 0.26))
	_box(at + Vector3(-0.32, 0, -0.22), at + Vector3(0.32, 0.45, 0.26), DARK_OAK)
	_box(at + Vector3(-0.24, 0.45, -0.17), at + Vector3(0.24, 1.55, 0.26), DARK_OAK.lightened(0.04))
	_box(at + Vector3(-0.14, 0.6, -0.18), at + Vector3(0.14, 1.45, -0.17), Color(0.05, 0.05, 0.05))
	_rod(at + Vector3(0, 1.4, -0.185), at + Vector3(0, 0.85, -0.185), 0.006, BRASS, 4)
	_round(at + Vector3(0, 0.82, -0.185), 0.07, BRASS, 0.01)
	_box(at + Vector3(-0.32, 1.55, -0.24), at + Vector3(0.32, 2.2, 0.26), DARK_OAK)
	_box(at + Vector3(-0.36, 2.2, -0.27), at + Vector3(0.36, 2.28, 0.28), DARK_OAK.lightened(0.06))
	_round(at + Vector3(0, 1.88, -0.24), 0.25, BRASS, 0.012)
	_round(at + Vector3(0, 1.88, -0.252), 0.22, CREAM, 0.008)
	_hands(at + Vector3(0, 1.88, -0.268), 0.18, 0.0)


func _painting(at: Vector3, wide: float, high: float) -> void:
	_box(at + Vector3(-wide * 0.5, -high * 0.5, -0.04), at + Vector3(wide * 0.5, high * 0.5, 0), BRASS.darkened(0.25))
	_box(at + Vector3(-wide * 0.5 + 0.07, -high * 0.5 + 0.07, -0.05), at + Vector3(wide * 0.5 - 0.07, high * 0.5 - 0.07, -0.04), Color(0.66, 0.62, 0.50))
	_box(at + Vector3(-wide * 0.5 + 0.07, -high * 0.5 + 0.07, -0.055), at + Vector3(wide * 0.5 - 0.07, -0.08, -0.05), Color(0.30, 0.42, 0.42))
	_box(at + Vector3(-wide * 0.5 + 0.07, -high * 0.5 + 0.07, -0.058), at + Vector3(0.1, -high * 0.5 + 0.22, -0.055), Color(0.36, 0.30, 0.22))
	_box(at + Vector3(0.15, -0.14, -0.06), at + Vector3(0.52, -0.05, -0.058), Color(0.22, 0.10, 0.08))
	_box(at + Vector3(0.28, -0.05, -0.06), at + Vector3(0.34, 0.12, -0.058), RUST)


## A picture on the wall at the right of the way in.
func _hung(x: float, y: float, z: float, number: int) -> void:
	var size := 0.34 + 0.12 * (number * 2 % 3)
	_box(Vector3(x, y - size * 0.5, z - size * 0.6), Vector3(x + 0.03, y + size * 0.5, z + size * 0.6), [BRASS.darkened(0.2), DARK_OAK][number % 2])
	_box(Vector3(x + 0.03, y - size * 0.5 + 0.05, z - size * 0.6 + 0.05), Vector3(x + 0.035, y + size * 0.5 - 0.05, z + size * 0.6 - 0.05), [Color(0.45, 0.52, 0.50), Color(0.56, 0.46, 0.34), Color(0.30, 0.36, 0.44)][number % 3])


func _globe(at: Vector3) -> void:
	_drum(at, 0.12, 0.03, DARK_OAK, 12)
	_rod(at, at + Vector3(0, 0.12, 0), 0.015, BRASS, 6)
	for i in 6:  # a ball in slices
		var a := -PI * 0.5 + PI * i / 6.0
		var b := a + PI / 6.0
		_drum(at + Vector3(0, 0.3 + sin(a) * 0.19, 0), maxf(cos(a) * 0.19, 0.004), (sin(b) - sin(a)) * 0.19, [Color(0.34, 0.46, 0.44), Color(0.52, 0.48, 0.32)][i % 2], 14, maxf(cos(b) * 0.19, 0.004))


## A three-masted model under way on the table.
func _ship(at: Vector3) -> void:
	_box(at + Vector3(-0.35, 0, -0.05), at + Vector3(0.35, 0.03, 0.05), DARK_OAK)
	_box(at + Vector3(-0.3, 0.06, -0.06), at + Vector3(0.3, 0.16, 0.06), Color(0.35, 0.16, 0.10))
	_box(at + Vector3(-0.27, 0.16, -0.05), at + Vector3(0.27, 0.17, 0.05), PINE)
	for i in 3:
		var x := -0.2 + i * 0.2
		_rod(at + Vector3(x, 0.16, 0), at + Vector3(x, 0.62 - 0.05 * absf(i - 1), 0), 0.006, DARK_OAK, 4)
		for k in 2:
			_box(at + Vector3(x - 0.008, 0.24 + k * 0.17, -0.09 + 0.015 * k), at + Vector3(x, 0.38 + k * 0.17, 0.09 - 0.015 * k), CREAM)


func _figurehead(at: Vector3) -> void:
	_wall(at + Vector3(-0.35, 0, -0.35), at + Vector3(0.35, 1.9, 0.35))
	_box(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 0.35, 0.3), DARK_OAK)
	_drum(at + Vector3(0, 0.35, 0), 0.24, 0.6, Color(0.20, 0.38, 0.40), 10, 0.17)
	_drum(at + Vector3(0, 0.95, 0), 0.17, 0.45, Color(0.62, 0.24, 0.16), 10, 0.2)
	_drum(at + Vector3(0, 1.4, 0), 0.07, 0.1, CREAM, 8)
	_drum(at + Vector3(0, 1.5, 0), 0.11, 0.24, Color(0.80, 0.66, 0.50), 10, 0.1)
	_drum(at + Vector3(0, 1.62, 0.03), 0.14, 0.2, BRASS.darkened(0.2), 10, 0.06)


func _oddments(y: float, x0: float, x1: float, depth: float) -> void:
	var x := x0 + 0.14
	while x < x1 - 0.12:
		var at := Vector3(x, y, -depth * 0.5)
		match _random.randi_range(0, 5):
			0: _drum(at, 0.06, _random.randf_range(0.14, 0.28), [TEAL, RUST, CREAM, Color(0.20, 0.30, 0.46)][_random.randi_range(0, 3)], 10, 0.035)
			1: _box(at + Vector3(-0.09, 0, -0.07), at + Vector3(0.09, 0.12, 0.07), OAK)
			2:
				_drum(at, 0.05, 0.02, BRASS, 8)
				_rod(at, at + Vector3(0, 0.2, 0), 0.012, BRASS, 6)
			3:
				for k in 4:
					_box(at + Vector3(-0.09 + k * 0.045, 0, -0.08), at + Vector3(-0.05 + k * 0.045, 0.2 + 0.02 * (k % 2), 0.08), [RUST, TEAL, DARK_OAK, BRASS.darkened(0.3)][k])
			4: _drum(at, 0.07, 0.08, BRASS, 10, 0.09)
			5: _drum(at, 0.03, 0.2, Color(0.30, 0.44, 0.40), 8, 0.012)
		x += _random.randf_range(0.24, 0.36)


# --- Port Maren Constabulary -----------------------------------------------------------------------------------------

func _station() -> void:
	_shell(Color(0.80, 0.80, 0.76))
	var back := _deep - 0.02
	var blue := Color(0.13, 0.21, 0.31)
	_box(Vector3(-1.3, 0.012, 0.5), Vector3(1.3, 0.03, 2.2), Color(0.12, 0.14, 0.16), 11, 63 - 8)
	# The desk: high, dark and long, with a lamp at each end.
	var z := 7.05
	_wall(Vector3(-3.6, 0, z), Vector3(3.6, 1.2, z + 0.8))
	_box(Vector3(-3.6, 0, z), Vector3(3.6, 1.14, z + 0.3), DARK_OAK)
	_box(Vector3(-3.7, 1.14, z - 0.08), Vector3(3.7, 1.2, z + 0.42), OAK)
	_box(Vector3(-3.6, 0.72, z + 0.3), Vector3(3.6, 0.77, z + 0.8), PINE)
	for i in 8:
		_box(Vector3(-3.5 + i * 0.89, 0.14, z - 0.015), Vector3(-2.75 + i * 0.89, 1.04, z), DARK_OAK.lightened(0.05), 11, 32)
	_round(Vector3(0, 0.62, z - 0.02), 0.3, BRASS, 0.02)
	_round(Vector3(0, 0.62, z - 0.04), 0.22, blue, 0.015)
	for x: float in [-3.3, 3.3]:
		_rod(Vector3(x, 1.2, z + 0.15), Vector3(x, 1.62, z + 0.15), 0.018, BRASS, 6)
		_glow_drum(Vector3(x, 1.62, z + 0.15), 0.11, 0.18, Color(0.55, 0.80, 1.0), 1.0, 1.7, 0.11)
	_box(Vector3(-0.9, 1.2, z - 0.02), Vector3(-0.3, 1.24, z + 0.34), CREAM)
	_drum(Vector3(0.8, 1.2, z + 0.1), 0.07, 0.05, BRASS, 12, 0.03)
	_screen(Vector3(1.8, 0.77, z + 0.6), 0.0)
	_letters("PORT MAREN CONSTABULARY", Vector3(0, 2.95, back - 0.03), 0.3, BRASS, 0.0, 0.0, &"title")
	_letters("in all weathers", Vector3(0, 2.62, back - 0.03), 0.14, blue, 0.0, 0.0, &"script")
	for i in 3:
		_shelving(Vector3(-2.7 + i * 2.7, 0, back), 0.0, 2.5, 2.3, 0.4, 6, STEEL.darkened(0.25), _files)
	# Benches to wait on, and a board of notices.
	for side: float in [-1.0, 1.0]:
		for row in 2:
			_long_bench(Vector3(side * 5.4, 0, 2.2 + row * 2.0), 3.2)
	_box(Vector3(-_half, 1.05, 1.4), Vector3(-_half + 0.05, 2.55, 6.4), OAK)
	_box(Vector3(-_half + 0.05, 1.12, 1.47), Vector3(-_half + 0.06, 2.48, 6.33), Color(0.46, 0.36, 0.24))
	for i in 11:
		var at := Vector3(-_half + 0.062, 1.2 + 0.62 * (i % 2), 1.6 + i * 0.42)
		_box(at, at + Vector3(0.006, 0.46 - 0.08 * (i % 3), 0.34), [CREAM, WHITE, Color(0.86, 0.78, 0.52), Color(0.70, 0.78, 0.80)][i % 4])
		for k in 3:
			_box(at + Vector3(0.006, 0.08 + k * 0.09, 0.04), at + Vector3(0.008, 0.11 + k * 0.09, 0.30 - 0.05 * k), IRON)
	# Lost property, behind a mesh of its own at the left.
	_wall(Vector3(-_half, 0, 9.4), Vector3(-6.2, 1.1, 9.8))
	_box(Vector3(-_half, 0, 9.4), Vector3(-6.2, 1.04, 9.8), blue)
	_box(Vector3(-_half, 1.04, 9.32), Vector3(-6.1, 1.1, 9.88), OAK)
	for i in 19:
		_rod(Vector3(-_half + 0.1 + i * 0.29, 1.1, 9.6), Vector3(-_half + 0.1 + i * 0.29, 2.7, 9.6), 0.009, STEEL, 4)
	for y: float in [1.9, 2.7]:
		_rod(Vector3(-_half, y, 9.6), Vector3(-6.2, y, 9.6), 0.014, STEEL, 5)
	_wall(Vector3(-_half, 1.1, 9.55), Vector3(-6.2, 2.7, 9.65))
	_letters("LOST AND FOUND", Vector3(-9.0, 2.86, 9.58), 0.17, blue, 0.0, 0.0, &"strong")
	_shelving(Vector3(-9.0, 0, back), 0.0, 5.0, 2.3, 0.5, 4, STEEL.darkened(0.3), _lost_things)
	# The cells.
	for cell: Vector2 in CELLS:
		_cell(cell, back)
	_wall(Vector3(CELLS[0].x - 0.2, 0, BARS_Z), Vector3(CELLS[0].x, _tall, back))
	_box(Vector3(CELLS[0].x - 0.2, 0, BARS_Z), Vector3(CELLS[0].x, _tall, back), Color(0.60, 0.62, 0.58))
	_wall(Vector3(CELLS[0].y, 0, BARS_Z), Vector3(CELLS[1].x, _tall, back))
	_box(Vector3(CELLS[0].y, 0, BARS_Z), Vector3(CELLS[1].x, _tall, back), Color(0.60, 0.62, 0.58))
	_letters("CELLS", Vector3(8.6, 3.32, BARS_Z - 0.03), 0.18, blue, 0.0, 0.0, &"strong")
	for spot: Vector3 in [Vector3(_half - 0.5, 0, 0.9), Vector3(-_half + 0.5, 0, 0.8)]:
		_plant(spot)
	for x: float in [-7.6, 0.0, 7.6]:
		for lamp: float in [2.8, 7.4, 12.2]:
			_panel(x, lamp)


func _long_bench(at: Vector3, wide: float) -> void:
	_wall(at + Vector3(-wide * 0.5, 0, -0.28), at + Vector3(wide * 0.5, 0.46, 0.22))
	_box(at + Vector3(-wide * 0.5, 0.4, -0.24), at + Vector3(wide * 0.5, 0.45, 0.22), OAK)
	_box(at + Vector3(-wide * 0.5, 0.55, -0.28), at + Vector3(wide * 0.5, 0.88, -0.24), OAK)
	for x: float in [-wide * 0.5 + 0.1, wide * 0.5 - 0.16]:
		_box(at + Vector3(x, 0, -0.26), at + Vector3(x + 0.06, 0.88, -0.2), IRON)
		_box(at + Vector3(x, 0, 0.12), at + Vector3(x + 0.06, 0.4, 0.18), IRON)


func _lost_things(y: float, x0: float, x1: float, depth: float) -> void:
	var x := x0 + 0.2
	while x < x1 - 0.2:
		var at := Vector3(x, y, -depth * 0.5)
		match _random.randi_range(0, 3):
			0: _rod(at + Vector3(-0.2, 0.03, 0), at + Vector3(0.25, 0.05, 0), 0.025, [IRON, RUST, TEAL][_random.randi_range(0, 2)], 6)
			1: _block(at + Vector3(-0.16, 0, -0.12), at + Vector3(0.16, 0.26, 0.12), [Color(0.36, 0.22, 0.14), TEAL, Color(0.5, 0.46, 0.38)][_random.randi_range(0, 2)])
			2: _drum(at, 0.13, 0.12, [Color(0.25, 0.26, 0.30), RUST][_random.randi_range(0, 1)], 12, 0.1)
			3: _box(at + Vector3(-0.1, 0, -0.1), at + Vector3(0.1, 0.05, 0.1), CREAM)
		x += _random.randf_range(0.36, 0.55)


## Bars in front with a gap for the door, which Jail hangs, a bunk, and a grating over a drain.
func _cell(x: Vector2, back: float) -> void:
	var door := x.y - CELL_GAP - 0.12
	var grey := Color(0.24, 0.27, 0.28)
	var from := x.x
	while from < x.y + 0.01:
		if from < door - 0.03 or from > door + CELL_GAP + 0.03:
			_rod(Vector3(from, 0, BARS_Z + 0.05), Vector3(from, _tall, BARS_Z + 0.05), 0.016, grey, 5)
		else:
			_rod(Vector3(from, 2.15, BARS_Z + 0.05), Vector3(from, _tall, BARS_Z + 0.05), 0.016, grey, 5)
		from += 0.13
	for part: Array in [[x.x, door, 1.05], [x.x, x.y, 2.15], [x.x, x.y, 3.1], [door + CELL_GAP, x.y, 1.05]]:
		_box(Vector3(part[0], part[2], BARS_Z + 0.02), Vector3(part[1], part[2] + 0.05, BARS_Z + 0.08), grey)
	_wall(Vector3(x.x, 0, BARS_Z), Vector3(door, _tall, BARS_Z + 0.1))
	_wall(Vector3(door + CELL_GAP, 0, BARS_Z), Vector3(x.y, _tall, BARS_Z + 0.1))
	_block(Vector3(x.x, 0.32, back - 2.0), Vector3(x.x + 0.8, 0.42, back), Color(0.42, 0.40, 0.36))
	_box(Vector3(x.x + 0.02, 0.42, back - 1.95), Vector3(x.x + 0.78, 0.52, back - 0.05), Color(0.36, 0.42, 0.46))
	_box(Vector3(x.y - 0.8, 0.012, back - 0.8), Vector3(x.y - 0.2, 0.02, back - 0.2), IRON)
	for i in 6:
		_box(Vector3(x.y - 0.78 + i * 0.1, 0.02, back - 0.78), Vector3(x.y - 0.74 + i * 0.1, 0.035, back - 0.22), STEEL)
	for i in 14:  # somebody has counted days
		_box(Vector3(x.x + 1.1 + i * 0.055 + (i / 5) * 0.05, 1.35, back - 0.012), Vector3(x.x + 1.112 + i * 0.055 + (i / 5) * 0.05, 1.52, back), IRON, 11, 32)
