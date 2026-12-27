class_name Hearing
extends RefCounted
## The rules of contesting one entry in the constabulary's book: read it for its flaw, show something for herself, find a last word.
## Nothing is left to luck. The same life brought to the same page ends the same way.
## A page of TownBook holds how many entries of each kind have been heard, and the one that is listed.

const FLAWS := {&"hour": "The hour is wrong", &"place": "The place is wrong", &"person": "That is somebody else", &"none": "It is true as it stands"}
## What the constable wrote: with each flaw the page speaks against itself. The first is without one.
const PAGES := {
	&"none": ["Seen at a quarter past nine in the evening, lamps lit, from the pavement opposite. A woman in work boots, a mechanic by her hands. She did not run until she was called.",
		"Seen shortly after noon by two people who do not know each other. Both say the same: a woman, thirty or so, oil on her sleeve. Both would know her again.",
		"Seen on a dry night by the light of a shop window. The witness stood ten steps away and had time to count them."],
	&"hour": ["Seen at half past one in the afternoon 'by the light of the street lamps, which had just come on'. A woman in work boots.",
		"Written down at six in the morning. The witness 'was on the way home from the late ferry, which had that minute come in, at ten past eleven'.",
		"Seen at noon exactly. 'I remember it well, the moon was over the harbour and nobody was about.'"],
	&"place": ["Seen from the pavement opposite, 'which is on the far side of the harbour'. A woman, thirty or so, in work boots.",
		"Seen on the ferry quay by a man 'who was at that moment waiting for the summit cable car, second in the queue'.",
		"Seen in a street without a name, next to a house without a number. The sketch shows a lighthouse. There is none for two miles."],
	&"person": ["Seen in good light by a careful witness. 'A tall woman, grey at the temples, with a stick. She got into the car with some trouble.'",
		"Seen from ten steps away. 'Short, sixty at least, and singing. She offered me a boiled sweet.'",
		"Seen twice on one evening. 'A young man with a moustache. It may have been a woman's coat.'"],
}
const HARD: Array[StringName] = [&"killing", &"assaulting_constable"]
const STRUCK := 4
const HALVED := 2
const RIGHT := 2
const WRONG := -1
const SHIFTS := 4
const STANDING := 3

## Outcomes.
const OUT := {&"struck": "Struck out", &"halved": "Halved", &"upheld": "It stands"}

var book: TownBook
var profile: Profile
var kind := &""
var score := 0
var round_ := 0  # 0 the page, 1 what she shows, 2 the last word, 3 over
var said := ""


static func of(profile_: Profile) -> Hearing:
	var made := Hearing.new()
	made.profile = profile_
	made.book = TownBook.of(profile_)
	return made


func _kept() -> Dictionary:
	return book.court()


# ---- what can be contested ------------------------------------------------------------------------------------------

func _heard(what: StringName) -> int:
	return _kept().get_or_add("heard", {}).get(what, 0)


func open_entries(what: StringName) -> int:
	return maxi(book.count(StringName("crime_" + what)) - _heard(what), 0)


## What of the fine rests on entries of this kind that nobody has heard yet.
func worth(what: StringName) -> int:
	return mini(open_entries(what) * int(Record.FINES[what]), Record.owed(book))


func matters() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(Record.FINES.keys().filter(func(what: StringName) -> bool: return worth(what) > 0))
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return worth(a) > worth(b))
	return out


## Whoever has paid cannot contest it any more: what is written down by then is closed.
func close_paid() -> void:
	if Record.owed(book) > 0:
		return
	for what: StringName in Record.FINES:
		_close(what)


func _close(what: StringName) -> void:
	if open_entries(what) > 0:
		_kept().get_or_add("heard", {})[what] = book.count(StringName("crime_" + what))


func listed() -> StringName:
	var what: StringName = _kept().get("listed", &"")
	return what if what != &"" and worth(what) > 0 else &""


func enter_in_list(what: StringName) -> void:
	_kept().listed = what


# ---- the hearing ----------------------------------------------------------------------------------------------------

func begin(what: StringName) -> void:
	kind = what
	score = 0
	round_ = 0
	said = ""


## Which flaw the page has, and in which words. It hangs on what was written, so looking again changes nothing.
func _seed() -> int:
	return Record.FINES.keys().find(kind) * 7 + _heard(kind) * 5 + book.count(StringName("crime_" + kind)) * 3


func flaw() -> StringName:
	return [&"hour", &"person", &"none", &"place"][_seed() % 4]


func page() -> String:
	var ways: Array = PAGES[flaw()]
	return ways[(_seed() / 4) % ways.size()]


## What can be said now: [id, title, detail, whether it is there to be said].
func choices() -> Array[Array]:
	match round_:
		0: return _of_the_page()
		1: return _to_show()
		2: return _last_words()
	return []


