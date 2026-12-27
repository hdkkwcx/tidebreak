class_name CabRoom
extends HomeRooms
## The room of Kestrel Cabs: a lane to drive in, Rafe's desk with the radio and the keys behind it, the drivers' corner in the
## window, a cab with its bonnet off to one side and the island on the wall at the end. Room space is that of Interiors.

const LAMPS_AT: Array[Vector2] = [Vector2(0.0, 5.0), Vector2(-6.6, 4.0), Vector2(6.4, 6.0), Vector2(7.6, 2.0), Vector2(-7.0, 11.0), Vector2(0.0, 11.4), Vector2(7.0, 11.8)]
const LANE := 2.3  # half as wide as what has to stay free
const KESTREL := Color(0.80, 0.47, 0.10)
const NIGHT := Color(0.16, 0.24, 0.30)
const CHART := Vector2(5.2, 3.0)  # the island on the back wall
const COVERS := 3300.0  # metres of it from side to side
const ACROSS := 110  # squares it is drawn in


func _fit_out() -> void:
	_shell(Color(0.60, 0.60, 0.58))
	var back := _deep - 0.02
	_lane()
	_desk(Vector3(6.4, 0, 6.8))
	_drivers()
	_parked(Vector3(-6.6, 0, 4.7))
	_workshop(back)
	_chart_wall(back)
	_lockers(back)
	for i in 4:  # trusses
		var z := 2.0 + i * 3.4
		_box(Vector3(-_half, _tall - 0.5, z - 0.05), Vector3(_half, _tall - 0.42, z + 0.05), NIGHT)
		for x in range(-10, 10, 2):
			_rod(Vector3(x, _tall - 0.46, z), Vector3(x + 1.0, _tall - 0.04, z), 0.025, NIGHT, 4)
			_rod(Vector3(x + 1.0, _tall - 0.04, z), Vector3(x + 2.0, _tall - 0.46, z), 0.025, NIGHT, 4)
	for at in LAMPS_AT:
		_pendant(at.x, at.y, 1.5, KESTREL if absf(at.x) < 1.0 else TEAL, 0.32)
	_lamps.assign(LAMPS_AT.map(func(at: Vector2) -> Vector3: return Vector3(at.x, _tall - 1.55, at.y)))


## Lines to drive between, oil where they stand, and the rule of the house.
func _lane() -> void:
	for x: float in [-LANE - 0.1, LANE]:
		_box(Vector3(x, 0.012, 0.6), Vector3(x + 0.1, 0.017, 11.2), KESTREL, 11, 4)
	for i in 5:
		var at := Vector3(_random.randf_range(-0.7, 0.7), 0.012, 3.1 + i * 1.3 + _random.randf_range(-0.4, 0.4))
		_drum(at, _random.randf_range(0.05, 0.15), 0.002, Color(0.27, 0.27, 0.28), 11)
	for x: float in [-0.95, 0.55]:
		_block(Vector3(x, 0, 11.3), Vector3(x + 0.4, 0.12, 11.46), KESTREL)


