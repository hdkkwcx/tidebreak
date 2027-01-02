class_name StreetRound
extends CallOut
## A vehicle that comes to the street to work there and drives on: the shops' van and the refuse lorry. Unlike an ambulance it
## keeps to the rules of the road, and nobody is waiting for it. Rounds decides when and where.

const SLOW := 0.4
const TOO_LONG := 130.0  # seconds between two stops
const OFF_LANE := 2.2  # drawn in this far, it leaves the lane free, and nobody has to wait behind it

var valet: RoundDriver
var way := {}  # the drive it is on, see WayIn.search
var kerb := 0.0
var rounds: Rounds


func pace_on_road() -> float:
	return 0.85


func _is_wanted() -> bool:
	return true


func set_out(on: Dictionary) -> void:
	way = on
	car = Car.create(kind())
	if way.start.origin.x > PortMaren.FAR_SIDE:
		car.town = VehicleModel.TOWN
	car.transform = way.start
	add_child(car)
	car.linear_velocity = -way.start.basis.z * 7.0
	Occupant.seat(car, _person())
	_drive_along(way)


func _person() -> CharacterModel:
	return CharacterModel.create(CharacterModel.random_look(game.population.rng, role()))


func _drive_along(on: Dictionary, from_kerb := 0.0) -> void:
	way = on
	_let_wheel_go()
	valet = RoundDriver.new()
	valet.graph = game.graph
	valet.signals = game.population.signals
	valet.legs = (on.legs as Array[Dictionary]).duplicate()
	valet.stop_at = on.stop_at
	valet.kerb = kerb_at(on.road)
	valet.pace = pace_on_road()
	valet.first_road = on.first.road
	if from_kerb >= 0.0 and on.has("from_stop"):
		valet.out_from = on.along
		valet.out_kerb = from_kerb
	car.add_child(valet)
	car.handbrake = false
	valet.start(on.first.road, on.first.from_a, on.lane, on.along)


func kerb_at(road: int) -> float:
	return WayIn.to_kerb(game.graph.roads[road], game.map.info[road].half_width, car.body_size.x)


func _let_wheel_go() -> void:
	if is_instance_valid(valet):
		valet.free()
	valet = null


func _drive() -> void:
	if not is_instance_valid(valet):
		return  # taken: noticed in the next tick
	if absf(car.speed) > SLOW:
		return
	if valet.is_there():
		kerb = valet.kerb
		_let_wheel_go()
		stage = Stage.WORKING
		_clock = 0.0
		if kerb < OFF_LANE and not TrafficDriver.kept_clear.has(car):
			TrafficDriver.kept_clear.append(car)
	elif _clock > TOO_LONG:
		trouble = "could not get through"
		_leave()


func _physics_process(delta: float) -> void:
	super(delta)
	if stage == Stage.WORKING and is_instance_valid(car):
		car.throttle = 0.0
		car.brake = 0.0
		car.steer = 0.0
		car.handbrake = true
		car.indicator = 2
	elif stage == Stage.LEAVING and is_instance_valid(car):
		if not is_instance_valid(valet) or valet.is_out():
			_let_wheel_go()
			_hand_over()


## How far along its road and lane it stands, for the next drive. Empty when it is not where it should be.
func stand() -> Dictionary:
	return {"road": way.road, "from_a": way.first.from_a if way.legs.is_empty() else way.legs[-1].from_a, "along": way.stop_at}


## The work is done, or there is none to be done: out from the kerb, and then into the traffic like anybody else.
func _leave() -> void:
	TrafficDriver.kept_clear.erase(car)
	var at_stop := stage == Stage.WORKING
	stage = Stage.LEAVING
	car.indicator = 0
	if Occupant.of(car) == null:
		_let_wheel_go()
		_leave_car()
		_end()
	elif at_stop:
		var here := stand()
		var lane: int = game.graph.roads[here.road].lanes - 1
		_drive_along({"first": {"road": here.road, "from_a": here.from_a}, "legs": [] as Array[Dictionary], "lane": lane, "along": here.along, "road": here.road, "stop_at": INF, "from_stop": true}, kerb)
	else:
		_let_wheel_go()
		_hand_over()


func _hand_over() -> void:
	car.handbrake = false
	car.indicator = 0
	game.rescue.send_off(car)
	_end()


func _break_up(car_stays: bool) -> void:
	_let_wheel_go()
	super(car_stays)


func _leave_car() -> void:
	car.indicator = 0
	super()


## A race is about to use the street, or a car for Ines cannot get past: gone at once if nobody looks, or else as soon as may be.
func make_way(why := "a race", unseen := false) -> void:
	if stage == Stage.OVER:
		return
	if unseen or not game.population._in_view(car.global_position):
		_vanish()
	elif stage == Stage.DRIVING:
		trouble = why
		_leave()
	elif stage == Stage.WORKING and not _packing and _out >= hands:
		trouble = why
		_pack()


## A place behind the vehicle: metres to its right, metres back from its tail.
func behind(x: float, z: float) -> Vector3:
	return car.to_global(Vector3(x, 0.05, car.body_size.z * 0.5 + z))
