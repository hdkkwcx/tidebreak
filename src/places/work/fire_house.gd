class_name FireHouse
extends TownPart
## Ashworks Fire House: the bell, the brass, the pole nobody uses, and the Bellman in its bay. It stands there whenever Ines comes
## near, and whoever drives it out without being asked has stolen it.

const PLACE := &"fire_house"
const HOST := &"coyle"
const BAY_Z := 6.6  # its middle, in room space; its nose looks out at the street
const COMES := 95.0  # metres from the gate at which the engine is put there
const GOES := 150.0
const BRASS := 20
const DRESSING := 30
const HEALS := 60.0
const POLE := ["The brass is dull at the height of a hand, and bright above it. Nobody has come down it since the photographs.",
	"There is a hole in the ceiling, and over the hole somebody keeps their bicycle.",
	"A card hangs from it: 'Do NOT.' Under that, in pencil: 'It was ONE time.'"]

var engine: Car  # in the bay, off duty

var _wait := 0.0


func fit(rooms: Dictionary) -> void:
	if not rooms.has(PLACE):
		return
	var half: float = rooms[PLACE].size.x * 0.5
	town._spot(PLACE, [9.6, 5.4, 9.6, 7.4], town._served.bind(PLACE, "Talk to Captain Coyle"), town._talk.bind(HOST), 1.1)
	town._spot(PLACE, [7.3, 5.45, 7.3, 6.5], _bell_words, _ring, 0.9)
	town._spot(PLACE, [half - 0.95, 3.2, half, 3.2], _brass_words, _polish, 0.9)
	town._spot(PLACE, [half - 0.95, 9.7, half, 9.7], _dressing_words, _dress, 0.9)
	town._spot(PLACE, [-5.2, 10.7, -5.2, 12.0], town._always.bind("Look up the pole"), _look_up, 0.9)
	town._spot(PLACE, [-9.6, 15.6, -9.6, 17.0], town._always.bind("Look at the lockers"), _look_at_lockers, 0.9)
	town._spot(PLACE, [8.0, 11.35, 8.0, 12.4], town._always.bind("Sit down at the long table"), town._sit.bind(PLACE, Vector3(8.0, 0.0, 12.0), 180.0), 0.7)


func bay() -> Transform3D:
	return (game.map.interiors[PLACE].door as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, BAY_Z))


# ---- shifts ----------------------------------------------------------------------------------------------------------

func rows(who: StringName) -> Array:
	if who != HOST:
		return []
	var idle := game.director.mission == null and town.drive == null
	var left := Careers.to_next(town.book, &"fire")
	return [
		Town._row("Take a shift", "%s. Two calls with the Bellman%s." % [Careers.title(town.book, &"fire"), ". %d more to the next grade" % left if left > 0 else ""],
			"About five minutes" if idle else "You have a job in hand", func() -> String:
				begin.call_deferred()
				return "", idle),
		Town._row("A dressing", "Boiled linen, brown stuff that stings, and no questions.", _price_words(), func() -> String:
				_dress.call_deferred()
				return "", _can_dress()),
	]


func begin() -> void:
	await town.talk_over()
	if game.director.mission or town.drive:
		return
	_tend_engine()
	var shift := FireShift.from(PLACE, bay(), engine)
	shift.ended.connect(_on_ended)
	engine = null
	town.begin_drive(shift)


func _on_ended(shift: DriveShift, finished: bool) -> void:
	if finished:
		var out := (shift as FireShift).results.filter(func(one: Dictionary) -> bool: return one.share > FireShift.LOST_SHARE).size()
		town.warm(HOST, 2 if out == FireShift.CALLS else 1)
	if is_instance_valid(shift.car) and not shift.car.wrecked and _is_home(shift.car):
		_take_back.call_deferred(shift.car)


## Back in its bay it belongs to the house again, not to the street.
func _take_back(car: Car) -> void:
	if is_instance_valid(car) and engine == null:
		game.population.cars.erase(car)
		engine = car
		if car.has_meta(&"lent"):  # a mark of the shifts: it is no longer out on loan
			car.remove_meta(&"lent")


