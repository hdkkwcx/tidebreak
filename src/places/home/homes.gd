class_name Homes
extends RefCounted
## The rules of having a home: what it costs, when the rent falls due, when the door stays shut, and what stands in it.
## TownBook keeps it all: home -> {how: rent or own, due: day, told: day, have: pieces bought, set: slot -> piece}.

const PRICES := {&"flat": 6000, &"cottage": 28000}
const RENTS := {&"flat": 150}  # a week; the cottage is only for sale
const WEEK := 7
const GRACE := 7  # days from the day rent was due until the lock is changed
const LONG_GRACE := 14
const BACK := 0.8  # what a home she owns still brings

var book: TownBook
var profile: Profile


static func of(profile_: Profile) -> Homes:
	var made := Homes.new()
	made.profile = profile_
	made.book = TownBook.of(profile_)
	return made


## &"rent", &"own" or &"" while it is not hers.
func how(home: StringName) -> StringName:
	return StringName(book.home(home).get("how", &""))


func is_hers(home: StringName) -> bool:
	return how(home) != &""


func rent(home: StringName) -> int:
	return roundi(RENTS[home] * (0.9 if book.rank(&"ansel") >= TownBook.FRIEND else 1.0))


func grace() -> int:
	return LONG_GRACE if book.rank(&"ansel") >= TownBook.CLOSE else GRACE


## Weeks unpaid. It stops growing once she is locked out.
func weeks_owed(home: StringName) -> int:
	if how(home) != &"rent":
		return 0
	var late: int = profile.day - int(book.home(home).due)
	return 0 if late < 0 else mini(late, grace() - 1) / WEEK + 1


func owed(home: StringName) -> int:
	return weeks_owed(home) * rent(home) if weeks_owed(home) > 0 else 0


func days_left(home: StringName) -> int:
	return int(book.home(home).due) - profile.day


func is_locked(home: StringName) -> bool:
	return not is_hers(home) or how(home) == &"rent" and -days_left(home) >= grace()


## The first week is paid on the spot.
func take(home: StringName) -> bool:
	if is_hers(home) or not RENTS.has(home) or not profile.spend(rent(home)):
		return false
	book.home(home).merge({"how": &"rent", "due": profile.day + WEEK}, true)
	return true


func buy(home: StringName) -> bool:
	if how(home) == &"own" or not profile.spend(PRICES[home] + owed(home)):
		return false
	book.home(home).merge({"how": &"own"}, true)
	return true


func worth(home: StringName) -> int:
	return roundi(PRICES[home] * BACK) if how(home) == &"own" else 0


## Hands back the key. Her furniture is stored, and stands there again if she returns.
func give_up(home: StringName) -> void:
	profile.earn(maxi(worth(home) - owed(home), 0))
	book.home(home).erase("how")
	book.home(home).erase("due")


## Settles what is owed, at the desk.
func pay(home: StringName) -> bool:
	if owed(home) == 0 or not profile.spend(owed(home)):
		return false
	book.home(home).due = profile.day + WEEK
	return true


## Rent day. Returns [&"paid" or &"short" or &"locked", home, sum] for whatever there is to say, each once.
func collect() -> Array:
	for home: StringName in RENTS:
		if how(home) != &"rent" or days_left(home) > 0:
			continue
		var kept := book.home(home)
		if is_locked(home):
			if kept.get("told", &"") != &"locked":
				kept.told = &"locked"
				return [&"locked", home, owed(home)]
			continue
		var sum := owed(home)
		if pay(home):
			kept.told = &""
			return [&"paid", home, sum]
		if kept.get("told", &"") != &"short":
			kept.told = &"short"
			return [&"short", home, sum]
	return []


# ---- what stands in it ----------------------------------------------------------------------------------------------

func has(home: StringName, piece: StringName) -> bool:
	return (book.home(home).get("have", []) as Array).has(piece)


func give(home: StringName, piece: StringName) -> void:
	if not has(home, piece):
		(book.home(home).get_or_add("have", []) as Array).append(piece)


func put(home: StringName, slot: StringName, piece: StringName) -> void:
	(book.home(home).get_or_add("set", {}) as Dictionary)[slot] = piece


## slot -> piece
func standing(home: StringName) -> Dictionary:
	return book.home(home).get("set", {})


## How well one sleeps there: every piece adds its own.
func comfort(home: StringName) -> int:
	var out := 0
	for slot: StringName in standing(home):
		out += HomePieces.ALL.get(standing(home)[slot], {}).get("comfort", 0)
	return out


## Hours for which a night there does her good.
func rest(home: StringName) -> float:
	var good := comfort(home)
	return 0.0 if good == 0 else minf(4.0 + good * 0.6, 20.0)
