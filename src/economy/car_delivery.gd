class_name CarDelivery
extends Node
## Has a car from the garage driven to Ines, and sees that it finds its way back to its bay.
##
## A delivered car keeps its entry in `Profile.garage`, with `out` set while it is on the streets and an `id` to tell it by.
## The car carries that same entry as its `bay` meta. Saves never keep `out`, so quitting puts every car back.

const PRICE := 30
const ROAD_REACH := 60.0  # how far from a road she can be
const WAY := Vector2(115.0, 230.0)  # length of the drive, nearest and furthest
const WAY_AGAIN := Vector2(60.0, 160.0)  # when the first try was held up
const APART := 50.0  # never starts closer than this in a straight line
const PATIENCE := 60.0
const JAMMED := 35.0  # seconds without moving, longer than any red light, until the driver looks for another way
const MOST_TRIES := 2
const CLOSE_ENOUGH := 35.0
const IN_THE_WAY := 3.8
const STOP_SHORT := 7.0
const LEFT_BEHIND := 250.0
const GONE_OFF := 200.0
const SHARPEST := 2.3  # radians; no driver takes a tighter turn
const OUT_AFTER := 1.4  # seconds at the kerb before the mechanic gets out
const WORKS := "Coldwell Motor Works"

var game: Game
## The car on its way, or waiting for her to get in for the first time. The minimap shows it.
var coming: Car

var _valet: ValetDriver
var _stop := Vector3.INF
var _taken := 0.0
var _tries := 0
var _stood := 0.0
var _idle := 0.0
var _wait := 0.0


func _ready() -> void:
	game.player.entered_car.connect(_on_entered)


## True while a car is being driven to her.
func is_busy() -> bool:
	return is_instance_valid(_valet)


## Why no car can be sent now, or an empty text.
func refusal() -> String:
	if game.heat.level > 0:
		return "Nobody will drive to you while the police want you."
	if game.player.health.dead:
		return "Not now."
	if game.player.car:
		return "You are in a car already."
	if is_busy():
		return "One is on its way to you."
	if game.profile.money < PRICE:
		return "A driver costs %d marks." % PRICE
	if _stops().is_empty():
		return "There is no road near you."
	return ""


## Pays for a car in the garage and sends it. Returns why it could not, or an empty text.
func order(kept: Dictionary) -> String:
	var why := refusal()
	if why != "":
		return why
	if kept.get("out", false) or not game.profile.garage.any(func(entry: Dictionary) -> bool: return is_same(entry, kept)):
		return "That car is not in its bay."
	var way := _find_way(WAY)
	if way.is_empty():
		way = _find_way(Vector2(WAY_AGAIN.x, WAY.y * 1.5))
	if way.is_empty():
		return "No driver can get to you there."
	game.profile.spend(PRICE)
	kept.out = true
	if not kept.has("id"):
		kept.id = randi()
	var car := CarShop.bring_out(kept, way.start, game)
	link(car, kept)
	coming = car
	_tries = 0
	Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(game.population.rng, &"dockworker")))
	_send(car, way)
	return ""


## Ties a car on the streets to its place in the garage.
static func link(car: Car, kept: Dictionary) -> void:
	kept.out = true
	car.set_meta(&"bay", kept)


## The garage's entry for a car that has a bay there, or an empty one.
static func bay_of(car: Car) -> Dictionary:
	return car.get_meta(&"bay", {}) if is_instance_valid(car) else {}


## Writes down the state of every car that is out. Called before each save.
func note_all() -> void:
	for car in _cars_out():
		if not car.wrecked:
			bay_of(car).merge(CarShop.describe(car), true)


## The entry with this id, or an empty one.
func find(id: int) -> Dictionary:
	for kept in game.profile.garage:
		if kept.get("id", 0) == id:
			return kept
	return {}


## Ines has got into a car. Returns true if it is one of hers from the garage, which nobody would call theft.
func claim(car: Car) -> bool:
	if bay_of(car).is_empty():
		return false
	if is_instance_valid(_valet) and _valet.get_parent() == car:
		_let_out(car)
	return true


func _on_entered(car: Car) -> void:
	if car == coming:
		car.indicator = 0
		coming = null