## Rafe's place. Everything he likes stands on top of the radio.
func _desk(at: Vector3) -> void:
	var wide := 2.1
	_wall(at + Vector3(-wide, 0, 0), at + Vector3(wide, 1.1, 0.75))
	_box(at + Vector3(-wide, 0, 0), at + Vector3(wide, 1.0, 0.12), NIGHT)
	for i in 6:
		_box(at + Vector3(-wide + 0.08 + i * 0.69, 0.14, -0.015), at + Vector3(-wide + 0.62 + i * 0.69, 0.88, 0.0), NIGHT.lightened(0.07), 11, 32)
	_box(at + Vector3(-wide - 0.08, 1.0, -0.08), at + Vector3(wide + 0.08, 1.06, 0.34), OAK)
	_box(at + Vector3(-wide, 0.72, 0.12), at + Vector3(wide, 0.76, 0.75), PINE)
	for x: float in [-wide, wide - 0.06]:
		_box(at + Vector3(x, 0, 0.12), at + Vector3(x + 0.06, 1.0, 0.75), NIGHT)
	# The radio, turned to him, its valves glowing toward the room, and its microphone.
	var set_at := at + Vector3(-1.25, 1.06, -0.02)
	_box(set_at + Vector3(-0.42, 0, 0), set_at + Vector3(0.42, 0.44, 0.33), DARK_OAK)
	_box(set_at + Vector3(-0.37, 0.05, -0.008), set_at + Vector3(0.05, 0.38, 0), Color(0.30, 0.24, 0.16))
	for i in 7:
		_box(set_at + Vector3(-0.35, 0.08 + i * 0.043, -0.014), set_at + Vector3(0.03, 0.095 + i * 0.043, -0.008), BRASS)
	_glow_box(set_at + Vector3(0.11, 0.25, -0.01), set_at + Vector3(0.36, 0.36, 0.0), Color(1.0, 0.66, 0.26), 1.7)
	for i in 3:
		_round(set_at + Vector3(0.15 + i * 0.09, 0.12, 0.0), 0.032, [CREAM, BRASS, CREAM][i], 0.03)
	_rod(set_at + Vector3(-0.36, 0.44, 0.26), set_at + Vector3(-0.46, 1.65, 0.3), 0.006, STEEL, 4)
	_box(set_at + Vector3(-0.1, 0.44, 0.1), set_at + Vector3(0.12, 0.5, 0.18), RUST)  # a tin ferry, a brass bird, a dry flower
	_box(set_at + Vector3(-0.04, 0.5, 0.11), set_at + Vector3(0.06, 0.54, 0.17), CREAM)
	_drum(set_at + Vector3(0.28, 0.44, 0.16), 0.03, 0.14, BRASS, 7, 0.005)
	_drum(set_at + Vector3(-0.24, 0.44, 0.16), 0.035, 0.1, TEAL, 8, 0.025)
	_rod(set_at + Vector3(-0.24, 0.52, 0.16), set_at + Vector3(-0.2, 0.72, 0.15), 0.004, Color(0.45, 0.42, 0.20), 3)
	_drum(at + Vector3(-0.55, 1.06, 0.2), 0.06, 0.02, IRON, 12)
	_rod(at + Vector3(-0.55, 1.08, 0.2), at + Vector3(-0.5, 1.32, 0.24), 0.011, STEEL, 6)
	_drum(at + Vector3(-0.5, 1.3, 0.24), 0.028, 0.09, IRON, 10, 0.036)
	# The night's book, slips on a spike, a mug, a lamp.
	_box(at + Vector3(-0.2, 1.06, -0.02), at + Vector3(0.38, 1.085, 0.3), Color(0.22, 0.32, 0.26))
	_box(at + Vector3(-0.18, 1.085, 0.0), at + Vector3(0.36, 1.095, 0.28), CREAM)
	_rod(at + Vector3(0.62, 1.06, 0.16), at + Vector3(0.62, 1.3, 0.16), 0.004, STEEL, 4)
	for i in 5:
		_box(at + Vector3(0.55 + 0.01 * (i % 3), 1.075 + i * 0.022, 0.09), at + Vector3(0.70 + 0.01 * (i % 2), 1.08 + i * 0.022, 0.23), [CREAM, Color(0.86, 0.78, 0.52)][i % 2])
	_drum(at + Vector3(0.95, 1.06, 0.12), 0.042, 0.1, TEAL, 10, 0.045)
	_rod(at + Vector3(1.6, 1.06, 0.2), at + Vector3(1.45, 1.46, 0.2), 0.012, BRASS, 6)
	_glow_drum(at + Vector3(1.4, 1.40, 0.2), 0.11, 0.1, Color(1.0, 0.84, 0.56), 0.8, 2.0, 0.05)
	# Behind him a wall of keys, eleven hooks and nine names, and a clock for every place that matters.
	var z := 9.7
	_wall(Vector3(3.7, 0, z), Vector3(9.4, 2.9, z + 0.14))
	_box(Vector3(3.7, 0, z), Vector3(9.4, 1.1, z + 0.14), NIGHT)
	_box(Vector3(3.7, 1.1, z), Vector3(9.4, 2.9, z + 0.14), Color(0.66, 0.60, 0.44))
	_box(Vector3(3.64, 2.9, z - 0.04), Vector3(9.46, 2.98, z + 0.18), OAK)
	_letters("KESTREL CABS", Vector3(6.55, 3.16, z + 0.06), 0.42, NIGHT, 0.0, 0.0, &"title")
	_box(Vector3(5.5, 1.35, z - 0.03), Vector3(7.5, 2.05, z), OAK)
	for i in 11:
		var x := 5.68 + (i % 6) * 0.33 + 0.16 * (i / 6)
		var y := 1.92 - 0.34 * (i / 6)
		_rod(Vector3(x, y, z - 0.07), Vector3(x, y, z - 0.03), 0.008, BRASS, 5)
		if i not in [2, 8]:  # two are out
			_drum(Vector3(x, y - 0.14, z - 0.06), 0.02, 0.012, BRASS, 8)
			_box(Vector3(x - 0.006, y - 0.13, z - 0.06), Vector3(x + 0.006, y - 0.02, z - 0.055), STEEL)
			_box(Vector3(x + 0.015, y - 0.12, z - 0.058), Vector3(x + 0.055, y - 0.04, z - 0.052), [RUST, TEAL, KESTREL, CREAM][i % 4])
	for i in 3:
		var clock := Vector3(4.35 + i * 0.52, 2.42, z - 0.01) if i < 2 else Vector3(8.45, 2.3, z - 0.01)
		_round(clock, 0.2, IRON, 0.04)
		_round(clock + Vector3(0, 0, -0.035), 0.17, CREAM, 0.012)
		_hands(clock + Vector3(0, 0, -0.052), 0.14, [8.1, 8.2, 11.66][i])
	for line: Array in [["HERE", 4.35, 2.14], ["LANDFALL", 4.87, 2.14], ["THE FERRY'S IDEA", 8.45, 2.02]]:
		_letters(line[0], Vector3(line[1], line[2], z - 0.015), 0.055, NIGHT)
	_poster(Vector3(8.05, 0.95, z - 0.005), Vector3(8.75, 1.85, z - 0.005), 3)
	_box(Vector3(4.1, 1.2, z - 0.02), Vector3(5.2, 1.9, z), Color(0.10, 0.13, 0.12))  # what he has chalked up for the drivers
	_letters("HORN IS NOT A BRAKE", Vector3(4.65, 1.68, z - 0.03), 0.075, CREAM, 0.0, 0.0, &"script")
	_letters("no eels, not even in a box", Vector3(4.65, 1.5, z - 0.03), 0.06, CREAM, 0.0, 0.0, &"script")
	_letters("who took the good torch", Vector3(4.65, 1.34, z - 0.03), 0.06, KESTREL.lightened(0.3), 0.0, 0.0, &"script")
	# The board of fares, on the wall at the left, where whoever comes in with a question is sent.
	_box(Vector3(_half - 0.05, 1.05, 5.0), Vector3(_half, 2.75, 7.6), OAK)
	_box(Vector3(_half - 0.06, 1.12, 5.07), Vector3(_half - 0.05, 2.68, 7.53), Color(0.10, 0.13, 0.12))
	_letters("FARES", Vector3(_half - 0.066, 2.5, 6.3), 0.17, KESTREL.lightened(0.2), 0.0, 90.0, &"title")
	var lines := [["the ferry", "60"], ["the lighthouse", "140"], ["over the bridge", "ask"], ["back over it", "beg"], ["just drive", "by the hour"], ["Rafe's advice", "free"]]
	for i in lines.size():
		var y := 2.24 - i * 0.18
		_letters(lines[i][0], Vector3(_half - 0.066, y, 5.95), 0.10, CREAM, 0.0, 90.0, &"script")
		_letters(lines[i][1], Vector3(_half - 0.066, y, 7.1), 0.10, KESTREL.lightened(0.3), 0.0, 90.0, &"script")


