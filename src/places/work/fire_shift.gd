class_name FireShift
extends DriveShift
## A shift with the Bellman: two calls, then home. Any station can offer it: `place` says whose bell rings, `bay` where the engine
## stands, nose out, and fires are looked for around it.

const CALLS := 2
const STEPS := 5  # of the mission to a call
const KINDS: Array[StringName] = [&"car", &"heap", &"shed"]
const BASE := {&"car": 92.0, &"heap": 95.0, &"shed": 134.0}  # marks for a fire put out in good time, before her grade
const A_METRE := 0.15
const HOME_PAY := 25.0
const LOST_SHARE := 0.15  # of the pay for a fire that burnt itself out
const TANKS: Array[float] = [40.0, 50.0, 55.0, 65.0]  # seconds of water by grade
const HELPER_FROM := 2
const THRIFT := 0.8  # what a steady hand at the pump saves
const SWAY: Array[float] = [0.05, 0.042, 0.036, 0.03]
const FRIENDLY := 0.5  # of the sway, once Coyle has shown her how to stand
const FRIENDS_WATER := 10.0
const PUMP := Vector3(-0.35, 0.05, 0.95)  # where the helper works, from the middle of the tail
const DETOUR := 13.0  # metres on foot to the pump beyond which the helper gets out somewhere else
const STOPS_WITHIN := 21.0  # metres from the fire, which leaves some hose to walk with
const SLOW := 1.5
const DRIVES := 7.0  # metres a second, in the time a fire gives her
const TO_WORK := 105.0
const PITCH := 0.84

var place := &"fire_house"
var who := &"coyle"
var bay := Transform3D.IDENTITY
var parked: Car  # the engine that stands there, if there is one
var rng := RandomNumberGenerator.new()

var blaze: Blaze
var hose: FireHose
var turn := -1  # which of the calls
var results: Array[Dictionary] = []  # of each fire: {kind, share, seconds}

var _spots: Array[Dictionary] = []
var _siren: AudioStreamPlayer3D
var _loud := false
var _mate: CrewMember  # while on foot
var _way: FootWay
var _tried := 0  # places beside the engine at which the helper has got out, or could not
var _look_again := 0.0  # seconds until the helper tries once more to find a way
var _seconds := 0.0


static func from(at: StringName, stands: Transform3D, engine: Car = null) -> FireShift:
	var made := FireShift.new()
	made.kind = &"fire"
	made.place = at
	made.bay = stands
	made.parked = engine
	made.rng.randomize()
	return made


func _ready() -> void:
	super()
	var before: Array[Vector3] = []
	var first := Careers.done(game.town.book, kind) * CALLS
	for i in CALLS:  # each kind in turn, so that nobody gets two of the same
		var spot := {}
		for k in KINDS.size():
			if spot.is_empty():
				spot = FireSpots.find(game, bay.origin, KINDS[(first + i + k) % KINDS.size()], rng, before)
		if not spot.is_empty():
			_spots.append(spot)
			before.append(spot.at.origin)
	if _spots.is_empty():
		Events.message.emit("Nothing burns today. It happens.", 4.0)
		stop.call_deferred(false)
		return
	if is_instance_valid(parked):
		car = parked
		car.set_meta(&"on_duty", true)
	else:
		bring(&"fire_engine", bay)
	car.tree_exiting.connect(_unlist.bind(car))
	scrap = "The Bellman is a wreck. Somebody has to tell Coyle." if who == &"coyle" else "The Bellman is a wreck."
	run("Ashworks Fire House" if place == &"fire_house" else "Fire station", _steps())


