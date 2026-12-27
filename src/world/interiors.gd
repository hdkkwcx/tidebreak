class_name Interiors
extends RefCounted
## The rooms Ines can walk into. Each fills the ground floor of its place's lot. Room space is building space:
## y up from the doorstep, z into the building, and x to the left of someone walking in.
## plan() gives the marked spots without drawing anything; the rest runs on a worker thread as the chunk is built.

const WALL := 0.32  # thickness of the outer walls
const LAYER := 1 << 10  # render layer of what is indoors, so that street lamps can leave it alone

## floor: boards, tiles or concrete. rise: height of the ground floor. ceiling: clear height. depth: how far the room goes back. bay: width of a front bay.
## wall and dado are paint colours, the dado up to dado_high.
## counter and clerk are [x, z, turn in degrees], where a turn of 0 looks out at the street.
const ROOMS: Dictionary[StringName, Dictionary] = {
	&"gun_shop": {"floor": &"boards", "rise": 3.6, "ceiling": 3.3, "depth": 8.4, "bay": 4.0, "counter": [0.0, 4.75, 180.0], "clerk": [0.0, 6.75, 0.0],
		"wall": Color(0.62, 0.60, 0.50), "dado": Color(0.17, 0.27, 0.26), "dado_high": 1.15},
	&"clothes_shop": {"floor": &"tiles", "rise": 4.4, "ceiling": 3.8, "depth": 11.0, "bay": 4.4, "counter": [-4.2, 8.0, 180.0], "clerk": [-4.2, 9.9, 0.0],
		"wall": Color(0.84, 0.79, 0.71), "dado": Color(0.84, 0.79, 0.71), "dado_high": 0.0},
	&"safehouse": {"floor": &"boards", "rise": 3.5, "ceiling": 3.15, "depth": 10.6, "bay": 3.66, "counter": [-3.9, 5.6, 90.0], "clerk": [1.2, 7.4, 0.0],
		"wall": Color(0.76, 0.71, 0.58), "dado": Color(0.27, 0.41, 0.41), "dado_high": 1.0},
	&"garage": {"floor": &"concrete", "rise": 5.4, "ceiling": 5.05, "depth": 16.6, "bay": 4.8, "counter": [7.4, 4.6, 180.0], "clerk": [7.4, 6.6, 0.0], "bay_at": [0.0, 8.2, 180.0],
		"wall": Color(0.72, 0.72, 0.67), "dado": Color(0.20, 0.34, 0.36), "dado_high": 1.5},
	&"boatyard": {"floor": &"concrete", "rise": 4.4, "ceiling": 8.2, "depth": 17.6, "bay": 4.86, "counter": [-8.4, 5.4, 180.0], "clerk": [-8.4, 7.4, 0.0],
		"wall": Color(0.50, 0.60, 0.61), "dado": Color(0.36, 0.27, 0.19), "dado_high": 2.4},
	&"hospital": {"floor": &"tiles", "rise": 4.4, "ceiling": 3.7, "depth": 12.0, "bay": 4.0, "wide": 20.0, "set_back": 3.4, "counter": [0.0, 6.6, 180.0], "clerk": [0.0, 8.7, 0.0],
		"wall": Color(0.82, 0.85, 0.80), "dado": Color(0.44, 0.60, 0.57), "dado_high": 1.2},
	&"bar": {"floor": &"boards", "rise": 3.8, "ceiling": 3.35, "depth": 10.6, "bay": 4.53, "counter": [2.9, 6.3, 180.0], "clerk": [2.9, 8.5, 0.0],
		"wall": Color(0.45, 0.36, 0.24), "dado": Color(0.11, 0.20, 0.17), "dado_high": 1.3},
	&"noodles": {"floor": &"boards", "rise": 3.9, "ceiling": 3.45, "depth": 10.4, "bay": 4.6, "counter": [2.0, 5.75, 180.0], "clerk": [2.0, 7.9, 0.0],
		"wall": Color(0.70, 0.50, 0.28), "dado": Color(0.32, 0.10, 0.07), "dado_high": 1.1, "tint": Color(1.0, 0.70, 0.42), "dim": 0.7, "fill": 0.72, "reach": 8.0, "shadow_reach": 4.0},
	&"arcade": {"floor": &"carpet", "rise": 4.4, "ceiling": 3.9, "depth": 14.0, "bay": 4.5, "counter": [5.5, 10.75, 180.0], "clerk": [5.5, 12.9, 0.0],
		"wall": Color(0.17, 0.10, 0.22), "dado": Color(0.09, 0.06, 0.12), "dado_high": 0.9, "tint": Color(0.86, 0.66, 1.0), "dim": 0.34, "fill": 0.52, "reach": 11.5, "shadow_reach": 4.0},
	&"barber": {"floor": &"checks", "rise": 3.6, "ceiling": 3.3, "depth": 8.4, "bay": 3.77, "counter": [0.0, 5.6, 180.0], "clerk": [0.0, 7.45, 0.0],
		"wall": Color(0.80, 0.78, 0.68), "dado": Color(0.17, 0.31, 0.32), "dado_high": 0.95, "dim": 0.8, "fill": 0.95, "reach": 6.6, "shadow_reach": 4.0},
	&"vesper": {"floor": &"boards", "rise": 4.4, "ceiling": 3.8, "depth": 11.0, "bay": 5.0, "wide": 15.0, "counter": [0.0, 6.3, 180.0], "clerk": [0.0, 8.3, 0.0],
		"wall": Color(0.13, 0.24, 0.21), "dado": Color(0.20, 0.13, 0.09), "dado_high": 1.15, "tint": Color(1.0, 0.84, 0.62), "dim": 0.95, "fill": 0.66, "reach": 8.6, "shadow_reach": 4.0},
	&"penrose": {"floor": &"boards", "rise": 4.0, "ceiling": 3.55, "depth": 14.2, "bay": 5.2, "counter": [-3.6, 6.2, 180.0], "clerk": [-3.6, 8.2, 0.0],
		"wall": Color(0.44, 0.26, 0.20), "dado": Color(0.19, 0.12, 0.08), "dado_high": 1.0, "tint": Color(1.0, 0.76, 0.48), "dim": 0.95, "fill": 0.6, "reach": 9.0, "shadow_reach": 4.0},
	&"police_station": {"floor": &"tiles", "rise": 4.4, "ceiling": 3.7, "depth": 15.0, "bay": 4.0, "wide": 24.0, "set_back": 3.4, "counter": [0.0, 6.4, 180.0], "clerk": [0.0, 8.6, 0.0],
		"wall": Color(0.72, 0.74, 0.70), "dado": Color(0.16, 0.24, 0.32), "dado_high": 1.25, "tint": Color(1.0, 0.95, 0.84), "dim": 0.8, "fill": 0.8, "reach": 12.0, "shadow_reach": 4.0},
	&"dovecote": {"floor": &"boards", "rise": 4.0, "ceiling": 3.55, "depth": 9.6, "bay": 3.8, "wide": 11.4, "counter": [0.0, 5.55, 180.0], "clerk": [0.0, 7.5, 0.0],
		"wall": Color(0.66, 0.70, 0.62), "dado": Color(0.22, 0.29, 0.26), "dado_high": 1.0, "tint": Color(1.0, 0.86, 0.66), "dim": 0.95, "fill": 0.7, "reach": 8.4, "shadow_reach": 4.0},
	&"laundry": {"floor": &"checks", "rise": 3.8, "ceiling": 3.4, "depth": 9.5, "bay": 4.17, "counter": [2.6, 6.0, 180.0], "clerk": [2.6, 7.8, 0.0],
		"wall": Color(0.78, 0.82, 0.78), "dado": Color(0.36, 0.52, 0.52), "dado_high": 1.2, "tint": Color(0.98, 0.94, 0.84), "dim": 0.85, "fill": 0.8, "reach": 8.2, "shadow_reach": 4.0},
	&"flat": {"floor": &"boards", "rise": 3.5, "ceiling": 3.15, "depth": 10.6, "bay": 4.0, "counter": [0.0, 3.0, 0.0], "clerk": [0.0, 5.0, 0.0],
		"wall": Color(0.78, 0.76, 0.70), "dado": Color(0.78, 0.76, 0.70), "dado_high": 0.0, "tint": Color(1.0, 0.82, 0.60), "dim": 0.9, "fill": 0.72, "reach": 8.4, "shadow_reach": 4.0},
	&"cottage": {"floor": &"boards", "rise": 3.5, "ceiling": 3.15, "depth": 12.2, "bay": 4.4, "counter": [0.0, 3.0, 0.0], "clerk": [0.0, 5.0, 0.0],
		"wall": Color(0.80, 0.79, 0.74), "dado": Color(0.80, 0.79, 0.74), "dado_high": 0.0, "tint": Color(1.0, 0.82, 0.60), "dim": 0.9, "fill": 0.72, "reach": 9.0, "shadow_reach": 4.0},
	&"cab_office": {"floor": &"concrete", "rise": 5.4, "ceiling": 5.05, "depth": 14.0, "bay": 4.54, "counter": [6.4, 6.0, 180.0], "clerk": [6.4, 8.0, 0.0],
		"wall": Color(0.70, 0.66, 0.52), "dado": Color(0.16, 0.24, 0.30), "dado_high": 1.4, "tint": Color(1.0, 0.88, 0.68), "dim": 0.62, "fill": 0.72, "reach": 12.0, "shadow_reach": 4.0},
	&"fire_house": {"floor": &"concrete", "rise": 5.6, "ceiling": 5.2, "depth": 17.0, "bay": 5.98, "counter": [9.6, 5.4, 180.0], "clerk": [9.6, 7.4, 0.0],
		"wall": Color(0.76, 0.74, 0.68), "dado": Color(0.46, 0.13, 0.09), "dado_high": 1.4, "tint": Color(1.0, 0.92, 0.78), "dim": 0.62, "fill": 0.74, "reach": 15.0, "shadow_reach": 4.0},
	&"car_dealer": {"floor": &"tiles", "rise": 5.4, "ceiling": 5.05, "depth": 17.0, "bay": 4.78, "counter": [7.4, 12.0, 180.0], "clerk": [7.4, 14.0, 0.0],
		"wall": Color(0.82, 0.80, 0.74), "dado": Color(0.55, 0.32, 0.18), "dado_high": 0.6, "tint": Color(1.0, 0.94, 0.84), "dim": 0.7, "fill": 0.8, "reach": 13.0, "shadow_reach": 4.0},
	&"cinema": {"floor": &"carpet", "rise": 4.8, "ceiling": 4.3, "depth": 17.0, "bay": 4.92, "counter": [-6.4, 3.2, 90.0], "clerk": [-8.4, 3.2, 270.0],
		"wall": Color(0.36, 0.12, 0.13), "dado": Color(0.14, 0.07, 0.07), "dado_high": 1.2, "tint": Color(1.0, 0.76, 0.48), "dim": 0.5, "fill": 0.5, "reach": 12.0, "shadow_reach": 4.0},
	&"vinyl": {"floor": &"boards", "rise": 3.8, "ceiling": 3.4, "depth": 9.8, "bay": 4.13, "counter": [2.8, 6.2, 180.0], "clerk": [2.8, 8.0, 0.0],
		"wall": Color(0.24, 0.32, 0.34), "dado": Color(0.42, 0.22, 0.12), "dado_high": 0.95, "tint": Color(1.0, 0.80, 0.56), "dim": 0.8, "fill": 0.7, "reach": 8.4, "shadow_reach": 4.0},
	&"books": {"floor": &"boards", "rise": 4.0, "ceiling": 3.6, "depth": 12.2, "bay": 5.27, "counter": [3.4, 5.2, 180.0], "clerk": [3.4, 7.0, 0.0],
		"wall": Color(0.62, 0.58, 0.44), "dado": Color(0.20, 0.15, 0.10), "dado_high": 1.0, "tint": Color(1.0, 0.82, 0.58), "dim": 0.85, "fill": 0.68, "reach": 9.4, "shadow_reach": 4.0},
	&"basalt": {"floor": &"boards", "rise": 4.4, "ceiling": 3.8, "depth": 16.0, "bay": 4.5, "wide": 15.0, "counter": [-4.4, 5.4, 180.0], "clerk": [-4.4, 7.4, 0.0],
		"wall": Color(0.13, 0.14, 0.17), "dado": Color(0.08, 0.07, 0.07), "dado_high": 1.3, "tint": Color(1.0, 0.72, 0.42), "dim": 0.6, "fill": 0.46, "reach": 10.0, "shadow_reach": 4.0},
}
## Homes to rent or buy. Nobody serves there, and their doors open only for her.
const HOMES: Array[StringName] = [&"flat", &"cottage"]
## Rooms whose real lamps are out until she is at the door, so that their windows cost the street next to nothing. Every new room belongs here.
const THRIFTY: Array[StringName] = [&"dovecote", &"laundry", &"flat", &"cottage", &"cab_office", &"fire_house", &"car_dealer",
	&"cinema", &"vinyl", &"books", &"basalt"]