## The corner in the window, where they wait for a call: a table of cards, a bench that was once in a cab, a kettle.
func _drivers() -> void:
	_box(Vector3(5.2, 0.012, 0.7), Vector3(9.6, 0.022, 4.4), Color(0.24, 0.17, 0.13), 11, 63 - 8)
	var top := Vector3(7.4, 0, 2.5)
	_wall(top + Vector3(-0.6, 0, -0.6), top + Vector3(0.6, 0.76, 0.6))
	_drum(top + Vector3(0, 0.72, 0), 0.66, 0.04, PINE.darkened(0.15), 18)
	_drum(top, 0.05, 0.72, IRON, 8)
	_drum(top, 0.3, 0.03, IRON, 12, 0.24)
	for i in 9:  # a hand nobody has finished
		var a := i * 2.4
		_turned(top + Vector3(cos(a) * 0.1 * (1 + i % 4), 0.761 + i * 0.001, sin(a) * 0.1 * (1 + i % 4)), i * 47.0, func() -> void: _box(Vector3(-0.028, 0, -0.04), Vector3(0.028, 0.002, 0.04), [CREAM, RUST, CREAM][i % 3]))
	for i in 3:
		_drum(top + Vector3(cos(i * 2.1 + 0.4) * 0.47, 0.76, sin(i * 2.1 + 0.4) * 0.47), 0.04, 0.09, [TEAL, CREAM, KESTREL][i], 10, 0.044)
	_drum(top + Vector3(0.12, 0.76, -0.3), 0.07, 0.025, STEEL, 10, 0.08)
	_seat_at(top + Vector3(-1.05, 0, 0.1), 90.0, RUST)
	_seat_at(top + Vector3(0.1, 0, 1.12), 0.0, TEAL)
	_seat_at(top + Vector3(0.1, 0, -1.1), 180.0, KESTREL)
	# The back seat of the first cab, in the corner.
	_wall(Vector3(_half - 0.85, 0, 1.2), Vector3(_half, 0.95, 3.4))
	_box(Vector3(_half - 0.82, 0, 1.2), Vector3(_half - 0.05, 0.16, 3.4), IRON)
	for i in 3:
		_box(Vector3(_half - 0.84, 0.16, 1.22 + i * 0.73), Vector3(_half - 0.2, 0.46, 1.92 + i * 0.73), Color(0.36, 0.15, 0.10))
		_box(Vector3(_half - 0.28, 0.46, 1.22 + i * 0.73), Vector3(_half - 0.04, 1.0, 1.92 + i * 0.73), Color(0.33, 0.14, 0.09))
	_letters("CAB No. 1, RESTING", Vector3(_half - 0.01, 1.24, 2.3), 0.10, NIGHT, 0.0, 90.0)
	# Kettle and cups, on a shelf that leans on the desk's side wall.
	_block(Vector3(_half - 0.62, 0, 3.75), Vector3(_half - 0.02, 0.92, 4.65), PINE.darkened(0.1))
	_box(Vector3(_half - 0.65, 0.92, 3.72), Vector3(_half - 0.02, 0.96, 4.68), OAK)
	_drum(Vector3(_half - 0.33, 0.96, 4.0), 0.12, 0.05, IRON, 12)
	_drum(Vector3(_half - 0.33, 1.01, 4.0), 0.11, 0.17, STEEL, 14, 0.07)
	_rod(Vector3(_half - 0.43, 1.1, 4.0), Vector3(_half - 0.56, 1.19, 4.0), 0.018, STEEL, 6)
	for i in 4:
		_drum(Vector3(_half - 0.2 - 0.14 * (i % 2), 0.96, 4.3 + 0.13 * (i / 2)), 0.036, 0.08, [CREAM, TEAL, RUST, CREAM][i], 9, 0.04)
	_plant(Vector3(4.4, 0, 0.75))


