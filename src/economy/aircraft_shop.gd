class_name AircraftShop
extends Shop
## What is done to an aircraft of hers where it is kept: paint in one of several schemes.

var pads: Helipads
## The entry of `Profile.hangar` being worked on. May be empty.
var kept := {}


func title() -> String:
	return Places.title(kept.pad) if not kept.is_empty() else "Hangar"


func spec() -> CarSpec:
	return CarSpec.named(kept.type)


## Which page of the price list a row belongs on.
static func group_of(id: StringName) -> StringName:
	return &"paint" if Livery.SCHEMES.has(id) else &""


func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if kept.is_empty():
		return out
	for id in Livery.SCHEMES:
		var now := Livery.of(kept.get("fittings", {})) == id and (kept.paint as Color).is_equal_approx(Livery.paint(id, spec()))
		out.append(_row(id, Livery.SCHEMES[id][0], Livery.SCHEMES[id][1], Livery.price(spec()), &"using" if now else &"buy", "Now" if now else ""))
	return out


func condition() -> String:
	return "A wreck" if kept.health <= 0.0 else "%d%% sound, %s" % [roundi(kept.health * 100.0), String(Livery.SCHEMES[Livery.of(kept.get("fittings", {}))][0]).to_lower()]


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	if Livery.SCHEMES.has(id):
		Livery.note(kept, id)
		var craft := pads.craft_of(kept)
		if craft:
			craft.fit(kept)
	pads.game.interface.save_game()
