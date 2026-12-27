class_name Careers
extends RefCounted
## The kinds of paid work with grades. TownBook counts the shifts done under `shifts_<kind>`; the count alone makes the grade.

const KINDS: Array[StringName] = [&"noodles", &"bar", &"cab", &"fire", &"parcels"]
## title, where to ask for it, and what each of the four grades is called.
const ALL := {
	&"noodles": {"title": "Third Bell Noodles", "place": &"noodles", "grades": ["Extra pair of hands", "Regular", "Trusted with the till", "As good as the owner"]},
	&"bar": {"title": "The Pilot's Rest", "place": &"bar", "grades": ["Extra pair of hands", "Regular", "Trusted with the till", "As good as the owner"]},
	&"cab": {"title": "Kestrel Cabs", "place": &"cab_office", "grades": ["Spare driver", "Day driver", "Night driver", "First call on the radio"]},
	&"fire": {"title": "Ashworks Fire House", "place": &"fire_house", "grades": ["Volunteer", "Hose hand", "Engine driver", "Second to the captain"]},
	&"parcels": {"title": "Coldwell parcel rounds", "place": &"garage", "grades": ["On trial", "Knows the streets", "Knows the doors", "Knows the dogs"]},
}
const FROM := [0, 3, 8, 15]  # shifts done, the same steps as ShiftRound.GRADES
const RATES := [1.0, 1.2, 1.4, 1.6]


static func tally(kind: StringName) -> StringName:
	return StringName("shifts_" + kind)


static func done(book: TownBook, kind: StringName) -> int:
	return book.count(tally(kind))


## 0 to 3.
static func grade(book: TownBook, kind: StringName) -> int:
	var out := 0
	for i in FROM.size():
		if done(book, kind) >= FROM[i]:
			out = i
	return out


static func title(book: TownBook, kind: StringName) -> String:
	return ALL[kind].grades[grade(book, kind)]


static func rate(book: TownBook, kind: StringName) -> float:
	return RATES[grade(book, kind)]


## Shifts until the next grade, 0 at the top.
static func to_next(book: TownBook, kind: StringName) -> int:
	var now := grade(book, kind)
	return 0 if now == FROM.size() - 1 else int(FROM[now + 1]) - done(book, kind)


## Counts a finished shift. Returns whether it brought a new grade.
static func finish(book: TownBook, kind: StringName) -> bool:
	var before := grade(book, kind)
	book.add(tally(kind))
	return grade(book, kind) > before
