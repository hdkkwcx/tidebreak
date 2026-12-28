class_name RaceCase
extends TestCase
## Shared set-up for the races of Skelmar: a whole world, and someone at the wheel for Ines.

const NIGHT := 23.0
const NOON := 11.0

var _world: PortMaren
var _save := ""


func _open(save: String, hour: float, at: Vector3) -> PortMaren:
	_save = save
	_wipe()
	PortMaren.alone = false
	_world = PortMaren.new()
	_world.game.director.save_path = save
	_world.game.profile.finished.assign(Story.ORDER)
	_world.game.profile.position = at
	add_child(_world)
	PortMaren.alone = true
	_world.day.hour = hour
	_world.day.weather.set_now(&"clear")
	_world.load_around(at)
	await physics_frames(40)
	return _world


func _close() -> void:
	_world.queue_free()
	await physics_frames(3)
	_wipe()


func _wipe() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(_save + suffix):
			DirAccess.remove_absolute(_save + suffix)


## Puts her at the start line in a car of some kind, or on foot, with money for any fee.
func _bring(id: StringName, kind: StringName) -> Car:
	var game := _world.game
	var start := game.races.line_of(id).start
	if game.player.car:
		game.player.leave_car()
	game.prepare_ground.call(start.origin)
	game.profile.money = 20000
	if kind == &"":
		game.player.place(start * Transform3D(Basis.IDENTITY, Vector3(12.6, 4.0, 0)))
		await physics_frames(130)
		return null
	var car := Car.create(kind)
	car.transform = start.translated(Vector3.UP * (0.4 if not car is Boat else -car.spec.draft))
	game.add_child(car)
	game.player.enter_car(car)
	await physics_frames(130)
	return car


## Enters a race and waits for the horn.
func _begin(id: StringName) -> bool:
	var races := _world.game.races
	check(races.offered() == id, "%s: %s is on offer" % [id, races.offered()])
	check(races.refusal(id) == "", "%s: refused, %s" % [id, races.refusal(id)])
	races.enter(id)
	for i in 1200:
		await physics_frames(1)
		if races.clock > 0.0 and races.running == id and not races._rivals.is_empty():
			return true
	check(false, "%s never starts" % id)
	return false


## Drives a whole race with a stand-in at her wheel and prints how it went. Fails if she or anyone else is held up for long.
func _drive(id: StringName, kind: StringName, skill := 0.92) -> void:
	await _bring(id, kind)
	var races := _world.game.races
	if not await _begin(id):
		return
	var car := _world.game.player.car
	var driver: Node = BoatRacer.new() if car is Boat else RaceDriver.new()
	driver.line = races.line
	driver.skill = skill
	driver.waiting = false
	driver.process_physics_priority = 10  # after Player, whose controls it replaces
	if driver is RaceDriver:
		driver.top = Races.course(id).get("pace", RaceDriver.STREET)
		driver.graph = _world.game.graph
		driver.tidy = true
	car.add_child(driver)
	var length := races.line.length
	var mission := _world.game.director.mission
	var rivals := races._rivals.duplicate()
	var drivers := races._drivers.duplicate()
	var times: Dictionary[String, float] = {}
	var behind: Dictionary[String, float] = {}
	var idle: Dictionary[Node, float] = {}
	var longest := 0.0
	var where := ""
	var missed := 0
	while races.running == id and is_instance_valid(mission) and mission.running:
		await physics_frames(12)
		if races.running == id and races._gate < races.line.gates.size():
			var gate := races.line.gates[races._gate]
			if driver.progress > gate.along - 3.0 and ((gate.at as Transform3D).affine_inverse() * car.global_position).z < -9.0:
				missed += 1
				_turn_back(driver, gate.along - 25.0)
		for entry in races._done:
			times[entry.name if entry.name != "" else "Ines"] = entry.time
		for who: Variant in rivals + [car]:
			if not is_instance_valid(who) or times.has((who as Car).get_meta(&"rival", "Ines")):
				continue
			idle[who] = idle.get(who, 0.0) + 0.1 if absf((who as Car).speed) < 1.0 and not (who as Car).freeze else 0.0
			if idle[who] > longest:
				longest = idle[who]
				where = "%s at %s" % [(who as Car).get_meta(&"rival", "Ines"), (who as Car).global_position.round()]
		for i in drivers.size():
			if is_instance_valid(drivers[i]) and races.running == id and not times.has(Races.NAMES[i]):
				behind[Races.NAMES[i]] = drivers[i].progress
	await physics_frames(5)
	var note: Dictionary = _world.game.profile.races.get(id, {})
	check(not note.is_empty(), "%s: she never finishes" % id)
	check(longest < 9.0, "%s: held up for %.0f s, %s" % [id, longest, where])
	var words: Array[String] = []
	for name: String in times:
		words.append("%s %s" % [name, Races.time_text(times[name])])
	for name: String in behind:
		if not times.has(name):
			words.append("%s %.0f m behind" % [name, length - behind[name]])
			check(length - behind[name] < length * 0.3, "%s: %s is only at %.0f of %.0f m" % [id, name, behind[name], length])
	check(missed < 3, "%s: she missed the marks %d times" % [id, missed])
	print("RACE %s, %.0f m, place %d: %s%s" % [id, length, note.get("place", 0), ", ".join(words), ", went back for marks %d times" % missed if missed else ""])


## Knocked wide, she can pass outside a pair of marks. A player sees that and turns round; the stand-in only knows the road ahead.
func _turn_back(driver: Node, along: float) -> void:
	var line: RaceLine = driver.line
	var car := driver.get_parent() as Car
	var spot := line.at(along)
	driver.progress = along
	driver.finished = false
	if driver is RaceDriver:
		driver._best = along
		driver._gate = 0
		driver._detour.clear()
		driver._path = line.points.slice(line.along.bsearch(along))
		spot = spot.translated(Vector3.UP * 0.4)
	else:
		spot.origin.y = car.global_position.y
	car.global_transform = spot
	car.linear_velocity = -spot.basis.z * 6.0
	car.angular_velocity = Vector3.ZERO
	car.reset_physics_interpolation()
