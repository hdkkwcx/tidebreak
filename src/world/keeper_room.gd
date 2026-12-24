class_name KeeperRoom
extends Interiors
## The one room of the keeper's house beside the lighthouse. Like the ferry hall it belongs to a landmark, so it is built
## once, and its outer walls with it.

const PLACE := &"lighthouse"
const AT := Vector3(-7.85, 0.25, 7.0)  # doorstep, from the front of the lighthouse's lot
const WIDE := 5.3
const DEEP := 7.5
const TALL := 2.95
const SKIN := 0.28
const DOOR := Vector2(-0.55, 0.55)
const HEAD := 2.15
const PANES: Array[Vector2] = [Vector2(-2.05, -1.05), Vector2(1.05, 2.05)]  # from and to, in the front
const SILL := 0.95
const LINTEL := 2.1


static func room(map: WorldMap) -> Dictionary:
	var xf := frame(map)
	var spot := func(x: float, z: float, turn: float) -> Transform3D:
		return xf * Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, 0, z))
	return {"door": xf, "counter": spot.call(0.1, 3.0, 180.0), "clerk": spot.call(0.3, 5.0, 0.0), "over_water": true,
		"bounds": xf * Transform3D(Basis.IDENTITY, Vector3(0, TALL * 0.5, DEEP * 0.5)), "size": Vector3(WIDE - SKIN * 2.0, TALL, DEEP)}


static func frame(map: WorldMap) -> Transform3D:
	return map.places[PLACE] * Transform3D(Basis.IDENTITY, AT)


## Pieces of the house's shell as [low, high], in room space: two ends, the back, and the front round its openings.
static func shell() -> Array[Array]:
	var w := WIDE * 0.5
	var out: Array[Array] = [
		[Vector3(-w, -0.05, 0), Vector3(-w + SKIN, 3.15, DEEP)], [Vector3(w - SKIN, -0.05, 0), Vector3(w, 3.15, DEEP)],
		[Vector3(-w + SKIN, -0.05, DEEP - SKIN), Vector3(w - SKIN, 3.15, DEEP)],
		[Vector3(-w + SKIN, TALL, 0), Vector3(w - SKIN, 3.15, DEEP - SKIN)],
		[Vector3(DOOR.x, HEAD, 0), Vector3(DOOR.y, TALL, SKIN)],
	]
	for run: Array in [[-w + SKIN, PANES[0], DOOR.x], [DOOR.y, PANES[1], w - SKIN]]:
		var gap: Vector2 = run[1]
		out.append([Vector3(run[0], -0.05, 0), Vector3(gap.x, TALL, SKIN)])
		out.append([Vector3(gap.y, -0.05, 0), Vector3(run[2], TALL, SKIN)])
		out.append([Vector3(gap.x, -0.05, 0), Vector3(gap.y, SILL, SKIN)])
		out.append([Vector3(gap.x, LINTEL, 0), Vector3(gap.y, TALL, SKIN)])
	return out


## Draws the room into parts, whose origin must be the world's.
func fit_out(parts: CityParts, map: WorldMap) -> void:
	_parts = parts
	_xf = frame(map)
	_half = WIDE * 0.5 - SKIN - 0.012  # clear of the shell, which is drawn from outside
	_tall = TALL - 0.012
	_deep = DEEP - SKIN - 0.012
	_random.seed = map.seed + 91
	_solid = MeshBatch.new()
	_spec = {"floor": &"boards", "wall": Color(0.80, 0.77, 0.67), "dado": Color(0.24, 0.38, 0.39), "dado_high": 1.05}
	for piece in shell():
		_wall(piece[0], piece[1])
	_wall(Vector3(-WIDE * 0.5, -0.4, -0.1), Vector3(WIDE * 0.5, 0.012, DEEP))
	_shell(Color(0.72, 0.68, 0.58))
	_front()
	_living()
	_trade()
	_pendant(0.3, 3.6, 0.7, RUST, 0.26)
	_pendant(-0.9, 6.0, 0.6, CREAM, 0.2)
	_parts.rooms.append({"place": PLACE, "mesh": _solid, "lamps": _lamps, "xf": _xf, "size": Vector3(_half * 2.0, _tall, _deep)})


