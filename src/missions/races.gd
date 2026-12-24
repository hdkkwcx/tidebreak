class_name Races
extends Node
## Five street races and one on the water. Quill waits at each start line; she takes the fee, and the best three are paid.
##
## A race runs as a mission with one step, so the phone, the retry and the notes work as for any other job.

const REACH := 13.0  # from the start line, for her car
const SEEN := 130.0  # Quill stands there while she is this near
const SLOWEST := 60.0  # seconds after the winner before the marks are taken in
const AWAY := 14.0  # seconds she may be out of her car
const HALVED := 0.5  # share of the prize once she has won
const COUNT := 3.6  # seconds from the grid to the start
const PLACES := ["1st", "2nd", "3rd", "4th", "5th", "6th"]
const NAMES: Array[String] = ["Dorn", "Silke", "Yannick", "Pelle", "Roza"]

## route: junctions by name (see WorldMap.names); one that ends where it began is a circuit. buoys: x and z of the marks at sea.
## rivals: what they drive. skill: how well, about 1. needs: races won before Quill lets her in.
const RACES: Dictionary[StringName, Dictionary] = {
	&"quay_dash": {"title": "Quay Dash", "fee": 100, "prizes": [600, 250, 120], "skill": 0.80, "laps": 2, "rivals": [&"hatch", &"saloon", &"hatch"],
		"route": ["0:-8", "0:18", "1:22", "1:4", "1:-20", "1:-44", "0:-32", "0:-8"],
		"about": "Twice along the north quay and back through the streets behind it. Any car will do."},
	&"exchange_blocks": {"title": "Exchange Blocks", "fee": 200, "prizes": [1100, 450, 200], "skill": 0.88, "laps": 2, "rivals": [&"saloon", &"coupe", &"saloon", &"hatch"],
		"route": ["3:40", "3:58", "3:78", "2:78", "1:78", "1:58", "2:58", "2:40", "3:40"],
		"about": "Two laps between the office towers. Eight corners each, all of them square."},
	&"high_road": {"title": "The High Road", "fee": 250, "prizes": [1400, 600, 250], "skill": 0.92, "laps": 1, "rivals": [&"coupe", &"saloon", &"coupe"],
		"route": ["0:-32", "1:-44", "2:-34", "3:-46", "4:-36", "5:-44", "K2"],
		"about": "From the water to the upper cable car, by every hairpin there is."},
	&"ashworks_ring": {"title": "Ashworks Ring", "fee": 300, "prizes": [1700, 700, 300], "skill": 0.96, "laps": 1, "rivals": [&"coupe", &"pickup", &"saloon", &"coupe"],
		"route": ["D4", "A4", "A3", "A5", "A6", "A8", "A2", "A1", "D3", "D4"],
		"about": "Round the works by the steam lines and the west road. Wide, dusty and fast."},
	&"long_way": {"title": "The Long Way Round", "fee": 600, "prizes": [4200, 1800, 800], "skill": 1.02, "laps": 1, "needs": 2, "rivals": [&"sports", &"coupe", &"saloon", &"coupe", &"sports"],
		"route": ["D3", "A1", "A2", "A8", "C2", "C3", "C4", "N1", "N2", "N3", "N4", "N5", "E1", "E2", "E3", "E4", "E5", "5:62", "4:58", "3:58", "3:78", "3:98", "L1", "0:98", "0:70"],
		"about": "The whole coast road, Ashworks to the ferry quay. Quill wants to see two wins first."},
	&"skerries": {"title": "Round the Skerries", "fee": 300, "prizes": [2200, 900, 400], "skill": 0.94, "laps": 2, "boat": true, "rivals": [&"tern", &"gannet", &"tern"],
		"buoys": [Vector2(20, 520), Vector2(30, 680), Vector2(75, 850), Vector2(160, 985), Vector2(275, 1000), Vector2(322, 968), Vector2(311, 930), Vector2(290, 880), Vector2(235, 820), Vector2(170, 730), Vector2(150, 600), Vector2(95, 480)],
		"about": "Two laps out of the harbour and round the stacks. By boat, naturally."},
}