## Rooms a car can be driven into or out of.
const GATES: Array[StringName] = [&"garage", &"boatyard", &"cab_office", &"fire_house", &"car_dealer"]
## tint, dim and fill, where given, are the colour and strength of its lamps and of the light its walls throw back.
## wide: how much of a broad front the room takes up, about its middle. set_back: how far behind the lot's front the wall stands.


## Places on Skelmar whose rooms are laid out like one in Port Maren. Their names are lettered on by SkelmarCity.
const SAME_AS := {&"landfall_garage": &"garage", &"landfall_home": &"safehouse", &"skelmar_hospital": &"hospital"}


static func kind(place: StringName) -> StringName:
	return SAME_AS.get(place, place)


static func has_gate(place: StringName) -> bool:
	return kind(place) in GATES


static func has(place: StringName) -> bool:
	return ROOMS.has(kind(place))


static func spec_of(place: StringName) -> Dictionary:
	return ROOMS[kind(place)]


## A room's own space: the middle of its doorway, looking in along z.
static func space_of(lot: WorldMap.Lot) -> Transform3D:
	return lot.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, spec_of(lot.place).get("set_back", 0.0)))


## door: middle of the doorway, facing the street. counter: where a customer stands, facing the counter (or the marked
## spot). clerk: where a shopkeeper stands. bay: a parked car, nose in. bounds: the middle of the room, and size its extent.
static func plan(map: WorldMap) -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for lot in map.lots:
		if not has(lot.place):
			continue
		var spec := spec_of(lot.place)
		var space := space_of(lot)
		var spot := func(at: Array) -> Transform3D:
			return space * Transform3D(Basis(Vector3.UP, deg_to_rad(at[2])), Vector3(at[0], 0.0, at[1]))
		var room := {"door": space, "counter": spot.call(spec.counter), "clerk": spot.call(spec.clerk),
			"bounds": space * Transform3D(Basis.IDENTITY, Vector3(0, spec.ceiling * 0.5, spec.depth * 0.5)),
			"size": Vector3(spec.get("wide", lot.width) - WALL * 2.0, spec.ceiling, spec.depth)}
		if spec.has("bay_at"):
			room["bay"] = spot.call(spec.bay_at)
		out[lot.place] = room
	if map.places.has(FerryHall.PLACE):
		out[FerryHall.PLACE] = FerryHall.hall(map)
	if map.places.has(KeeperRoom.PLACE):
		out[KeeperRoom.PLACE] = KeeperRoom.room(map)
	out.merge(SollenSites.rooms(map) if map is SollenMap else SkelmarSites.rooms(map))
	return out


# --- Building it -------------------------------------------------------------------------------------------------

var _parts: CityParts
var _xf: Transform3D
var _lot: WorldMap.Lot
var _spec: Dictionary
var _solid: MeshBatch  # furniture, drawn apart from the walls so that it can vanish at a distance
var _half: float
var _tall: float
var _deep: float
var _random := RandomNumberGenerator.new()
var _lamps: Array[Vector3] = []

const OAK := Color(0.50, 0.35, 0.22)
const DARK_OAK := Color(0.27, 0.18, 0.12)
const PINE := Color(0.70, 0.55, 0.36)
const IRON := Color(0.13, 0.14, 0.15)
const STEEL := Color(0.55, 0.57, 0.58)
const CREAM := Color(0.86, 0.82, 0.72)
const TEAL := Color(0.16, 0.33, 0.34)
const BRASS := Color(0.70, 0.54, 0.26)
const RUST := Color(0.55, 0.26, 0.16)
const TILE := Color(0.72, 0.80, 0.78)


## Lines the room, fits it out and records its lamps. Returns nothing; everything lands in parts.
func furnish(parts: CityParts, lot: WorldMap.Lot) -> void:
	_parts = parts
	_lot = lot
	_spec = spec_of(lot.place)
	var space := space_of(lot)
	_xf = Transform3D(space.basis, space.origin - parts.origin)
	_half = _spec.get("wide", lot.width) * 0.5 - WALL
	_tall = _spec.ceiling
	_deep = _spec.depth
	_random.seed = lot.id + 400
	_solid = parts.lining
	_fit_out()
	var room := {"place": kind(lot.place), "mesh": _solid, "lamps": _lamps, "xf": _xf, "size": Vector3(_half * 2.0, _tall, _deep)}
	for light: String in ["tint", "dim", "fill", "reach", "shadow_reach"]:
		if _spec.has(light):
			room[light] = _spec[light]
	parts.rooms.append(room)


func _fit_out() -> void:
	match kind(_lot.place):
		&"gun_shop": _gun_shop()
		&"clothes_shop": _clothes_shop()
		&"safehouse": _safehouse()
		&"garage": _garage()
		&"boatyard": _boatyard()


static func paint(colour: Color, layer := 11) -> Color:
	return MeshBatch.tint(colour, layer)


