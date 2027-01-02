class_name BusService
extends Node3D
## Runs Port Maren's bus line. Every bus has its place on the ring at any time; only those near Ines are real vehicles that a driver takes
## through the traffic. The others go by the timetable. A bus turns from one into the other where she cannot see it. It keeps what
## delay it has. The service also sees to the people at the stops and inside, and carries Ines along when she rides.

const FARE := 2
const BECOMES_REAL := 320.0  # metres from her, where there is ground to drive on
const UNSEEN := 285.0  # from here on nobody notices one appear in a street
const HELD_AT := 200.0  # one that may not appear yet waits here for its chance
const FADES_AT := 340.0  # beyond this a real one goes back to being a number
const MOST_REAL := 6
const PLAN_EVERY := 0.5
const CLOSE := 60.0  # metres a bus keeps from the next while both are only numbers
const NEAR := 26.0  # as near as this the inside is solid
const SEATED := 70.0  # metres up to which one sees who sits inside
const MOST_SEATED := 12
const MORE_PEOPLE := 6  # that may get off though the streets are as full as they get
const ANIMATED := 25.0
const HEARS := 28.0  # metres at which a driver takes a shot as meant for his bus
const VIOLENT: Array[StringName] = [&"assault", &"assaulting_constable", &"killing", &"gunfire"]
const FRIGHT := 14.0  # seconds a bus stands after something has happened
const GIVES_UP := 40.0  # seconds stuck before it is taken out where nobody sees it
const STOP_KEPT := 20.0  # metres round a stop where no crew sets to work
const REST := 45.0  # seconds without a new bus after one is lost


## One bus of the timetable.
class Run:
	var seconds := 0.0  # into its round
	var along := 0.0
	var full := 0.4
	var bus: Bus  # while it is real


class Bus:
	var car: Car
	var driver: BusDriver
	var cabin: BusCabin
	var run: Run
	var full := 0.4  # how many of its places are taken
	var let_out := false
	var stuck := 0.0
	var waited := 0.0  # standing, though not at a stop
	var jumped := 0.0  # until the next passenger gets out in a fright

	func along() -> float:
		return driver.where()


class Sitter:
	var model: CharacterModel
	var bus: Bus
	var place := 0


var game: Game
var day: DayCycle
var line: BusLine
var graph: RoadGraph
var is_loaded := func(_at: Vector3) -> bool: return true  # whether there is ground to drive on
var runs: Array[Run] = []
var real: Array[Bus] = []
var ended: Array[Bus] = []  # taken, burnt out or without a driver: people still get off
var rider: Bus  # the one Ines is in
var held := false  # no bus runs while a race uses or crosses its streets

var _wait := 0.0
var _hour := -1.0
var _was_at := Vector3.INF
var _fresh := 2  # plans during which buses may appear anywhere, because she has only just arrived herself
var _resting := 0.0
var _sitters: Array[Sitter] = []
var _boarding: Array[Array] = []  # [pedestrian, bus]
var _leaving: Array[Array] = []  # [pedestrian, bus, door]
var _refresh := 0.0
var _told := 0.0  # seconds until the driver explains the fare again
var _query := PhysicsShapeQueryParameters3D.new()
var _box := BoxShape3D.new()
var _rng := RandomNumberGenerator.new()


func _init(on: Game, clock: DayCycle, way: BusLine) -> void:
	game = on
	day = clock
	line = way
	graph = on.graph
	process_physics_priority = -5  # it carries her before she takes her own step


func _ready() -> void:
	_rng.randomize()
	_box.size = Vector3(2.7, 1.4, 12.5)
	_query.shape = _box
	_query.collision_mask = 0b110
	for at in line.setbacks:
		graph.setbacks[at] = maxf(line.setbacks[at], graph.setbacks.get(at, 0.0))
	Events.noise_made.connect(_on_noise)
	Events.crime_committed.connect(_on_crime)
	game.player.entered_car.connect(_on_entered)


func _exit_tree() -> void:
	_let_go()