var game: Game
var running := &""
var line: RaceLine
var clock := 0.0  # seconds since the start; negative while the bell counts down

var _lines: Dictionary[StringName, RaceLine] = {}
var _mission: Mission
var _marks: RaceMarks
var _rivals: Array[Car] = []
var _drivers: Array[Node] = []
var _done: Array[Dictionary] = []  # those across the line, in order: {name, time}, name empty for her
var _progress := 0.0
var _gate := 0
var _ride := {}  # her car as it came to the line, to race again in
var _on_foot := 0.0
var _starter: CharacterModel
var _starter_at := &""
var _busy := false  # behind the curtain
var _bell := 4
var _wait := 0.0
var _max_cars := -1
var _curtain: ColorRect


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_curtain = ColorRect.new()
	_curtain.color = Color(UiStyle.DEEP, 0.0)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_curtain)
	if _has_courses():
		for id in RACES:
			game.places[place_of(id)] = line_of(id).start


func _exit_tree() -> void:
	if is_instance_valid(_mission) and not _mission.is_inside_tree():
		_mission.free()


static func place_of(id: StringName) -> StringName:
	return StringName("race_" + id)


## False on the proving grounds, which have none of the streets the races run through.
func _has_courses() -> bool:
	return game.map != null and game.map.names.has("K1")


func line_of(id: StringName) -> RaceLine:
	if not _lines.has(id):
		var race := RACES[id]
		_lines[id] = RaceLine.by_sea(race.buoys, race.laps) if race.get("boat", false) else RaceLine.by_road(game.map, race.route, race.laps)
	return _lines[id]


func wins() -> int:
	return game.profile.races.values().filter(func(note: Dictionary) -> bool: return note.place == 1).size()


func prize(id: StringName, place: int) -> int:
	var prizes: Array = RACES[id].prizes
	if place > prizes.size():
		return 0
	return int(prizes[place - 1] * (HALVED if game.profile.races.get(id, {}).get("place", 9) == 1 else 1.0))


## The race whose start line she is at, or an empty name.
func offered() -> StringName:
	if not _has_courses() or running != &"" or game.director.mission or game.player.health.dead:
		return &""
	for id in RACES:
		if line_of(id).start.origin.distance_to(game.player.global_position) < REACH:
			return id
	return &""


## The course from the last marks to the pair after next, for the chart. Empty when no race is on.
func way_ahead() -> PackedVector3Array:
	if running == &"" or _marks == null:
		return PackedVector3Array()
	var from: int = line.gates[_gate - 1].index if _gate > 0 else 0
	return line.points.slice(from, line.gates[mini(_gate + 1, line.gates.size() - 1)].index + 1)


## Why she cannot enter now, or an empty text.
func refusal(id: StringName) -> String:
	var race := RACES[id]
	var car := game.player.car
	if race.get("boat", false) and not car is Boat:
		return "Come back in a boat"
	if not race.get("boat", false) and (car == null or car is Boat):
		return "Come back in a car"
	if car.wrecked or car.health < car.spec.health * 0.3:
		return "Not in that. It is half a wreck"
	if game.heat.level > 0:
		return "Not with the constables on your tail"
	if wins() < race.get("needs", 0):
		return "Win %d other races first" % race.needs
	if game.profile.money < race.fee:
		return "The fee is %d marks" % race.fee
	return ""


func enter(id: StringName) -> void:
	if offered() != id or refusal(id) != "":
		return
	running = id
	line = line_of(id)
	_mission = Mission.new()
	_mission.id = place_of(id)
	_mission.title = RACES[id].title
	_mission.steps.assign([{"goal": "Follow the marks", "kind": "flag", "flag": &"finished", "at": line.gates[0].at.origin}])
	_mission.step_started.connect(func(_index: int, _step: Dictionary) -> void: _to_the_grid())
	_mission.failed.connect(func(_reason: String) -> void: _clear())
	_mission.tree_exiting.connect(func() -> void:
		_clear()
		running = &"")
	_ride = _describe(game.player.car)
	game.director.run(_mission)