func _box(low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	_solid.box(_xf, low, high, paint(colour, layer), faces, 4.0)


## A box that also blocks the way.
func _block(low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	_box(low, high, colour, layer, faces)
	_wall(low, high)


func _wall(low: Vector3, high: Vector3) -> void:
	_parts.boxes.append([_xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low])


func _rod(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 6) -> void:
	_solid.rod(_xf * from, _xf * to, radius, paint(colour), sides)


func _drum(at: Vector3, radius: float, tall: float, colour: Color, sides := 12, top := -1.0, layer := 11) -> void:
	_solid.column(Transform3D(_xf.basis, _xf * at), radius, radius if top < 0.0 else top, 0.0, tall, sides, paint(colour, layer), true, 4.0)


## Something turned about its own upright axis: calls build with room space moved to at.
func _turned(at: Vector3, degrees: float, build: Callable) -> void:
	var before := _xf
	_xf = _xf * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	build.call()
	_xf = before


## Walls, floor and ceiling. The front wall is lined bay by bay by Building, which knows its openings.
func _shell(ceiling_colour: Color) -> void:
	var solid := _solid
	var wall_colour: Color = _spec.wall
	var dado: Color = _spec.dado
	var dado_high: float = _spec.dado_high
	var u := Vector2(5, 1)
	var walls := [[Vector3(-_half, 0, _deep), Vector3(-_half, 0, WALL)], [Vector3(_half, 0, _deep), Vector3(-_half, 0, _deep)], [Vector3(_half, 0, WALL), Vector3(_half, 0, _deep)]]
	for line: Array in walls:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		for band: Array in [[0.0, dado_high, dado], [dado_high, _tall, wall_colour]]:
			if band[1] - band[0] < 0.01:
				continue
			var low := Vector3.UP * float(band[0])
			var high := Vector3.UP * float(band[1])
			solid.quad(_xf * (a + low), _xf * (b + low), _xf * (b + high), _xf * (a + high), paint(band[2]), u, u, u, u)
		var along := (b - a).normalized()
		var inward := along.cross(Vector3.UP)
		for trim: Array in [[0.0, 0.14, 0.03], [dado_high - 0.03, dado_high + 0.03, 0.035]]:
			if dado_high < 0.01 and trim[0] < 0.0:
				continue
			var p := a + inward * float(trim[2]) + Vector3.UP * float(trim[0])
			var q := b + inward * float(trim[2]) + Vector3.UP * float(trim[0])
			var r := Vector3.UP * (float(trim[1]) - float(trim[0]))
			var back := inward * -float(trim[2])
			var c := paint(dado.darkened(0.35))
			solid.quad(_xf * p, _xf * q, _xf * (q + r), _xf * (p + r), c, u, u, u, u)
			solid.quad(_xf * (p + r), _xf * (q + r), _xf * (q + r + back), _xf * (p + r + back), c, u, u, u, u)
	solid.quad(_xf * Vector3(-_half, _tall, WALL), _xf * Vector3(_half, _tall, WALL), _xf * Vector3(_half, _tall, _deep), _xf * Vector3(-_half, _tall, _deep), paint(ceiling_colour, 0), u, u, u, u)
	_floor(_spec.floor)


const FLOOR_FROM := 0.3  # under the front wall lies bare stone, or the pattern shows below the shop windows


func _floor(look: StringName) -> void:
	var solid := _solid
	var u := Vector2(5, 1)
	var base := Color(0.30, 0.22, 0.16) if look == &"boards" else Color(0.62, 0.62, 0.60)
	_parts.solid.quad(_xf * Vector3(-_half, 0.004, _deep), _xf * Vector3(_half, 0.004, _deep), _xf * Vector3(_half, 0.004, 0), _xf * Vector3(-_half, 0.004, 0), paint(base), u, u, u, u)
	match look:
		&"boards":
			# Boards run into the room, cut at uneven lengths.
			var count := roundi(_half * 2.0 / 0.19)
			for i in count:
				var x0 := lerpf(-_half, _half, float(i) / count)
				var x1 := lerpf(-_half, _half, (i + 1.0) / count) - 0.006
				var z := 0.0
				while z < _deep:
					var next := minf(z + _random.randf_range(1.8, 4.2), _deep)
					var tone := OAK * _random.randf_range(0.78, 1.12)
					var from := maxf(z + 0.006, FLOOR_FROM)
					solid.quad(_xf * Vector3(x0, 0.012, next), _xf * Vector3(x1, 0.012, next), _xf * Vector3(x1, 0.012, from), _xf * Vector3(x0, 0.012, from), paint(tone), u, u, u, u)
					z = next
		&"tiles":
			var wide := roundi(_half * 2.0 / 0.9)
			var long := roundi(_deep / 0.9)
			for i in wide:
				for j in long:
					var a := Vector3(lerpf(-_half, _half, float(i) / wide), 0.01, maxf(lerpf(0.0, _deep, float(j) / long), FLOOR_FROM))
					var b := Vector3(lerpf(-_half, _half, (i + 1.0) / wide), 0.01, lerpf(0.0, _deep, (j + 1.0) / long))
					var tone := (Color(0.72, 0.69, 0.63) if (i + j) % 2 else Color(0.60, 0.60, 0.58)) * _random.randf_range(0.94, 1.05)
					solid.quad(_xf * Vector3(a.x, 0.01, b.z), _xf * Vector3(b.x, 0.01, b.z), _xf * Vector3(b.x, 0.01, a.z), _xf * Vector3(a.x, 0.01, a.z), paint(tone), u, u, u, u)


		&"carpet":  # dark, with scraps of colour woven in, so that nobody sees what has been spilt
			solid.quad(_xf * Vector3(-_half, 0.01, _deep), _xf * Vector3(_half, 0.01, _deep), _xf * Vector3(_half, 0.01, FLOOR_FROM), _xf * Vector3(-_half, 0.01, FLOOR_FROM), paint(Color(0.10, 0.07, 0.15)), u, u, u, u)
			var scraps := [Color(0.55, 0.20, 0.16), Color(0.12, 0.42, 0.40), Color(0.55, 0.42, 0.14), Color(0.32, 0.18, 0.46)]
			for i in roundi(_half * _deep * 3.0):
				var at := Vector3(_random.randf_range(-_half + 0.3, _half - 0.3), 0.013, _random.randf_range(0.3, _deep - 0.3))
				var along := Vector3.RIGHT.rotated(Vector3.UP, _random.randf() * TAU) * _random.randf_range(0.05, 0.14)
				var across := along.cross(Vector3.UP).normalized() * 0.028
				solid.quad(_xf * (at - along - across), _xf * (at - along + across), _xf * (at + along + across), _xf * (at + along - across), paint(scraps[i % 4]), u, u, u, u)
		&"checks":
			var wide := roundi(_half * 2.0 / 0.46)
			var long := roundi(_deep / 0.46)
			for i in wide:
				for j in long:
					var a := Vector2(lerpf(-_half, _half, float(i) / wide), maxf(lerpf(0.0, _deep, float(j) / long), FLOOR_FROM))
					var b := Vector2(lerpf(-_half, _half, (i + 1.0) / wide), lerpf(0.0, _deep, (j + 1.0) / long))
					var tone := (Color(0.74, 0.70, 0.62) if (i + j) % 2 else Color(0.12, 0.14, 0.14)) * _random.randf_range(0.93, 1.05)
					solid.quad(_xf * Vector3(a.x, 0.01, b.y), _xf * Vector3(b.x, 0.01, b.y), _xf * Vector3(b.x, 0.01, a.y), _xf * Vector3(a.x, 0.01, a.y), paint(tone, 1), u, u, u, u)


## A shaded lamp on a cord. The real light is made on the main thread from _lamps.
func _pendant(x: float, z: float, drop: float, colour: Color, radius := 0.24) -> void:
	var y := _tall - drop
	_rod(Vector3(x, y + 0.2, z), Vector3(x, _tall, z), 0.012, IRON, 4)
	_solid.column(Transform3D(_xf.basis, _xf * Vector3(x, y, z)), radius, 0.05, 0.0, 0.22, 12, paint(colour), true, 4.0)
	var lit := Vector2(3.0, 2.4)
	var hub := _xf * Vector3(x, y + 0.03, z)
	for i in 4:
		var rim: Array[Vector3] = []
		for k in 3:
			rim.append(hub + _xf.basis * (Vector3(cos(TAU * (i * 2 + k) / 8.0), 0, sin(TAU * (i * 2 + k) / 8.0)) * radius * 0.8))
		_parts.glow.quad(hub, rim[0], rim[1], rim[2], Color(1.0, 0.76, 0.48), lit, lit, lit, lit)
	_lamps.append(Vector3(x, y - 0.05, z))


## A strip light, for workshops.
func _tube(x: float, z: float, y: float, along := 1.6) -> void:
	_box(Vector3(x - along * 0.5, y, z - 0.09), Vector3(x + along * 0.5, y + 0.07, z + 0.09), CREAM)
	_parts.light(_xf, Vector3(x - along * 0.47, y - 0.03, z - 0.05), Vector3(x + along * 0.47, y, z + 0.05), Color(0.92, 0.96, 1.0), 3.4, 3.4, 63 - 4)
	for side: float in [-0.4, 0.4]:
		_rod(Vector3(x + along * side, y + 0.07, z), Vector3(x + along * side, _tall, z), 0.01, IRON, 3)
	_lamps.append(Vector3(x, y - 0.06, z))


## Open shelves against a wall, facing -z before turning. Goods come from stock, called with (shelf y, left x, right x).
func _shelving(at: Vector3, degrees: float, width: float, height: float, depth: float, levels: int, frame: Color, stock: Callable) -> void:
	_turned(at, degrees, func() -> void:
		for x: float in [-width * 0.5, width * 0.5 - 0.04]:
			_box(Vector3(x, 0, -depth), Vector3(x + 0.04, height, 0), frame)
		_box(Vector3(-width * 0.5, 0, -0.02), Vector3(width * 0.5, height, 0), frame.darkened(0.3), 11, 32)
		for i in levels:
			var y := 0.12 + i * (height - 0.16) / (levels - 1.0) if levels > 1 else height * 0.5
			_box(Vector3(-width * 0.5, y - 0.035, -depth), Vector3(width * 0.5, y, 0), frame)
			if i < levels - 1 or height < 1.4:
				stock.call(y, -width * 0.5 + 0.08, width * 0.5 - 0.08, depth)
		_wall(Vector3(-width * 0.5, 0, -depth), Vector3(width * 0.5, height, 0)))


func _cartons(colours: Array, tall: float) -> Callable:
	return func(y: float, x0: float, x1: float, depth: float) -> void:
		var x := x0
		while x < x1 - 0.1:
			var wide := minf(_random.randf_range(0.12, 0.34), x1 - x)
			if _random.randf() < 0.88:
				var c: Color = colours[_random.randi_range(0, colours.size() - 1)]
				var high := tall * _random.randf_range(0.55, 1.0)
				var front := -depth + _random.randf_range(0.02, 0.09)
				_box(Vector3(x, y, front), Vector3(x + wide - 0.015, y + high, front + minf(depth - 0.1, 0.24)), c, 11, 63 - 8 - 16)
				_box(Vector3(x + 0.015, y + high * 0.3, front - 0.003), Vector3(x + wide - 0.03, y + high * 0.62, front), c.lerp(CREAM, 0.65), 11, 32)
			x += wide


func _tins(colours: Array) -> Callable:
	return func(y: float, x0: float, x1: float, depth: float) -> void:
		var x := x0 + 0.08
		while x < x1 - 0.06:
			if _random.randf() < 0.85:
				var c: Color = colours[_random.randi_range(0, colours.size() - 1)]
				_drum(Vector3(x, y, -depth * 0.55), 0.075, _random.randf_range(0.14, 0.24), c, 8)
			x += 0.18


func _poster(low: Vector3, high: Vector3, index: int, normal_z := -1.0) -> void:
	# On a wall facing -z (or +z). Printed from the poster half of the sign sheet.
	var cell := CityMaterials.poster_cell(index)
	var z := low.z
	var a := Vector3(high.x, low.y, z)
	var b := Vector3(low.x, low.y, z)
	if normal_z > 0.0:
		a = Vector3(low.x, low.y, z)
		b = Vector3(high.x, low.y, z)
	var up := Vector3.UP * (high.y - low.y)
	_parts.signs.quad(_xf * a, _xf * b, _xf * (b + up), _xf * (a + up), Color(1, 1, 1, 0.12),
			Vector2(cell.position.x, cell.end.y), cell.end, Vector2(cell.end.x, cell.position.y), cell.position)
	for i in 4:
		_parts.signs.uv2s.append(Vector2.ONE)


# --- Keel Street Arms --------------------------------------------------------------------------------------------

func _gun_shop() -> void:
	_shell(Color(0.62, 0.60, 0.54))
	# Counter: oak panels, glass cases on top, and a gate at one end so the clerk can get out.
	var z := 5.35
	_wall(Vector3(-4.0, 0, z), Vector3(4.0, 1.05, z + 0.62))
	_box(Vector3(-4.0, 0.0, z + 0.05), Vector3(4.0, 0.1, z + 0.62), IRON)
	_box(Vector3(-4.0, 0.1, z), Vector3(4.0, 0.66, z + 0.62), DARK_OAK)
	for i in 8:
		_box(Vector3(-3.92 + i, 0.18, z - 0.02), Vector3(-3.08 + i, 0.58, z), OAK, 11, 63 - 16)
	_box(Vector3(-4.0, 0.66, z), Vector3(4.0, 0.70, z + 0.62), Color(0.10, 0.18, 0.16))
	for x: float in [-4.0, -1.34, 1.30, 3.96]:
		_box(Vector3(x, 0.70, z), Vector3(x + 0.04, 1.0, z + 0.04), BRASS)
		_box(Vector3(x, 0.70, z + 0.58), Vector3(x + 0.04, 1.0, z + 0.62), BRASS)
	_box(Vector3(-4.03, 1.0, z - 0.03), Vector3(4.03, 1.05, z + 0.05), DARK_OAK)
	_box(Vector3(-4.03, 1.0, z + 0.55), Vector3(4.03, 1.05, z + 0.66), DARK_OAK)
	_pane(Vector3(4.0, 0.70, z + 0.01), Vector3(-4.0, 0.70, z + 0.01), Vector3.UP * 0.30)
	_pane(Vector3(4.0, 1.045, z + 0.05), Vector3(-4.0, 1.045, z + 0.05), Vector3.BACK * 0.50)
	for i in 9:
		_turned(Vector3(-3.6 + i * 0.9, 0.715, z + 0.3), 90.0 + _random.randf_range(-9.0, 9.0), _sidearm.bind(i % 3))
	# Till, ledger and a bell.
	_box(Vector3(1.9, 1.05, z + 0.16), Vector3(2.35, 1.22, z + 0.52), IRON)
	_box(Vector3(1.94, 1.22, z + 0.30), Vector3(2.31, 1.44, z + 0.36), TEAL)
	_box(Vector3(-2.4, 1.05, z + 0.18), Vector3(-2.0, 1.075, z + 0.46), CREAM)
	_drum(Vector3(0.9, 1.05, z + 0.2), 0.05, 0.05, BRASS, 10, 0.02)
	# The back wall: boarded racks of long guns under a row of lamps.
	var back := _deep - 0.02
	_box(Vector3(-4.6, 0.95, back - 0.05), Vector3(4.6, 2.75, back), DARK_OAK)
	for row in 3:
		var y := 1.18 + row * 0.52
		for i in 5:
			var x := -3.7 + i * 1.85
			_turned(Vector3(x, y, back - 0.12), 0.0, _long_gun.bind((row * 5 + i) % 4))
			for peg: float in [-0.3, 0.32]:
				_box(Vector3(x + peg, y - 0.06, back - 0.16), Vector3(x + peg + 0.025, y - 0.03, back - 0.05), BRASS)
	_box(Vector3(-4.65, 2.75, back - 0.32), Vector3(4.65, 2.87, back), OAK)
	_parts.light(_xf, Vector3(-4.4, 2.725, back - 0.26), Vector3(4.4, 2.745, back - 0.2), Color(1.0, 0.78, 0.5), 3.0, 3.0, 8)
	_box(Vector3(-4.6, 0, back - 0.42), Vector3(4.6, 0.9, back), DARK_OAK)
	for i in 10:
		_box(Vector3(-4.52 + i * 0.92, 0.1, back - 0.44), Vector3(-3.72 + i * 0.92, 0.42, back - 0.42), OAK, 11, 32 + 4)
		_box(Vector3(-4.52 + i * 0.92, 0.48, back - 0.44), Vector3(-3.72 + i * 0.92, 0.82, back - 0.42), OAK, 11, 32 + 4)
		_box(Vector3(-4.16 + i * 0.92, 0.63, back - 0.46), Vector3(-4.08 + i * 0.92, 0.66, back - 0.44), BRASS)
	_wall(Vector3(-4.6, 0, back - 0.42), Vector3(4.6, 2.8, back))
	# Boxes of ammunition down both sides, cleaning kit and targets.
	var olive := [Color(0.30, 0.33, 0.20), Color(0.50, 0.22, 0.14), Color(0.62, 0.52, 0.32), Color(0.18, 0.24, 0.30)]
	for i in 2:
		_shelving(Vector3(-_half + 0.03, 0, 2.5 + i * 2.3), 90.0 * -1.0, 2.1, 2.15, 0.42, 5, DARK_OAK, _cartons(olive, 0.26))
	_shelving(Vector3(_half - 0.03, 0, 2.5), 90.0, 2.1, 2.15, 0.42, 5, DARK_OAK, _tins(olive))
	_block(Vector3(_half - 0.62, 0, 4.0), Vector3(_half - 0.03, 1.5, 5.0), Color(0.20, 0.26, 0.25))  # the safe
	_box(Vector3(_half - 0.66, 0.1, 4.08), Vector3(_half - 0.62, 1.42, 4.92), Color(0.25, 0.32, 0.31))
	_solid.column(_xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(_half - 0.66, 0.85, 4.5)), 0.11, 0.11, 0.0, 0.06, 12, paint(BRASS), true, 4.0)
	# Two low cases in the middle of the floor, and a mat.
	for x: float in [-3.1, 3.1]:
		_block(Vector3(x - 0.55, 0, 2.1), Vector3(x + 0.55, 0.78, 3.7), DARK_OAK)
		_box(Vector3(x - 0.5, 0.78, 2.15), Vector3(x + 0.5, 0.80, 3.65), Color(0.32, 0.10, 0.10))
		_pane(Vector3(x + 0.55, 0.78, 2.1), Vector3(x - 0.55, 0.78, 2.1), Vector3.UP * 0.24)
		_pane(Vector3(x - 0.55, 0.78, 3.7), Vector3(x + 0.55, 0.78, 3.7), Vector3.UP * 0.24)
		_pane(Vector3(x + 0.55, 1.02, 2.1), Vector3(x - 0.55, 1.02, 2.1), Vector3.BACK * 1.6)
		for corner: Vector2 in [Vector2(-0.55, 2.1), Vector2(0.53, 2.1), Vector2(-0.55, 3.68), Vector2(0.53, 3.68)]:
			_box(Vector3(x + corner.x, 0.78, corner.y), Vector3(x + corner.x + 0.02, 1.02, corner.y + 0.02), BRASS)
		_turned(Vector3(x, 0.85, 2.6), 0.0, _long_gun.bind(1))
		_turned(Vector3(x, 0.85, 3.2), 0.0, _long_gun.bind(2))
	_box(Vector3(-0.8, 0.012, 0.5), Vector3(0.8, 0.028, 1.6), Color(0.16, 0.16, 0.15), 11, 63 - 8)
	_poster(Vector3(-5.5, 1.3, back - 0.005), Vector3(-4.75, 2.4, back), 5)
	_poster(Vector3(4.75, 1.3, back - 0.005), Vector3(5.5, 2.4, back), 6)
	for x: float in [-3.4, 0.0, 3.4]:
		_pendant(x, 2.9, 0.62, TEAL)
	for x: float in [-2.4, 2.4]:
		_pendant(x, 6.3, 0.62, TEAL)


## Long guns lie along x, lock at the middle. Four outlines, none of any real maker.
func _long_gun(kind: int) -> void:
	var stock: Color = [OAK, DARK_OAK, Color(0.17, 0.18, 0.17), RUST.lerp(OAK, 0.5)][kind]
	var barrel := 0.62 if kind != 2 else 0.4
	_box(Vector3(-0.62, -0.055, -0.02), Vector3(-0.28, 0.035, 0.02), stock)
	_box(Vector3(-0.62, -0.085, -0.018), Vector3(-0.50, -0.055, 0.018), stock)
	_box(Vector3(-0.28, -0.025, -0.022), Vector3(0.05, 0.05, 0.022), IRON)
	_box(Vector3(-0.24, -0.11, -0.014), Vector3(-0.19, -0.02, 0.014), stock)
	_box(Vector3(0.05, -0.02, -0.02), Vector3(0.36, 0.02, 0.02), stock)
	_rod(Vector3(0.05, 0.028, 0), Vector3(0.05 + barrel, 0.028, 0), 0.011, IRON, 5)
	if kind == 0:
		_rod(Vector3(0.05, 0.004, 0), Vector3(0.6, 0.004, 0), 0.011, IRON, 5)
	elif kind == 1:
		_rod(Vector3(-0.22, 0.092, 0), Vector3(0.08, 0.092, 0), 0.02, IRON, 6)
	elif kind == 2:
		_box(Vector3(-0.08, -0.17, -0.013), Vector3(-0.01, -0.02, 0.013), IRON)


func _sidearm(kind: int) -> void:
	var long := 0.17 + kind * 0.035
	_box(Vector3(-0.02, 0.012, -0.015), Vector3(long, 0.042, 0.015), [IRON, STEEL, Color(0.2, 0.2, 0.19)][kind])
	_box(Vector3(-0.055, 0.0, -0.075), Vector3(-0.005, 0.03, 0.012), [DARK_OAK, IRON, OAK][kind])


func _pane(a: Vector3, b: Vector3, up: Vector3) -> void:
	_parts.clear.quad(_xf * a, _xf * b, _xf * (b + up), _xf * (a + up), Color.WHITE)


# --- Mira Voss Clothing ------------------------------------------------------------------------------------------

const CLOTH := [Color(0.62, 0.24, 0.18), Color(0.18, 0.33, 0.38), Color(0.78, 0.68, 0.46), Color(0.24, 0.28, 0.24), Color(0.80, 0.78, 0.72), Color(0.34, 0.22, 0.32), Color(0.72, 0.46, 0.22), Color(0.14, 0.17, 0.24)]

func _clothes_shop() -> void:
	_shell(Color(0.88, 0.86, 0.82))
	var back := _deep - 0.02
	# Counter with a wrapping table behind, and shelves of folded things on the wall.
	_block(Vector3(-6.4, 0, 8.55), Vector3(-2.0, 1.02, 9.2), Color(0.42, 0.30, 0.22))
	_box(Vector3(-6.46, 1.02, 8.49), Vector3(-1.94, 1.08, 9.26), CREAM)
	for i in 11:
		_box(Vector3(-6.36 + i * 0.4, 0.08, 8.52), Vector3(-6.08 + i * 0.4, 0.96, 8.55), Color(0.50, 0.37, 0.27), 11, 63 - 16)
	_box(Vector3(-5.9, 1.08, 8.72), Vector3(-5.5, 1.24, 9.05), Color(0.2, 0.2, 0.2))
	_box(Vector3(-5.86, 1.24, 8.9), Vector3(-5.54, 1.46, 8.95), TEAL)
	_folded(Vector3(-2.7, 1.08, 8.85), 3)
	_shelving(Vector3(-4.2, 0, back), 0.0, 4.4, 2.5, 0.42, 5, Color(0.42, 0.30, 0.22), func(y: float, x0: float, x1: float, depth: float) -> void:
		var x := x0 + 0.2
		while x < x1 - 0.15:
			_folded(Vector3(x, y, -depth * 0.5), _random.randi_range(2, 4))
			x += 0.44)
	# Rails through the middle and along the left wall.
	for spot: Vector3 in [Vector3(-1.6, 0, 2.6), Vector3(-1.6, 0, 4.7), Vector3(3.9, 0, 2.6), Vector3(3.9, 0, 4.7)]:
		_rail(spot, 0.0, 2.0)
	for z: float in [2.5, 5.0, 7.4]:
		_rail(Vector3(_half - 0.42, 0, z), 90.0, 2.0)
	for z: float in [2.4, 4.8]:
		_rail(Vector3(-_half + 0.42, 0, z), 90.0, 2.0)
	# Tables of folded knitwear.
	for spot: Vector3 in [Vector3(-5.6, 0, 3.4), Vector3(-5.6, 0, 5.8), Vector3(7.0, 0, 4.2)]:
		_block(spot + Vector3(-0.85, 0.70, -0.5), spot + Vector3(0.85, 0.78, 0.5), PINE)
		for corner: Vector2 in [Vector2(-0.78, -0.43), Vector2(0.72, -0.43), Vector2(-0.78, 0.37), Vector2(0.72, 0.37)]:
			_box(spot + Vector3(corner.x, 0, corner.y), spot + Vector3(corner.x + 0.06, 0.70, corner.y + 0.06), PINE)
		_wall(spot + Vector3(-0.85, 0.0, -0.5), spot + Vector3(0.85, 0.7, 0.5))
		for i in 6:
			_folded(spot + Vector3(-0.56 + (i % 3) * 0.56, 0.78, -0.23 + (i / 3) * 0.46), _random.randi_range(1, 4))
	# Three fitting rooms with curtains at the back, and a long mirror beside them.
	for i in 3:
		var x := 2.2 + i * 1.7
		_block(Vector3(x - 0.04, 0, back - 1.5), Vector3(x + 0.04, 2.3, back), CREAM)
		_rod(Vector3(x, 2.25, back - 1.5), Vector3(x + 1.7, 2.25, back - 1.5), 0.018, BRASS, 6)
		var folds := 11
		var share := [1.0, 0.45, 1.0][i] as float
		for f in folds:
			var a := x + 0.06 + f * 1.58 * share / folds
			_box(Vector3(a, 0.12, back - 1.53 - 0.05 * (f % 2)), Vector3(a + 1.58 * share / folds, 2.24, back - 1.49 - 0.05 * (f % 2)), Color(0.45, 0.16, 0.14) if f % 2 else Color(0.38, 0.13, 0.12))
		_box(Vector3(x + 0.5, 0.42, back - 0.42), Vector3(x + 1.2, 0.48, back - 0.02), OAK)
	_block(Vector3(7.26, 0, back - 1.5), Vector3(7.34, 2.3, back), CREAM)
	_wall(Vector3(2.2, 0, back - 1.56), Vector3(7.34, 2.3, back - 1.42))
	_box(Vector3(0.5, 0.25, back - 0.06), Vector3(1.7, 2.35, back), BRASS)
	_box(Vector3(0.56, 0.31, back - 0.07), Vector3(1.64, 2.29, back - 0.06), Color(0.66, 0.72, 0.74), 11, 32)
	# A bench to wait on, and figures in the windows.
	_block(Vector3(7.9, 0, back - 1.6), Vector3(9.9, 0.44, back - 1.0), TEAL)
	_box(Vector3(7.9, 0.44, back - 1.12), Vector3(9.9, 0.9, back - 1.0), TEAL)
	for i in 4:
		var x: float = [-8.9, -5.3, 4.4, 8.6][i]
		_block(Vector3(x - 0.75, 0, 0.55), Vector3(x + 0.75, 0.2, 1.45), CREAM)
		_figure(Vector3(x, 0.2, 1.0), CLOTH[i * 2], CLOTH[(i * 3 + 3) % 8], i % 2 == 0)
	_poster(Vector3(0.4, 1.2, WALL + 0.02), Vector3(1.0, 2.1, 0), 9, 1.0)
	for x: float in [-7.6, -2.8, 2.8, 7.6]:
		for z: float in [2.9, 7.6]:
			_pendant(x, z, 0.9, Color(0.75, 0.55, 0.28), 0.3)


func _folded(at: Vector3, count: int) -> void:
	for i in count:
		var c: Color = CLOTH[_random.randi_range(0, CLOTH.size() - 1)]
		var w := _random.randf_range(0.15, 0.18)
		_box(at + Vector3(-w, i * 0.055, -0.13), at + Vector3(w, i * 0.055 + 0.048, 0.13), c, 11, 63 - 8)


## A rail of clothes on hangers. Shoulders, body and sleeves, with every garment a little different.
func _rail(at: Vector3, degrees: float, length: float) -> void:
	_turned(at, degrees, func() -> void:
		var end := length * 0.5
		_rod(Vector3(-end, 1.55, 0), Vector3(end, 1.55, 0), 0.016, IRON)
		for x: float in [-end, end]:
			_rod(Vector3(x, 0.03, 0), Vector3(x, 1.55, 0), 0.016, IRON)
			_rod(Vector3(x, 0.03, -0.26), Vector3(x, 0.03, 0.26), 0.016, IRON)
		_wall(Vector3(-end, 0, -0.24), Vector3(end, 1.55, 0.24))
		var shade: Color = CLOTH[_random.randi_range(0, 7)]
		var x := -end + 0.12
		while x < end - 0.1:
			if _random.randf() < 0.25:
				shade = CLOTH[_random.randi_range(0, 7)]
			var long := _random.randf_range(0.62, 0.95)
			var c := shade * _random.randf_range(0.85, 1.12)
			_rod(Vector3(x, 1.55, 0), Vector3(x, 1.46, 0), 0.006, STEEL, 3)
			_box(Vector3(x - 0.022, 1.44 - long, -0.19), Vector3(x + 0.022, 1.40, 0.19), c)
			_box(Vector3(x - 0.018, 1.40, -0.11), Vector3(x + 0.018, 1.46, 0.11), c)
			for side: float in [-1.0, 1.0]:
				_box(Vector3(x - 0.018, 0.95, side * 0.21 - 0.035), Vector3(x + 0.018, 1.39, side * 0.21 + 0.035), c.darkened(0.12))
			x += _random.randf_range(0.075, 0.13))


## A shop-window figure, faceless, in a jacket with trousers or a long skirt.
func _figure(at: Vector3, upper: Color, lower: Color, skirt: bool) -> void:
	var pale := Color(0.80, 0.76, 0.70)
	if skirt:
		_drum(at + Vector3(0, 0.38, 0), 0.24, 0.62, lower, 12, 0.13)
		for x: float in [-0.07, 0.07]:
			_drum(at + Vector3(x, 0, 0), 0.035, 0.4, pale, 8, 0.045)
	else:
		for x: float in [-0.085, 0.085]:
			_drum(at + Vector3(x, 0.04, 0), 0.055, 0.9, lower, 8, 0.085)
	_drum(at + Vector3(0, 0.90, 0), 0.155, 0.28, upper, 12, 0.145)
	_drum(at + Vector3(0, 1.18, 0), 0.145, 0.26, upper, 12, 0.185)
	_drum(at + Vector3(0, 1.44, 0), 0.185, 0.05, upper, 12, 0.07)
	_drum(at + Vector3(0, 1.48, 0), 0.045, 0.1, pale, 8)
	_drum(at + Vector3(0, 1.56, 0), 0.07, 0.11, pale, 10, 0.092)
	_drum(at + Vector3(0, 1.67, 0), 0.092, 0.11, pale, 10, 0.04)
	for side: float in [-1.0, 1.0]:
		_rod(at + Vector3(side * 0.20, 1.41, 0), at + Vector3(side * 0.27, 1.12, -0.02), 0.05, upper, 7)
		_rod(at + Vector3(side * 0.27, 1.12, -0.02), at + Vector3(side * 0.24, 0.86, -0.09), 0.04, upper, 7)


# --- The safehouse -----------------------------------------------------------------------------------------------

func _safehouse() -> void:
	_shell(Color(0.74, 0.70, 0.62))
	var back := _deep - 0.02
	# Bed in the far right corner, behind a half wall.
	_block(Vector3(-_half + 0.05, 0, 8.0), Vector3(-_half + 2.2, 0.32, 9.6), DARK_OAK)
	_box(Vector3(-_half + 0.08, 0.32, 8.05), Vector3(-_half + 2.12, 0.52, 9.55), CREAM)
	_box(Vector3(-_half + 0.75, 0.40, 8.0), Vector3(-_half + 2.18, 0.58, 9.6), Color(0.46, 0.22, 0.17))
	_box(Vector3(-_half + 0.75, 0.575, 8.2), Vector3(-_half + 2.0, 0.595, 8.5), Color(0.74, 0.60, 0.36), 11, 4)
	for z: float in [8.2, 8.95]:
		_box(Vector3(-_half + 0.12, 0.52, z), Vector3(-_half + 0.52, 0.64, z + 0.52), Color(0.86, 0.84, 0.78))
	_box(Vector3(-_half + 0.02, 0.32, 7.98), Vector3(-_half + 0.08, 1.1, 9.62), DARK_OAK)
	_block(Vector3(-_half + 0.05, 0, 7.35), Vector3(-_half + 0.5, 0.5, 7.85), PINE)
	_lamp_stand(Vector3(-_half + 0.27, 0.5, 7.6))
	# The marked spot: a workbench with a radio, charts and a corkboard of the case.
	_block(Vector3(-_half + 0.03, 0.74, 4.6), Vector3(-_half + 0.78, 0.8, 6.6), OAK)
	_wall(Vector3(-_half + 0.03, 0.0, 4.6), Vector3(-_half + 0.78, 0.74, 6.6))
	for z: float in [4.62, 6.18]:
		_box(Vector3(-_half + 0.05, 0, z), Vector3(-_half + 0.74, 0.74, z + 0.4), DARK_OAK)
		for i in 3:
			_box(Vector3(-_half + 0.74, 0.06 + i * 0.23, z + 0.02), Vector3(-_half + 0.755, 0.26 + i * 0.23, z + 0.38), OAK)
			_box(Vector3(-_half + 0.755, 0.15 + i * 0.23, z + 0.16), Vector3(-_half + 0.775, 0.17 + i * 0.23, z + 0.24), BRASS)
	_box(Vector3(-_half + 0.12, 0.8, 4.75), Vector3(-_half + 0.36, 1.08, 5.25), RUST)
	_box(Vector3(-_half + 0.36, 0.84, 4.8), Vector3(-_half + 0.365, 1.04, 5.02), CREAM)
	_parts.light(_xf, Vector3(-_half + 0.365, 0.94, 5.07), Vector3(-_half + 0.37, 1.02, 5.2), Color(1.0, 0.62, 0.25), 1.5, 2.0)
	_rod(Vector3(-_half + 0.2, 1.08, 4.8), Vector3(-_half + 0.14, 1.55, 4.72), 0.006, STEEL, 3)
	_box(Vector3(-_half + 0.2, 0.8, 5.4), Vector3(-_half + 0.72, 0.806, 6.1), Color(0.72, 0.76, 0.70))
	_box(Vector3(-_half + 0.3, 0.806, 5.5), Vector3(-_half + 0.6, 0.81, 5.8), CREAM)
	_drum(Vector3(-_half + 0.25, 0.8, 6.3), 0.045, 0.1, CREAM, 10)
	_box(Vector3(-_half + 0.0, 1.3, 4.7), Vector3(-_half + 0.03, 2.35, 6.5), Color(0.56, 0.40, 0.24))
	for i in 12:
		var z := 4.85 + (i % 4) * 0.42
		var y := 1.4 + (i / 4) * 0.32
		_box(Vector3(-_half + 0.03, y, z), Vector3(-_half + 0.036, y + 0.2, z + _random.randf_range(0.14, 0.3)), [CREAM, Color(0.62, 0.70, 0.72), Color(0.82, 0.70, 0.44)][i % 3])
	for i in 5:
		_rod(Vector3(-_half + 0.04, 1.5 + 0.3 * (i % 3), 4.95 + i * 0.3), Vector3(-_half + 0.04, 1.5 + 0.3 * ((i + 1) % 3), 5.25 + i * 0.3), 0.004, Color(0.65, 0.12, 0.10), 3)
	_stool(Vector3(-_half + 1.15, 0, 4.7))
	# Sofa, rug and a low table by the front windows.
	_box(Vector3(1.2, 0.012, 1.3), Vector3(4.4, 0.026, 4.1), Color(0.42, 0.17, 0.14), 11, 63 - 8)
	_box(Vector3(1.4, 0.026, 1.5), Vector3(4.2, 0.03, 3.9), Color(0.68, 0.55, 0.36), 11, 4)
	_box(Vector3(1.6, 0.03, 1.7), Vector3(4.0, 0.034, 3.7), Color(0.20, 0.32, 0.34), 11, 4)
	_block(Vector3(_half - 1.0, 0.1, 1.5), Vector3(_half - 0.08, 0.44, 3.7), Color(0.36, 0.40, 0.32))
	_box(Vector3(_half - 0.34, 0.44, 1.5), Vector3(_half - 0.08, 0.88, 3.7), Color(0.36, 0.40, 0.32))
	for z: float in [1.42, 3.62]:
		_box(Vector3(_half - 1.0, 0.1, z), Vector3(_half - 0.08, 0.64, z + 0.2), Color(0.31, 0.35, 0.28))
	for z: float in [1.72, 2.67]:
		_box(Vector3(_half - 0.98, 0.44, z), Vector3(_half - 0.34, 0.54, z + 0.88), Color(0.42, 0.46, 0.37))
	_box(Vector3(_half - 0.62, 0.54, 1.8), Vector3(_half - 0.44, 0.88, 2.2), Color(0.76, 0.50, 0.22))
	_block(Vector3(2.0, 0.34, 2.1), Vector3(2.7, 0.4, 3.2), PINE)
	for corner: Vector2 in [Vector2(2.04, 2.14), Vector2(2.6, 2.14), Vector2(2.04, 3.1), Vector2(2.6, 3.1)]:
		_box(Vector3(corner.x, 0, corner.y), Vector3(corner.x + 0.06, 0.34, corner.y + 0.06), PINE)
	_drum(Vector3(2.3, 0.4, 2.5), 0.04, 0.09, TEAL, 10)
	_box(Vector3(2.15, 0.4, 2.8), Vector3(2.45, 0.43, 3.05), Color(0.62, 0.24, 0.18))
	# Kitchen along the left wall at the back.
	var kx := _half - 0.62
	_block(Vector3(kx, 0, 6.2), Vector3(_half - 0.03, 0.88, 9.4), CREAM)
	_box(Vector3(kx - 0.03, 0.88, 6.18), Vector3(_half - 0.03, 0.93, 9.42), OAK)
	for i in 5:
		_box(Vector3(kx - 0.015, 0.12, 6.24 + i * 0.63), Vector3(kx, 0.82, 6.80 + i * 0.63), Color(0.52, 0.62, 0.60))
		_box(Vector3(kx - 0.035, 0.70, 6.48 + i * 0.63), Vector3(kx - 0.015, 0.72, 6.6 + i * 0.63), BRASS)
	_box(Vector3(kx + 0.1, 0.931, 7.0), Vector3(_half - 0.15, 0.94, 7.6), STEEL)
	_box(Vector3(kx + 0.15, 0.94, 7.05), Vector3(_half - 0.2, 0.945, 7.55), Color(0.20, 0.21, 0.22), 11, 4)
	_rod(Vector3(_half - 0.1, 0.93, 7.3), Vector3(_half - 0.1, 1.2, 7.3), 0.015, STEEL)
	_rod(Vector3(_half - 0.1, 1.2, 7.3), Vector3(_half - 0.3, 1.16, 7.3), 0.015, STEEL)
	_box(Vector3(kx + 0.06, 0.93, 8.3), Vector3(_half - 0.1, 0.96, 8.95), IRON)
	for spot: Vector2 in [Vector2(0.2, 8.46), Vector2(0.2, 8.78), Vector2(0.42, 8.46), Vector2(0.42, 8.78)]:
		_drum(Vector3(kx + spot.x, 0.96, spot.y), 0.075, 0.012, Color(0.05, 0.05, 0.05), 10)
	_drum(Vector3(kx + 0.2, 0.972, 8.46), 0.09, 0.13, RUST, 12, 0.1)
	_shelving(Vector3(_half - 0.03, 1.45, 7.8), 90.0, 2.6, 0.7, 0.26, 2, PINE, _tins([CREAM, TEAL, RUST, BRASS]))
	_block(Vector3(_half - 0.72, 0, 9.5), Vector3(_half - 0.05, 1.72, 10.15), Color(0.74, 0.77, 0.72))
	_box(Vector3(_half - 0.74, 1.14, 9.52), Vector3(_half - 0.72, 1.17, 10.13), STEEL)
	_box(Vector3(_half - 0.77, 1.22, 9.6), Vector3(_half - 0.74, 1.5, 9.63), STEEL)
	# Table for two in the middle, wardrobe and shelves on the back wall.
	_block(Vector3(0.5, 0.70, 5.6), Vector3(2.0, 0.76, 6.5), OAK)
	for corner: Vector2 in [Vector2(0.55, 5.65), Vector2(1.88, 5.65), Vector2(0.55, 6.38), Vector2(1.88, 6.38)]:
		_box(Vector3(corner.x, 0, corner.y), Vector3(corner.x + 0.07, 0.70, corner.y + 0.07), OAK)
	_stool(Vector3(1.25, 0, 5.2))
	_stool(Vector3(1.25, 0, 6.9))
	_drum(Vector3(1.0, 0.76, 6.0), 0.12, 0.02, CREAM, 12)
	_drum(Vector3(1.55, 0.76, 6.1), 0.035, 0.24, Color(0.14, 0.30, 0.20), 8, 0.015)
	_block(Vector3(-1.9, 0, back - 0.58), Vector3(-0.3, 2.1, back), DARK_OAK)
	for x: float in [-1.86, -1.08]:
		_box(Vector3(x, 0.1, back - 0.6), Vector3(x + 0.74, 2.02, back - 0.58), OAK)
	for x: float in [-1.18, -1.04]:
		_box(Vector3(x, 0.98, back - 0.63), Vector3(x + 0.03, 1.14, back - 0.6), BRASS)
	_shelving(Vector3(1.3, 0, back), 0.0, 1.8, 1.9, 0.3, 5, PINE, _cartons([RUST, TEAL, BRASS, Color(0.3, 0.35, 0.22), CREAM], 0.24))
	_poster(Vector3(2.5, 1.2, back - 0.005), Vector3(3.2, 2.2, back), 3)
	_poster(Vector3(-0.2, 1.3, back - 0.005), Vector3(0.3, 2.0, back), 11)
	_box(Vector3(-0.7, 0.012, 0.45), Vector3(0.7, 0.03, 1.25), Color(0.40, 0.32, 0.20), 11, 63 - 8)
	_shower(Vector3(_half - 1.1, 0, 4.4), Vector3(_half, 0, 5.6))
	_trunk(Vector3(-_half + 0.03, 0, 3.5), -90.0)
	_pendant(1.25, 6.0, 0.75, RUST, 0.28)
	_pendant(2.3, 2.6, 0.7, CREAM, 0.26)
	_pendant(-2.6, 3.2, 0.7, CREAM, 0.26)
	_pendant(-3.0, 8.0, 0.7, TEAL, 0.26)


## A tiled corner to wash in. It opens toward -x.
func _shower(low: Vector3, high: Vector3) -> void:
	_box(low, Vector3(high.x, 0.08, high.z), TILE)
	_box(Vector3(high.x - 0.03, 0.08, low.z), Vector3(high.x, 2.2, high.z), TILE)
	_block(Vector3(low.x, 0.0, low.z - 0.06), Vector3(high.x, 2.2, low.z), TILE.darkened(0.08))
	_box(Vector3(low.x, 0.08, high.z - 0.03), Vector3(high.x, 2.2, high.z), TILE.darkened(0.04))
	for i in 7:
		_box(Vector3(high.x - 0.034, 0.1 + i * 0.3, low.z), Vector3(high.x - 0.03, 0.108 + i * 0.3, high.z), TILE.darkened(0.25))
	_wall(low, Vector3(high.x, 2.2, high.z))
	var z := (low.z + high.z) * 0.5
	_rod(Vector3(high.x - 0.06, 0.9, z), Vector3(high.x - 0.06, 2.05, z), 0.012, BRASS, 6)
	_rod(Vector3(high.x - 0.06, 2.05, z), Vector3(high.x - 0.34, 2.05, z), 0.012, BRASS, 6)
	_drum(Vector3(high.x - 0.34, 1.99, z), 0.09, 0.05, BRASS, 12, 0.03)
	_rod(Vector3(low.x + 0.04, 2.12, low.z), Vector3(low.x + 0.04, 2.12, high.z), 0.012, BRASS, 6)
	for i in 5:
		_box(Vector3(low.x + 0.02 + 0.03 * (i % 2), 0.15, high.z - 0.42 + i * 0.08), Vector3(low.x + 0.05 + 0.03 * (i % 2), 2.1, high.z - 0.34 + i * 0.08), Color(0.36, 0.52, 0.54))


## Her trunk: the same one wherever she lives.
func _trunk(at: Vector3, degrees := 0.0) -> void:
	_turned(at, degrees, func() -> void:
		_block(Vector3(-0.48, 0, -0.52), Vector3(0.48, 0.42, 0), Color(0.22, 0.32, 0.36))
		_box(Vector3(-0.49, 0.42, -0.53), Vector3(0.49, 0.54, 0.0), Color(0.26, 0.37, 0.41))
		for x: float in [-0.36, 0.3]:
			_box(Vector3(x, 0, -0.54), Vector3(x + 0.06, 0.55, 0.0), DARK_OAK)
		_box(Vector3(-0.05, 0.32, -0.55), Vector3(0.05, 0.46, -0.53), BRASS))


func _stool(at: Vector3) -> void:
	_drum(at + Vector3(0, 0.44, 0), 0.18, 0.04, PINE, 12)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		_rod(at + Vector3(cos(a) * 0.19, 0, sin(a) * 0.19), at + Vector3(cos(a) * 0.1, 0.45, sin(a) * 0.1), 0.016, DARK_OAK, 5)


func _lamp_stand(at: Vector3) -> void:
	_drum(at, 0.07, 0.03, BRASS, 10)
	_rod(at, at + Vector3.UP * 0.28, 0.01, BRASS, 5)
	_drum(at + Vector3.UP * 0.25, 0.13, 0.17, CREAM, 12, 0.08)
	_parts.light(_xf, at + Vector3(-0.07, 0.245, -0.07), at + Vector3(0.07, 0.25, 0.07), Color(1.0, 0.7, 0.4), 2.5, 2.5)


# --- Coldwell Motor Works ----------------------------------------------------------------------------------------

func _garage() -> void:
	_shell(Color(0.34, 0.35, 0.35))
	var back := _deep - 0.02
	# Steel trusses under the roof.
	for i in 5:
		var z := 2.2 + i * 3.4
		for x in range(-11, 11, 2):
			_rod(Vector3(x, _tall - 0.5, z), Vector3(x + 1.0, _tall - 0.06, z), 0.03, RUST, 4)
			_rod(Vector3(x + 1.0, _tall - 0.06, z), Vector3(x + 2.0, _tall - 0.5, z), 0.03, RUST, 4)
		_box(Vector3(-_half, _tall - 0.55, z - 0.05), Vector3(_half, _tall - 0.46, z + 0.05), RUST)
		_box(Vector3(-_half, _tall - 0.08, z - 0.05), Vector3(_half, _tall, z + 0.05), RUST)
	# The bay Ines uses: painted box, wheel stops, and a two-post lift left standing open round it.
	var yellow := Color(0.78, 0.58, 0.14)
	for x: float in [-1.55, 1.47]:
		_box(Vector3(x, 0.012, 4.6), Vector3(x + 0.08, 0.018, 11.6), yellow, 11, 4)
	for z: float in [4.6, 11.52]:
		_box(Vector3(-1.55, 0.012, z), Vector3(1.55, 0.018, z + 0.08), yellow, 11, 4)
	for x: float in [-0.95, 0.55]:
		_block(Vector3(x, 0.0, 11.25), Vector3(x + 0.4, 0.13, 11.42), yellow)
	for side: float in [-1.0, 1.0]:
		var x := side * 2.05
		_block(Vector3(x - 0.17, 0, 8.0), Vector3(x + 0.17, 3.9, 8.45), Color(0.16, 0.36, 0.42))
		_box(Vector3(x - 0.3, 0, 7.7), Vector3(x + 0.3, 0.06, 8.75), Color(0.16, 0.36, 0.42))
		_box(Vector3(x - side * 0.17 - 0.06, 0.12, 7.0), Vector3(x - side * 0.17 + 0.06, 0.24, 8.1), IRON)
	_box(Vector3(-2.05, 3.82, 8.14), Vector3(2.05, 3.94, 8.32), Color(0.16, 0.36, 0.42))
	# Work benches and tools across the back.
	_block(Vector3(-7.5, 0.82, back - 0.75), Vector3(-1.2, 0.9, back), PINE)
	_wall(Vector3(-7.5, 0, back - 0.75), Vector3(-1.2, 0.82, back))
	for i in 5:
		_box(Vector3(-7.4 + i * 1.5, 0, back - 0.68), Vector3(-7.28 + i * 1.5, 0.82, back - 0.05), IRON)
	_box(Vector3(-7.4, 0.25, back - 0.6), Vector3(-1.3, 0.29, back - 0.05), PINE)
	_box(Vector3(-7.4, 1.2, back - 0.04), Vector3(-1.3, 2.5, back), Color(0.62, 0.56, 0.42))
	for i in 17:
		var x := -7.15 + i * 0.35
		var y := 1.95 if i % 2 else 2.3
		var long := 0.18 + 0.05 * (i % 5)
		_box(Vector3(x, y - long, back - 0.06), Vector3(x + 0.025, y, back - 0.04), STEEL)
		_box(Vector3(x - 0.02, y - long - 0.05, back - 0.065), Vector3(x + 0.045, y - long, back - 0.035), [RUST, IRON, STEEL][i % 3])
	_box(Vector3(-3.0, 0.9, back - 0.55), Vector3(-2.7, 1.12, back - 0.3), Color(0.16, 0.36, 0.42))  # a vice
	_rod(Vector3(-2.85, 1.0, back - 0.8), Vector3(-2.85, 1.0, back - 0.5), 0.02, STEEL)
	for i in 4:
		_drum(Vector3(-6.9 + i * 0.42, 0.29, back - 0.4), 0.13, 0.32, [TEAL, RUST, yellow, IRON][i], 10)
	# Rolling tool chests, tyres, oil drums and an engine on its stand.
	for i in 2:
		var x := 2.6 + i * 1.5
		_block(Vector3(x, 0.1, back - 0.6), Vector3(x + 1.1, 1.05, back - 0.05), Color(0.17, 0.42, 0.42))
		for d in 5:
			_box(Vector3(x + 0.05, 0.18 + d * 0.17, back - 0.62), Vector3(x + 1.05, 0.33 + d * 0.17, back - 0.6), Color(0.22, 0.50, 0.49))
			_box(Vector3(x + 0.2, 0.29 + d * 0.17, back - 0.64), Vector3(x + 0.9, 0.305 + d * 0.17, back - 0.62), STEEL)
	for spot: Array in [[-9.9, 3.0, 4], [-10.7, 3.6, 5], [-9.8, 4.2, 3], [-10.7, 13.4, 5], [-9.9, 14.0, 4]]:
		for i: int in spot[2]:
			_tyre(Vector3(float(spot[0]) + 0.03 * (i % 2), i * 0.215, spot[1]))
		_wall(Vector3(spot[0] - 0.33, 0, spot[1] - 0.33), Vector3(spot[0] + 0.33, 0.21 * spot[2], spot[1] + 0.33))
	for z: float in [6.4, 7.05, 7.7]:
		_drum(Vector3(-_half + 0.4, 0, z), 0.29, 0.88, [RUST, TEAL, IRON][int(z) % 3], 14)
		_wall(Vector3(-_half + 0.1, 0, z - 0.3), Vector3(-_half + 0.7, 0.88, z + 0.3))
	_shelving(Vector3(-_half + 0.03, 0, 10.4), -90.0, 3.0, 2.3, 0.5, 5, IRON, _cartons([RUST, CREAM, TEAL, yellow, STEEL], 0.3))
	_engine(Vector3(-5.2, 0, 7.4))
	# Hoist.
	for x: float in [-7.4, -5.9]:
		_rod(Vector3(x, 0.08, 10.2), Vector3(x, 0.08, 11.6), 0.045, yellow)
	_rod(Vector3(-6.65, 0.08, 10.2), Vector3(-6.65, 1.9, 10.2), 0.06, yellow)
	_rod(Vector3(-6.65, 1.85, 10.2), Vector3(-6.65, 2.25, 11.5), 0.05, yellow)
	_rod(Vector3(-7.4, 0.08, 10.2), Vector3(-5.9, 0.08, 10.2), 0.045, yellow)
	_rod(Vector3(-6.65, 2.25, 11.5), Vector3(-6.65, 1.2, 11.5), 0.012, STEEL, 4)
	_wall(Vector3(-6.8, 0, 10.05), Vector3(-6.5, 1.9, 10.35))
	# The front desk, a little office corner under a low glazed screen.
	_block(Vector3(5.6, 0, 5.2), Vector3(9.2, 1.04, 5.85), Color(0.17, 0.30, 0.32))
	_box(Vector3(5.55, 1.04, 5.14), Vector3(9.25, 1.09, 5.91), OAK)
	for i in 4:
		_box(Vector3(5.7 + i * 0.88, 0.12, 5.17), Vector3(6.46 + i * 0.88, 0.94, 5.2), Color(0.22, 0.38, 0.40), 11, 63 - 16)
	_box(Vector3(8.4, 1.09, 5.35), Vector3(8.8, 1.24, 5.7), IRON)
	_box(Vector3(6.0, 1.09, 5.3), Vector3(6.3, 1.12, 5.6), CREAM)
	_block(Vector3(5.4, 0, 8.0), Vector3(9.4, 2.4, 8.12), Color(0.66, 0.66, 0.62))
	_shelving(Vector3(7.4, 0, 7.98), 0.0, 3.4, 2.0, 0.3, 5, OAK, _cartons([CREAM, RUST, TEAL, yellow], 0.26))
	_block(Vector3(_half - 0.75, 0, 2.0), Vector3(_half - 0.05, 0.45, 4.2), RUST)
	_box(Vector3(_half - 0.2, 0.45, 2.0), Vector3(_half - 0.05, 0.9, 4.2), RUST)
	_poster(Vector3(6.2, 1.25, 8.125), Vector3(6.9, 2.25, 8.125), 5, 1.0)
	_poster(Vector3(0.2, 1.3, back - 0.005), Vector3(1.0, 2.4, back), 1)
	for x: float in [-7.0, 0.0, 7.0]:
		for z: float in [4.0, 10.8]:
			_tube(x, z, 4.2 if absf(x) < 1.0 else 3.7, 2.2)
	_tube(-4.4, back - 0.9, 3.1, 2.2)
	_rounds(Vector3(-7.0, 0, 3.3))


## What waits for a parcel round, on a rack that looks to the lane, with the list hanging from it. See ParcelDesk.
func _rounds(at: Vector3) -> void:
	_wall(at + Vector3(-0.35, 0, -1.2), at + Vector3(0.35, 1.7, 1.2))
	for x: float in [-0.35, 0.31]:
		for z: float in [-1.2, 1.16]:
			_box(at + Vector3(x, 0, z), at + Vector3(x + 0.04, 2.25 if x < 0.0 else 1.7, z + 0.04), IRON)
	for y: float in [0.25, 0.85, 1.42]:
		_box(at + Vector3(-0.35, y - 0.04, -1.2), at + Vector3(0.35, y, 1.2), PINE)
		var z := -1.12
		while z < 0.85:
			var size := Vector3(_random.randf_range(0.34, 0.6), _random.randf_range(0.16, 0.42), _random.randf_range(0.24, 0.48))
			var from := at + Vector3(-size.x * 0.5, y, z)
			var brown := Color(0.62, 0.48, 0.32) * _random.randf_range(0.85, 1.1)
			_box(from, from + size, brown)
			_box(from + Vector3(-0.003, 0, size.z * 0.5 - 0.015), from + size * Vector3(1, 1, 0.5) + Vector3(0.003, 0.004, 0.015), CREAM, 11, 63 - 8)
			_box(from + Vector3(size.x, 0.05, 0.03), from + Vector3(size.x + 0.004, 0.13, size.z * 0.42), CREAM)
			z += size.z + _random.randf_range(0.03, 0.12)
	_box(at + Vector3(-0.33, 1.86, -1.16), at + Vector3(-0.27, 2.25, 1.2), TEAL)
	_parts.words.append(["PARCEL ROUNDS", _xf * Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(-0.262, 2.055, 0.02)), 0.19, CREAM, 0.0, &"strong"])
	_box(at + Vector3(0.36, 0.95, 0.5), at + Vector3(0.375, 1.32, 0.8), OAK)  # a board with five lines, none of them in order
	_box(at + Vector3(0.375, 0.97, 0.52), at + Vector3(0.379, 1.28, 0.78), CREAM)
	for i in 5:
		_box(at + Vector3(0.379, 1.01 + i * 0.05, 0.55), at + Vector3(0.381, 1.02 + i * 0.05, 0.74 - 0.03 * (i * 2 % 3)), IRON)