func _physics_process(delta: float) -> void:
	_wait -= delta
	_told -= delta
	_resting = maxf(_resting - delta, 0.0)
	if _wait <= 0.0:
		_wait = PLAN_EVERY
		_plan(PLAN_EVERY)
		_check()
	var here := game.player.global_position
	for bus in real + ended:
		_tend(bus, here, delta)
	_ride()


# --- The timetable -------------------------------------------------------------------------------------------------

func _plan(delta: float) -> void:
	var here := game.player.global_position
	if not _was_at.is_finite() or _was_at.distance_to(here) > 60.0:  # by a jump, not on the road
		_fresh = 3
	_was_at = here
	_fresh -= 1
	var slept := _hour < 0.0 or absf(wrapf(day.hour - _hour, -12.0, 12.0)) > 0.4
	_hour = day.hour
	if slept:
		for run in runs.duplicate():
			if run.bus == null or run.bus != rider and not _seen(run.bus.car.global_transform):
				_drop(run)
	for i in range(real.size() - 1, -1, -1):
		var bus := real[i]
		bus.run.along = bus.along()
		bus.run.seconds = line.seconds_at(bus.run.along)
		bus.run.full = bus.full
		bus.waited = bus.waited + delta if absf(bus.car.speed) < 0.3 and not bus.driver.stands() else 0.0
		var at := bus.car.global_position
		var away := at.distance_to(here)
		if bus != rider and (away > FADES_AT or away > UNSEEN and not is_loaded.call(at)):
			_retire(bus)
	held = _race_on()
	if held:  # they are taken off, each where she does not see it go
		for bus: Bus in real.duplicate():
			if bus != rider and not _seen(bus.car.global_transform):
				_retire(bus)
		return
	_staff(slept)
	_keep_apart()
	for run in runs:
		if run.bus:
			continue
		var pose := line.pose(run.along)
		var away := pose.origin.distance_to(here)
		if away < BECOMES_REAL and real.size() < MOST_REAL and _may_appear(run, pose, away):
			_make_real(run, pose)
		elif (away > HELD_AT or not is_loaded.call(pose.origin)) and _gap(run) > CLOSE:
			run.seconds = fposmod(run.seconds + delta * _haste(run), line.round)
			run.along = line.along(run.seconds)


## Puts as many buses on the ring as the hour asks for, and takes them off where nobody is near.
func _staff(at_once: bool) -> void:
	var wanted := BusLine.service(day.hour)
	if at_once and runs.is_empty():
		for i in wanted:
			_add(fposmod(line.round * i / wanted + day.hour * 120.0, line.round))
		return
	if runs.size() < wanted and _resting <= 0.0:
		# In the middle of the longest gap.
		var longest := 0.0
		var from := 0.0
		for run in runs:
			var gap := _gap(run)
			if gap > longest:
				longest = gap
				from = run.along
		var at := fposmod(from + longest * 0.5, line.track.length)
		if runs.is_empty() or line.pose(at).origin.distance_to(game.player.global_position) > UNSEEN:
			_add(line.seconds_at(at))
	elif runs.size() > wanted:
		for run in runs:
			if run.bus == null:
				_drop(run)
				return


func _add(seconds: float) -> void:
	var run := Run.new()
	run.seconds = seconds
	run.along = line.along(seconds)
	run.full = _crowd(day.hour)
	runs.append(run)


func _drop(run: Run) -> void:
	if run.bus:
		_retire(run.bus)
	runs.erase(run)


static func _crowd(hour: float) -> float:
	if hour > 6.5 and hour < 9.5 or hour > 15.3 and hour < 18.8:
		return randf_range(0.6, 0.95)
	return randf_range(0.2, 0.5) if hour > 6.0 and hour < 22.0 else randf_range(0.0, 0.2)


## Metres to the next bus.
func _gap(run: Run) -> float:
	var best := line.track.length
	for other in runs:
		if other != run:
			best = minf(best, fposmod(other.along - run.along, line.track.length))
	return best


