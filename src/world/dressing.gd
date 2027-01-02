class_name Dressing
extends RefCounted
## Puts street life on finished streets: what stands against the walls, hangs from them, crosses overhead and lies about in
## the yards and on the beaches. Runs on worker threads. The middle of every pavement stays free for walkers, and so does
## everything near a place the story uses.

const WALK := 0.42  # half the width kept free along the middle of a pavement
const MURALS := [0, 1, 3, 5, 8, 9, 10, 13, 14, 15]
const KEEP_CLEAR := 11.0  # metres each side of a place's door

var _parts: CityParts
var _map: WorldMap
var _random := RandomNumberGenerator.new()


func _init(parts: CityParts, seed: int) -> void:
	_parts = parts
	_map = parts.land
	_random.seed = seed


func _is_story_ground(at: Vector3, distance := KEEP_CLEAR) -> bool:
	for place: StringName in _map.places:
		if (_map.places[place] as Transform3D).origin.distance_to(at) < distance:
			return true
	return false


func _pick(from: Array) -> Variant:
	return from[_random.randi_range(0, from.size() - 1)]


# --- Buildings ---------------------------------------------------------------------------------------------------

## What may stand at a wall, with how deep it is, by district.
const AT_WALL := {
	&"harbour": [[&"stall", 1.0], [&"lobster", 0.75], [&"produce", 0.55], [&"bistro", 0.55], [&"board", 0.4], [&"nets", 0.8], [&"bike", 0.3]],
	&"exchange": [[&"bistro", 0.55], [&"stall", 1.0], [&"board", 0.4], [&"bike", 0.3], [&"pots", 0.36], [&"bistro", 0.55]],
	&"terraces": [[&"pots", 0.36], [&"pots", 0.36], [&"bike", 0.3], [&"bistro", 0.55], [&"produce", 0.55], [&"board", 0.4]],
	&"ashworks": [[&"pallet_lean", 0.3], [&"gas", 0.4], [&"pallet_lean", 0.3], [&"bike", 0.3]],
	&"northshore": [[&"surfboards", 0.5], [&"pots", 0.36], [&"bike", 0.3], [&"board", 0.4]],
}
const BUSY := {&"harbour": 0.66, &"exchange": 0.55, &"terraces": 0.6, &"ashworks": 0.4, &"northshore": 0.45}


## bays: [side, floor, name, transform] of every bay drawn, sides 0 street, 1 back, 2 flank; -Z points out of the wall.
func building(on: Building, bays: Array[Array]) -> void:
	var lot := on.lot
	var story := lot.place != &""
	var industrial := lot.style in [&"warehouse", &"shed"]
	var front := lot.transform
	var pavement := _map.info[lot.road].pavement if lot.road >= 0 else 0.0
	var by_street := pavement > 0.0 and absf(_map.road_clearance(front.origin.x, front.origin.z)) < 0.5
	var free := pavement * 0.5 - WALK
	for bay in bays:
		var at: Transform3D = bay[3]
		var name: StringName = bay[2]
		if bay[0] == 0 and bay[1] == 0:
			if story or not by_street or _is_story_ground(at.origin):
				continue
			if name in [&"door", &"door_double"]:
				if lot.district in [&"terraces", &"northshore"] and _random.randf() < 0.5:
					_stand(&"pots", at, 0.36, lot.road, -1.35)
				if _random.randf() < 0.6:
					_parts.place(&"wall_lamp", at * Transform3D(Basis.IDENTITY, Vector3(0.95, 2.3, -0.3)))
				continue
			if industrial and name in [&"roller", &"clerestory", &"blank"] and _random.randf() < 0.3:
				_bills(at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1 if name == &"roller" else -0.02)), _random.randi_range(1, 3))
			if name == &"roller" or _random.randf() > BUSY.get(lot.district, 0.2):
				continue
			var choice: Array = _pick(AT_WALL.get(lot.district, [[&"pots", 0.36]]))
			if choice[1] <= free:
				_stand(choice[0], at, choice[1], lot.road, _random.randf_range(-0.3, 0.3))
			elif free > 0.45:
				_stand(&"pots" if not industrial else &"pallet_lean", at, 0.36, lot.road, 0.0)
		elif name == &"blank" and bay[0] == 2 and not story and lot.district != &"northshore":
			_blank_bay(at, bay[1], on.masses[0].floors)
		elif bay[1] > 0 and lot.style not in [&"grand_hotel", &"bank"]:  # too well kept for machines on the wall
			_upper(lot, at, name, bay[0], bay[1])
	if not story:
		_flanks(on, by_street)


