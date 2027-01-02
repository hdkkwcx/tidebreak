class_name CallOut
extends Node3D
## One drive of an ambulance or a fire engine: out of sight to the spot, the crew's work there, and away again into the traffic.
## Subclasses say what the crew does, as lists of steps that `_run` works through.
##
## A step is a dictionary. All of these are optional: `reach` (Callable -> Array of places, tried in turn: walk there first), `wide` (room
## the walk needs), `close`, `pace`, `pushes`, `clip`, `face` (Callable -> Vector3), `seconds`, `each` (Callable, gets the share
## done), `until` (Callable -> bool: goes on until it says true), `start` and `finish` (Callables), `otherwise` (Callable -> Array: all
## that is left to do instead, if there is no way to any of the places).

enum Stage { DRIVING, WORKING, LEAVING, OVER }

const GIVE_UP := 90.0  # seconds on the way
const NEAR_ENOUGH := 38.0  # a jammed vehicle this close is left standing and the crew walk
const GONE_OFF := 270.0  # metres she can be from the spot before nobody sees the rest of it
const HELD_UP := 5.0  # seconds someone stands in front of something before they look for another way
const LONGEST := 120.0  # seconds of work before the crew packs up
const CHOOSY := 4.0  # seconds they look for a side to get out on that leads somewhere, before they take any
const MATE := "Mate"

var rescue: Rescue
var game: Game
var target: Node3D
var car: Car
var stage := Stage.DRIVING
var crew: Array[CrewMember] = []
var driver: ServiceDriver

var hands := 2  # of the crew; a van comes with its driver alone
var trouble := ""  # why it did not go to plan, for tests and probes
var _steps: Dictionary[CrewMember, Array] = {}
var _clock := 0.0
var _packing := false  # on the way back into the vehicle, whatever was done
var _out := 0  # how many of the crew have got out


## What it needs from the subclass.
func kind() -> StringName:
	return &""


func role() -> StringName:
	return &""


func siren_pitch() -> float:
	return 1.0


## Whether there is still something to come for.
func _is_wanted() -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion()


## Whether to stop in the middle of the work, because there is nothing left to do.
func _is_over() -> bool:
	return not _is_wanted()


## Hands out the work once both are on the street.
func _begin_work() -> void:
	pass


## Steps that bring everything back, from whatever point the work has reached.
func _pack_up() -> void:
	pass


## Leaves or takes along what the crew had out. `taken`: the vehicle has gone with somebody else.
func _drop(_taken: bool) -> void:
	pass


## Puts the vehicle on the road where the way begins.
func set_out(way: Dictionary) -> void:
	car = Car.create(kind())
	if way.start.origin.x > PortMaren.FAR_SIDE:
		car.town = VehicleModel.TOWN
	car.transform = way.start
	add_child(car)
	car.linear_velocity = -way.start.basis.z * 9.0
	for i in hands:
		var person := CharacterModel.create(CharacterModel.random_look(game.population.rng, role()))
		if i == 0:
			Occupant.seat(car, person)
		else:
			_seat_mate(person)
	driver = ServiceDriver.new()
	driver.pitch = siren_pitch()
	driver.lay(game.graph, way, _room_at_kerb(way))
	car.add_child(driver)
	target.set_meta(Population.AWAITED, true)


func _exit_tree() -> void:
	if stage != Stage.OVER:  # it may still be on its way round something
		TrafficDriver.kept_clear.erase(car)


func _room_at_kerb(way: Dictionary) -> float:
	if game.map == null:
		return 0.0
	var road := game.graph.roads[way.road]
	var kerb := WayIn.to_kerb(road, game.map.info[way.road].half_width, car.body_size.x)
	var spot := game.graph.lane_transform(way.road, way.first.from_a if way.legs.is_empty() else way.legs[-1].from_a, road.lanes - 1, way.stop_at)
	spot.origin += spot.basis.x * kerb
	return kerb if WayIn.is_free(car, spot, car.body_size.z + 1.0, car.body_size.z + 9.0) else 0.0


func _seat_mate(person: CharacterModel) -> void:
	seat_mate(car, person)


