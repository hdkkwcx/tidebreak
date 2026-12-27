class_name Shift
extends Node
## A shift on the floor of a real room: guests lift a hand, Ines walks over, remembers, fetches and serves.
## ShiftRound holds the rules. The game does not stop meanwhile, and walking out ends it.

signal ended(place: StringName, round_: ShiftRound, finished: bool)

## Where she stands for each of the company in Shopkeepers and for each item: [x, z, looking at x, z], in room space.
const FLOOR := {
	&"noodles": {"guests": [[-1.45, 5.25, -0.6, 5.85], [5.5, 5.1, 5.8, 5.85], [-4.35, 2.2, -5.6, 1.6], [-4.35, 4.7, -5.3, 5.4], [3.2, 2.3, 3.2, 2.9], [5.6, 2.3, 5.6, 1.5]],
		"items": {&"broth": [0.6, 5.2, 0.6, 6.9], &"red": [2.3, 5.4, 2.3, 6.9], &"buns": [4.0, 5.2, 4.0, 6.9]},
		"verbs": {&"broth": "Take a bowl of broth", &"red": "Take red oil noodles", &"buns": "Take a plate of buns"}},
	&"bar": {"guests": [[1.2, 5.75, 1.2, 6.5], [-4.2, 1.75, -5.6, 1.3], [-4.2, 2.75, -5.3, 2.7], [4.1, 2.75, 4.9, 3.25], [-2.5, 7.75, -3.2, 8.4]],
		"items": {&"stout": [-0.2, 6.2, 0.2, 7.3], &"rum": [2.6, 6.3, 2.9, 7.6], &"bitter": [4.9, 6.2, 4.4, 7.3]},
		"verbs": {&"stout": "Fill a glass of stout", &"rum": "Ask for a rum", &"bitter": "Fill a glass of bitter"}},
}
const OWN_HOUSE := 1.2

var game: Game
var place: StringName
var round_: ShiftRound

var _marks: Array[Label3D] = []
var _outside := 0.0
var _people: Array = []


static func begin(at: StringName, in_game: Game) -> Shift:
	var made := Shift.new()
	made.game = in_game
	made.place = at
	var book := in_game.town.book
	made._people = in_game.town.company.call(at)
	made.round_ = ShiftRound.start(at, mini(made._people.size(), FLOOR[at].guests.size()), book.count(StringName("shifts_" + at)))
	if (in_game.town.part(Businesses) as Businesses).is_hers(at):  # in a house of her own, up to what the best earn anywhere
		made.round_.pay_rate = minf(made.round_.pay_rate * OWN_HOUSE, ShiftRound.GRADES[-1][2])
	if book.rank(made.round_.job.who) >= TownBook.FRIEND:
		made.round_.tip_rate = 1.3
	return made


func _ready() -> void:
	var door: Transform3D = game.map.interiors[place].door
	var spots: Array[Fixtures.Fixture] = []
	for i in round_.guests.size():
		var at: Array = FLOOR[place].guests[i]
		spots.append(Fixtures.make(place, door * Vector3(at[0], 0, at[1]), door * Vector3(at[2], 0, at[3]), _guest_words.bind(i), _tend.bind(i), 0.95))
		var mark := Label3D.new()
		mark.font = UiStyle.strong()
		mark.font_size = 72
		mark.pixel_size = 0.0042
		mark.outline_size = 18
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = true
		mark.visible = false
		add_child(mark)
		_marks.append(mark)
	for item: StringName in FLOOR[place].items:
		var at: Array = FLOOR[place].items[item]
		spots.append(Fixtures.make(place, door * Vector3(at[0], 0, at[1]), door * Vector3(at[2], 0, at[3]), _item_words.bind(item), _fetch.bind(item), 0.85))
	game.town.fixtures.only = spots


func _exit_tree() -> void:
	game.town.fixtures.only = []
	game.hud.shift = {}


