extends PlaceCase
## Saves written before a phase of the places was built still load, with everything in them, and the new places start from nothing.

## As version 1 wrote it on 27 Dec 2026, when phases 0 to 3 were built.
const PHASE_3 := """{
"version": 1, "money": 4321, "weapons": {&"wrench": {}}, "cars": [], "finished": [&"slack_water"], "outfit": {}, "position": Vector3(0, 0, 0), "hour": 14.5, "day": 9,
"weather": &"clear", "seconds_played": 7200.0,
"garage": [{"type": &"hatch", "paint": Color(0.2, 0.3, 0.4, 1), "health": 0.8, "tyres": &"harbour"}, {"type": &"petrel", "paint": Color(0.7, 0.1, 0.1, 1), "health": 1.0, "tyres": &"harbour"}],
"boats": [], "hangar": [], "pads": [], "found": [], "field": {}, "races": {}, "letters": [2], "letter_gifts": 0, "masts": [], "masts_found": [], "mast_gifts": 0, "wardrobe": [], "armour": 0.0,
"read": [], "job": {},
"town": {&"friends": {&"suvi": 21, &"wenna": 9}, &"bag": {&"bun": 2}, &"once": {}, &"often": {}, &"feels": {&"warm": 240.0}, &"counts": {&"shifts_noodles": 5, &"tickets": 40}}
}"""


func test_a_save_from_phase_three() -> void:
	var path := "user://test_phase_3.save"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(PHASE_3)
	file.close()
	var old := Profile.restore(path)
	check(old != null, "it does not load")
	if old == null:
		return
	var types: Array = old.garage.map(func(kept: Dictionary) -> StringName: return kept.type)
	var world := await _open()
	var game := world.game
	for key: String in ["money", "garage", "town", "day", "finished", "letters"]:
		game.profile.set(key, old.get(key))
	await physics_frames(30)
	var book := game.town.book
	check(book.rank(&"suvi") == TownBook.CLOSE and book.rank(&"wenna") == TownBook.FRIEND and book.has(&"bun") == 2 and book.count(&"tickets") == 40, "friends or bag are lost")
	check(book.count(&"shifts_noodles") == 5, "the shifts at the noodle bar are lost")
	for kind: StringName in Careers.KINDS:
		check(Careers.grade(book, kind) == 0 or kind == &"noodles", "she already has a grade as %s" % kind)
	for i in 2:  # cars from before have no papers and nothing fitted, and stay hers
		var kept: Dictionary = game.profile.garage[i]
		check(kept.type == types[i] and not kept.get("papers", false), "the %s changed" % types[i])
		check(Tuning.read(kept) == Tuning.read({}), "the %s has something fitted" % types[i])
	check(Trade.hers(game.profile).is_empty() and not Books.knows(book, &"engines"), "she owns a business, or has read a book")
	check(BankBook.of(game.profile).owed() == 0 and Freight.of(game.profile).loads().is_empty(), "she owes the bank something, or has crates somewhere")
	check(Pasts.known(book) == 0 and Quests.ALL.keys().all(func(id: StringName) -> bool: return Quests.step_of(book, id) == 0), "she knows stories nobody has told her")
	check(game.profile.money == 4321, "her money changed")
	check(game.profile.save(path) == OK, "it cannot be saved again")
	var again := Profile.restore(path)
	check(again.garage.size() == 2 and again.town[&"friends"][&"suvi"] == 21 and again.finished == [&"slack_water"], "something is lost on the way back")
	for ending: String in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ending))