## Ground marked out for the cab that CabOffice puts there, and what lies round it.
func _parked(at: Vector3) -> void:
	_wall(at + Vector3(-0.95, 0, -2.3), at + Vector3(0.95, 1.5, 2.3))
	for x: float in [-1.5, 1.42]:
		_box(at + Vector3(x, 0.012, -2.9), at + Vector3(x + 0.08, 0.017, 2.9), CREAM.darkened(0.2), 11, 4)
	_box(at + Vector3(-1.5, 0.012, 2.82), at + Vector3(1.5, 0.017, 2.9), CREAM.darkened(0.2), 11, 4)
	_drum(at + Vector3(0.3, 0.012, -1.6), 0.34, 0.03, IRON, 14)  # a tray under the drip
	_box(at + Vector3(1.55, 0, -2.5), at + Vector3(1.95, 0.24, -2.2), RUST)
	_rod(at + Vector3(1.55, 0.3, -2.35), at + Vector3(1.95, 0.3, -2.35), 0.012, STEEL, 5)
	for i in 3:
		_rod(at + Vector3(1.62 + i * 0.1, 0.02, -1.9), at + Vector3(1.72 + i * 0.1, 0.02, -1.62), 0.012, STEEL, 5)
	# Along the wall: number plates of those that are no more.
	for i in 6:
		var z := 2.0 + i * 0.9
		_box(Vector3(-_half, 1.72 + 0.16 * (i % 2), z), Vector3(-_half + 0.02, 1.9 + 0.16 * (i % 2), z + 0.56), [CREAM, KESTREL][i % 2])
		_letters("KC %02d" % [3, 7, 4, 9, 2, 6][i], Vector3(-_half + 0.024, 1.80 + 0.16 * (i % 2), z + 0.28), 0.12, IRON, 0.0, -90.0)


