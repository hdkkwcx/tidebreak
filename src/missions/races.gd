class_name Races
extends Node
## Five street races and one on the water. Quill waits at each start line; she takes the fee, and the best three are paid.
## Skelmar has seven of its own (see SkelmarRaces), which open once that island is there.
##
## A race runs as a mission with one step, so the phone, the retry and the notes work as for any other job.

## The streets are being cleared behind the curtain. `meets`: Callable(car) -> bool, whether a vehicle would be in the way. Whoever
## has vehicles out that Population does not know takes those back, each in its own way.
signal clearing(meets: Callable)
signal roads_taken  ## a race on Skelmar has taken its roads, or given them back; see `holds`

const REACH := 13.0  # from the start line, for her car
const QUAY := 17.0  # the same for someone on the quay, above a line on the water
const SEEN := 130.0  # Quill stands there while she is this near
const SLOWEST := 60.0  # seconds after the winner before the marks are taken in
const AWAY := 14.0  # seconds she may be out of her car
const HALVED := 0.5  # share of the prize once she has won
const COUNT := 3.6  # seconds from the grid to the start
const NARROW := 60.0  # metres of a narrow start before anyone can overtake
const SWEPT := 75.0  # metres round the start line in which nothing stays
const TAIL := 12.0  # metres past a junction at which a racer is out of its way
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
var _to_pass: Dictionary[int, float] = {}  # junctions that side roads still have to leave free -> how far along the course they are
var _progress := 0.0
var _gate := 0
var _ride := {}  # her car as it came to the line, to race again in
var _on_foot := 0.0
var _starter: CharacterModel
var _starter_at := &""
var _greeted := false
var _busy := false  # behind the curtain
var _bell := 4
var _wait := 0.0
var _max_cars := -1
var _to_plan: Array[StringName] = []  # courses still to be laid, one a tick
var _closed: Array[int] = []  # roads that traffic keeps out of while the race is on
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
	if game.map is Atlas:
		(game.map as Atlas).grown.connect(func() -> void: _to_plan.assign(SkelmarRaces.RACES.keys()))


func _exit_tree() -> void:
	if is_instance_valid(_mission) and not _mission.is_inside_tree():
		_mission.free()


static func place_of(id: StringName) -> StringName:
	return StringName("race_" + id)


## False on the proving grounds, which have none of the streets the races run through.
func _has_courses() -> bool:
	return game.map != null and game.map.names.has("K1")


## What is written down about a race of either island.
static func course(id: StringName) -> Dictionary:
	for races: Dictionary in [RACES, SkelmarRaces.RACES, SollenRaces.RACES]:
		if races.has(id):
			return races[id]
	return {}


static func lay(map: WorldMap, race: Dictionary) -> RaceLine:
	if race.get("boat", false):
		return RaceLine.by_sea(race.buoys, race.laps, race.get("half", 11.0), race.get("open", false))
	var laid := RaceLine.by_road(map, race.route, race.laps, race.get("half", 9.0))
	return laid.eased() if race.has("starter") else laid  # Port Maren's lines stay as the times on them were driven


## The races there are now: Skelmar's follow Port Maren's once their courses are laid.
func known() -> Array[StringName]:
	var out: Array[StringName] = RACES.keys()
	for id: StringName in SkelmarRaces.RACES.keys() + SollenRaces.RACES.keys():
		if _lines.has(id):
			out.append(id)
	return out


## Everybody stands on the grid, behind the curtain or in front of it.
func line_is_set() -> bool:
	return _marks != null


func line_of(id: StringName) -> RaceLine:
	if not _lines.has(id):
		_lines[id] = lay(game.map, course(id))
	return _lines[id]


## Races won on the island a race belongs to: each starter counts only their own.
func wins(like: StringName = &"quay_dash") -> int:
	for races: Dictionary in [RACES, SkelmarRaces.RACES, SollenRaces.RACES]:
		if races.has(like):
			return races.keys().filter(is_won).size()
	return 0


func is_won(id: StringName) -> bool:
	return game.profile.races.get(id, {}).get("place", 9) == 1


## Whether a road belongs to the race that is on now.
func holds(road: int) -> bool:
	return _closed.has(road)