## The inside of the front wall, its two windows and the door standing open.
func _front() -> void:
	var z := SKIN
	for piece in shell().slice(4):
		var low: Vector3 = piece[0]
		var high: Vector3 = piece[1]
		for band: Array in [[0.0, 1.05, _spec.dado], [1.05, TALL, _spec.wall]]:
			var a := maxf(low.y, band[0])
			var b := minf(high.y, band[1])
			if b - a > 0.005:
				_box(Vector3(low.x, a, z), Vector3(high.x, b, z + 0.012), band[2], 11, 16)
	for gap: Vector2 in PANES:
		_box(Vector3(gap.x, SILL, 0), Vector3(gap.y, SILL + 0.03, z + 0.12), OAK)
		_box(Vector3(gap.x, LINTEL - 0.02, 0), Vector3(gap.y, LINTEL, z), CREAM)
		for x: float in [gap.x, (gap.x + gap.y) * 0.5 - 0.02, gap.y - 0.04]:
			_box(Vector3(x, SILL, 0.1), Vector3(x + 0.04, LINTEL, 0.15), CREAM)
		_box(Vector3(gap.x, 1.52, 0.1), Vector3(gap.y, 1.56, 0.15), CREAM)
		_pane(Vector3(gap.x, SILL, 0.125), Vector3(gap.y, SILL, 0.125), Vector3.UP * (LINTEL - SILL))
		_wall(Vector3(gap.x, SILL, 0.05), Vector3(gap.y, LINTEL, 0.2))
	for x: float in [DOOR.x, DOOR.y - 0.05]:
		_box(Vector3(x, 0, 0), Vector3(x + 0.05, HEAD, z + 0.02), TEAL)
	_box(Vector3(DOOR.y + 0.02, 0.02, z + 0.02), Vector3(DOOR.y + 0.07, HEAD - 0.04, z + 1.02), TEAL)
	_box(Vector3(-0.5, 0.012, 0.5), Vector3(0.5, 0.03, 1.15), Color(0.40, 0.32, 0.20), 11, 63 - 8)


## Bunk, stove, table and what hangs on the walls.
func _living() -> void:
	var back := _deep - 0.02
	_block(Vector3(-_half + 0.03, 0, back - 2.0), Vector3(-_half + 0.95, 0.42, back), DARK_OAK)
	_box(Vector3(-_half + 0.05, 0.42, back - 1.95), Vector3(-_half + 0.92, 0.56, back - 0.05), CREAM)
	_box(Vector3(-_half + 0.04, 0.46, back - 1.97), Vector3(-_half + 0.94, 0.60, back - 0.6), Color(0.22, 0.34, 0.42))
	for i in 3:
		_box(Vector3(-_half + 0.035, 0.598, back - 1.8 + i * 0.4), Vector3(-_half + 0.945, 0.604, back - 1.72 + i * 0.4), Color(0.75, 0.62, 0.36))
	_box(Vector3(-_half + 0.15, 0.56, back - 0.48), Vector3(-_half + 0.8, 0.68, back - 0.1), Color(0.88, 0.86, 0.80))
	for i in 3:
		_box(Vector3(-_half + 0.1 + i * 0.28, 0.12, back - 2.02), Vector3(-_half + 0.34 + i * 0.28, 0.34, back - 2.0), OAK)
	# An iron stove with its pipe, a kettle, and wood beside it.
	_block(Vector3(_half - 0.72, 0.16, 4.9), Vector3(_half - 0.12, 0.82, 5.5), IRON)
	for x: float in [_half - 0.7, _half - 0.2]:
		for z: float in [4.94, 5.4]:
			_box(Vector3(x, 0, z), Vector3(x + 0.05, 0.16, z + 0.05), IRON)
	_box(Vector3(_half - 0.76, 0.82, 4.86), Vector3(_half - 0.08, 0.86, 5.54), IRON)
	_parts.light(_xf, Vector3(_half - 0.735, 0.32, 5.06), Vector3(_half - 0.72, 0.52, 5.34), Color(1.0, 0.42, 0.12), 2.2, 3.0, 2)
	_rod(Vector3(_half - 0.42, 0.86, 5.35), Vector3(_half - 0.42, TALL, 5.35), 0.07, IRON, 10)
	_drum(Vector3(_half - 0.45, 0.86, 5.05), 0.11, 0.13, Color(0.20, 0.40, 0.42), 12, 0.08)
	_rod(Vector3(_half - 0.56, 0.93, 5.05), Vector3(_half - 0.66, 1.02, 5.05), 0.014, Color(0.20, 0.40, 0.42), 5)
	for i in 7:
		_rod(Vector3(_half - 0.62, 0.07 + 0.12 * (i / 3), 5.85 + 0.13 * (i % 3)), Vector3(_half - 0.1, 0.07 + 0.12 * (i / 3), 5.85 + 0.13 * (i % 3)), 0.055, OAK.darkened(0.1 * (i % 3)), 7)
	_wall(Vector3(_half - 0.65, 0, 5.75), Vector3(_half - 0.08, 0.4, 6.25))
	# The table where the log is kept.
	_block(Vector3(-0.7, 0.72, 3.65), Vector3(0.95, 0.77, 4.4), OAK)
	_wall(Vector3(-0.65, 0, 3.7), Vector3(0.9, 0.72, 4.35))
	for corner: Vector2 in [Vector2(-0.65, 3.7), Vector2(0.84, 3.7), Vector2(-0.65, 4.29), Vector2(0.84, 4.29)]:
		_box(Vector3(corner.x, 0, corner.y), Vector3(corner.x + 0.06, 0.72, corner.y + 0.06), OAK)
	for side: float in [0.0, 0.24]:
		_box(Vector3(-0.1 + side, 0.77, 3.85), Vector3(0.13 + side, 0.795, 4.18), CREAM)
	_box(Vector3(-0.12, 0.768, 3.83), Vector3(0.39, 0.78, 4.2), Color(0.30, 0.10, 0.08))
	_drum(Vector3(0.7, 0.77, 3.95), 0.045, 0.1, TEAL, 10)
	_drum(Vector3(-0.5, 0.77, 4.1), 0.045, 0.1, RUST, 10)
	_stool(Vector3(-0.95, 0, 4.9))
	# Oilskins on their hooks and a round clock.
	_box(Vector3(-_half, 1.78, 1.0), Vector3(-_half + 0.03, 1.86, 2.4), DARK_OAK)
	for i in 3:
		var z := 1.15 + i * 0.45
		var tone: Color = [Color(0.72, 0.52, 0.12), Color(0.74, 0.55, 0.14), Color(0.20, 0.27, 0.33)][i]
		_box(Vector3(-_half + 0.03, 1.72, z + 0.05), Vector3(-_half + 0.1, 1.8, z + 0.25), tone)
		_box(Vector3(-_half + 0.03, 0.8 + 0.08 * i, z), Vector3(-_half + 0.14, 1.72, z + 0.32), tone)
		_box(Vector3(-_half + 0.03, 1.1, z - 0.06), Vector3(-_half + 0.1, 1.68, z), tone.darkened(0.12))
		_box(Vector3(-_half + 0.05, 0, z + 0.02), Vector3(-_half + 0.3, 0.3, z + 0.13), IRON)


