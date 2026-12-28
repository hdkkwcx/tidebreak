class_name ParkedBikes
extends Node3D
## Motorcycles standing about on both islands. In streets where cars park, a place here and there belongs to them: up to three stand side by
## side with their noses at the kerb. Along the avenues, where nobody parks, one stands on the edge of the pavement now and then.
## Which places these are follows from the map alone, so they are the same on every day and in every game.

const RANGE := 115.0
const MOST := 9
const SHARES := {&"town": 9, &"city": 10, &"docks": 13, &"farm": 13}  ## Every how manyth place is theirs, by the kind of traffic.
const ROAD_BIKES := {&"town": 0.14, &"city": 0.18, &"docks": 0.2, &"farm": 0.4}  ## The rest are scooters.
const APART := 1.55
const NOSE_IN := deg_to_rad(68.0)  ## From along the road to the kerb.
const BESIDE_ROAD := 0.56  ## Of one on the pavement, from the kerb.
const EVERY := 95.0  ## Metres of avenue for each of those.
const WIDE_PAVEMENT := 3.0  ## Narrower ones are left to the people.
const SURVEY_STEP := 15.0
const LEFT_LYING := 80  ## Half seconds.
const RIDDEN := &"ridden"
const LAIN := &"lain"

class Place:
	var at: Array[Transform3D] = []  # one for each bike
	var types: Array[StringName] = []

var world: PortMaren

var _slots: Dictionary[int, Place] = {}  # by index in the list of parking places, null for a place of the cars
var _along: Dictionary[int, Array] = {}  # road: its places on the pavement
var _close: Array[Place] = []  # those near her when she was last at `_asked`
var _asked := Vector3.INF
var _parking := 0
var _here: Dictionary[Place, Array] = {}  # the bikes of the places filled now
var _left: Array = []  # bikes whose place is far behind: she rode them here, or they are still near her


## Whether a parking place is theirs, so that no car is put there.
func takes(index: int) -> bool:
	return _slot(index) != null


## The kinds of place are asked from the traffic's own table.
func _mix(at: Vector3) -> StringName:
	return world.game.population.life.mix(at)


func _slot(index: int) -> Place:
	if not _slots.has(index):
		_slots[index] = null
		var spot := world.atlas.parking[index]
		if not world.atlas.parking_mix.has(index) and world.atlas.road_clearance(spot.origin.x, spot.origin.z) <= 0.0:  # at the kerb, not in a car park
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(["bikes", spot.origin.snappedf(0.1)])
			var mix := _mix(spot.origin)
			if rng.randi() % int(SHARES[mix]) == 0:
				_slots[index] = _row(spot, mix, rng)
	return _slots[index]


static func _row(spot: Transform3D, mix: StringName, rng: RandomNumberGenerator) -> Place:
	var place := Place.new()
	var count: int = [1, 1, 2, 2, 3][rng.randi() % 5] if mix != &"farm" else 1
	for i in count:
		var turned := spot.basis * Basis(Vector3.UP, -NOSE_IN + rng.randf_range(-0.09, 0.09))
		place.at.append(Transform3D(turned, spot * Vector3(rng.randf_range(-0.05, 0.12), 0.0, (i - (count - 1) * 0.5) * APART + rng.randf_range(-0.1, 0.1))))
		place.types.append(_type(mix, rng))
	return place


static func _type(mix: StringName, rng: RandomNumberGenerator) -> StringName:
	return &"road_bike" if rng.randf() < ROAD_BIKES[mix] else &"scooter"


## Those on the pavement of one road.
func _beside(road: int) -> Array:
	if _along.has(road):
		return _along[road]
	var out: Array[Place] = []
	_along[road] = out
	var map := world.atlas
	var facts := map.info[road]
	if facts.pavement < WIDE_PAVEMENT or facts.parking:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["bikes", map.graph.roads[road].points[0].snappedf(0.1), road < map.regions[0].map.graph.roads.size()])
	for side: float in [1.0, -1.0]:
		var on := facts.trims[0] + rng.randf_range(16.0, EVERY)
		while on < map.graph.roads[road].length - facts.trims[1] - 16.0:
			var edge := map.frontage(road, side, on)  # +Z leads away from the road
			var at := edge.origin - edge.basis.z * (facts.pavement - BESIDE_ROAD)
			on += EVERY * rng.randf_range(0.7, 1.4)
			if _is_wanted(at):
				continue
			var place := Place.new()
			var ahead := edge.basis.x if rng.randf() < 0.5 else -edge.basis.x
			place.at.append(Transform3D(Basis.looking_at(ahead, Vector3.UP), at))
			place.types.append(_type(_mix(at), rng))
			out.append(place)
	return out


