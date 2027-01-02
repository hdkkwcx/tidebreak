class_name CarDelivery
extends Node
## Has a car from the garage driven to Ines, and sees that it finds its way back to its bay.
##
## A delivered car keeps its entry in `Profile.garage`, with `out` set while it is on the streets and an `id` to tell it by.
## The car carries that same entry as its `bay` meta. Saves never keep `out`, so quitting puts every car back.
##
## A car bought with papers (`papers`, and `paid` for what it cost her) keeps its entry in the garage always. Wrecked, it is
## marked `wreck` and stays in its bay until she has it rebuilt or gives it away.
##
## The hire firm sends its cars the same way. Those have an entry of their own with `hired` set, which is in no garage: once
## given back, left behind or wrecked it is gone, and the next call is paid for anew.

const PRICE := 30
const CALL_PRICE := 600  # for one of CarSpec.ON_CALL, every time
const REBUILD := 0.1  # of what a bought car cost, to have it back from a wreck
const ROAD_REACH := 60.0  # how far from a road she can be
const WAY := Vector2(115.0, 230.0)  # length of the drive, nearest and furthest
const WAY_AGAIN := Vector2(60.0, 160.0)  # when the first try was held up
const APART := 50.0  # never starts closer than this in a straight line
const PATIENCE := 60.0
const JAMMED := 35.0  # seconds without moving, longer than any red light, until the driver looks for another way
const MOST_TRIES := 2
const CLOSE_ENOUGH := 35.0
const BEHIND_CREW := 6.0  # seconds it stands behind a crew at work in the street until they make way
const CREW_REACH := 45.0
const IN_THE_WAY := 3.8
const STOP_SHORT := 7.0
const LEFT_BEHIND := 250.0
const GONE_OFF := 200.0
const OUT_AFTER := 1.4  # seconds at the kerb before the mechanic gets out
const WORKS := "Coldwell Motor Works"
const HIRE := "Slipway Hire"

var game: Game
## The car on its way, or waiting for her to get in for the first time. The minimap shows it.
var coming: Car

var _paid := PRICE  # for the one on its way
var _valet: ValetDriver
var _stop := Vector3.INF
var _taken := 0.0
var _tries := 0
var _stood := 0.0
var _idle := 0.0
var _wait := 0.0


func _ready() -> void:
	game.player.entered_car.connect(_on_entered)
	game.races.clearing.connect(_make_way_for_race)


## True while a car is being driven to her.
func is_busy() -> bool:
	return is_instance_valid(_valet)


## Whether the car on its way has been standing behind this one for a while.
func waits_behind(other: Car) -> bool:
	if not is_busy() or not is_instance_valid(other) or _idle < BEHIND_CREW:
		return false
	var local := (_valet.get_parent() as Car).global_transform.affine_inverse() * other.global_position
	return local.z < 0.0 and local.length() < CREW_REACH


## Why no car can be sent now, or an empty text.
func refusal(price := PRICE) -> String:
	if game.heat.level > 0:
		return "Nobody will drive to you while the police want you."
	if game.player.health.dead or game.races.running != &"":
		return "Not now."
	if game.player.car:
		return "You are on a bike already." if game.player.car is Bike else "You are in a car already."
	if is_busy():
		return "One is on its way to you."
	if game.profile.money < price:
		return ("A driver costs %d marks." if price == PRICE else "That costs %d marks.") % price
	if _stops().is_empty():
		return "There is no road near you."
	return ""


## Pays for a car in the garage and sends it. Returns why it could not, or an empty text.
func order(kept: Dictionary) -> String:
	var why := refusal()
	if why != "":
		return why
	if kept.get("wreck", false):
		return "That one has to be built up again first."
	if kept.get("out", false) or not game.profile.garage.any(func(entry: Dictionary) -> bool: return is_same(entry, kept)):
		return "It is not in its bay."
	return _dispatch(kept, PRICE)


## Pays the hire firm for one of its cars and has it sent. Returns why it could not, or an empty text.
func call_out(type: StringName) -> String:
	if not CarSpec.ON_CALL.has(type):
		return "They have no such car."
	var why := refusal(CALL_PRICE)
	if why != "":
		return why
	if hired(type):
		return "You have it out already."
	return _dispatch(hire_note(type), CALL_PRICE)


## The hired car of this type that is out with her, or null.
func hired(type: StringName) -> Car:
	for car in _cars_out():
		if car.spec.id == type and bay_of(car).get("hired", false) and not car.wrecked:
			return car
	return null


static func hire_note(type: StringName) -> Dictionary:
	return {"type": type, "paint": CarSpec.named(type).paints.pick_random(), "health": 1.0, "tyres": &"harbour", "hired": true}


func _dispatch(kept: Dictionary, price: int) -> String:
	var way := _find_way(WAY)
	if way.is_empty():
		way = _find_way(Vector2(WAY_AGAIN.x, WAY.y * 1.5))
	if way.is_empty():
		return "No driver can get to you there."
	game.profile.spend(price)
	_paid = price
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
	kept.get_or_add("id", maxi(randi(), 1))
	kept.erase("wreck")
	car.set_meta(&"bay", kept)


static func rebuild_price(kept: Dictionary) -> int:
	return maxi(int(snappedf(kept.get("paid", 0) * REBUILD, 10.0)), 10)


## A write-off with papers as good as new, but for what was worn before.
static func rebuild(kept: Dictionary) -> void:
	kept.erase("wreck")
	kept.health = 1.0


