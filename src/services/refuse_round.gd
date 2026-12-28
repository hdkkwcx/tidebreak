class_name RefuseRound
extends StreetRound
## The refuse lorry on a working morning: from stop to stop at walking pace. The loader steps off the back, brings the bins from
## the kerb, has them tipped, puts them back and steps on again. After the last stop he gets into the cab.

const STEP := Vector3(0.90, 0.46, 3.86)  # where he stands on the back of the lorry
const IN_HAND := Vector3(0.0, 0.11, -1.09)  # a bin leant back on its wheels, seen from whoever pushes it
const LEANT := 0.35
const HOOKED := Vector3(0.0, -1.03, 0.42)  # a bin on the comb, seen from the comb's hinge
const REACH := 0.78  # from a bin to whoever takes it by the handle
const WALK := 1.7
const ROUND_PACE := 0.5  # of the speed limit, between two stops
const TIPPING := 5.2  # seconds
const PRESSING := 3.4
const NEARLY := 22.0  # metres before a stop
const GROUND_FOR := 150.0  # metres from her beyond which there may be no ground under a bin to stand on

var stops: Array[Dictionary] = []  # where it still has to go: {legs, road, stop_at, bins}, the next one first
var bins: Array[StreetThing] = []  # of the stop it is at, or on the way to
var put_out: Array[StreetThing] = []  # every bin of the round
var tipped := 0
var left_full := 0  # or standing where they are in the way, because he could not get past somebody
var served := 0  # stops

var _homes: Dictionary[StreetThing, Transform3D] = {}
var _taken: StreetThing  # by the loader, or on the comb
var _from := Transform3D.IDENTITY  # where the bin was when a step began that moves it
var _lift := 0.0
var _press := INF  # seconds since the plate began to pack
var _hum: AudioStreamPlayer3D


func _init() -> void:
	hands = 1  # the driver stays at the wheel


func kind() -> StringName:
	return &"refuse_lorry"


func role() -> StringName:
	return &"loader"


func pace_on_road() -> float:
	return ROUND_PACE if served > 0 else 0.8


func set_out(on: Dictionary) -> void:
	super(on)
	for stop in stops:
		put_out.append_array(stop.bins)
	bins = stops.pop_front().bins
	_ride(_person())


