class_name FireSpots
extends RefCounted
## Looks for places where something may burn, around the station that is called. Nothing burns at the school, on a bridge, in a doorway
## or in anybody's only way: a car burns at the kerb, a heap on the pavement, and a shed in front of the openings it really has.

const NEAR := 130.0  # metres from the station as the crow flies
const FAR := 430.0
const LENGTHS := Vector2(170.0, 640.0)  # of the drive
const APART := 120.0  # from the fires before it
const YARD := 13.0  # metres between a shed and its kerb that a hose still bridges
const MOST_SEATS := 4


## {kind, at, seats: Array of Vector3 in the space of `at`, length: metres to drive, road}, or empty.
static func find(game: Game, base: Vector3, kind: StringName, rng: RandomNumberGenerator, before: Array[Vector3] = []) -> Dictionary:
	if game.map == null:
		return {}
	for i in 6:  # wider each time, for a station out in the country
		var out := _shed(game, base, rng, before, 1.0 + i * 0.4) if kind == &"shed" else _kerbside(game, base, kind, rng, before, 1.0 + i * 0.4)
		if not out.is_empty():
			return out
	return {}


static func _suits(game: Game, base: Vector3, at: Vector3, before: Array[Vector3], wider: float) -> bool:
	var away := at.distance_to(base)
	if away < NEAR or away > FAR * wider or (at.x > PortMaren.FAR_SIDE) != (base.x > PortMaren.FAR_SIDE):
		return false
	if game.map.places.has(&"power_station"):  # no fire breaks out between its steam pipes
		var yard: Vector3 = (game.map.places[&"power_station"] as Transform3D).affine_inverse() * at
		if absf(yard.x) < 52.0 and yard.z > -4.0 and yard.z < 78.0:
			return false
	return not SchoolRule.is_off_limits(at) and at.y > Sea.level(at.x, at.z) + 0.5 and before.all(func(other: Vector3) -> bool: return other.distance_to(at) > APART)


## Metres to drive, or INF.
static func drive(graph: RoadGraph, from: Vector3, road: int, along: float) -> float:
	var here := graph.nearest_road(from)
	if here.road < 0:
		return INF
	if here.road == road:
		return absf(here.along - along)
	var best := INF
	var first := graph.roads[here.road]
	var last := graph.roads[road]
	for start: Array in [[first.a, here.along], [first.b, first.length - here.along]]:
		for end: Array in [[last.a, along], [last.b, last.length - along]]:
			var way := graph.route(start[0], end[0])
			if not way.is_empty():
				best = minf(best, graph.route_length(way) + start[1] + end[1])
	return best


static func _fits(game: Game, base: Vector3, road: int, along: float, wider: float) -> float:
	var long := drive(game.graph, base, road, along)
	return long if long >= LENGTHS.x and long <= LENGTHS.y * wider else INF


static func _kerbside(game: Game, base: Vector3, kind: StringName, rng: RandomNumberGenerator, before: Array[Vector3], wider: float) -> Dictionary:
	var graph := game.graph
	var near := graph.roads_near(base, FAR * wider)
	if near.is_empty():
		return {}
	for i in 50:
		var id := near[rng.randi() % near.size()]
		var road := graph.roads[id]
		var facts := game.map.info[id]
		if road.raised or road.length < 55.0 or facts.pavement < 1.9 or facts.apart or not graph.is_open(id):
			continue
		var from_a := rng.randf() < 0.5
		var along := rng.randf_range(24.0, road.length - 24.0)
		var lane := graph.lane_transform(id, from_a, road.lanes - 1, along)
		var kerb := facts.half_width - road.lane_width * (road.lanes - 0.5)  # to the right of the lane
		var out: float
		if kind == &"heap":
			out = kerb + facts.pavement - 0.85
		else:  # in the row of parked cars, or half on the pavement
			out = kerb - 1.15 if facts.parking else kerb + 0.75
		var ahead := -lane.basis.z.normalized()  # up or down with the street
		var off := ahead.cross(Vector3.UP).normalized()
		var at := Transform3D(Basis(ahead, off.cross(ahead), off), lane.origin + off * out)
		# The lane's own height is that of its middle: in a bend on a slope the pavement may lie half a metre above it.
		at.origin.y = game.map.pavement_level(id, at.origin) - (WorldMap.PAVEMENT_RISE if kind == &"car" and facts.parking else 0.0)
		if not _suits(game, base, at.origin, before, wider) or game.map.is_built(at.origin.x, at.origin.z, 1.2):
			continue
		var long := _fits(game, base, id, along if from_a else road.length - along, wider)
		if long == INF:
			continue
		var seats: Array[Vector3] = [Vector3(0, 0.9, 0)]
		if kind == &"heap":
			seats = [Vector3(-0.75, 0.22, -0.36), Vector3(0.12, 0.22, -0.36), Vector3(0.95, 0.22, -0.36)]
		return {"kind": kind, "at": at, "seats": seats, "length": long, "road": id}
	return {}


static func _shed(game: Game, base: Vector3, rng: RandomNumberGenerator, before: Array[Vector3], wider: float) -> Dictionary:
	var fit: Array[WorldMap.Lot] = []
	for lot in game.map.lots:
		if lot.style in [&"shed", &"warehouse"] and lot.place == &"" and _suits(game, base, lot.transform.origin, before, wider):
			fit.append(lot)
	for i in mini(fit.size(), 14):
		var lot := fit[rng.randi() % fit.size()]
		var front := lot.transform.origin - lot.transform.basis.z * 1.0
		var here := game.graph.nearest_road(front)
		if here.road < 0 or here.distance - game.map.info[here.road].half_width > YARD or game.graph.roads[here.road].raised:
			continue
		var long := _fits(game, base, here.road, here.along, wider)
		if long == INF:
			continue
		var openings := Building.new(lot, game.map.seed).front_openings()
		if openings.size() < 3:
			continue
		var from := rng.randi_range(0, maxi(openings.size() - MOST_SEATS, 0))
		var seats: Array[Vector3] = []
		var ground := game.map.height(front.x, front.z)
		for opening: Array in openings.slice(from, from + MOST_SEATS):
			var at := lot.transform.affine_inverse() * (opening[1] as Transform3D).origin
			var outside := lot.transform * Vector3(at.x, 0, -0.4)
			# A front on a slope has its foot in the ground, or well above it.
			var foot := maxf(at.y, game.map.height(outside.x, outside.z) - lot.transform.origin.y)
			seats.append(Vector3(at.x, foot + 0.2, -0.32))
		if absf(ground - lot.transform.origin.y) > 1.6:
			continue
		return {"kind": &"shed", "at": lot.transform, "seats": seats, "length": long, "road": here.road}
	return {}
