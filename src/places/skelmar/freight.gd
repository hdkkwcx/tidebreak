class_name Freight
extends RefCounted
## Crates that are hers, and the car they lie in. The page of TownBook holds what each load is; a car only carries its number, so a car
## that is written down, stored, mended or fetched keeps its load, and no crate can be in two of them.
##   loads: number -> {good: [[crates, day they were packed], ...]}
##   cars: number -> what CarShop.describe() wrote of the car, with `at` and what ties it to her garage
##   sold: {day, "side_good": crates}, which presses the price until midnight

var profile: Profile
var book: TownBook


static func of(profile_: Profile) -> Freight:
	var made := Freight.new()
	made.profile = profile_
	made.book = TownBook.of(profile_)
	return made


func loads() -> Dictionary:
	return book.trade().get_or_add("loads", {})


func cars() -> Dictionary:
	return book.trade().get_or_add("cars", {})


func has(load_id: int) -> bool:
	return loads().has(load_id)


func count(load_id: int, good := &"") -> int:
	var out := 0
	for one: StringName in loads().get(load_id, {}):
		if good == &"" or one == good:
			for lot: Array in loads()[load_id][one]:
				out += lot[0]
	return out


func goods(load_id: int) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(loads().get(load_id, {}).keys())
	return out


## Days since the oldest of them was packed.
func age(load_id: int, good: StringName) -> int:
	return maxi(profile.day - int(loads()[load_id][good][0][1]), 0)


func sold_today(good: StringName, side: StringName) -> int:
	var sold: Dictionary = book.trade().get("sold", {})
	return sold.get("%s_%s" % [side, good], 0) if sold.get("day", -1) == profile.day else 0


## How many crates of this she can take now: by her purse and by the room in the boot.
func can_buy(load_id: int, type: StringName, good: StringName, side: StringName) -> int:
	return clampi(profile.money / Market.price(good, side, profile.day), 0, maxi(Market.boot(type) - count(load_id), 0))


## Pays for crates and puts them in. Returns the number of the load, a new one if there was none, or 0 if it could not be.
func buy(load_id: int, type: StringName, good: StringName, side: StringName, crates: int) -> int:
	if crates < 1 or Market.GOODS[good].home != side or crates > can_buy(load_id, type, good, side) or not profile.spend(crates * Market.price(good, side, profile.day)):
		return 0
	if not has(load_id):
		load_id = book.trade().get("next", 1)
		book.trade().next = load_id + 1
		loads()[load_id] = {}
	var lots: Array = loads()[load_id].get_or_add(good, [])
	if lots.is_empty() or lots[-1][1] != profile.day:
		lots.append([0, profile.day])
	lots[-1][0] += crates
	return load_id


## What so many crates bring here now. The oldest go first.
func worth(load_id: int, good: StringName, side: StringName, crates: int) -> int:
	var out := 0
	var sold := sold_today(good, side)
	for lot: Array in loads().get(load_id, {}).get(good, []):
		for i in mini(lot[0], crates):
			out += Market.pays(good, side, profile.day, lot[1], sold)
			sold += 1
			crates -= 1
	return out


## Returns what she was paid.
func sell(load_id: int, good: StringName, side: StringName, crates: int) -> int:
	if crates < 1 or crates > count(load_id, good):
		return 0
	var sum := worth(load_id, good, side, crates)
	var sold: Dictionary = book.trade().get("sold", {})
	if sold.get("day", -1) != profile.day:
		sold = {"day": profile.day}
		book.trade().sold = sold
	var key := "%s_%s" % [side, good]
	sold[key] = sold.get(key, 0) + crates
	_take(load_id, good, crates)
	profile.earn(sum)
	book.add(&"crates_sold", crates)
	return sum


func _take(load_id: int, good: StringName, crates: int) -> void:
	var lots: Array = loads()[load_id][good]
	while crates > 0 and not lots.is_empty():
		var some := mini(crates, lots[0][0])
		lots[0][0] -= some
		crates -= some
		if lots[0][0] == 0:
			lots.pop_front()
	if lots.is_empty():
		loads()[load_id].erase(good)
	if loads()[load_id].is_empty():
		lose(load_id)


func lose(load_id: int) -> void:
	loads().erase(load_id)
	cars().erase(load_id)


## What the constables would like to know about.
func unstamped(load_id: int) -> int:
	var out := 0
	for good in goods(load_id):
		if Market.GOODS[good].has("unstamped"):
			out += count(load_id, good)
	return out


func seize(load_id: int) -> int:
	var out := unstamped(load_id)
	for good in goods(load_id):
		if Market.GOODS[good].has("unstamped"):
			_take(load_id, good, count(load_id, good))
	return out
