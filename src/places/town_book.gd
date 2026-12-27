class_name TownBook
extends RefCounted
## What the town remembers of Ines: who knows her, what is in her bag, what she has eaten, scores and shifts.
## It writes into one dictionary of the profile, which holds plain data only and is read with defaults, so old saves load.

## Warmth needed for each step of a friendship, and what it is called.
const RANKS := [[0, "Stranger"], [3, "Known here"], [9, "Friend"], [20, "Close friend"]]
const STRANGER := 0
const KNOWN := 1
const FRIEND := 2
const CLOSE := 3

var _profile: Profile


static func of(profile: Profile) -> TownBook:
	var book := TownBook.new()
	book._profile = profile
	return book


func _page(name: StringName) -> Dictionary:
	return _profile.town.get_or_add(name, {})


## Hours since the first midnight, so that things can last over days.
func now() -> float:
	return _profile.day * 24.0 + _profile.hour


# ---- friendship ------------------------------------------------------------------------------------------------------

func warmth(who: StringName) -> int:
	return _page(&"friends").get(who, 0)


func rank(who: StringName) -> int:
	var out := 0
	for i in RANKS.size():
		if warmth(who) >= RANKS[i][0]:
			out = i
	return out


## Warms or cools a friendship. With a reason it counts once a day. Returns whether they have become closer by a step.
func grow(who: StringName, by: int, reason := &"") -> bool:
	if reason != &"" and not once_today(StringName("%s_%s" % [who, reason])):
		return false
	var before := rank(who)
	_page(&"friends")[who] = clampi(warmth(who) + by, 0, 40)
	return rank(who) > before


## True the first time it is asked on a day of the game, and false for the rest of that day.
func once_today(what: StringName) -> bool:
	if done_today(what):
		return false
	_page(&"once")[what] = _profile.day
	return true


func done_today(what: StringName) -> bool:
	return _page(&"once").get(what, -1) == _profile.day


## How often something was done today, for things allowed a few times.
func times_today(what: StringName) -> int:
	var kept: Array = _page(&"often").get(what, [-1, 0])
	return kept[1] if kept[0] == _profile.day else 0


func mark_today(what: StringName) -> void:
	_page(&"often")[what] = [_profile.day, times_today(what) + 1]


# ---- the bag ---------------------------------------------------------------------------------------------------------

func bag() -> Dictionary:
	return _page(&"bag")


func has(item: StringName) -> int:
	return bag().get(item, 0)


func put(item: StringName, count := 1) -> void:
	bag()[item] = has(item) + count


func take(item: StringName) -> bool:
	if has(item) < 1:
		return false
	bag()[item] = has(item) - 1
	if has(item) == 0:
		bag().erase(item)
	return true


# ---- how she feels ---------------------------------------------------------------------------------------------------

## Something that lasts a while, such as a good meal. A second helping starts it anew; it does not add up.
func feel(what: StringName, hours: float) -> void:
	_page(&"feels")[what] = now() + hours


func feels(what: StringName) -> bool:
	return _page(&"feels").get(what, -1.0) > now()


func hours_left(what: StringName) -> float:
	return maxf(_page(&"feels").get(what, 0.0) - now(), 0.0)


func forget(what: StringName) -> void:
	_page(&"feels").erase(what)


# ---- counts and bests ------------------------------------------------------------------------------------------------

func count(what: StringName) -> int:
	return _page(&"counts").get(what, 0)


func add(what: StringName, by := 1) -> int:
	_page(&"counts")[what] = maxi(count(what) + by, 0)
	return count(what)


func best(what: StringName) -> int:
	return _page(&"bests").get(what, 0)


## Keeps a score if it beats her best. Returns whether it did.
func record(what: StringName, score: int) -> bool:
	if score <= best(what):
		return false
	_page(&"bests")[what] = score
	return true


# ---- standing ---------------------------------------------------------------------------------------------------------

const LOWEST := -20
const HIGHEST := 10


## What a district thinks of her, from what was seen there. A point fades with every day.
func standing(district: StringName) -> int:
	var kept: Array = _page(&"standing").get(district, [0, 0])
	return signi(kept[0]) * maxi(absi(kept[0]) - maxi(_profile.day - int(kept[1]), 0), 0)


func sway(district: StringName, by: int) -> void:
	_page(&"standing")[district] = [clampi(standing(district) + by, LOWEST, HIGHEST), _profile.day]


# ---- what the constables hold --------------------------------------------------------------------------------------------

## Stolen goods taken off her, in the locker behind the mesh.
func evidence() -> Dictionary:
	return _page(&"evidence")


## Moves everything stolen from the bag to the locker. Returns how many things that were.
func seize() -> int:
	var count := 0
	for item: StringName in bag().keys():
		if Goods.is_stolen(item):
			evidence()[item] = evidence().get(item, 0) + has(item)
			count += has(item)
			bag().erase(item)
	return count


# ---- her homes ---------------------------------------------------------------------------------------------------------

## What is kept about one home, see Homes.
func home(which: StringName) -> Dictionary:
	return _page(&"homes").get_or_add(which, {})


## Her trunk, which stands in every home at once. Nobody searches it.
func trunk() -> Dictionary:
	return _page(&"trunk")


## Moves one thing from the bag to the trunk, or back.
func stow(item: StringName, away: bool) -> void:
	var from := bag() if away else trunk()
	var to := trunk() if away else bag()
	if from.get(item, 0) < 1:
		return
	from[item] -= 1
	if from[item] == 0:
		from.erase(item)
	to[item] = to.get(item, 0) + 1


## What is kept about a business of hers, see Trade.
func business(which: StringName) -> Dictionary:
	return _page(&"businesses").get_or_add(which, {})


# ---- her bank ----------------------------------------------------------------------------------------------------------

## What Harrier & Lowe keep for her, see BankBook. No arrest, fine or bill reaches it.
func bank() -> Dictionary:
	return _page(&"bank")


## Entries the Law Courts have heard, and the one that is listed, see Hearing.
func court() -> Dictionary:
	return _page(&"court")


## Crates that are hers, and the cars they lie in, see Freight.
func trade() -> Dictionary:
	return _page(&"trade")


## How far she is with each of the guests, see Guests.
func guests() -> Dictionary:
	return _page(&"guests")


# ---- what she was seen in ----------------------------------------------------------------------------------------------

const REMEMBERED := 3  # days


func note_look(outfit: StringName) -> void:
	_page(&"looks")[outfit] = _profile.day


func knows_look(outfit: StringName) -> bool:
	return _page(&"looks").has(outfit) and _profile.day - int(_page(&"looks")[outfit]) < REMEMBERED


func known_looks() -> Array[StringName]:
	var out: Array[StringName] = []
	for outfit: StringName in _page(&"looks"):
		if knows_look(outfit):
			out.append(outfit)
	return out


func clean_look(outfit: StringName) -> void:
	_page(&"looks").erase(outfit)


# ---- hair ------------------------------------------------------------------------------------------------------------

func hair() -> Dictionary:
	return _profile.town.get(&"hair", {})


func cut(style: String, colour: Color) -> void:
	_profile.town[&"hair"] = {"style": style, "colour": colour}
