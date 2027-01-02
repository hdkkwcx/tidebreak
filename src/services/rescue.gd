class_name Rescue
extends Node3D
## Listens for people who go down and cars that burn, and sends an ambulance or a fire engine: one of each at a time, from out of
## sight. They belong to the streets, not to the story, so no new one sets out while Ines is on a job or in a race.

const LENGTHS := Vector2(120.0, 230.0)  # metres of the drive
const LENGTHS_AGAIN := Vector2(75.0, 330.0)  # when no start was found in that range
const ROAD_REACH := 34.0  # how far from a road they walk
const NEAR := 150.0  # from Ines; further off nobody sends for anyone
const APART := 65.0  # never appears closer to her than this
const RING := 5.0  # seconds until somebody has rung for help
const PATIENCE := 100.0  # seconds after which nobody comes any more
const PAUSE := 20.0  # seconds between two calls of a kind
const HOT := Vector2(70.0, 9.0)  # metres round a shot, and seconds after it, in which the crew stays back
const ACROSS := 2.4  # someone lying closer to the middle of a lane than this blocks it
const CLEARED := 45.0
const LANE_STEP := 2.0  # metres between the points at which the lane ahead is looked at
const PASSING := 40.0  # metres in which a vehicle that leaves gets round what stands before it

var game: Game
var calls: Dictionary[StringName, CallOut] = {}

var _waiting: Dictionary[StringName, Array] = {&"ambulance": [], &"fire_engine": []}  # [who, seconds since]
var _pause: Dictionary[StringName, float] = {}
var _shots: Array[Vector4] = []  # place and seconds left
var _left: Array[Node3D] = []
var _going: Array[Car] = []
var _passing := {}  # cars on the way round something, and for how long; untyped, as one may be freed meanwhile
var _wait := 0.0


func _ready() -> void:
	Events.character_died.connect(_on_down)
	game.races.clearing.connect(_make_way_for_race)
	Events.car_on_fire.connect(_on_fire)
	Events.shot_fired.connect(func(muzzle: Vector3, _traces: Array[Dictionary], _weapon: StringName) -> void: _heat_up(muzzle))


## A race takes the streets. A siren waits at no line, so a call that would meet the course is taken back; whoever lies there is
## rung for again once the race is over.
func _make_way_for_race(meets: Callable) -> void:
	for call: Variant in calls.values():
		if not is_instance_valid(call) or call.stage == CallOut.Stage.OVER or not is_instance_valid(call.car) or not meets.call(call.car):
			continue
		var who: Node3D = call.target
		var again: bool = call.is_undone()
		call.call_off()
		if again:
			who.set_meta(Population.AWAITED, true)  # or they would be gone once she is far off
			_waiting[call.kind()].append([who, 0.0])


func _on_down(victim: Node3D, _attacker: Node3D) -> void:
	if victim is Guard or not (victim is Pedestrian or victim is Constable):
		return
	_waiting[&"ambulance"].append([victim, 0.0])


func _on_fire(car: Node3D) -> void:
	if not car is Boat:
		_waiting[&"fire_engine"].append([car, 0.0])


func _heat_up(at: Vector3) -> void:
	for i in _shots.size():
		if Vector3(_shots[i].x, _shots[i].y, _shots[i].z).distance_to(at) < 12.0:
			_shots[i] = Vector4(at.x, at.y, at.z, HOT.y)
			return
	_shots.append(Vector4(at.x, at.y, at.z, HOT.y))


## Whether there has been shooting near a place in the last seconds.
func is_hot(at: Vector3) -> bool:
	return _shots.any(func(shot: Vector4) -> bool: return Vector3(shot.x, shot.y, shot.z).distance_to(at) < HOT.x)


func _physics_process(delta: float) -> void:
	for i in range(_shots.size() - 1, -1, -1):
		_shots[i].w -= delta
		if _shots[i].w <= 0.0:
			_shots.remove_at(i)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	_clear_up()
	for kind: StringName in _waiting:
		var list: Array = _waiting[kind]
		for i in range(list.size() - 1, -1, -1):
			if game.races.running == &"":  # nobody is sent for during a race, so nobody gives up either
				list[i][1] += 0.5
			if not is_instance_valid(list[i][0]) or list[i][1] > PATIENCE:
				if is_instance_valid(list[i][0]):
					(list[i][0] as Node).remove_meta(Population.AWAITED)
				list.remove_at(i)
		_pause[kind] = _pause.get(kind, 0.0) - 0.5
		if calls.has(kind) or _pause[kind] > 0.0 or list.is_empty() or game.director.mission != null or game.races.running != &"":
			continue
		_send_for(kind)


