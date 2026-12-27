class_name Pasts
extends RefCounted
## What each house was before it became what it is: one thing to find in every place, for whoever looks at walls.

const REWARD := 500
## at: [x, z, looking at x, z] in room space.
const ALL := {
	&"noodles": {"at": [-4.15, 3.0, -6.4, 3.0], "prompt": "Read what is cut into the wood", "title": "Rope by the fathom", "text": "'Chandler and Daughter', cut with a good knife. This house sold rope for two generations. The hooks in the beams held it. Suvi hangs her ladles on them."},
	&"arcade": {"at": [2.4, 12.6, 2.4, 13.8], "prompt": "Lift the edge of the carpet", "title": "A sprung floor", "text": "Under the carpet lies a dance floor on springs. The Sundry was a ballroom, until the summer when nobody danced. It is why the machines tilt so easily."},
	&"barber": {"at": [-3.9, 5.2, -5.2, 5.2], "prompt": "Scratch at the old paint", "title": "Red, white, and a flag", "text": "Under the cream there is a signal chart. The pilots' lookout was here, before anybody thought of cutting their hair while they waited for the fog to lift."},
	&"bar": {"at": [5.2, 2.6, 6.4, 2.6], "prompt": "Read the names in the panelling", "title": "Out, and in", "text": "Pilots cut their names here when they went out, and a stroke behind them when they were in. One name has no stroke. Somebody still polishes it."},
	&"vesper": {"at": [-5.6, 7.6, -7.1, 7.6], "prompt": "Look at the brass weights", "title": "The summer of the gold", "text": "The assay office stood here for one summer. They weighed everything the island brought in. Then the gold turned out to be a rather good yellow stone, and a Vesper took over the scales."},
	&"penrose": {"at": [6.2, 4.4, 7.4, 4.4], "prompt": "Look at the marks on the post", "title": "Eleven Penroses", "text": "The heights of children, with names. Eleven Penroses grew up in a shop where nothing may be touched. The lowest mark says: 'Touched it.'"},
	&"police_station": {"at": [10.7, 5.0, 11.7, 5.0], "prompt": "Look up at the iron hook", "title": "Fish, by weight", "text": "It held the great scales of the fish hall. On wet days the whole station still smells of herring, and each of the constables suspects another one."},
	&"dovecote": {"at": [4.2, 7.0, 5.4, 7.0], "prompt": "Pull a feather out of the crack", "title": "Two hundred holes", "text": "There were doves in it, after all. They brought the pilots' notes home from ships that lay outside in the fog. The first Dovecote kept the birds, took the name, and then let rooms."},
	&"laundry": {"at": [4.8, 3.9, 5.9, 3.9], "prompt": "Wipe the enamel plate", "title": "Bath No. 7", "text": "'Ten minutes. Bring soap.' These were the public baths, when no house on the west side had one. The drums stand where the tubs did. The pipes never noticed."},
	&"cinema": {"at": [-10.9, 5.4, -10.9, 6.4], "prompt": "Look at the stain on the wall", "title": "The tide came to the pictures", "text": "A tide mark, at the height of a knee. The night of the flood they showed the film to the end. People put their feet on the seats, and only then went home by boat."},
	&"vinyl": {"at": [-4.5, 1.9, -5.8, 1.9], "prompt": "Read the enamel sign", "title": "Cinder Street, wait here", "text": "This was the tram's waiting room. Joss has kept the timetable. By that timetable the four o'clock is now twenty-six years late."},
	&"books": {"at": [6.3, 9.4, 7.5, 9.4], "prompt": "Pick something out of the floor boards", "title": "A small e", "text": "Lead, and backwards. A printer worked here. When he shut, he threw his letters out of the window, and children wrote words with them on the pavement for years."},
	&"basalt": {"at": [2.6, 13.9, 2.6, 15.2], "prompt": "Read what is cut into the rock", "title": "Quarrymen", "text": "Nineteen names, and a line: 'We stopped here because it was beautiful.' The house was built against the face so that nobody could go on."},
	&"cab_office": {"at": [-10.1, 7.0, -11.1, 7.0], "prompt": "Look at the iron ring", "title": "Eight horses", "text": "A ring to tie a horse to, and a name above it: 'Bishop. Bites.' Eight cabs stood here, eight horses, and one cat who ran the place."},
	&"fire_house": {"at": [-13.3, 13.0, -14.7, 13.0], "prompt": "Read the plaster", "title": "The bell before the bell", "text": "Under the whitewash is a painted sky with gold stars. It was the works' chapel. The pole goes through where the organ stood, and the bell is the same one."},
	&"car_dealer": {"at": [-10.4, 9.5, -11.7, 9.5], "prompt": "Look at the green streak", "title": "Copper", "text": "The streak comes out of the wall whatever one paints over it. They rolled copper here for the roofs of the whole island. Lotte tells people that it is the colour of the season."},
	&"bank": {"at": [15.0, 7.0, 16.6, 7.0], "prompt": "Read the small brass tag", "title": "A bank with one book", "text": "'Kitchen.' The first Lowe lent money at her own table, and the house was built round it, room by room. The table is still in the vault. Nobody has got it out through the round door."},
}


static func _key(place: StringName) -> StringName:
	return StringName("past_%s" % place)


static func knows(book: TownBook, place: StringName) -> bool:
	return book.count(_key(place)) > 0


static func learn(book: TownBook, place: StringName) -> void:
	if not knows(book, place):
		book.add(_key(place))


static func known(book: TownBook) -> int:
	return ALL.keys().filter(func(place: StringName) -> bool: return knows(book, place)).size()
