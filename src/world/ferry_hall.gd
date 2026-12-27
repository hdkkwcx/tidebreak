class_name FerryHall
extends Interiors
## The waiting hall on the ferry pier, with the Harbour Trust's shift office in one corner. It belongs to a landmark, so
## it is built once with the pier and not with a chunk. Room space is that of Interiors: x to the left of someone
## walking in, z from the street front toward the water.

const PLACE := &"ferry_terminal"
const LOCKER := Vector3(18.9, 0, 11.7)  # front of number nine
const START := 9.0  # how far behind the pier's front edge the hall begins
const WIDE := 40.0
const DEEP := 18.0
const TALL := 6.0
const DOOR := Vector2(-1.8, 1.8)  # from and to, in the street front
const WATER_DOOR := Vector2(5.6, 9.2)  # in the front toward the pier
const OFFICE := Rect2(-19.7, 10.8, 8.4, 7.0)  # x, z, width, depth
const OFFICE_TALL := 2.7
const DESK := Vector3(-16.6, 0, 15.3)  # where one stands to read the shift ledger

## Rounds of the men on watch: x and z of the spots they walk between. They begin at the first, away from the street door.
const ROUNDS: Array[PackedVector2Array] = [
	[Vector2(-10.2, 9.2), Vector2(0, 9.2), Vector2(0, 3.0), Vector2(-10.2, 3.0)],
	[Vector2(7.4, 16.2), Vector2(-9.8, 16.2), Vector2(-9.8, 10.6), Vector2(1.6, 10.6)],
	[Vector2(8.2, 11.0), Vector2(16.0, 11.0), Vector2(8.2, 10.4), Vector2(3.4, 9.4), Vector2(3.4, 4.0)],
]


static func hall(map: WorldMap) -> Dictionary:
	var xf := frame(map)
	var spot := func(x: float, z: float, turn: float) -> Transform3D:
		return xf * Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, 0, z))
	return {"door": xf, "counter": spot.call(13.0, 4.6, 180.0), "clerk": spot.call(13.0, 6.6, 0.0), "over_water": true,
		"bounds": xf * Transform3D(Basis.IDENTITY, Vector3(0, TALL * 0.5, DEEP * 0.5)), "size": Vector3(WIDE - 0.6, TALL, DEEP)}


static func frame(map: WorldMap) -> Transform3D:
	return map.places[PLACE] * Transform3D(Basis.IDENTITY, Vector3(0, 0, START))


## Draws the hall into parts, whose origin must be the world's.
func fit_out(parts: CityParts, map: WorldMap) -> void:
	_parts = parts
	_xf = frame(map)
	_half = WIDE * 0.5 - 0.3
	_tall = TALL
	_deep = DEEP
	_random.seed = map.seed + 90
	_solid = MeshBatch.new()
	_fronts()
	_waiting_room()
	_ticket_counter()
	_office()
	_freight()
	for x: float in [-13.0, -4.5, 4.5, 13.0]:
		for z: float in [4.2, 12.6]:
			if not OFFICE.grow(0.5).has_point(Vector2(x, z)):
				_pendant(x, z, 1.3, TEAL, 0.42)
	_parts.rooms.append({"place": PLACE, "mesh": _solid, "lamps": _lamps, "xf": _xf, "size": Vector3(_half * 2.0, _tall, _deep)})