## On to the step at the back.
func _ride(person: CharacterModel) -> void:
	person.name = MATE
	car.add_child(person)
	person.transform = Transform3D(Basis.IDENTITY, STEP)
	person.aboard = true
	person.play(&"Idle_Torch", 0.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if stage == Stage.OVER or not is_instance_valid(car):
		return
	if Engine.get_physics_frames() % 30 == 0:
		for bin in put_out:
			if is_instance_valid(bin) and not bin.held:
				bin.freeze = bin.global_position.distance_to(game.player.global_position) > GROUND_FOR
	_press += delta
	_warn()
	car.model.work_hopper(sin(PI * _press / PRESSING) if _press < PRESSING else 0.0, _lift)
	if car.driver == null and not car.wrecked:
		car.beacons = stage == Stage.WORKING or served > 0 and stage == Stage.DRIVING


## Whoever follows close behind would stand on the loader's way: they hold back before it has come to a stop.
func _warn() -> void:
	if stage == Stage.DRIVING and is_instance_valid(valet) and valet.kerb < OFF_LANE and valet._last and valet.stop_at - valet.distance < NEARLY and not TrafficDriver.kept_clear.has(car):
		TrafficDriver.kept_clear.append(car)


# ---- the loader -----------------------------------------------------------------------------------------------------------

func _step_out() -> bool:
	var person := car.get_node_or_null(MATE) as CharacterModel
	if person == null:
		return false
	for at: Vector3 in [behind(STEP.x, 0.75), behind(0.0, 0.9), behind(-STEP.x, 0.75)]:
		if not _has_room(at):
			continue
		car.remove_child(person)
		person.aboard = false
		var who := CrewMember.new()
		who.rng.seed = game.population.rng.randi()
		who.model = person
		who.ride = car
		person.transform = Transform3D.IDENTITY
		who.position = at + Vector3.UP * 0.1
		who.rotation.y = car.global_rotation.y
		add_child(who)
		who.reset_physics_interpolation()
		crew.append(who)
		return true
	return false


func _begin_work() -> void:
	for bin in bins:
		if is_instance_valid(bin) and bin.is_upright():
			_homes[bin] = bin.global_transform
	_steps[crew[0]] = _from_bin(crew[0], 0)


## The work from one bin of this stop on, to the last.
func _from_bin(who: CrewMember, first: int) -> Array:
	var steps: Array = []
	for i in range(first, bins.size()):
		if _homes.has(bins[i]):
			steps.append_array(_empty(who, bins[i], i))
	return steps + _way_in(who)


## Somebody has parked in his way: this one stays where it is.
func _give_up(who: CrewMember, number: int) -> Array:
	if is_instance_valid(_taken):
		var at := _taken.global_position
		_taken.reparent(game.rescue)
		_taken.put_down(at, -who.global_basis.z)
		_taken = null
	who.pushes = false
	left_full += 1
	return _from_bin(who, number + 1)


func _empty(who: CrewMember, bin: StreetThing, number: int) -> Array:
	var home := _homes[bin]
	var handle := home * Vector3(0.0, 0.05, REACH)
	var tail := func() -> Vector3: return behind(0.0, -1.0)
	var stuck := _give_up.bind(who, number)
	var at_home := func() -> Vector3: return home.origin
	return [
		{"reach": func() -> Array: return [handle, home * Vector3(0.25, 0.05, REACH + 0.35)], "close": 0.45, "pace": WALK, "face": at_home, "clip": &"Interact", "seconds": 0.5, "finish": _take.bind(who, bin, number), "otherwise": stuck},
		{"face": at_home, "clip": &"Walk_Carry", "seconds": 0.45, "each": _swing_to.bind(_in_hand())},
		{"reach": func() -> Array: return [behind(0.0, 1.45), behind(0.0, 1.9), behind(0.35, 1.7)], "wide": 0.42, "close": 0.5, "pace": WALK, "pushes": true, "face": tail, "clip": &"Walk_Carry", "seconds": 0.5, "finish": _hook.bind(who, bin), "otherwise": stuck},
		{"face": tail, "clip": &"Interact", "seconds": 0.5, "each": _swing_to.bind(Transform3D(Basis.IDENTITY, HOOKED))},
		{"face": tail, "clip": &"Stand", "seconds": TIPPING, "start": _start_hum, "each": _tip.bind(bin), "finish": _tipped.bind(who, bin)},
		{"face": tail, "clip": &"Walk_Carry", "seconds": 0.5, "each": _swing_to.bind(_in_hand())},
		{"reach": func() -> Array: return [handle, home * Vector3(0.0, 0.05, REACH + 0.5)], "wide": 0.42, "close": 0.45, "pace": WALK, "pushes": true, "face": at_home, "clip": &"Walk_Carry", "seconds": 0.3, "finish": _bring_home.bind(bin), "otherwise": stuck},
		{"face": at_home, "clip": &"Interact", "seconds": 0.45, "each": _swing_to.bind(home), "finish": _let_stand.bind(bin)},
	]


static func _in_hand() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, LEANT), IN_HAND)


## Hands the bin over from one parent to another without moving it.
func _give(bin: StreetThing, to: Node3D) -> void:
	bin.hold(true)
	bin.reparent(to)
	bin.reset_physics_interpolation()
	_from = bin.transform


func _swing_to(share: float, goal: Transform3D) -> void:
	if is_instance_valid(_taken):
		_taken.transform = _from.interpolate_with(goal, smoothstep(0.0, 1.0, share))


func _take(who: CrewMember, bin: StreetThing, number: int) -> void:
	if bin.bears():
		_steps[who] = _give_up(who, number)
		return
	_taken = bin
	who.pushes = true
	_give(bin, who)


func _hook(_who: CrewMember, bin: StreetThing) -> void:
	if car.model.extras.has(&"Lift"):
		_give(bin, car.model.extras[&"Lift"])
		AudioDirector.play_at(&"door_metal", bin.global_position, -8.0, 1.2)


