class_name Lifter
extends Car
## A vehicle of the docks that picks up a PortLoad, carries it and sets it down, on the ground or on another: the straddle carrier and the
## forklift. Some of them steer with the rear wheels, see CarSpec.axles.

signal took(what: PortLoad)
signal put_down(what: PortLoad)

const STILL := 0.45  ## Metres per second, below which it may take or set down.
const LOOKS := 7.0  ## Metres within which the driver is told what is amiss.
const HIGHEST := 3  ## Loads on each other.
const CLEAR := 0.12  ## The shape of a load is this much less deep than the load, or it would rub on what it is lifted from.
## For each kind of load: where its middle goes, how high it goes, how high it is carried and where the gear waits without one, how fast it goes
## up and down, and how far off in metres (aside, along) and degrees the load may stand.
const GEAR := {
	&"box": {"hold": Vector3.ZERO, "most": 5.65, "ride": 0.5, "idle": 3.3, "pace": 1.5, "aside": 0.5, "along": 0.95, "askew": 9.0},
	&"pallet": {"hold": Vector3(0, 0, -1.90), "most": 2.9, "ride": 0.18, "idle": 0.0, "pace": 0.62, "aside": 0.20, "along": 0.34, "askew": 13.0},
}

var burden: PortLoad
var height := 0.0  ## Metres from the ground to the underside of the load, or to where that would be.
var hoist := 0.0  ## The driver's wish: 1 up, -1 down.
var step := &""  ## &"down" or &"up" while it works by itself and stands still for it.
var gear_: Dictionary

var _goal := 0.0
var _from := 0.0
var _after: PortLoad  # the one to be taken at the bottom
var _rest := Transform3D.IDENTITY  # where the one it carries will stand
var _off := Transform3D.IDENTITY  # from where a load should hang to where it does
var _off_was := Transform3D.IDENTITY
var _before := 0.0  # height a tick ago, for the picture between two ticks
var _braked := false
var _shape: CollisionShape3D
var _hubs: Array[Node3D] = []  # of the wheels in the middle, which only the eye has
var _spins: Array[Node3D] = []


func _ready() -> void:
	super()
	gear_ = GEAR[spec.lifts]
	height = gear_.idle
	_before = height
	# What it carries must not change how it turns, only what it runs into.
	var turned := PhysicsServer3D.body_get_direct_state(get_rid()).inverse_inertia
	if turned.x > 0.0 and turned.y > 0.0 and turned.z > 0.0:
		inertia = Vector3(1.0 / turned.x, 1.0 / turned.y, 1.0 / turned.z)
	_shape = CollisionShape3D.new()
	_shape.disabled = true
	add_child(_shape)
	if model.extras.has(&"Yoke"):
		_hang_wheels()
	_show_gear(height)


## Takes its load with it. Whoever clears the vehicle away clears that away too.
func _exit_tree() -> void:
	step = &""


func carries() -> StringName:
	return spec.lifts


# --- What the key does ---------------------------------------------------------------------------------------------

## The load it would take now, or the nearest it could take if it stood better. Null if there is none about.
func next() -> PortLoad:
	var best: PortLoad
	var least := LOOKS
	for one: PortLoad in get_tree().get_nodes_in_group(&"port_loads"):
		if one.carrier or one.kind != spec.lifts:
			continue
		var at := _seen(one)
		var far := Vector2(at.x, at.z).length() + (absf(at.y - height) * 0.05 if spec.lifts == &"pallet" else at.y * -0.01)  # of a stack the one level with the fork, or the top one
		if far < least and global_position.distance_to(one.global_position) < LOOKS + 8.0:
			least = far
			best = one
	return best


## Where a load stands, seen from where it should.
func _seen(one: PortLoad) -> Vector3:
	return to_local(one.global_position) - (gear_.hold as Vector3)


## Degrees a load is turned against the vehicle. Either end of it will do.
func _askew(one: PortLoad) -> float:
	var ahead := (global_basis.inverse() * one.global_basis.z).slide(Vector3.UP).normalized()
	return rad_to_deg(acos(clampf(absf(ahead.z), 0.0, 1.0)))


## Why it cannot take or set down now: empty if it can, "none" without anything near.
func refusal() -> String:
	if wrecked or step != &"" or global_basis.y.y < 0.97:
		return "busy"
	if burden:
		if linear_velocity.length() > STILL:
			return "moving"
		return _ground().why
	var one := next()
	if one == null:
		return "none"
	var at := _seen(one)
	if absf(at.x) > gear_.aside or absf(at.z) > gear_.along:
		return "far"
	if _askew(one) > gear_.askew:
		return "askew"
	if spec.lifts == &"pallet" and absf(at.y - height) > 0.13:
		return "low" if at.y > height else "high"
	if at.y > gear_.most:
		return "low"
	if one.under():
		return "laden"
	return "moving" if linear_velocity.length() > STILL else ""


## Takes the load, or sets down the one it has.
func act() -> bool:
	if refusal() != "":
		return false
	_braked = handbrake
	_from = height
	_shape.set_deferred(&"disabled", true)
	if burden:
		var ground := _ground()
		_goal = ground.y
		_rest = ground.rest
	else:
		_after = next()
		_goal = _seen(_after).y
	step = &"down"
	return true