## Tyres, an engine on its stand and a bench, in the corner nobody tidies.
func _workshop(back: float) -> void:
	for spot: Array in [[-10.4, 9.2, 5], [-10.35, 10.0, 4], [-9.6, 9.5, 3]]:
		for i: int in spot[2]:
			_tyre(Vector3(float(spot[0]) + 0.03 * (i % 2), i * 0.215, spot[1]))
		_wall(Vector3(spot[0] - 0.33, 0, spot[1] - 0.33), Vector3(spot[0] + 0.33, 0.21 * spot[2], spot[1] + 0.33))
	_engine(Vector3(-7.9, 0, 9.6))
	_block(Vector3(-9.6, 0.84, back - 0.7), Vector3(-4.6, 0.91, back), PINE)
	_wall(Vector3(-9.6, 0, back - 0.7), Vector3(-4.6, 0.84, back))
	for x: float in [-9.5, -7.15, -4.75]:
		_box(Vector3(x, 0, back - 0.62), Vector3(x + 0.1, 0.84, back - 0.05), IRON)
	_box(Vector3(-9.5, 0.26, back - 0.6), Vector3(-4.7, 0.3, back - 0.05), PINE)
	_box(Vector3(-9.5, 1.2, back - 0.04), Vector3(-4.7, 2.4, back), Color(0.62, 0.56, 0.42))
	for i in 13:
		var x := -9.3 + i * 0.35
		var y := 1.95 if i % 2 else 2.25
		var long := 0.18 + 0.05 * (i % 5)
		_box(Vector3(x, y - long, back - 0.06), Vector3(x + 0.025, y, back - 0.04), STEEL)
		_box(Vector3(x - 0.02, y - long - 0.05, back - 0.065), Vector3(x + 0.045, y - long, back - 0.035), [RUST, IRON, KESTREL][i % 3])
	for i in 3:
		_drum(Vector3(-6.4 + i * 0.4, 0.3, back - 0.35), 0.14, 0.34, [TEAL, KESTREL, IRON][i], 10)
	for i in 2:  # roof lamps that wait for a cab, one of them lit to see whether it still does
		_box(Vector3(-9.2 + i * 0.6, 0.91, back - 0.5), Vector3(-8.76 + i * 0.6, 0.96, back - 0.3), IRON)
		if i == 0:
			_box(Vector3(-9.17, 0.96, back - 0.48), Vector3(-8.79, 1.1, back - 0.32), CREAM)
		else:
			_glow_box(Vector3(-8.57, 0.96, back - 0.48), Vector3(-8.19, 1.1, back - 0.32), Color(1.0, 0.74, 0.34), 1.8)
	_rod(Vector3(-6.0, 0.91, back - 0.4), Vector3(-5.2, 0.91, back - 0.4), 0.03, STEEL, 8)
	_box(Vector3(-5.9, 0.91, back - 0.35), Vector3(-5.5, 0.97, back - 0.1), RUST)
	for i in 2:
		_drum(Vector3(-_half + 0.42, 0, 11.4 + i * 0.7), 0.29, 0.88, [RUST, NIGHT][i], 14)
	_wall(Vector3(-_half, 0, 11.1), Vector3(-_half + 0.72, 0.9, 12.45))


