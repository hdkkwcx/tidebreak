class_name Records
extends RefCounted
## Twelve records. Five stand in the shop, six are somewhere in Port Maren, and one lies under Joss's counter for a close
## friend. Eight hold pieces the radio plays, four were never on the air.

const PLAYER_PRICE := 180
const LONGER := 3.0  # hours more that a night helps after music in the evening
## where: [place, x, z, looking at x, z] in room space. lead: what Joss says about it.
const ALL := {
	&"twelve_crates": {"title": "Twelve Crates", "by": "The Capstan Brass", "price": 40, "detail": "For moving furniture, or neighbours.", "colour": Color(0.72, 0.36, 0.16)},
	&"last_cable_car": {"title": "Last Cable Car", "by": "Lamp Room Trio", "price": 45, "detail": "The vibraphone player missed it. One can hear that.", "colour": Color(0.20, 0.30, 0.42)},
	&"sodium_lamps": {"title": "Sodium Lamps", "by": "Slackwater", "price": 45, "detail": "Best at the hour when only taxis are out.", "colour": Color(0.80, 0.55, 0.18)},
	&"rain_on_slate": {"title": "Rain on Slate", "by": "Lamp Room Trio", "price": 40, "detail": "Sells itself nine months of the year.", "colour": Color(0.36, 0.42, 0.46)},
	&"eleven_minutes_late": {"title": "Eleven Minutes Late", "by": "The Noon Ferry Orchestra", "price": 60, "detail": "Never on the radio. The harbour master objected to the title.", "colour": Color(0.18, 0.48, 0.44)},
	&"ballast": {"title": "Ballast", "by": "Slackwater", "colour": Color(0.14, 0.16, 0.20), "detail": "It has been through the wash. The low notes came out lower.", "where": [&"laundry", -5.3, 8.7, -5.91, 8.7],
		"lead": "Ballast. Somebody left one at Wenna's with the sheets. Behind the mangle, I should think. Everything ends up behind the mangle."},
	&"half_past_two": {"title": "Half Past Two", "by": "Lamp Room Trio", "colour": Color(0.44, 0.20, 0.24), "detail": "Rings on the sleeve, from three sizes of glass.", "where": [&"bar", -5.7, 7.3, -6.49, 7.3],
		"lead": "Halina has a Half Past Two down at the end of the bar, against the wall. She uses it as a tray. I cannot talk about it."},
	&"rope_and_salt": {"title": "Rope and Salt", "by": "The Capstan Brass", "colour": Color(0.62, 0.52, 0.34), "detail": "Smells of broth, and is the better for it.", "where": [&"noodles", 5.9, 8.7, 6.56, 8.7],
		"lead": "There was a Rope and Salt at the Third Bell. Suvi put it round the back, on the left. It was too loud for the soup."},
	&"ferry_at_noon": {"title": "Ferry at Noon", "by": "The Capstan Brass", "colour": Color(0.24, 0.40, 0.54), "detail": "Somebody has written HIGH SCORE on it.", "where": [&"arcade", -10.4, 12.9, -10.95, 12.9],
		"lead": "The Sundry had music before it had machines. Pim says there is one of theirs left, in the far right corner, where the lamps do not reach."},
	&"cinder_street_at_four": {"title": "Cinder Street at Four", "by": "Nobody wrote it down", "colour": Color(0.30, 0.18, 0.15), "detail": "Pressed four doors from here. You can hear the tram, if you want to.", "where": [&"penrose", -6.9, 9.4, -7.47, 9.4],
		"lead": "The one I would shut the shop for is called after this street. Penrose bought a box of them unheard. Look low down, on the right, at the back."},
	&"marits_waltz": {"title": "Marit's Waltz", "by": "M. Quayle", "colour": Color(0.78, 0.74, 0.62), "detail": "One guitar, one vibraphone, and a wind that is not on the label.", "where": [&"lighthouse", -1.8, 4.5, -2.37, 4.5],
		"lead": "She made one herself, you know. Marit. Fifty copies, and forty-nine went to people who never played them. Hers will be where she was."},
	&"the_test_pressing": {"title": "The Test Pressing", "by": "No label", "colour": Color(0.86, 0.84, 0.78), "detail": "It stops in the middle of a bar. Nobody knows who came in.", "kept": true},
}


static func _key(id: StringName) -> StringName:
	return StringName("record_%s" % id)


static func owns(book: TownBook, id: StringName) -> bool:
	return book.count(_key(id)) > 0


static func give(book: TownBook, id: StringName) -> void:
	if not owns(book, id):
		book.add(_key(id))


static func hers(book: TownBook) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ALL:
		if owns(book, id):
			out.append(id)
	return out


static func hidden() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ALL:
		if ALL[id].has("where"):
			out.append(id)
	return out


## Those that lie somewhere and are not hers yet, in the order Joss speaks of them.
static func missing(book: TownBook) -> Array[StringName]:
	return hidden().filter(func(id: StringName) -> bool: return not owns(book, id))
