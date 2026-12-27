class_name Laundry
extends RefCounted
## Greywater Laundry: washing takes what the constables know out of Ines's clothes, and turns out her pockets. Four notes
## come to light there, one after another, and each leads somewhere in Port Maren.

const WASH := 25
const FOLDING := 25
const KNOWN := 0.8  # how much slower a search ends for someone dressed as described
const SOONER := 0.75  # of the time a witness thinks before ringing
## In the order they turn up. What has to be done is settled where each leads, see fit() and rows().
const NOTES: Array[StringName] = [&"note_step", &"note_ticket", &"note_brother", &"note_locker"]
const SAID := {
	&"note_step": "Wenna: This was in the hem, not even in a pocket. 'Top of the west stairs, behind the last stone.' Not your hand, is it?",
	&"note_ticket": "Wenna: A ticket from Penrose's, number 88. Paid for, by the look of it. Somebody never came back for something.",
	&"note_brother": "Wenna: Oh. This one is for Halina, at the Pilot's Rest. It has been through the wash four times and still says it.",
	&"note_locker": "Wenna: And a key. Nine. The lockers at the ferry terminal have numbers like that.",
}
const STAIRS := 2  # of WorldMap.stairs

var town: Town
var game: Game


func fit(rooms: Dictionary) -> void:
	if rooms.has(&"laundry"):
		var half: float = rooms[&"laundry"].size.x * 0.5
		town._spot(&"laundry", [2.6, 5.95, 2.6, 7.8], town._served.bind(&"laundry", "Talk to Wenna"), town._talk.bind(&"wenna"), 1.1)
		for i in [1, 2]:
			town._spot(&"laundry", [-half + 1.45, HomeRooms.WASHER_Z[i], -half, HomeRooms.WASHER_Z[i]], _drum_words, _use_drum, 0.75)
		town._spot(&"laundry", [2.6, 2.85, 2.6, 3.8], _fold_words, _fold, 0.9)
		town._spot(&"laundry", [3.2, 1.65, 3.2, 0.9], town._always.bind("Sit and wait with the others"), town._sit.bind(&"laundry", Vector3(3.2, 0.0, 1.02), 180.0), 0.6)
	if rooms.has(FerryHall.PLACE):
		town._spot(FerryHall.PLACE, [FerryHall.LOCKER.x - 1.0, FerryHall.LOCKER.z, FerryHall.LOCKER.x, FerryHall.LOCKER.z], _locker_words, _open_locker)
	if game.map is WorldMap and game.map.stairs.size() > STAIRS:
		var line: PackedVector3Array = game.map.stairs[STAIRS]
		var top := line[1]
		town.fixtures.add(&"", top, top + (line[0] - line[1]).normalized(), _step_words, _lift_stone, 1.6)


func _is_out(note: StringName) -> bool:
	return town.book.has(note) > 0 and not town.is_busy() and game.director.mission == null


# ---- washing ---------------------------------------------------------------------------------------------------------

func price() -> int:
	if town.book.rank(&"wenna") >= TownBook.CLOSE and not town.book.done_today(&"free_wash"):
		return 0
	return ceili(WASH * (0.5 if town.book.rank(&"wenna") >= TownBook.FRIEND else 1.0))


func rows() -> Array:
	var out: Array = []
	var worn := Wardrobe.worn(game.profile)
	var known: Array[StringName] = town.book.known_looks()
	if not known.has(worn):
		known.append(worn)
	for look in known:
		var told := town.book.knows_look(look)
		out.append(Town._row("Wash: %s" % Wardrobe.OUTFITS[look].title, "The constables have this one written down." if told else "What you have on. It could do with it.",
			"On the house" if price() == 0 else str(price()), _wash.bind(look), game.profile.money >= price()))
	return out


func _wash(look: StringName) -> String:
	_run_drum.call_deferred(look)
	return ""


func _drum_words() -> Array:
	if town.is_busy() or not town.is_open.call(&"laundry"):
		return []
	return [&"interact", "Wash what you have on%s" % (" for %d marks" % price() if price() > 0 else "")] if game.profile.money >= price() else [&"", "The drum takes %d marks" % price()]


func _use_drum() -> void:
	_run_drum(Wardrobe.worn(game.profile))


