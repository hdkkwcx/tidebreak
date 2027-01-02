class_name AmbulanceCall
extends CallOut
## Two medics fetch somebody who is down: one kneels beside them, the other brings the bed out over the ramp. They lift the
## patient on to it, wheel it back, shut the doors and drive off.

const REACH := 1.30  # metres between whoever pushes the bed and its middle
const BESIDE := 0.84  # from the middle of the bed to the patient on the ground
const OUT := 5.9  # where the bed stands behind the vehicle once it is down the ramp, along its length
const WHEELS := 0.62  # half the distance between the bed's axles
## Someone laid out by CharacterModel.lay_out, on the bed, with the head at its head end.
const LYING := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(0.0, 0.70, 0.24))
const LIFT := 2.0
const LOOK_OVER := 5.0  # seconds beside the patient at least

var bed: MeshInstance3D
var lifted := false

var _bed_home := Transform3D.IDENTITY
var _bed_from := Transform3D.IDENTITY  # where it stood when it began to go up the ramp
var _bed_out := false
var _bed_there := false
var _open := false
var _turned := false  # goes back in feet first
var _side := 1.0
var _patient_from := Transform3D.IDENTITY


func kind() -> StringName:
	return &"ambulance"


func role() -> StringName:
	return &"medic"


func siren_pitch() -> float:
	return 1.12


func _is_wanted() -> bool:
	return super() and (lifted or target.is_inside_tree())


## The hips of a limp body are not where the person last stood.
func _spot() -> Vector3:
	var body := (target.get("model") as CharacterModel).ragdoll if target.get("model") else null
	return body.position_now() if body else target.global_position


func is_undone() -> bool:
	return super() and not bed_taken()


## Whether the patient is on the bed, or being lifted on to it.
func bed_taken() -> bool:
	return is_instance_valid(bed) and bed.is_ancestor_of(target)


func _begin_work() -> void:
	bed = car.model.extras.get(&"Bed")
	_bed_home = bed.transform
	var driver_of := crew[0]
	var medic := crew[1]
	_steps[medic] = [
		{"reach": _places_to_kneel, "close": 0.5, "face": _spot, "clip": &"Fixing_Kneeling", "seconds": LOOK_OVER, "until": func() -> bool: return _bed_there and _is_limp()},
		{"face": _spot, "clip": &"Interact", "seconds": LIFT, "start": _take_up, "each": _lift, "finish": func() -> void: lifted = true},
	]
	(_steps[medic] as Array).append_array(_way_in(medic))
	_steps[driver_of] = [
		{"reach": func() -> Array: return [_behind(0.35, 4.75), _behind(-0.9, 4.75), _behind(0.0, 5.4)], "face": func() -> Vector3: return _behind(0.0, 2.0), "clip": &"Interact", "seconds": 1.1,
			"start": func() -> void: _open = true, "each": func(share: float) -> void: car.model.open_gates(smoothstep(0.0, 1.0, share))},
		{"face": func() -> Vector3: return _behind(-0.3, 2.0), "clip": &"Interact", "seconds": 0.9, "each": func(share: float) -> void: car.model.lower_ramp(smoothstep(0.0, 1.0, share))},
		{"face": func() -> Vector3: return _behind(-0.34, 3.0), "clip": &"Interact", "seconds": 2.2, "start": _take_bed_out, "each": func(share: float) -> void: _slide(smoothstep(0.0, 1.0, share))},
		{"reach": func() -> Array: return [_behind(-0.34, OUT - REACH)], "close": 0.5, "face": func() -> Vector3: return _behind(-0.34, 9.0), "seconds": 0.5},
		{"reach": _places_with_bed, "wide": 0.42, "close": 0.5, "pace": 1.15, "pushes": true, "on_way": _wheel.bind(1.0), "face": _along_patient, "seconds": 0.6,
			"finish": func() -> void: _bed_there = true},
		{"face": _spot, "until": func() -> bool: return lifted},
	]
	(_steps[driver_of] as Array).append_array(_bed_home_again(driver_of))
	(_steps[driver_of] as Array).append_array(_way_in(driver_of))


## A place behind the vehicle: metres to its right, metres back from its middle.
func _behind(x: float, z: float) -> Vector3:
	return car.to_global(Vector3(x, 0.05, z))


## From the back of the vehicle towards the patient, level.
func _heading() -> Vector3:
	var way := (_spot() - _behind(-0.34, OUT - REACH)) * Vector3(1, 0, 1)
	return way.normalized() if way.length() > 0.5 else car.global_basis.z


func _places_with_bed() -> Array:
	var ahead := _heading()
	var side := ahead.cross(Vector3.UP)
	var at := _spot()
	return [at - ahead * REACH + side * BESIDE, at - ahead * REACH - side * BESIDE, at - ahead * (REACH + 1.4)]


func _places_to_kneel() -> Array:
	var ahead := _heading()
	var side := ahead.cross(Vector3.UP)
	var at := _spot()
	return [at - side * 0.72, at + ahead * 0.95, at - ahead * 0.8, at + side * 0.72]