func _mean_gap() -> float:
	return line.track.length / maxf(runs.size(), 1.0)


## Those that come too close to the next one dawdle, and those left behind hurry.
func _haste(run: Run) -> float:
	return clampf(remap(_gap(run) / _mean_gap(), 0.4, 1.6, 0.75, 1.25), 0.75, 1.25)


## A real one waits a little longer at a stop when it has caught up with the bus ahead.
func _keep_apart() -> void:
	for bus in real:
		if bus.driver.stands() and bus != rider:
			bus.driver.linger = clampf((0.45 - _gap(bus.run) / _mean_gap()) * 40.0, 0.0, 12.0)


## Whether a race is on that uses its streets.
func _race_on() -> bool:
	if game.races.running == &"" or game.races.line == null:
		return false
	for leg in line.legs:
		if leg.road in game.races.line.roads:
			return true
	return false


## Whether the bus she rides in has been standing behind this one for a while. A crew at work then makes way, see Rounds.
func waits_behind(other: Car) -> bool:
	return rider != null and rider in real and is_instance_valid(other) and is_behind(rider, other)


static func is_behind(bus: Bus, other: Car) -> bool:
	var local := bus.car.global_transform.affine_inverse() * other.global_position
	return bus.waited > CarDelivery.BEHIND_CREW and local.z < 0.0 and local.length() < CarDelivery.CREW_REACH


## Whether something that stands here for a while would be in the way of a bus at its stop.
func is_stop(at: Vector3) -> bool:
	return line.stops.any(func(stop: BusLine.Stop) -> bool: return stop.at.origin.distance_to(at) < STOP_KEPT)


# --- Real or not ---------------------------------------------------------------------------------------------------

## Whether she could see a bus there: some part of it is in the picture, with nothing before it.
func _seen(at: Transform3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or at.origin.distance_to(camera.global_position) > UNSEEN:
		return false
	if at.origin.distance_to(camera.global_position) < 25.0:
		return true
	var space := get_world_3d().direct_space_state
	for z: float in [-BusLine.NOSE, 0.0, BusLine.NOSE]:
		for y: float in [1.2, 2.8]:
			var spot := at * Vector3(0, y, z)
			if camera.is_position_in_frustum(spot) and space.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position, spot, 1)).is_empty():
				return true
	return false


func _may_appear(run: Run, pose: Transform3D, away: float) -> bool:
	if not is_loaded.call(pose.origin) or not graph.is_open(line.legs[line.leg_at(run.along)].road):
		return false
	for i in line.gates.size():  # not in the middle of a junction, nor right behind one
		var gate := line.gates[i]
		if fposmod(run.along - gate.enter + 9.0, line.track.length) < fposmod(gate.leave - gate.enter, line.track.length) + 16.0:
			return false
	if _fresh <= 0 and away < UNSEEN and _seen(pose) or _fresh > 0 and away < 25.0:
		return false
	_query.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0))
	return get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _make_real(run: Run, pose: Transform3D) -> void:
	var bus := Bus.new()
	bus.run = run
	bus.full = run.full
	bus.car = Car.create(&"city_bus")
	bus.car.transform = pose.translated(Vector3.UP * 0.05)
	add_child(bus.car)
	var driver := BusDriver.new()
	driver.graph = graph
	driver.signals = game.population.signals
	driver.rng.seed = _rng.randi()
	driver.pace = _rng.randf_range(0.94, 1.0)
	driver.start_on(line, run.along)
	bus.driver = driver
	bus.car.add_child(driver)
	if not driver.stands():
		bus.car.linear_velocity = -pose.basis.z * minf(line.pace_at(run.along), 8.0)
	Occupant.seat(bus.car, CharacterModel.create(CharacterModel.random_look(_rng, &"civilian")))
	bus.cabin = BusCabin.fit(bus.car)
	add_child(bus.cabin)
	bus.cabin.show_next(driver.stop.name)
	bus.cabin.show_doors(driver.doors(), false)
	driver.arrived.connect(_reached_stop.bind(bus))
	driver.left.connect(_left_stop.bind(bus))
	driver.stranded.connect(func() -> void: bus.stuck = GIVES_UP)
	bus.car.tree_exiting.connect(_swept_away.bind(bus))
	bus.car.damaged.connect(_on_damaged.bind(bus, [bus.car.health]))
	run.bus = bus
	real.append(bus)