## Her car or boat as it is now, to be made again if she wants another go.
func _describe(car: Car) -> Dictionary:
	var note := CarShop.describe(car)
	note.node = car
	note.bay = CarDelivery.bay_of(car)
	note.slip = Moorings.slip_of(car)
	return note


# ---- the start -------------------------------------------------------------------------------------------------------

## Draws a curtain, clears the road and lines everyone up behind it.
func _to_the_grid() -> void:
	var race := RACES[running]
	if not game.profile.spend(race.fee):
		Events.message.emit("Quill: The fee is %d marks. Come back when you have it." % race.fee, 4.0)
		game.director.abandon.call_deferred()
		return
	_clear()
	_busy = true
	var mission := _mission
	await curtain(1.0)
	if not is_instance_valid(mission) or not mission.running:
		_busy = false
		curtain(0.0)
		return
	_line_up()
	_busy = false
	await curtain(0.0)


## Draws the dark over the screen, 1, or takes it away, 0.
func curtain(shade: float) -> void:
	var tween := create_tween()
	tween.tween_property(_curtain, "color:a", shade, 0.35)
	await tween.finished


func _line_up() -> void:
	var race := RACES[running]
	game.prepare_ground.call(line.start.origin)
	for node in get_tree().get_nodes_in_group("cars"):  # the road is swept first
		if node != game.player.car and node != _ride.node and (node as Node3D).global_position.distance_to(line.start.origin) < 75.0 and not game.moorings.claim(node) and CarDelivery.bay_of(node).is_empty():
			node.queue_free()
	_max_cars = game.population.max_cars
	game.population.max_cars = mini(_max_cars, 9)
	var car := _her_car()
	var others: Array = race.rivals
	_set_down(car, others.size())  # she starts at the back
	game.player.rig.yaw = car.global_rotation.y
	for i in others.size():
		var rival := Car.create(others[i])
		var paints := rival.spec.paints
		rival.paint = paints[(i * 2 + 1) % paints.size()] if not paints.is_empty() else rival.paint
		game.add_child(rival)
		_set_down(rival, i)
		Occupant.seat(rival, CharacterModel.create(CharacterModel.random_look(game.population.rng, &"gang")))
		var driver: Node = BoatRacer.new() if rival is Boat else RaceDriver.new()
		driver.line = line
		driver.skill = race.skill * (1.05 - 0.05 * i)
		driver.lane = [0.5, -0.7, 0.0, 0.9, -0.3][i] * (5.0 if rival is Boat else 1.0)
		driver.her_progress = func() -> float: return _progress
		if driver is RaceDriver:
			driver.graph = game.graph
			driver.in_view = game.population._in_view
			driver.is_ready = game.dispatch.is_ready
		driver.name = NAMES[i]
		rival.add_child(driver)
		rival.set_meta(&"rival", NAMES[i])
		_rivals.append(rival)
		game.hud.rivals.append(rival)
		_drivers.append(driver)
	_marks = RaceMarks.new()
	_marks.line = line
	_marks.afloat = race.get("boat", false)
	game.add_child(_marks)
	_progress = 0.0
	_gate = 0
	_done.clear()
	_on_foot = 0.0
	_bell = 4
	clock = -COUNT
	_hold_all(true)


## The car she came in, mended enough to run if it was wrecked meanwhile.
func _her_car() -> Car:
	var player := game.player
	var car: Car = _ride.node if is_instance_valid(_ride.node) and not _ride.node.is_queued_for_deletion() and not _ride.node.wrecked else null
	if car == null:
		car = Car.create(_ride.type)
		car.paint = _ride.paint
		game.add_child(car)
		if not car is Boat:
			CarShop.fit(car, _ride.tyres)
		if not _ride.bay.is_empty():
			CarDelivery.link(car, _ride.bay)
		if not _ride.slip.is_empty():
			game.moorings.keep(car, _ride.slip)
		_ride.node = car
	car.health = maxf(car.health, _ride.health * car.spec.health)
	if player.car != car:
		if player.car:
			player.leave_car()
		player.enter_car(car)
	return car


