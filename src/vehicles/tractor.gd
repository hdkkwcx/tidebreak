class_name Tractor
extends Car
## A tractor unit. The trailer hangs on a point joint at its fifth wheel; what the plate adds to that, a little hold against rolling and
## an end to how far they fold, are torques with a limit. So a folded or tipping trailer pushes hard, but nothing is ever flung.

signal coupled(to: Trailer)
signal parted(from: Trailer, torn: bool)

const NEAR := Vector2(0.42, 0.75)  ## Across and along: how far off the pin may be from the middle of the plate to catch.
const SQUARE := deg_to_rad(50.0)  ## How far askew the two may stand.
const DRAW_IN := 0.8  ## Seconds in which the jaws pull the pin to the middle.
const FOLD := deg_to_rad(98.0)  ## They fold no further.
const TILT := deg_to_rad(14.0)  ## Nose up or down against each other, freely.
const FREE_ROLL := deg_to_rad(1.0)
const ROLL := 1.4e6  ## Newton metres for each radian of roll between them,
const ROLL_MOST := 5.0e4  ## and at most.
const STOP := 1.6e6  ## The same for the ends of folding and pitching.
const STOP_MOST := 2.6e5
const TEARS := deg_to_rad(24.0)  ## A trailer that rolls further than this against its tractor tears off.
const JUMP := 0.6  ## Metres in one move, from which on it is set down somewhere else and does not drive there.
const BACKWARDS := deg_to_rad(38.0)  ## How far the steering wheel folds them in reverse.
const LEANS := 0.40  ## See `cornering`.
const EAGER := 0.5  ## How soon it gets there, per metre driven.

var trailer: Trailer
var letting_go := false  ## The trailer's legs are on their way down.

var _joint := RID()
var _off := Vector3.ZERO  # from the pin to where it was caught, while the jaws draw it in
var _drawn := 1.0
var _was := Transform3D.IDENTITY
var _load := 0.0  # newtons on the plate, as far as the springs have taken them up
var _own: Array[float] = [1.0, 1.0]  # axle springs without a trailer
var _last_load: Trailer  # whose weight that is


func _mount_wheels() -> void:
	super()
	_own = _axle_spring.duplicate()


## With a high load behind, the box tips long before the tyres let go.
func cornering() -> float:
	return minf(grip, LEANS) if trailer else grip


func whole_length() -> float:
	return body_size.z * 0.5 + spec.fifth_wheel.z + trailer.body_size.z * 0.5 - trailer.spec.kingpin.z if trailer else body_size.z


## Its trailer's body as well, for all that look out for obstacles.
func bodies() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	if trailer:
		out.append(trailer.get_rid())
	return out


func plate() -> Vector3:
	return global_transform * spec.fifth_wheel


## How far they are folded: positive when the tractor points further right than its trailer.
func fold() -> float:
	if trailer == null:
		return 0.0
	var ahead := trailer.global_basis.inverse() * -global_basis.z
	return atan2(ahead.x, -ahead.z)


# --- Coupling ------------------------------------------------------------------------------------------------------

## Why this trailer cannot be coupled now. Empty if it can.
func refusal(to: Trailer) -> String:
	if trailer or wrecked or to.wrecked or to.is_coupled() or to.is_tipped() or global_basis.y.y < 0.8:
		return "no"
	var at := global_transform.affine_inverse() * to.pin() - spec.fifth_wheel
	if absf(at.x) > NEAR.x or absf(at.z) > NEAR.y or absf(at.y) > 0.3:
		return "far"
	if (-global_basis.z).angle_to(-to.global_basis.z) > SQUARE:
		return "askew"
	return "" if linear_velocity.length() < 0.35 and to.linear_velocity.length() < 0.35 else "moving"


## The trailer whose pin is over the plate, or null.
func under() -> Trailer:
	if trailer or not is_inside_tree():
		return null
	for one: Trailer in get_tree().get_nodes_in_group("trailers"):
		if refusal(one) == "":
			return one
	return null


