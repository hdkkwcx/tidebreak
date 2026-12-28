class_name CabShift
extends DriveShift
## Four fares in a cab of Kestrel's and back to the office. What is on the meter is always paid; the tip goes by how the ride
## felt. One passenger in three is out of the ordinary: in a hurry, asleep, forgets something, or runs off without paying.

const CARS: Array[StringName] = [&"taxi", &"estate", &"saloon", &"tourer"]  # by grade
const LIVERY := Color(0.86, 0.50, 0.07, 0.1)  # what is not a Parlour wears the firm's colour all the same
const FARES := 4
const ODD: Array[StringName] = [&"hurry", &"lost", &"asleep", &"runner"]
const PAR := 9.4  # metres per second a cab makes in town, all told
const PAR_FAR := 15.0  # and over the bridge
const STOP := 6.0  # seconds for getting in, and as many for getting out
const A_MINUTE := 100.0  # marks, before the grade
const METER := 0.66  # share of that on the meter
const TIP := 0.44  # share of that for the best of rides
const NEAR := 9.0  # metres from the mark that will do
const BOARDING := 1.3  # seconds from the kerb to the door
const LOOK_BACK := 60.0  # seconds before whoever forgot something is out of reach
const CHASE := 45.0
const GOT_AWAY := 70.0
const FRIENDS := 1.15  # Rafe gives friends the better fares
const CLEAN := 150  # and close friends this for a shift without a complaint
const SEA := &"landfall_garage"  # there is somewhere to drive to over there once this is on the map

var type := &"taxi"
var over_the_bridge := false
var fares: Array[Dictionary] = []  # name, odd, from, to, par, limit, look, item, back
var feel := RideFeel.new()
var clean := true
var rng := RandomNumberGenerator.new()
var left := 0.0  # seconds until it is late

var _part := &""
var _fare := {}
var _rider: CharacterModel
var _boarding := -1.0
var _from_kerb := Transform3D.IDENTITY
var _runner: Runner
var _woke := false
var _was_late := false
var _out := false  # they have had enough
var _said := 0.0
var _heard := 1.0  # how it felt when they last spoke up
var _clock := 0.0


## Someone who has not paid. Fast, but not for long.
class Runner extends Pedestrian:
	const TIRES := 9.0

	var chaser: Node3D
	var _ran := 0.0

	func _physics_process(delta: float) -> void:
		_ran += delta
		if mood != Mood.DOWN and chaser and global_position.distance_to(chaser.global_position) < 45.0:
			flee(chaser.global_position)
		super(delta)

	func _walk(way: Vector3, pace: float, delta: float) -> void:
		super(way, pace * (clampf(1.0 - (_ran - TIRES) * 0.05, 0.6, 1.0) if mood == Mood.FLEE else 1.0), delta)


static func has_bridge(game: Game) -> bool:
	return game.places.has(SEA) and game.profile.finished.has(Story.ORDER[-1])


func begin() -> void:
	kind = &"cab"
	scrap = "The cab is scrap. Rafe says nothing at all, which is worse"
	if fares.is_empty():
		rng.randomize()
		plan()
	var steps: Array[Dictionary] = []
	for i in fares.size():
		var fare := fares[i]
		steps.append({"goal": "Pick up %s in %s" % [fare.name, _where(fare.from.origin)], "kind": "flag", "flag": &"done", "part": &"pick", "fare": i, "at": fare.from.origin, "lines": [["Rafe", CabTalk.RADIO[(i + rng.randi() % 2 * 3) % CabTalk.RADIO.size()]]]})
		steps.append({"goal": "Drive %s to %s" % [fare.name, fare.title], "kind": "flag", "flag": &"done", "part": &"ride", "fare": i, "at": fare.to.origin, "lines": [[fare.name, fare.says]]})
		if fare.odd == &"lost":
			steps.append({"goal": "%s left %s. Take it back, or drive on" % [fare.name, CabTalk.LEFT[fare.item]], "kind": "flag", "flag": &"done", "part": &"back", "fare": i, "at": fare.back.origin})
		elif fare.odd == &"runner":
			steps.append({"goal": "Catch %s on foot, or drive on" % fare.name, "kind": "flag", "flag": &"done", "part": &"catch", "fare": i, "at": fare.to.origin, "lines": [["Ines", CabTalk.RUNS]]})
	var gate: Transform3D = game.map.interiors[&"cab_office"].door
	steps.append({"goal": "Take the cab back to Kestrel Cabs", "kind": "flag", "flag": &"done", "part": &"home", "fare": -1, "at": gate * Vector3(0, 0, -4.0)})
	bring(type, _stand(), Color.TRANSPARENT if type == &"taxi" else LIVERY)
	run("Kestrel Cabs", steps)


