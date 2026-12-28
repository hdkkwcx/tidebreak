class_name Tuning
extends RefCounted
## What has been done to a car, and what is wrong with it: engine and brakes in two steps each, the colour of its lamps, and
## what use has worn out. A car carries this as the meta `tuning`, a garage entry holds the same keys. Older entries have
## none of them and mean a car as it left the works.

const MORE := {&"engine": [1.0, 1.08, 1.15], &"brakes": [1.0, 1.1, 1.2]}
## What a worn part still gives.
const WORN := {&"engine": 0.8, &"brakes": 0.7, &"tyres": 0.86}
const LAMPS := {
	&"clear": ["Clear lamps", VehicleLamps.PLAIN], &"fog": ["Fog yellow", Color(1.0, 0.74, 0.20)], &"ice": ["Ice white", Color(0.74, 0.88, 1.0)],
	&"sea": ["Sea green", Color(0.42, 1.0, 0.72)], &"dusk": ["Dusk violet", Color(0.80, 0.56, 1.0)],
}
## Shares of what the car costs new. A step costs its own share; the first has to be there before the second.
const COST := {&"engine_1": 0.06, &"engine_2": 0.12, &"brakes_1": 0.03, &"brakes_2": 0.06, &"mend_engine": 0.05, &"mend_brakes": 0.025, &"lamps": 0.01}
const PARTS: Array[StringName] = [&"engine", &"brakes"]
const NAMES := {&"engine": "Engine", &"brakes": "Brakes"}
const WORDS := {
	&"engine_1": "New jets and a clean head. 8% more power.", &"engine_2": "Cam, valves, exhaust. 15% more than the works gave it.",
	&"brakes_1": "Harder linings. They bite 10% better.", &"brakes_2": "Bigger drums, cooled. 20% better than the works'.",
	&"mend_engine": "It has lost a fifth of its pull. Rings and bearings.", &"mend_brakes": "Down to the rivets. New linings all round.",
}


static func of(car: Car) -> Dictionary:
	return car.get_meta(&"tuning", read({}))


## The keys of this in a garage entry, with defaults for whatever is missing.
static func read(kept: Dictionary) -> Dictionary:
	return {"engine": clampi(kept.get("engine", 0), 0, 2), "brakes": clampi(kept.get("brakes", 0), 0, 2),
		"lamps": kept.get("lamps", &"clear") if LAMPS.has(kept.get("lamps", &"clear")) else &"clear", "worn": (kept.get("worn", []) as Array).duplicate()}


static func fit(car: Car, kept: Dictionary) -> void:
	var now := read(kept)
	car.set_meta(&"tuning", now)
	var pull := share(now, &"engine")
	car.engine_power = car.spec.engine_power * pull
	car.max_drive_force = car.spec.max_drive_force * pull
	car.brake_force = car.spec.brake_force * share(now, &"brakes")
	car.bite = maxf(share(now, &"brakes"), 1.0)
	car.lamps.tint = LAMPS[now.lamps][1]


## How much of the works' own strength a part has.
static func share(kept: Dictionary, part: StringName) -> float:
	return WORN[part] if is_worn(kept, part) else float(MORE[part][kept.get(part, 0)]) if MORE.has(part) else 1.0


static func is_worn(kept: Dictionary, part: StringName) -> bool:
	return kept.get("worn", []).has(part)


## Puts a worn part right.
static func mend(car: Car, part: StringName) -> void:
	var now := of(car).duplicate(true)
	now.worn.erase(part)
	fit(car, now)


# ---- on the garage's list --------------------------------------------------------------------------------------------

static func has(id: StringName) -> bool:
	return COST.has(id) and id != &"lamps" or id.begins_with("lamps_")


static func price(car: Car, id: StringName) -> int:
	var worth := car.spec.price if car.spec.price > 0 else CarShop.SCRAP_VALUE
	return maxi(int(snappedf(worth * float(COST[&"lamps" if id.begins_with("lamps_") else id]), 10.0)), 60)


static func rows(car: Car) -> Array[Dictionary]:
	var now := of(car)
	var out: Array[Dictionary] = []
	for part in PARTS:
		var worn := is_worn(now, part)
		if worn:
			var mending := StringName("mend_" + part)
			out.append(Shop._row(mending, "Overhaul the %s" % NAMES[part].to_lower(), WORDS[mending], price(car, mending)))
		if part == &"brakes" and car is Bike:
			continue  # its own already have all that two tyres can hold
		for step: int in [1, 2]:
			var id := StringName("%s_%d" % [part, step])
			var state := &"using" if now[part] >= step else &"buy" if now[part] == step - 1 and not worn else &"none"
			out.append(Shop._row(id, "%s, %s step" % [NAMES[part], ["first", "second"][step - 1]], WORDS[id], price(car, id), state,
				"Fitted" if state == &"using" else "Overhaul it first" if worn else "First step first" if state == &"none" else ""))
	for id: StringName in LAMPS:
		out.append(Shop._row(StringName("lamps_" + id), LAMPS[id][0], "", price(car, &"lamps_"), &"using" if now.lamps == id else &"buy", "Now" if now.lamps == id else ""))
	return out


## Does what a row says.
static func work(car: Car, id: StringName) -> void:
	if id.begins_with("mend_"):
		mend(car, StringName(id.trim_prefix("mend_")))
		return
	var now := of(car).duplicate(true)
	if id.begins_with("lamps_"):
		now.lamps = StringName(id.trim_prefix("lamps_"))
	else:
		now[id.get_slice("_", 0)] = int(id.get_slice("_", 1))
	fit(car, now)


## Colour to show beside a row, or none.
static func swatch(id: StringName) -> Color:
	return LAMPS[StringName(id.trim_prefix("lamps_"))][1] if id.begins_with("lamps_") else Color.TRANSPARENT


## What is not as the works made it, for a line of text: "engine +15%, worn brakes", or nothing.
static func words(kept: Dictionary) -> String:
	var now := read(kept)
	var out: Array[String] = []
	for part in PARTS:
		if now[part] > 0 and not is_worn(now, part):
			out.append("%s +%d%%" % [NAMES[part].to_lower(), roundi((float(MORE[part][now[part]]) - 1.0) * 100.0)])
	if not now.worn.is_empty():
		out.append("worn " + ", ".join(now.worn))
	return ", ".join(out)
