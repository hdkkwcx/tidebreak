class_name Quarry
extends Node
## A car chase inside a mission: the man who runs, his car, a car for Ines to follow in, and when he counts as lost.

signal caught
signal lost

const LOST_AT := 280.0  # metres ahead
const LOST_FOR := 9.0  # seconds at that distance
const STURDY := 1.8  # Lind's car is built for shunting others
const PATIENCE := 14.0  # he drives off after this long, whether or not she has found a car
const AHEAD: Array[float] = [34.0, 42.0, 28.0, 50.0]  # where he waits along the road, first choice first
const BESIDE: Array[float] = [7.0, -7.0, 13.0, -13.0, 19.0]

var game: Game
var type := &"coupe"
var car: Car
var loan: Car  # left for her to use
var driver := GetawayDriver.new()

var _waited := 0.0
var _far := 0.0
var _pace_held := Vector3.ZERO  # his speed when the ground ran out
var _rng := RandomNumberGenerator.new()


## Sets the scene on the road nearest to her.
func _ready() -> void:
	_rng.randomize()
	var graph := game.graph
	var here := graph.nearest_road(game.player.global_position)
	var road := graph.roads[here.road]
	# He faces the longer way out, so that the chase does not begin in a junction.
	var from_a: bool = here.along < road.length * 0.5
	var along: float = here.along if from_a else road.length - here.along
	car = _park(type, here.road, from_a, along, AHEAD)
	loan = _park(&"saloon", here.road, from_a, along, BESIDE)
	loan.health *= STURDY
	loan.indicator = 2  # so she can tell which one is meant
	Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(_rng, &"office")))
	driver.graph = graph
	driver.chaser = game.player
	driver.rng.seed = _rng.randi()
	driver.stopped.connect(_on_stopped)
	car.add_child(driver)


func _park(kind: StringName, road: int, from_a: bool, along: float, choices: Array[float]) -> Car:
	var length := game.graph.roads[road].length
	var lane := game.graph.roads[road].lanes - 1
	var spot := Transform3D.IDENTITY
	var space := game.get_world_3d().direct_space_state
	var room := BoxShape3D.new()
	room.size = Vector3(2.0, 1.0, 5.2)
	for step in choices:
		spot = game.graph.lane_transform(road, from_a, lane, clampf(along + step, 9.0, length - 9.0))
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = room
		query.transform = spot.translated(Vector3.UP * 0.9)
		query.collision_mask = 0b1101
		if space.intersect_shape(query, 1).is_empty():
			break
	var made := Car.create(kind)
	made.handbrake = true
	made.transform = spot.translated(Vector3.UP * 0.35)
	game.add_child(made)
	return made


func _physics_process(delta: float) -> void:
	if not is_instance_valid(car) or driver.has_stopped():
		return
	if not driver.off:
		_waited += delta
		if game.player.car != null or _waited > PATIENCE:
			driver.set_off()
			loan.indicator = 0
		return
	_keep_on_ground()
	_far = _far + delta if driver.lead() > LOST_AT or car.freeze else 0.0
	if _far > LOST_FOR:
		_far = -INF
		lost.emit()


## The city is only solid around her. Where it is not, he waits out of sight instead of falling through it.
func _keep_on_ground() -> void:
	var ready: Callable = game.dispatch.is_ready
	var ahead := car.global_position + (_pace_held if car.freeze else car.linear_velocity)
	var solid: bool = ready.call(car.global_position) and ready.call(ahead)
	if solid == not car.freeze:
		return
	if solid:
		car.freeze = false
		car.linear_velocity = _pace_held
	else:
		_pace_held = car.linear_velocity
		car.freeze = true


func _on_stopped() -> void:
	var man := Occupant.remove(car)
	if man:
		game.population.turn_out(car, man)
	caught.emit()


## The chase is over. Its cars join the traffic's, which are cleared away once she has left them behind; after a failure
## the ones she is not sitting in go at once, since the next try brings new ones.
func clear(at_once: bool) -> void:
	for used: Car in [car, loan]:
		if not is_instance_valid(used):
			continue
		if at_once and used.driver != game.player:
			used.queue_free()
		else:
			game.population.cars.append(used)
	queue_free()