func _retire(bus: Bus) -> void:
	bus.run.bus = null
	real.erase(bus)
	_remove(bus)


## Somebody else has taken the car away, such as a race that clears the street before its start.
func _swept_away(bus: Bus) -> void:
	if not (bus in real or bus in ended) or bus.car.get_parent() == null or not bus.car.is_queued_for_deletion():
		return
	real.erase(bus)
	ended.erase(bus)
	bus.run.bus = null
	_remove(bus)


func _remove(bus: Bus) -> void:
	if rider == bus:
		_let_go()
	_free_sitters(bus)
	if is_instance_valid(bus.cabin):
		bus.cabin.queue_free()
	if is_instance_valid(bus.car):
		bus.car.queue_free()


func _free_sitters(bus: Bus) -> void:
	for sitter in _sitters:
		if sitter.bus == bus:
			sitter.bus = null
			if is_instance_valid(sitter.model) and sitter.model.get_parent():
				sitter.model.get_parent().remove_child(sitter.model)


## Those that got stuck where nobody sees them, that are wrecked, or whose driver is gone.
func _check() -> void:
	for bus: Bus in real.duplicate():
		var car := bus.car
		if car.wrecked or car.driver != null or Occupant.of(car) == null or not is_instance_valid(bus.driver) or car.global_basis.y.y < 0.5 or car.flooded > 0.0:
			_end(bus)
			continue
		var waits := bus.driver.blocked_for > GIVES_UP or not graph.is_open(bus.driver.next_road)
		bus.stuck = maxf(bus.stuck + PLAN_EVERY if waits else bus.stuck - PLAN_EVERY, 0.0)
		if bus.driver.blocked_for > 25.0:
			_tow(bus.driver.blocked_by)
		if bus.stuck >= 6.0 and bus != rider and not _seen(car.global_transform):
			_retire(bus)


## Cars nobody drives and nobody watches do not stand in its way for ever.
func _tow(what: Variant) -> void:  # untyped, as it may be gone by now
	if is_instance_valid(what) and what is Car and what in game.population.cars and (what as Car).driver == null:
		game.population._on_stranded(what)
	elif is_instance_valid(what) and what is Trailer:
		game.population.tow_trailer(what as Trailer)


## It is out of service for good, whatever the reason. The passengers get off as soon as it stands, and then it is a car like any other.
func _end(bus: Bus) -> void:
	real.erase(bus)
	runs.erase(bus.run)
	_resting = REST
	if is_instance_valid(bus.driver) and not bus.driver.is_queued_for_deletion():
		bus.driver.free()
	bus.driver = null
	var car := bus.car
	car.indicator = 0
	if car.driver == null:
		car.throttle = 0.0
		car.brake = 0.0
		car.handbrake = true
		car.engine_on = false
	car.reparent(game.population)
	game.population.cars.append(car)
	bus.cabin.show_out_of_service()
	_boarding = _boarding.filter(func(pair: Array) -> bool: return pair[1] != bus)
	ended.append(bus)


func _on_entered(car: Car) -> void:
	for bus: Bus in real.duplicate():
		if bus.car == car:
			_end(bus)


# --- Alarm ---------------------------------------------------------------------------------------------------------

func _on_noise(at: Vector3, radius: float, _source: Node) -> void:
	for bus in real:
		var away := bus.car.global_position.distance_to(at)
		if away < minf(radius, HEARS):
			_frighten(bus)


## A blow makes no noise that carries, but those in the bus have seen it.
func _on_crime(kind: StringName, at: Vector3, _severity: float) -> void:
	if kind in VIOLENT:
		_on_noise(at, NEAR * 0.5, null)


