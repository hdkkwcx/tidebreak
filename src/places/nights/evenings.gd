class_name Evenings
extends TownPart
## Friends in the evening. AfterHours says who sits where and when; this seats them while Ines is about, lets her talk to
## them there, and gives the two of them an hour together. Someone she hardly knows goes past unnoticed.

const APPEAR := 70.0
const LEAVE := 95.0
const UNSEEN := 9.0  # nobody sits down before her eyes
const HAIL := 4.5
const WARMTH := 3  # what an evening together adds, once a day
const LEAP := 0.2  # hours: the clock has been moved, behind a dark curtain

var talk := HostScreen.new()
var people: Dictionary[StringName, Pedestrian] = {}

var _wait := 0.0
var _clock := -1.0
var _hailed := {}  # who -> the day on which they called out to her
var _together := false


func _ready() -> void:
	add_child(talk)
	talk.rows = _rows
	talk.closed.connect(town._save)


func fit(rooms: Dictionary) -> void:
	for place: StringName in AfterHours.SEATS:
		if not rooms.has(place):
			continue
		for seat: StringName in AfterHours.SEATS[place]:
			var one: Dictionary = AfterHours.SEATS[place][seat]
			town._spot(place, [one.stand[0], one.stand[1], one.sits[0], one.sits[2]], _words.bind(place, seat), _talk.bind(place, seat), 0.8)


func is_busy() -> bool:
	return _together


## Those who are out tonight, for what they might see.
func everyone() -> Array:
	return people.values().filter(func(one: Variant) -> bool: return is_instance_valid(one))


# ---- where they are to be met ----------------------------------------------------------------------------------------

## "Monday and Thursday at the Pilot's Rest, from 22:30". The club is not named to somebody who may not go in.
func told(who: StringName) -> String:
	var out: Array[String] = []
	for one: Array in AfterHours.PLAN[who]:
		var welcome: bool = one[1] != &"basalt" or (town.part(BasaltRoom) as BasaltRoom).is_welcome()
		out.append("%s from %s %s" % [DailyLife.DAYS[one[0]], Doors.clock(one[3]), "at %s" % AfterHours.NAMES[one[1]] if welcome else "behind a door with no name on it"])
	return ", ".join(out) + "."


func rows(who: StringName) -> Array:
	if not AfterHours.PLAN.has(who) or town.book.rank(who) < TownBook.FRIEND:
		return []
	return [Town._row("Ask about the evenings", "Where one goes when the shop is shut.", "", func() -> String: return "%s %s" % [AfterHours.WORDS[who].tells, told(who)])]


# ---- seating them ----------------------------------------------------------------------------------------------------

func _due(who: StringName) -> Dictionary:
	if town.book.rank(who) < TownBook.FRIEND or town.book.feels(StringName("cross_" + who)):
		return {}
	var there := AfterHours.out(who, game.profile.day, game.profile.hour)
	return {} if there.is_empty() or town.is_shut.call(there.place) or not game.map.interiors.has(there.place) else there


func _at(place: StringName, spot: Array) -> Transform3D:
	return town._seat(place, Vector3(spot[0], spot[1], spot[2]), spot[3])


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or game.map == null:
		return
	_wait = 0.25
	var now := town.book.now()
	var dark := absf(now - _clock) > LEAP and _clock >= 0.0
	_clock = now
	var here := game.player.global_position
	var within := game.map.interior_at(here)
	for who: StringName in AfterHours.PLAN:
		var there := _due(who)
		var person: Pedestrian = people.get(who) if is_instance_valid(people.get(who)) else null
		if person == null:
			people.erase(who)
			if not there.is_empty():
				_perhaps_seat(who, there, here, within, dark)
			continue
		var away := person.global_position.distance_to(here)
		var place: StringName = person.get_meta(&"place")
		var over: bool = there.is_empty() or there.place != place
		if away > LEAVE or over and (dark or within != place and away > UNSEEN):
			people.erase(who)
			person.queue_free()
			if dark and not there.is_empty():
				_perhaps_seat(who, there, here, within, dark)
		elif person.mood == Pedestrian.Mood.STROLL and person.model:
			if within == place and away < 7.0:
				person.model.look_toward(here + Vector3.UP * (1.2 if game.player.is_seated() else 1.55))
				if away < HAIL and _hailed.get(who, -1) != game.profile.day and _is_quiet():
					_hailed[who] = game.profile.day
					Events.message.emit("%s: %s" % [Townsfolk.ALL[who].name, AfterHours.WORDS[who].hails], 3.5)
			else:
				person.model.stop_looking()