func _steps() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _spots.size():
		var spot := _spots[i]
		var title: String = Blaze.TITLES[spot.kind]
		out.append({"goal": "Get into the Bellman", "kind": "flag", "flag": &"aboard", "tag": &"aboard", "call": i, "at": bay.origin,
			"lines": [["Coyle", "That is the bell. %s. The engine is yours, bring it back the same shape." % title]] if i == 0 and who == &"coyle" else [["Radio", "%s. You are the nearest." % title]]})
		out.append({"goal": "Drive to the fire", "kind": "flag", "flag": &"there", "tag": &"drive", "call": i, "at": spot.at.origin})
		out.append({"goal": "Take the hose at the back", "kind": "use", "tag": &"take", "call": i, "at": spot.at.origin, "radius": 1.9, "seconds": 0.6})
		out.append({"goal": "Put it out. Aim low, where it glows", "kind": "flag", "flag": &"out", "tag": &"fight", "call": i, "at": spot.at.origin})
		out.append({"goal": "Stow the hose", "kind": "use", "tag": &"stow", "call": i, "at": spot.at.origin, "radius": 1.9, "seconds": 0.8})
	out.append({"goal": "Bring the engine home", "kind": "flag", "flag": &"home", "tag": &"home", "call": _spots.size(), "at": bay.origin})
	return out


func tag() -> StringName:
	return mission.current().get("tag", &"") if is_instance_valid(mission) else &""


func tank_size() -> float:
	return TANKS[grade] + (FRIENDS_WATER if game.town.book.rank(who) >= TownBook.FRIEND else 0.0)


func _on_step(_index: int, step: Dictionary) -> void:
	match step.tag:
		&"aboard": _alarm(step.call)
		&"fight": _take_hose()
		&"home":
			_stow()
			_leave_fire()


## The bell, and somewhere a fire that has already begun.
func _alarm(next: int) -> void:
	_stow()
	_leave_fire()
	turn = next
	_seconds = 0.0
	if next == 0:
		AudioDirector.play_at(&"station_bell", bay.origin + bay.basis * Vector3(0, 3.0, 2.0))
	else:
		AudioDirector.play_ui(&"ui_notify")
	blaze = Blaze.light(_spots[next], game)
	blaze.lasts = TO_WORK + _far_from_here(next) / DRIVES
	game.add_child(blaze)
	if grade >= HELPER_FROM and _mate == null and not car.has_node(CallOut.MATE):
		CallOut.seat_mate(car, CharacterModel.create(CharacterModel.random_look(rng, &"firefighter")))


func _far_from_here(next: int) -> float:
	var spot := _spots[next]
	if next == 0:
		return spot.length
	var here := game.graph.nearest_road(spot.at.origin)
	var far := FireSpots.drive(game.graph, car.global_position, here.road, here.along)
	return far if far != INF else spot.length


func _watch(delta: float) -> void:
	_seconds += delta
	var step := mission.current()
	var aboard := game.player.car == car
	match tag():
		&"aboard":
			step.at = car.global_position
			if aboard:
				mission.raise_flag(&"aboard")
		&"drive":
			step.at = blaze.middle()
			step.goal = "Drive to the fire" if aboard else "Back to the engine"
			if not aboard and car.global_position.distance_to(blaze.middle()) >= STOPS_WITHIN:
				step.at = car.global_position
			if absf(car.speed) < SLOW and _is_near_enough():
				mission.raise_flag(&"there")
				_arrive()
		&"take", &"stow":
			step.at = _on_ground(car.to_global(HoseLine.OUTLET * Vector3(1, 0, 1) + Vector3(0, 0.1, 0.85)))
		&"fight":
			step.at = blaze.worst().at - Vector3.UP * 2.6  # the mark hangs a little above the seat that burns most
			if hose.tank <= 0.0 and blaze.is_burning():
				blaze.give_up()
			if blaze.is_over():
				mission.raise_flag(&"out")
		&"home":
			if car.global_position.distance_to(bay.origin) < 3.4 and absf(car.speed) < 0.6:
				pay(HOME_PAY)
				mission.raise_flag(&"home")
	if blaze and blaze.is_over() and results.size() <= turn:
		_settle()
	_sound(aboard and tag() == &"drive")
	car.beacons = tag() in [&"drive", &"take", &"fight"] and turn >= 0
	_tend_mate(delta)
	_show()


## The hose has to reach it, and goes round no blocks of houses.
func _is_near_enough() -> bool:
	var away := car.global_position.distance_to(blaze.middle())
	if away < 13.0 or away > STOPS_WITHIN:
		return away < 13.0
	if game.graph.nearest_road(car.global_position).road == _spots[turn].road:
		return true
	var out := blaze.middle() - blaze.global_basis.z * 0.6 + Vector3.UP * 0.6
	return car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(car.global_position + Vector3.UP * 2.6, out, 1)).is_empty()