## Whether people or vehicles need this bit of pavement: a door, a stop, a way into a yard.
func _is_wanted(at: Vector3) -> bool:
	var map := world.atlas
	for id in map.interiors:
		if (map.interiors[id].door as Transform3D).origin.distance_to(at) < 9.0:
			return true
	for region in map.regions:
		if region.map.buses:
			for stop: BusLine.Stop in region.map.buses.stops:
				if stop.at.origin.distance_to(at) < 17.0:
					return true
		if region.map is SkelmarMap and (region.map as SkelmarMap).trams.near_stop(at, 6.0, 6.0):
			return true
	for site in map.sites:
		var there := site.front.affine_inverse() * at
		if there.z > -18.0 and there.z < 8.0 and site.mouths.any(func(mouth: Vector2) -> bool: return there.x > mouth.x - 5.0 and there.x < mouth.y + 5.0):
			return true
	return false


## Fills the places near her and clears those left behind. `kept` are spots where a car of hers will stand.
func stock(here: Vector3, kept: Array[Vector3]) -> void:
	var count := 0
	for place: Place in _here.keys():
		if place.at[0].origin.distance_to(here) > RANGE * 1.3:
			_left.append_array(_here[place])
			_here.erase(place)
		else:
			count += _here[place].filter(func(bike: Variant) -> bool: return is_instance_valid(bike) and (bike as Bike).driver == null).size()
	_left = _left.filter(func(bike: Variant) -> bool: return is_instance_valid(bike) and not _is_cleared(bike, here))
	count += _left.filter(func(bike: Bike) -> bool: return bike.driver == null).size()
	_fetch_fallen()
	if count >= MOST:
		return
	for place in _near(here):
		if _here.has(place) or place.at[0].origin.distance_to(here) > RANGE or not world.is_loaded(place.at[0].origin):
			continue
		if kept.any(func(at: Vector3) -> bool: return at.distance_to(place.at[0].origin) < 6.0) or place.at.any(func(at: Transform3D) -> bool: return world.rounds.is_kept_free(at.origin)):
			continue
		if world.is_inside_tree() and Engine.get_process_frames() > 30 and world.game.population._in_view(place.at[0].origin):
			continue
		_here[place] = _put(place)
		count += place.at.size()
		if count >= MOST:
			return


## Takes one away that nobody rides, that is not hers for good and that she is far from.
func _is_cleared(bike: Bike, here: Vector3) -> bool:
	if bike.driver != null or bike.has_meta(&"bay") or bike.global_position.distance_to(here) <= RANGE * 1.2:
		return false
	bike.queue_free()
	return true


func _near(here: Vector3) -> Array[Place]:
	if _asked.distance_to(here) < SURVEY_STEP and _parking == world.atlas.parking.size():
		return _close
	_asked = here
	_parking = world.atlas.parking.size()
	_close.clear()
	for i in _parking:
		if world.atlas.parking[i].origin.distance_squared_to(here) < RANGE * RANGE and _slot(i):
			_close.append(_slot(i))
	for road in world.atlas.graph.roads_near(here, RANGE):
		_close.append_array(_beside(road))
	return _close


func _put(place: Place) -> Array:
	var out := []
	for i in place.at.size():
		if not _has_room(place.at[i], CarSpec.named(place.types[i]).body_size):
			continue
		var bike := Car.create(place.types[i])
		bike.transform = place.at[i].translated(Vector3.UP * 0.12)
		add_child(bike)
		out.append(bike)
	return out


## Lamps, trees, stalls and whoever has left a car there come first.
func _has_room(at: Transform3D, size: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x + 0.3, 1.0, size.z + 0.4)
	query.shape = box
	query.transform = Transform3D(at.basis, at.origin + Vector3.UP * 0.85)
	query.collision_mask = 0b1111
	return world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## One that was knocked over does not lie in the way for ever. `stock` is called twice a second.
func _fetch_fallen() -> void:
	for place: Place in _here:
		for bike: Variant in _here[place]:
			if not is_instance_valid(bike):
				continue
			if (bike as Bike).driver:
				(bike as Bike).set_meta(RIDDEN, true)  # hers now, wherever she drops it
			elif (bike as Bike).fallen and not (bike as Bike).has_meta(RIDDEN):
				(bike as Bike).set_meta(LAIN, (bike as Bike).get_meta(LAIN, 0) + 1)
				if (bike as Bike).get_meta(LAIN) > LEFT_LYING and not world.game.population._in_view((bike as Bike).global_position):
					(bike as Bike).queue_free()