## Inside, nose to the street, unless something of hers is parked there.
func _stand() -> Transform3D:
	var gate: Transform3D = game.map.interiors[&"cab_office"].door
	var spot := gate * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 6.0))
	for other: Node3D in get_tree().get_nodes_in_group("vehicles").filter(func(one: Node) -> bool: return not one.has_meta(LENT)):
		var at := gate.affine_inverse() * other.global_position
		if absf(at.x) < 3.4 and at.z > -7.0 and at.z < 12.0 and absf(at.y) < 3.0:
			return kerb_before(&"cab_office")
	return spot


# ---- what the board has for her --------------------------------------------------------------------------------------

func plan() -> void:
	fares.clear()
	var home: Vector3 = (game.map.interiors[&"cab_office"].door as Transform3D).origin
	var at := home
	var count := 3 if over_the_bridge else FARES
	var odd := _odd_ones(count)
	for i in count:
		var from := game.jobs._kerb(at, 90.0, 240.0)
		var to := Transform3D.IDENTITY
		var title := ""
		var pace := PAR
		if over_the_bridge and i < 2:
			var place := game.jobs._address(game.places[SEA].origin if i == 0 else from.origin, 0.0 if i == 0 else 350.0, 1400.0 if i == 0 else 1300.0)
			place = place if place != &"" else SEA
			to = game.jobs._kerb_at(place)
			title = Places.title(place)
			pace = PAR_FAR if i == 0 else PAR
		elif i == count - 1:  # the last one lives round the corner
			to = _best(home, 70.0, 260.0, func(spot: Transform3D) -> float: return absf(from.origin.distance_to(spot.origin) - 520.0))
			pace = PAR_FAR if over_the_bridge else PAR
		else:  # not too far out, or the way back would take the evening
			to = _best(from.origin, 330.0, 620.0, func(spot: Transform3D) -> float: return maxf(spot.origin.distance_to(home) - 620.0, 0.0) + maxf(220.0 - spot.origin.distance_to(home), 0.0))
		var way: float = game.jobs._drive_length(from.origin, to.origin)
		var fare := {"name": _name(), "odd": odd[i], "from": from, "to": to, "title": title if title != "" else _where(to.origin), "look": rng.randi(),
			"par": game.jobs._drive_length(at, from.origin) / PAR + way / pace + STOP * 2.0, "limit": SideJobs._time_for(way, 12.5 if odd[i] == &"hurry" else pace * 0.92),
			"wait": SideJobs._time_for(game.jobs._drive_length(at, from.origin), PAR * 0.7) + 10.0}
		fare.says = CabTalk.one_of(CabTalk.ODD[odd[i]] if odd[i] != &"" else CabTalk.CHAT, rng)
		if game.town.book.feels(&"streets"):  # she has learnt the wall map today
			fare.limit = ceilf(fare.limit * 1.1)
			fare.wait = ceilf(fare.wait * 1.1)
		if odd[i] == &"asleep":
			fare.limit *= 1.6
		elif odd[i] == &"lost":
			fare.item = CabTalk.LEFT.keys()[rng.randi() % CabTalk.LEFT.size()]
			fare.back = game.jobs._kerb(to.origin, 110.0, 230.0)
		fares.append(fare)
		at = to.origin