func _on_damaged(health: float, bus: Bus, was: Array) -> void:
	var lost: float = was[0] - health
	was[0] = health
	if lost > 120.0 and bus in real:
		_frighten(bus)


func _frighten(bus: Bus) -> void:
	if bus.driver.alarm <= 0.0:
		bus.jumped = 0.5
	bus.driver.alarm = FRIGHT


## One after another they get out and run.
func _bail_out(bus: Bus, delta: float) -> void:
	bus.jumped -= delta
	if bus.jumped > 0.0 or bus.full <= 0.0:
		return
	bus.jumped = _rng.randf_range(0.35, 0.7)
	bus.full = maxf(bus.full - 1.0 / MOST_SEATED, 0.0)
	if bus.full < 0.04:
		bus.full = 0.0
	if bus.car.global_position.distance_to(game.player.global_position) < 90.0:
		var person := _step_off(bus, _rng.randi_range(0, 1))
		if person:
			person.flee(bus.car.global_position)


# --- One bus, each tick --------------------------------------------------------------------------------------------

func _tend(bus: Bus, here: Vector3, delta: float) -> void:
	if not is_instance_valid(bus.car) or bus.car.is_queued_for_deletion():
		return
	var cabin := bus.cabin
	var away := bus.car.global_position.distance_to(here)
	var by := cabin.follow()
	if bus == rider:
		game.player.carry(by)
	var working := bus.driver != null
	var open := bus.driver.doors() if working else 1.0 if absf(bus.car.speed) < 1.5 and (bus.full > 0.0 or bus == rider) and not bus.car.wrecked else 0.0
	if not working:
		if open > 0.0:
			_bail_out(bus, delta)
		elif bus.car.wrecked or bus.full <= 0.0 and bus != rider:
			_finish(bus)
			return
	elif bus.driver.alarm > 0.0:
		if open >= 1.0:
			_bail_out(bus, delta)
		if game.heat.level > 0 and (bus == rider or away < HEARS):
			bus.driver.alarm = maxf(bus.driver.alarm, 4.0)
	elif bus == rider and game.heat.level > 0:
		_frighten(bus)
	var near := away < NEAR and (open > 0.0 or bus == rider)
	if near != cabin.solid:
		cabin.be_solid(near)
		_let_her_in(bus, near)
	var barred := bus != rider and game.profile.money < FARE and working
	cabin.show_doors(open, barred)
	if working and near:
		var stands_there := cabin.in_door(here)
		if stands_there and not barred:
			bus.driver.held_open = true
		elif stands_there and barred and open >= 1.0 and _told <= 0.0:
			_told = 20.0
			game.hud.note(BusLine.NAME, "Fare: %d marks. No money, no ride." % FARE)


## While she may step in, the body of the car does not touch her: the cabin does.
func _let_her_in(bus: Bus, on: bool) -> void:
	var player := game.player
	if on:
		bus.car.add_collision_exception_with(player)
		player.add_collision_exception_with(bus.car)
		player.collision_mask |= BusCabin.LAYER
	else:
		bus.car.remove_collision_exception_with(player)
		player.remove_collision_exception_with(bus.car)
		if not (real + ended).any(func(other: Bus) -> bool: return other.cabin.solid):
			player.collision_mask &= ~BusCabin.LAYER


## Everybody is out of a bus that is no longer in service.
func _finish(bus: Bus) -> void:
	ended.erase(bus)
	if rider == bus:
		_put_out(bus)
	if bus.cabin.solid:
		_let_her_in(bus, false)
	_free_sitters(bus)
	bus.cabin.show_doors(0.0, false)
	bus.cabin.strip()
	bus.cabin.queue_free()


# --- Ines aboard ---------------------------------------------------------------------------------------------------

func _ride() -> void:
	var player := game.player
	if rider == null:
		if player.car or player.health.dead or player.aboard:
			return
		for bus in real:
			if bus.cabin.solid and bus.cabin.holds(player.global_position):
				_take_aboard(bus)
				return
	elif player.car or not _still_in():
		_let_go()


