class_name Stage
extends Node
## What the jobs of chapter two put into the world besides guards: a passenger, a car or lorry left ready, a boat in the canal,
## the court's barge, and the waiting for an hour or a tide. For chapter three it watches the garrison's helicopters and the cargo plane.

const READY_WITHIN := 40.0  # a car of hers this near is good enough
const WALKED_OFF := 60.0  # metres on foot before Tomas counts as left behind
## [from, until, hour to wait for]: between the first two nothing needs waiting for.
const HOURS: Dictionary[StringName, Vector3] = {
	&"day": Vector3(9.0, 18.0, 10.0), &"night": Vector3(21.5, 4.0, 22.5), &"dusk": Vector3(18.8, 21.0, 19.2), &"sitting": Vector3(8.6, 15.5, 9.4),
}
const EBB_NEEDED := 1.5  # hours of dry road still to come, or it is better to wait for the next low water
const HOUR := 120.0  # seconds
const OFF_BASE := 40.0  # metres off Sollen's shore

var game: Game
var wheels: Car
var companion: CharacterModel
var barge: Barge
var craft: Aircraft  # taken from the garrison for a job
var material: Material  # what boats and buildings are painted with

var _boat: Boat
var _who := &""
var _together := false  # she has been with her passenger since this step began, so that walking off means something
var _spare: Car  # left ready for her
var _rests := 0.0  # seconds the craft has stood on a pad of hers


## Sets the scene for a step, and clears away what it no longer needs.
func set_up(step: Dictionary) -> void:
	if step.has("until"):
		_wait_for(step)
	if step.has("wheels"):
		_leave_wheels(step)
	if step.has("with"):
		_bring(step)
	else:
		_dismiss()
	if step.has("lies"):
		_float(step)
	if step.has("barge") or step.has("keeps_barge"):
		_launch(step.has("keeps_barge"))
	else:
		_scrap_barge()
	_hold_plane(step.get("plane", &""))
	_rests = 0.0


## All of it goes, except what she is sitting in.
func clear() -> void:
	_dismiss()
	_scrap_barge()
	_hold_plane(&"")
	craft = null  # hers, if she has landed it; otherwise the field sees to it
	for car: Car in [wheels, _spare, _boat]:
		if is_instance_valid(car) and car.driver == null:
			car.queue_free()
	wheels = null
	_spare = null
	_boat = null


func _physics_process(_delta: float) -> void:
	var mission := game.director.mission
	if mission == null or not mission.running:
		return
	var step := mission.current()
	if step.has("wheels") or step.has("needs_wheels"):
		if not is_instance_valid(wheels) or wheels.wrecked:
			mission.fail("The lorry is scrap, and so is what was in it")
			return
		if game.player.car == wheels:
			mission.raise_flag(&"in_wheels")
		if step.has("wheels"):
			step.at = wheels.global_position
	if game.field:
		_watch_field(mission, step)
		if not mission.running:
			return
	if step.has("with") and is_instance_valid(companion):
		var car := game.player.car
		if car and companion.get_parent() != car:
			_seat(car)
		var away := game.player.global_position.distance_to(companion.global_position)
		_together = _together or away < 12.0
		if car == null and _together and away > WALKED_OFF:
			mission.fail("You left Tomas behind")


# ---- Time ------------------------------------------------------------------------------------------------------------