## What is under the load it carries: {why, y: how high, seen from the vehicle, rest: where the load will stand}
func _ground() -> Dictionary:
	var half := burden.size * 0.5
	var low := INF
	var high := -INF
	var on: PortLoad
	var up := Vector3.ZERO
	var space := get_world_3d().direct_space_state
	var mid: Vector3 = gear_.hold
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = 1
	query.exclude = [get_rid(), burden.get_rid()]
	for spot: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var at := mid + Vector3(spot.x * (half.x - 0.08), height + 0.35, spot.y * (half.z - 0.08))
		query.from = to_global(at)
		query.to = to_global(at + Vector3.DOWN * (height + 1.6))
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {"why": "edge"}
		var y := to_local(hit.position).y
		low = minf(low, y)
		if y > high + 0.02:
			high = y
			on = hit.collider as PortLoad
		up += hit.normal
		if on and spot == Vector2.ZERO:  # on another, whose corners it need not meet: it is drawn over them as it comes down
			break
	if high - low > 0.16:
		return {"why": "askew_on" if on else "uneven"}
	if high > height + 0.1:
		return {"why": "low"}
	var rest := Transform3D(Basis.IDENTITY, to_global(Vector3(mid.x, (low + high) * 0.5, mid.z)))
	var ahead := global_basis.z
	if on:
		var at := on.to_local(rest.origin)
		if on.kind != burden.kind or _askew(on) > gear_.askew or absf(at.x) > maxf(gear_.aside, 0.3) or absf(at.z) > maxf(gear_.along, 0.3):
			return {"why": "askew_on"}
		var below := on
		for i in HIGHEST - 1:
			if below == null:
				break
			if i == HIGHEST - 2:
				return {"why": "full"}
			below = _beneath(below)
		rest.origin = on.to_global(Vector3.UP * on.size.y)
		ahead = on.global_basis.z * signf(on.global_basis.z.dot(ahead))
		up = on.global_basis.y
	up = up.normalized()
	rest.basis = Basis.looking_at(-ahead.slide(up).normalized(), up)
	# Nobody and nothing may stand where it comes down.
	var room := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(burden.size.x, maxf(height, 0.6), burden.size.z)
	room.shape = shape
	room.transform = rest.translated_local(Vector3.UP * (shape.size.y * 0.5 + 0.2))
	room.collision_mask = 0b110
	room.exclude = [get_rid()]
	if not space.intersect_shape(room, 1).is_empty():
		return {"why": "blocked"}
	return {"why": "", "y": to_local(rest.origin).y, "rest": rest}


func _beneath(one: PortLoad) -> PortLoad:
	for other: PortLoad in get_tree().get_nodes_in_group(&"port_loads"):
		if other.carrier == null and other.under() == one:
			return other
	return null


# --- The gear ------------------------------------------------------------------------------------------------------

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if step != &"":  # it stands while it works
		throttle = 0.0
		brake = 0.0
		handbrake = true
	super(state)


func _physics_process(delta: float) -> void:
	_before = height
	_off_was = _off
	var pace: float = gear_.pace * delta
	if wrecked:
		if burden:
			_drop()
		return
	if step == &"":
		if hoist != 0.0 and is_running():
			height = clampf(height + hoist * pace, _lowest(), gear_.most)
		_mind_shape()
		return
	height = move_toward(height, _goal, pace)
	var left := clampf(absf(height - _goal) / maxf(absf(_from - _goal), 0.01), 0.0, 1.0)
	if burden:
		var wish := Transform3D.IDENTITY if step == &"up" else _carried(_goal).affine_inverse() * _rest
		_off = _off.interpolate_with(wish, 1.0 - exp(-5.0 * delta) if left > 0.02 else 1.0)
	if height != _goal:
		return
	if step == &"up":
		step = &""
		handbrake = _braked
	elif burden:
		_let_go()
	else:
		_take()


## Where a load hangs at a height, in the world.
func _carried(at: float) -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, (gear_.hold as Vector3) + Vector3.UP * at)


func _take() -> void:
	if not is_instance_valid(_after) or _after.carrier:
		step = &""
		handbrake = _braked
		return
	burden = _after
	_after = null
	_off = _carried(height).affine_inverse() * burden.global_transform
	if _off.basis.z.z < 0.0:  # taken by its other end
		_off.basis = _off.basis.rotated(Vector3.UP, PI)
	_off_was = _off
	burden.carrier = self
	burden.collision_layer = 0
	burden.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	burden.reparent(model)
	_from = height
	_goal = minf(height + gear_.ride, gear_.most)
	step = &"up"
	_show_gear(height)
	_sound(true)
	took.emit(burden)


func _let_go() -> void:
	var what := burden
	_leave(_rest)
	_from = height
	_goal = clampf(height + 0.7, 0.0, gear_.most) if spec.lifts == &"box" else height
	step = &"up"
	_sound(false)
	put_down.emit(what)


