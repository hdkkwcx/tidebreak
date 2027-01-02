class_name CarShop
extends Shop
## Coldwell Motor Works: repairs, paint, tyres, tuning, and room for four cars.

const ROOM := 4
const RESPRAY_PRICE := 300
const REPAIR := 0.12  # of what a car costs new, to mend one that is all but gone
const SCRAP_VALUE := 20000  # used for cars that are never sold, such as patrol cars
const PAINTS := {
	&"shoal": ["Shoal green", Color(0.09, 0.27, 0.29, 0.5)], &"signal": ["Signal red", Color(0.62, 0.07, 0.05, 0.25)],
	&"mustard": ["Mustard", Color(0.78, 0.5, 0.07, 0.2)], &"gull": ["Gull white", Color(0.84, 0.85, 0.82, 0.15)],
	&"pitch": ["Pitch black", Color(0.02, 0.02, 0.024, 0.45)], &"slate": ["Slate", Color(0.24, 0.28, 0.31, 0.7)],
	&"deep": ["Deep water", Color(0.03, 0.1, 0.3, 0.8)], &"kelp": ["Kelp", Color(0.2, 0.24, 0.07, 0.55)],
	MAST_RED: ["Mast red", Color(0.72, 0.13, 0.05, 0.1)],
}
const MAST_RED := &"mast_red"  # for whoever has brought back four of the radio masts, see Masts
## Tyre sets: grip compared with the car's own.
const TYRES := {
	&"harbour": ["Harbour tread", "What it left the works with.", 120, 1.0],
	&"cobble": ["Cobble grip", "Softer. Holds on wet setts and tight corners.", 650, 1.06],
	&"slick": ["Coast road slicks", "The most grip money buys here.", 1500, 1.12],
}

var garage_at := Transform3D.IDENTITY
var graph: RoadGraph
## The car being worked on: the one Ines is in, or the one left outside. May be null.
var car: Car


func title() -> String:
	return Places.title(&"garage")


func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_instance_valid(car) and Reclaim.is_wanted(car):
		out.append(_row(&"store", "Leave it here", "It has Copperline's number on it, and Lotte wants it back. Nobody here touches it.", 0, &"none", "Not yours"))
	elif is_instance_valid(car) and is_lent(car):
		out.append(_row(&"store", "Leave it here", "It is only lent to you. They want it back as it is.", 0, &"none", "Not yours"))
	elif is_instance_valid(car) and not car.wrecked:
		var hurt := damage_share()
		out.append(_row(&"repair", "Repair", ("Frame, fork and engine, back to new." if car is Bike else "Panels, glass and engine, back to new.") if hurt > 0.0 else "Nothing to put right.", repair_price(), &"buy" if hurt > 0.0 else &"none", "Sound"))
		for id: StringName in TYRES:
			var fitted := tyres_of(car) == id and not Tuning.is_worn(Tuning.of(car), &"tyres")
			out.append(_row(id, TYRES[id][0], TYRES[id][1], TYRES[id][2], &"using" if fitted else &"buy", "Fitted" if fitted else ""))
		for id in paints(profile):
			var same: bool = car.paint.is_equal_approx(PAINTS[id][1])
			out.append(_row(id, PAINTS[id][0], "", RESPRAY_PRICE, &"using" if same else &"buy", "Now" if same else ""))
		if not CarSpec.ON_CALL.has(car.spec.id):  # nobody tunes what goes back to the hire firm
			out.append_array(Tuning.rows(car))
		var full := profile.garage.size() >= ROOM and CarDelivery.bay_of(car).is_empty()  # a car that was brought to her still has its bay
		if CarSpec.ON_CALL.has(car.spec.id):  # else one call would buy it
			out.append(_row(&"store", "Leave it here", "It belongs to %s. Leave it anywhere, they will fetch it." % CarDelivery.HIRE, 0, &"none", "Hired"))
		else:
			out.append(_row(&"store", "Leave it here", "%d of %d bays taken." % [profile.garage.size(), ROOM], 0, &"none" if full else &"owned", "Full" if full else "Free"))
	for i in profile.garage.size():
		var kept := profile.garage[i]
		var away: bool = kept.get("out", false)
		if kept.get("wreck", false):
			out.append(_row(StringName("take_%d" % i), CarSpec.named(kept.type).display_name, "A write-off. They can build it up again.", CarDelivery.rebuild_price(kept)))
			continue
		out.append(_row(StringName("take_%d" % i), CarSpec.named(kept.type).display_name, condition(kept), 0, &"none" if away else &"owned", "Out" if away else "Take out"))
	return out


## What stands over the list of what is hers.
func kept_title() -> String:
	return title_of(profile.garage)


static func title_of(garage: Array[Dictionary]) -> String:
	return "Your cars and bikes" if garage.any(func(kept: Dictionary) -> bool: return BikeSpec.KINDS.has(kept.type)) else "Your cars"


## A car of a firm's, out for a shift or to be tried, or what belongs to the port and fits into no garage.
static func is_lent(which: Car) -> bool:
	return which.has_meta(&"on_duty") or which is Lifter


## One of somebody else's, lent or wanted back.
static func is_anothers(which: Car) -> bool:
	return is_lent(which) or Reclaim.is_wanted(which)


## 0 for a sound car, 1 for one about to burn. Dents alone count a little.
func damage_share() -> float:
	if not is_instance_valid(car):
		return 0.0
	var share := 1.0 - clampf(car.health / car.spec.health, 0.0, 1.0)
	return maxf(share, 0.02 if not car.damage._dents.is_empty() else 0.0)


