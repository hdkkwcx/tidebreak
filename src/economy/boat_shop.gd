class_name BoatShop
extends Shop
## Tidebreak Boatyard: Teodor sells boats, mends and paints them, and keeps three of Ines's at the jetty.

const ROOM := 3
const STOCK: Array[StringName] = [&"tern", &"auk", &"gannet", &"dunlin"]
const ABOUT := {
	&"tern": "Open workboat. Light, quick to turn, forgives most things.",
	&"auk": "Crab boat with a wheelhouse. Slow, and shrugs off a ramming.",
	&"gannet": "Varnished runabout. Quick, and the handsomest thing on this side of the island.",
	&"dunlin": "Rigid inflatable. Nothing afloat here is faster. Wet, loud, and you stand.",
}
const PAPERS := 0.18  # share of a boat's price for papers that say it was always hers
const SECOND_HAND := 0.55
const RESPRAY_PRICE := 450

var moorings: Moorings
## The boat being talked about: an entry of the profile, or a boat at the jetty that is not hers.
var kept := {}
var visitor: Boat


func title() -> String:
	return Places.title(&"boatyard")


## Starts with the boat she came in, or one of her own.
func pick_first() -> void:
	var boat := player.car as Boat if player.car is not Trawler else null  # nobody has papers for that one
	if boat == null:
		boat = _visiting()
	if boat and Moorings.slip_of(boat).is_empty():
		visitor = boat
	elif boat:
		kept = Moorings.slip_of(boat)
	elif not profile.boats.is_empty():
		kept = profile.boats[0]


func has_boat() -> bool:
	return not kept.is_empty() or is_instance_valid(visitor)


## Which page of the price list a row belongs on.
static func group_of(id: StringName) -> StringName:
	if CarShop.PAINTS.has(id):
		return &"paint"
	if id.begins_with("new_"):
		return &"new"
	if id == &"sell":
		return id
	return &"kept" if id.begins_with("pick_") else &""


func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var full := profile.boats.size() >= ROOM
	if is_instance_valid(visitor):
		var papers := int(snappedf(visitor.spec.price * PAPERS, 50.0))
		out.append(_row(&"keep", "Keep this %s" % visitor.spec.display_name, "Teodor finds papers for it and does not ask.", papers, &"none" if full else &"buy", "No room" if full else ""))
	if not kept.is_empty():
		var hurt := damage_share()
		out.append(_row(&"repair", "Repair", "Planks, glass and engine, back to new." if hurt > 0.0 else "Nothing to put right.", repair_price(), &"buy" if hurt > 0.0 else &"none", "Sound"))
		for id in CarShop.paints(profile):
			var same: bool = kept.paint.is_equal_approx(CarShop.PAINTS[id][1])
			out.append(_row(id, CarShop.PAINTS[id][0], "", RESPRAY_PRICE, &"using" if same else &"buy", "Now" if same else ""))
		out.append(_row(&"sell", "Yes, sell it", "It is gone for good.", 0, &"owned", "+%s" % UiStyle.grouped(worth())))
	for id in STOCK:
		out.append(_row(StringName("new_" + id), CarSpec.named(id).display_name, ABOUT[id], CarSpec.named(id).price, &"none" if full else &"buy", "No room" if full else ""))
	for i in profile.boats.size():
		var entry := profile.boats[i]
		var now := is_same(entry, kept)
		out.append(_row(StringName("pick_%d" % i), CarSpec.named(entry.type).display_name, condition(entry), 0, &"using" if now else &"owned", "This one" if now else "Look at it"))
	return out


func condition(entry: Dictionary) -> String:
	var boat := moorings.boat_of(entry) if moorings else null
	var where := "at the jetty" if boat == null or Berths.frame(Berths.YARD).origin.distance_to(boat.global_position) < 60.0 else "out"
	return "%d%% sound, %s" % [roundi(_health(entry) * 100.0), where]


func spec() -> CarSpec:
	return visitor.spec if is_instance_valid(visitor) else CarSpec.named(kept.type) if not kept.is_empty() else null


func paint() -> Color:
	return visitor.paint if is_instance_valid(visitor) else kept.get("paint", Color.WHITE)


func damage_share() -> float:
	return clampf(1.0 - _health(kept), 0.0, 1.0) if not kept.is_empty() else 0.0


func repair_price() -> int:
	return maxi(int(snappedf(damage_share() * CarSpec.named(kept.type).price * 0.12, 10.0)), 40) if damage_share() > 0.0 else 0


## What Teodor's friend pays.
func worth() -> int:
	return int(snappedf(CarSpec.named(kept.type).price * SECOND_HAND * lerpf(0.4, 1.0, _health(kept)), 50.0)) if not kept.is_empty() else 0


func _health(entry: Dictionary) -> float:
	var boat := moorings.boat_of(entry) if moorings else null
	return clampf(boat.health / boat.spec.health, 0.0, 1.0) if boat else entry.health


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	if id == &"repair":
		_renew()
	elif id == &"keep":
		kept = Moorings.describe(visitor)
		profile.boats.append(kept)
		moorings.keep(visitor, kept)
		visitor = null
	elif id == &"sell":
		_sell()
	elif CarShop.PAINTS.has(id):
		kept.paint = CarShop.PAINTS[id][1]
		var boat := moorings.boat_of(kept)
		if boat:
			boat.paint = kept.paint
	elif id.begins_with("new_"):
		var type := StringName(id.trim_prefix("new_"))
		kept = {"type": type, "paint": CarSpec.named(type).paints[0], "health": 1.0}
		visitor = null
		profile.boats.append(kept)
		moorings.bring_round(kept)
	elif id.begins_with("pick_"):
		kept = profile.boats[int(id.trim_prefix("pick_"))]
		visitor = null


## A mended boat is a new one in the same place, as with cars.
func _renew() -> void:
	kept.health = 1.0
	var old := moorings.boat_of(kept)
	if old == null:
		return
	var at := old.global_transform
	var inside := player.car == old
	if inside:
		player.leave_car()
	old.remove_meta(&"slip")
	old.get_parent().remove_child(old)
	old.queue_free()
	var next := moorings.launch(kept, at.translated(Vector3.UP * CarSpec.named(kept.type).draft))
	if inside:
		player.enter_car(next)


func _sell() -> void:
	profile.earn(worth())
	for i in profile.boats.size():
		if is_same(profile.boats[i], kept):
			profile.boats.remove_at(i)
			break
	var boat := moorings.boat_of(kept)
	if boat:
		if player.car == boat:
			player.leave_car()
		moorings.let_go(boat)
	kept = {}
	pick_first()


## Someone else's boat lying at the yard's jetty with nobody in it, but not the ones that always lie there.
func _visiting() -> Boat:
	for node in player.get_tree().get_nodes_in_group("boats"):
		var boat := node as Boat
		if boat is not Trawler and boat.driver == null and not boat.wrecked and Moorings.slip_of(boat).is_empty() and boat.has_meta(&"taken"):
			var near := Berths.nearest(boat.global_position)
			if near.id == Berths.YARD and near.away < 6.0:
				return boat
	return null
