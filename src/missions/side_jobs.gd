class_name SideJobs
extends Node
## Paid work between story missions: fares, parcels, car recovery, timed runs, clearing out squatters and, once the bridge is open, loads for the other island.
## Every job is made fresh from the city's roads, so none has to be written by hand. The phone lists them.

const KINDS: Array[StringName] = [&"fare", &"parcels", &"recovery", &"run", &"clearance", &"haul"]
const REFRESH := 240.0
const LOADS_WITHIN := 90.0  # metres from where the lorry waits, for a trailer of her own
const TIME_TO_LOOK := 15.0  # a loaded game leaves at least this much of a time limit

const RIDERS: Array[String] = ["Odile", "Bastien", "Marta", "Yusuf", "Pell", "Ingrid", "Anders", "Rosa"]
const RIDER_LINES: Array[String] = [
	"The ferry does not wait, and neither does my sister.",
	"Take the hill road if you like. My stomach has already forgiven you.",
	"I would walk, but these are my good shoes.",
	"Quietly, please. I have been listening to turbines all night.",
]

## What goes over the bridge: [summary, what is said about it, by the island it comes from].
const LOADS: Array[Array] = [
	["Forty crates of marsh eels for the harbour.", "They are awake. Do not let them hear the sea."],
	["Printed paper for Port Maren's newspaper.", "Blank, all of it. The bad news goes on over there."],
	["Tram brakes, going to a museum.", "They still work, which is more than one can say for the lorry's."],
	["Roof slates from under the Glassback.", "Each one is numbered. We shall count."],
]
const LOADS_BACK: Array[Array] = [
	["Ship's lamps for the houses on stilts.", "Glass. All of it is glass. Even the crates sound like glass."],
	["Engine parts for Dray & Daughter.", "Marine parts, honestly this time."],
	["Salted fish for the market on Court Hill.", "With the windows open it is almost pleasant."],
	["Four hundred umbrellas for The Mercery.", "They have a wind over there that eats them."],
]

var game: Game
var offers: Array[Dictionary] = []
var port: PortJobs  # work at Tarrowmouth, once that island is there
var current: Mission  # the job in hand, from taking it until it is paid or given up
var rng := RandomNumberGenerator.new()

var _waiting: Array[Mission] = []  # in the same order as the offers
var _age := INF
var _rider: CharacterModel
var _target: Car
var _trailer: Trailer  # that a long haul goes in, if she came with one
var _worth := 0
var _rider_seed := 0


func _ready() -> void:
	rng.randomize()


func _process(delta: float) -> void:
	_age += delta
	if _age > REFRESH and game.director.mission == null:
		refresh()


## Makes one offer of each kind. Each is a dictionary the phone can show: id, title, summary, pay, start.
func refresh() -> void:
	_age = 0.0
	_withdraw()
	if game.graph == null or game.graph.roads.size() < 4:
		return
	var kinds := KINDS.duplicate()
	if port and game.player.global_position.x > PortMaren.FAR_SIDE:
		kinds.append_array(PortJobs.KINDS)
	for kind in kinds:
		var mission := port.build(kind, rng) if kind in PortJobs.KINDS else build(kind)
		if mission:
			_waiting.append(mission)
			offers.append({"id": kind, "title": mission.title, "summary": mission.get_meta(&"summary"), "pay": mission.reward, "start": _begin.bind(mission)})


func _exit_tree() -> void:
	_withdraw()


## Frees the missions nobody took.
func _withdraw() -> void:
	for mission in _waiting:
		mission.free()
	_waiting.clear()
	offers.clear()


func _begin(mission: Mission) -> void:
	if game.director.mission != null or not _waiting.has(mission):
		return
	var place := _waiting.find(mission)
	_waiting.remove_at(place)  # the director owns it now
	offers.remove_at(place)
	_clear_props()
	_rider_seed = rng.randi()
	_worth = mission.reward
	_take_on(mission)
	game.director.run(mission)


func _take_on(mission: Mission) -> void:
	current = mission
	mission.step_started.connect(_on_step)
	mission.succeeded.connect(func(_id: StringName, _pay: int) -> void: _finish())
	mission.tree_exiting.connect(func() -> void:
		_clear_props()
		if current == mission:
			current = null)