func _physics_process(delta: float) -> void:
	if is_instance_valid(_valet):
		_follow(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	for car in _cars_out():
		if car.wrecked:
			_lose(car)
		elif car.driver == null and not (is_instance_valid(_valet) and _valet.get_parent() == car) and _away(car.global_position) > LEFT_BEHIND and not game.population._in_view(car.global_position):
			_put_back(car)


func _cars_out() -> Array[Car]:
	var out: Array[Car] = []
	for node in get_tree().get_nodes_in_group("cars"):
		if node.has_meta(&"bay") and not node.is_queued_for_deletion():
			out.append(node)
	return out


func _away(at: Vector3) -> float:
	return at.distance_to(game.player.global_position)


# ---- the drive -------------------------------------------------------------------------------------------------------

func _send(car: Car, way: Dictionary) -> void:
	_valet = ValetDriver.new()
	_valet.graph = game.graph
	_valet.signals = game.population.signals
	_valet.legs = way.legs
	_valet.stop_at = way.stop_at
	if game.map:
		var last: int = way.road
		var road := game.graph.roads[last]
		_valet.kerb = maxf(game.map.info[last].half_width - 0.35 - car.body_size.x * 0.5 - road.lane_width * (road.lanes - 0.5), 0.0)
	car.add_child(_valet)
	_valet.start(way.first.road, way.first.from_a, way.lane, way.along)
	_stop = way.stop
	_taken = 0.0
	_stood = 0.0
	_idle = 0.0


func _follow(delta: float) -> void:
	var car := _valet.get_parent() as Car
	_taken += delta
	if car.wrecked:
		return  # _lose sees to it
	if _valet.is_there():
		car.indicator = 2
		_stood += delta
		if _stood > OUT_AFTER:
			_let_out(car)
			game.hud.note(WORKS, "Your %s is here" % car.spec.display_name)
			AudioDirector.play_ui(&"ui_notify")
		return
	_stood = 0.0
	_idle = _idle + delta if absf(car.speed) < 0.5 else 0.0
	if _stop.distance_to(game.player.global_position) > GONE_OFF:
		if not game.population._in_view(car.global_position):
			_valet = null
			_put_back(car)
			_refund("You were gone. The car is back in its bay")
	elif _taken > PATIENCE or _idle > JAMMED:
		_held_up(car)


## Leaves a car that is near enough, starts one that is not again by another way, and gives the money back when that fails too.
func _held_up(car: Car) -> void:
	var near := _away(car.global_position) < CLOSE_ENOUGH
	if near or _is_seen(car):  # a car she can see must not vanish
		if absf(car.speed) < 0.4 and (near or _taken > PATIENCE * 2.0):
			_let_out(car)
			car.indicator = 2
			if near:
				game.hud.note(WORKS, "Your %s is close by" % car.spec.display_name)
			else:
				_refund("The road is blocked. Your car is on the chart")
		return
	var way := _find_way(WAY_AGAIN, car, _valet.road_id) if _tries < MOST_TRIES else {}
	if way.is_empty():
		_valet = null
		_put_back(car)
		_refund("No way through. The car is back in its bay")
		return
	_tries += 1
	_valet.free()
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.global_transform = way.start
	car.reset_physics_interpolation()
	_send(car, way)


## In her view, with nothing solid in between.
func _is_seen(car: Car) -> bool:
	if not game.population._in_view(car.global_position):
		return false
	var eye := get_viewport().get_camera_3d().global_position
	var space := car.get_world_3d().direct_space_state
	for height: float in [0.4, 1.5]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, car.global_position + Vector3.UP * height, 1)).is_empty():
			return true
	return false


## The mechanic gets out on the pavement side and walks off; the car is left standing.
func _let_out(car: Car) -> void:
	_valet.free()
	_valet = null
	car.engine_on = false
	car.throttle = 0.0
	car.brake = 0.0
	car.steer = 0.0
	car.handbrake = true
	var person := Occupant.remove(car)
	if person:
		game.population.turn_out(car, person, true)


func _refund(text: String) -> void:
	game.profile.earn(PRICE)
	game.hud.note(WORKS, "%s. %d marks returned" % [text, PRICE])


func _put_back(car: Car) -> void:
	var kept := bay_of(car)
	kept.merge(CarShop.describe(car), true)
	kept.out = false
	car.remove_meta(&"bay")
	if coming == car:
		coming = null
	car.get_parent().remove_child(car)
	car.queue_free()


## A wreck is gone for good, unless it happened before the car ever reached her.
func _lose(car: Car) -> void:
	var kept := bay_of(car)
	car.remove_meta(&"bay")
	if coming == car:
		coming = null
	if is_instance_valid(_valet) and _valet.get_parent() == car:
		_valet.free()
		_valet = null
		car.engine_on = false
		kept.out = false
		_refund("There was a crash on the way. They will mend the car")
	else:
		for i in game.profile.garage.size():
			if is_same(game.profile.garage[i], kept):
				game.profile.garage.remove_at(i)
				break
		game.hud.note(WORKS, "Your %s is a write-off" % car.spec.display_name)
	game.population.cars.append(car)  # cleared away with the traffic


# ---- finding a way ---------------------------------------------------------------------------------------------------

