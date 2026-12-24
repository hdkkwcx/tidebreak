class_name CarShop
extends Shop
## Coldwell Motor Works: repairs, paint, tyres, and room for four cars.

const ROOM := 4
const RESPRAY_PRICE := 300
const SCRAP_VALUE := 20000  # used for cars that are never sold, such as patrol cars
const PAINTS := {
	&"shoal": ["Shoal green", Color(0.09, 0.27, 0.29, 0.5)], &"signal": ["Signal red", Color(0.62, 0.07, 0.05, 0.25)],
	&"mustard": ["Mustard", Color(0.78, 0.5, 0.07, 0.2)], &"gull": ["Gull white", Color(0.84, 0.85, 0.82, 0.15)],
	&"pitch": ["Pitch black", Color(0.02, 0.02, 0.024, 0.45)], &"slate": ["Slate", Color(0.24, 0.28, 0.31, 0.7)],
	&"deep": ["Deep water", Color(0.03, 0.1, 0.3, 0.8)], &"kelp": ["Kelp", Color(0.2, 0.24, 0.07, 0.55)],
}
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
	if is_instance_valid(car) and not car.wrecked:
		var hurt := damage_share()
		out.append(_row(&"repair", "Repair", "Panels, glass and engine, back to new." if hurt > 0.0 else "Nothing to put right.", repair_price(), &"buy" if hurt > 0.0 else &"none", "Sound"))
		for id: StringName in TYRES:
			var fitted := tyres_of(car) == id
			out.append(_row(id, TYRES[id][0], TYRES[id][1], TYRES[id][2], &"using" if fitted else &"buy", "Fitted" if fitted else ""))
		for id: StringName in PAINTS:
			var same: bool = car.paint.is_equal_approx(PAINTS[id][1])
			out.append(_row(id, PAINTS[id][0], "", RESPRAY_PRICE, &"using" if same else &"buy", "Now" if same else ""))
		var full := profile.garage.size() >= ROOM
		out.append(_row(&"store", "Leave it here", "%d of %d bays taken." % [profile.garage.size(), ROOM], 0, &"none" if full else &"owned", "Full" if full else "Free"))
	for i in profile.garage.size():
		var kept := profile.garage[i]
		out.append(_row(StringName("take_%d" % i), CarSpec.named(kept.type).display_name, "%d%% sound, %s" % [roundi(kept.health * 100.0), TYRES[kept.tyres][0].to_lower()], 0, &"owned", "Take out"))
	return out


## 0 for a sound car, 1 for one about to burn. Dents alone count a little.
func damage_share() -> float:
	if not is_instance_valid(car):
		return 0.0
	var share := 1.0 - clampf(car.health / car.spec.health, 0.0, 1.0)
	return maxf(share, 0.02 if not car.damage._dents.is_empty() else 0.0)


func repair_price() -> int:
	var worth := car.spec.price if car.spec.price > 0 else SCRAP_VALUE
	return maxi(int(snappedf(damage_share() * worth * 0.12, 10.0)), 40) if damage_share() > 0.0 else 0


static func tyres_of(which: Car) -> StringName:
	return which.get_meta(&"tyres", &"harbour")


static func fit(which: Car, tyres: StringName) -> void:
	which.set_meta(&"tyres", tyres)
	which.grip = which.spec.grip * float(TYRES[tyres][3])


func _hand_over(id: StringName, _entry: Dictionary) -> void:
	if id == &"repair":
		_renew()
	elif TYRES.has(id):
		fit(car, id)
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
	next.transform = old.transform
	next.handbrake = true
	var inside := player.car == old
	if inside:
		player.leave_car()
	var parent := old.get_parent()
	fit(next, tyres_of(old))
	parent.remove_child(old)
	old.queue_free()
	parent.add_child(next)
	if inside:
		player.enter_car(next)
	car = next


func _store() -> void:
	profile.garage.append({"type": car.spec.id, "paint": car.paint, "health": car.health / car.spec.health, "tyres": tyres_of(car)})
	if player.car == car:
		player.leave_car()
		player.place(Transform3D(garage_at.basis, garage_at * Story.STAND + Vector3.UP * 0.2))
	car.get_parent().remove_child(car)
	car.queue_free()
	car = null


func _take_out(index: int) -> void:
	var kept: Dictionary = profile.garage.pop_at(index)
	var next := Car.create(kept.type)
	if kept.paint != Color.TRANSPARENT:  # cars from older saves come in any colour
		next.paint = kept.paint
	next.transform = _bay().translated(Vector3.UP * 0.3)
	next.handbrake = true
	player.get_parent().add_child(next)
	next.health = maxf(kept.health, 0.05) * next.spec.health
	fit(next, kept.tyres)
	car = next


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
		for other in player.get_tree().get_nodes_in_group("cars"):
			free = free and (other as Node3D).global_position.distance_to(spot.origin) > 5.5
		if free:
			return spot
	return forward