func _tyre(at: Vector3) -> void:
	var hub := Transform3D(_xf.basis, _xf * at)
	_solid.column(hub, 0.29, 0.325, 0.0, 0.05, 14, paint(Color(0.07, 0.07, 0.07)), false, 4.0)
	_solid.column(hub, 0.325, 0.325, 0.05, 0.16, 14, paint(Color(0.055, 0.055, 0.055)), false, 4.0)
	_solid.column(hub, 0.325, 0.29, 0.16, 0.21, 14, paint(Color(0.07, 0.07, 0.07)), true, 4.0)
	_solid.column(hub, 0.17, 0.17, 0.205, 0.214, 12, paint(Color(0.01, 0.01, 0.01)), true, 4.0)


func _engine(at: Vector3) -> void:
	for x: float in [-0.35, 0.35]:
		_box(at + Vector3(x - 0.04, 0.0, -0.5), at + Vector3(x + 0.04, 0.08, 0.5), RUST)
	_box(at + Vector3(-0.05, 0.08, 0.35), at + Vector3(0.05, 0.75, 0.45), RUST)
	_block(at + Vector3(-0.26, 0.5, -0.4), at + Vector3(0.26, 0.92, 0.34), Color(0.36, 0.37, 0.37))
	_box(at + Vector3(-0.2, 0.92, -0.38), at + Vector3(0.2, 1.04, 0.32), RUST)
	_box(at + Vector3(-0.22, 0.36, -0.34), at + Vector3(0.22, 0.5, 0.28), IRON)
	for i in 4:
		_rod(at + Vector3(0.26, 0.84, -0.3 + i * 0.18), at + Vector3(0.42, 0.66, -0.3 + i * 0.18), 0.03, Color(0.45, 0.32, 0.22), 6)
	_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.62, -0.4)), 0.13, 0.13, 0.0, 0.05, 14, paint(STEEL), true, 4.0)