func prize(id: StringName, place: int) -> int:
	var prizes: Array = course(id).prizes
	if place > prizes.size():
		return 0
	return int(prizes[place - 1] * (HALVED if game.profile.races.get(id, {}).get("place", 9) == 1 else 1.0))


## The race whose start line she is at, or an empty name.
func offered() -> StringName:
	if not _has_courses() or running != &"" or game.director.mission or game.player.health.dead:
		return &""
	for id in known():
		if line_of(id).start.origin.distance_to(game.player.global_position) < (QUAY if course(id).has("loan") else REACH):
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
	var race := course(id)
	var car := game.player.car
	var lent: bool = race.has("loan") and not car is Boat
	if car is Aircraft:
		return "Come back on the ground"
	if race.get("boat", false) and not car is Boat and not lent:
		return "Come back in a boat"
	if not race.get("boat", false) and (car == null or car is Boat):
		return "Come back in a car"
	if not race.get("boat", false) and car is Bike:
		return "Come back in a car. They do not race against two wheels"
	if not lent and CarShop.is_lent(car):
		return "That one is not yours to race"
	if not lent and (car.wrecked or car.health < car.spec.health * 0.3):
		return "Not in that. It is half a wreck"
	if game.heat.level > 0:
		return "Not with the constables on your tail"
	if closed_now(id) != "":
		return closed_now(id)
	if wins(id) < race.get("needs", 0):
		return "Win %d other races first" % race.needs
	if game.profile.money < race.fee:
		return "The fee is %d marks" % race.fee
	return ""


## Why nobody can race here at this hour, or an empty text: the bridge, the trams or the tide are against it.
func closed_now(id: StringName) -> String:
	var race := course(id)
	var hour := game.profile.hour
	if race.has("hours") and fposmod(hour - race.hours.x, 24.0) >= fposmod(race.hours.y - race.hours.x, 24.0):
		return race.closed if race.has("closed") else "The trams are running. Come back between %s and %s" % [UiStyle.clock(race.hours.x), UiStyle.clock(race.hours.y)]
	if race.has("dry"):
		var opens := Causeways.dry_from(hour, race.dry)
		if opens != hour:
			return "The tide is too high, or soon will be. Come back at %s" % UiStyle.clock(opens)
	for road in line_of(id).roads:
		if game.graph.shut.has(road) and not holds(road) and not race.has("dry"):
			return "The road is closed"
	return ""


func enter(id: StringName) -> void:
	if offered() != id or refusal(id) != "":
		return
	running = id
	line = line_of(id)
	_mission = Mission.new()
	_mission.id = place_of(id)
	_mission.title = course(id).title
	_mission.steps.assign([{"goal": "Follow the marks", "kind": "flag", "flag": &"finished", "at": line.gates[0].at.origin}])
	_mission.step_started.connect(func(_index: int, _step: Dictionary) -> void: _to_the_grid())
	_mission.failed.connect(func(_reason: String) -> void: _clear())
	_mission.tree_exiting.connect(func() -> void:
		_clear()
		running = &"")
	_ride = _describe(game.player.car) if game.player.car is Boat or not course(id).has("loan") else _loan(course(id).loan)
	game.director.run(_mission)


## Her car or boat as it is now, to be made again if she wants another go.
func _describe(car: Car) -> Dictionary:
	var note := CarShop.describe(car)
	note.node = car
	note.bay = CarDelivery.bay_of(car)
	note.slip = Moorings.slip_of(car)
	return note


## A boat for someone who came without one, written down like one of hers. It is made on the grid.
func _loan(kind: StringName) -> Dictionary:
	var boat := Car.create(kind)
	var note := _describe(boat)
	boat.free()
	note.node = null
	return note


# ---- the start -------------------------------------------------------------------------------------------------------