func _arrive() -> void:
	if not TrafficDriver.kept_clear.has(car):
		TrafficDriver.kept_clear.append(car)
	_send_mate()


## Paid at once. What is left counts: a fire found small is worth more than a heap of ash.
func _settle() -> void:
	var spot := _spots[turn]
	var share := LOST_SHARE if blaze.lost else lerpf(1.2, 0.7, blaze.burnt)
	var sum := pay((BASE[spot.kind] + spot.length * A_METRE) * share)
	results.append({"kind": spot.kind, "share": share, "seconds": _seconds, "marks": sum})
	if blaze.lost:
		AudioDirector.play_ui(&"ui_error")
		Events.message.emit("It has burnt itself out. %d marks, for turning up." % sum, 4.0)
		if tag() in [&"aboard", &"drive", &"take"]:
			_leave_fire()
			mission.skip_to((turn + 1) * STEPS)
		return
	AudioDirector.play_ui(&"ui_money")
	Events.message.emit("Out. %d marks. %s" % [sum, ["Quick work.", "Somebody claps from a window.", "The kettle upstairs never noticed."][rng.randi() % 3] if share > 0.95 else "It took its time, and so did you."], 4.0)


func _take_hose() -> void:
	hose = FireHose.new()
	hose.game = game
	hose.engine = car
	hose.blaze = blaze
	hose.holds = tank_size()
	hose.tank = hose.holds
	hose.thrift = THRIFT if grade >= HELPER_FROM else 1.0
	hose.sway = SWAY[grade] * (FRIENDLY if game.town.book.rank(who) >= TownBook.FRIEND else 1.0)
	game.add_child(hose)


func _stow() -> void:
	if is_instance_valid(hose):
		hose.queue_free()
		game.player.nozzle = false
	hose = null


func _leave_fire() -> void:
	if is_instance_valid(blaze):
		blaze.leave()
	blaze = null
	TrafficDriver.kept_clear.erase(car)


func _show() -> void:
	var out := {"title": Blaze.TITLES[blaze.kind] if blaze else "All out", "earned": earned}
	if blaze and not blaze.is_over():
		out.left = blaze.lasts * (1.0 - blaze.burnt)
		if hose:
			out.under = "Water for %d s     Fire %d%%" % [ceili(hose.tank / hose.thrift), ceili(blaze.strength() * 100.0)]
			out.share = hose.tank / hose.holds
		else:
			out.under = "Until it has burnt itself out"
	else:
		out.under = "The hose first, then the next one" if tag() == &"stow" else "Home, and wipe your boots"
	game.hud.shift = out


# ---- siren -----------------------------------------------------------------------------------------------------------

## Traffic makes way for it as for any other siren.
func _sound(on: bool) -> void:
	if on == _loud:
		return
	_loud = on
	RouteDriver.sirens.erase(car)
	if on:
		RouteDriver.sirens.append(car)
		_siren = AudioDirector.play_on(&"siren", car)
		_siren.pitch_scale *= PITCH
	elif is_instance_valid(_siren):
		AudioDirector.stop_on(_siren)


# ---- the hand at the pump --------------------------------------------------------------------------------------------

func _send_mate() -> void:
	var model := car.get_node_or_null(CallOut.MATE) as CharacterModel
	if model == null:
		return
	_tried = 0
	_look_again = 1.0
	var at := _next_place()
	if at == Vector3.INF:  # no ground beside it yet: stays in the seat, and _tend_mate tries again
		return
	car.remove_child(model)
	_mate = CrewMember.new()
	_mate.model = model
	_mate.ride = car
	model.transform = Transform3D.IDENTITY
	_mate.position = at
	_mate.rotation.y = car.global_rotation.y - PI * 0.5
	game.add_child(_mate)
	_mate.reset_physics_interpolation()
	CallOut._swing_door(car, 1.0)
	_look_again = 0.0
	_walk_mate()


