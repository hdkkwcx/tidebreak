class_name AircraftShop
extends Shop
## What is done to an aircraft of hers where it is kept: paint in one of several schemes, and in the hangar everything else too: mending,
## building a wreck up again, and which of those inside stands ready before the doors.

const PAGES := {&"": "Hangar", &"paint": "Respray", &"arms": "Gun and rockets", &"kept": "Your aircraft", &"scrap": "Give this one up?"}

var pads: Helipads
var at := &""  ## The pad whose box she stands at.
## The entry of `Profile.hangar` being worked on. May be empty.
var kept := {}


func title() -> String:
	return Places.title(at)


func in_hangar() -> bool:
	return at == Helipads.HANGAR


func spec() -> CarSpec:
	return CarSpec.named(kept.type)


## Which page of the price list a row belongs on.
static func group_of(id: StringName) -> StringName:
	if Livery.SCHEMES.has(id):
		return &"paint"
	if id.begins_with("arms_"):
		return &"arms"
	return &"scrap" if id == &"scrap" else &"kept" if id.begins_with("out_") else &""


func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if in_hangar():
		var guest := pads.visitor_on(at)
		if guest:
			var full := pads.hangar.is_full()
			out.append(_row(&"move", "Keep your %s here" % guest.spec.display_name, "It belongs to %s so far." % Places.title(Helipads.entry_of(guest).pad), 0, &"none" if full else &"owned", "Full" if full else "Take it in"))
		out.append_array(_kept_rows())
	if kept.is_empty():
		return out
	if in_hangar():
		var price := pads.price_of_repair(kept)
		if kept.health <= 0.0:
			out.append(_row(&"repair", "Rebuild", "What is left of it, and the rest new.", price))
		else:
			out.append(_row(&"repair", "Repair", "Skin, glass and engine, back to new." if price > 0 else "Nothing to put right.", price, &"buy" if price > 0 else &"none", "Sound"))
		out.append(_row(&"scrap", "Yes, give it up", "Nobody pays for a machine without papers. It is gone for good.", 0, &"owned", "Gone"))
		if kept.health <= 0.0:
			return out
		out.append_array(_arms_rows())
	for id in Livery.SCHEMES:
		var now := Livery.of(kept.get("fittings", {})) == id and (kept.paint as Color).is_equal_approx(Livery.paint(id, spec()))
		out.append(_row(id, Livery.SCHEMES[id][0], Livery.SCHEMES[id][1], Livery.price(spec()), &"using" if now else &"buy", "Now" if now else ""))
	return out


## Done nowhere but in her own hangar, and only to what stands there.
func _arms_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not CraftArms.fits(spec()):
		return out
	var craft := pads.craft_of(kept)
	if craft and not pads.hangar.holds(craft.global_position):
		out.append(_row(&"arms_fit", "Not here", "The mechanic has to have it before the doors.", 0, &"none", "Away"))
		return out
	var state: StringName = kept.get("fittings", {}).get(CraftArms.SLOT, &"")
	if state != CraftArms.FITTED:
		out.append(_row(&"arms_fit", "Gun and rocket pods", "Off the back of a lorry that never left Sollen. Fire them over a town and everybody comes.",
			0 if state == CraftArms.STOWED else CraftArms.PRICE, &"owned" if state == CraftArms.STOWED else &"buy", "Fit them"))
		return out
	var wants := CraftArms.ROCKETS - int(kept.get("rockets", 0))
	var short := CraftArms.ROUNDS - int(kept.get("rounds", 0))
	out.append(_row(&"arms_rockets", "Rockets", "%d of %d in the drum." % [CraftArms.ROCKETS - wants, CraftArms.ROCKETS], wants * CraftArms.ROCKET_PRICE, &"buy" if wants > 0 else &"none", "Full"))
	out.append(_row(&"arms_rounds", "Belt for the gun", "%d of %d rounds." % [CraftArms.ROUNDS - short, CraftArms.ROUNDS], short * CraftArms.ROUND_PRICE, &"buy" if short > 0 else &"none", "Full"))
	out.append(_row(&"arms_off", "Take the pods off", "They stay in the hangar, with what is in them.", 0, &"owned", "Stow them"))
	return out


func _arm(id: StringName) -> void:
	var fittings: Dictionary = kept.get("fittings", {})
	match id:
		&"arms_fit":
			fittings[CraftArms.SLOT] = CraftArms.FITTED
			kept.rockets = kept.get("rockets", CraftArms.ROCKETS)
			kept.rounds = kept.get("rounds", CraftArms.ROUNDS)
		&"arms_off": fittings[CraftArms.SLOT] = CraftArms.STOWED
		&"arms_rockets": kept.rockets = CraftArms.ROCKETS
		&"arms_rounds": kept.rounds = CraftArms.ROUNDS
	kept.fittings = fittings
	var craft := pads.craft_of(kept)
	if craft:
		craft.fit(kept)


## Choosing one also puts it on the bench: what the other pages offer is for the one before the doors.
func _kept_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all := pads.hangar.entries()
	for i in all.size():
		var now := is_same(all[i], kept)
		out.append(_row(StringName("out_%d" % i), CarSpec.named(all[i].type).display_name, condition_of(all[i]), 0, &"using" if now and all[i].get("outside", false) else &"owned", "Outside" if now else "Put it out"))
	return out


func condition() -> String:
	return condition_of(kept)


func condition_of(entry: Dictionary) -> String:
	var livery: String = Livery.SCHEMES[Livery.of(entry.get("fittings", {}))][0].to_lower()
	return "A wreck" if entry.health <= 0.0 else "%d%% sound, %s" % [roundi(entry.health * 100.0), livery]


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	if Livery.SCHEMES.has(id):
		Livery.note(kept, id)
		var craft := pads.craft_of(kept)
		if craft:
			craft.fit(kept)
	elif id.begins_with("arms_"):
		_arm(id)
	elif id == &"repair":
		pads.renew(kept)
	elif id == &"move":
		kept = Helipads.entry_of(pads.visitor_on(at))
		pads.move(kept, at)
	elif id == &"scrap":
		pads.put_away(kept)
		for i in profile.hangar.size():
			if is_same(profile.hangar[i], kept):
				profile.hangar.remove_at(i)
				break
		var left := pads.hangar.entries()
		kept = left[0] if not left.is_empty() else {}
	elif id.begins_with("out_"):
		kept = pads.hangar.entries()[int(id.trim_prefix("out_"))]
		pads.hangar.bring_out(kept)
	pads.game.interface.save_game()