## Two abreast behind the line, or in a row on the water.
func _set_down(car: Car, slot: int) -> void:
	var at := line.start
	if car is Boat:
		at = at * Transform3D(Basis.IDENTITY, Vector3((slot - 1.5) * 7.5, -car.spec.draft, 14.0 + 3.0 * (slot % 2)))
	else:
		var back := 7.0 + 7.0 * (slot / 2) + 3.0 * (slot % 2)
		var side: float = game.graph.roads[_first_road()].lane_width * 0.5 * (1.0 if slot % 2 == 0 else -1.0)
		at = _behind(back) * Transform3D(Basis.IDENTITY, Vector3(side, 0.35, 0))
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.global_transform = at
	car.reset_physics_interpolation()


func _first_road() -> int:
	return game.graph.nearest_road(line.start.origin).road


## A place on the road's middle some metres before the start line, following its bends.
func _behind(back: float) -> Transform3D:
	var near := game.graph.nearest_road(line.start.origin)
	var road := game.graph.roads[near.road]
	var ahead := game.graph.lane_transform(near.road, true, 0, near.along)
	var from_a := (-ahead.basis.z).dot(-line.start.basis.z) > 0.0
	var lane := game.graph.lane_transform(near.road, from_a, 0, (near.along if from_a else road.length - near.along) - back)
	return Transform3D(lane.basis, lane.origin - lane.basis.x * road.lane_width * 0.5)


## Engines may run but nobody moves until the horn.
func _hold_all(on: bool) -> void:
	for car: Car in _rivals + [game.player.car]:
		if is_instance_valid(car):
			car.axis_lock_linear_x = on
			car.axis_lock_linear_z = on
			car.axis_lock_angular_y = on
	for driver in _drivers:
		driver.set("waiting", on)


# ---- the race --------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_tend_starter(delta)
	if running == &"" or _busy or _marks == null or not is_instance_valid(_mission) or not _mission.running:
		game.hud.race = {}
		return
	clock += delta
	if clock < 0.0:
		var count := ceili(-clock)
		if count < _bell and count <= 3:
			_bell = count
			AudioDirector.play_at(&"buoy_bell", game.player.global_position + Vector3.UP * 2.0)
		game.hud.race = _board(_place(), str(count) if count <= 3 else "")
		return
	if clock - delta < 0.0:
		_hold_all(false)
		AudioDirector.play_at(&"horn_truck", line.start.origin + Vector3.UP * 3.0)
	_follow_her(delta)
	_follow_rivals()
	if not _mission.running:
		return
	game.hud.race = _board(_place(), "Go" if clock < 1.1 else "")


func _follow_her(delta: float) -> void:
	var player := game.player
	_on_foot = _on_foot + delta if player.car == null or player.car.wrecked else 0.0
	if _on_foot > (3.0 if player.car else AWAY):
		_mission.fail("Out of the race")
		return
	var gate := line.gates[_gate]
	# She cannot be further along than the next pair of marks, which she has to pass between.
	_progress = minf(line.find(player.global_position, _progress), gate.along)
	var local := (gate.at as Transform3D).affine_inverse() * player.global_position
	if player.car and absf(local.x) < gate.half + 1.5 and absf(local.z) < 6.0:
		_progress = gate.along
		_gate += 1
		if _gate >= line.gates.size():
			_cross("")
			_finish()
			return
		AudioDirector.play_ui(&"ui_waypoint")
		_marks.show_next(_gate)
	_mission.steps[0].at = line.gates[_gate].at.origin
	_mission.steps[0].goal = "Follow the marks: %d of %d" % [_gate + 1, line.gates.size()]


func _follow_rivals() -> void:
	for i in _drivers.size():
		var driver: Node = _drivers[i]
		if is_instance_valid(_rivals[i]) and _rivals[i].wrecked and not game.dispatch.is_ready.call(_rivals[i].global_position):
			_rivals[i].queue_free()  # nothing holds a wreck up out there
			continue
		if is_instance_valid(driver) and driver.finished and not _done.any(func(entry: Dictionary) -> bool: return entry.name == NAMES[i]):
			_cross(NAMES[i])
	if not _done.is_empty() and clock - _done[0].time > SLOWEST:
		_mission.fail("Too late. They have taken in the marks")