func _along_patient() -> Vector3:
	return crew[0].global_position + _heading() * 4.0


func _is_limp() -> bool:
	var model := target.get("model") as CharacterModel
	return model == null or model.is_still()


# ---- the bed --------------------------------------------------------------------------------------------------------------

func _take_bed_out() -> void:
	bed.reparent(self)
	bed.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_slide(0.0)
	bed.reset_physics_interpolation()
	_bed_out = true


## Height of the floor, the ramp and the road along the vehicle, seen from it.
func _floor_at(z: float) -> float:
	var ramp: MeshInstance3D = car.model.extras.get(&"Ramp")
	var top := _bed_home.origin.y
	var long := ramp.get_aabb().size.y if ramp else 1.6
	var foot := sqrt(maxf(long * long - top * top, 0.01))
	return top * clampf(1.0 - (z - ramp.position.z) / foot, 0.0, 1.0) if ramp else 0.0


func _slide(share: float) -> void:
	var z := lerpf(_bed_home.origin.z, OUT, share)
	var fore := _floor_at(z - WHEELS)
	var aft := _floor_at(z + WHEELS)
	var turn := Basis(Vector3.UP, PI if _turned else 0.0)
	bed.global_transform = car.global_transform.orthonormalized() * Transform3D(Basis(Vector3.RIGHT, atan2(fore - aft, WHEELS * 2.0)), Vector3(_bed_home.origin.x, (fore + aft) * 0.5, z)) * Transform3D(turn, Vector3.ZERO)


## Keeps the bed in front of whoever pushes it. `lead` 1: its foot goes first, -1: its head.
func _wheel(lead: float) -> void:
	if bed == null or not _bed_out:
		return
	var who := crew[0]
	var ahead := -who.global_basis.z
	var middle := who.global_position + ahead * REACH
	var fore := _road_at(middle + ahead * WHEELS, who.global_position.y)
	var aft := _road_at(middle - ahead * WHEELS, who.global_position.y)
	var line := (ahead * WHEELS * 2.0 + Vector3.UP * (fore - aft)).normalized()
	var wanted := Transform3D(Basis.looking_at(-line * lead, Vector3.UP), Vector3(middle.x, (fore + aft) * 0.5, middle.z))
	bed.global_transform = bed.global_transform.interpolate_with(wanted, 0.12)


## The bed follows whoever pulls it like a trailer, its head to the front.
func _trail() -> void:
	var who := crew[0]
	var back := (bed.global_position - who.global_position) * Vector3(1, 0, 1)
	back = back.normalized() if back.length() > 0.1 else who.global_basis.z
	var middle := who.global_position + back * REACH
	var fore := _road_at(middle - back * WHEELS, who.global_position.y)
	var aft := _road_at(middle + back * WHEELS, who.global_position.y)
	var line := (-back * WHEELS * 2.0 + Vector3.UP * (fore - aft)).normalized()
	var wanted := Transform3D(Basis.looking_at(line, Vector3.UP), Vector3(middle.x, (fore + aft) * 0.5, middle.z))
	bed.global_transform = bed.global_transform.interpolate_with(wanted, 0.12)


func _road_at(at: Vector3, near: float) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, near + 0.9, at.z), Vector3(at.x, near - 0.9, at.z), 1))
	return hit.position.y if not hit.is_empty() else near


## Round to the foot of the bed, back to the ramp, up it, and everything shut.
func _bed_home_again(who: CrewMember) -> Array:
	return [
		{"reach": func() -> Array: return [bed.to_global(Vector3(0.0, 0.0, REACH)), bed.to_global(Vector3(0.4, 0.0, REACH + 0.6))], "close": 0.4, "face": func() -> Vector3: return bed.global_position, "seconds": 0.5,
			"otherwise": func() -> Array: return _bed_pulled_home(who) + _way_in(who)},
		{"reach": func() -> Array: return [_behind(-0.34, OUT + REACH + 1.6)], "wide": 0.42, "close": 0.5, "pace": 1.15, "pushes": true, "on_way": _wheel.bind(-1.0), "face": func() -> Vector3: return _behind(-0.34, 0.0)},
		{"reach": func() -> Array: return [_behind(-0.34, OUT + REACH)], "close": 0.35, "pace": 0.9, "pushes": true, "on_way": _wheel.bind(-1.0), "face": func() -> Vector3: return _behind(-0.34, 0.0), "seconds": 0.5,
			"each": func(_share: float) -> void: _wheel(-1.0)},
	] + _bed_put_in(who)


## The same where nobody can get round to the foot of the bed: whoever stands at its head takes it along behind them.
func _bed_pulled_home(who: CrewMember) -> Array:
	return [{"reach": func() -> Array: return [_behind(-0.34, OUT + REACH + 1.6)], "wide": 0.42, "close": 0.6, "pace": 1.15, "on_way": _trail,
		"finish": func() -> void: _steps[who] = _bed_up_ramp(who) + _way_in(who)}]