static func seat_mate(car: Car, person: CharacterModel) -> void:
	person.name = MATE
	car.add_child(person)
	var seat := car.global_transform.affine_inverse() * car.seat_transform()
	seat.origin.x = -seat.origin.x
	person.transform = seat
	person.play(&"Sitting_Idle", 0.0)


func _physics_process(delta: float) -> void:
	if stage == Stage.OVER:
		return
	_clock += delta
	if not is_instance_valid(car) or car.wrecked:
		_break_up(is_instance_valid(car))
	elif car.driver != null:
		_break_up(false)
	elif crew.any(func(who: CrewMember) -> bool: return not is_instance_valid(who) or not who.on_duty or who.mood == Pedestrian.Mood.DOWN):
		_break_up(true)
	elif game.player.global_position.distance_to(car.global_position) > GONE_OFF and not game.population._in_view(car.global_position):
		_vanish()
	elif stage == Stage.DRIVING:
		_drive()
	elif stage == Stage.WORKING:
		_work(delta)


func _drive() -> void:
	if not _is_wanted():
		_leave()
		return
	var near := car.global_position.distance_to(_spot()) < NEAR_ENOUGH
	if driver.arrived or near and (driver.is_jammed() or _clock > GIVE_UP) and absf(car.speed) < 0.5:
		driver.arrived = true
		driver.quiet()
		if not _is_quiet() or not is_instance_valid(driver):
			return
		stage = Stage.WORKING
		_clock = 0.0
		if not TrafficDriver.kept_clear.has(car):
			TrafficDriver.kept_clear.append(car)
	elif driver.is_jammed() or _clock > GIVE_UP:
		trouble = "could not get through"
		_leave()


## Where the work is.
func _spot() -> Vector3:
	return target.global_position


## No shots near the spot for a while.
func _is_quiet() -> bool:
	return not rescue.is_hot(car.global_position)


func _work(delta: float) -> void:
	var quiet := _is_quiet()
	if _out < hands:
		if quiet and _step_out():
			_out += 1
			if _out == hands:
				_begin_work()
		elif quiet and _clock > 20.0:
			trouble = "no room to get out"
			_packing = true
			_out = hands  # boxed in: nobody gets out at all
			for who in crew:
				_steps[who] = _way_in(who)
		return
	if (_clock > LONGEST or _is_over()) and not _packing:
		trouble = "took too long" if _clock > LONGEST else "nothing left to come for"
		_pack()
	for who: CrewMember in crew.duplicate():
		who.ducks = not quiet
		if quiet:
			_run(who, delta)
	if crew.is_empty():
		_leave()


func _pack() -> void:
	_packing = true
	_clock = 0.0
	for who in crew:
		who.way.clear()
		who.pushes = false
	_pack_up()


# ---- steps ----------------------------------------------------------------------------------------------------------------

func _run(who: CrewMember, delta: float) -> void:
	var list: Array = _steps.get(who, [])
	if list.is_empty():
		return
	var step: Dictionary = list[0]
	if not step.has("begun"):
		step.begun = true
		step.clock = 0.0
		who.pushes = step.get("pushes", false)
		who.pace = step.get("pace", CrewMember.PACE)
		if step.has("start"):
			step.start.call()
		if step.has("reach"):
			step.places = step.reach.call()
			_look_for_way(who, step)
	if step.has("search"):
		var search: FootWay = step.search
		if not search.done:
			if search.advance():
				if search.points.is_empty():
					step.places.remove_at(0)
					if step.places.is_empty():
						_blocked(who, step)
					else:
						_look_for_way(who, step)
				else:
					who.way = search.points
			return
		if not who.is_there():
			if who.stood > HELD_UP:
				who.stood = 0.0
				who.way.clear()
				step.again = step.get("again", 0) + 1
				if step.again > 3:
					_blocked(who, step)
				else:
					_look_for_way(who, step)
			elif step.has("on_way"):
				step.on_way.call()
			return
		if step.has("on_way"):
			step.on_way.call()
	who.doing = step.get("clip", &"Stand")
	who.facing = step.face.call() if step.has("face") else Vector3.INF
	step.clock += delta
	var seconds: float = step.get("seconds", 0.0)
	if step.has("each"):
		step.each.call(clampf(step.clock / maxf(seconds, 0.01), 0.0, 1.0))
	if step.clock >= seconds and (not step.has("until") or step.until.call()):
		if list.size() > 0 and is_same(list[0], step):
			list.pop_front()
		if step.has("finish"):
			step.finish.call()


