class_name TarrowFleet
extends Node3D
## What stands ready on the piers of Tarrowmouth to be driven: a straddle carrier and a forklift on the container pier, a forklift on pier two,
## with containers and pallets to try them on. Also the keys that work their gear. Things that were taken away or moved about stay where they
## are as long as she is anywhere near; once she has been far away, everything stands in its place again.

const NEAR := 420.0  ## Metres within which they are there: the carrier is twelve metres high and is seen from afar.
const SEEN := 200.0  ## Past this one can appear in plain view without being noticed.
const FAR := 520.0  ## From here on a place is put in order again.
const LEFT := 300.0  ## A vehicle or load far from its place goes once she is further off than this.
const STRAYED := 3.0  ## This far from its place, a thing has been moved.
const HINTS := 9.0  ## Seconds for which a new driver is shown the two keys of the hoist.

## [what, which, quay, metres along it, metres in from the edge, degrees: 0 looks along the quay, level of the stack]
const READY: Array[Array] = [
	[&"straddle_carrier", 1, &"containers", 372.0, 21.0, 0.0, 0],
	[&"box", 0, &"containers", 391.0, 18.0, 0.0, 0], [&"box", 3, &"containers", 405.5, 18.0, 0.0, 0], [&"box", 2, &"containers", 405.5, 18.0, 0.0, 1],
	[&"box", 1, &"containers", 420.0, 18.0, 0.0, 0],
	[&"box", 2, &"containers", 391.0, 25.0, 0.0, 0], [&"box", 1, &"containers", 391.0, 25.0, 0.0, 1], [&"box", 0, &"containers", 420.0, 25.0, 0.0, 0],
	[&"forklift", 0, &"containers", 352.0, 39.0, 90.0, 0],
	[&"pallet", &"sacks", &"containers", 346.0, 42.0, 90.0, 0], [&"pallet", &"drums", &"containers", 343.6, 42.0, 90.0, 0],
	[&"pallet", &"cartons", &"containers", 341.2, 42.0, 90.0, 0], [&"pallet", &"sacks", &"containers", 341.2, 42.0, 90.0, 1],
	[&"forklift", 1, &"repairs", 214.0, 11.0, 0.0, 0],
	[&"pallet", &"cartons", &"repairs", 222.0, 14.0, 0.0, 0], [&"pallet", &"cartons", &"repairs", 222.0, 14.0, 0.0, 1], [&"pallet", &"drums", &"repairs", 222.0, 11.6, 0.0, 0],
	[&"pallet", &"sacks", &"repairs", 222.0, 9.2, 0.0, 0], [&"pallet", &"sacks", &"repairs", 225.0, 14.0, 0.0, 0],
]

class Stand:
	var what: StringName
	var which: Variant
	var at: Transform3D
	var here: Node3D
	var emptied := false  # until she has been far away

var port: TarrowPort
var stands: Array[Stand] = []

var _astray: Array[Node3D] = []
var _wait := 0.0
var _fresh := 0.0


static func of(on: TarrowPort) -> TarrowFleet:
	var fleet := TarrowFleet.new()
	fleet.port = on
	for row in READY:
		var stand := Stand.new()
		stand.what = row[0]
		stand.which = row[1]
		var below := 0.0
		for other in fleet.stands:  # what it stands on was named before it
			if row[6] > 0 and other.what == stand.what and Vector2(other.at.origin.x, other.at.origin.z).distance_to(_spot(row)) < 0.5:
				below = CraneKit.BOX.y if stand.what == &"box" else float(PortLoad.GOODS[other.which])
		stand.at = Tarrow.quay(row[2], row[3], row[4]) * Transform3D(Basis(Vector3.UP, deg_to_rad(row[5] - 90.0)), Vector3.UP * (TarrowQuays.TOP + below))
		fleet.stands.append(stand)
	return fleet


static func _spot(row: Array) -> Vector2:
	var at := Tarrow.quay(row[2], row[3], row[4]).origin
	return Vector2(at.x, at.z)


func _ready() -> void:
	port.game.player.entered_car.connect(func(_car: Car) -> void: _fresh = HINTS)


# --- The keys ------------------------------------------------------------------------------------------------------

## The one she drives, or null.
func hers() -> Lifter:
	return port.game.player.car as Lifter


## What her tug could take in tow, or null.
func _lighter() -> TowBarge:
	var tug := port.game.player.car as HarbourTug
	if tug == null:
		return null
	for barge: TowBarge in get_tree().get_nodes_in_group("barges"):
		if (tug.global_transform * HarbourTug.HOOK).distance_to(tug._held_at(barge)) < HarbourTug.LINE + HarbourTug.THROW:
			return barge
	return null


## Makes the line fast, or lets it go.
func _tow() -> void:
	var tug := port.game.player.car as HarbourTug
	if tug.is_towing():
		tug.unhook()
	else:
		var barge := _lighter()
		if barge == null or not tug.hook(barge):
			return
	AudioDirector.play_at(&"door_metal", tug.global_transform * HarbourTug.HOOK, -4.0, 1.2)


func _unhandled_input(event: InputEvent) -> void:
	if port.game.player.car is HarbourTug and event.is_action_pressed("reload") and port.game.interface.enabled and Screen.showing.is_empty():
		_tow()
		get_viewport().set_input_as_handled()
		return
	var lifter := hers()
	if lifter and event.is_action_pressed("reload") and port.game.interface.enabled and Screen.showing.is_empty():
		if lifter.act():
			_fresh = 0.0
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_fresh = maxf(_fresh - delta, 0.0)
	var lifter := hers()
	if lifter:
		lifter.hoist = Input.get_axis("crouch", "rocket") if Screen.showing.is_empty() else 0.0
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		tend()