# --- Tidebreak Boatyard ------------------------------------------------------------------------------------------

func _boatyard() -> void:
	_shell(Color(0.30, 0.31, 0.31))
	var back := _deep - 0.02
	# Timber frames carry the roof; a travelling hoist runs between them.
	for i in 6:
		var x := -15.0 + i * 6.0
		for z: float in [WALL + 0.16, back - 0.16]:
			_box(Vector3(x - 0.15, 0, z - 0.15), Vector3(x + 0.15, _tall, z + 0.15), DARK_OAK)
		_box(Vector3(x - 0.13, _tall - 0.45, WALL), Vector3(x + 0.13, _tall - 0.1, back), DARK_OAK)
		_rod(Vector3(x, _tall - 1.6, WALL + 0.2), Vector3(x, _tall - 0.4, WALL + 1.6), 0.08, DARK_OAK, 4)
		_rod(Vector3(x, _tall - 1.6, back - 0.2), Vector3(x, _tall - 0.4, back - 1.6), 0.08, DARK_OAK, 4)
	_box(Vector3(-_half, _tall - 1.0, 9.0), Vector3(_half, _tall - 0.7, 9.25), RUST)
	_box(Vector3(6.0, _tall - 1.25, 8.8), Vector3(6.9, _tall - 1.0, 9.45), Color(0.72, 0.50, 0.20))
	_rod(Vector3(6.45, _tall - 1.25, 9.12), Vector3(6.45, 4.4, 9.12), 0.025, IRON, 4)
	_box(Vector3(6.35, 4.2, 9.02), Vector3(6.55, 4.45, 9.22), Color(0.72, 0.50, 0.20))
	# A work boat up on trestles, in for new planking, with a stage along one side.
	_parts.place(&"boat", _lot.transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(8.2, 1.35, 9.6)))
	_wall(Vector3(4.7, 0.75, 8.35), Vector3(11.7, 2.5, 10.85))
	for x: float in [5.6, 8.2, 10.8]:
		_block(Vector3(x - 0.12, 0.0, 8.6), Vector3(x + 0.12, 0.72, 10.6), DARK_OAK)
		for z: float in [8.7, 10.5]:
			_rod(Vector3(x, 0.0, z), Vector3(x, 1.35, z + (0.35 if z > 9.6 else -0.35)), 0.06, OAK, 5)
	_block(Vector3(5.0, 1.02, 11.5), Vector3(11.4, 1.08, 12.3), PINE)
	for x: float in [5.2, 8.2, 11.2]:
		for z: float in [11.55, 12.2]:
			_rod(Vector3(x, 0, z), Vector3(x, 1.02, z), 0.04, IRON, 5)
	_box(Vector3(6.0, 1.08, 11.8), Vector3(6.35, 1.3, 12.1), RUST)
	# Ribs of a new hull on the far side, keel along x.
	var keel := Vector3(-8.0, 0.42, 12.6)
	_block(keel + Vector3(-3.4, -0.42, -0.14), keel + Vector3(3.4, 0.0, 0.14), OAK)
	for i in 11:
		var x := -3.0 + i * 0.6
		var wide := 1.35 * sin(PI * clampf(0.14 + i * 0.075, 0.0, 0.9))
		for side: float in [-1.0, 1.0]:
			var last := keel + Vector3(x, 0, 0)
			for s in 4:
				var t := (s + 1) / 4.0
				var next := keel + Vector3(x, 1.35 * t * t + 0.1 * t, side * wide * sin(t * PI * 0.5))
				_rod(last, next, 0.035, PINE, 4)
				last = next
	_wall(keel + Vector3(-3.2, 0.0, -0.9), keel + Vector3(3.2, 1.3, 0.9))
	for t: float in [0.45, 0.75, 1.0]:
		for side: float in [-1.0, 1.0]:
			var last := Vector3.ZERO
			for i in 11:
				var wide := 1.38 * sin(PI * clampf(0.14 + i * 0.075, 0.0, 0.9))
				var next := keel + Vector3(-3.0 + i * 0.6, 1.35 * t * t + 0.1 * t, side * wide * sin(t * PI * 0.5))
				if i > 0:
					_rod(last, next, 0.03, OAK, 4)
				last = next
	# Teodor's bench by the stove, facing the door.
	_block(Vector3(-10.4, 0.84, 6.0), Vector3(-6.4, 0.93, 6.75), PINE)
	_wall(Vector3(-10.4, 0, 6.0), Vector3(-6.4, 0.84, 6.75))
	for x: float in [-10.3, -8.5, -6.62]:
		_box(Vector3(x, 0, 6.06), Vector3(x + 0.12, 0.84, 6.68), DARK_OAK)
	_box(Vector3(-10.2, 0.2, 6.1), Vector3(-6.5, 0.25, 6.65), PINE)
	_box(Vector3(-9.9, 0.93, 6.15), Vector3(-9.3, 1.02, 6.45), OAK)
	_box(Vector3(-9.75, 1.02, 6.2), Vector3(-9.68, 1.12, 6.4), IRON)
	_box(Vector3(-8.0, 0.93, 6.1), Vector3(-7.4, 0.94, 6.5), CREAM)
	_drum(Vector3(-7.0, 0.93, 6.3), 0.045, 0.1, TEAL, 10)
	_drum(Vector3(-6.7, 0.93, 6.4), 0.07, 0.18, RUST, 10)
	for i in 5:
		_drum(Vector3(-9.9 + i * 0.36, 0.25, 6.38), 0.11, 0.26, [RUST, TEAL, CREAM, BRASS, IRON][i], 10)
	_block(Vector3(-13.2, 0, 7.6), Vector3(-12.3, 0.95, 8.4), IRON)
	_box(Vector3(-12.3, 0.25, 7.8), Vector3(-12.27, 0.6, 8.2), Color(0.2, 0.2, 0.2))
	_parts.light(_xf, Vector3(-12.265, 0.3, 7.86), Vector3(-12.26, 0.52, 8.14), Color(1.0, 0.36, 0.08), 2.0, 3.0)
	_drum(Vector3(-12.75, 0.95, 8.0), 0.09, _tall - 0.95, IRON, 10)
	_drum(Vector3(-12.55, 0.95, 7.75), 0.1, 0.16, RUST, 12, 0.07)
	_stool(Vector3(-11.6, 0, 7.5))
	# Timber racks, paint, rope and a tender upside down.
	for level in 4:
		var y := 0.45 + level * 0.62
		for i in 7 - level:
			var x := -4.6 + i * 0.27
			_box(Vector3(x, y, back - 1.3 + 0.02 * (i % 3)), Vector3(x + 0.23, y + 0.06 + 0.03 * (i % 2), back - 0.35), PINE * (0.8 + 0.07 * ((i * 3 + level) % 5)))
			if i % 2 == 0:
				_box(Vector3(x + 0.02, y + 0.1, back - 1.25), Vector3(x + 0.2, y + 0.17, back - 0.35), OAK)
		for z: float in [back - 1.15, back - 0.5]:
			_box(Vector3(-4.7, y - 0.07, z), Vector3(-2.4, y, z + 0.07), IRON)
	for x: float in [-4.76, -2.4]:
		for z: float in [back - 1.15, back - 0.5]:
			_box(Vector3(x, 0, z), Vector3(x + 0.07, 2.6, z + 0.07), IRON)
	_wall(Vector3(-4.8, 0, back - 1.35), Vector3(-2.3, 2.6, back - 0.3))
	_shelving(Vector3(_half - 0.05, 0, 5.2), 90.0, 4.0, 2.2, 0.45, 5, DARK_OAK, _tins([RUST, TEAL, CREAM, BRASS, Color(0.25, 0.3, 0.2)]))
	_shelving(Vector3(-_half + 0.05, 0, 4.0), -90.0, 3.6, 2.2, 0.45, 5, DARK_OAK, _cartons([RUST, CREAM, OAK, TEAL], 0.3))
	for i in 5:
		for k in 3:
			_solid.column(Transform3D(_xf.basis, _xf * Vector3(13.6 + 0.02 * k, k * 0.1, 12.2 + i * 0.95)), 0.36, 0.36, 0.0, 0.09, 14, paint(Color(0.66, 0.55, 0.36) * (1.0 - 0.08 * k)), true, 4.0)
			_solid.column(Transform3D(_xf.basis, _xf * Vector3(13.6 + 0.02 * k, k * 0.1 + 0.001, 12.2 + i * 0.95)), 0.17, 0.17, 0.09, 0.092, 10, paint(Color(0.1, 0.08, 0.06)), true, 4.0)
	for spot: Vector3 in [Vector3(-14.6, 0, 16.4), Vector3(-13.2, 0, 16.5), Vector3(-14.5, 0, 15.0), Vector3(-14.55, 1.06, 16.35)]:
		_parts.place(&"crate", _lot.transform * Transform3D(Basis(Vector3.UP, spot.z * 1.7), spot))
	_poster(Vector3(1.4, 1.4, back - 0.005), Vector3(2.4, 2.8, back), 0)
	_poster(Vector3(2.7, 1.4, back - 0.005), Vector3(3.5, 2.5, back), 2)
	for x: float in [-12.0, -4.0, 4.0, 12.0]:
		for z: float in [4.6, 12.4]:
			_pendant(x, z, 3.4, TEAL, 0.42)
	_pendant(-8.4, 6.4, 5.6, RUST, 0.3)


