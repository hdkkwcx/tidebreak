class_name TrailerYard
extends Node3D
## Tractors and trailers that stand ready in Landfall: at Sound Freight and in the lorry park. Also the key that couples them, and the
## clearing away of whatever is left behind. They are no part of the island's plan, so nothing in that has moved for them.

const NEAR := 130.0  ## Metres within which they are there,
const LEFT := 170.0  ## and from which on those nobody uses are taken away.
const STRAYED := 40.0  ## This far from its stand, the stand counts as empty.
const APART := 6.5  ## Metres that something else must keep from a stand's middle.
const STANDS := 1.0  ## Seconds the pair has stood before it is offered to part them.
const LOOKS := 7.0  ## Metres from the plate to a pin, within which the driver is told what is amiss.
const LOOSE := 6  ## No more stands are filled with so many trailers about.

## Per kind of site: [what, x along the street, metres in from it, degrees turned from facing the street]
const READY: Dictionary[StringName, Array] = {
	&"containers": [[&"trailer", 15.0, 48.3, 0.0], [&"trailer", 19.0, 48.3, 0.0], [&"trailer", 31.0, 48.3, 0.0], [&"tractor", 33.4, 15.5, 90.0], [&"tractor", 33.4, 20.0, 90.0]],
	&"port_lorries": [[&"pair", -30.0, 40.0, 0.0], [&"pair", 20.0, 40.0, 0.0], [&"tractor", -12.0, 20.0, 0.0], [&"tractor", -6.0, 20.0, 0.0], [&"trailer", 30.0, 40.0, 0.0]],
	&"lorry_park": [[&"pair", 8.5, 45.3, 0.0], [&"trailer", -16.5, 50.3, 0.0]],
}

class Stand:
	var what: StringName
	var at: Transform3D
	var here: Array[Car] = []  # what was put there, the tractor first

var game: Game
var is_loaded := func(_at: Vector3) -> bool: return true  # whether there is ground to stand on
var stands: Array[Stand] = []

var _wait := 0.0
var _stood := 0.0
var _mine: Array[Car] = []  # gone from their stands, and trailers anybody has left


static func of(map: WorldMap, on: Game) -> TrailerYard:
	var yard := TrailerYard.new()
	yard.game = on
	for site in map.sites:
		for row: Array in READY.get(site.kind, []):
			var stand := Stand.new()
			stand.what = row[0]
			stand.at = site.front * Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])), Vector3(row[1], 0.05, row[2]))
			yard.stands.append(stand)
	return yard


func _physics_process(delta: float) -> void:
	var tractor := hers()
	_stood = _stood + delta if tractor and tractor.linear_velocity.length() < 0.2 else 0.0
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		tend()


## The tractor she drives, or null.
func hers() -> Tractor:
	return game.player.car as Tractor


# --- The key -------------------------------------------------------------------------------------------------------

## What the key would do now: &"couple", &"uncouple" or nothing.
func offered() -> StringName:
	var tractor := hers()
	if tractor == null or tractor.wrecked or _stood < 0.15:
		return &""
	if tractor.trailer:
		return &"uncouple" if _stood > STANDS and not tractor.letting_go and tractor._drawn >= 1.0 and not tractor.trailer.is_tipped() else &""
	return &"couple" if tractor.under() else &""


## For the prompts: [action, words], or nothing.
func words() -> Array:
	match offered():
		&"couple": return [&"interact", "Couple the trailer"]
		&"uncouple": return [&"interact", "Uncouple the trailer"]
	var tractor := hers()
	if tractor == null or tractor.wrecked or tractor.trailer:
		return []
	for one: Trailer in get_tree().get_nodes_in_group("trailers"):
		if one.pin().distance_to(tractor.plate()) < LOOKS and one.pin().distance_to(tractor.global_position) < LOOKS:
			match tractor.refusal(one):
				"far", "moving": return [&"", _way_to(tractor, one)]
				"askew": return [&"", "Too far askew to couple"]
	return []


## The plate is out of the driver's sight, so the hint says where the pin is.
static func _way_to(tractor: Tractor, to: Trailer) -> String:
	var at := tractor.global_transform.affine_inverse() * to.pin() - tractor.spec.fifth_wheel
	var side := "" if absf(at.x) < Tractor.NEAR.x * 0.7 else ", %.1f m to the %s" % [absf(at.x), "right" if at.x > 0.0 else "left"]
	return "The trailer's pin is %.1f m %s%s" % [absf(at.z), "behind" if at.z > 0.0 else "ahead", side]