## Writes the job in hand into the profile, so that quitting does not lose it. Called whenever the game is saved.
func note() -> void:
	if current == null or game.director.mission != current:
		return
	var director := game.director
	var before: Dictionary = game.profile.job if game.profile.job.get("side", false) else {}
	# As with story jobs, a chase cannot be shaken off by quitting: she goes back to where she last stood in peace.
	if current.running and game.heat.level > 0 and not before.is_empty():
		return
	var job := {"side": true, "id": current.id, "title": current.title, "reward": _worth, "steps": current.steps.duplicate(true), "rider_seed": _rider_seed,
		"checkpoint": current.checkpoint, "checkpoint_at": director._checkpoint_at, "step": current.checkpoint, "at": director._checkpoint_at, "car": {}, "time": 0.0}
	if current.running:
		var step := current.current()
		job.step = current.index
		job.time = current.step_time
		job.car = director._note_car()
		if step.has("guards"):  # the fight starts again where it began, with those still standing
			var left: int = step.count - current._flags.get(step.flag, 0)
			job.steps[current.index].merge({"guards": left, "count": left}, true)
		else:
			var player := game.player
			var at := game.interface._where_to_wake() if player.swimming else player.global_position
			job.at = Transform3D(Basis(Vector3.UP, player.global_rotation.y), at)
		if is_instance_valid(_target) and not _target.wrecked:
			job.target = CarShop.describe(_target)
			job.target.at = Transform3D(Basis(Vector3.UP, _target.global_rotation.y), _target.global_position)
			job.target.mine = not job.car.is_empty() and director._ride == _target
	game.profile.job = job


## Takes up the side job the profile was saved in. The director has put Ines, and the car she had, back in their places.
func resume(job: Dictionary) -> bool:
	var mission := Mission.new()
	mission.id = job.id
	mission.title = job.title
	mission.reward = job.reward
	mission.steps.assign(job.steps)
	_clear_props()
	_worth = job.reward
	_rider_seed = job.rider_seed
	var director := game.director
	if job.has("target"):
		if job.target.mine and is_instance_valid(director._ride):
			_target = director._ride
		else:
			game.prepare_ground.call(job.target.at.origin)
			_target = CarShop.bring_out(job.target, (job.target.at as Transform3D).translated(Vector3.UP * 0.2), game)
	var from: int = job.step
	if mission.steps[from].has("trailer") and _target is Tractor:
		_trailer = Car.create(&"trailer") as Trailer
		_trailer.transform = _target.global_transform.translated_local(Vector3(0, 0, 6.0))
		game.add_child(_trailer)
		(_target as Tractor).couple(_trailer, true)
		_trailer.health = maxf(float(mission.steps[from].trailer), 0.05) * _trailer.spec.health
	if mission.steps[from].has("aboard"):
		if job.car.is_empty():  # no car to sit in: the fare begins again
			from = 0
		else:
			_seat_rider(director._ride)
	_take_on(mission)
	director.run(mission, from)
	if from == job.step:
		mission.step_time = minf(job.time, maxf(mission.current().get("limit", INF) - TIME_TO_LOOK, 0.0))
	mission.checkpoint = job.checkpoint
	director._checkpoint_at = job.checkpoint_at
	note()
	return true