## `at_once` for a pair that is put on the road as one: the trailer is set down behind the tractor.
func couple(to: Trailer, at_once := false) -> void:
	if trailer:
		return
	trailer = to
	to.tractor = self
	_last_load = to
	letting_go = false
	if at_once:
		_drawn = 1.0
		_off = Vector3.ZERO
		_load = 1.0
		to.legs = 0.0
		to._level()
		_bring_along(0.0)
	else:
		_drawn = 0.0
		_off = to.global_transform.affine_inverse() * plate() - to.spec.kingpin
	_level()
	_was = global_transform
	_joint = PhysicsServer3D.joint_create()
	PhysicsServer3D.joint_make_pin(_joint, get_rid(), spec.fifth_wheel, to.get_rid(), to.spec.kingpin + _off)
	PhysicsServer3D.joint_disable_collisions_between_bodies(_joint, true)
	coupled.emit(to)


## The legs go down first, and then the jaws open. Only for one that stands.
func uncouple() -> void:
	if trailer and not letting_go and linear_velocity.length() < 0.5:
		letting_go = true


## Opens the jaws now, whatever the trailer does then.
func part(torn := false) -> void:
	if _joint.is_valid():  # also when the trailer has been deleted under it, which leaves `trailer` as good as null
		PhysicsServer3D.free_rid(_joint)
	_joint = RID()
	if not is_instance_valid(trailer):
		trailer = null
		letting_go = false
		return
	var from := trailer
	trailer = null
	letting_go = false
	var down := from.legs
	from.drop_legs()
	if is_inside_tree() and not is_queued_for_deletion():
		from.legs = down  # they go on down by themselves
		from._level()
	parted.emit(from, torn)


func _exit_tree() -> void:
	part()


func _level() -> void:
	var more := 0.0
	if _load > 0.0 and is_instance_valid(_last_load):
		more = _load * _last_load.mass * (1.0 - _last_load._hauled)
	var front := spec.wheel_positions[FRONT_LEFT].z
	var on_rear := (spec.fifth_wheel.z - front) / wheelbase()
	_axle_spring = [_own[0] + more * (1.0 - on_rear) * 2.0 / mass, _own[1] + more * on_rear * 2.0 / mass]



# --- Each tick -----------------------------------------------------------------------------------------------------

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	super(state)
	_was = state.transform
	if _joint.is_valid() and not is_instance_valid(trailer):
		part()
	var share := 1.0 - trailer.legs if trailer else 0.0
	if _load != share:
		_load = move_toward(_load, share, state.step * 3.0)
		_level()
	if trailer == null:
		return
	trailer.brake = brake
	trailer.handbrake = handbrake
	trailer.indicator = indicator
	if _drawn < 1.0:
		_drawn = minf(_drawn + state.step / DRAW_IN, 1.0)
		PhysicsServer3D.pin_joint_set_local_b(_joint, trailer.spec.kingpin + _off * (1.0 - smoothstep(0.0, 1.0, _drawn)))
	if trailer.wrecked or wrecked:
		part(true)
	elif letting_go and trailer.legs >= 1.0:
		part()
	else:
		_hold(state)


## What the plate does besides pulling.
func _hold(state: PhysicsDirectBodyState3D) -> void:
	var mine := state.transform.basis
	var theirs := trailer.global_basis
	var spin := state.angular_velocity - trailer.angular_velocity
	var ahead := -theirs.z
	# Roll about the trailer's length, pitch about its breadth, fold about the tractor's height.
	var across := mine.y.cross(ahead).normalized()  # to the tractor's left, as the trailer sees it
	var level := ahead.cross(across).normalized()
	var roll := atan2(theirs.y.dot(across), theirs.y.dot(level))
	if absf(roll) > TEARS:
		part(true)
		return
	var turn := -ahead * _spring(roll, FREE_ROLL, spin.dot(ahead), ROLL, ROLL_MOST, 0.05)
	var pitch := asin(clampf(ahead.dot(mine.y), -1.0, 1.0))
	turn -= across * _spring(pitch, TILT, 0.0, STOP, STOP_MOST, 0.0)
	var bend := fold()
	turn += mine.y * _spring(bend, FOLD, -spin.dot(mine.y), STOP, STOP_MOST, 0.12)
	state.apply_torque(turn)
	trailer.apply_torque(-turn)