# --- On the main thread ------------------------------------------------------------------------------------------

## Furniture, lamps and a probe that keeps the sky's light out. Returns one step for each part, for the frame budget.
## Colour of the lamps where it is not the usual warm one.
const TINTS := {&"garage": Color(1.0, 0.92, 0.80), &"boatyard": Color(1.0, 0.92, 0.80), &"hospital": Color(0.96, 0.98, 1.0), &"bar": Color(1.0, 0.68, 0.38)}

const DIM := {&"bar": 0.62, &"hospital": 0.36, &"meridian_house": 0.6, &"mercery_arcade": 0.5, &"mercery_garage": 0.8, &"mercery_passage": 0.7, &"bank": 0.55}  # rooms with many lamps, or that like the dark


## What stands in a room whose walls light themselves needs the lamps all the same: people, doors, whatever moves.
const INDOORS := 1 << 11
const MOST_LAMPS := 10  # as many as room.gdshader holds
const REAL_LAMP := Vector2(6.0, 4.0)  # up to here, and fading over this length, the first lamp is a real one
const SHADE := Color(0.62, 0.55, 0.47)
const ROOM_PAINT := preload("res://shaders/room.gdshader")
const ROOM_FAR := preload("res://shaders/room_far.gdshader")


## Lets the lamps of such a room shine on something in it.
static func light_up(node: Node) -> void:
	if node is VisualInstance3D and not node is Light3D and not node.layers & INDOORS:
		node.layers |= INDOORS
	for child in node.get_children():
		light_up(child)