## Glazed fronts to the street and the water, each with a doorway that stands open.
func _fronts() -> void:
	for front: Array in [[0.0, DOOR], [_deep, WATER_DOOR]]:
		var z: float = front[0]
		var gap: Vector2 = front[1]
		for run: Vector2 in [Vector2(-_half, gap.x), Vector2(gap.y, _half)]:
			_wall(Vector3(run.x, 0, z - 0.12), Vector3(run.y, _tall, z + 0.12))
			_box(Vector3(run.x, 0, z - 0.14), Vector3(run.y, 0.4, z + 0.14), DARK_OAK)
			_pane(Vector3(run.x, 0.4, z), Vector3(run.y, 0.4, z), Vector3.UP * (_tall - 0.4))
			var posts := maxi(roundi((run.y - run.x) / 2.9), 1)
			for i in posts + 1:
				var x := lerpf(run.x, run.y, float(i) / posts)
				_box(Vector3(x - 0.07, 0, z - 0.15), Vector3(x + 0.07, _tall, z + 0.15), TEAL)
		_wall(Vector3(gap.x, 2.8, z - 0.12), Vector3(gap.y, _tall, z + 0.12))
		_box(Vector3(gap.x, 2.7, z - 0.16), Vector3(gap.y, 2.95, z + 0.16), TEAL)
		_pane(Vector3(gap.x, 2.95, z), Vector3(gap.y, 2.95, z), Vector3.UP * (_tall - 2.95))
	# Lined end walls.
	for side: float in [-1.0, 1.0]:
		var x := side * _half
		_wall(Vector3(minf(x, x + side * 0.3), 0, 0), Vector3(maxf(x, x + side * 0.3), _tall, _deep))
		_box(Vector3(minf(x, x - side * 0.06), 0, 0), Vector3(maxf(x, x - side * 0.06), 1.3, _deep), TEAL)
		_box(Vector3(minf(x, x - side * 0.03), 1.3, 0), Vector3(maxf(x, x - side * 0.03), _tall, _deep), CREAM)
	# Terrazzo in two tones with a darker border.
	var u := Vector2(5, 1)
	var wide := 26
	var long := 12
	for i in wide:
		for j in long:
			var a := Vector3(lerpf(-_half, _half, float(i) / wide), 0.012, lerpf(0.0, _deep, float(j) / long))
			var b := Vector3(lerpf(-_half, _half, (i + 1.0) / wide), 0.012, lerpf(0.0, _deep, (j + 1.0) / long))
			var edge := i == 0 or j == 0 or i == wide - 1 or j == long - 1
			var tone := (Color(0.34, 0.42, 0.42) if edge else (Color(0.66, 0.63, 0.56) if (i + j) % 2 else Color(0.58, 0.57, 0.53))) * _random.randf_range(0.95, 1.04)
			_solid.quad(_xf * Vector3(a.x, a.y, b.z), _xf * b, _xf * Vector3(b.x, a.y, a.z), _xf * a, paint(tone), u, u, u, u)


## Pillars, and benches set back to back: high enough to hide someone who crouches.
func _waiting_room() -> void:
	for at: Vector2 in [Vector2(-7.0, 5.9), Vector2(7.0, 5.9), Vector2(-7.0, 12.9), Vector2(7.0, 12.9)]:
		_drum(Vector3(at.x, 0, at.y), 0.34, _tall, CREAM, 14)
		_drum(Vector3(at.x, 0, at.y), 0.40, 0.9, TEAL, 14)
		_wall(Vector3(at.x - 0.3, 0, at.y - 0.3), Vector3(at.x + 0.3, _tall, at.y + 0.3))
	for z: float in [4.6, 7.6, 12.9]:
		_bench(-3.9, z, 3.9)
	_bench(4.1, 13.2, 3.4)
	_block(Vector3(0.9, 0, 6.9), Vector3(1.9, 0.62, 7.9), IRON)  # a planter
	for i in 9:
		var a := TAU * i / 9.0
		_rod(Vector3(1.4, 0.6, 7.4), Vector3(1.4 + cos(a) * 0.55, 1.25 + 0.25 * (i % 3), 7.4 + sin(a) * 0.5), 0.03, Color(0.20, 0.36, 0.17), 4)
	# The departures board hangs over the way to the boats.
	_box(Vector3(2.0, 3.5, 10.0), Vector3(7.4, 4.9, 10.16), IRON)
	for row in 5:
		_parts.light(_xf, Vector3(2.2, 3.62 + row * 0.25, 9.985), Vector3(3.9, 3.74 + row * 0.25, 9.995), Color(1.0, 0.72, 0.32), 1.6, 2.2)
		_parts.light(_xf, Vector3(4.4, 3.62 + row * 0.25, 9.985), Vector3(4.4 + _random.randf_range(1.2, 2.6), 3.74 + row * 0.25, 9.995), Color(0.95, 0.9, 0.75), 1.4, 2.0)
	for x: float in [2.3, 7.1]:
		_rod(Vector3(x, 4.9, 10.08), Vector3(x, _tall, 10.08), 0.02, IRON, 4)