## One in three over many shifts: one or two in every one. They take turns, so that a few shifts bring all of them.
func _odd_ones(count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	out.resize(count)
	var turn := game.town.book.count(&"odd_fares")
	var first := rng.randi() % count
	var many := 2 if count == FARES and rng.randf() < 0.34 else 1
	for i in many:
		out[(first + i * 2) % count] = ODD[(turn + i) % ODD.size()]
	return out


## Of a dozen kerbs, the one that suits best.
func _best(from: Vector3, near: float, far: float, miss: Callable) -> Transform3D:
	var best := Transform3D.IDENTITY
	var least := INF
	for i in 12:
		var spot := game.jobs._kerb(from, near, far)
		if miss.call(spot) < least:
			least = miss.call(spot)
			best = spot
	return best


func _name() -> String:
	for i in 20:
		var name := CabTalk.one_of(CabTalk.NAMES, rng)
		if not fares.any(func(fare: Dictionary) -> bool: return fare.name == name):
			return name
	return "Nobody"


func _where(at: Vector3) -> String:
	return Places.district(game.map.district_at(at))


# ---- on the road -----------------------------------------------------------------------------------------------------

func _on_step(_index: int, step: Dictionary) -> void:
	_part = step.part
	_fare = fares[step.fare] if step.fare >= 0 else {}
	_clock = 0.0
	match _part:
		&"pick":
			left = _fare.wait
			_boarding = -1.0
			_make_rider(game.jobs._pavement(_fare.from))
			if is_instance_valid(car):
				AudioDirector.play_on(&"cab_radio", car)
		&"ride":
			left = _fare.limit
			feel.watch(car)
			_woke = false
			_was_late = false
			_out = false
			_heard = feel.level
			_said = 6.0
		&"back":
			left = LOOK_BACK
			_make_rider(game.jobs._pavement(_fare.back))
			var next := fares.find(_fare) + 1
			if next < fares.size():
				game.hud.stops = [fares[next].from.origin]
		&"catch":
			left = CHASE
			_let_run()
		&"home":
			left = 0.0


func _watch(delta: float) -> void:
	_clock += delta
	_said -= delta
	left -= delta
	var step := mission.current()
	if step.is_empty():
		return
	match _part:
		&"pick": _watch_pick(step, delta)
		&"ride": _watch_ride(step, delta)
		&"back": _watch_back()
		&"catch": _watch_runner(step)
		&"home":
			step.at = _mark((game.map.interiors[&"cab_office"].door as Transform3D) * Vector3(0, 0, -4.0))
			if has_drawn_up((game.map.interiors[&"cab_office"].door as Transform3D) * Vector3(0, 0, -1.0), 13.0):
				_finish_up()
	if is_on():
		_show()


## Where the arrow points: at the cab, if she has wandered off from it.
func _mark(at: Vector3) -> Vector3:
	return at if is_aboard() or not is_instance_valid(car) else car.global_position


func _watch_pick(step: Dictionary, delta: float) -> void:
	step.at = _mark(_fare.from.origin)
	if _boarding < 0.0:
		if has_drawn_up(_fare.from.origin, NEAR) and is_instance_valid(_rider):
			_boarding = 0.0
			_rider.reparent(car)
			_from_kerb = _rider.transform
			GameAudio.door(car, true)
		return
	_boarding += delta
	var share := clampf(_boarding / BOARDING, 0.0, 1.0)
	var door := Vector3(car.body_size.x * 0.5 + 0.3, 0.05, car.spec.seat.z - 0.1)
	var way := door - _from_kerb.origin
	way.y = 0.0
	_rider.transform = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP) if way.length() > 0.1 else _from_kerb.basis, _from_kerb.origin.lerp(door, share))
	_rider.move(way.length() / BOARDING)
	if share >= 1.0:
		SideJobs.seat_beside(_rider, car)
		feel.level = clampf(1.0 + left * 0.006, 0.7, 1.0)  # whoever waited long gets in cross
		feel.tender = {&"hurry": 0.55, &"asleep": 1.7}.get(_fare.odd, 1.0)
		feel.knocks = 0
		mission.raise_flag(&"done")


