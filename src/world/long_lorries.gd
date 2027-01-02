class_name LongLorries
extends Node3D
## One or two articulated lorries in the traffic of Skelmar, on the coast road and the haul roads of Landfall, see LongWay. They come and go
## out of sight like all traffic, but apart from Population, which knows only single cars.

const DAY := Vector2(6.0, 20.0)
const RING := Vector2(95.0, 230.0)  ## Metres from her at which they appear.
const GONE := 290.0
const REST := Vector2(8.0, 30.0)  ## Seconds before the next one comes.
const GIVES_UP := 40.0  ## Seconds it may stand for no light or queue before it is taken away unseen.
const ENDS := 24.0  ## Metres it keeps from both ends of a road when it appears.
const PAINTS: Array[Color] = [Color(0.55, 0.10, 0.08), Color(0.10, 0.22, 0.36), Color(0.75, 0.74, 0.70), Color(0.16, 0.33, 0.24), Color(0.78, 0.48, 0.12)]

class Pair:
	var tractor: Tractor
	var trailer: Trailer
	var driver: LongDriver
	var stood := 0.0

var game: Game
var graph: RoadGraph
var is_loaded := func(_at: Vector3) -> bool: return true
var hour := func() -> float: return 12.0
var net: Dictionary[Vector2i, Array] = {}
var pairs: Array[Pair] = []
var stopped := false  ## No new ones, for tests.

var _wait := 1.0
var _rest := 3.0
var _rng := RandomNumberGenerator.new()


func _init(on: Game, map: WorldMap, before := "S.") -> void:
	game = on
	graph = on.graph
	net = LongWay.net(map, before)
	var back := LongWay.hold_back(graph, net)
	for at in back:
		graph.setbacks[at] = maxf(back[at], graph.setbacks.get(at, 0.0))
	_rng.randomize()
	game.races.clearing.connect(_make_way_for_race)


static func most(at: float) -> int:
	return 2 if at >= DAY.x and at < DAY.y else 1


func _physics_process(delta: float) -> void:
	_rest -= delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	_check(0.5)
	if _rest <= 0.0 and not stopped and pairs.size() < most(hour.call()) and game.races.running == &"":
		for i in 6:
			if _appear():
				_rest = _rng.randf_range(REST.x, REST.y)
				break


func _check(passed: float) -> void:
	var here := Aircraft.below(game.player)
	for pair: Pair in pairs.duplicate():
		if not is_instance_valid(pair.tractor) or pair.tractor.is_queued_for_deletion():
			pairs.erase(pair)
			if is_instance_valid(pair.trailer):
				pair.trailer.remove_meta(&"in_traffic")
			continue
		var tractor := pair.tractor
		if tractor.driver or tractor.wrecked or tractor.flooded > 0.0 or not is_instance_valid(pair.driver) or Occupant.of(tractor) == null or tractor.trailer != pair.trailer:
			_let_go(pair)
			continue
		pair.stood = pair.stood + passed if absf(tractor.speed) < 0.4 else 0.0
		var away := tractor.global_position.distance_to(here)
		if (away > GONE or pair.stood > GIVES_UP or game.races.running != &"") and not _seen(tractor.global_position) and not _seen(pair.trailer.global_position):
			remove(pair)


func remove(pair: Pair) -> void:
	pairs.erase(pair)
	if is_instance_valid(pair.trailer):
		pair.trailer.queue_free()
	if is_instance_valid(pair.tractor):
		pair.tractor.queue_free()


func _make_way_for_race(meets: Callable) -> void:
	for pair: Pair in pairs.duplicate():
		if is_instance_valid(pair.tractor) and is_instance_valid(pair.trailer) and pair.tractor.driver == null and (meets.call(pair.tractor) or meets.call(pair.trailer)):
			remove(pair)


