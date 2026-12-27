class_name Books
extends RefCounted
## What stands on the shelves of Tidewrack Books and is worth taking home. Each is read over two evenings, and leaves Ines
## one small thing for good. The gains are asked for where they count, with knows().

const EVENINGS := 2
const HOURS := 1.5  # an evening with a book
const APART := 10.0  # hours from one evening to the next
const LOCK_ROOM := 1.15  # more room at each pin
const AFTERCARE := 8.0  # hours a dressing goes on working
const REPAIRS := 0.85
const STEADY := 0.85  # of what her hand wanders at darts
const SUPPER := 20.0  # more that her own cooking mends
const ASKING := 0.97
const UNSEEN := 1.08
const SOUND_SLEEP := 4.0  # hours more that a night helps

const ALL := {
	&"locks": {"title": "Small Locks, Patiently", "author": "T. Orrin Vale", "price": 85, "detail": "A locksmith explains why he retired.", "gain": "More room at every pin",
		"pages": ["'A pin tells you when it is home. Most people are talking at the time.'", "'I have opened nine hundred doors. Behind most of them somebody had simply gone to bed.'"]},
	&"dressings": {"title": "The Cook Who Was Also the Doctor", "author": "Berit Sande", "price": 70, "detail": "Eleven months on a grain ship, with one drawer for knives.", "gain": "A dressing goes on mending for eight hours",
		"pages": ["'Boil it. If you are not sure what it is, boil it anyway.'", "'Change the cloth before it asks you to. The mate waited until it asked.'"]},
	&"engines": {"title": "Engines I Have Forgiven", "author": "Old Maddock", "price": 95, "detail": "Forty years below deck. She disagrees with chapter three.", "gain": "Repairs to a car cost less",
		"pages": ["'Nine times in ten it is the cheap part. The tenth time it is the cheap part's neighbour.'", "'Never tell the garage what you think it is. Tell them what it sounds like, and sing it badly.'"]},
	&"hand": {"title": "The Still Hand", "author": "Sister Amabel Roke", "price": 60, "detail": "On lettering. It is mostly about breathing.", "gain": "A calmer hand at darts",
		"pages": ["'Do not hold the breath. Put it down somewhere, as you would a cup.'", "'The line is finished before the pen moves. After that one only has to agree with it.'"]},
	&"supper": {"title": "Supper for One, with Variations", "author": "Lucan Fairweather", "price": 45, "detail": "The variations are onions.", "gain": "What she cooks mends more",
		"pages": ["'Lay the table. You would do it for somebody you liked less.'", "'Salt early, vinegar late, and never read while it is in the pan. Put this down.'"]},
	&"asking": {"title": "What It Costs and What They Ask", "author": "H. Penhallow", "price": 120, "detail": "He sold it himself, from a barrow, at three different prices.", "gain": "Shops of Port Maren ask a little less",
		"pages": ["'Say the number and then look at something else. A gull will do.'", "'Whoever explains the price has already come down.'"]},
	&"unseen": {"title": "On Not Being Noticed", "author": "Anonymous", "price": 110, "detail": "Found behind another book.", "gain": "A search for her ends a little sooner",
		"pages": ["'Carry something dull. Nobody has ever described a woman with a bucket.'", "'Do not hurry, and do not stroll. Go home at the speed of somebody who has forgotten the milk.'"]},
	&"sleep": {"title": "The Sleeper's Almanac", "author": "Dr. Ede Lindqvist", "price": 65, "detail": "A page for every night. Nobody has got past April.", "gain": "A night's rest helps for longer",
		"pages": ["'Third of January. Turn the clock to the wall. It was not going to tell you anything new.'", "'Twelfth of April. The reader is asleep. We may now say what we think of...'"]},
}


static func _key(id: StringName) -> StringName:
	return StringName("read_%s" % id)


static func owns(book: TownBook, id: StringName) -> bool:
	return book.count(StringName("book_%s" % id)) > 0


static func buy(book: TownBook, id: StringName) -> void:
	if not owns(book, id):
		book.add(StringName("book_%s" % id))


static func evenings(book: TownBook, id: StringName) -> int:
	return book.count(_key(id))


## Whether she has read it to the end, and so has what it leaves.
static func knows(book: TownBook, id: StringName) -> bool:
	return evenings(book, id) >= EVENINGS


## The one on the bedside: a book begun comes before a new one.
static func open_one(book: TownBook) -> StringName:
	var out := &""
	for id: StringName in ALL:
		if owns(book, id) and not knows(book, id):
			if evenings(book, id) > 0:
				return id
			out = out if out != &"" else id
	return out


## Turns the pages for an evening. Returns whether the book is finished.
static func read(book: TownBook, id: StringName) -> bool:
	book.add(_key(id), EVENINGS if book.rank(&"maud") >= TownBook.CLOSE else 1)
	return knows(book, id)