## The one nearest to Ines first.
func _send_for(kind: StringName) -> void:
	var here := game.player.global_position
	var best: Array = []
	for entry: Array in _waiting[kind]:
		var who: Node3D = entry[0]
		var gap := who.global_position.distance_to(here)
		if entry[1] >= RING and gap < NEAR and _can_be_helped(kind, who) and (best.is_empty() or gap < (best[0] as Node3D).global_position.distance_to(here)):
			best = entry
	if best.is_empty():
		return
	var way := find_way(best[0], 5.75 if kind == &"ambulance" else -13.5)
	if way.is_empty():
		best[1] += 5.0  # asked again a few times, but not for ever
		return
	(_waiting[kind] as Array).erase(best)
	var call: CallOut = AmbulanceCall.new() if kind == &"ambulance" else FireCall.new()
	call.rescue = self
	call.game = game
	call.target = best[0]
	add_child(call)
	calls[kind] = call
	call.set_out(way)


func _can_be_helped(kind: StringName, who: Node3D) -> bool:
	var at := who.global_position
	if kind == &"fire_engine" and not ((who as Car).damage.burning and (who as Car).wrecked):  # nobody goes near before it has gone up
		return false
	return not who.is_queued_for_deletion() and at.y > Sea.level(at.x, at.z) - 0.5 and not (game.map and game.map.interior_at(at) != &"")


## A drive that ends beside somebody or something. `past`: how far beyond it the vehicle stops; short of it where it lies in the lane.
func find_way(who: Node3D, past: float) -> Dictionary:
	var at := who.global_position
	for lengths: Vector2 in [LENGTHS, LENGTHS_AGAIN]:
		for stop in WayIn.stops(game.graph, at, ROAD_REACH).slice(0, 4):
			var lane := game.graph.lane_transform(stop.road, stop.from_a, game.graph.roads[stop.road].lanes - 1, stop.along)
			var road := game.graph.roads[stop.road]
			var on: float = past if past < 0.0 or absf((lane.affine_inverse() * at).x) > ACROSS else -9.0
			stop.along = clampf(stop.along + on, TrafficDriver.INSET + 2.0, road.length - TrafficDriver.INSET - 4.0)
			stop.at = game.graph.lane_transform(stop.road, stop.from_a, road.lanes - 1, stop.along).origin
			if past < 0.0 and stop.at.distance_to(at) < -past * 0.8:
				continue  # the road ends too close to a fire
			var way := WayIn.search(game.graph, stop, lengths, _is_hidden, game.dispatch.is_ready)
			if not way.is_empty():
				return way
	return {}


func _is_hidden(at: Vector3) -> bool:
	if at.distance_to(game.player.global_position) < APART or not game.dispatch.is_ready.call(at) or game.population._in_view(at):
		return false
	for node in get_tree().get_nodes_in_group("vehicles"):
		if (node as Node3D).global_position.distance_to(at) < 15.0:
			return false
	for tram in get_tree().get_nodes_in_group("trams"):
		if (tram as Node3D).global_position.distance_to(at) < 22.0:
			return false
	return true


func done(call: CallOut) -> void:
	calls.erase(call.kind())
	_pause[call.kind()] = PAUSE


## Sends a vehicle on its way through the traffic like any other. What blocks its lane, such as the wreck it came for, it first
## drives round.
func send_off(car: Car) -> void:
	car.beacons = false
	if not car in game.population.cars:
		car.reparent(game.population)
		game.population.cars.append(car)
	_going.append(car)
	if in_the_way(car).is_empty() and not _is_askew(car) or way_past(car).is_empty():
		_join(car)
		return
	var driver := PassingDriver.new()
	driver.graph = game.graph
	driver.rescue = self
	car.add_child(driver)
	_passing[car] = 0.0
	# Those behind would close up, and leave it no room to back away from what it has to go round.
	if not TrafficDriver.kept_clear.has(car):
		TrafficDriver.kept_clear.append(car)
	car.tree_exiting.connect(func() -> void: TrafficDriver.kept_clear.erase(car), CONNECT_ONE_SHOT)