func build(kind: StringName) -> Mission:
	var mission := Mission.new()
	mission.id = StringName("job_%s" % kind)
	var here := game.player.global_position
	var skelmar := here.x > PortMaren.FAR_SIDE
	var steps: Array[Dictionary] = []
	match kind:
		&"fare":
			mission.title = "Fare Across Town"
			var pick := _kerb(here, 60.0, 260.0)
			var to := _address(pick.origin, 260.0, 1100.0) if skelmar else &""
			var drop := _kerb_at(to) if to != &"" else _kerb(pick.origin, 260.0, 800.0)
			var far := _drive_length(pick.origin, drop.origin)
			var name: String = RIDERS[rng.randi() % RIDERS.size()]
			steps.append({"goal": "Pick up %s" % name, "kind": "reach", "at": pick.origin, "radius": 7.0, "by_car": true, "slow": true, "rider": _pavement(pick)})
			steps.append({"goal": "Drive %s %s" % [name, "to " + Places.title(to) if to != &"" else "across town"], "kind": "reach", "at": drop.origin, "radius": 7.0, "by_car": true, "slow": true,
				"limit": _time_for(far, 9.0), "aboard": true, "lines": [[name, RIDER_LINES[rng.randi() % RIDER_LINES.size()]]]})
			mission.reward = _round(60 + far * 0.32)
			mission.set_meta(&"summary", "Someone needs a lift and pays by the kilometre. Any car will do.")
		&"parcels":
			mission.title = "Three Parcels"
			var at := here
			var total := 0.0
			var seen: Array[StringName] = []
			for i in 3:
				var to := _address(at, 60.0, 700.0, seen) if skelmar else &""
				seen.append(to)
				var next := _kerb_at(to) if to != &"" else _kerb(at, 120.0, 420.0)
				var far := _drive_length(at, next.origin)
				total += far
				steps.append({"goal": "Deliver parcel %d of 3%s" % [i + 1, ", " + Places.title(to) if to != &"" else ""], "kind": "use", "at": _pavement(next).origin, "radius": 3.0, "seconds": 0.8,
					"limit": _time_for(far, 7.0) + (30.0 if i == 0 else 8.0)})
				at = next.origin
			mission.reward = _round(80 + total * 0.3)
			mission.set_meta(&"summary", "%s has parcels nobody collected. Take them round by hand." % ("Sound Freight" if skelmar else "Maren Ferry Tickets"))
		&"recovery":
			mission.title = "Unpaid Instalments"
			var spot := _kerb(here, 120.0, 420.0)
			var yard: Vector3 = game.places[&"landfall_garage" if skelmar and game.places.has(&"landfall_garage") else &"garage"] * (Story.STAND + Vector3(0, 0, -4.4))
			steps.append({"goal": "Find the car and take it back", "kind": "flag", "flag": &"in_target", "at": spot.origin, "radius": 6.0, "target": spot})
			steps.append({"goal": "Bring it to the garage in one piece", "kind": "reach", "at": yard, "radius": 9.0, "by_car": true, "slow": true, "needs_target": true})
			mission.reward = _round(180 + _drive_length(spot.origin, yard) * 0.3)
			mission.set_meta(&"summary", "The garage wants a car back. Scratches come off your pay.")
		&"run":
			mission.title = "Against the Tide"
			var at := here
			var total := 0.0
			for i in 6:
				var next := _kerb(at, 140.0, 360.0)
				var far := _drive_length(at, next.origin)
				total += far
				steps.append({"goal": "Reach buoy %d of 6" % (i + 1), "kind": "reach", "at": next.origin, "radius": 9.0, "by_car": true,
					"limit": _time_for(far, 13.0) + (30.0 if i == 0 else 0.0)})
				at = next.origin
			mission.reward = _round(150 + total * 0.22)
			mission.set_meta(&"summary", "Six marks through the city against the clock. Bring something quick.")
		&"clearance":
			mission.title = "Squatters at the Works"
			var spot: Vector3 = _pavement(_kerb(here, 150.0, 450.0)).origin
			steps.append({"goal": "Go and look at the trouble", "kind": "reach", "at": spot, "radius": 12.0})
			steps.append({"goal": "Clear out the toughs", "kind": "flag", "flag": &"guard_down", "count": 4, "guards": 4, "checkpoint": true})
			mission.reward = 420
			mission.set_meta(&"summary", "Four toughs are shaking down shopkeepers. Go armed.")
		&"haul":
			var there := &"container_depot" if skelmar else &"ferry_terminal"
			var goal := &"ferry_terminal" if skelmar else &"container_depot"
			if not (game.places.has(there) and game.places.has(goal) and game.profile.finished.has(Story.ORDER[-1])):
				mission.free()
				return null
			var load: Array = (LOADS if skelmar else LOADS_BACK)[rng.randi() % LOADS.size()]
			mission.title = "Long Haul"
			var from := _kerb_at(there)
			var to := _kerb_at(goal)
			steps.append({"goal": "Take the loaded lorry at %s" % Places.title(there), "kind": "flag", "flag": &"in_target", "at": from.origin, "radius": 6.0, "target": from, "vehicle": &"lorry"})
			steps.append({"goal": "Bring the load to %s in one piece" % Places.title(goal), "kind": "reach", "at": to.origin, "radius": 13.0, "by_car": true, "slow": true, "needs_target": true,
				"lines": [["Freight desk", load[1]]]})
			mission.reward = _round(450 + _drive_length(from.origin, to.origin) * 0.4)
			mission.set_meta(&"summary", "%s A lorry is loaded and waiting. Whatever breaks comes off your pay.%s" % [load[0], " Come with a trailer of your own and it goes in there." if skelmar else ""])
		_:
			mission.free()
			return null
	mission.steps = steps
	return mission