func _take_aboard(bus: Bus) -> void:
	rider = bus
	var player := game.player
	player.aboard = bus.car
	player.platform_floor_layers = 0  # it is this service that moves her, not the floor
	player.platform_wall_layers = 0
	player.rig.cabin = bus.car
	player.rig.cabin_room = BusCabin.VIEW
	Rain.in_cabin = true
	game.profile.spend(FARE)
	game.hud.note(BusLine.NAME, "Fare: %d marks" % FARE)


func _let_go() -> void:
	rider = null
	Rain.in_cabin = false
	if is_instance_valid(game) and is_instance_valid(game.player):
		game.player.aboard = null
		game.player.platform_floor_layers = 0xFFFFFFFF
		game.player.rig.cabin = null
		game.player.rig.cabin_room = CameraRig.CABIN


## She may walk about in it as she likes, but while the doors are shut she cannot fall out, whatever happens.
func _still_in() -> bool:
	var player := game.player
	var cabin := rider.cabin
	if cabin.holds(player.global_position):
		return true
	var open := rider.driver == null or rider.driver.doors() > 0.0
	if open or player.global_position.distance_to(rider.car.global_position) > 9.0:
		return false  # got off, or was taken somewhere else
	var p := cabin.global_transform.affine_inverse() * player.global_position
	player.global_position = cabin.global_transform * Vector3(clampf(p.x, -0.3, 0.6), clampf(p.y, BusCabin.FLOOR + 0.01, 0.8), clampf(p.z, -2.9, 3.6))
	return true


## Out on the pavement, when there is no staying inside.
func _put_out(bus: Bus) -> void:
	var player := game.player
	_let_go()
	if player.car == null and not player.health.dead:
		var out := bus.cabin.global_transform * Vector3(2.0, 0.4, BusCabin.DOORWAYS[1])
		player.place(Transform3D(Basis(Vector3.UP, player.global_rotation.y), out))


## The free seat she stands by, or -1.
func seat_offered() -> int:
	var player := game.player
	if rider == null or player.is_seated() or player.health.dead:
		return -1
	var at := rider.cabin.global_transform.affine_inverse() * player.global_position
	var best := -1
	var least := 1.0
	for i in BusCabin.SEATS.size():
		var gap := Vector2(at.x, at.z).distance_to(BusCabin.SEATS[i])
		if gap < least and not _sitters.any(func(sitter: Sitter) -> bool: return sitter.bus == rider and sitter.place == i):
			least = gap
			best = i
	return best


func sit_down() -> void:
	var seat := seat_offered()
	if seat >= 0:
		game.player.take_seat(rider.cabin.global_transform * rider.cabin.seat_at(seat))


# --- At the stops --------------------------------------------------------------------------------------------------

func _reached_stop(bus: Bus) -> void:
	bus.let_out = false
	var away := bus.car.global_position.distance_to(game.player.global_position)
	if away > SEATED:  # else it is only those who are seen to get on and off
		bus.full = clampf(bus.full + _rng.randf_range(-0.25, 0.25), 0.0, _crowd(day.hour) + 0.1)
	if away > 90.0:
		return
	var going := _rng.randi_range(1, 4)
	for person in game.population.people:
		if going <= 0:
			break
		if is_instance_valid(person) and person.pose != &"" and person.mood != Pedestrian.Mood.DOWN and person.global_position.distance_to(bus.driver.stop.at.origin) < 13.0 \
				and line.near_stop(person.global_position):
			going -= 1
			_boarding.append([person, bus])