func _perhaps_seat(who: StringName, there: Dictionary, here: Vector3, within: StringName, dark: bool) -> void:
	var one: Dictionary = AfterHours.SEATS[there.place][there.seat]
	var at := _at(there.place, one.sits)
	var away := at.origin.distance_to(here)
	if away > APPEAR or game.heat.level > 0 or game.director.mission != null or not town.is_open.call(there.place):
		return
	if not dark and (away < UNSEEN or within == there.place) or is_instance_valid(town.keeper.call(Townsfolk.ALL[who].place)):
		return  # still behind the counter, or she would see it
	var person := Pedestrian.new()
	person.rng.seed = hash(who)
	person.pose = one.sits[4]
	person.model = Cast.create(who)
	person.model.simple_from = Shopkeepers.BEHIND_GLASS
	person.set_meta(&"place", there.place)
	person.set_meta(&"seat", there.seat)
	person.transform = at
	game.add_child(person)
	people[who] = person
	Interiors.light_up(person)


func _is_quiet() -> bool:
	return game.director.mission == null and game.heat.level == 0 and not town.is_busy()


## Who sits there now and is in the mood to talk.
func _found(place: StringName, seat: StringName) -> StringName:
	for who in people:
		var person: Variant = people[who]
		if is_instance_valid(person) and person.get_meta(&"place") == place and person.get_meta(&"seat") == seat and person.mood == Pedestrian.Mood.STROLL:
			return who
	return &""


# ---- with them -------------------------------------------------------------------------------------------------------

func _words(place: StringName, seat: StringName) -> Array:
	var who := _found(place, seat)
	return [&"interact", "Talk to %s" % Townsfolk.ALL[who].name] if who != &"" and _is_quiet() else []


func _talk(place: StringName, seat: StringName) -> void:
	var who := _found(place, seat)
	if who == &"":
		return
	if town.book.grow(who, 1, &"visit"):
		town._tell_closer(who)
	talk.book = town.book
	talk.where = place
	talk.show_host(who, _line(who))


## One after another, and then from the beginning.
func _line(who: StringName) -> String:
	var lines: Array = AfterHours.WORDS[who].lines
	return lines[(town.book.add(StringName("evening_" + who)) - 1) % lines.size()]


func _rows() -> Array:
	var who := talk.who
	var place := talk.where
	var treat: Array = AfterHours.ROUND[place]
	var done := town.book.done_today(StringName(who + "_evening"))
	return [
		Town._row("Stay for an hour", "%s. Nobody looks at the clock." % treat[0] if not done else "You have sat together today. It was good. Leave it at that.", "" if done else "%d marks" % treat[1], _stay.bind(who, place), not done and game.profile.money >= treat[1]),
		Town._row("And otherwise?", "There is always something they would not say in the shop.", "", _line.bind(who)),
	]


func _stay(who: StringName, place: StringName) -> String:
	_sit_together.call_deferred(who, place)
	return ""


func _sit_together(who: StringName, place: StringName) -> void:
	await town.talk_over()
	var person: Pedestrian = people.get(who) if is_instance_valid(people.get(who)) else null
	if person == null or not _is_quiet() or town.book.done_today(StringName(who + "_evening")) or not game.profile.spend(AfterHours.ROUND[place][1]):
		return
	var seat: StringName = person.get_meta(&"seat")
	_together = true
	AudioDirector.play_ui(&"ui_spend")
	if game.player.is_seated():
		game.player.leave_seat()
	sit_beside(place, seat)
	for i in 40:
		await get_tree().physics_frame
	var closer := town.book.grow(who, WARMTH, &"evening")
	await town.pass_time(1.0, func() -> void: town.book.add(&"evenings"))
	_together = false
	Events.message.emit(AfterHours.WORDS[who].after, 5.0)
	if closer:
		town._tell_closer(who)
	town._save()


func sit_beside(place: StringName, seat: StringName) -> void:
	var at: Array = AfterHours.SEATS[place][seat].hers
	town._sit(place, Vector3(at[0], at[1], at[2]), at[3], _words.bind(place, seat), _talk.bind(place, seat))


## For captures and tests: a friend, the right evening and hour, and Ines before them.
func visit(who: StringName, which := 0) -> void:
	var one: Array = AfterHours.PLAN[who][which]
	town.book.grow(who, maxi(TownBook.RANKS[TownBook.FRIEND][0] - town.book.warmth(who), 0))
	if one[1] == &"basalt" and not (town.part(BasaltRoom) as BasaltRoom).is_welcome():
		town.book.add(&"basalt_word")
	town.set_hour.call(minf(one[3] + 0.2, 23.95))
	game.profile.day += posmod(one[0] - game.profile.day, 7)
	var spot: Array = AfterHours.SEATS[one[1]][one[2]].stand
	var sits: Array = AfterHours.SEATS[one[1]][one[2]].sits
	var door: Transform3D = game.map.interiors[one[1]].door
	var at := door * Vector3(spot[0], 0.05, spot[1])
	game.prepare_ground.call(at)
	game.player.place(Transform3D(Basis.looking_at(door * Vector3(sits[0], 0.05, sits[2]) - at, Vector3.UP), at))
	game.player.rig.yaw = game.player.rotation.y
	town.call_in.call(one[1])
	_clock = maxf(_clock, 1.0) - 1.0  # as if behind a curtain
	_wait = 0.0
