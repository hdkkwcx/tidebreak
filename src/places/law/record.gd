class_name Record
extends RefCounted
## What the constabulary has written down about Ines, kept in TownBook: what she owes, and what for.
## Only what was reported counts. An escape does not cross it out; paying at the desk or being booked does.

const FINES := {&"vandalism": 60, &"gunfire": 90, &"assault": 140, &"car_theft": 180, &"burglary": 260, &"theft": 160, &"assaulting_constable": 320, &"killing": 700, &"escape": 400, &"contraband": 220}
const WORDS := {&"vandalism": "Damage", &"gunfire": "Shots fired", &"assault": "Assault", &"car_theft": "Vehicles taken", &"burglary": "Burglary", &"theft": "Theft",
	&"assaulting_constable": "Assault on a constable", &"killing": "Unlawful killing", &"escape": "Leaving a cell uninvited", &"contraband": "Goods without a stamp"}
const MOST := 6000
const KNOWN := 1000  # owing this much, they know her face: searches last longer
const HARDER := 0.75


static func add(book: TownBook, kind: StringName) -> void:
	book.add(&"owed", mini(FINES.get(kind, 50), MOST - owed(book)))
	book.add(StringName("crime_" + kind))


static func owed(book: TownBook) -> int:
	return book.count(&"owed")


static func is_known(book: TownBook) -> bool:
	return owed(book) >= KNOWN


static func settle(book: TownBook) -> void:
	book.add(&"owed", -owed(book))


## What is written there, worst first.
static func lines(book: TownBook) -> Array[String]:
	var out: Array[String] = []
	var kinds := WORDS.keys()
	kinds.sort_custom(func(a: StringName, b: StringName) -> bool: return FINES[a] > FINES[b])
	for kind: StringName in kinds:
		var times := book.count(StringName("crime_" + kind))
		if times > 0:
			out.append("%s, %d" % [WORDS[kind], times])
	return out