## The paint of a room that works out its own lamplight. See shaders/room.gdshader. On the main thread only: a loading
## thread that sets up a shader can wait for the main one, which waits for it.
static func paint_of(room: Dictionary, noise: Texture2D) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = ROOM_PAINT
	paint.set_shader_parameter("noise_map", noise)
	var at := PackedVector3Array()
	var power := PackedFloat32Array()
	var reach := PackedFloat32Array()
	for lamp: Vector3 in room.lamps:
		at.append((room.xf as Transform3D) * lamp)
		power.append(_power(room, lamp))
		reach.append(lamp.y + 5.0)
	paint.set_shader_parameter("lamp_count", at.size())
	assert(at.size() <= MOST_LAMPS)
	at.resize(MOST_LAMPS)
	power.resize(MOST_LAMPS)
	reach.resize(MOST_LAMPS)
	paint.set_shader_parameter("lamp_at", at)
	paint.set_shader_parameter("lamp_power", power)
	paint.set_shader_parameter("lamp_range", reach)
	paint.set_shader_parameter("lamp_colour", _lamp_tint(room))
	paint.set_shader_parameter("lamp_cone", cos(deg_to_rad(SPREAD)))
	paint.set_shader_parameter("fill_at", _fill_at(room))
	paint.set_shader_parameter("fill_colour", _fill_tint(room))
	paint.set_shader_parameter("fill_power", room.get("fill", 1.1))
	paint.set_shader_parameter("fill_range", room.reach)
	paint.set_shader_parameter("shade_colour", SHADE)
	paint.set_shader_parameter("real_lamp", REAL_LAMP)
	return paint