## Pays for that by telephone. Returns why not, or an empty text.
func have_rebuilt(kept: Dictionary) -> String:
	if not kept.get("wreck", false):
		return "There is nothing the matter with it."
	if not game.profile.spend(rebuild_price(kept)):
		return "That costs %d marks." % rebuild_price(kept)
	rebuild(kept)
	return ""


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
		_valet.kerb = WayIn.to_kerb(road, game.map.info[last].half_width, car.body_size.x)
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
	if car is Bike and (car as Bike).fallen:  # the mechanic came off: Population has him on his feet again, and the bike lies where it is
		_valet.free()
		_valet = null
		_refund("Knocked down on the way. Your bike is on the chart", sender(car))
		return
	if _valet.is_there():
		car.indicator = 2
		_stood += delta
		if _stood > OUT_AFTER:
			_let_out(car)
			game.hud.note(sender(car), "Your %s is here" % car.spec.display_name)
			AudioDirector.play_ui(&"ui_notify")
		return
	_stood = 0.0
	_idle = _idle + delta if absf(car.speed) < 0.5 else 0.0
	if _stop.distance_to(game.player.global_position) > GONE_OFF:
		if not game.population._in_view(car.global_position):
			_valet = null
			var from := sender(car)
			_put_back(car)
			_refund("You were gone. The %s is back in its bay" % car.spec.noun(), from)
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
				game.hud.note(sender(car), "Your %s is close by" % car.spec.display_name)
			else:
				_refund("The road is blocked. Your %s is on the chart" % car.spec.noun(), sender(car))
		return
	var way := _find_way(WAY_AGAIN, car, _valet.road_id) if _tries < MOST_TRIES and game.races.running == &"" else {}  # it might begin on the course
	if way.is_empty():
		_valet = null
		var from := sender(car)
		_put_back(car)
		_refund("No way through. The %s is back in its bay" % car.spec.noun(), from)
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


func _refund(text: String, from: String) -> void:
	game.profile.earn(_paid)
	game.hud.note(from, "%s. %d marks returned" % [text, _paid])


## Whose car it is, by what stands over the messages about it.
static func sender(car: Car) -> String:
	return HIRE if bay_of(car).get("hired", false) else WORKS


func _put_back(car: Car) -> void:
	var kept := bay_of(car)
	kept.merge(CarShop.describe(car), true)
	kept.out = false
	car.remove_meta(&"bay")
	if coming == car:
		coming = null
	car.get_parent().remove_child(car)
	car.queue_free()


## A race takes the streets: a car on its way to her would be on the course when the horn sounds. Back into its bay with it, and she
## has her money again.
func _make_way_for_race(meets: Callable) -> void:
	if not is_busy():
		return
	var car := _valet.get_parent() as Car
	if car.wrecked or not meets.call(car):
		return
	_valet = null
	var from := sender(car)
	_put_back(car)
	_refund("The road is closed for a race. The %s is back in its bay" % car.spec.noun(), from)


## A wreck is gone for good, unless it happened before the car ever reached her, or it has papers.
func _lose(car: Car) -> void:
	var kept := bay_of(car)
	var from := sender(car)
	car.remove_meta(&"bay")
	if coming == car:
		coming = null
	if is_instance_valid(_valet) and _valet.get_parent() == car:
		_valet.free()
		_valet = null
		car.engine_on = false
		kept.out = false
		_refund("There was a crash on the way. They will mend the %s" % car.spec.noun(), from)
	elif kept.get("papers", false):
		kept.merge(CarShop.describe(car), true)
		kept.merge({"out": false, "wreck": true, "health": 0.0}, true)
		game.hud.note(from, "Your %s is a write-off. They can build it up again for %d marks: ring them" % [car.spec.display_name, rebuild_price(kept)])
	else:
		for i in game.profile.garage.size():
			if is_same(game.profile.garage[i], kept):
				game.profile.garage.remove_at(i)
				break
		game.hud.note(from, "Your %s is a write-off" % car.spec.display_name)
	game.population.cars.append(car)  # cleared away with the traffic


# ---- finding a way ---------------------------------------------------------------------------------------------------

## Where a car could stop for her, nearest first: {road, from_a, along, at}. Both directions of a road count.
func _stops() -> Array[Dictionary]:
	var graph := game.graph
	var here := game.player.global_position
	var out := WayIn.stops(graph, here, ROAD_REACH)
	for stop in out:
		if stop.at.distance_to(here) < IN_THE_WAY:  # braking hard for her would have the next car run into the back of it
			stop.along = maxf(stop.along - STOP_SHORT, TrafficDriver.INSET + 2.0)
			stop.at = graph.lane_transform(stop.road, stop.from_a, graph.roads[stop.road].lanes - 1, stop.along).origin
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(here) < b.at.distance_squared_to(here))
	return out


## A drive to her that starts out of sight and keeps off one road if need be: {start, first, lane, along, legs, road, stop_at, stop}, or empty.
func _find_way(lengths: Vector2, moving: Car = null, avoid := -1) -> Dictionary:
	for stop in _stops().filter(func(at: Dictionary) -> bool: return at.road != avoid).slice(0, 6):
		var way := WayIn.search(game.graph, stop, lengths, _is_hidden.bind(moving), game.dispatch.is_ready, avoid)
		if not way.is_empty():
			return way
	return {}


## Solid ground, out of her sight, and no other car in the way.
func _is_hidden(at: Vector3, moving: Car) -> bool:
	if _away(at) < APART or not game.dispatch.is_ready.call(at) or game.population._in_view(at):
		return false
	for node in get_tree().get_nodes_in_group("vehicles"):
		if node != moving and (node as Node3D).global_position.distance_to(at) < 14.0:
			return false
	for tram in get_tree().get_nodes_in_group("trams"):
		if (tram as Node3D).global_position.distance_to(at) < 22.0:
			return false
	return true