func _look_for_way(who: CrewMember, step: Dictionary) -> void:
	step.search = FootWay.between(get_world_3d().direct_space_state, who.global_position, step.places[0], step.get("wide", 0.34), step.get("close", 0.35))


## There is no way to where they were sent.
func _blocked(who: CrewMember, step: Dictionary) -> void:
	if step.has("otherwise"):
		_steps[who] = step.otherwise.call()
	elif not _packing:
		trouble = "crew %d cannot get from %s to %s" % [crew.find(who), who.global_position.snappedf(0.1), step.reach.call()]
		_pack()
	elif step.has("boards"):  # they get in all the same, unless that would be seen to be a trick
		if who.global_position.distance_to(car.global_position) < 6.0 or not game.population._in_view(who.global_position):
			_board(who)
		else:
			_let_go(who, false)
	else:
		(_steps[who] as Array).erase(step)


## The last steps of anybody: to their door and in.
func _way_in(who: CrewMember) -> Array:
	var side := -1.0 if crew.find(who) == 0 else 1.0
	return [{"boards": true, "reach": func() -> Array: return [_beside(side), _beside(-side), car.to_global(Vector3(0.0, 0.0, car.body_size.z * 0.5 + 1.0))], "close": 0.5,
		"face": func() -> Vector3: return car.to_global(Vector3(0.0, 0.5, car.spec.seat.z)), "seconds": 0.4, "finish": func() -> void: _board(who)}]


## On the street next to a front door.
func _beside(side: float) -> Vector3:
	return car.to_global(Vector3(side * (car.body_size.x * 0.5 + 0.62), 0.05, car.spec.seat.z + 0.1))


func _step_out() -> bool:
	var first := _out < hands - 1
	var side := 1.0 if first else -1.0  # the one beside the driver gets out on the pavement
	for to: float in [side, -side]:
		var at := _beside(to)
		if crew.any(func(who: CrewMember) -> bool: return who.global_position.distance_to(at) < 0.6):
			at += car.global_basis.z * 0.9  # both on one side: not into each other
		if not _has_room(at) or _clock < CHOOSY and not _leads_on(at):
			continue
		var model := (car.get_node_or_null(MATE) as CharacterModel) if first else Occupant.remove(car)
		if first:
			car.remove_child(model)
		var who := CrewMember.new()
		who.rng.seed = game.population.rng.randi()
		who.model = model
		who.ride = car
		model.transform = Transform3D.IDENTITY
		who.position = at + Vector3.UP * 0.15
		who.rotation.y = car.global_rotation.y - to * PI * 0.5
		add_child(who)
		who.reset_physics_interpolation()
		if first:
			crew.append(who)
		else:
			crew.insert(0, who)  # the driver is the first of the crew
		_swing_door(car, to)
		return true
	return false


## Whether one gets from there to the back of the vehicle, where the work begins. Between it and a parked car there may be room to stand and
## no way out.
func _leads_on(at: Vector3) -> bool:
	var ground := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 0.9, 1))
	var way := FootWay.between(get_world_3d().direct_space_state, ground.position, car.to_global(Vector3(0.0, 0.05, car.body_size.z * 0.5 + 1.2)), 0.34, 1.0)
	return not way.advance(400) or not way.points.is_empty()


## Ground to stand on, nothing solid there, and no car about to come by.
func _has_room(at: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 0.9, 1))
	if ground.is_empty():
		return false
	var room := CapsuleShape3D.new()
	room.radius = 0.42  # what `FootWay` needs and a little over, as the vehicle may still creep: where they can only just stand they cannot walk away
	room.height = 1.3
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = FootWay.SOLID
	query.transform.origin = ground.position + Vector3.UP * 0.95
	if not space.intersect_shape(query, 1).is_empty():
		return false
	for node in get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		if other == car or other.linear_velocity.length() < 1.5:
			continue
		var offset := at - other.global_position
		var heading := other.linear_velocity.normalized()
		var along := offset.dot(heading)
		if along > -3.0 and along < 4.0 + other.linear_velocity.length() * 3.0 and (offset - heading * along).length() < 2.0:
			return false
	return true