## Side walls between their windows: paper near the ground, a fading painted advertisement higher up.
func _blank_bay(at: Transform3D, level: int, floors: int) -> void:
	var beyond := at * Vector3(0, 0, -2.0)
	if _map.is_built(beyond.x, beyond.z, 0.5):
		return
	if level == 0 and _random.randf() < 0.45:
		var ground := _map.height(beyond.x, beyond.z) - at.origin.y
		if ground > -1.4 and ground < 1.0:
			_bills(at * Transform3D(Basis.IDENTITY, Vector3(0, ground, -0.02)), _random.randi_range(2, 3))
	elif level == 1 and floors > 2 and _random.randf() < 0.4:
		_bill(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, -0.02)), 1.35, 1.8, _pick(MURALS), Color(0.62, 0.60, 0.56, 0.0))


## Sets a prop on the pavement with its back to the wall.
func _stand(prop: StringName, wall: Transform3D, depth: float, road: int, x: float) -> void:
	var at := wall * Vector3(x, 0, -depth * 0.5 - 0.1)
	at.y = _map.pavement_level(road, at)
	_parts.place(prop, Transform3D(wall.basis, at))


func _upper(lot: WorldMap.Lot, at: Transform3D, name: StringName, side: int, level: int) -> void:
	if not (name in [&"window", &"window_small", &"window_shutters", &"window_tall"]) or level > 8:
		return
	var roll := _random.randf()
	var sill: float = {&"window": 0.85, &"window_small": 1.3, &"window_shutters": 0.75}.get(name, 0.3)
	match lot.district:
		&"terraces", &"northshore":
			if roll < 0.24 and side == 0:
				_parts.place(&"flowerbox", at * Transform3D(Basis.IDENTITY, Vector3(0, sill - 0.24, -0.16)))
			elif side != 1 and roll > 0.80 and roll < (0.90 if lot.district == &"terraces" else 0.84) and name != &"window_tall":
				_parts.place(&"laundry", at * Transform3D(Basis.IDENTITY, Vector3(0, sill - 0.1, -0.36)))
			elif roll > 0.95:
				_parts.place(&"dish", at * Transform3D(Basis.IDENTITY, Vector3(1.1, 1.6, -0.3)))
		_:
			if roll < (0.08 if side == 0 else 0.22):
				_parts.place(&"aircon", at * Transform3D(Basis.IDENTITY, Vector3(0.95 if roll < 0.05 else 0.0, sill - 0.72, -0.2)))
			elif roll > 0.97:
				_parts.place(&"dish", at * Transform3D(Basis.IDENTITY, Vector3(1.1, 1.6, -0.3)))


## Rainwater pipes down the front corners, and paint and paper on the bare side walls.
func _flanks(on: Building, by_street: bool) -> void:
	var lot := on.lot
	var body := on.masses[0]
	var local := Transform3D(lot.transform.basis, lot.transform.origin - _parts.origin)
	var top := 0.0
	for mass in on.masses:
		if absf(mass.z0 - body.z0) < 0.01 and absf(mass.x0 - body.x0) < 0.01:
			top = maxf(top, mass.top())
	if lot.style in [&"terrace", &"quay_house"]:
		var x := body.x0 + 0.14 if lot.id % 2 else body.x1 - 0.14
		_parts.solid.rod(local * Vector3(x, 0.02, body.z0 - 0.09), local * Vector3(x, top - 0.1, body.z0 - 0.09), 0.05, on.metal, 6)
		for y in range(1, int(top), 2):
			_parts.solid.box(local, Vector3(x - 0.08, y, body.z0 - 0.12), Vector3(x + 0.08, y + 0.05, body.z0), on.metal, 63 - 16, 3.0)
	if not body.sides.is_empty() or not by_street:
		return
	for side: float in [-1.0, 1.0]:
		var edge := body.x1 if side > 0.0 else body.x0
		var wall := lot.transform * Transform3D(Basis(Vector3.UP, -PI * 0.5 * side), Vector3(edge, 0, body.z0 + 2.4))
		var beyond := wall * Vector3(0, 0, -2.2)
		if _map.is_built(beyond.x, beyond.z, 0.6):
			continue
		var ground := _map.height(beyond.x, beyond.z) - lot.transform.origin.y
		if ground > -1.2 and ground < 1.0 and _random.randf() < 0.6 and lot.district != &"northshore":
			_bills(wall * Transform3D(Basis.IDENTITY, Vector3(0, ground, -0.02)), _random.randi_range(2, 4))
		if top > 8.5 and body.z1 - body.z0 > 7.0 and _random.randf() < 0.5 and lot.district != &"northshore":
			# An old advertisement painted straight onto the wall.
			var at := wall * Transform3D(Basis.IDENTITY, Vector3(-side * (body.z1 - body.z0 - 4.8) * 0.5, top * 0.36, -0.03))
			_bill(at, 2.1, 2.8, _pick(MURALS), Color(0.62, 0.60, 0.56, 0.0))