## For the prompts: [action or nothing, words] each.
func words() -> Array[Array]:
	var lifter := hers()
	var out: Array[Array] = []
	var tug := port.game.player.car as HarbourTug
	if tug and not tug.wrecked:
		if tug.is_towing():
			out.append([&"reload", "Cast off the line"])
		elif _lighter():
			out.append([&"reload", "Make the line fast"])
	if lifter == null or lifter.wrecked or lifter.step != &"":
		return out
	var box := lifter.carries() == &"box"
	var thing := "container" if box else "pallet"
	var gear := "hoist" if box else "fork"
	var up := [&"rocket", "Raise the %s" % gear]
	var down := [&"crouch", "Lower the %s" % gear]
	var why := lifter.refusal()
	if lifter.burden:
		if lifter.linear_velocity.length() < 1.5:
			match why:
				"": out.append([&"reload", "Set the %s down" % thing])
				"askew_on": out.append([&"", "Not square over the %s below" % thing])
				"uneven", "edge": out.append([&"", "No level ground under it"])
				"blocked": out.append([&"", "Something is in the way"])
				"full": out.append([&"", "No more than %d on each other" % Lifter.HIGHEST])
				"low": out.append(up)
	else:
		match why:
			"": out.append([&"reload", "Pick the %s up" % thing])
			"far": out.append([&"", _way_to(lifter, thing)])
			"askew": out.append([&"", "Too far askew for the %s" % thing])
			"laden": out.append([&"", "Something stands on that %s" % thing])
			"low": out.append(up)
			"high": out.append(down)
	if _fresh > 0.0:
		for hint: Array in [up, down]:
			if hint not in out:
				out.append(hint)
	return out


## From the cab one sees neither the corners nor the tips of the fork, so the hint says how far it is.
static func _way_to(lifter: Lifter, thing: String) -> String:
	var at := lifter._seen(lifter.next())
	var side := "" if absf(at.x) < float(lifter.gear_.aside) * 0.7 else ", %.1f m to the %s" % [absf(at.x), "right" if at.x > 0.0 else "left"]
	return "The %s is %.1f m %s%s" % [thing, absf(at.z), "behind" if at.z > 0.0 else "ahead", side]


# --- What stands there ---------------------------------------------------------------------------------------------

## Whatever somebody else put there is cleared away with the rest, once she is far off.
func take_over(one: Node3D) -> void:
	_astray.append(one)


## A job needs the straddle carrier: if the one of the pier was taken away or wrecked, another stands in its place.
func need_a_carrier() -> void:
	for stand in stands:
		if stand.what != &"straddle_carrier":
			continue
		var near := _astray.any(func(one: Variant) -> bool:
			return is_instance_valid(one) and one is Lifter and one.carries() == &"box" and not one.wrecked and one.global_position.distance_to(stand.at.origin) < LEFT)
		if not near:
			stand.emptied = false


func tend() -> void:
	if not port.game.player.is_inside_tree():  # the world is being taken down
		return
	var here := Aircraft.below(port.game.player)
	for stand in stands:
		_look_after(stand, here)
	_astray.assign(_astray.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not one.is_queued_for_deletion()))
	for one: Node3D in _astray.duplicate():
		if one.global_position.distance_to(here) > LEFT and _may_go(one):
			_astray.erase(one)
			one.queue_free()
		elif one is Car:
			_hold(one)


func _look_after(stand: Stand, here: Vector3) -> void:
	if not is_instance_valid(stand.here) or stand.here.is_queued_for_deletion():
		stand.here = null
	var away := stand.at.origin.distance_to(here)
	var one := stand.here
	if one and (one is Lifter and (one.driver or one.wrecked) or one is PortLoad and one.carrier or one.global_position.distance_to(stand.at.origin) > STRAYED):
		_astray.append(one)
		stand.here = null
		stand.emptied = true
	elif one and away > FAR:
		one.queue_free()
		stand.here = null
	elif one is Car:
		_hold(one)
	if away > FAR:
		stand.emptied = false
	elif stand.here == null and not stand.emptied and away < NEAR and _may_put(stand, away):
		_put(stand)


## Whether nobody drives it, nobody sees it and no job or garage has it.
func _may_go(one: Node3D) -> bool:
	if port.game.population._in_view(one.global_position):
		return false
	if one is PortLoad:
		return one.carrier == null
	if not one is Car:
		return true
	return one.driver == null and Occupant.of(one) == null and CarDelivery.bay_of(one).is_empty() and not port.game.jobs.holds(one)


func _may_put(stand: Stand, away: float) -> bool:
	if Engine.get_process_frames() > 30 and away < SEEN and port.game.population._in_view(stand.at.origin):
		return false
	if away < 9.0:
		return false
	var room := 7.0 if stand.what == &"straddle_carrier" else 3.0
	return get_tree().get_nodes_in_group("vehicles").all(func(other: Node3D) -> bool:
		return other.is_queued_for_deletion() or other.global_position.distance_to(stand.at.origin) > room or stand.here == other)


func _put(stand: Stand) -> void:
	if stand.what in [&"box", &"pallet"]:
		stand.here = PortLoad.create(stand.what, stand.which, port.materials.building)
		stand.here.transform = stand.at
		add_child(stand.here)
		return
	var spec := CarSpec.named(stand.what)
	var car := Car.create(stand.what, spec.paints[stand.which])
	car.transform = stand.at.translated(Vector3.UP * 0.05)
	car.handbrake = true
	stand.here = car
	add_child(car)
	_hold(car)


## Far from her there is no ground, only its picture.
func _hold(car: Car) -> void:
	car.freeze = car.driver == null and not port.is_loaded.call(car.global_position)