## Draws a curtain, clears the road and lines everyone up behind it.
func _to_the_grid() -> void:
	var race := course(running)
	var starter := String(race.get("starter", &"quill")).capitalize()
	var late := closed_now(running)  # another go may come too late
	if late != "" or not game.profile.spend(race.fee):
		Events.message.emit("%s: %s." % [starter, late if late != "" else "The fee is %d marks. Come back when you have it" % race.fee], 4.0)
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
	var race := course(running)
	game.prepare_ground.call(line.start.origin)
	_to_pass = line.passes(game.graph)
	clearing.emit(_meets)
	if not RACES.has(running):
		_close_roads()
	for junction in _to_pass:
		game.graph.raced[junction] = line.roads
	for node in get_tree().get_nodes_in_group("vehicles"):  # the road is swept first
		if node != game.player.car and node != _ride.node and (node as Node3D).global_position.distance_to(line.start.origin) < SWEPT and not game.moorings.claim(node) and CarDelivery.bay_of(node).is_empty():
			node.queue_free()
	_max_cars = game.population.max_cars
	game.population.max_cars = mini(_max_cars, 9)
	var car := _her_car()
	var others: Array = race.rivals.duplicate()
	if car.spec.id == &"dunlin" and not race.has("loan"):  # nothing else keeps up with one, so somebody brings another
		others[others.find(&"gannet")] = &"dunlin"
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
		driver.lane = [0.5, -0.7, 0.0, 0.9, -0.3][i] * (race.get("spread", 5.0) as float if rival is Boat else 1.0)
		driver.her_progress = func() -> float: return _progress
		if driver is RaceDriver:
			driver.top = race.get("pace", RaceDriver.STREET)
			driver.graph = game.graph
			driver.tidy = not RACES.has(running)
			if race.get("narrow", false):
				driver.in_file = NARROW
				driver.late = 0.35 * i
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
		car.transform = line.start  # she is where it is, and must not be thought to have fallen out of the world
		game.add_child(car)
		if not car is Boat:
			CarShop.equip(car, _ride)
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
	var race := course(running)
	if car is Boat and race.has("spread"):
		at = at * Transform3D(Basis.IDENTITY, Vector3(race.spread * (1.0 if slot % 2 == 0 else -1.0), -car.spec.draft, 7.0 + 11.0 * (slot / 2) + 4.0 * (slot % 2)))
	elif car is Boat:
		at = at * Transform3D(Basis.IDENTITY, Vector3((slot - 1.5) * 7.5, -car.spec.draft, 14.0 + 3.0 * (slot % 2)))
	else:
		var narrow: bool = race.get("narrow", false)
		var back := 5.0 + 6.4 * slot if narrow else 7.0 + 7.0 * (slot / 2) + 3.0 * (slot % 2)
		var side: float = (0.8 if narrow else game.graph.roads[_first_road()].lane_width * 0.5) * (1.0 if slot % 2 == 0 else -1.0)
		at = (_behind(back) if line.run_up.is_empty() else line.behind(back)) * Transform3D(Basis.IDENTITY, Vector3(side, 0.35, 0))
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
	for car: Variant in _rivals + [game.player.car]:  # untyped, as a wreck may have been taken away
		if is_instance_valid(car):
			car.axis_lock_linear_x = on
			car.axis_lock_linear_z = on
			car.axis_lock_angular_y = on
	for driver in _drivers:
		if is_instance_valid(driver):
			driver.set("waiting", on)


## On Skelmar nobody else drives along the course while the race is on: no new traffic is put there or turns into it, and what is
## on it now goes, behind the curtain. BridgeGates, Causeways and TramService ask `holds` what to leave alone.
func _close_roads() -> void:
	for road in line.roads:
		if not game.graph.shut.has(road):
			game.graph.shut_road(road, true)
		_closed.append(road)
	roads_taken.emit()
	game.population._surveyed_at = Vector3.INF
	# Without a type: a loop with one stops with an error at something that was deleted a moment before.
	for car: Variant in game.population.cars.duplicate():
		if is_instance_valid(car) and car.driver == null and (is_on(car.global_position, 9.0) or _drives_in(car)):
			game.population.cars.erase(car)
			car.queue_free()
	for person: Variant in game.population.people.duplicate():
		if is_instance_valid(person) and is_on(person.global_position, 3.2):
			game.population.people.erase(person)
			person.queue_free()
	if game.heat.level == 0:  # after a chase they stand where they were
		for constable: Variant in game.dispatch.constables.duplicate():
			if is_instance_valid(constable) and is_on(constable.global_position, 3.2):
				game.dispatch.constables.erase(constable)
				constable.queue_free()