func _cross(name: String) -> void:
	_done.append({"name": name, "time": clock})


## Her place in the race as it stands.
func _place() -> int:
	var place := 1 + _done.size()
	for i in _drivers.size():
		var driver: Node = _drivers[i]
		if is_instance_valid(driver) and not driver.finished and is_instance_valid(_rivals[i]) and not _rivals[i].wrecked and _lead(driver.progress, _rivals[i]) > _lead(_progress, game.player):
			place += 1
	return place


## Metres past the start line. On the grid, before anyone has crossed it, those behind it count as less than nothing.
func _lead(progress: float, who: Node3D) -> float:
	return progress if progress > 3.0 else -(line.start.affine_inverse() * who.global_position).z


func _board(place: int, big: String) -> Dictionary:
	return {"place": PLACES[place - 1], "of": _rivals.size() + 1, "time": maxf(clock, 0.0), "best": game.profile.races.get(running, {}).get("best", 0.0),
		"lap": mini(int(_progress / line.lap_length) + 1, line.laps), "laps": line.laps, "big": big}


func _finish() -> void:
	var place := _done.size()
	var time := clock
	var won := prize(running, place)
	var old: Dictionary = game.profile.races.get(running, {})
	var best := minf(time, old.get("best", INF))
	var record: bool = not old.is_empty() and time < old.best
	game.profile.races[running] = {"best": best, "place": mini(place, old.get("place", 9)), "runs": old.get("runs", 0) + 1}
	_mission.reward = won
	_mission.set_meta(&"closing", ["%s of %d" % [PLACES[place - 1], _rivals.size() + 1], _mission.title,
		"%s%s" % [time_text(time), (", your best yet" if record else "") + (".  %s marks" % UiStyle.grouped(won) if won > 0 else ".  Nothing for %s" % PLACES[place - 1])]])
	_mission.raise_flag(&"finished")


static func time_text(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


## Rivals drive on and are cleared away with the traffic; the marks go at once.
func _clear() -> void:
	game.hud.race = {}
	if is_instance_valid(_marks):
		_marks.queue_free()
	_marks = null
	if _max_cars >= 0:
		game.population.max_cars = _max_cars
		_max_cars = -1
	_hold_all(false)
	for i in _rivals.size():
		var rival := _rivals[i]
		if not is_instance_valid(rival):
			continue
		if rival is Boat:
			game.moorings.let_go(rival)
		elif not _done.is_empty():
			game.population.cars.append(rival)
		else:
			rival.queue_free()
		if is_instance_valid(_drivers[i]):
			_drivers[i].finished = true
	game.hud.rivals.clear()
	_rivals.clear()
	_drivers.clear()


# ---- Quill -----------------------------------------------------------------------------------------------------------

## She stands by the start line while Ines is near and no race is on.
func _tend_starter(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not _has_courses():
		return
	_wait = 0.5
	var here := game.player.global_position
	if is_instance_valid(_starter):
		var spot := line_of(_starter_at).start.origin
		if spot.distance_to(here) > SEEN * 1.2:
			_starter.queue_free()
			_starter = null
		elif spot.distance_to(here) < 14.0:
			_starter.look_toward(here + Vector3.UP * 1.4)
		return
	for id in RACES:
		var start := line_of(id).start
		if RACES[id].get("boat", false) or start.origin.distance_to(here) > SEEN or not game.dispatch.is_ready.call(start.origin):
			continue
		var road := _first_road_of(id)
		var side: float = game.map.info[road].half_width + 0.7
		var at := start * Vector3(side, 1.5, 0)
		var ground := game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 5.0, 1))
		if ground.is_empty():
			continue
		_starter_at = id
		_starter = Cast.create(&"quill")
		game.add_child(_starter)
		_starter.global_position = ground.position
		_starter.look_at(ground.position - start.basis.x, Vector3.UP)
		_starter.move(0.0)
		return


func _first_road_of(id: StringName) -> int:
	return game.graph.nearest_road(line_of(id).start.origin).road