## A few posters in a row, never quite straight. The wall faces -Z and at stands on the ground.
func _bills(at: Transform3D, count: int) -> void:
	var first := _random.randi_range(0, Posters.COUNT - 1)
	for i in count:
		var high := _random.randf_range(0.62, 0.95)
		var place := at * Transform3D(Basis(Vector3.BACK, _random.randf_range(-0.03, 0.03)), Vector3((i - (count - 1) * 0.5) * 0.78, 1.15 + _random.randf_range(-0.08, 0.16), -0.004 * i))
		# Often the same bill is pasted twice.
		_bill(place, high * 0.375, high * 0.5, first + (0 if _random.randf() < 0.4 else i * 5), Color(0.92, 0.90, 0.86, 0.0))


func _bill(at: Transform3D, half_wide: float, half_high: float, index: int, tint: Color) -> void:
	var cell := CityMaterials.poster_cell(index)
	var xf := Transform3D(at.basis, at.origin - _parts.origin)
	var y := half_high * 2.0
	_parts.signs.quad(xf * Vector3(half_wide, 0, 0), xf * Vector3(-half_wide, 0, 0), xf * Vector3(-half_wide, y, 0), xf * Vector3(half_wide, y, 0), tint,
			Vector2(cell.position.x, cell.end.y), cell.end, Vector2(cell.end.x, cell.position.y), cell.position)
	for i in 4:
		_parts.signs.uv2s.append(Vector2.ONE)


# --- Over the street ---------------------------------------------------------------------------------------------

const POLE_GAP := 34.0

## Washing lines across the lanes, strings of bulbs over busier streets, and poles with wires where the city thins out.
func street(strip: RoadBuilder.Strip, first: int, end: int) -> void:
	var road := _map.graph.roads[strip.road]
	var kind := _map.info[strip.road].kind
	var poles: bool = strip.pavement > 0.0 and (road.district == &"ashworks" or (road.district in [&"terraces", &"harbour"] and kind == &"haul"))
	var gap := 21.0 if kind == &"lane" else 17.0
	for i in range(first, end):
		var a := strip.at[i] - strip.at[0]
		var b := strip.at[i + 1] - strip.at[0]
		if poles:
			var k := ceilf((a - 20.0) / POLE_GAP)
			var want := 20.0 + k * POLE_GAP
			if k >= 0.0 and want >= a and want < b:
				_pole(strip, want)
		elif strip.pavement > 0.0 and kind in [&"lane", &"street"] and road.district in [&"terraces", &"harbour", &"exchange"]:
			var k := ceilf((a - 14.0) / gap)
			var want := 14.0 + k * gap
			if k >= 0.0 and want >= a and want < b and _random.randf() < 0.75:
				_line_across(strip, want, road.district == &"terraces" and (kind == &"lane" or _random.randf() < 0.3))


## Middle and right-hand direction of a strip at a distance from its start, or an empty array past its end.
func _along(strip: RoadBuilder.Strip, distance: float) -> Array:
	for i in strip.at.size() - 1:
		var a := strip.at[i] - strip.at[0]
		var b := strip.at[i + 1] - strip.at[0]
		if distance >= a and distance < b:
			var t := (distance - a) / (b - a)
			return [strip.centre[i].lerp(strip.centre[i + 1], t), strip.right[i].lerp(strip.right[i + 1], t).normalized()]
	return []