## Whether a car is about to come over the course: too far on to wait at the side road's line, it would be there when the horn sounds.
## One with a siren waits nowhere, so its whole way counts.
func _drives_in(car: Car) -> bool:
	return car.get_children().any(func(one: Node) -> bool:
		return one is TrafficDriver and (one as TrafficDriver).goes_over(_to_pass) or one is ServiceDriver and (one as ServiceDriver).comes_by(is_on.bind(9.0)))


## Whether a vehicle that nobody of hers drives would be in the way, on the grid or on a course that is closed for the race.
func _meets(car: Car) -> bool:
	if car == game.player.car or car.driver != null or car == _ride.node:
		return false
	return car.global_position.distance_to(line.start.origin) < SWEPT or not RACES.has(running) and (is_on(car.global_position, 9.0) or _drives_in(car))


## Whether a place lies within some metres of the course.
func is_on(at: Vector3, reach: float) -> bool:
	for i in range(1, line.points.size()):
		if line.points[i].distance_squared_to(at) < 900.0 and Geometry3D.get_closest_point_to_segment(at, line.points[i - 1], line.points[i]).distance_to(at) < reach:
			return true
	return false


# ---- the race --------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _to_plan.is_empty():
		var next: StringName = _to_plan.pop_front()
		game.places[place_of(next)] = line_of(next).start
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
	_open_side_roads()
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


## Whoever waits in a side road may go once the last racer is through for the last time.
func _open_side_roads() -> void:
	var last := _progress
	for i in _drivers.size():
		var driver: Node = _drivers[i]
		if is_instance_valid(driver) and not driver.finished and is_instance_valid(_rivals[i]) and not _rivals[i].wrecked:
			last = minf(last, driver.progress)
	for junction: int in _to_pass.keys():
		if last > _to_pass[junction] + TAIL:
			_to_pass.erase(junction)
			game.graph.raced.erase(junction)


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
	return {"place": PLACES[mini(place, PLACES.size()) - 1], "of": _rivals.size() + 1, "time": maxf(clock, 0.0), "best": game.profile.races.get(running, {}).get("best", 0.0),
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
	for junction in _to_pass:
		game.graph.raced.erase(junction)
	_to_pass.clear()
	for road in _closed:
		game.graph.shut_road(road, false)
	if not _closed.is_empty():
		_closed.clear()
		roads_taken.emit()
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


# ---- Quill and Brack -----------------------------------------------------------------------------------------------------------

## The starter stands by the line while Ines is near.
func _tend_starter(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not _has_courses():
		return
	_wait = 0.5
	for id in SollenRaces.RACES:
		if game.field and not _lines.has(id) and game.profile.finished.has(SollenRaces.RACES[id].after):
			game.places[place_of(id)] = line_of(id).start
	var here := game.player.global_position
	if is_instance_valid(_starter):
		var spot := line_of(_starter_at).start.origin
		if spot.distance_to(here) > SEEN * 1.2:
			_starter.queue_free()
			_starter = null
			_greeted = false
		elif spot.distance_to(here) < 18.0:
			_starter.look_toward(here + Vector3.UP * 1.4)
			var race := course(_starter_at)
			if race.has("hello") and not _greeted and game.director.mission == null:
				_greeted = true
				Events.message.emit("%s: %s" % [String(race.starter).capitalize(), race.hello], 5.0)
		return
	for id in known():
		var start := line_of(id).start
		var race := course(id)
		if race.get("boat", false) and not race.has("aside") or start.origin.distance_to(here) > SEEN or not game.dispatch.is_ready.call(start.origin):
			continue
		var side: float = race.aside if race.has("aside") else game.map.info[_first_road_of(id)].half_width + 0.7
		var at := start * Vector3(side, 1.5 if not race.get("boat", false) else 4.5, 0)  # the quay stands above the water
		var ground := game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 5.0, 1))
		if ground.is_empty():
			continue
		_starter_at = id
		_starter = Cast.create(race.get("starter", &"quill"))
		game.add_child(_starter)
		_starter.global_position = ground.position
		_starter.look_at(ground.position - start.basis.x * signf(side), Vector3.UP)
		_starter.move(0.0)
		return


func _first_road_of(id: StringName) -> int:
	return game.graph.nearest_road(line_of(id).start.origin).road