func _bench(x: float, z: float, long: float) -> void:
	_wall(Vector3(x, 0, z - 0.5), Vector3(x + long, 0.46, z + 0.5))
	_wall(Vector3(x, 0, z - 0.07), Vector3(x + long, 1.28, z + 0.07))
	_box(Vector3(x, 0.1, z - 0.06), Vector3(x + long, 1.28, z + 0.06), OAK)
	_box(Vector3(x - 0.03, 1.24, z - 0.09), Vector3(x + long + 0.03, 1.31, z + 0.09), DARK_OAK)
	for side: float in [-1.0, 1.0]:
		var near := z + side * 0.06
		var far := z + side * 0.5
		for i in 4:
			var from := lerpf(near, far, i / 4.0)
			var to := lerpf(near, far, (i + 0.86) / 4.0)
			_box(Vector3(x, 0.42, minf(from, to)), Vector3(x + long, 0.46, maxf(from, to)), PINE)
	for i in 3:
		var foot := lerpf(x + 0.1, x + long - 0.18, i / 2.0)
		_box(Vector3(foot, 0, z - 0.46), Vector3(foot + 0.08, 0.42, z + 0.46), IRON)


func _ticket_counter() -> void:
	_block(Vector3(9.4, 0, 5.2), Vector3(17.0, 1.08, 5.9), OAK)
	_box(Vector3(9.3, 1.08, 5.1), Vector3(17.1, 1.14, 6.0), DARK_OAK)
	for i in 3:
		var x := 9.7 + i * 2.5
		_pane(Vector3(x, 1.14, 5.55), Vector3(x + 1.9, 1.14, 5.55), Vector3.UP * 1.0)
		_box(Vector3(x - 0.05, 1.14, 5.5), Vector3(x, 2.2, 5.6), BRASS)
		_box(Vector3(x + 1.9, 1.14, 5.5), Vector3(x + 1.95, 2.2, 5.6), BRASS)
		_box(Vector3(x + 0.5, 1.14, 5.62), Vector3(x + 1.1, 1.3, 5.9), IRON)
	_block(Vector3(9.4, 0, 8.2), Vector3(17.0, 2.3, 8.7), TEAL)
	for i in 6:
		_poster(Vector3(9.8 + i * 1.2, 1.0, 8.18), Vector3(10.6 + i * 1.2, 2.1, 8.2), i + 2)
	_wall(Vector3(16.6, 0, 5.9), Vector3(17.0, 1.08, 8.2))
	_box(Vector3(16.6, 0, 5.9), Vector3(17.0, 1.08, 8.2), OAK)
	# Left luggage: twelve lockers at the end wall.
	_block(Vector3(LOCKER.x, 0, 9.4), Vector3(_half - 0.02, 1.9, 12.0), TEAL)
	for i in 12:
		var low := Vector3(LOCKER.x - 0.02, 0.1 + (i % 3) * 0.6, 9.45 + (i / 3) * 0.635)
		_box(low, low + Vector3(0.02, 0.54, 0.58), RUST if i == 8 else TEAL.lightened(0.12))
		_box(low + Vector3(-0.015, 0.25, 0.46), low + Vector3(0.0, 0.33, 0.51), BRASS)
	# A shuttered coffee stand toward the water.
	_block(Vector3(12.2, 0, 13.0), Vector3(16.8, 2.4, 15.2), RUST)
	_box(Vector3(11.9, 2.4, 12.7), Vector3(17.1, 2.52, 15.5), CREAM)
	for i in 9:
		_box(Vector3(12.5, 1.1 + i * 0.13, 12.97), Vector3(16.5, 1.2 + i * 0.13, 13.0), STEEL)