## The next place to get out at that has ground and room: her side, the driver's, the back corners, the pump. INF if there is none.
## The road is not level with the engine: somebody put down by the engine's own height may stand in it, and falls through.
func _next_place() -> Vector3:
	var half := car.body_size.x * 0.5 + 0.62
	var tail := car.body_size.z * 0.5
	var places: Array[Vector3] = [Vector3(half, 0.05, car.spec.seat.z + 0.1), Vector3(-half, 0.05, car.spec.seat.z + 0.1), Vector3(half, 0.05, tail - 0.4), Vector3(-half, 0.05, tail - 0.4), PUMP + Vector3(0, 0, tail)]
	while _tried < places.size():
		var at := _ground_at(car.to_global(places[_tried]))
		_tried += 1
		if at != Vector3.INF:
			return at + Vector3.UP * 0.05
	return Vector3.INF


## The same place at the height of the road, which on a hill is not that of the engine.
func _on_ground(at: Vector3) -> Vector3:
	var ground := car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 0.9, 1))
	return ground.position + Vector3.UP * 0.1 if ground else at


func _ground_at(at: Vector3) -> Vector3:
	var space := car.get_world_3d().direct_space_state
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 0.9, 1))
	if ground.is_empty():
		return Vector3.INF
	var room := CapsuleShape3D.new()
	room.radius = 0.36
	room.height = 1.3
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = FootWay.SOLID
	query.transform.origin = ground.position + Vector3.UP * 0.95
	return ground.position if space.intersect_shape(query, 1).is_empty() else Vector3.INF


func _walk_mate() -> void:
	var to := car.to_global(PUMP + Vector3(0, 0, car.body_size.z * 0.5))
	_way = FootWay.between(_mate.get_world_3d().direct_space_state, _mate.global_position, to, 0.34, 0.45)


func _metres(way: PackedVector3Array) -> float:
	var out := 0.0
	for i in range(1, way.size()):
		out += way[i].distance_to(way[i - 1])
	return out


func _tend_mate(delta: float) -> void:
	if _mate == null:
		if _look_again > 0.0 and tag() in [&"take", &"fight"]:
			_look_again -= delta
			if _look_again <= 0.0:
				_send_mate()
		return
	if not is_instance_valid(_mate) or not _mate.on_duty or _mate.mood == Pedestrian.Mood.DOWN:
		_let_mate_go()
		return
	if _way and _way.advance():
		_mate.way = _way.points
		if _way.points.is_empty() or _metres(_way.points) > DETOUR:  # a wall there, or somebody's car: out somewhere else, then
			var at := _next_place()
			if at != Vector3.INF:
				_mate.position = at
				_mate.reset_physics_interpolation()
				_walk_mate()
				return
		_look_again = 2.0 if _way.points.is_empty() else 0.0
		_way = null
	elif _way == null and _look_again > 0.0:  # whatever stood in the way may have driven on
		_look_again -= delta
		if _look_again <= 0.0:
			_walk_mate()
	var pump := car.to_global(HoseLine.OUTLET * Vector3(0, 0.8, 1))
	_mate.facing = pump
	_mate.doing = &"Interact" if tag() == &"fight" and _mate.is_there() and _mate.global_position.distance_to(pump) < 1.7 else &"Stand"
	if tag() not in [&"aboard", &"home"]:
		return
	# Everybody in: nobody waits for one who is still walking round the back.
	var model := _mate.model
	_mate.remove_child(model)
	_mate.queue_free()
	_mate = null
	_way = null
	CallOut.seat_mate(car, model)
	CallOut._swing_door(car, 1.0)


## Off duty from here on, like anybody else in the street.
func _let_mate_go() -> void:
	if is_instance_valid(_mate):
		_mate.ducks = false
		_mate.way.clear()
		_mate.reparent(game.population)
		game.population.take_in(_mate)
		_mate.on_duty = false
	_mate = null
	_way = null


func _clear() -> void:
	_stow()
	_leave_fire()
	if _mate:
		_let_mate_go()
	if is_instance_valid(car):
		_sound(false)
		car.beacons = false
		var model := car.get_node_or_null(CallOut.MATE)
		if model:
			model.queue_free()


func _exit_tree() -> void:
	super()
	if is_instance_valid(car):
		_unlist(car)
	game.player.nozzle = false


## No list of the traffic may hold on to a car that is gone.
func _unlist(which: Car) -> void:
	RouteDriver.sirens.erase(which)
	TrafficDriver.kept_clear.erase(which)