## The doors have shut and it sets off.
func _left_stop(bus: Bus) -> void:
	for person: Variant in game.population.people.duplicate():
		if is_instance_valid(person) and bus.cabin.holds(person.global_position):
			_swallow(person)
	for pair in _boarding:
		if pair[1] == bus and is_instance_valid(pair[0]) and (pair[0] as Pedestrian)._door.is_finite():
			(pair[0] as Pedestrian)._door = Vector3.INF  # missed it
			(pair[0] as Pedestrian).pose = &"Stand"
	_boarding = _boarding.filter(func(pair: Array) -> bool: return pair[1] != bus)
	bus.cabin.show_next(bus.driver.stop.name)
	if bus == rider:
		game.hud.note("Next stop", bus.driver.stop.name)


## Someone who is inside becomes one of the passengers, who are only there to be seen.
func _swallow(person: Pedestrian) -> void:
	game.population.people.erase(person)
	person.queue_free()


## Someone comes out of a door and walks on along the pavement. Null if enough people are about.
func _step_off(bus: Bus, which: int) -> Pedestrian:
	var town := game.population
	var before := town.people.size()
	if not town.step_off(bus.cabin.by_door(which, 0.6), MORE_PEOPLE) or town.people.size() == before:
		return null
	var person := town.people[-1]
	person.collision_mask |= BusCabin.LAYER
	town.send_in(person, bus.cabin.by_door(which, 3.0))
	_leaving.append([person, bus, which])
	return person


## Those who got off go their own way once they are clear of the door.
func _see_off() -> void:
	for i in range(_leaving.size() - 1, -1, -1):
		if not is_instance_valid(_leaving[i][0]):
			_leaving.remove_at(i)
			continue
		var person := _leaving[i][0] as Pedestrian
		var bus: Bus = _leaving[i][1]
		if is_instance_valid(bus.cabin) and bus.cabin.holds(person.global_position) or is_instance_valid(bus.cabin) and bus.cabin.in_door(person.global_position):
			continue
		person._door = Vector3.INF
		person.collision_mask &= ~BusCabin.LAYER
		_leaving.remove_at(i)


## Those who wait walk to the door once it is open, and a few passengers get off.
func _board() -> void:
	for i in range(_boarding.size() - 1, -1, -1):
		var person: Variant = _boarding[i][0]
		var bus: Bus = _boarding[i][1]
		if not is_instance_valid(person) or not bus in real:
			_boarding.remove_at(i)
			continue
		var who := person as Pedestrian
		if who.mood == Pedestrian.Mood.FLEE or bus.driver.alarm > 0.0:
			who._door = Vector3.INF
			_boarding.remove_at(i)
			continue
		var p := bus.cabin.global_transform.affine_inverse() * who.global_position
		var which := 0 if p.z < -1.9 else 1
		if who.pose != &"":
			if bus.driver.doing == BusDriver.Doing.OPEN and bus.driver.clock > 1.2:
				who.collision_mask |= BusCabin.LAYER  # up the step
				# First to a place before the door: from the side they would walk into the wall.
				game.population.send_in(who, bus.cabin.by_door(which, 2.0 if absf(p.z - BusCabin.DOORWAYS[which]) > 0.35 else 0.3))
		elif p.x < 0.85 and p.x > -1.2:
			_boarding.remove_at(i)
			_swallow(who)
			bus.full = minf(bus.full + 1.0 / MOST_SEATED, 1.0)
		elif absf(p.z - BusCabin.DOORWAYS[which]) < 0.35 or Vector2(p.x - 2.0, p.z - BusCabin.DOORWAYS[which]).length() < 0.8:
			who._door = bus.cabin.by_door(which, 0.3)
	for bus in real:
		if bus.driver.doing != BusDriver.Doing.OPEN and bus.driver.doing != BusDriver.Doing.CLOSING:
			continue
		bus.driver.held_open = false
		if bus.car.global_position.distance_to(game.player.global_position) > 100.0:
			continue
		for person in game.population.people:
			if is_instance_valid(person) and person._door.is_finite() and person.global_position.distance_squared_to(bus.car.global_position) < 60.0 and bus.cabin.in_door(person.global_position):
				bus.driver.held_open = true
		if bus.driver.doing == BusDriver.Doing.OPEN and bus.driver.clock > 0.4 and not bus.let_out and bus.driver.alarm <= 0.0:
			bus.let_out = true
			for which in 2:
				if bus.full > 0.1 and _rng.randf() < bus.full and _step_off(bus, which):
					bus.full = maxf(bus.full - 1.0 / MOST_SEATED, 0.0)