func _watch_ride(step: Dictionary, delta: float) -> void:
	step.at = _mark(_fare.to.origin)
	var asleep: bool = _fare.odd == &"asleep" and not _woke
	if is_aboard():
		var minded := feel.step(delta)
		if asleep and feel.level < 0.6:
			_woke = true
			feel.tender = 1.0
			_say(_fare.name, CabTalk.WOKEN)
		elif not asleep and minded != &"" and feel.level < _heard - 0.13 and _said <= 0.0:
			_heard = feel.level
			_say(_fare.name, CabTalk.one_of(CabTalk.MINDS[minded], rng))
	elif game.player.global_position.distance_to(car.global_position) > 20.0:
		feel.wait(0.05 * delta)
	if left < 0.0:
		feel.wait((0.03 if _fare.odd == &"hurry" else 0.0 if asleep else 0.011) * delta)
		if not _was_late:
			_was_late = true
			if not asleep:
				_say(_fare.name, CabTalk.TOO_LATE if _fare.odd == &"hurry" else CabTalk.one_of(CabTalk.MINDS[&"late"], rng))
	if feel.level < 0.02 and not _out:
		_out = true
		_say(_fare.name, CabTalk.OUT_NOW)
	if _out:
		if absf(car.speed) < 1.2:
			clean = false
			_get_out()
			mission.raise_flag(&"done")
			if _fare.odd in [&"lost", &"runner"]:
				_fare.gone = true  # nothing left on the seat, and nothing to run from
		return
	if has_drawn_up(_fare.to.origin, NEAR):
		_arrive()


func _arrive() -> void:
	if feel.level < 0.6 or feel.knocks > 0:
		clean = false
	if _fare.odd == &"runner":
		mission.raise_flag(&"done")
		return
	var tip := clampf((feel.level - 0.4) / 0.5, 0.0, 1.0)
	var words := CabTalk.one_of(CabTalk.THANKS if tip > 0.8 else CabTalk.FAIR if tip > 0.2 else CabTalk.POOR, rng)
	if _fare.odd == &"hurry":
		tip = 0.0 if _was_late else 1.0 + tip
		words = CabTalk.TOO_LATE if _was_late else CabTalk.IN_TIME
	elif _fare.odd == &"asleep":
		tip *= 0.5 if _woke else 1.6
		words = CabTalk.POOR[1] if _woke else CabTalk.SLEPT
	pay(worth() * (METER + TIP * tip))
	AudioDirector.play_ui(&"ui_money")
	_say(_fare.name, words)
	_get_out()
	mission.raise_flag(&"done")


## What a fare is worth by the clock, before the grade.
func worth() -> float:
	return _fare.par / 60.0 * A_MINUTE * (FRIENDS if game.town.book.rank(&"rafe") >= TownBook.FRIEND else 1.0)


func _finish_up() -> void:
	if clean and game.town.book.rank(&"rafe") >= TownBook.CLOSE:
		earned += CLEAN
		game.profile.earn(CLEAN)
		_say("Rafe", "Not one complaint. There is something in the envelope, and I have not counted it.")
	mission.raise_flag(&"done")


# ---- those out of the ordinary ---------------------------------------------------------------------------------------

func _watch_back() -> void:
	if _fare.get("gone", false):
		_done_back()
		return
	mission.current().at = _mark(_fare.back.origin)
	if has_drawn_up(_fare.back.origin, NEAR):
		var book := game.town.book
		var given: StringName = CabTalk.GIVEN[book.add(&"returned") % CabTalk.GIVEN.size()]
		book.put(given)
		game.hud.note("In your bag", Goods.title(given))
		game.town.warm(&"rafe", 2)
		_say(_fare.name, CabTalk.one_of(CabTalk.BROUGHT, rng))
		_done_back()
		return
	var next := fares.find(_fare) + 1
	var on_the_way: bool = next < fares.size() and car.global_position.distance_to(fares[next].from.origin) < 45.0 and car.global_position.distance_to(_fare.back.origin) > 45.0
	if left < 0.0 or on_the_way:
		clean = false
		game.town.book.put(_fare.item)
		game.hud.note("In your bag", Goods.title(_fare.item))
		game.town.book.grow(&"rafe", -1)
		_say("Rafe", CabTalk.KEPT)
		_done_back()


func _done_back() -> void:
	game.hud.stops = []
	_drop_rider()
	mission.raise_flag(&"done")