func _physics_process(delta: float) -> void:
	for news in round_.step(delta):
		match news[0]:
			"calls": AudioDirector.play_ui(&"ui_move")
			"ready":
				if place == &"noodles":
					AudioDirector.play_at(&"kitchen_bell", game.map.interiors[place].clerk.origin + Vector3.UP * 2.0)
			"leaves":
				AudioDirector.play_ui(&"ui_error")
				Events.message.emit("Somebody has given up waiting.", 2.5)
	for i in _marks.size():
		var guest := round_.guests[i]
		var person: Variant = _people[i]
		if not is_instance_valid(person) or person.mood != Pedestrian.Mood.STROLL:
			stop(false)
			return
		_marks[i].visible = guest.state != ShiftRound.State.IDLE
		if _marks[i].visible:
			_marks[i].global_position = person.global_position + Vector3.UP * (1.75 if person.pose.begins_with("Sitting") else 2.1)
			_marks[i].text = "!" if guest.state == ShiftRound.State.CALLING else "..."
			_marks[i].modulate = UiStyle.RUST.lerp(UiStyle.TEAL, clampf(guest.patience / guest.of * 1.4 - 0.2, 0.0, 1.0))
	game.hud.shift = {"title": round_.job.title, "left": round_.left, "earned": round_.earned, "tray": round_.tray.map(func(item: StringName) -> String: return round_.job.names[item])}
	_outside = _outside + delta if game.map.interior_at(game.player.global_position) != place else 0.0
	if round_.is_over():
		stop(true)
	elif _outside > 4.0 or game.heat.level > 0 or game.player.health.dead or game.player.car:
		stop(false)


func stop(finished: bool) -> void:
	if is_queued_for_deletion():
		return
	set_physics_process(false)
	ended.emit(place, round_, finished)
	queue_free()


func _guest_words(i: int) -> Array:
	match round_.offer(i):
		"take": return [&"interact", "Take the order"]
		"serve": return [&"interact", "Put it down"]
		"again": return [&"interact", "Ask again what it was"]
	return []


func _tend(i: int) -> void:
	match round_.offer(i):
		"take":
			AudioDirector.play_ui(&"ui_confirm")
			_say(round_.take_order(i))
		"again": _say("I said: " + round_.ask_again(i))
		"serve":
			var done := round_.serve(i)
			game.player.act(&"Interact", 0.5)
			if done.right == 0:
				AudioDirector.play_ui(&"ui_error")
				_say(["That is not mine.", "I never ordered that.", "Wrong table."][round_.rng.randi() % 3], false)
				return
			AudioDirector.play_at(&"bowl_down", game.player.global_position + Vector3.UP)
			if done.done:
				AudioDirector.play_ui(&"ui_money")
				_say(["Thank you. Keep the rest.", "That was quick.", "You are new. You are good."][round_.rng.randi() % 3] if done.tip > 5 else "At last.", false)
			else:
				_say("And the rest?", false)


func _say(what: String, order := true) -> void:
	Events.message.emit("Guest: " + (what.left(1).to_upper() + what.substr(1) + (", please." if order else "")), 3.0 if order else 2.0)


func _item_words(item: StringName) -> Array:
	if round_.tray.size() >= ShiftRound.TRAY:
		return [&"interact", "The tray is full. Clear it"]
	if round_.brewing[item] > 0.0:
		return [&"", "Ready in %d" % ceili(round_.brewing[item])]
	return [&"interact", FLOOR[place].verbs[item]]


func _fetch(item: StringName) -> void:
	if round_.tray.size() >= ShiftRound.TRAY:
		round_.empty_tray()
		AudioDirector.play_ui(&"ui_back")
	elif round_.pick(item):
		game.player.act(&"Interact", 0.4)
		AudioDirector.play_at(&"pour" if place == &"bar" else &"bowl_down", game.player.global_position + Vector3.UP)