# --- Passengers and lamps ------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_refresh -= delta
	if _refresh > 0.0:
		return
	_refresh = 0.12
	for bus in real:
		bus.cabin.light(day.night > 0.3)
	_see_off()
	_board()
	_seat(game.player.global_position)


## One change at a time: a passenger is made, or moves to the bus that needs one most.
func _seat(here: Vector3) -> void:
	_sitters = _sitters.filter(func(sitter: Sitter) -> bool: return is_instance_valid(sitter.model))
	var near: Array[Bus] = []
	for bus in real + ended:
		if is_instance_valid(bus.car) and bus.car.global_position.distance_squared_to(here) < SEATED * SEATED:
			near.append(bus)
	near.sort_custom(func(a: Bus, b: Bus) -> bool: return a.car.global_position.distance_squared_to(here) < b.car.global_position.distance_squared_to(here))
	var left := MOST_SEATED
	var idle: Array[Sitter] = []
	for sitter in _sitters:
		if sitter.bus and not sitter.bus in near:
			sitter.model.get_parent().remove_child(sitter.model)
			sitter.bus = null
		if sitter.bus == null:
			idle.append(sitter)
		else:
			TramService._animate(sitter.model, sitter.bus.car.global_position.distance_to(here) < ANIMATED)
	for bus in near:
		var wanted := mini(ceili(bus.full * MOST_SEATED), left if bus == near[0] else mini(left, 4))
		var mine := _sitters.filter(func(sitter: Sitter) -> bool: return sitter.bus == bus)
		left -= wanted
		if mine.size() < wanted and bus.driver:
			var sitter: Sitter = idle.pop_back() if not idle.is_empty() else null
			if sitter == null and _sitters.size() < MOST_SEATED:
				sitter = Sitter.new()
				sitter.model = CharacterModel.create(CharacterModel.random_look(_rng, &"civilian"))
				_sitters.append(sitter)
			if sitter:
				_sit(sitter, bus, mine)
			return
		if mine.size() > wanted and (bus.driver == null or bus.driver.stands()):
			var gone := mine[-1] as Sitter
			gone.bus = null
			gone.model.get_parent().remove_child(gone.model)
			return


func _sit(sitter: Sitter, bus: Bus, others: Array) -> void:
	var taken := others.map(func(other: Sitter) -> int: return other.place)
	if bus == rider:  # nobody sits down on her
		var her := bus.cabin.global_transform.affine_inverse() * game.player.global_position
		for i in BusCabin.SEATS.size():
			if BusCabin.SEATS[i].distance_to(Vector2(her.x, her.z)) < 0.6:
				taken.append(i)
	var places := BusCabin.SEATS.size() + BusCabin.STANDING.size()
	for i in places:
		var k := (i * 7 + bus.car.get_index() * 3) % places
		if k in taken:
			continue
		var model := sitter.model
		if model.get_parent():
			model.get_parent().remove_child(model)
		bus.car.add_child(model)
		var stands := k >= BusCabin.SEATS.size()
		if stands:
			var row := BusCabin.STANDING[k - BusCabin.SEATS.size()]
			model.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(row[2])), Vector3(row[0], BusCabin.FLOOR, row[1]))
			model.play(row[3], 0.0)
		else:
			model.transform = bus.cabin.seat_at(k)
			model.play(&"Sitting_Talking" if k % 5 == 0 else &"Sitting_Idle", 0.0)
		model.aboard = true
		model.reset_physics_interpolation()
		model.visible = true
		sitter.place = k
		sitter.bus = bus
		return


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for sitter in _sitters:
			if is_instance_valid(sitter.model) and sitter.model.get_parent() == null:
				sitter.model.free()
