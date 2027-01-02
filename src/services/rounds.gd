class_name Rounds
extends Node3D
## Sends out what comes to the streets every morning, on both islands: a van to one of the shops near Ines, seldom, and the refuse
## lorry on working days. One at a time, from out of sight, and none while she is on a job or in a race.

const FROM_HER := 6.0  # metres to a new bin: behind her back it would come up under her feet
const LENGTHS := Vector2(70.0, 260.0)  # metres of the drive to the first stop
const SHOPS_OPEN := Vector2(5.5, 11.5)  # hours in which vans deliver, every day but Sunday
const REFUSE := Vector2(6.0, 11.0)  # and in which the refuse lorry goes round, Monday to Friday
const REACH := Vector2(28.0, 125.0)  # how far the shop may be from her
const BETWEEN := Vector2(24.0, 34.0)  # metres from one stop of the lorry to the next
const STOPS := Vector2i(3, 5)
const LONGEST_ROUND := 260.0  # metres from its first stop to its last
const QUEUE := 17.0  # metres kept from the junction behind a stop in the lane, where others have to wait
const BINS_AT: Array[float] = [6.2, 7.2, 8.2, 5.2, 9.4]  # metres behind the middle of the lorry; none beside its tail, where nobody gets past with a bin
const FROM_KERB := 0.62  # of a bin's middle
const PAUSE := Vector2(110.0, 230.0)  # seconds between two of them
const FIRST := Vector2(8.0, 40.0)
const AGAIN := 6.0  # seconds until it looks again where it found nothing
const TAIL := 9.0  # metres kept from the junction behind, so that whoever waits does not stand in it
const HEAD := 20.0  # and from the one ahead, to come out from the kerb before it
const FROM_RAILS := 4.6
const CARRY := 13.0  # metres from the middle of the van to the door
const PASTS: Array[float] = [4.5, 1.5, 8.0, -2.0, 11.5, -5.5]  # metres the vehicle stops beyond the door

var game: Game
var hour := func() -> float: return 12.0
var day := func() -> int: return 0
## Doors of shops near a place: Callable(at, reach) -> Array of Transform3D.
var shops := func(_at: Vector3, _reach: float) -> Array: return []
var rails: TramLines
## Whether there are houses by a place whose people put out bins: Callable(at) -> bool.
var is_lived_in := func(_at: Vector3) -> bool: return true
var call: StreetRound

var _wait := 0.0
var _pause := 0.0
var _served: Array[Vector3] = []  # doors that have had theirs today
var _emptied: Array[int] = []  # roads whose bins have been emptied today
var _served_on := -1


func _ready() -> void:
	game.races.clearing.connect(func(meets: Callable) -> void:
		if is_instance_valid(call) and is_instance_valid(call.car) and meets.call(call.car):
			call.make_way("a race", true))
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
			elif game.delivery.waits_behind(call.car):
				call.make_way("a car on its way to her")
			elif game.buses and game.buses.waits_behind(call.car):
				call.make_way("her bus")
			return
		call = null
		_pause = game.population.rng.randf_range(PAUSE.x, PAUSE.y)
	_pause -= 0.5
	if _pause > 0.0 or is_busy():
		return
	var may := due()
	if may.size() > 1 and game.population.rng.randf() < 0.5:
		may.reverse()
	if not may.any(send):
		_pause = AGAIN


## On a job, in a race, while a car is being driven to her, or where the streets are kept empty.
func is_busy() -> bool:
	return game.director.mission != null or game.races.running != &"" or game.delivery.is_busy() or game.population.max_cars <= 0


## What may come at this hour.
func due() -> Array[StringName]:
	var now: float = hour.call()
	var weekday: int = int(day.call()) % 7
	var out: Array[StringName] = []
	if now >= SHOPS_OPEN.x and now < SHOPS_OPEN.y and weekday != 6:
		out.append(&"box_van")
	if now >= REFUSE.x and now < REFUSE.y and weekday < 5:
		out.append(&"refuse_lorry")
	return out


func send(what: StringName) -> bool:
	if _served_on != day.call():
		_served_on = day.call()
		_served.clear()
		_emptied.clear()
	match what:
		&"box_van":
			return _send_van()
		&"refuse_lorry":
			return _send_lorry()
	return false


