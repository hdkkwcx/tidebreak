class_name BasaltRoom
extends TownPart
## The Basalt Room: a card club behind an ordinary door. Somebody has to speak for her first. Then there is a table for
## Slack Tide, with Isaura Quent to watch it.

const SPEAKERS: Array[StringName] = [&"halina", &"penrose"]
const CHAIR := Vector3(0.0, 0.0, 7.75)  # hers at the table

var screen := TideScreen.new()

var _stake := 0


func _ready() -> void:
	add_child(screen)
	screen.purse = func() -> int: return game.profile.money
	screen.tonight = tonight
	screen.settled.connect(_settle)
	screen.finished.connect(func() -> void:
		_stake = 0
		town.warm(&"isaura", 1, &"table")
		town._save())


func fit(rooms: Dictionary) -> void:
	if not rooms.has(&"basalt"):
		return
	var door: Transform3D = rooms[&"basalt"].door
	town.fixtures.add(&"", door * Vector3(0, 0, -0.7), door * Vector3(0, 0, 1.0), _door_words, func() -> void: pass, 1.6)
	town._spot(&"basalt", [-4.4, 5.35, -4.4, 7.0], town._served.bind(&"basalt", "Talk to Isaura Quent"), town._talk.bind(&"isaura"), 1.1)
	town._spot(&"basalt", [CHAIR.x, CHAIR.z - 0.55, CHAIR.x, CHAIR.z + 1.0], town._served.bind(&"basalt", "Look at the stakes"), town._talk.bind(&"isaura"), 0.9)
	var half: float = rooms[&"basalt"].size.x * 0.5
	town._spot(&"basalt", [half - 1.2, 10.2, half, 10.2], town._always.bind("Touch the wall"), _touch_wall, 0.9)


func is_busy() -> bool:
	return _stake > 0


# ---- getting in ---------------------------------------------------------------------------------------------------------

func is_welcome() -> bool:
	return town.book.count(&"basalt_word") > 0


func _door_words() -> Array:
	if not town.doors.is_locked(&"basalt"):
		return []
	if is_welcome():
		return [&"", "Nobody answers before nine in the evening"]
	return [&"", "A slot in the door opens, and shuts again. Somebody would have to speak for you"]


func rows(who: StringName) -> Array:
	if who in SPEAKERS and not is_welcome() and town.book.rank(who) >= TownBook.FRIEND:
		return [Town._row("Ask about the Basalt Room", "The door with no name on it, that opens after nine.", "", _speak_for_her.bind(who))]
	if who != &"isaura":
		return []
	var out: Array = []
	var shut := tonight() >= SlackTide.MOST
	for stake in SlackTide.STAKES:
		var able: bool = game.profile.money >= stake * 2 and not shut and game.director.mission == null
		out.append(Town._row("Slack Tide, %d a hand" % stake, "Three cards, one of them may go. Closest to the tide, and never over it.",
			"Enough for one night" if shut else ("You have a job in hand" if game.director.mission else "Bring %d" % (stake * 2)), _sit_down.bind(stake), able))
	if town.book.rank(&"isaura") >= TownBook.FRIEND and not town.book.done_today(&"basalt_glass"):
		out.append(Town._row("A glass before the first hand", "It is dark, and it is on the house.", "On the house", _drink))
	if town.book.rank(&"isaura") >= TownBook.CLOSE:
		var number := town.book.count(&"habits_told") % SlackTide.OTHERS.size()
		out.append(Town._row("How do the others play?", "She will not say it twice in one evening. She will say it.", "", func() -> String:
			town.book.add(&"habits_told")
			return SlackTide.OTHERS[number].habit))
	return out


func _speak_for_her(who: StringName) -> String:
	town.book.add(&"basalt_word")
	if game.places.has(&"basalt"):
		game.interface.set_waypoint(game.places[&"basalt"].origin)
	AudioDirector.play_ui(&"ui_notify")
	town._save()
	return "Isaura's? I shall send word that you do not break things. After nine. Knock once, and do not say it was me. She will know." if who == &"halina" \
		else "Ah. I still owe them a chair. I shall tell her you are a person of discretion. Kindly be one. After nine."


# ---- the table ----------------------------------------------------------------------------------------------------------

## What she has won or lost since this evening began. A night runs to noon, so midnight does not wipe the slate.
func tonight() -> int:
	return town.book.count(&"tide_won") - town.book.count(&"tide_lost") if town.book.best(&"tide_night") == _night() else 0


func _night() -> int:
	return floori((town.book.now() + 12.0) / 24.0)


func _sit_down(stake: int) -> String:
	if game.profile.money < stake * 2 or tonight() >= SlackTide.MOST:
		return "Not tonight."
	_start.call_deferred(stake)
	return ""


func _start(stake: int) -> void:
	await town.talk_over()
	if game.profile.money < stake * 2 or game.player.health.dead or town.is_busy():
		return
	_stake = stake
	if town.book.record(&"tide_night", _night()):  # a new evening, a clean slate
		town.book.add(&"tide_won", -town.book.count(&"tide_won"))
		town.book.add(&"tide_lost", -town.book.count(&"tide_lost"))
	town._sit(&"basalt", CHAIR, 180.0)
	screen.knows_habits = town.book.rank(&"isaura") >= TownBook.CLOSE
	screen.play(stake)


func _settle(by: int) -> void:
	if by > 0:
		game.profile.earn(by)
		town.book.add(&"tide_won", by)
		AudioDirector.play_ui(&"ui_money")
	elif by < 0:
		game.profile.spend(mini(-by, game.profile.money))
		town.book.add(&"tide_lost", -by)
	town.book.add(&"tide_hands")


func _drink() -> String:
	town.book.once_today(&"basalt_glass")
	town.book.feel(&"tipsy", 2.5)
	AudioDirector.play_ui(&"cloth")
	return "To whoever sat there before you. They were very brave, for a while."


func _touch_wall() -> void:
	AudioDirector.play_ui(&"cloth")
	Events.message.emit(["Cold, and rough as a dog's tongue. The hill came this far, and stopped.", "Somebody has scratched a figure into the stone: 21. And under it: 'I had 22.'"][town.book.add(&"basalt_wall") % 2], 5.0)