func _pole_at(strip: RoadBuilder.Strip, distance: float) -> Transform3D:
	var spot := _along(strip, distance)
	if spot.is_empty():
		return Transform3D(Basis(), Vector3.INF)
	var right: Vector3 = spot[1]
	right = Vector3(right.x, 0, right.z).normalized()
	var at: Vector3 = spot[0] + right * (strip.out + 0.32) + Vector3.UP * strip.rise
	return Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), at)


func _pole(strip: RoadBuilder.Strip, distance: float) -> void:
	var here := _pole_at(strip, distance)
	if not _is_story_ground(here.origin, 9.0):
		_parts.place(&"pole", here)
	var next := _pole_at(strip, distance + POLE_GAP)
	if next.origin == Vector3.INF:
		return
	var wire := MeshBatch.tint(Color(0.05, 0.05, 0.05), 11)
	for x: float in [-0.75, 0.0, 0.75]:
		var a := here * Vector3(x, 7.8, 0) - _parts.origin
		var b := next * Vector3(x, 7.8, 0) - _parts.origin
		var last := a
		for s in range(1, 7):
			var t := s / 6.0
			var point := a.lerp(b, t) + Vector3.DOWN * 0.7 * 4.0 * t * (1.0 - t)
			_parts.solid.rod(last, point, 0.013, wire, 3)
			last = point


## A line between the houses on either side, if there are houses.
func _line_across(strip: RoadBuilder.Strip, distance: float, washing: bool) -> void:
	var spot := _along(strip, distance)
	var middle: Vector3 = spot[0]
	var right: Vector3 = spot[1]
	var half := strip.out + strip.pavement
	for side: float in [-1.0, 1.0]:
		var wall := middle + right * side * (half + 0.9)
		if not _map.is_built(wall.x, wall.z, 0.0):
			return
	if _is_story_ground(middle, 16.0):
		return
	var high := 5.6 if washing else 6.0
	var a := middle + right * (half + 0.05) + Vector3.UP * (high + _random.randf_range(-0.2, 0.4)) - _parts.origin
	var b := middle - right * (half + 0.05) + Vector3.UP * (high + _random.randf_range(-0.2, 0.4)) - _parts.origin
	var string := MeshBatch.tint(Color(0.12, 0.12, 0.12), 11)
	var length := a.distance_to(b)
	var on := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3.DOWN * length * 0.12 * t * (1.0 - t)
	for s in 8:
		_parts.solid.rod(on.call(s / 8.0), on.call((s + 1) / 8.0), 0.008, string, 3)
	if washing:
		var t := 0.12
		var u := Vector2(4, 1)
		while t < 0.86:
			var wide := _random.randf_range(0.35, 0.95)
			var long := _random.randf_range(0.5, 1.1)
			var p: Vector3 = on.call(t)
			var q: Vector3 = on.call(t + wide / length)
			var c := MeshBatch.tint(_pick([Color(0.88, 0.86, 0.80), Color(0.36, 0.48, 0.56), Color(0.76, 0.40, 0.30), Color(0.88, 0.80, 0.56), Color(0.90, 0.90, 0.90), Color(0.55, 0.62, 0.50)]), 11)
			var blow := right.cross(Vector3.UP) * _random.randf_range(-0.22, 0.22)
			var low_p := p + Vector3.DOWN * long + blow
			var low_q := q + Vector3.DOWN * long * 0.97 + blow * 0.7
			_parts.solid.quad(low_p, low_q, q, p, c, u, u, u, u)
			_parts.solid.quad(low_q, low_p, p, q, c, u, u, u, u)
			t += (wide + _random.randf_range(0.08, 0.5)) / length
	else:
		var count := int(length / 1.1)
		for i in range(1, count):
			var p: Vector3 = on.call(float(i) / count)
			_parts.light(Transform3D(Basis.IDENTITY, p), Vector3(-0.045, -0.15, -0.045), Vector3(0.045, -0.04, 0.045), Color(1.0, 0.74, 0.42), 0.5, 7.0)


# --- Open ground -------------------------------------------------------------------------------------------------