## Where a car could stop for her, nearest first: {road, from_a, along, at}. Both directions of a road count.
func _stops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var graph := game.graph
	if graph == null:
		return out
	var here := game.player.global_position
	for id in graph.roads_near(here, ROAD_REACH):
		var road := graph.roads[id]
		if road.length < TrafficDriver.INSET * 3.0 or road.points[0].distance_to(here) - road.length > ROAD_REACH:
			continue
		var along := 0.0
		var best := INF
		var best_along := 0.0
		for i in range(1, road.points.size()):
			var near := Geometry3D.get_closest_point_to_segment(here, road.points[i - 1], road.points[i])
			if near.distance_to(here) < best:
				best = near.distance_to(here)
				best_along = along + road.points[i - 1].distance_to(near)
			along += road.points[i - 1].distance_to(road.points[i])
		if best > ROAD_REACH:
			continue
		for from_a: bool in [true, false]:
			var spot := clampf(best_along if from_a else road.length - best_along, TrafficDriver.INSET + 2.0, road.length - TrafficDriver.INSET - 4.0)
			var at := graph.lane_transform(id, from_a, road.lanes - 1, spot).origin
			if at.distance_to(here) < IN_THE_WAY:  # braking hard for her would have the next car run into the back of it
				spot = maxf(spot - STOP_SHORT, TrafficDriver.INSET + 2.0)
				at = graph.lane_transform(id, from_a, road.lanes - 1, spot).origin
			out.append({"road": id, "from_a": from_a, "along": spot, "at": at})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(here) < b.at.distance_squared_to(here))
	return out


## A drive to her that starts out of sight and keeps off one road if need be: {start, first, lane, along, legs, road, stop_at, stop}, or empty.
func _find_way(lengths: Vector2, moving: Car = null, avoid := -1) -> Dictionary:
	for stop in _stops().filter(func(at: Dictionary) -> bool: return at.road != avoid).slice(0, 6):
		var way := _way_to(stop, lengths, moving, avoid)
		if not way.is_empty():
			return way
	return {}


## Searches backwards from the stop, so that no driver ever has to turn round in the road.
func _way_to(stop: Dictionary, lengths: Vector2, moving: Car, avoid: int) -> Dictionary:
	var graph := game.graph
	# Each entry is a road to be driven whole, but for the first, and the metres from its far end to the stop.
	var open: Array[Dictionary] = [{"road": stop.road, "from_a": stop.from_a, "end": stop.along, "after": 0.0, "legs": [] as Array[Dictionary]}]
	var seen := {}
	while not open.is_empty():
		var next: Dictionary = open.pop_front()
		var key := Vector2i(next.road, int(next.from_a))
		if seen.has(key):
			continue
		seen[key] = true
		var road := graph.roads[next.road]
		var along: float = next.end - maxf(lengths.x - next.after, 0.0)
		while along >= TrafficDriver.INSET and next.after + next.end - along <= lengths.y:
			var lane := road.lanes - 1
			var start := graph.lane_transform(next.road, next.from_a, lane, along)
			if _is_hidden(start.origin, moving):
				return {"start": start.translated(Vector3.UP * 0.3), "first": {"road": next.road, "from_a": next.from_a}, "lane": lane, "along": along,
					"legs": next.legs, "road": stop.road, "stop_at": stop.along, "stop": stop.at}
			along -= 10.0
		var driven: float = next.after + next.end
		if driven > lengths.y:
			continue
		var junction := road.a if next.from_a else road.b
		var into := -graph.lane_transform(next.road, next.from_a, 0, TrafficDriver.INSET).basis.z
		for id in graph.links[junction]:
			var other := graph.roads[id]
			if id == next.road or id == avoid or other.a == other.b or other.length < TrafficDriver.INSET * 3.0:
				continue
			var from_a := other.b == junction
			var way_out := -graph.lane_transform(id, from_a, 0, other.length - TrafficDriver.INSET).basis.z
			if way_out.angle_to(into) > SHARPEST:
				continue
			var legs: Array[Dictionary] = [{"road": next.road, "from_a": next.from_a}]
			legs.append_array(next.legs)
			open.append({"road": id, "from_a": from_a, "end": other.length - TrafficDriver.INSET, "after": driven + TrafficDriver.INSET, "legs": legs})
		open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.after < b.after)
	return {}


## Solid ground, out of her sight, and no other car in the way.
func _is_hidden(at: Vector3, moving: Car) -> bool:
	if _away(at) < APART or not game.dispatch.is_ready.call(at) or game.population._in_view(at):
		return false
	for node in get_tree().get_nodes_in_group("cars"):
		if node != moving and (node as Node3D).global_position.distance_to(at) < 14.0:
			return false
	return true