## The island as it is, drawn from the land itself, with a pin where the office is and thread to where they go.
func _chart_wall(back: float) -> void:
	var low := Vector3(-CHART.x * 0.5, 1.0, back - 0.05)
	_box(low + Vector3(-0.08, -0.08, 0.0), low + Vector3(CHART.x + 0.08, CHART.y + 0.08, 0.05), OAK)
	_box(low + Vector3(0, 0, -0.008), low + Vector3(CHART.x, CHART.y, 0), Color(0.42, 0.56, 0.60), 11, 32)
	var cell := COVERS / ACROSS
	var size := CHART.x / ACROSS
	var middle := Vector2(180.0, 20.0)
	var rows := floori(CHART.y / size)
	for row in rows:
		var z := middle.y + (row - rows * 0.5 + 0.5) * cell
		var from := -1
		var tone := 0
		for column in ACROSS + 1:
			var height := _parts.land.height(middle.x + (column - (ACROSS - 1) * 0.5) * cell, z) if column < ACROSS else -1.0
			var now := 0 if height < 0.3 else 1 if height < 22.0 else 2 if height < 70.0 else 3
			if now != tone:
				if tone > 0:  # west is on the left as one looks at it, which is towards +x here
					var a := CHART.x - from * size
					var b := CHART.x - column * size
					_box(low + Vector3(b, CHART.y - (row + 1) * size, -0.014), low + Vector3(a, CHART.y - row * size, -0.008), [CREAM, Color(0.78, 0.72, 0.54), Color(0.66, 0.64, 0.42), Color(0.56, 0.50, 0.36)][tone], 11, 32)
				from = column
				tone = now
	var on := func(at: Vector2) -> Vector3: return low + Vector3(CHART.x * 0.5 - (at.x - middle.x) / COVERS * CHART.x, CHART.y * 0.5 - (at.y - middle.y) / COVERS * CHART.x, -0.03)
	var office: Vector3 = on.call(Vector2(_lot.transform.origin.x, _lot.transform.origin.z))
	for id: StringName in [&"garage", &"lighthouse", &"ferry_terminal", &"hospital", &"bar", &"cable_car_base"]:
		if not _parts.land.places.has(id):
			continue
		var at := (_parts.land.places[id] as Transform3D).origin
		var pin: Vector3 = on.call(Vector2(at.x, at.z))
		if pin.x > low.x and pin.x < low.x + CHART.x and pin.y > low.y and pin.y < low.y + CHART.y:
			_rod(office, pin, 0.004, RUST, 3)
			_drum(pin + Vector3(0, -0.02, 0), 0.022, 0.04, [TEAL, CREAM, BRASS][hash(id) % 3], 8)
	_drum(office + Vector3(0, -0.03, 0), 0.034, 0.06, RUST, 8)
	_letters("PORT MAREN, AND HOW LONG IT TAKES", Vector3(0, low.y + CHART.y + 0.2, back - 0.03), 0.15, NIGHT)
	_box(low + Vector3(0.1, 0.1, -0.012), low + Vector3(1.4, 0.4, -0.008), CREAM)
	_letters("add ten if there is a tram", low + Vector3(0.75, 0.25, -0.016), 0.075, NIGHT, 0.0, 0.0, &"script")


## Nine lockers behind Rafe's wall, and one of them hers.
func _lockers(back: float) -> void:
	_wall(Vector3(4.2, 0, back - 0.5), Vector3(9.6, 2.0, back))
	for i in 9:
		var x := 4.2 + i * 0.6
		_box(Vector3(x, 0.08, back - 0.48), Vector3(x + 0.58, 2.0, back), NIGHT.lightened(0.05 * (i % 2)))
		_box(Vector3(x + 0.03, 0.12, back - 0.5), Vector3(x + 0.55, 1.95, back - 0.48), NIGHT.lightened(0.10))
		for k in 4:
			_box(Vector3(x + 0.14, 1.62 + k * 0.05, back - 0.505), Vector3(x + 0.44, 1.64 + k * 0.05, back - 0.5), IRON)
		_box(Vector3(x + 0.08, 1.0, back - 0.525), Vector3(x + 0.11, 1.14, back - 0.5), STEEL)
		if i != 4:
			_box(Vector3(x + 0.2, 1.36, back - 0.505), Vector3(x + 0.42, 1.46, back - 0.5), [CREAM, KESTREL, TEAL][i % 3])
	_letters("I. V.", Vector3(4.2 + 4 * 0.6 + 0.29, 1.38, back - 0.51), 0.09, KESTREL.lightened(0.25), 0.0, 0.0, &"script")
	_wall(Vector3(5.2, 0, 11.6), Vector3(8.8, 0.44, 12.0))
	_box(Vector3(5.2, 0.38, 11.6), Vector3(8.8, 0.44, 12.0), PINE)
	for x: float in [5.4, 8.5]:
		_box(Vector3(x, 0, 11.65), Vector3(x + 0.08, 0.38, 11.95), IRON)
	for i in 2:
		_box(Vector3(8.0 + i * 0.16, 0, 11.7), Vector3(8.1 + i * 0.16, 0.16, 11.96), Color(0.14, 0.10, 0.08))