## Somebody has taken it, or it is wrecked: from now on two vehicles like any others.
func _let_go(pair: Pair) -> void:
	pairs.erase(pair)
	if is_instance_valid(pair.driver) and not pair.driver.is_queued_for_deletion():
		pair.driver.queue_free()
	if is_instance_valid(pair.trailer):
		pair.trailer.remove_meta(&"in_traffic")  # TrailerYard clears it away
	pair.tractor.indicator = 0
	if pair.tractor.driver == null:
		pair.tractor.throttle = 0.0
		pair.tractor.brake = 0.0
		pair.tractor.handbrake = true
	game.population.cars.append(pair.tractor)


func _seen(at: Vector3) -> bool:
	return game.population._in_view(at)


# --- Appearing -----------------------------------------------------------------------------------------------------

func _appear() -> bool:
	var here := Aircraft.below(game.player)
	var keys: Array[Vector2i] = []
	for id in graph.roads_near(here, RING.y):
		for forward in 2:
			if net.has(Vector2i(id, forward)) and graph.is_open(id):
				keys.append(Vector2i(id, forward))
	if keys.is_empty():
		return false
	var key := keys[_rng.randi_range(0, keys.size() - 1)]
	var road := graph.roads[key.x]
	if road.length < ENDS * 2.0 + 10.0 or not (net[key] as Array).any(func(turn: LongWay.Turn) -> bool: return graph.is_open(turn.into)):
		return false
	return put(key, _rng.randf_range(ENDS, road.length - ENDS)) != null


## Sets one on a road, if it is out of sight and there is room. `anyway` for tests.
func put(key: Vector2i, along: float, anyway := false) -> Pair:
	var road := graph.roads[key.x]
	var lane := LongWay.lane_of(road)
	var at := graph.lane_transform(key.x, key.y == 1, lane, along)
	var tail := graph.lane_transform(key.x, key.y == 1, lane, along - LongDriver.BEHIND + 3.0)
	if not anyway:
		var away := at.origin.distance_to(Aircraft.below(game.player))
		if away < RING.x or away > RING.y or _seen(at.origin) or _seen(tail.origin) or not is_loaded.call(at.origin) or not is_loaded.call(tail.origin):
			return null
		for node: Node3D in get_tree().get_nodes_in_group("vehicles") + get_tree().get_nodes_in_group("trams"):
			if node.global_position.distance_to(at.origin) < 24.0:
				return null
	var pair := Pair.new()
	pair.tractor = Car.create(&"tractor") as Tractor
	pair.trailer = Car.create(&"trailer") as Trailer
	pair.trailer.set_meta(&"in_traffic", true)
	pair.tractor.paint = PAINTS[_rng.randi_range(0, PAINTS.size() - 1)]
	pair.tractor.transform = at.translated(Vector3.UP * 0.05)
	pair.trailer.transform = at.translated(Vector3.UP * 0.05).translated_local(Vector3(0, 0, 6.0))
	add_child(pair.tractor)
	add_child(pair.trailer)
	pair.tractor.couple(pair.trailer, true)
	var pin := pair.tractor.plate()
	var back := (graph.lane_transform(key.x, key.y == 1, lane, along - LongWay.REAR + LongWay.PIN - LongWay.REACH).origin - pin).slide(Vector3.UP)
	pair.tractor._bring_along(pair.tractor.global_basis.z.slide(Vector3.UP).signed_angle_to(back, Vector3.UP))
	for one: Car in [pair.tractor, pair.trailer]:
		one.linear_velocity = -at.basis.z * minf(road.speed_limit * 0.6, 9.0)
	var driver := LongDriver.new()
	driver.net = net
	driver.graph = graph
	driver.signals = game.population.signals
	driver.rng.seed = _rng.randi()
	driver.pace = _rng.randf_range(0.8, 0.92)
	pair.tractor.add_child(driver)
	driver.start(key.x, key.y == 1, lane, along)
	driver.stranded.connect(func() -> void: pair.stood = GIVES_UP)
	pair.driver = driver
	Occupant.seat(pair.tractor, CharacterModel.create(CharacterModel.random_look(_rng, &"dockworker")))
	pairs.append(pair)
	return pair
