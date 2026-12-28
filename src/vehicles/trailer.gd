class_name Trailer
extends Car
## A box on wheels for a Tractor. It is a Car to physics, damage and the eye, but nobody gets into it, and it stands in the group
## "trailers" and not in "cars": no market, garage, traffic count or constable takes it for one.
## Its nose rides on the tractor, or alone on two legs. Both are springs, so it neither jumps nor settles when it changes over.

const STEEL := 26.0  ## Radians a second. The legs hardly give.
const LEG_DAMPING := 0.7
const LEG_GRIP := 0.8
const LIFT := 0.42  ## Metres the feet are drawn up on the road.
const HAND_OVER := 1.3  ## Seconds to wind the legs up or down.
const TIPPED := 0.55  ## Its up against the sky, below which it lies on its side.

var tractor: Tractor
var legs := 1.0  ## 0 drawn up, 1 down.
var on_legs := 0.0  ## Newtons they carry now.

var _standing := 0.0  # share of the weight on the wheels while it stands alone
var _hauled := 0.0  # the same behind a tractor


func _join_groups() -> void:
	add_to_group("vehicles")
	add_to_group("trailers")


func _ready() -> void:
	super()
	handbrake = true


func answerable() -> Node3D:
	return tractor.driver if is_coupled() else null


func is_coupled() -> bool:
	return is_instance_valid(tractor) and tractor.trailer == self


func is_tipped() -> bool:
	return global_basis.y.y < TIPPED


## How far behind the pin its wheels are.
func reach() -> float:
	return (spec.wheel_positions[FRONT_LEFT].z + spec.wheel_positions[REAR_LEFT].z) * 0.5 - spec.kingpin.z


func pin() -> Vector3:
	return global_transform * spec.kingpin


## Both axles stand behind the middle, so the weight they carry follows from what holds the nose.
func _mount_wheels() -> void:
	var axles := spec.kingpin.z + reach()
	_hauled = (center_of_mass.z - spec.kingpin.z) / reach()
	_standing = (center_of_mass.z - spec.legs.z) / (axles - spec.legs.z)
	_level()
	var sag := mass * 0.25 * 9.8 / spring
	for at in spec.wheel_positions:
		_mounts.append(at + Vector3.UP * (travel - sag))


## Air springs: they carry whatever load there is at the same height.
func _level() -> void:
	var share := lerpf(_hauled, _standing, legs)
	_axle_spring = [share, share]


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var wanted := 0.0 if is_coupled() and not tractor.letting_go else 1.0
	if legs != wanted:
		legs = move_toward(legs, wanted, state.step / HAND_OVER)
		_level()
	if not is_coupled():
		throttle = 0.0
		brake = 0.0
		handbrake = true
	super(state)
	on_legs = 0.0
	if legs > 0.3 and not wrecked:
		_stand(state)


func _stand(state: PhysicsDirectBodyState3D) -> void:
	var xf := state.transform
	var each := mass * (1.0 - _standing) * 0.5
	var stiffness := each * STEEL * STEEL
	var foot := each * 9.8 / stiffness + LIFT * (1.0 - legs) * -1.0  # a little below the ground, by what they give
	for side: float in [-1.0, 1.0]:
		var top := xf * Vector3(spec.legs.x * side, 0.8, spec.legs.z)
		var long := 0.8 + foot
		_ray.from = top
		_ray.to = top - xf.basis.y * long
		var hit := state.get_space_state().intersect_ray(_ray)
		if hit.is_empty():
			continue
		var offset: Vector3 = hit.position - xf.origin
		var velocity := state.get_velocity_at_local_position(offset)
		var load := (long - top.distance_to(hit.position)) * stiffness - velocity.dot(xf.basis.y) * 2.0 * LEG_DAMPING * each * STEEL
		load = clampf(load, 0.0, mass * 9.8 * 1.2)
		on_legs += load
		var slip := velocity.slide(hit.normal)
		var hold := (slip * each * 0.3 / state.step).limit_length(load * LEG_GRIP)
		state.apply_force((hit.normal as Vector3) * load - hold, offset)


func _process(delta: float) -> void:
	super(delta)
	if model.extras.has(&"Stand"):
		model.extras[&"Stand"].position.y = LIFT * (1.0 - smoothstep(0.0, 1.0, legs))


## Lamps light up with the tractor's, through its cable.
func is_running() -> bool:
	return is_coupled() and tractor.is_running()


func is_reversing() -> bool:
	return is_coupled() and tractor.is_reversing()


## Down at once, for one whose tractor is taken away under it.
func drop_legs() -> void:
	tractor = null
	legs = 1.0
	handbrake = true
	engine_on = false
	indicator = 0
	_level()