static func _power(room: Dictionary, lamp: Vector3) -> float:
	return room.get("dim", DIM.get(room.place, 1.15)) * pow(lamp.y, 1.2)


static func _lamp_tint(room: Dictionary) -> Color:
	return room.get("tint", TINTS.get(room.place, Color(1.0, 0.80, 0.58)))


static func _fill_tint(room: Dictionary) -> Color:
	return room.get("tint", Color(1.0, 0.88, 0.74) if room.place != &"hospital" else Color(0.95, 0.98, 1.0))


static func _fill_at(room: Dictionary) -> Vector3:
	var size: Vector3 = room.size
	return (room.xf as Transform3D) * Vector3(0, minf(size.y * 0.6, 3.0), size.z * 0.5)


const SPREAD := 72.0


static func attach_steps(room: Dictionary, near: Node3D) -> Array[Callable]:
	var steps: Array[Callable] = []
	steps.append(func() -> void:
		var node := MeshInstance3D.new()
		node.mesh = room.mesh
		node.visibility_range_end = 150.0
		node.layers = LAYER
		near.add_child(node)
		if room.has("shadow_reach"):
			var plain: ShaderMaterial = room.mesh.surface_get_material(0)
			node.material_override = paint_of(room, plain.get_shader_parameter("noise_map"))
			node.add_to_group(&"room_paint")
			node.set_meta(&"room", room.place)
			node.set_meta(&"out", -(room.xf as Transform3D).basis.z)
			node.set_meta(&"lamp", (room.xf as Transform3D) * (room.lamps[0] as Vector3))
			_can_be_turned_down(node, room.place, 1.0))
	steps.append(func() -> void:
		var tall: float = (room.size as Vector3).y
		var lamps: Array[Vector3] = room.lamps
		for i in lamps.size():
			var light := SpotLight3D.new()
			light.light_color = _lamp_tint(room)
			light.light_energy = _power(room, lamps[i])
			light.spot_range = lamps[i].y + 5.0
			light.spot_angle = SPREAD
			light.spot_attenuation = 0.8
			light.spot_angle_attenuation = 0.5
			light.distance_fade_enabled = true
			light.distance_fade_begin = 45.0
			light.distance_fade_length = 20.0
			light.shadow_enabled = i == 0
			light.distance_fade_shadow = 18.0
			if room.has("shadow_reach"):  # its walls light themselves
				light.distance_fade_begin = REAL_LAMP.x  # from the street the fill is enough for those inside
				light.distance_fade_length = REAL_LAMP.y
				light.set_meta(&"room", room.place)
				light.add_to_group(&"room_spots")
				if i == 0:
					light.distance_fade_shadow = room.shadow_reach
				else:
					light.light_cull_mask = INDOORS
			light.transform = (room.xf as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), lamps[i])
			near.add_child(light)
			_can_be_turned_down(light, room.place, light.light_energy)
		# What the walls and ceiling would throw back.
		var fill := OmniLight3D.new()
		fill.light_color = _fill_tint(room)
		fill.light_energy = {&"bar": 0.5, &"hospital": 0.45}.get(room.place, room.get("fill", 1.1))
		fill.light_specular = 0.0
		fill.omni_range = room.get("reach", (room.size as Vector3).x * 0.75)
		fill.omni_attenuation = 0.5
		if room.get("sunk", false):
			fill.light_cull_mask = LAYER
		elif room.has("shadow_reach"):
			fill.light_cull_mask = INDOORS
			fill.set_meta(&"room", room.place)
			fill.set_meta(&"reach", Vector2(minf(fill.omni_range, (room.size as Vector3).z * 0.5), fill.omni_range))
			fill.add_to_group(&"room_fills")
		fill.distance_fade_enabled = true
		fill.distance_fade_begin = 45.0
		fill.distance_fade_length = 20.0
		fill.position = _fill_at(room)
		near.add_child(fill)
		_can_be_turned_down(fill, room.place, fill.light_energy)
		var probe := ReflectionProbe.new()
		probe.size = (room.size as Vector3) + Vector3(0.1, 0.4, 0.1)
		probe.interior = true
		probe.cull_mask = 0
		probe.blend_distance = 0.4
		probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		probe.ambient_color = SHADE
		probe.ambient_color_energy = 0.8
		probe.intensity = 0.5
		if room.has("shadow_reach"):
			probe.reflection_mask = INDOORS
			probe.set_meta(&"room", room.place)
			probe.add_to_group(&"room_probes")
		probe.transform = (room.xf as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.5, (room.size as Vector3).z * 0.5))
		near.add_child(probe)
		_can_be_turned_down(probe, room.place, probe.ambient_color_energy))
	return steps


## Rooms that close burn their lamps low meanwhile. Town does it.
static func _can_be_turned_down(node: Node3D, place: StringName, full: float) -> void:
	if Shopkeepers.HOURS.has(place) and (CityMaterials.NAMED.has(place) or place == &"bank") or HOMES.has(place):
		node.set_meta(&"place", place)
		node.set_meta(&"full", full)
		node.add_to_group(&"room_lamps")