func _of_the_page() -> Array[Array]:
	return [
		[&"hour", FLAWS[&"hour"], "It cannot have been then.", true],
		[&"place", FLAWS[&"place"], "Nobody can have seen it from there.", true],
		[&"person", FLAWS[&"person"], "Whoever that is, look at me.", true],
		[&"none", FLAWS[&"none"], "I was there. I would like to say why.", true],
	]


func shifts() -> int:
	var out := 0
	for place: StringName in ShiftRound.JOBS:
		out += book.count(StringName("shifts_" + place))
	return out


func _is_described() -> bool:
	return book.knows_look(Wardrobe.worn(profile))


func _to_show() -> Array[Array]:
	var known := book.rank(&"tamm") >= TownBook.KNOWN
	return [
		[&"tamm", "A letter from Sergeant Tamm", "'She pays, and she wipes her feet.' In pencil." if known else "He would have to know you better to write one.", known],
		[&"clothes", "Your own coat", "The book also says what you wore. You are wearing it." if _is_described() else "The book also says what she wore. You have nothing like it on.", true],
		[&"work", "Your wage slips", "%d shifts, all signed for. Somebody who works." % shifts() if shifts() > 0 else "You have none yet. The town has work for those who ask.", shifts() > 0],
		[&"nothing", "Nothing", "Your word, and your hands on the table.", true],
	]


func _after(job: StringName) -> bool:
	return profile.finished.has(job)


func _last_words() -> Array[Array]:
	var often := book.count(StringName("crime_" + kind))
	var out: Array[Array] = [
		[&"once", "'It was the once'", "The book has %s of the kind." % ("one entry" if often == 1 else "%d entries" % often), true],
		[&"work_off", "'Let me work some of it off'", "The archive has forty years of papers and no one to file them.", true],
	]
	if _after(&"open_court"):
		out.append([&"names", "'Ask the four hundred and twelve'", "The names that are back in the register. The table below the bench is empty.", true])
	elif _after(&"closed_session"):
		out.append([&"register", "'Shall we talk about the register?'", "Four hundred and twelve names, one hand. Behind the bench, Registrar Vail has stopped reading.", true])
	out.append([&"silent", "Say no more", "Some have talked themselves into a cell.", true])
	return out


func say(what: StringName) -> void:
	var points := 0
	match round_:
		0:
			var right := what == flaw()
			points = RIGHT if right else WRONG
			said = ("The magistrate reads it again, with a finger. 'So it does. How long has this been lying here?'" if what != &"none" else "'Then we need not quarrel with the page. That saves an hour. Go on.'") if right else \
				"'I have read it three times now, and it does not say that.'" if what != &"none" else "'You were? The page says otherwise, and I had begun to like it.'"
		1:
			match what:
				&"tamm":
					points = 2 if book.rank(&"tamm") >= TownBook.FRIEND else 1
					said = "The magistrate holds the letter to the light. 'Tamm wrote two lines? For Tamm that is a speech.'"
				&"clothes":
					points = -1 if _is_described() else 2
					said = "'That very coat, yes. Thank you. That was a help, though not to you.'" if _is_described() else "Everybody looks from the page to you, and back. Somebody coughs."
				&"work":
					points = 2 if shifts() >= SHIFTS else 1
					said = "'All signed. When does she find the time to be wicked?'" if points == 2 else "'Well. It is a beginning.'"
				&"nothing": said = "'Noted. Nothing.' The pen writes it down all the same."
		2:
			match what:
				&"once":
					points = 1 if book.count(StringName("crime_" + kind)) <= 1 else -2
					said = "'So the book says. Let it stay at that.'" if points > 0 else "The magistrate turns the page, and the next. 'The once.'"
				&"work_off":
					points = 1
					said = "Somewhere below, an archivist looks up without knowing why."
				&"names":
					points = 2
					said = "Nobody speaks. Then the magistrate closes the book a little. 'This court owes some people a careful reading.'"
				&"register":
					points = 2
					said = "Vail: 'I hardly think we need to keep Miss Varga.' It is the quickest anybody has ever heard him speak."
				&"silent": said = "The clock over the door does the talking."
	score += points
	round_ += 1


func outcome() -> StringName:
	var hard := 1 if kind in HARD else 0
	return &"struck" if score >= STRUCK + hard else &"halved" if score >= HALVED + hard else &"upheld"


## Writes it down. Returns what it took off the fine.
func close() -> int:
	var sum := worth(kind)
	var how := outcome()
	var off := sum if how == &"struck" else roundi(sum * 0.5) if how == &"halved" else 0
	book.add(&"owed", -off)
	_close(kind)
	_kept().listed = &""
	book.add(StringName("heard_" + how))
	book.once_today(&"hearing")
	return off