## Up, a shake or two, and down again. The lid falls open by itself on the way.
func _tip(share: float, bin: StreetThing) -> void:
	_lift = smoothstep(0.0, 0.38, share) * (1.0 - smoothstep(0.62, 1.0, share))
	if share > 0.40 and share < 0.60:
		_lift -= 0.07 * absf(sin((share - 0.40) * PI * 10.0))
	bin.open(smoothstep(0.35, 0.8, _lift))
	if share > 0.38 and _press > PRESSING:
		_press = 0.0 if share > 0.55 else _press
		if bin.has_meta(&"full"):
			bin.remove_meta(&"full")
			AudioDirector.play_at(&"impact_prop_real", behind(0.0, -0.5), -4.0, 0.8)


func _tipped(who: CrewMember, bin: StreetThing) -> void:
	_lift = 0.0
	tipped += 1
	_stop_hum()
	bin.open(0.0)
	_give(bin, who)


func _bring_home(bin: StreetThing) -> void:
	_give(bin, game.rescue)


func _let_stand(bin: StreetThing) -> void:
	bin.hold(false)
	_taken = null


func _start_hum() -> void:
	_stop_hum()
	_hum = AudioDirector.play_at(&"tram_motor", behind(0.0, -0.3), -9.0, 1.7)


func _stop_hum() -> void:
	if is_instance_valid(_hum):
		_hum.stop()
	_hum = null


## Back on to the step, or into the cab once the last bin is empty.
func _way_in(who: CrewMember) -> Array:
	var places := func() -> Array: return [behind(STEP.x, 0.72), behind(0.1, 0.9), behind(-STEP.x, 0.72)]
	var face := func() -> Vector3: return behind(STEP.x, -1.0)
	if _packing or stops.is_empty():
		places = func() -> Array: return [_beside(1.0), _beside(-1.0), behind(0.0, 1.0)]
		face = func() -> Vector3: return car.to_global(Vector3(0.0, 0.5, car.spec.seat.z))
	return [{"boards": true, "reach": places, "close": 0.45, "pace": WALK, "face": face, "seconds": 0.35, "finish": func() -> void: _board(who)}]


func _board(who: CrewMember) -> void:
	crew.erase(who)
	_steps.erase(who)
	var model := who.model
	who.remove_child(model)
	who.queue_free()
	if _packing or stops.is_empty():
		_seat_mate(model)
		_swing_door(car, 1.0)
	else:
		_ride(model)


# ---- from stop to stop ----------------------------------------------------------------------------------------------------

func _leave() -> void:
	if stage != Stage.WORKING or _packing or stops.is_empty() or Occupant.of(car) == null:
		_settle()
		super()
		return
	served += 1
	TrafficDriver.kept_clear.erase(car)
	var here := stand()
	var next: Dictionary = stops.pop_front()
	bins = next.bins
	stage = Stage.DRIVING
	_out = 0
	_clock = 0.0
	car.indicator = 0
	_drive_along({"first": {"road": here.road, "from_a": here.from_a}, "legs": next.legs, "lane": game.graph.roads[here.road].lanes - 1, "along": here.along, "road": next.road, "stop_at": next.stop_at, "from_stop": true}, kerb)


## Everything on the lorry at rest, before it is anybody else's.
func _settle() -> void:
	_stop_hum()
	_lift = 0.0
	_press = INF
	if is_instance_valid(car):
		car.model.work_hopper(0.0, 0.0)
		car.beacons = false


func _hand_over() -> void:
	var person := car.get_node_or_null(MATE) as CharacterModel
	if person and person.position.is_equal_approx(STEP):  # it gave up on the way, with him still on the step
		car.remove_child(person)
		person.aboard = false
		_seat_mate(person)
	super()


## What he has in hand, or hangs on the comb, stays in the street.
func _drop(_gone: bool) -> void:
	if is_instance_valid(_taken) and _taken.is_inside_tree():
		_taken.reparent(game.rescue)
		_taken.open(0.0)
		_taken.hold(false)
	_taken = null
	_settle()


func _pack_up() -> void:
	_drop(false)
	for who in crew:
		_steps[who] = _way_in(who)


func _vanish() -> void:
	_settle()
	super()
	_forget_bins()


func _end() -> void:
	super()
	_forget_bins()


## From here on they are cleared away like anything else that is left in the street.
func _forget_bins() -> void:
	for bin in put_out:
		if is_instance_valid(bin):
			bin.freeze = false
			game.rescue.leave_behind(bin)
	put_out.clear()