## Torque on the tractor, for an angle beyond what is free. `rate` is how fast it grows.
static func _spring(angle: float, free: float, rate: float, hard: float, most: float, damping: float) -> float:
	var beyond := maxf(absf(angle) - free, 0.0) * signf(angle)
	return 0.0 if beyond == 0.0 else clampf((beyond + rate * damping) * hard, -most, most)


## Backwards a trailer runs away to one side by itself, faster than keys can catch it. So in reverse the steering wheel says how far the
## two shall fold, and the front wheels see to that: held to the right the trailer's tail goes left, as it does on the road,
## and let go the tractor falls in behind the trailer again and pushes it straight on.
func _wheel_wanted() -> float:
	if trailer == null or not _reversing or speed > 0.3:
		return super()
	var bend := fold()
	var wanted := -clampf(steer, -1.0, 1.0) * BACKWARDS
	var ahead := spec.wheel_positions[REAR_LEFT].z - spec.fifth_wheel.z
	var held := 1.0 - ahead * cos(bend) / trailer.reach()
	return clampf(atan(wheelbase() / held * (sin(bend) / trailer.reach() + EAGER * (bend - wanted))), -max_steer, max_steer)


# --- Moved by hand -------------------------------------------------------------------------------------------------

## Physics moves it without a notification, so this is somebody setting it down elsewhere: the trailer comes along in the same tick,
## before the joint can pull at the gap.
func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSFORM_CHANGED or trailer == null or not is_instance_valid(trailer) or not is_inside_tree():
		return
	var gap := plate().distance_to(trailer.global_transform * (trailer.spec.kingpin + _off * (1.0 - smoothstep(0.0, 1.0, _drawn))))
	if gap < 0.02:
		return
	var far := global_position.distance_to(_was.origin) > 3.0
	_bring_along(0.0 if far else fold_of(_was))
	_was = global_transform
	if gap > JUMP:
		_calm()
		_calm.call_deferred()  # whoever sets it down may stop it only afterwards


func fold_of(at: Transform3D) -> float:
	var ahead := trailer.global_basis.inverse() * -at.basis.z
	return atan2(ahead.x, -ahead.z)


## Sets the trailer down behind the tractor, with its wheels on whatever ground is there.
func _bring_along(bend: float) -> void:
	var here := global_transform.orthonormalized()
	var pin := here * spec.fifth_wheel
	var back := here.basis.z.rotated(here.basis.y, bend)
	var long := trailer.reach()
	var tail := pin + back * long - here.basis.y * trailer.spec.kingpin.y
	var lifted := global_position.y  # the pair may be set down from a hand's breadth above the ground
	var ray := PhysicsRayQueryParameters3D.create(tail + Vector3.UP * 2.5, tail + Vector3.DOWN * 2.5, 1, bodies())
	var space := get_world_3d().direct_space_state
	var ground := space.intersect_ray(ray)
	var under_me := space.intersect_ray(PhysicsRayQueryParameters3D.create(here.origin + Vector3.UP * 1.0, here.origin + Vector3.DOWN * 2.5, 1, bodies()))
	if not ground.is_empty() and not under_me.is_empty():
		tail.y = ground.position.y + clampf(lifted - under_me.position.y, 0.0, 1.0)
	var axle := tail + here.basis.y * trailer.spec.kingpin.y
	var way := (pin - axle).normalized()
	var right := way.cross(here.basis.y).normalized()
	var basis := Basis(right, right.cross(way), -way)
	trailer.global_transform = Transform3D(basis, pin - basis * trailer.spec.kingpin)
	PhysicsServer3D.body_set_state(trailer.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, trailer.global_transform)  # by itself it would get there a tick late
	trailer.reset_physics_interpolation()


func _calm() -> void:
	if trailer and is_instance_valid(trailer):
		trailer.linear_velocity = linear_velocity
		trailer.angular_velocity = Vector3.ZERO