## The keeper's work: a spare lens, glasses, oil, rope and the wireless.
func _trade() -> void:
	var back := _deep - 0.02
	_block(Vector3(0.3, 0, back - 0.6), Vector3(1.3, 0.6, back), DARK_OAK)
	var hub := Vector3(0.8, 0.6, back - 0.32)
	for i in 9:
		var t := (i - 4) / 4.0
		var r := 0.17 + 0.075 * sqrt(maxf(1.0 - t * t, 0.0))
		_drum(hub + Vector3(0, 0.06 + i * 0.075, 0), r, 0.05, Color(0.62, 0.78, 0.74), 16, r * 0.9)
		_drum(hub + Vector3(0, 0.11 + i * 0.075, 0), r * 0.93, 0.025, BRASS, 16)
	_drum(hub, 0.22, 0.06, BRASS, 16)
	_drum(hub + Vector3(0, 0.735, 0), 0.19, 0.05, BRASS, 16, 0.1)
	_shelving(Vector3(-0.55, 0, back), 0.0, 1.3, 2.1, 0.32, 5, PINE, _tins([BRASS, RUST, CREAM, TEAL]))
	_block(Vector3(_half - 0.5, 0.82, 2.0), Vector3(_half - 0.03, 0.87, 3.7), PINE)
	_wall(Vector3(_half - 0.48, 0, 2.05), Vector3(_half - 0.05, 0.82, 3.65))
	for z: float in [2.05, 3.55]:
		_box(Vector3(_half - 0.47, 0, z), Vector3(_half - 0.05, 0.82, z + 0.08), DARK_OAK)
	_box(Vector3(_half - 0.4, 0.87, 2.2), Vector3(_half - 0.08, 1.2, 2.75), IRON)
	_parts.light(_xf, Vector3(_half - 0.408, 1.04, 2.28), Vector3(_half - 0.4, 1.14, 2.5), Color(1.0, 0.7, 0.3), 1.6, 2.2, 2)
	for i in 3:
		_drum(Vector3(_half - 0.41, 0.94, 2.3 + i * 0.14), 0.02, 0.03, BRASS, 8)
	_box(Vector3(_half - 0.03, 1.4, 2.0), Vector3(_half - 0.005, 2.3, 3.6), Color(0.74, 0.76, 0.66))
	for i in 11:
		_box(Vector3(_half - 0.034, 1.5 + 0.07 * ((i * 5) % 11), 2.1 + i * 0.13), Vector3(_half - 0.03, 1.52 + 0.07 * ((i * 5) % 11), 2.19 + i * 0.13), TEAL)
	for i in 4:
		_drum(Vector3(_half - 0.27, 0.87 + i * 0.05, 3.3), 0.17 - 0.012 * (i % 2), 0.05, Color(0.66, 0.55, 0.36), 14)
