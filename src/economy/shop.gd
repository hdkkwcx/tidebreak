class_name Shop
extends RefCounted
## What a shop sells and what buying does, without any panel. `items()` lists rows; `buy(id)` returns whether it went through.
## Row keys: id, title, detail, price, state (&"buy", &"owned", &"using" or &"none") and why (words for a row that cannot be bought).

signal changed

var profile: Profile
var player: Player


func title() -> String:
	return ""


## The small line above the name.
func over() -> String:
	return "Clothes"


func items() -> Array[Dictionary]:
	return []


func item(id: StringName) -> Dictionary:
	for entry in items():
		if entry.id == id:
			return entry
	return {}


func can_afford(id: StringName) -> bool:
	var entry := item(id)
	return not entry.is_empty() and entry.price <= profile.money


## Pays for a row and hands it over. Owned things are put to use for nothing.
func buy(id: StringName) -> bool:
	var entry := item(id)
	if entry.is_empty() or entry.state == &"none" or entry.state == &"using":
		return false
	if entry.state == &"buy" and not profile.spend(entry.price):
		return false
	_hand_over(id, entry)
	changed.emit()
	return true


func _hand_over(_id: StringName, _entry: Dictionary) -> void:
	pass


static func _row(id: StringName, name: String, detail: String, price: int, state := &"buy", why := "") -> Dictionary:
	return {"id": id, "title": name, "detail": detail, "price": price, "state": state, "why": why}