func _send_van() -> bool:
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


## A round of a few stops along the streets near her, with bins put out where she does not see it happen.
func _send_lorry() -> bool:
	var here := game.player.global_position
	for base in WayIn.stops(game.graph, here, REACH.y).slice(0, 14):
		if _emptied.has(base.road) or absf(base.at.y - here.y) > 25.0:
			continue
		var stops := plan(base.road, base.from_a, game.population.rng.randi_range(STOPS.x, STOPS.y))
		if stops.size() < STOPS.x:
			_take_away(stops)
			continue
		var first := stops[0]
		var way := WayIn.search(game.graph, {"road": first.road, "from_a": first.from_a, "along": first.stop_at, "at": first.at}, LENGTHS, game.rescue._is_hidden, game.dispatch.is_ready)
		if way.is_empty():
			_take_away(stops)
			continue
		for stop in stops:
			if not _emptied.has(stop.road):
				_emptied.append(stop.road)
		var lorry := RefuseRound.new()
		lorry.stops = stops
		start(lorry, way)
		return true
	return false


func _take_away(stops: Array[Dictionary]) -> void:
	for stop in stops:
		for bin: StreetThing in stop.bins:
			bin.free()


## Stops one after another down a road and on into the next: {legs, road, from_a, stop_at, at, bins}, with the bins standing there.
func plan(id: int, from_a: bool, most: int) -> Array[Dictionary]:
	var graph := game.graph
	var rng := game.population.rng
	var spec := CarSpec.named(&"refuse_lorry")
	var out: Array[Dictionary] = []
	var legs: Array[Dictionary] = []  # driven since the last stop
	var been: Array[int] = [id]
	var along := TrafficDriver.INSET
	var driven := 0.0
	while out.size() < most and driven < LONGEST_ROUND:
		var road := graph.roads[id]
		while along < road.length - TrafficDriver.INSET and out.size() < most:
			var stop := stop_on(id, from_a, along, spec, true)
			var set_down: Array[StreetThing] = []
			if not stop.is_empty():
				set_down = _put_out(stop, spec)
			if set_down.is_empty():
				along += 4.0
				driven += 4.0
				continue
			out.append({"legs": legs, "road": id, "from_a": from_a, "stop_at": along, "at": stop.at, "bins": set_down})
			legs = []
			var on := rng.randf_range(BETWEEN.x, BETWEEN.y)
			along += on
			driven += on
		var next := _straight_on(id, from_a, been)
		if next.is_empty():
			break
		id = next.road
		from_a = next.from_a
		legs.append(next)
		been.append(id)
		along = TrafficDriver.INSET
		driven += TrafficDriver.INSET * 2.0
	return out


## The road that goes on straightest from the end of this one, or nothing.
func _straight_on(id: int, from_a: bool, been: Array[int]) -> Dictionary:
	var graph := game.graph
	var road := graph.roads[id]
	var junction := road.b if from_a else road.a
	var heading := -graph.lane_transform(id, from_a, 0, road.length - TrafficDriver.INSET).basis.z
	var best := 1.9
	var out := {}
	for other_id in graph.links[junction]:
		var other := graph.roads[other_id]
		var facts := game.map.info[other_id]
		if other_id in been or other.a == other.b or other.length < TrafficDriver.INSET * 3.0 or not graph.is_open(other_id) or graph.barred.has(other_id) or other.raised or facts.tunnel or facts.apart:
			continue
		var on := other.a == junction
		var turn := (-graph.lane_transform(other_id, on, 0, TrafficDriver.INSET).basis.z).angle_to(heading)
		if turn < best:
			best = turn
			out = {"road": other_id, "from_a": on}
	return out