## Opens a front door and shuts it again. Static, because the call may be over before the door is.
static func _swing_door(car: Car, side: float) -> void:
	GameAudio.door(car, true)
	var model := car.model
	var swing := car.create_tween()
	swing.tween_method(func(open: float) -> void: model.open_door(int(side), open), 0.0, 0.9, 0.35)
	swing.tween_interval(0.8)
	swing.tween_method(func(open: float) -> void: model.open_door(int(side), open), 0.9, 0.0, 0.4)
	swing.tween_callback(func() -> void: GameAudio.door(car, false))


func _board(who: CrewMember) -> void:
	var drives := crew.find(who) == 0 and (crew.size() == hands or car.get_node_or_null(MATE) != null)
	crew.erase(who)
	_steps.erase(who)
	var model := who.model
	who.remove_child(model)
	who.queue_free()
	if drives or Occupant.of(car) == null and car.get_node_or_null(MATE) != null:
		Occupant.seat(car, model)
	else:
		_seat_mate(model)
	_swing_door(car, -1.0 if drives else 1.0)


# ---- the end --------------------------------------------------------------------------------------------------------------

## Back into the traffic, without siren. Population looks after the vehicle from here on.
func _leave() -> void:
	stage = Stage.LEAVING
	_forget_target()
	TrafficDriver.kept_clear.erase(car)
	if is_instance_valid(driver):
		driver.free()
	car.handbrake = false
	car.indicator = 0
	if Occupant.of(car) == null:  # nobody is left to drive
		_leave_car()
	else:
		rescue.send_off(car)
	_end()


## Something has gone wrong: whoever is still on their feet runs, and what stands about stays until nobody looks.
func _break_up(car_stays: bool) -> void:
	_forget_target()
	_drop(not car_stays)
	for who: CrewMember in crew.duplicate():
		if is_instance_valid(who):
			_let_go(who, true)
	if is_instance_valid(car):
		TrafficDriver.kept_clear.erase(car)
		if is_instance_valid(driver):
			driver.free()
		var mate := car.get_node_or_null(MATE) as CharacterModel
		if mate and not car.wrecked:
			car.remove_child(mate)
			mate.aboard = false
			game.population.turn_out(car, mate)
		if car.driver == null and not car.wrecked:
			var at_wheel := Occupant.remove(car)
			if at_wheel:
				game.population.turn_out(car, at_wheel)
		if car.driver == null:
			_leave_car()
		else:
			car.reparent(rescue)
	_end()


func _leave_car() -> void:
	car.engine_on = false
	car.beacons = false
	car.throttle = 0.0
	car.brake = 0.0
	car.steer = 0.0
	car.handbrake = true
	car.reparent(rescue)
	game.population.cars.append(car)


## One of the crew becomes an ordinary passer-by.
func _let_go(who: CrewMember, frightened: bool) -> void:
	crew.erase(who)
	_steps.erase(who)
	who.ducks = false
	who.pushes = false
	who.way.clear()
	who.reparent(game.population)
	game.population.take_in(who)
	if who.mood == Pedestrian.Mood.DOWN:
		return
	who.on_duty = false
	if frightened:
		who.flee(car.global_position if is_instance_valid(car) else who.global_position + Vector3.FORWARD)


## She is far off, and nobody sees what becomes of it.
func _vanish() -> void:
	_forget_target()
	TrafficDriver.kept_clear.erase(car)
	_drop(false)
	stage = Stage.OVER
	rescue.done(self)
	queue_free()


## Taken back unseen, with the crew and whatever they have out.
func call_off() -> void:
	_forget_target()
	TrafficDriver.kept_clear.erase(car)
	_end()


## Whether whoever it is for still needs somebody.
func is_undone() -> bool:
	return stage != Stage.LEAVING and not _is_over()


func _forget_target() -> void:
	if is_instance_valid(target):
		target.remove_meta(Population.AWAITED)


func _end() -> void:
	stage = Stage.OVER
	rescue.done(self)
	queue_free()