## The lane from a car on, for `ServiceDriver.lay`: far enough to get past something. Empty where the road ends and none leads on.
func way_past(car: Car) -> Dictionary:
	var here := _where(car)
	var road := game.graph.roads[here.road]
	var legs: Array[Dictionary] = []
	var last := here
	var stop_at: float = here.along + PASSING
	if stop_at > road.length - TrafficDriver.INSET - 2.0:
		last = _next_road(here)
		if last.is_empty():
			return {}
		legs.append({"road": last.road, "from_a": last.from_a})
		stop_at = minf(TrafficDriver.INSET + PASSING * 0.6, game.graph.roads[last.road].length - TrafficDriver.INSET)
	return {"first": {"road": here.road, "from_a": here.from_a}, "along": here.along, "lane": road.lanes - 1, "legs": legs, "road": last.road, "stop_at": stop_at}


## The lane a car is in: {road, from_a, along}, with the way along counted as it drives.
func _where(car: Car) -> Dictionary:
	var graph := game.graph
	var here := graph.nearest_road(car.global_position)
	var from_a := graph.lane_transform(here.road, true, 0, here.along).basis.z.dot(car.global_basis.z) > 0.0
	return {"road": here.road, "from_a": from_a, "along": here.along if from_a else graph.roads[here.road].length - here.along}


## The road that leads on most nearly straight.
func _next_road(here: Dictionary) -> Dictionary:
	var graph := game.graph
	var road := graph.roads[here.road]
	var junction := road.b if here.from_a else road.a
	var out := -graph.lane_transform(here.road, here.from_a, 0, road.length - TrafficDriver.INSET).basis.z
	var best := {}
	var least := WayIn.SHARPEST
	for id in graph.links[junction]:
		if id == here.road or not graph.is_open(id) or graph.roads[id].length < TrafficDriver.INSET * 3.0:
			continue
		var from_a := graph.roads[id].a == junction
		var turn := out.angle_to(-graph.lane_transform(id, from_a, 0, TrafficDriver.INSET).basis.z)
		if turn < least:
			least = turn
			best = {"road": id, "from_a": from_a}
	return best


## Whether it stands across the road, or well beside its lane, after it could not get any nearer.
func _is_askew(car: Car) -> bool:
	var here := _where(car)
	var lane := game.graph.lane_transform(here.road, here.from_a, game.graph.roads[here.road].lanes - 1, here.along)
	return absf((lane.affine_inverse() * car.global_position).x) > 2.6 or lane.basis.z.dot(car.global_basis.z) < 0.88


## Cars that stand in its lane ahead and will not move by themselves, and those with drivers that are caught between it and them.
func in_the_way(car: Car) -> Array[Car]:
	var lane := _lane_ahead(car)
	var out: Array[Car] = []
	var caught := {}  # and how far along the lane
	var last := 0.0
	for node in get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		if other == car or other.global_position.distance_to(car.global_position) > PASSING:
			continue
		var at := _along(lane, other.global_position)
		if absf(at.x) > 2.6 or absf(at.y) > 2.5 or at.z < 0.0 or at.z > PASSING * 0.8 or not _is_narrow(lane, car, other):
			continue
		var towed := other is Trailer and (other as Trailer).is_coupled()
		var head: Car = (other as Trailer).tractor if towed else other
		if not head.engine_on and head.driver == null:
			out.append(other)
			last = maxf(last, at.z)
		elif absf(other.speed) < 0.5:
			caught[other] = at.z
	for other: Car in caught:
		if caught[other] < last:
			out.append(other)
	return out


## Whether a vehicle that keeps to the lane would pass another one with less room between them than it would like.
func _is_narrow(lane: PackedVector3Array, car: Car, other: Car) -> bool:
	var left := INF
	var right := -INF
	for corner in PassingDriver._corners(other):
		var x := _along(lane, corner).x
		left = minf(left, x)
		right = maxf(right, x)
	var half := car.body_size.x * 0.5 + PassingDriver.BESIDE
	return left < half and right > -half


