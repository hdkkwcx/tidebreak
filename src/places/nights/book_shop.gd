class_name BookShop
extends TownPart
## Tidewrack Books: books that teach something small for good, a chart of secrets that gives up one a week, and a chair
## where nobody finds anyone.

const MAP := 60
const WEEK := 7
const OPENINGS: Array[String] = [
	"'The harbour froze only once, and it was the bakers who noticed.'", "'My aunt had three husbands and one good coat.'",
	"'It is not true that I was asleep at the lamp. I had closed my eyes to see better.'", "'Volume Two. By now the reader will have forgiven the goat.'",
	"'This pilot book is out of date in every particular but the rocks.'", "'She came ashore with a trunk, a parrot and an opinion.'",
	"'To whoever finds this copy: the end is torn out. He marries neither.'", "'Tides do not wait. I have asked.'",
]
const CORNER := Vector3(-6.0, 0.0, 10.7)  # the armchair behind the maps

var _homes: Dictionary[StringName, float] = {}  # still without a place to read


func fit(rooms: Dictionary) -> void:
	if not rooms.has(&"books"):
		return
	town._spot(&"books", [3.4, 5.15, 3.4, 7.0], town._served.bind(&"books", "Talk to Maud Ellery"), town._talk.bind(&"maud"), 1.1)
	town._spot(&"books", [-2.9, 5.0, -2.9, 6.0], _chart_words, _open_chart, 0.95)
	var half: float = rooms[&"books"].size.x * 0.5
	town._spot(&"books", [-half + 1.05, 4.2, -half, 4.2], town._always.bind("Read a first line"), _read_a_line, 0.8)
	town._spot(&"books", [half - 1.05, 2.6, half, 2.6], town._always.bind("Read a first line"), _read_a_line, 0.8)
	town._spot(&"books", [CORNER.x + 0.75, CORNER.z - 0.75, CORNER.x, CORNER.z], town._always.bind("Sit down behind the maps"), town._sit.bind(&"books", CORNER, 0.0, _corner_words, _read_a_line), 0.75)


## By the sofa, or where one would be. HomeLife names every home, also those that arrive later. There is nothing to use
## there until she has a book.
func fit_home(home: StringName, half: float) -> void:
	_homes[home] = half


func _physics_process(_delta: float) -> void:
	if _homes.is_empty() or town.book.count(&"books_bought") == 0:
		return
	for home in _homes:
		var half := _homes[home]
		town._spot(home, [half - 1.4, 2.6, half, 2.6], _reading_words.bind(home), _read, 0.85)
	_homes.clear()


func ease_of_search() -> float:
	return Books.UNSEEN if Books.knows(town.book, &"unseen") else 1.0


# ---- over the counter -------------------------------------------------------------------------------------------------

func price(id: StringName) -> int:
	return roundi(town.dearer(&"books", Books.ALL[id].price) * (0.8 if town.book.rank(&"maud") >= TownBook.FRIEND else 1.0))


func rows(who: StringName) -> Array:
	var out: Array = []
	if who != &"maud":
		return out
	for id: StringName in Books.ALL:
		var one: Dictionary = Books.ALL[id]
		var owned := Books.owns(town.book, id)
		var state := str(price(id)) if not owned else ("Read" if Books.knows(town.book, id) else "At home, unread" if Books.evenings(town.book, id) == 0 else "Half read")
		out.append(Town._row(one.title, "%s. %s %s." % [one.author, one.detail, one.gain], state, _buy.bind(id), not owned and game.profile.money >= price(id)))
	if town.book.count(&"secret_chart") == 0:
		out.append(Town._row("The chart of secrets", "It gives up one thing a week. It has never said why.", str(MAP), _buy_chart, game.profile.money >= MAP))
	return out


func _buy(id: StringName) -> String:
	if Books.owns(town.book, id) or not game.profile.spend(price(id)):
		return "Put it back where it was. No, where it WAS."
	Books.buy(town.book, id)
	AudioDirector.play_ui(&"ui_spend")
	town.warm(&"maud", 1, &"book")
	town._save()
	return ["Read it at home, in the evening, sitting down. I can tell when people have not.", "I shall miss that one. I say it of all of them, and it is always so.", "Two evenings. It is not a race. I have seen people race."][town.book.add(&"books_bought") % 3]