## Half-glazed partitions. One way in faces the hall, the other the water side.
func _office() -> void:
	var x0 := OFFICE.position.x
	var x1 := OFFICE.end.x
	var z0 := OFFICE.position.y
	var z1 := _deep
	# Toward the street, with a door near the end wall; toward the hall, with a door near the water.
	for run: Array in [[Vector2(x0 + 2.4, z0), Vector2(x1, z0)], [Vector2(x0, z0), Vector2(x0 + 1.1, z0)], [Vector2(x1, z0), Vector2(x1, 14.9)], [Vector2(x1, 16.3), Vector2(x1, z1)]]:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var low := Vector3(minf(a.x, b.x) - 0.05, 0, minf(a.y, b.y) - 0.05)
		var high := Vector3(maxf(a.x, b.x) + 0.05, 0, maxf(a.y, b.y) + 0.05)
		_wall(low, high + Vector3.UP * OFFICE_TALL)
		_box(low, high + Vector3.UP * 1.25, OAK)
		_pane(Vector3(a.x, 1.25, a.y), Vector3(b.x, 1.25, b.y), Vector3.UP * (OFFICE_TALL - 1.4))
		_box(low + Vector3.UP * (OFFICE_TALL - 0.15), high + Vector3.UP * OFFICE_TALL, DARK_OAK)
		var posts := maxi(roundi(a.distance_to(b) / 1.5), 1)
		for i in posts + 1:
			var p := a.lerp(b, float(i) / posts)
			_box(Vector3(p.x - 0.06, 0, p.y - 0.06), Vector3(p.x + 0.06, OFFICE_TALL, p.y + 0.06), DARK_OAK)
	# The desk with the shift ledger under a lamp.
	_block(Vector3(-18.0, 0.72, 16.3), Vector3(-15.2, 0.79, 17.4), DARK_OAK)
	_wall(Vector3(-18.0, 0, 16.3), Vector3(-15.2, 0.72, 17.4))
	for x: float in [-17.95, -15.75]:
		_box(Vector3(x, 0, 16.35), Vector3(x + 0.5, 0.72, 17.35), OAK)
	_box(Vector3(-16.95, 0.79, 16.45), Vector3(-16.62, 0.82, 16.9), CREAM)
	_box(Vector3(-16.6, 0.79, 16.45), Vector3(-16.27, 0.82, 16.9), CREAM)
	_box(Vector3(-16.98, 0.785, 16.42), Vector3(-16.24, 0.795, 16.93), Color(0.35, 0.12, 0.10))
	_lamp_stand(Vector3(-15.6, 0.79, 16.9))
	_box(Vector3(-17.8, 0.79, 16.9), Vector3(-17.4, 0.98, 17.25), IRON)
	for i in 3:  # filing cabinets and keys
		_block(Vector3(-14.4 + i * 0.62, 0, 17.0), Vector3(-13.84 + i * 0.62, 1.3, 17.7), STEEL)
		for k in 3:
			_box(Vector3(-14.25 + i * 0.62, 0.28 + k * 0.4, 16.98), Vector3(-13.99 + i * 0.62, 0.31 + k * 0.4, 17.0), IRON)
	_shelving(Vector3(-19.64, 0, 13.6), -90.0, 2.4, 2.2, 0.34, 5, OAK, _cartons([RUST, CREAM, TEAL, BRASS], 0.26))
	_pendant(-15.6, 14.2, 3.5, CREAM, 0.3)


## Unclaimed freight by the street side: cover on the way to the office.
func _freight() -> void:
	for crate: Array in [[-18.6, 2.0, 1.5, 1.5], [-16.8, 2.2, 1.3, 1.3], [-18.4, 3.8, 1.3, 1.9], [-14.2, 5.0, 1.7, 1.35], [-16.0, 7.4, 1.5, 1.6], [-13.0, 8.0, 1.2, 1.3], [-18.7, 7.6, 1.4, 1.3]]:
		var low := Vector3(crate[0], 0, crate[1])
		var high: Vector3 = low + Vector3(crate[2], crate[3], crate[2])
		_block(low, high, PINE.darkened(_random.randf() * 0.25))
		for k in 2:
			var y: float = 0.12 + k * (float(crate[3]) - 0.34)
			_box(low + Vector3(-0.03, y, -0.03), Vector3(high.x + 0.03, y + 0.1, high.z + 0.03), DARK_OAK)