## It falls out of a wreck, straight down to whatever is there.
func _drop() -> void:
	step = &""
	_shape.set_deferred(&"disabled", true)
	var xf := _carried(height)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(xf.origin + Vector3.UP * 0.3, xf.origin + Vector3.DOWN * 20.0, 1, [get_rid()]))
	if not hit.is_empty():
		xf.origin = hit.position
	_leave(Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y), xf.origin))


func _leave(at: Transform3D) -> void:
	var what := burden
	burden = null
	what.carrier = null
	what.reparent(get_parent())
	what.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	what.global_transform = at
	what.reset_physics_interpolation()
	what.collision_layer = 1
	_off = Transform3D.IDENTITY


## How far down the gear may go here.
func _lowest() -> float:
	if burden:
		var ground := _ground()
		if ground.has("y"):
			return minf(float(ground.y) + 0.06, height)
		return minf(0.15, height) if ground.why == "blocked" else height if ground.why in ["askew_on", "low"] else 0.15
	if spec.lifts == &"pallet":
		return 0.0
	var least := 0.0
	for one: PortLoad in get_tree().get_nodes_in_group(&"port_loads"):  # the frame does not go through a container
		if one.carrier == null and one.kind == &"box":
			var at := to_local(one.global_position)
			if absf(at.x) < one.size.x and absf(at.z) < one.size.z:
				least = maxf(least, at.y + 0.05)
	return minf(least, height)


## The load is as solid as the vehicle, except close over what it may have to come down on.
func _mind_shape() -> void:
	var solid := burden != null and height > 0.1
	if solid:
		if _shape.shape == null or not (_shape.shape as BoxShape3D).size.is_equal_approx(burden.size - Vector3(0.1, CLEAR, 0.1)):
			var box := BoxShape3D.new()
			box.size = burden.size - Vector3(0.1, CLEAR, 0.1)
			_shape.shape = box
		_shape.position = (gear_.hold as Vector3) + Vector3.UP * (height + CLEAR + _shape.shape.size.y * 0.5)
	if _shape.disabled == solid:
		_shape.set_deferred(&"disabled", not solid)


func _sound(taken: bool) -> void:
	var at := _carried(height).origin
	if spec.lifts == &"box":
		AudioDirector.play_at(&"impact_prop_real", at + Vector3.UP * 2.6, 3.0, 0.55 if taken else 0.48)
		AudioDirector.play_at(&"door_metal", at + Vector3.UP * 2.6, 1.0, 0.7)
	else:
		AudioDirector.play_at(&"impact_prop_real", at, -5.0, 1.1 if taken else 0.9)


# --- The picture ---------------------------------------------------------------------------------------------------

## The wheels between the outer ones, and the forks that every wheel hangs in.
func _hang_wheels() -> void:
	var yoke: MeshInstance3D = model.extras[&"Yoke"]
	yoke.visible = false
	for share: float in spec.more_axles:
		for side in 2:
			var at := spec.wheel_positions[side].lerp(spec.wheel_positions[side + 2], share)
			var hub := Node3D.new()
			hub.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			hub.position = at
			var spin := Node3D.new()
			hub.add_child(spin)
			spin.add_child(_copy(model.spinners[side].get_child(0) as MeshInstance3D, (model.spinners[side].get_child(0) as MeshInstance3D).basis))
			model.add_child(hub)
			_hubs.append(hub)
			_spins.append(spin)
	for hub: Node3D in model.wheels + _hubs:
		var side := 1.0 if hub.position.x > 0.0 else -1.0
		hub.add_child(_copy(yoke, Basis(Vector3.UP, 0.0 if side > 0.0 else PI)))


func _copy(from: MeshInstance3D, turned: Basis) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = from.mesh
	out.basis = turned
	out.visibility_range_end = VehicleModel.FULL_DETAIL
	model._adopt(out)
	return out


func _process(delta: float) -> void:
	super(delta)
	beacons = is_running()
	for i in _hubs.size():
		var side := i % 2
		var share := spec.more_axles[i / 2]
		_hubs[i].position = model.wheels[side].position.lerp(model.wheels[side + 2].position, share)
		_hubs[i].rotation.y = lerpf(model.wheels[side].rotation.y, model.wheels[side + 2].rotation.y, share)
		_spins[i].rotate_x(-lerpf(_spin[side], _spin[side + 2], share) * delta)
	_show_gear(lerpf(_before, height, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)))


func _show_gear(at: float) -> void:
	if model.extras.has(&"Spreader"):
		model.extras[&"Spreader"].position.y = at
		var ropes := model.extras[&"Ropes"]
		ropes.scale.y = maxf(ropes.position.y - (at + 3.3), 0.05)  # drawn a metre long, down to the blocks on the frame
	if model.extras.has(&"Tines"):
		model.extras[&"Tines"].position.y = at
		model.extras[&"Mast"].position.y = at * 0.5
	if burden:
		burden.transform = Transform3D(Basis.IDENTITY, (gear_.hold as Vector3) + Vector3.UP * at) * _off_was.interpolate_with(_off, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