## One or two bins on the pavement by a stop, handles to the street. None where she would see them appear, or where there is no room.
func _put_out(stop: Dictionary, spec: CarSpec) -> Array[StreetThing]:
	var out: Array[StreetThing] = []
	var facts := game.map.info[stop.road]
	var road := game.graph.roads[stop.road]
	if facts.pavement < 1.8 or not is_lived_in.call(stop.at):
		return out
	var wanted := 2 if game.population.rng.randf() < 0.6 else 1
	var last := -INF
	for back: float in BINS_AT:
		if out.size() >= wanted:
			break
		if absf(back - last) < 0.8 or stop.along - back < maxf(facts.trims[0 if stop.from_a else 1], TrafficDriver.INSET):
			continue
		var lane := game.graph.lane_transform(stop.road, stop.from_a, road.lanes - 1, stop.along - back)
		var at := lane * Vector3(facts.half_width + FROM_KERB - road.lane_width * (road.lanes - 0.5), 0.0, 0.0)
		if game.population._in_view(at) or at.distance_to(Aircraft.below(game.player)) < FROM_HER or not _is_free(at, lane.basis.x):
			continue
		var bin := StreetThing.create(&"Bin", game.population.rng.randi_range(0, StreetThing.LIDS.size() - 1))
		game.rescue.add_child(bin)
		bin.put_down(at, lane.basis.x)
		bin.set_meta(&"full", true)
		out.append(bin)
		last = back
	return out


## Pavement for a bin, and for whoever takes it by its handle from the street.
func _is_free(at: Vector3, away: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 0.9, 1))
	if ground.is_empty() or ground.normal.y < 0.97:
		return false
	var room := BoxShape3D.new()
	room.size = Vector3(0.9, 1.0, 1.9)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = 0b1111
	query.transform = Transform3D(Basis.looking_at(Vector3(away.x, 0.0, away.z).normalized()), ground.position + Vector3.UP * 0.85 - away * 0.5)
	return space.intersect_shape(query, 1).is_empty()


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
			if stop.is_empty() or stop.at.distance_to(door.origin) > CARRY:
				continue  # round the corner there may be steps or a fence between the two
			var way := WayIn.search(game.graph, stop, LENGTHS, game.rescue._is_hidden, game.dispatch.is_ready)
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
	var kerb := WayIn.to_kerb(road, facts.half_width, spec.body_size.x)
	if along - long * 0.5 < maxf(before, TrafficDriver.INSET) + (QUEUE if in_lane and kerb < StreetRound.OFF_LANE else TAIL) or along + maxf(long * 0.5, 0.0) + HEAD > road.length - maxf(after, TrafficDriver.INSET):
		return {}
	var spot := graph.lane_transform(id, from_a, road.lanes - 1, along)
	if not game.dispatch.is_ready.call(spot.origin) or game.buses and game.buses.is_stop(spot.origin):
		return {}
	var stand := spot.translated(spot.basis.x * kerb)
	if on_rails(spot.origin) or on_rails(stand.origin) or absf(spot.basis.z.y) > 0.1:
		return {}
	for node in get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		var local := stand.affine_inverse() * other.global_position
		if not in_lane and _is_in_the_way(local, long * 0.5 + 9.0, long * 0.5 + 8.0) and not other.engine_on:
			return {}
	return {"road": id, "from_a": from_a, "along": along, "at": spot.origin}


## Whether a car parked at `at`, seen from where a vehicle is to stand, takes up the kerb there.
static func _is_in_the_way(at: Vector3, ahead: float, behind: float) -> bool:
	return absf(at.x) < 1.9 and absf(at.y) < 3.0 and at.z > -ahead and at.z < behind


## Whether nobody may park at a place, because the van is to stand there. It chose a free kerb, and had to stay in the lane when
## cars came up there while it was on its way: past two long ones the driver found no way to the shop.
func is_kept_free(at: Vector3) -> bool:
	var van := call as Delivery if is_instance_valid(call) else null
	if van == null or not is_instance_valid(van.car) or van.stage > CallOut.Stage.WORKING:
		return false
	var on := van.stand()
	var stand := game.graph.lane_transform(on.road, on.from_a, game.graph.roads[on.road].lanes - 1, on.along)
	stand.origin += stand.basis.x * van.kerb_at(on.road)
	var half := van.car.body_size.z * 0.5
	return _is_in_the_way(stand.affine_inverse() * at, half + RoundDriver.FREE_AHEAD, half + RoundDriver.FREE_BEHIND)


func on_rails(at: Vector3) -> bool:
	if rails == null:
		return false
	for number: int in rails.lines:
		if TramLines._away(rails.lines[number].track, at) < FROM_RAILS:
			return true
	return false