func _on_step(_index: int, step: Dictionary) -> void:
	if step.has("rider"):
		_make_rider()
		_rider.global_transform = step.rider
		_rider.move(0.0)
	elif step.has("aboard") and is_instance_valid(_rider) and game.player.car:
		if not _rider.get_parent() is Car:
			_seat_rider(game.player.car)
	elif step.has("target") and (not is_instance_valid(_target) or _target.wrecked):
		_target = Car.create(step.get("vehicle", [&"coupe", &"saloon", &"pickup", &"sports"][rng.randi() % 4]))
		_target.handbrake = true
		game.prepare_ground.call(step.target.origin)
		game.add_child(_target)
		_target.global_transform = (step.target as Transform3D).translated(Vector3.UP * 0.35)
		_target.reset_physics_interpolation()


func _make_rider() -> void:
	if is_instance_valid(_rider):  # from a try that failed
		_rider.queue_free()
	var looks := RandomNumberGenerator.new()
	looks.seed = _rider_seed
	_rider = CharacterModel.create(CharacterModel.random_look(looks, &"civilian"))
	game.add_child(_rider)


## They sit beside her for the ride.
func _seat_rider(car: Car) -> void:
	if not is_instance_valid(_rider):
		_make_rider()
	seat_beside(_rider, car)


## On a motorcycle they sit behind her.
static func seat_beside(rider: CharacterModel, car: Car) -> void:
	Occupant.let_go(rider)
	rider.wear_helmet(false)
	rider.reparent(car, false)
	if car is Bike:
		Occupant.take_behind(car, rider)
		return
	var seat := car.global_transform.affine_inverse() * car.seat_transform()
	seat.origin.x = -seat.origin.x
	rider.transform = seat
	rider.play(&"Sitting_Idle" if rider.has_clip(&"Sitting_Idle") else &"Driving", 0.0)
	GameAudio.door(car, false)


func _physics_process(_delta: float) -> void:
	var mission := game.director.mission
	if mission == null or not mission.running:
		return
	var step := mission.current()
	if step.has("target") and mission.id == &"job_haul":
		_load_trailer(mission, step)
	if step.has("trailer") and not _mind_trailer(mission, step):
		return
	if step.has("target") or step.has("needs_target"):
		if not is_instance_valid(_target) or _target.wrecked:
			mission.fail("The car is scrap")
			return
		if game.player.car == _target:
			mission.raise_flag(&"in_target")
		mission.reward = _round(_worth * clampf(minf(_target.health / _target.spec.health, float(step.get("trailer", 1.0))), 0.35, 1.0))
		if step.has("target"):
			step.at = _target.global_position
	if step.has("aboard") and is_instance_valid(_rider) and game.player.car == null and _rider.get_parent() is Car:
		if game.player.global_position.distance_to(_rider.global_position) > 25.0:
			mission.fail("Your passenger found another way home")
		elif _rider.get_parent() is Bike and (_rider.get_parent() as Bike).fallen:
			mission.fail("Your passenger will never sit on one of those again")


# ---- a long haul with a trailer --------------------------------------------------------------------------------------

## Whoever comes to the yard with a trailer behind her has the load put in there. The lorry that waits is left to somebody else; pay and
## way are the same.
func _load_trailer(mission: Mission, step: Dictionary) -> void:
	var tractor := game.player.car as Tractor
	if tractor == null or tractor.trailer == null or tractor == _target or absf(tractor.speed) > 1.0 or tractor.global_position.distance_to(step.target.origin) > LOADS_WITHIN:
		return
	if is_instance_valid(_target):
		game.population.cars.append(_target)  # goes with the traffic, once nobody looks
	_target = tractor
	_trailer = tractor.trailer
	mission.steps[mission.index + 1].trailer = 1.0
	Events.message.emit("The load is in your trailer", 3.5)


