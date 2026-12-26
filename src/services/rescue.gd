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

var game: Game
var calls: Dictionary[StringName, CallOut] = {}

var _waiting: Dictionary[StringName, Array] = {&"ambulance": [], &"fire_engine": []}  # [who, seconds since]
var _pause: Dictionary[StringName, float] = {}
var _shots: Array[Vector4] = []  # place and seconds left
var _left: Array[Node3D] = []
var _going: Array[Car] = []
var _wait := 0.0


func _ready() -> void:
	Events.character_died.connect(_on_down)
	Events.shot_fired.connect(func(muzzle: Vector3, _traces: Array[Dictionary], _weapon: StringName) -> void: _heat_up(muzzle))


func _on_down(victim: Node3D, _attacker: Node3D) -> void:
	if victim is Guard or not (victim is Pedestrian or victim is Constable):
		return
	_waiting[&"ambulance"].append([victim, 0.0])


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
			list[i][1] += 0.5
			if not is_instance_valid(list[i][0]) or list[i][1] > PATIENCE:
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
	var way := find_way(best[0], 5.75 if kind == &"ambulance" else -11.0)
	if way.is_empty():
		best[1] += 5.0  # asked again a few times, but not for ever
		return
	(_waiting[kind] as Array).erase(best)
	var call: CallOut = AmbulanceCall.new()
	call.rescue = self
	call.game = game
	call.target = best[0]
	add_child(call)
	calls[kind] = call
	call.set_out(way)


func _can_be_helped(_kind: StringName, who: Node3D) -> bool:
	var at := who.global_position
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
			var way := WayIn.search(game.graph, stop, lengths, _is_hidden)
			if not way.is_empty():
				return way
	return {}


func _is_hidden(at: Vector3) -> bool:
	if at.distance_to(game.player.global_position) < APART or not game.dispatch.is_ready.call(at) or game.population._in_view(at):
		return false
	for node in get_tree().get_nodes_in_group("cars"):
		if (node as Node3D).global_position.distance_to(at) < 15.0:
			return false
	return true


func done(call: CallOut) -> void:
	calls.erase(call.kind())
	_pause[call.kind()] = PAUSE


## Sends a vehicle on its way through the traffic like any other.
func send_off(car: Car) -> void:
	car.beacons = false
	car.reparent(game.population)
	var graph := game.graph
	var here := graph.nearest_road(car.global_position)
	var road := graph.roads[here.road]
	var from_a := graph.lane_transform(here.road, true, 0, here.along).basis.z.dot(car.global_basis.z) > 0.0
	var driver := TrafficDriver.new()
	driver.graph = graph
	driver.signals = game.population.signals
	driver.pace = 0.95
	driver.rng.seed = game.population.rng.randi()
	car.add_child(driver)
	driver.start(here.road, from_a, road.lanes - 1, here.along if from_a else road.length - here.along)
	driver.stranded.connect(game.population._on_stranded.bind(car))
	game.population.cars.append(car)
	_going.append(car)


## Something of theirs that stays in the street: taken away once nobody looks.
func leave_behind(what: Node3D) -> void:
	_left.append(what)


func _clear_up() -> void:
	var here := game.player.global_position
	for i in range(_left.size() - 1, -1, -1):
		if not is_instance_valid(_left[i]):
			_left.remove_at(i)
		elif _left[i].global_position.distance_to(here) > CLEARED and not game.population._in_view(_left[i].global_position):
			_left[i].queue_free()
			_left.remove_at(i)
	for i in range(_going.size() - 1, -1, -1):
		var car := _going[i]
		if not is_instance_valid(car) or car.driver != null or car.wrecked:
			_going.remove_at(i)
		elif car.global_position.distance_to(here) > CLEARED * 1.5 and not game.population._in_view(car.global_position):
			_going.remove_at(i)
			game.population.cars.erase(car)
			car.queue_free()
