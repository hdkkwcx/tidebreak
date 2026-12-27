class_name Counters
extends Node
## What is to be had at the counters that are not shops: a dressing at the hospital, a drink and a rumour at the Pilot's
## Rest, a bed in either of her homes, and at the lighthouse a chair to wait in until the tide turns.

const PLACES: Array[StringName] = [&"hospital", &"bar", &"lighthouse", &"safehouse", &"landfall_home", &"skelmar_hospital", &"grand_hotel"]
const REACH := 2.4
const DRESSING := 90
const DRINK := 14
const ROOM := 120  # a night at the Sound Hotel
const MORNING := 7.0
const EVENING := 19.0
const RUMOURS: Array[String] = [
	"Halina: Quill has a new favourite in the Ashworks race. Says he drives like he owes somebody money.",
	"Halina: If you take a boat outside, keep off the skerries at low water. They do not move for anybody.",
	"Halina: A constable came in for soup last night. Paid for it, too. That will be Lind, then.",
	"Halina: The Trust sent a man to measure my windows. I measured his hat while he was at it.",
	"Halina: They say the ferry is late because of the fog. There was no fog. There is a captain with a new watch.",
]

## Asks for the clock to be moved to an hour; the world has the clock.
var set_hour := func(_hour: float) -> void: pass
var is_open := func(_place: StringName) -> bool: return true

## What else can be used like a counter, by name: anything with is_near(at), prompt() and use(). The lift of Meridian House.
var others: Dictionary[StringName, Node] = {}

var game: Game

var _next_rumour := 0
var _waiting := false


## The counter she stands at, or an empty name.
func offered() -> StringName:
	var player := game.player
	if player.car == null and not player.health.dead:
		for name in others:  # also with the constables behind her, or she might be stuck up there
			if others[name].is_near(player.global_position):
				return name
	if game.town.is_busy() or player.is_seated() and game.map and game.map.interior_at(player.global_position) != &"bar":
		return &""
	if game.map == null or _waiting or player.health.dead or player.car or game.heat.level > 0:
		return &""
	for place in PLACES:
		if Interiors.kind(place) == &"safehouse" and (game.director.mission or game.interface._wanted_by_story()):
			continue  # no time for that with a job in hand or on offer
		if game.map.interiors.has(place) and (game.map.interiors[place].counter as Transform3D).origin.distance_to(player.global_position) < REACH and is_open.call(place):
			return place
	return &""


## What the button does there: [action or empty, words].
func prompt(place: StringName) -> Array:
	if others.has(place):
		return others[place].prompt()
	match Interiors.kind(place):
		&"safehouse":
			return [&"interact", "Sleep until %s" % ("evening" if _wakes() == EVENING else "morning")]
		&"hospital":
			if game.player.health.current >= game.player.health.maximum - 0.5:
				return [&"", "Imre has no work for you today" if place == &"hospital" else "Nothing to dress today"]
			return _priced("Have it seen to for %d marks", "A dressing is %d marks", DRESSING)
		&"grand_hotel":
			if game.director.mission or game.interface._wanted_by_story():
				return [&"", "No time for a hotel with a job in hand"]
			return _priced("A room for %d marks, until " + ("evening" if _wakes() == EVENING else "morning"), "A room is %d marks", _room_price())
		&"bar":
			var price: int = game.town.drink_price(DRINK)
			return _priced("A drink for %d marks", "A drink is %d marks", price) if price > 0 else [&"interact", "A drink on the house"]
		&"lighthouse":
			if game.director.mission:
				return [&"", "No time to sit down with a job in hand"]
			return [&"interact", "Wait for %s water" % ("high" if Tide.rising(game.profile.hour) else "low")]
	return []


func _priced(can: String, cannot: String, price: int) -> Array:
	return [&"interact", can % price] if game.profile.money >= price else [&"", cannot % price]


func use(place: StringName) -> void:
	if others.has(place):
		others[place].use()
		return
	if prompt(place)[0] == &"":
		return
	match place:
		&"hospital", &"skelmar_hospital":
			game.profile.spend(DRESSING)
			game.player.health.heal(game.player.health.maximum)
			if Books.knows(game.town.book, &"dressings"):
				game.town.book.feel(&"warm", Books.AFTERCARE)
				game.town._feel()
			AudioDirector.play_ui(&"cloth")
			Events.message.emit("Imre: Keep it dry. I know who I am saying that to. Try." if place == &"hospital" else "Sister Lunt: Two days without water on it. Yes, that includes the harbour.", 4.5)
		&"bar":
			game.profile.spend(game.town.drink_price(DRINK))
			game.town.drank()
			game.player.health.heal(15.0)
			AudioDirector.play_ui(&"ui_spend")
			_rumour()
		&"lighthouse": _wait_for_the_tide()
		&"safehouse", &"landfall_home": _sleep()
		&"grand_hotel":
			game.profile.spend(_room_price())
			AudioDirector.play_ui(&"ui_spend")
			_sleep()


func _room_price() -> int:
	return Guests.room_price(game.town.book, ROOM)


## Halina knows where an old letter box stands, as long as there is one left. She pencils it on the chart.
func _rumour() -> void:
	var here := Vector2(game.player.global_position.x, game.player.global_position.z)
	var best := -1
	for i in LettersText.ALL.size():
		if not game.profile.letters.has(i) and (best < 0 or Letters.spot(i).distance_to(here) < Letters.spot(best).distance_to(here)):
			best = i
	if best >= 0:
		var at := Letters.spot(best)
		game.interface.set_waypoint(Vector3(at.x, game.map.height(at.x, at.y), at.y))
		var hint: String = LettersText.ALL[best].hint
		Events.message.emit("Halina: You are the one opening the old boxes? My grandmother wrote in one. There is number %d: %s I have pencilled it on your chart." % [best + 1, hint.left(1).to_lower() + hint.substr(1)], 8.0)
		return
	Events.message.emit(RUMOURS[_next_rumour % RUMOURS.size()], 6.0)
	_next_rumour += 1


## By day she sleeps until evening, otherwise until morning.
func _wakes() -> float:
	return EVENING if game.profile.hour >= MORNING and game.profile.hour < 17.0 else MORNING


func _sleep() -> void:
	_waiting = true
	await game.races.curtain(1.0)
	set_hour.call(_wakes())
	game.player.health.heal(game.player.health.maximum)
	for i in 30:
		await get_tree().physics_frame
	await game.races.curtain(0.0)
	_waiting = false
	game.interface.save_game()


func _wait_for_the_tide() -> void:
	_waiting = true
	var hour := game.profile.hour
	var high := Tide.rising(hour)
	await game.races.curtain(1.0)
	set_hour.call(Tide.next(high, hour + 0.05))
	game.player.health.heal(game.player.health.maximum)
	for i in 30:
		await get_tree().physics_frame
	await game.races.curtain(0.0)
	_waiting = false
	Events.message.emit("Agda: There. %s water. It does that whether one watches or not, but it likes to be watched." % ("High" if high else "Low"), 5.0)
	game.interface.save_game()