func _buy_chart() -> String:
	if town.book.count(&"secret_chart") > 0 or not game.profile.spend(MAP):
		return ""
	town.book.add(&"secret_chart")
	AudioDirector.play_ui(&"ui_spend")
	town._save()
	return "It stays here, in the chest. You may look once a week. If one looks more often it sulks, and shows one the car park."


# ---- the chart of secrets -----------------------------------------------------------------------------------------------

func _week() -> int:
	@warning_ignore("integer_division")
	return game.profile.day / WEEK + 1


func _chart_words() -> Array:
	if town.is_busy():
		return []
	if town.book.count(&"secret_chart") == 0:
		return [&"", "A chart with a price on it. Ask Maud"]
	return [&"interact", "Unfold the chart of secrets"] if town.book.best(&"chart_week") < _week() else [&"", "It has said enough for this week"]


## Something of hers to find: a letter box still shut, or once the bridge is open a mast that is silent. [where, words], or nothing.
func secret() -> Array:
	var open: Array = []
	for i in LettersText.ALL.size():
		if not game.profile.letters.has(i):
			var at := Letters.spot(i)
			open.append([Vector3(at.x, game.map.height(at.x, at.y), at.y), "a small cross, and beside it in pencil: 'Number %d. %s'" % [i + 1, LettersText.ALL[i].hint]])
	for mast in game.masts.all:
		if not game.masts.is_lit(mast.index) and not game.profile.masts_found.has(mast.index):
			open.append([mast.front.origin, "a thin line standing up from Skelmar, and the words: 'It used to hum.'"])
	return open[hash([&"chart", _week()]) % open.size()] if not open.is_empty() else []


func _open_chart() -> void:
	if not await town.hold(1.6, &"Interact"):
		return
	var found := secret()
	town.book.record(&"chart_week", _week())
	if found.is_empty():
		Events.message.emit("The chart is blank but for one line: 'You have been everywhere. Go home.'", 6.0)
	else:
		game.interface.set_waypoint(found[0])
		Events.message.emit("On the chart there is %s It is on your chart as well now." % found[1], 8.0)
	AudioDirector.play_ui(&"ui_notify")
	town._save()


# ---- reading ------------------------------------------------------------------------------------------------------------

func _read_a_line() -> void:
	AudioDirector.play_ui(&"cloth")
	Events.message.emit(OPENINGS[town.book.add(&"first_lines") % OPENINGS.size()], 5.0)


func _corner_words() -> Array:
	return [] if town.is_busy() else [&"interact", "Take a book from the pile"]


static func is_evening(hour: float) -> bool:
	return hour >= 18.0 or hour < 4.0


func _reading_words(home: StringName) -> Array:
	if town.is_busy() or game.director.mission or Interiors.HOMES.has(home) and not town.life.homes.is_hers(home):
		return []
	var id := Books.open_one(town.book)
	if id == &"":
		return []
	if town.book.feels(&"read_enough"):
		return [&"", "Enough pages for one evening"]
	if not is_evening(game.profile.hour):
		return [&"", "'%s' is for the evening" % Books.ALL[id].title]
	return [&"interact", "%s '%s'" % ["Read" if Books.evenings(town.book, id) == 0 else "Finish", Books.ALL[id].title]]


func _read() -> void:
	var id := Books.open_one(town.book)
	if id == &"" or town.book.feels(&"read_enough"):
		return
	var one: Dictionary = Books.ALL[id]
	var page: String = one.pages[mini(Books.evenings(town.book, id), one.pages.size() - 1)]
	AudioDirector.play_ui(&"cloth")
	var done := [false]
	await town.pass_time(Books.HOURS, func() -> void:
		done[0] = Books.read(town.book, id)
		town.book.feel(&"read_enough", Books.APART))
	town._feel()
	Events.message.emit(page, 7.0)
	if done[0]:
		game.hud.announce(one.title, "Read to the end", one.gain)
		AudioDirector.play_ui(&"ui_notify")
	town._save()
