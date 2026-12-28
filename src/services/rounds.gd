class_name Rounds
extends Node3D
## Sends out what comes to the streets every morning, on both islands: a van to one of the shops near Ines, seldom, and the refuse
## lorry on working days. One at a time, from out of sight, and none while she is on a job or in a race.

const LENGTHS := Vector2(70.0, 260.0)  # metres of the drive to the first stop
const SHOPS_OPEN := Vector2(5.5, 11.5)  # hours in which vans deliver, every day but Sunday
const REACH := Vector2(28.0, 125.0)  # how far the shop may be from her
const PAUSE := Vector2(110.0, 230.0)  # seconds between two of them
const FIRST := Vector2(8.0, 40.0)
const AGAIN := 6.0  # seconds until it looks again where it found nothing
const TAIL := 9.0  # metres kept from the junction behind, so that whoever waits does not stand in it
const HEAD := 20.0  # and from the one ahead, to come out from the kerb before it
const FROM_RAILS := 4.6
const PASTS: Array[float] = [4.5, 1.5, 8.0, -2.0, 11.5, -5.5]  # metres the vehicle stops beyond the door

var game: Game
var hour := func() -> float: return 12.0
var day := func() -> int: return 0
## Doors of shops near a place: Callable(at, reach) -> Array of Transform3D.
var shops := func(_at: Vector3, _reach: float) -> Array: return []
var rails: TramLines
var call: StreetRound

var _wait := 0.0
var _pause := 0.0
var _served: Array[Vector3] = []  # doors that have had theirs today
var _served_on := -1


func _ready() -> void:
	_pause = game.population.rng.randf_range(FIRST.x, FIRST.y)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	if call != null:
		if is_instance_valid(call) and call.stage != CallOut.Stage.OVER:
			if game.races.running != &"":
				call.make_way()
			return
		call = null
		_pause = game.population.rng.randf_range(PAUSE.x, PAUSE.y)
	_pause -= 0.5
	if _pause > 0.0 or is_busy():
		return
	if not send(due()):
		_pause = AGAIN


## On a job, in a race, or where the streets are kept empty.
func is_busy() -> bool:
	return game.director.mission != null or game.races.running != &"" or game.population.max_cars <= 0


## What may come at this hour, or an empty name.
func due() -> StringName:
	var now: float = hour.call()
	if now >= SHOPS_OPEN.x and now < SHOPS_OPEN.y and int(day.call()) % 7 != 6:
		return &"box_van"
	return &""


func send(what: StringName) -> bool:
	return what == &"box_van" and _send_van()


func _send_van() -> bool:
	if _served_on != day.call():
		_served_on = day.call()
		_served.clear()
	var here := game.player.global_position
	var doors: Array = (shops.call(here, REACH.y) as Array).filter(func(door: Transform3D) -> bool:
		return door.origin.distance_to(here) > REACH.x and absf(door.origin.y - here.y) < 25.0 and not _served.any(func(at: Vector3) -> bool: return at.distance_to(door.origin) < 3.0))
	for i in mini(doors.size(), 5):
		var door: Transform3D = doors.pop_at(game.population.rng.randi_range(0, doors.size() - 1))
		var way := way_to(door)
		if way.is_empty():
			continue
		_served.append(door.origin)
		var van := Delivery.new()
		van.door = door
		van.cartons = game.population.rng.randi_range(1, 2)
		start(van, way)
		return true
	return false


func start(round_of: StreetRound, way: Dictionary) -> void:
	round_of.rounds = self
	round_of.game = game
	round_of.rescue = game.rescue
	add_child(round_of)
	call = round_of
	round_of.set_out(way)


## A drive to a door: a place at the kerb on its side of the street, a little beyond it so that the tail is near.
func way_to(door: Transform3D) -> Dictionary:
	var spec := CarSpec.named(&"box_van")
	for base in WayIn.stops(game.graph, door.origin, 24.0).slice(0, 4):
		var lane := game.graph.lane_transform(base.road, base.from_a, game.graph.roads[base.road].lanes - 1, base.along)
		if (lane.affine_inverse() * door.origin).x < 0.0:
			continue  # across the road
		for past in PASTS:
			var stop := stop_on(base.road, base.from_a, base.along + past, spec)
			if stop.is_empty():
				continue
			var way := WayIn.search(game.graph, stop, LENGTHS, game.rescue._is_hidden)
			if not way.is_empty():
				return way
			break
	return {}


## A place where one may stand for a while: clear of the junctions and the rails, on an ordinary street, and with nobody parked
## there if there are bays. Empty if it is none.
func stop_on(id: int, from_a: bool, along: float, spec: CarSpec, in_lane := false) -> Dictionary:
	var graph := game.graph
	var road := graph.roads[id]
	var facts := game.map.info[id]
	var long := spec.body_size.z
	if road.raised or facts.tunnel or facts.apart or not graph.is_open(id) or graph.barred.has(id):
		return {}
	var before: float = facts.trims[0 if from_a else 1]
	var after: float = facts.trims[1 if from_a else 0]
	if along - long * 0.5 < maxf(before, TrafficDriver.INSET) + TAIL or along + maxf(long * 0.5, 0.0) + HEAD > road.length - maxf(after, TrafficDriver.INSET):
		return {}
	var spot := graph.lane_transform(id, from_a, road.lanes - 1, along)
	if not game.dispatch.is_ready.call(spot.origin):
		return {}
	var kerb := WayIn.to_kerb(road, facts.half_width, spec.body_size.x)
	var stand := spot.translated(spot.basis.x * kerb)
	if on_rails(spot.origin) or on_rails(stand.origin) or absf(spot.basis.z.y) > 0.1:
		return {}
	for node in get_tree().get_nodes_in_group("cars"):
		var other := node as Car
		var local := stand.affine_inverse() * other.global_position
		if not in_lane and absf(local.x) < 1.9 and absf(local.y) < 3.0 and local.z > -long * 0.5 - 9.0 and local.z < long * 0.5 + 8.0 and not other.engine_on:
			return {}
	return {"road": id, "from_a": from_a, "along": along, "at": spot.origin}


func on_rails(at: Vector3) -> bool:
	if rails == null:
		return false
	for number: int in rails.lines:
		if TramLines._away(rails.lines[number].track, at) < FROM_RAILS:
			return true
	return false
