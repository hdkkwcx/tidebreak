class_name SideJobs
extends Node
## Paid work between story missions: fares, parcels, car recovery, timed runs and clearing out squatters.
## Every job is made fresh from the city's roads, so none has to be written by hand. The phone lists them.

const KINDS: Array[StringName] = [&"fare", &"parcels", &"recovery", &"run", &"clearance"]
const REFRESH := 240.0

const RIDERS: Array[String] = ["Odile", "Bastien", "Marta", "Yusuf", "Pell", "Ingrid", "Tomas", "Wren"]
const RIDER_LINES: Array[String] = [
	"The ferry does not wait, and neither does my sister.",
	"Take the hill road if you like. My stomach has already forgiven you.",
	"I would walk, but these are my good shoes.",
	"Quietly, please. I have been listening to turbines all night.",
]

var game: Game
var offers: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

var _waiting: Array[Mission] = []  # in the same order as the offers
var _age := INF
var _rider: CharacterModel
var _target: Car
var _worth := 0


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
	for kind in KINDS:
		var mission := build(kind)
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
	mission.step_started.connect(_on_step.bind(mission))
	mission.succeeded.connect(func(_id: StringName, _pay: int) -> void: _finish())
	mission.tree_exiting.connect(_clear_props)
	game.director.run(mission)


func build(kind: StringName) -> Mission:
	var mission := Mission.new()
	mission.id = StringName("job_%s" % kind)
	var here := game.player.global_position
	var steps: Array[Dictionary] = []
	match kind:
		&"fare":
			mission.title = "Fare Across Town"
			var pick := _kerb(here, 60.0, 260.0)
			var drop := _kerb(pick.origin, 260.0, 800.0)
			var far := _drive_length(pick.origin, drop.origin)
			var name: String = RIDERS[rng.randi() % RIDERS.size()]
			steps.append({"goal": "Pick up %s" % name, "kind": "reach", "at": pick.origin, "radius": 7.0, "by_car": true, "slow": true, "rider": _pavement(pick)})
			steps.append({"goal": "Drive %s across town" % name, "kind": "reach", "at": drop.origin, "radius": 7.0, "by_car": true, "slow": true,
				"limit": _time_for(far, 9.0), "aboard": true, "lines": [[name, RIDER_LINES[rng.randi() % RIDER_LINES.size()]]]})
			mission.reward = _round(60 + far * 0.32)
			mission.set_meta(&"summary", "Someone needs a lift and pays by the kilometre. Any car will do.")
		&"parcels":
			mission.title = "Three Parcels"
			var at := here
			var total := 0.0
			for i in 3:
				var next := _kerb(at, 120.0, 420.0)
				var far := _drive_length(at, next.origin)
				total += far
				steps.append({"goal": "Deliver parcel %d of 3" % (i + 1), "kind": "use", "at": _pavement(next).origin, "radius": 3.0, "seconds": 0.8,
					"limit": _time_for(far, 7.0) + (30.0 if i == 0 else 8.0)})
				at = next.origin
			mission.reward = _round(80 + total * 0.3)
			mission.set_meta(&"summary", "Maren Ferry Tickets has parcels nobody collected. Take them round by hand.")
		&"recovery":
			mission.title = "Unpaid Instalments"
			var spot := _kerb(here, 120.0, 420.0)
			var yard: Vector3 = game.places[&"garage"] * (Story.STAND + Vector3(0, 0, -3.5))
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
		_:
			mission.free()
			return null
	mission.steps = steps
	return mission


func _on_step(_index: int, step: Dictionary, mission: Mission) -> void:
	if step.has("rider"):
		_rider = CharacterModel.create(CharacterModel.random_look(rng, &"civilian"))
		game.add_child(_rider)
		_rider.global_transform = step.rider
		_rider.move(0.0)
	elif step.has("aboard") and is_instance_valid(_rider) and game.player.car:
		# They sit beside her for the ride.
		var car := game.player.car
		_rider.reparent(car, false)
		var seat := car.global_transform.affine_inverse() * car.seat_transform()
		seat.origin.x = -seat.origin.x
		_rider.transform = seat
		_rider.play(&"Sitting_Idle" if _rider.has_clip(&"Sitting_Idle") else &"Driving", 0.0)
		AudioDirector.play_at(&"car_door_close", car.global_position)
	elif step.has("target") and not is_instance_valid(_target):
		_target = Car.create([&"coupe", &"saloon", &"pickup", &"sports"][rng.randi() % 4])
		_target.handbrake = true
		game.prepare_ground.call(step.target.origin)
		game.add_child(_target)
		_target.global_transform = (step.target as Transform3D).translated(Vector3.UP * 0.35)
		_target.reset_physics_interpolation()
		_worth = mission.reward


func _physics_process(_delta: float) -> void:
	var mission := game.director.mission
	if mission == null or not mission.running:
		return
	var step := mission.current()
	if step.has("target") or step.has("needs_target"):
		if not is_instance_valid(_target) or _target.wrecked:
			mission.fail("The car is scrap")
			return
		if game.player.car == _target:
			mission.raise_flag(&"in_target")
		mission.reward = _round(_worth * clampf(_target.health / _target.spec.health, 0.35, 1.0))
		if step.has("target"):
			step.at = _target.global_position
	if step.has("aboard") and is_instance_valid(_rider) and game.player.car == null and _rider.get_parent() is Car:
		if game.player.global_position.distance_to(_rider.global_position) > 25.0:
			mission.fail("Your passenger found another way home")


func _finish() -> void:
	_age = REFRESH - 8.0  # new work comes in shortly
	if is_instance_valid(_target) and game.player.car == _target:
		game.player.leave_car()


func _clear_props() -> void:
	if is_instance_valid(_rider):
		_rider.queue_free()
	_rider = null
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
	for attempt in 80:
		var id := rng.randi_range(0, graph.roads.size() - 1)
		var road := graph.roads[id]
		if road.length < 30.0:
			continue
		var spot := graph.lane_transform(id, rng.randf() < 0.5, road.lanes - 1, rng.randf_range(12.0, road.length - 12.0))
		var distance := spot.origin.distance_to(from)
		var miss := maxf(near - distance, 0.0) + maxf(distance - far, 0.0)
		if miss < best_miss:
			best_miss = miss
			best = spot
		if miss == 0.0:
			break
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