## Out of the door and off, before she has the handbrake on.
func _let_run() -> void:
	if _fare.get("gone", false) or not is_instance_valid(_rider):
		return
	var model := _rider
	_rider = null
	feel.leave()
	model.get_parent().remove_child(model)
	model.transform = Transform3D.IDENTITY
	_runner = Runner.new()
	_runner.rng.seed = rng.randi()
	_runner.model = model
	_runner.town = game.population
	_runner.chaser = game.player
	_runner.position = car.global_transform * Vector3(car.body_size.x * 0.5 + 1.1, 0.3, 0.2)
	game.add_child(_runner)
	_runner.flee(car.global_position)
	GameAudio.door(car, true)


func _watch_runner(step: Dictionary) -> void:
	if not is_instance_valid(_runner):
		mission.raise_flag(&"done")
		return
	step.at = _runner.global_position
	var away := game.player.global_position.distance_to(_runner.global_position)
	if _runner.mood == Pedestrian.Mood.DOWN:
		clean = false
		_say("Rafe", CabTalk.HURT)
		game.town.book.grow(&"rafe", -1)
	elif game.player.car == null and away < 1.7:
		pay(worth() * (METER + TIP) * 1.1)
		AudioDirector.play_ui(&"ui_money")
		_say(_fare.name, CabTalk.CAUGHT)
	elif left < 0.0 or away > GOT_AWAY:
		pay(worth() * METER * 0.5)
		_say("Rafe", CabTalk.LET_GO)
	else:
		return
	_see_off()
	mission.raise_flag(&"done")


## They become one of the crowd.
func _see_off() -> void:
	if is_instance_valid(_runner):
		_runner.chaser = null
		game.population.people.append(_runner)
	_runner = null


# ---- people and words ------------------------------------------------------------------------------------------------

func _say(who: String, text: String) -> void:
	_said = 7.0
	Events.message.emit("%s: %s" % [who, text], 4.0)
	if who == "Rafe" and is_instance_valid(car):
		AudioDirector.play_on(&"cab_radio", car)


func _make_rider(at: Transform3D) -> void:
	_drop_rider()
	var looks := RandomNumberGenerator.new()
	looks.seed = _fare.look
	_rider = CharacterModel.create(CharacterModel.random_look(looks, [&"civilian", &"civilian", &"office", &"dockworker"][_fare.look % 4]))
	game.add_child(_rider)
	_rider.global_transform = at
	_rider.move(0.0)


## Out at the kerb and away down the pavement, like anybody else.
func _get_out() -> void:
	feel.leave()
	if not is_instance_valid(_rider):
		return
	var model := _rider
	_rider = null
	model.get_parent().remove_child(model)
	game.population.turn_out(car, model, true)
	GameAudio.door(car, false)


## For pictures: goes on at a step as if everything before it had been driven.
func skip_to(index: int) -> void:
	if mission.steps[index].part != &"pick":
		mission.begin(maxi(mission.steps.find_custom(func(step: Dictionary) -> bool: return step.part == &"pick" and step.fare == mission.steps[index].fare), 0))
		SideJobs.seat_beside(_rider, car)
	mission.begin(index)


func _drop_rider() -> void:
	if is_instance_valid(_rider):
		_rider.queue_free()
	_rider = null


func _show() -> void:
	var shown := {"title": "Kestrel Cabs", "left": maxf(left, 0.0), "right": "%d marks" % earned}
	if not _fare.is_empty():
		shown.title = "Fare %d of %d" % [fares.find(_fare) + 1, fares.size()]
	match _part:
		&"ride":
			shown.gauge = feel.level
			shown.gauge_name = _fare.name
			shown.gauge_words = "Asleep" if _fare.odd == &"asleep" and not _woke else feel.in_words()
		&"pick": shown.under = "%s is waiting" % _fare.name if left > 0.0 else "%s has looked at the clock twice" % _fare.name
		&"back": shown.under = "The next fare is marked as well"
		&"catch": shown.under = "%s has not paid" % _fare.name
		&"home":
			shown.erase("left")
			shown.under = "Every fare is done"
	game.hud.shift = shown


func _clear() -> void:
	feel.leave()
	if is_instance_valid(_rider) and _rider.get_parent() == car:
		_get_out()  # given up on the way: they walk from here
	_drop_rider()
	_see_off()