func _is_home(car: Car) -> bool:
	return car.global_position.distance_to(bay().origin) < 4.5


func _bell_words() -> Array:
	return [&"interact", "Ring the bell and take a shift"] if game.director.mission == null and town.drive == null and town.is_open.call(PLACE) and not town.is_busy() else []


func _ring() -> void:
	begin()


# ---- the engine in its bay -------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or game.map == null or not game.map.interiors.has(PLACE):
		return
	_wait = 0.5
	if not is_instance_valid(engine):
		engine = null
	if engine and (engine.driver != null or engine.wrecked or not _is_home(engine)):
		if engine.driver == game.player:
			Events.message.emit("Coyle: That is NOT a taxi!", 3.5)
		game.population.cars.append(engine)
		engine = null
	var away := game.player.global_position.distance_to(bay().origin)
	if engine and away > GOES:
		engine.queue_free()
		engine = null
	elif engine == null and away < COMES and away > 12.0:
		_tend_engine()


## Puts it there if the ground is there, nobody has it out and nothing stands in its place.
func _tend_engine() -> void:
	if engine or town.drive is FireShift or not game.dispatch.is_ready.call(bay().origin):
		return
	for node in get_tree().get_nodes_in_group("vehicles"):
		if (node as Node3D).global_position.distance_to(bay().origin) < 6.0:
			return
	engine = Car.create(&"fire_engine")
	engine.handbrake = true
	engine.transform = bay().translated(Vector3.UP * 0.25)
	game.add_child(engine)
	Interiors.light_up(engine)


# ---- the rest of the room --------------------------------------------------------------------------------------------

func _brass_words() -> Array:
	if town.is_busy() or not town.is_open.call(PLACE) or town.book.done_today(&"brass") or game.director.mission:
		return []
	return [&"interact", "Polish the brass for %d marks" % BRASS]


func _polish() -> void:
	if not await town.hold(4.5, &"Interact") or not town.book.once_today(&"brass"):
		return
	game.profile.earn(BRASS)
	AudioDirector.play_ui(&"ui_money")
	town.warm(HOST, 2)
	Events.message.emit(["Coyle: I can see my face in that. I had hoped for a better one.", "Coyle: Both sides. Nobody ever does both sides.", "Coyle: It will be black again by Thursday. That is not the point of it."][town.book.add(&"brass_all") % 3], 4.0)


func _price() -> int:
	return 0 if town.book.rank(HOST) >= TownBook.CLOSE else DRESSING


func _price_words() -> String:
	if game.player.health.current >= game.player.health.maximum - 0.5:
		return "Nothing to dress"
	return "On the house" if _price() == 0 else str(_price())


func _can_dress() -> bool:
	return game.player.health.current < game.player.health.maximum - 0.5 and game.profile.money >= _price()


func _dressing_words() -> Array:
	if town.is_busy() or not town.is_open.call(PLACE) or game.player.health.current >= game.player.health.maximum - 0.5:
		return []
	if not _can_dress():
		return [&"", "A dressing is %d marks" % _price()]
	return [&"interact", "Have it dressed" + ("" if _price() == 0 else " for %d marks" % _price())]


func _dress() -> void:
	await town.talk_over()
	if not _can_dress() or not await town.hold(2.6, &"Interact") or not game.profile.spend(_price()):
		return
	game.player.health.heal(HEALS)
	AudioDirector.play_at(&"cloth", game.player.global_position + Vector3.UP)
	Events.message.emit("Coyle: Hold still. It only stings if you are alive.", 3.5)


func _look_up() -> void:
	Events.message.emit(POLE[town.book.add(&"pole") % POLE.size()], 5.5)
	town.warm(HOST, 1, &"pole")


func _look_at_lockers() -> void:
	var done := Careers.done(town.book, &"fire")
	Events.message.emit("The sixth locker has no name on it, and a mouse's worth of biscuit." if done == 0
		else "The sixth locker says INES, on tape, in capitals. The tape is crooked." if done < Careers.FROM[2]
		else "The sixth locker says INES in paint. Somebody has put a new hook in it.", 5.0)