## The hour to put the clock to, or -1 if the time is right as it is.
static func hour_for(what: StringName, hour: float, limit := 0.0) -> float:
	if HOURS.has(what):
		var span := HOURS[what]
		var inside := hour >= span.x and hour < span.y if span.x < span.y else hour >= span.x or hour < span.y
		return -1.0 if inside else span.z
	var dry := Saltmarsh.LOW_ROAD - Causeways.SHUT_AT
	var shuts := Causeways.passes(dry, true, hour)
	match what:
		&"ebb":
			if Causeways.level(hour) < dry and fposmod(shuts - hour, 24.0) > EBB_NEEDED:
				return -1.0
			return fposmod(Causeways.passes(dry, false, hour) + 0.1, 24.0)
		&"flood":  # the road shuts as the time runs out
			if fposmod(shuts - hour, 24.0) < limit / HOUR:
				shuts = Causeways.passes(dry, true, fposmod(shuts + 0.1, 24.0))
			return fposmod(shuts - limit / HOUR, 24.0)
		&"high":
			return fposmod(Tide.next(true, hour) - 0.4, 24.0) if Causeways.level(hour) < Tide.RANGE * 0.6 else -1.0
	push_error("Nobody knows how to wait for '%s'" % what)
	return -1.0


func _wait_for(step: Dictionary) -> void:
	var to := hour_for(step.until, game.profile.hour, step.get("limit", 0.0))
	if to < 0.0:
		return
	await game.races.curtain(1.0)
	game.counters.set_hour.call(to)
	for i in 20:
		await get_tree().physics_frame
	await game.races.curtain(0.0)


# ---- Cars and people -------------------------------------------------------------------------------------------------

func _leave_wheels(step: Dictionary) -> void:
	if is_instance_valid(wheels) and not wheels.wrecked and wheels.global_position.distance_to(step.at) < READY_WITHIN:
		return
	if is_instance_valid(wheels) and wheels.driver == null:
		wheels.queue_free()
	wheels = _park(step.wheels, step.at)
	wheels.indicator = 2  # so she can tell which one is meant


## Whoever rides with her is seated at once if she has a car, or else waits beside the one that is left for her.
func _bring(step: Dictionary) -> void:
	_together = false
	if not is_instance_valid(companion) or _who != step.with:
		_dismiss()
		_who = step.with
		companion = Cast.create(_who)
		game.add_child(companion)
		companion.global_transform = Transform3D(game.player.global_basis, game.player.global_position)
	if game.player.car:
		_seat(game.player.car)
		return
	var ride := game.director.own_car(READY_WITHIN)
	if (ride == null or ride is Boat) and step.has("leaves"):
		if is_instance_valid(_spare) and _spare.driver == null:
			_spare.queue_free()
		_spare = _park(step.leaves, game.player.global_position)
		ride = _spare
	if ride and not ride is Boat:
		_seat(ride)


func _seat(car: Car) -> void:
	if car is Boat:
		return
	companion.reparent(car, false)
	var seat := car.global_transform.affine_inverse() * car.seat_transform()
	seat.origin.x = -seat.origin.x
	companion.transform = seat
	companion.play(&"Sitting_Idle", 0.0)
	GameAudio.door(car, false)


func _dismiss() -> void:
	if is_instance_valid(companion):
		companion.queue_free()
	companion = null


## A car at the kerb of the nearest road, where there is room for it.
func _park(kind: StringName, near: Vector3) -> Car:
	var made := Car.create(kind)
	var here := game.graph.nearest_road(near)
	var road := game.graph.roads[here.road]
	var room := BoxShape3D.new()
	room.size = Vector3(made.body_size.x, 1.0, made.body_size.z + 0.6)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = 0b1111
	var margin := minf(made.body_size.z + 3.0, road.length * 0.5)
	for step: float in [0.0, 8.0, -8.0, 14.0, -14.0, 20.0, -20.0]:
		made.transform = game.graph.lane_transform(here.road, true, road.lanes - 1, clampf(here.along + step, margin, road.length - margin))
		query.transform = made.transform.translated(Vector3.UP * 1.3)
		if game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			break
	made.transform = made.transform.translated(Vector3.UP * 0.35)
	made.handbrake = true
	game.add_child(made)
	return made


# ---- On the water ----------------------------------------------------------------------------------------------------

