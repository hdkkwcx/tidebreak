class_name SideStories
extends TownPart
## Runs the eight small stories of Quests and what Pasts has hidden in the houses: rows in the talks, things to look at, and
## what she gets in the end.

const WARMTH := 5

var _fitted: Array[StringName] = []  # houses whose past has its place already


func fit(rooms: Dictionary) -> void:
	for id: StringName in Quests.ALL:
		var steps: Array = Quests.ALL[id].steps
		for i in steps.size():
			if steps[i].has("place") and rooms.has(steps[i].place):
				town._spot(steps[i].place, steps[i].at, _look_words.bind(id, i), _look.bind(id, i), 0.75)
	_fit_pasts(rooms)


## The rooms of the other island come later, or all at once if the game was saved over there.
func fit_later(rooms: Dictionary) -> void:
	_fit_pasts(rooms)


func _fit_pasts(rooms: Dictionary) -> void:
	for place: StringName in Pasts.ALL:
		if rooms.has(place) and not _fitted.has(place):
			_fitted.append(place)
			town._spot(place, Pasts.ALL[place].at, _past_words.bind(place), _find.bind(place), 0.7)


# ---- talks ---------------------------------------------------------------------------------------------------------------

func rows(who: StringName) -> Array:
	var out: Array = []
	for id: StringName in Quests.ALL:
		var step := Quests.next(town.book, id)
		if step.get("who", &"") != who or not Quests.is_open(town.book, id):
			continue
		var cost: int = step.get("cost", 0)
		var short := ""
		if step.has("best") and town.book.best(step.best[0]) < step.best[1]:
			short = "%s points first" % UiStyle.grouped(step.best[1])
		out.append(Town._row(step.row, Quests.ALL[id].title, short if short != "" else "%d marks" % cost if cost > 0 else "", _say.bind(id), short == "" and game.profile.money >= cost))
	return out


func _say(id: StringName) -> String:
	var step := Quests.next(town.book, id)
	if not step.has("who") or step.has("cost") and not game.profile.spend(step.cost):
		return ""
	_go_on(id, step.who)
	return step.says


# ---- things to look at -----------------------------------------------------------------------------------------------------

func _look_words(id: StringName, i: int) -> Array:
	if Quests.step_of(town.book, id) != i or town.is_busy() or game.director.mission:
		return []
	var step: Dictionary = Quests.ALL[id].steps[i]
	return [&"interact", step.prompt] if Quests.suits(step, game.profile.hour) else []


func _look(id: StringName, i: int) -> void:
	var step: Dictionary = Quests.ALL[id].steps[i]
	if step.has("hold") and not await town.hold(step.hold, &"Interact"):
		return
	if Quests.step_of(town.book, id) != i:
		return
	Events.message.emit(step.finds, clampf(step.finds.length() * 0.055, 5.0, 11.0))
	_go_on(id, &"")


func _go_on(id: StringName, who: StringName) -> void:
	var book := town.book
	Quests.advance(book, id)
	if Quests.is_done(book, id):
		var one: Dictionary = Quests.ALL[id]
		game.profile.earn(one.marks)
		for step: Dictionary in one.steps:
			if step.has("who"):
				who = step.who  # whoever the story is about hears of it last
		if who != &"":
			town.warm(who, WARMTH)
		game.hud.announce.call_deferred(one.title, one.done, "%d marks. %d of %d stories" % [one.marks, finished(), Quests.ALL.size()])
	else:
		AudioDirector.play_ui(&"ui_notify")
		game.hud.note(Quests.ALL[id].title, Quests.next(book, id).goal)
	town._save()


func finished() -> int:
	return Quests.ALL.keys().filter(func(id: StringName) -> bool: return Quests.is_done(town.book, id)).size()


# ---- what the houses were ------------------------------------------------------------------------------------------------------

func _past_words(place: StringName) -> Array:
	return [] if Pasts.knows(town.book, place) or town.is_busy() or game.director.mission else [&"interact", Pasts.ALL[place].prompt]


func _find(place: StringName) -> void:
	var book := town.book
	if Pasts.knows(book, place):
		return
	Pasts.learn(book, place)
	AudioDirector.play_ui(&"ui_notify")
	Events.message.emit(Pasts.ALL[place].text, 9.0)
	var many := Pasts.known(book)
	if many == Pasts.ALL.size() and book.count(&"pasts_paid") == 0:
		book.add(&"pasts_paid")
		game.profile.earn(Pasts.REWARD)
		for home: StringName in HomePieces.SPOTS:
			town.life.homes.give(home, &"picture_town")
		game.hud.announce(Pasts.ALL[place].title, "The town as it was", "All %d houses. Maud has drawn them for your wall, and the Harbour Museum pays %d marks" % [many, Pasts.REWARD])
	else:
		game.hud.announce(Pasts.ALL[place].title, Places.title(place), "%d of %d houses remember" % [many, Pasts.ALL.size()])
	town._save()