func use() -> void:
	var tractor := hers()
	match offered():
		&"couple":
			tractor.couple(tractor.under())
			AudioDirector.play_at(&"impact_prop_real", tractor.plate(), 2.0, 0.62)
			AudioDirector.play_at(&"door_metal", tractor.plate(), 0.0, 0.8)
		&"uncouple":
			tractor.uncouple()
			AudioDirector.play_at(&"car_wind", tractor.plate(), 2.0, 0.8)
			if not tractor.parted.is_connected(_on_parted):
				tractor.parted.connect(_on_parted)
	_stood = 0.0


func _on_parted(from: Trailer, _torn: bool) -> void:
	if is_instance_valid(from) and from.is_inside_tree():
		AudioDirector.play_at(&"impact_prop_real", from.pin(), 0.0, 0.8)
		AudioDirector.play_at(&"steam_vent", from.pin(), -8.0, 1.5)


# --- What stands there ---------------------------------------------------------------------------------------------

func tend() -> void:
	var here := Aircraft.below(game.player)
	for one: Trailer in get_tree().get_nodes_in_group("trailers"):
		if one not in _mine and not one.has_meta(&"in_traffic") and not stands.any(func(stand: Stand) -> bool: return one in stand.here):
			_mine.append(one)
	for stand in stands:
		_look_after(stand, here)
	_mine.assign(_mine.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not one.is_queued_for_deletion()))
	for one in _mine:
		if is_left(one, here):
			_take(one)


func _look_after(stand: Stand, here: Vector3) -> void:
	stand.here.assign(stand.here.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not one.is_queued_for_deletion()))
	for one: Car in stand.here.duplicate():
		if one.driver or one.wrecked or one.global_position.distance_to(stand.at.origin) > STRAYED:
			stand.here.erase(one)
			_mine.append(one)
		elif is_left(one, here):
			stand.here.erase(one)
			_take(one)
	if stand.here.is_empty() and _may_fill(stand, here):
		_fill(stand)


## Whether nobody drives it, nobody pulls it and nobody sees it, and she has gone away.
func is_left(one: Car, here: Vector3) -> bool:
	var towed := one is Trailer and (one as Trailer).is_coupled()
	return one.answerable() == null and Occupant.of((one as Trailer).tractor if towed else one) == null and one.global_position.distance_to(here) > LEFT \
			and not game.population._in_view(one.global_position) and CarDelivery.bay_of(one).is_empty() and not game.jobs.holds(one)


func _take(one: Car) -> void:
	var tractor := one as Tractor
	if tractor and tractor.trailer:
		tractor.trailer.queue_free()
	one.queue_free()


func _may_fill(stand: Stand, here: Vector3) -> bool:
	if stand.at.origin.distance_to(here) > NEAR or not is_loaded.call(stand.at.origin) or here.distance_to(stand.at.origin) < 9.0:
		return false
	if Engine.get_process_frames() > 30 and game.population._in_view(stand.at.origin):  # out of sight, unless the game has only just started
		return false
	if get_tree().get_nodes_in_group("trailers").size() >= LOOSE:
		return false
	return get_tree().get_nodes_in_group("vehicles").all(func(other: Car) -> bool:
		return other.is_queued_for_deletion() or _beside(other, stand.at) > APART * 0.5)


## How far a place is from the nearest point along a vehicle's middle line.
static func _beside(other: Car, at: Transform3D) -> float:
	var along := other.global_basis.z * other.body_size.z * 0.5
	var best := INF
	for reach: float in [-4.0, 0.0, 4.0]:
		var spot := at * Vector3(0, 0, reach)
		best = minf(best, Geometry3D.get_closest_point_to_segment(spot, other.global_position - along, other.global_position + along).distance_to(spot))
	return best


func _fill(stand: Stand) -> void:
	for id: StringName in ([&"tractor", &"trailer"] if stand.what == &"pair" else [stand.what]):
		var one := Car.create(id)
		one.transform = stand.at.translated(Vector3.UP * 0.1)
		one.handbrake = true
		if id == &"trailer" and stand.what == &"pair":
			one.transform = one.transform.translated_local(Vector3(0, 0, 6.0))
		add_child(one)
		stand.here.append(one)
	if stand.what == &"pair":
		(stand.here[0] as Tractor).couple(stand.here[1] as Trailer, true)