func _float(step: Dictionary) -> void:
	if game.player.car is Boat:
		return
	if is_instance_valid(_boat) and _boat.driver == null:
		_boat.queue_free()
	_boat = Boat.create(step.boat) as Boat
	var berth := game.director.places()[step.lies]
	_boat.transform = berth.translated(Vector3(0, Sea.level(berth.origin.x, berth.origin.z) - _boat.spec.draft, 0))
	_boat.handbrake = true
	game.add_child(_boat)


## tied: it lies at its last quay already, as after a second try.
func _launch(tied: bool) -> void:
	if is_instance_valid(barge) and (tied or not barge.tied):
		if tied:
			barge.make_fast()
		return
	_scrap_barge()
	barge = Barge.create(StoryTwo.BARGE_FROM, StoryTwo.QUAY_END, game.player, material)
	game.add_child(barge)
	if tied:
		barge.make_fast()


func _scrap_barge() -> void:
	if is_instance_valid(barge):
		barge.queue_free()
	barge = null


# ---- Sollen Field ----------------------------------------------------------------------------------------------------

## Raises the flags of chapter three.
func _watch_field(mission: Mission, step: Dictionary) -> void:
	var player := game.player
	var garrison := game.field.garrison
	var here := player.global_position
	if garrison.is_on_base(here):
		mission.raise_flag(&"on_base")
	elif SollenMap.off_shore(here) > OFF_BASE and garrison.state == Garrison.State.CALM:
		mission.raise_flag(&"off_base")
	if step.has("craft") or step.has("needs_craft"):
		var flown := player.car as Aircraft
		if flown and flown.has_meta(&"field") and not game.helipads.claim(flown):
			craft = flown
			mission.raise_flag(&"in_craft")
		if step.has("needs_craft"):
			if not is_instance_valid(craft) or craft.wrecked:
				mission.fail("The helicopter is lost")
				return
			_watch_landing(mission)
	if step.has("plane"):
		_watch_plane(mission, step)


## Down on a pad of hers, whether or not there is room to keep it there.
func _watch_landing(mission: Mission) -> void:
	var pads := game.helipads
	var pad := pads.pad_at(craft.global_position)
	var down := pad != &"" and pads.is_hers(pad) and craft.grounded_wheels > 0 and craft.linear_velocity.length() < 0.6
	_rests = _rests + get_physics_process_delta_time() if down else 0.0
	if _rests > Helipads.SETTLED + 0.8:  # after Helipads has had its say
		mission.raise_flag(&"down_safe")


func _watch_plane(mission: Mission, step: Dictionary) -> void:
	var plane := game.field.timetable.plane
	if step.plane != &"leaves" and step.plane != &"stopped":
		return
	if not is_instance_valid(plane) or plane.leg == CargoPlane.Leg.CLIMB:
		mission.fail("The plane is gone, and the parish with it")
		return
	step.at = plane.global_position
	if step.plane == &"stopped":
		step.at = plane.global_transform * StoryThree.HOLD
		step.at.y = SollenMap.LEVEL
	elif plane.is_halted and plane.speed < 0.2:
		mission.raise_flag(&"plane_stopped")


## Takes the cargo plane out of the timetable for a step, or gives it back.
func _hold_plane(what: StringName) -> void:
	if game.field == null:
		return
	var timetable := game.field.timetable
	timetable.held = what != &""
	var plane: CargoPlane = timetable.plane if is_instance_valid(timetable.plane) else null
	var stopped := plane != null and plane.is_halted
	match what:
		&"stands":
			if plane == null or stopped or plane.leg != CargoPlane.Leg.STAND:
				timetable.put(CargoPlane.Leg.STAND)
		&"leaves":
			if plane and plane.leg == CargoPlane.Leg.STAND and not stopped:
				plane.begin(CargoPlane.Leg.TAXI_OUT)
			elif not stopped:
				timetable.put(CargoPlane.Leg.TAXI_OUT)
		&"stopped":  # after a pause in the game it is where it was going from
			if not stopped:
				timetable.put(CargoPlane.Leg.STAND).give_up()