func _run_drum(look: StringName) -> void:
	await town.talk_over()
	var cost := price()
	if town.is_busy() or not game.profile.spend(cost):
		return
	if cost == 0:
		town.book.once_today(&"free_wash")
	AudioDirector.play_ui(&"ui_spend")
	AudioDirector.play_at(&"washing_drum", game.player.global_position + Vector3.UP * 0.6)
	await town.pass_time(0.75, func() -> void:
		town.book.clean_look(look)
		town.book.add(&"washes"))
	town._feel()
	town.warm(&"wenna", 1, &"wash")
	var note := next_note()
	if note == &"":
		Events.message.emit("Wenna: There. Whoever they are looking for, she is cleaner than that now.", 4.0)
	else:
		town.book.put(note)
		town.book.add(&"notes")
		AudioDirector.play_ui(&"ui_notify")
		Events.message.emit(SAID[note], 7.0)
		_mark(note)
	town._save()


## The next one turns up once the last has been settled.
func next_note() -> StringName:
	var found := town.book.count(&"notes")
	return NOTES[found] if found < NOTES.size() and town.book.count(&"notes_done") >= found else &""


func _mark(note: StringName) -> void:
	var place: StringName = {&"note_ticket": &"penrose", &"note_brother": &"bar", &"note_locker": FerryHall.PLACE}.get(note, &"")
	if note == &"note_step":
		game.interface.set_waypoint(game.map.stairs[STAIRS][1])
	elif game.places.has(place):
		game.interface.set_waypoint(game.places[place].origin)


func _fold_words() -> Array:
	if town.is_busy() or not town.is_open.call(&"laundry") or game.director.mission or town.book.done_today(&"folded"):
		return []
	return [&"interact", "Fold a basket for %d marks" % FOLDING]


func _fold() -> void:
	if not await town.hold(5.0, &"Interact") or not town.book.once_today(&"folded"):
		return
	game.profile.earn(FOLDING)
	AudioDirector.play_ui(&"ui_money")
	town.warm(&"wenna", 2)
	(town.part(Businesses) as Businesses).lend_a_hand(&"laundry")
	Events.message.emit(["Wenna: Sleeves in. Yes! Somebody has taught you.", "Wenna: Twelve shirts and not one of them angry with you.", "Wenna: You fold like a sailor. That is the best I can say of anybody."][town.book.add(&"baskets") % 3], 4.0)


# ---- where the notes lead --------------------------------------------------------------------------------------------

func _settle(note: StringName, title: String, detail: String) -> void:
	town.book.take(note)
	town.book.add(&"notes_done")
	game.hud.announce.call_deferred(title, "Out of a pocket", detail)
	AudioDirector.play_ui(&"ui_notify")
	town._save.call_deferred()


func _step_words() -> Array:
	return [&"interact", "Feel behind the last stone"] if _is_out(&"note_step") else []


func _lift_stone() -> void:
	if not await town.hold(2.0, &"Fixing_Kneeling") or town.book.has(&"note_step") == 0:
		return
	game.profile.earn(240)
	_settle(&"note_step", "A tobacco tin", "240 marks, and a tooth that is nobody's business")


## What the people of other places have to say to a note.
func rows_elsewhere(who: StringName) -> Array:
	if who == &"penrose" and _is_out(&"note_ticket"):
		return [Town._row("Hand in ticket 88", "He looks at it for a long time.", "", func() -> String:
			town.book.take(&"note_ticket")
			if not game.profile.wardrobe.has(&"oilskin"):
				game.profile.wardrobe.append(&"oilskin")
			_settle(&"note_ticket", "A pilot's oilskin", "It hangs in your wardrobe now")
			return "Eleven years on that hook. A pilot's oilskin, waxed every spring, by me, out of stubbornness. Somebody should be rained on in it.")]
	if who == &"halina" and _is_out(&"note_brother"):
		return [Town._row("Give her the note", "'Tell Halina it was not her brother who left the lamp out. It was me. R.'", "", func() -> String:
			_settle(&"note_brother", "Thirty years late", "Halina will not forget who brought it")
			town.warm(&"halina", 6)
			return "Rasmus. It was RASMUS? Thirty years I have... No. Stay. Sit there. I have to ring my brother.")]
	return []


func _locker_words() -> Array:
	return [&"interact", "Try the key in number 9"] if _is_out(&"note_locker") else []


func _open_locker() -> void:
	AudioDirector.play_at(&"lock_opens", game.player.global_position + Vector3.UP)
	if not await town.hold(1.4, &"Interact") or town.book.has(&"note_locker") == 0:
		return
	game.profile.earn(180)
	town.book.put(&"barometer")
	town.book.put(&"glass_float")
	_settle(&"note_locker", "Locker nine", "180 marks, a barometer and a glass float")