## Behind the vehicle the bed stands either before whoever pulled it, and is pushed on feet first, or behind them.
func _bed_up_ramp(who: CrewMember) -> Array:
	if car.to_local(bed.global_position).z < car.to_local(who.global_position).z:
		_turned = true
		return [{"face": func() -> Vector3: return bed.global_position, "seconds": 1.0}, {"reach": func() -> Array: return [_behind(-0.34, OUT + REACH)], "close": 0.35, "pace": 0.9, "pushes": true, "on_way": _wheel.bind(1.0), "face": func() -> Vector3: return _behind(-0.34, 0.0),
			"seconds": 0.8, "each": func(_share: float) -> void: _wheel(1.0)}] + _bed_put_in(who)
	return [
		{"reach": func() -> Array: return [_behind(-0.34, OUT - REACH)], "close": 0.4, "pace": 0.9, "on_way": _trail},
		{"reach": func() -> Array: return [_behind(0.75, 4.9), _behind(-1.3, 4.9), who.global_position], "close": 0.5, "seconds": 0.2},
	] + _bed_put_in(who)


func _bed_put_in(who: CrewMember) -> Array:
	return [
		{"face": func() -> Vector3: return _behind(-0.34, 0.0), "clip": &"Interact", "seconds": 2.6, "pushes": true, "pace": 0.9, "each": _slide_in, "start": func() -> void:
			_bed_from = bed.global_transform
			if car.to_local(who.global_position).z > OUT:  # walks up behind it
				who.way = PackedVector3Array([_behind(-0.34, 4.9)]), 
			"finish": _put_bed_away},
		{"reach": func() -> Array: return [_behind(0.35, 4.75), who.global_position], "close": 0.5, "face": func() -> Vector3: return _behind(-0.3, 2.0), "clip": &"Interact", "seconds": 0.9,
			"each": func(share: float) -> void: car.model.lower_ramp(1.0 - smoothstep(0.0, 1.0, share))},
		{"face": func() -> Vector3: return _behind(0.0, 2.0), "clip": &"Interact", "seconds": 1.0, "each": func(share: float) -> void: car.model.open_gates(1.0 - smoothstep(0.0, 1.0, share)),
			"finish": func() -> void: _open = false},
	]


func _slide_in(share: float) -> void:
	_slide(1.0 - smoothstep(0.0, 1.0, share))
	if share < 0.3:
		bed.global_transform = _bed_from.interpolate_with(bed.global_transform, smoothstep(0.0, 0.3, share))


func _put_bed_away() -> void:
	bed.reparent(car.model)
	bed.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	bed.transform = _bed_home * Transform3D(Basis(Vector3.UP, PI if _turned else 0.0), Vector3.ZERO)
	_bed_out = false


# ---- the patient ----------------------------------------------------------------------------------------------------------

func _take_up() -> void:
	if target is Pedestrian:
		game.population.people.erase(target)
	elif target is Constable:
		game.dispatch.constables.erase(target)
	target.set_physics_process(false)
	for group: StringName in [&"pedestrians", &"police"]:
		if target.is_in_group(group):
			target.remove_from_group(group)
	target.reparent(bed)
	target.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_patient_from = target.transform
	if target.get("model"):
		(target.model as CharacterModel).lay_out(LIFT * 0.9)


## From the ground to the bed in one movement, a little higher in between so that nobody passes through the rail.
func _lift(share: float) -> void:
	var done := smoothstep(0.0, 1.0, share)
	target.transform = _patient_from.interpolate_with(LYING, done)
	target.position.y += sin(done * PI) * 0.22


# ---- when it does not go to plan --------------------------------------------------------------------------------------------

func _pack_up() -> void:
	var medic: CrewMember = crew[1] if crew.size() > 1 else null
	if medic:
		_steps[medic] = _way_in(medic)
	var who := crew[0]
	_steps[who] = []
	if _bed_out:
		(_steps[who] as Array).append_array(_bed_home_again(who))
	elif _open:
		(_steps[who] as Array).append({"reach": func() -> Array: return [_behind(0.35, 4.75), who.global_position], "close": 0.6, "clip": &"Interact", "seconds": 1.0,
			"each": func(share: float) -> void:
				car.model.lower_ramp(minf(1.0 - share, 0.0 if car.model.extras[&"Ramp"].rotation.x < 0.1 else 1.0))
				car.model.open_gates(1.0 - share),
			"finish": func() -> void: _open = false})
	(_steps[who] as Array).append_array(_way_in(who))


## A bed that is out in the street stays there with whoever lies on it, until nobody looks.
func _drop(_taken: bool) -> void:
	if _bed_out and is_instance_valid(bed):
		bed.reparent(rescue)
		rescue.leave_behind(bed)
		_bed_out = false


func _leave() -> void:
	if _bed_out:
		_drop(false)
	if is_instance_valid(car):
		car.model.open_gates(0.0)
		car.model.lower_ramp(0.0)
	super()