func repair_price() -> int:
	var worth := car.spec.price if car.spec.price > 0 else SCRAP_VALUE
	var share := damage_share() * (Books.REPAIRS if Books.knows(TownBook.of(profile), &"engines") else 1.0)
	return maxi(int(snappedf(share * worth * REPAIR, 10.0)), 40) if share > 0.0 else 0


## The paints on offer to her.
static func paints(for_whom: Profile) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in PAINTS:
		if id != MAST_RED or for_whom.mast_gifts > 0:
			out.append(id)
	return out


## What the garage writes down about a car.
static func describe(which: Car) -> Dictionary:
	var kept := {"type": which.spec.id, "paint": which.paint, "health": which.health / which.spec.health, "tyres": tyres_of(which)}
	kept.merge(Tuning.of(which).duplicate(true))
	if which.town != &"":
		kept.town = which.town
	if which.has_meta(&"load"):
		kept.load = which.get_meta(&"load")  # the number of what lies in the boot, see Freight
	return kept


static func condition(kept: Dictionary) -> String:
	if kept.get("wreck", false):
		return "A write-off"
	var more := Tuning.words(kept)
	return "%d%% sound, %s%s" % [roundi(kept.health * 100.0), TYRES[kept.tyres][0].to_lower(), ", " + more if more != "" else ""]


## Puts a car on the streets as it was written down.
static func bring_out(kept: Dictionary, at: Transform3D, parent: Node) -> Car:
	var next := Car.create(kept.type)
	if kept.paint != Color.TRANSPARENT:  # cars from older saves come in any colour
		next.paint = kept.paint
	next.town = kept.get("town", &"")
	next.transform = at
	next.handbrake = true
	parent.add_child(next)
	next.health = maxf(kept.health, 0.05) * next.spec.health
	equip(next, kept)
	if kept.has("load"):
		next.set_meta(&"load", kept.load)
	return next


static func tyres_of(which: Car) -> StringName:
	return which.get_meta(&"tyres", &"harbour")


static func fit(which: Car, tyres: StringName) -> void:
	which.set_meta(&"tyres", tyres)
	which.grip = which.spec.grip * float(TYRES[tyres][3]) * Tuning.share(Tuning.of(which), &"tyres")


## Tyres, tuning and wear as they were written down.
static func equip(which: Car, kept: Dictionary) -> void:
	Tuning.fit(which, kept)
	fit(which, kept.tyres)


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	if id == &"repair":
		_renew()
	elif TYRES.has(id):
		Tuning.mend(car, &"tyres")
		fit(car, id)
	elif Tuning.has(id):
		Tuning.work(car, id)
	elif PAINTS.has(id):
		car.paint = PAINTS[id][1]
	elif id == &"store":
		_store()
	elif id.begins_with("take_"):
		_take_out(int(id.trim_prefix("take_")))


## A repaired car is a new one in the same place: thrown panels and dents cannot be put back on the old body.
func _renew() -> void:
	var old := car
	var next := Car.create(old.spec.id)
	next.paint = old.paint
	next.town = old.town
	next.transform = (old as Bike).set_up() if old is Bike else old.transform
	next.handbrake = true
	var inside := player.car == old
	if inside:
		player.leave_car()
	var parent := old.get_parent()
	equip(next, describe(old))
	if old.has_meta(&"load"):
		next.set_meta(&"load", old.get_meta(&"load"))
	var bay := CarDelivery.bay_of(old)
	if not bay.is_empty():
		old.remove_meta(&"bay")
		CarDelivery.link(next, bay)
	parent.remove_child(old)
	old.queue_free()
	parent.add_child(next)
	if inside:
		player.enter_car(next)
	car = next


func _store() -> void:
	var bay := CarDelivery.bay_of(car)
	if bay.is_empty():
		profile.garage.append(describe(car))
	else:
		bay.merge(describe(car), true)
		bay.out = false
		car.remove_meta(&"bay")
	if player.car == car:
		player.leave_car()
		player.place(Transform3D(garage_at.basis, garage_at * Story.STAND + Vector3.UP * 0.2))
	car.get_parent().remove_child(car)
	car.queue_free()
	car = null


func _take_out(index: int) -> void:
	var kept := profile.garage[index]
	if kept.get("wreck", false):  # paid for just now
		CarDelivery.rebuild(kept)
		return
	car = bring_out(kept, _bay().translated(Vector3.UP * 0.3), player.get_parent())
	if kept.get("papers", false):  # it is hers wherever it stands, and its bay stays its own
		CarDelivery.link(car, kept)
	else:
		profile.garage.remove_at(index)


## A free stretch of kerb in front of the garage.
func _bay() -> Transform3D:
	var out := garage_at * Vector3(4.5, 0, -6.0)
	if graph == null or graph.roads.is_empty():
		return Transform3D(garage_at.basis.rotated(Vector3.UP, PI * 0.5), out)
	var near := Course.nearest_on_road(graph, garage_at.origin)
	var road := graph.roads[near.road]
	var forward := graph.lane_transform(near.road, true, road.lanes - 1, near.along)
	var from_a := forward.origin.distance_to(garage_at.origin) < graph.lane_transform(near.road, false, road.lanes - 1, road.length - near.along).origin.distance_to(garage_at.origin)
	for shift: float in [0.0, 7.0, -7.0, 14.0, -14.0, 21.0]:
		var along: float = clampf(near.along + shift, 4.0, road.length - 4.0)
		var spot := graph.lane_transform(near.road, from_a, road.lanes - 1, along if from_a else road.length - along)
		var free := true
		for other in player.get_tree().get_nodes_in_group("vehicles"):
			free = free and (other as Node3D).global_position.distance_to(spot.origin) > 5.5
		if free:
			return spot
	return forward
