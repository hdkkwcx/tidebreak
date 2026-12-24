class_name ArmsShop
extends Shop
## Keel Street Arms: weapons, ammunition for those Ines owns, and a vest.

const STOCK: Array[StringName] = [&"wrench", &"pistol", &"shotgun", &"smg", &"rifle"]
const ABOUT := {
	&"wrench": "A yard of chrome steel. Never needs loading.",
	&"pistol": "Small, plain and dependable. Twelve rounds.",
	&"shotgun": "Six shells. Settles things across a room, not across a street.",
	&"smg": "Thirty rounds, gone in under three seconds.",
	&"rifle": "Accurate past anything you should be shooting at.",
}
const WRENCH_PRICE := 60
const VEST_PRICE := 400
const MOST_MAGAZINES := 10


func title() -> String:
	return Places.title(&"gun_shop")


func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in STOCK:
		var weapon := Weapon.make(id)
		var owned := _owned(id)
		out.append(_row(id, weapon.title, ABOUT[id], price_of(weapon), &"using" if owned else &"buy", "Yours" if owned else ""))
	for id in STOCK:
		var owned := _owned(id)
		if owned == null or owned.is_melee():
			continue
		var full := owned.reserve >= owned.magazine * MOST_MAGAZINES
		out.append(_row(ammo_id(id), "%s, %d rounds" % [owned.title, rounds(owned)], "You carry %d." % (owned.loaded + owned.reserve), ammo_price(owned),
			&"none" if full else &"buy", "Full" if full else ""))
	var covered := player.health.armour >= 100.0
	out.append(_row(&"vest", "Ballast vest", "Takes most of a bullet until it wears through.", VEST_PRICE, &"none" if covered else &"buy", "Worn" if covered else ""))
	return out


static func ammo_id(weapon: StringName) -> StringName:
	return StringName("ammo_" + weapon)


static func price_of(weapon: Weapon) -> int:
	return weapon.price if weapon.price > 0 else WRENCH_PRICE


static func rounds(weapon: Weapon) -> int:
	return weapon.magazine * 2


static func ammo_price(weapon: Weapon) -> int:
	return maxi(int(snappedf(weapon.price * 0.05, 5.0)), 10)


func _owned(id: StringName) -> Weapon:
	for weapon in player.weapons:
		if weapon.id == id:
			return weapon
	return null


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	if id == &"vest":
		player.health.armour = 100.0
	elif id.begins_with("ammo_"):
		var weapon := _owned(StringName(id.trim_prefix("ammo_")))
		weapon.reserve = mini(weapon.reserve + rounds(weapon), weapon.magazine * MOST_MAGAZINES)
	else:
		player.give(id, Weapon.make(id).magazine)
