class_name CarStock
extends RefCounted
## What stands at Copperline Motors, and what it is worth. Four cars a week, drawn from the week's number alone, so that
## they are the same after loading. What is sold is kept by CarDealer.
##
## An offer is a garage entry with `new`, `price`, `week` and `slot` besides.

## What may stand in each place: two new cars, dear and plain, and two used ones, better and cheap. The lorry stays out: it
## does not fit under the gate.
const SLOTS: Array = [[&"coupe", &"pickup", &"tourer", &"sports", &"coupe", &"tourer"], [&"hatch", &"saloon", &"estate", &"van"],
	[&"saloon", &"estate", &"coupe", &"pickup", &"van", &"tourer", &"sports"], [&"farm_truck", &"hatch", &"taxi", &"farm_truck"]]
const FIRST_USED := 2
const BIKES: Array[StringName] = [&"scooter", &"road_bike"]  # one of each, always new, in the places after those
## How much less a used car costs for each fault.
const LESS := {&"engine": 0.08, &"brakes": 0.05, &"tyres": 0.04, &"dents": 0.05}
const LEAST := 0.6  # share of the price as new below which nothing is sold here: more than she ever gives for a car
const PAYS := 0.5  # share of what a car cost that she gives for a sound one


static func week_of(day: int) -> int:
	return floori(day / 7.0)


static func of_week(week: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("copperline %d" % week)
	var out: Array[Dictionary] = []
	var taken: Array[StringName] = []
	for slot in SLOTS.size():
		var choice: Array = SLOTS[slot].filter(func(type: StringName) -> bool: return not taken.has(type))
		var type: StringName = choice[rng.randi() % choice.size()]
		taken.append(type)
		var spec := CarSpec.named(type)
		var offer := {"type": type, "paint": spec.paints[rng.randi() % spec.paints.size()], "health": 1.0, "tyres": &"harbour", "new": slot < FIRST_USED, "price": spec.price, "week": week, "slot": slot}
		offer.merge(Tuning.read({}))
		if not offer.new:
			_wear(offer, rng)
		out.append(offer)
	return out


## The two motorcycles of the week. Only their colour changes.
static func bikes_of(week: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("copperline bikes %d" % week)
	var out: Array[Dictionary] = []
	for i in BIKES.size():
		var spec := CarSpec.named(BIKES[i])
		var offer := {"type": BIKES[i], "paint": spec.paints[rng.randi() % spec.paints.size()], "health": 1.0, "tyres": &"harbour", "new": true, "price": spec.price, "week": week, "slot": SLOTS.size() + i}
		offer.merge(Tuning.read({}))
		out.append(offer)
	return out


## One to three things are the matter with a used car, and it is cheaper for each.
static func _wear(offer: Dictionary, rng: RandomNumberGenerator) -> void:
	var faults := LESS.keys()
	var share := rng.randf_range(0.80, 0.86)
	for i in rng.randi_range(1, 3):
		var fault: StringName = faults.pop_at(rng.randi() % faults.size())
		share -= float(LESS[fault])
		if fault == &"dents":
			offer.health = snappedf(rng.randf_range(0.55, 0.8), 0.01)
		else:
			offer.worn.append(fault)
	offer.price = int(snappedf(CarSpec.named(offer.type).price * maxf(share, LEAST), 50.0))


## 1 for a sound car, less for knocks and worn parts.
static func state(kept: Dictionary) -> float:
	if kept.get("wreck", false):
		return 0.0
	var out: float = clampf(kept.health, 0.0, 1.0)
	for part: StringName in Tuning.read(kept).worn:
		out -= float(LESS.get(part, 0.05))
	return maxf(out, 0.0)


## What Lotte gives for a car with papers. It goes by what it cost, so that no bargain can be sold on at a profit.
static func worth(kept: Dictionary) -> int:
	return int(kept.get("paid", 0) * PAYS * state(kept) / 10.0) * 10 if kept.get("papers", false) else 0


## What a mechanic sees under the bonnet. It is the truth.
static func faults(offer: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if Tuning.is_worn(offer, &"engine"):
		out.append("The engine is tired. A fifth of its pull has gone.")
	if Tuning.is_worn(offer, &"brakes"):
		out.append("The brake linings are down to the rivets.")
	if Tuning.is_worn(offer, &"tyres"):
		out.append("The tyres are bald on the inside, where nobody looks.")
	if offer.health < 1.0:
		out.append("Dents, filled and painted over. It is %d%% sound." % roundi(offer.health * 100.0))
	return out


static func count_words(offer: Dictionary) -> String:
	var count := faults(offer).size()
	return "one thing" if count == 1 else "%s things" % ["no", "one", "two", "three", "four"][count]


## What it would cost at Coldwell to put all that right.
static func to_mend(offer: Dictionary) -> int:
	var worth_new := CarSpec.named(offer.type).price
	var out := (1.0 - float(offer.health)) * worth_new * CarShop.REPAIR
	for part in Tuning.PARTS:
		if Tuning.is_worn(offer, part):
			out += worth_new * float(Tuning.COST[StringName("mend_" + part)])
	if Tuning.is_worn(offer, &"tyres"):
		out += CarShop.TYRES[&"harbour"][2]
	return int(snappedf(out, 10.0))