## Points along the lane from a vehicle on, round the bends and over the next junction. A scooter at the kerb behind a bend is not in the
## way, though it stands straight ahead.
func _lane_ahead(car: Car) -> PackedVector3Array:
	var here := _where(car)
	var road := game.graph.roads[here.road]
	var end := maxf(road.length - TrafficDriver.INSET, here.along)
	var next := _next_road(here)
	var exit := game.graph.lane_transform(here.road, here.from_a, road.lanes - 1, end)
	var entry := exit
	var over := 0.0  # metres from one road to the other
	if not next.is_empty():
		entry = game.graph.lane_transform(next.road, next.from_a, game.graph.roads[next.road].lanes - 1, TrafficDriver.INSET)
		over = maxf(exit.origin.distance_to(entry.origin), 0.01)
	var out := PackedVector3Array()
	for i in ceili(PASSING * 0.8 / LANE_STEP) + 2:
		var on: float = here.along + i * LANE_STEP
		if on <= end:
			out.append(game.graph.lane_transform(here.road, here.from_a, road.lanes - 1, on).origin)
		elif next.is_empty():
			out.append(exit.origin - exit.basis.z * (on - end))
		elif on - end < over:
			out.append(exit.origin.lerp(entry.origin, (on - end) / over))
		else:
			out.append(game.graph.lane_transform(next.road, next.from_a, game.graph.roads[next.road].lanes - 1, TrafficDriver.INSET + on - end - over).origin)
	return out


## Where a place is, seen from the lane: metres to the right of it, above it and along it.
static func _along(lane: PackedVector3Array, at: Vector3) -> Vector3:
	var best := 0
	for i in lane.size():
		if lane[i].distance_squared_to(at) < lane[best].distance_squared_to(at):
			best = i
	var ahead := (lane[mini(best + 1, lane.size() - 1)] - lane[maxi(best - 1, 0)]).slide(Vector3.UP).normalized()
	var gap := at - lane[best]
	return Vector3(gap.dot(ahead.cross(Vector3.UP)), gap.y, best * LANE_STEP + gap.dot(ahead))


func _join(car: Car) -> void:
	var graph := game.graph
	var here := _where(car)
	var road := graph.roads[here.road]
	car.handbrake = false
	var driver := TrafficDriver.new()
	driver.graph = graph
	driver.signals = game.population.signals
	driver.pace = 0.95
	driver.rng.seed = game.population.rng.randi()
	car.add_child(driver)
	driver.start(here.road, here.from_a, road.lanes - 1, here.along)
	driver.stranded.connect(game.population._on_stranded.bind(car))


## Something of theirs that stays in the street: taken away once nobody looks.
func leave_behind(what: Node3D) -> void:
	_left.append(what)


func _clear_up() -> void:
	var here := game.player.global_position
	for car: Variant in _passing.keys():
		if not is_instance_valid(car):
			_passing.erase(car)
			continue
		_passing[car] += 0.5
		var on_way: Array[Node] = (car as Car).find_children("*", "PassingDriver", false, false)
		if on_way.is_empty() or (on_way[0] as PassingDriver).arrived or _passing[car] > 150.0:
			_passing.erase(car)
			TrafficDriver.kept_clear.erase(car)
			if car.driver == null and not car.wrecked:
				for driver in on_way:
					driver.free()
				_join(car)
	for i in range(_left.size() - 1, -1, -1):
		if not is_instance_valid(_left[i]):
			_left.remove_at(i)
		elif _left[i].global_position.distance_to(here) > CLEARED and not game.population._in_view(_left[i].global_position):
			_left[i].queue_free()
			_left.remove_at(i)
	for i in range(_going.size() - 1, -1, -1):
		var car: Variant = _going[i]
		if not is_instance_valid(car) or car.driver != null or car.wrecked:
			_going.remove_at(i)
		elif car.global_position.distance_to(here) > CLEARED * 1.5 and not game.population._in_view(car.global_position):
			_going.remove_at(i)
			game.population.cars.erase(car)
			car.queue_free()