## Yards, beaches and hillsides of a chunk of the given size.
func ground(size: float) -> void:
	for i in 90:
		var x := _parts.origin.x + _random.randf() * size
		var z := _parts.origin.z + _random.randf() * size
		var turn := Basis(Vector3.UP, _random.randf() * TAU)
		var roll := _random.randf()
		var h := _map.height(x, z)
		var flat := Vector2(x, z)
		var clear := _map.road_clearance(x, z)
		if h < 0.6 or clear < 1.6 or _map.is_built(x, z, 2.6):
			continue
		var at := Vector3(x, h, z)
		if _is_story_ground(at, 18.0):
			continue
		var district := _map.district_at(at)
		if district == &"tarrow":
			continue  # a working port is swept
		var coast := _map.coast_distance(flat)
		var up := _map.normal(x, z)
		if district != &"harbour" and h < 4.2 and coast.y > 30.0:
			_beach(at, turn, up, roll, h, district)
		elif district in [&"harbour", &"ashworks"] and up.y > 0.985 and coast.y > 14.0 and h > 2.0 and clear > 2.6 and clear < 46.0:
			_yard(at, _square_to_street(at, turn), roll, district)
		elif h > 8.0 and up.y < 0.95 and roll < 0.32 and district != &"exchange" and clear > 3.0:
			_rock(at, turn, _random.randf_range(0.6, 1.9))


func _rock(at: Vector3, turn: Basis, size: float) -> void:
	_parts.place(&"boulder", Transform3D(turn.scaled(Vector3(size, size * _random.randf_range(0.6, 1.1), size)), at + Vector3.DOWN * 0.2 * size))


func _beach(at: Vector3, turn: Basis, up: Vector3, roll: float, h: float, district: StringName) -> void:
	if roll < 0.3:
		_rock(at, turn, _random.randf_range(0.4, 1.5))
		if _random.randf() < 0.6:
			var near := at + turn.x * 1.7
			near.y = _map.height(near.x, near.z)
			_rock(near, turn.rotated(Vector3.UP, 1.3), _random.randf_range(0.3, 0.7))
	elif roll < 0.42:
		_parts.place(&"driftwood", Transform3D(turn, at))
	elif district == &"northshore" and h > 1.5 and up.y > 0.97:
		if roll < 0.68:
			_parts.place(&"sunshade", Transform3D(Basis(Vector3.UP, _random.randf_range(-0.4, 0.4)), at))
		elif roll < 0.76:
			_parts.place(&"rowboat", Transform3D(turn, at + Vector3.UP * 0.1))


## The nearest of the four directions along or across a neighbouring lot, so that yards look laid out.
func _square_to_street(at: Vector3, fallback: Basis) -> Basis:
	var best := 60.0
	var out := fallback
	for lot in _map.lots:
		var d := lot.transform.origin.distance_to(at)
		if d < best:
			best = d
			out = lot.transform.basis.rotated(Vector3.UP, PI * 0.5 * _random.randi_range(0, 3))
	return out


func _yard(at: Vector3, turn: Basis, roll: float, district: StringName) -> void:
	var beside := func(x: float, z: float) -> Transform3D:
		var p := at + turn * Vector3(x, 0, z)
		return Transform3D(turn, _map.position_on_ground(p.x, p.z))
	if roll < 0.12 and not _map.is_built(at.x, at.z, 4.2) and _map.road_clearance(at.x, at.z) > 5.0:
		_parts.place(&"container", Transform3D(turn, at))
		if _random.randf() < 0.45:
			_parts.place(&"container", Transform3D(turn.rotated(Vector3.UP, 0.03), at + Vector3.UP * 2.6))
	elif roll < 0.24:
		_parts.place(&"pallets", Transform3D(turn, at))
		_parts.place(&"crate" if district == &"harbour" else &"barrels", beside.call(1.7, 0.2))
	elif roll < 0.32:
		_parts.place(&"skip", Transform3D(turn, at))
	elif roll < 0.42:
		_parts.place(&"drum", Transform3D(turn, at))
	elif roll < 0.5:
		_parts.place(&"pipes" if district == &"ashworks" else &"lobster", Transform3D(turn, at))
	elif roll < 0.56:
		_parts.place(&"nets" if district == &"harbour" else &"gas", Transform3D(turn, at))