## True if the load is still whole. Delivered is only what hangs on the tractor.
func _mind_trailer(mission: Mission, step: Dictionary) -> bool:
	if not is_instance_valid(_trailer) or _trailer.wrecked:
		mission.fail("The load is lost")
		return false
	step.trailer = _trailer.health / _trailer.spec.health
	var wide: float = step.get_or_add("wide", step.radius)
	step.radius = wide if _trailer.is_coupled() and _trailer.tractor == _target else 0.0
	return true


## Whether a job in hand needs this vehicle, wherever it stands.
func holds(car: Car) -> bool:
	return current != null and (car == _target or car == _trailer)


func _finish() -> void:
	current = null
	_age = REFRESH - 8.0  # new work comes in shortly
	if _target is Tractor:
		return
	if is_instance_valid(_target) and game.player.car == _target:
		game.player.leave_car()


func _clear_props() -> void:
	if is_instance_valid(_rider):
		_rider.queue_free()
	_rider = null
	_trailer = null
	if is_instance_valid(_target) and _target is Tractor:
		_target = null  # she has brought that herself
	if is_instance_valid(_target) and is_inside_tree() and _target.driver == game.player:
		game.player.leave_car()  # giving up the job means giving up the car
	if is_instance_valid(_target) and _target.driver == null:
		_target.queue_free()
	_target = null


## A spot in the nearside lane of some road between two distances from a point.
func _kerb(from: Vector3, near: float, far: float) -> Transform3D:
	var graph := game.graph
	var best := Transform3D(Basis.IDENTITY, from)
	var best_miss := INF
	var ids := graph.roads_near(from, far)
	if ids.is_empty():
		ids = PackedInt32Array(range(graph.roads.size()))
	for attempt in 80:
		var id := ids[rng.randi_range(0, ids.size() - 1)]
		var road := graph.roads[id]
		if road.length < 30.0 or road.raised:
			continue
		var spot := graph.lane_transform(id, rng.randf() < 0.5, road.lanes - 1, rng.randf_range(12.0, road.length - 12.0))
		if SchoolRule.is_off_limits(spot.origin):
			continue
		var distance := spot.origin.distance_to(from)
		var miss := maxf(near - distance, 0.0) + maxf(distance - far, 0.0)
		if miss < best_miss:
			best_miss = miss
			best = spot
		if miss == 0.0:
			break
	return best


## Somewhere on Skelmar with a name, between two distances from a point, to drive to or bring something to. Empty if there is none.
func _address(from: Vector3, near: float, far: float, but: Array[StringName] = []) -> StringName:
	var found: Array[StringName] = []
	for id: StringName in game.places:
		var at: Vector3 = (game.places[id] as Transform3D).origin
		var distance := at.distance_to(from)
		if at.x > PortMaren.FAR_SIDE and Places.TITLES.has(id) and Places.mark(id) != &"flag" and distance > near and distance < far and not but.has(id) and id != &"landfall_home" and not SchoolRule.is_off_limits(at):
			found.append(id)
	return found[rng.randi() % found.size()] if not found.is_empty() else &""


## The lane before a place, on its own side of the road.
func _kerb_at(place: StringName) -> Transform3D:
	var door: Vector3 = (game.places[place] as Transform3D).origin
	var graph := game.graph
	var best := Transform3D(Basis.IDENTITY, door)
	var nearest := INF
	for id in graph.roads_near(door, 40.0):
		var road := graph.roads[id]
		if road.length < 30.0 or road.raised:
			continue
		for from_a: bool in [true, false]:
			var at := 12.0
			while at <= road.length - 12.0:
				var spot := graph.lane_transform(id, from_a, road.lanes - 1, at)
				var away := spot.origin.distance_squared_to(door)
				if away < nearest:
					nearest = away
					best = spot
				at += 4.0
	return best


## Where someone would stand beside a kerb spot, facing the road.
func _pavement(kerb: Transform3D) -> Transform3D:
	return Transform3D(Basis.looking_at(-kerb.basis.x, Vector3.UP), kerb.origin + kerb.basis.x * 3.2 + Vector3.UP * 0.12)


func _drive_length(from: Vector3, to: Vector3) -> float:
	var graph := game.graph
	var way := graph.route(graph.nearest_junction(from), graph.nearest_junction(to))
	return maxf(graph.route_length(way), from.distance_to(to))


static func _time_for(length: float, pace: float) -> float:
	return ceilf((length / pace + 14.0) / 5.0) * 5.0


static func _round(amount: float) -> int:
	return int(roundf(amount / 10.0)) * 10
