class_name Boat
extends Car
## A planing motor boat. It is a Car to everyone who drives, damages, sells or listens to it; only what carries it differs.
## Local y = 0 is the bottom of the keel, and it floats with spec.draft below the water.

const RIGHTING := 7.0
const HEAVE := 4.4  # damping of the bobbing
const REVERSE_SPEED := 4.5
const FEEL: Array[float] = [7.0, 16.0, 28.0, 44.0]  # how far ahead a helmsman looks
const CURRENT_RANGE := 1120.0  # beyond this the sea carries her back

var wet := 0.0  ## Share of the hull in the water, 0 in mid-air or ashore.

var _plane := 0.0
var _fell := 0.0
var _slap_wait := 0.0
var _outboard: Node3D
var _bow: Array[GPUParticles3D] = []
var _splash: GPUParticles3D
var _wash: AudioStreamPlayer3D
var _wash_level := -80.0


func _ready() -> void:
	super()
	add_to_group("boats")
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	tyres.queue_free()
	_outboard = model.get_node_or_null("Outboard")
	if _outboard:
		_outboard.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		return
	var wake := BoatWake.new()
	wake.boat = self
	add_child(wake)
	for side: float in [-1.0, 1.0]:
		var spray := VehicleFx.spray(260, 0.2, false, side)
		spray.position = Vector3(side * spec.body_size.x * 0.40, spec.draft + 0.05, -spec.body_size.z * 0.14)
		spray.emitting = false
		add_child(spray)
		_bow.append(spray)
	_splash = VehicleFx.spray(110, spec.body_size.x * 0.5, true)
	_splash.position = Vector3(0, spec.draft, -spec.body_size.z * 0.25)
	add_child(_splash)


func _mount_wheels() -> void:
	_mounts = spec.wheel_positions  # the four places that are held up by the water


func afloat() -> bool:
	return wet > 0.05


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var forward := -xf.basis.z
	speed = state.linear_velocity.dot(forward)
	steer_angle = move_toward(steer_angle, clampf(steer, -1.0, 1.0) * max_steer, 2.2 * dt)
	_plane = lerpf(_plane, smoothstep(3.5, 11.0, speed), 1.0 - exp(-2.2 * dt))

	var was := wet
	wet = 0.0
	var weight := mass * 9.8 * 0.25
	var sound := maxf(1.0 - flooded / 7.0, 0.0)  # holed boats fill and go down
	var lean := steer_angle / max_steer * _plane * 0.17
	for i in 4:
		var at := xf * _mounts[i]
		# At speed the hull climbs, bow first, and leans into its turns.
		var climb := _plane * (0.24 if i <= FRONT_RIGHT else 0.10) - lean * signf(_mounts[i].x)
		var sunk := clampf((Sea.height(at.x, at.z) - at.y + climb) / spec.draft, 0.0, 2.4)
		if sunk <= 0.0:
			continue
		wet += minf(sunk, 1.0) * 0.25
		var arm := at - xf.origin
		var rising := state.get_velocity_at_local_position(arm).y
		state.apply_force(Vector3.UP * (weight * sunk * sound - rising * mass * 0.25 * HEAVE * minf(sunk, 1.0)), arm)
	_touch_down(state, was, dt)

	var drive := _push(dt)
	var level := Vector3(forward.x, 0.0, forward.z).normalized()
	if wet > 0.0 and level != Vector3.ZERO:
		var screw := xf * Vector3(0, 0.05, spec.body_size.z * 0.5)
		if screw.y < Sea.height(screw.x, screw.z):  # it bites only under water
			var arm := (screw - xf.origin) * 0.45 + Vector3.UP * center_of_mass.y * 0.4
			state.apply_force(level * drive, arm)
		var side := level.cross(Vector3.UP)
		var ahead := state.linear_velocity.dot(level)
		var slip := state.linear_velocity.dot(side)
		var drag := spec.hull_drag
		state.apply_central_force(-level * (ahead * drag.x + ahead * absf(ahead) * drag.y) * wet)
		state.apply_central_force(-side * clampf(slip * 2.7, -11.0, 11.0) * mass * wet)
		# The helm works by the jet of the screw and by the water flowing past.
		var way := clampf(ahead / 4.0 + throttle * 0.55 * (1.0 if ahead > -0.5 else 0.0), -0.7, 1.0)
		var wanted := -steer_angle / max_steer * spec.turn_rate * way * lerpf(1.0, 0.72, smoothstep(10.0, 20.0, ahead))
		var spin := state.angular_velocity
		var inertia := mass * (spec.body_size.z ** 2 + spec.body_size.x ** 2) / 12.0
		state.apply_torque(Vector3.UP * (wanted - spin.y) * inertia * 3.6 * wet)
		var up := xf.basis.y
		if up.y < 0.35:  # knocked over: rolled back up about her length, whichever side is nearer
			state.apply_torque(forward * (-1.0 if xf.basis.x.y > 0.0 else 1.0) * -1.0 * mass * RIGHTING * 3.4)
		else:
			state.apply_torque(up.cross(Vector3.UP) * mass * RIGHTING * wet)
		state.apply_torque(-(spin - Vector3.UP * spin.y) * inertia * 0.55 * wet)
	var v := state.linear_velocity
	state.apply_central_force(-v * v.length() * AIR_DENSITY_HALF * drag_area)
	_drift_back(state)
	if wrecked:
		flooded += dt
	_report_impacts(state)


## Newtons from the engine, astern when the brake is held.
func _push(dt: float) -> float:
	_reversing = brake > 0.0 and throttle <= 0.0 and speed < 1.0
	if wrecked:
		rpm = move_toward(rpm, 0.0, 4000.0 * dt)
		return 0.0
	var strength := 1.0 - 0.4 * smoothstep(0.35, 0.0, health / spec.health)
	var load := clampf(maxf(throttle, brake * 0.6), 0.0, 1.0)
	# A screw slips, so the revs rise with the throttle first and with the speed after. Out of the water they run away.
	var loose := 0.25 if wet < 0.3 else 0.0
	var share := clampf(load * 0.5 + absf(speed) / 24.0 * 0.5 + load * loose, 0.0, 1.0)
	rpm = lerpf(rpm, lerpf(idle_rpm, redline_rpm, share), 1.0 - exp(-5.0 * dt))
	if brake > 0.0 and throttle <= 0.0:
		return -brake * max_drive_force * 0.55 * clampf(1.0 + speed / REVERSE_SPEED, 0.0, 1.0) * strength
	return clampf(throttle, 0.0, 1.0) * minf(max_drive_force, engine_power / maxf(absf(speed), 1.0)) * strength


## Spray and a slap when the hull comes down on the water.
func _touch_down(state: PhysicsDirectBodyState3D, was: float, dt: float) -> void:
	_slap_wait = maxf(_slap_wait - dt, 0.0)
	_fell = minf(_fell, state.linear_velocity.y) if wet < 0.55 else 0.0 if _slap_wait > 0.0 else _fell
	if _fell < -1.3 and wet >= 0.55 and was < wet:
		_slap.call_deferred(clampf(-_fell / 5.0, 0.0, 1.0))
		_slap_wait = 0.7
		_fell = 0.0


func _slap(hard: float) -> void:
	AudioDirector.play_at(&"boat_slap", global_position, lerpf(-10.0, 2.0, hard))
	if _splash:
		_splash.amount_ratio = lerpf(0.35, 1.0, hard)
		_splash.restart()


func _drift_back(state: PhysicsDirectBodyState3D) -> void:
	var from := Vector3(state.transform.origin.x, 0, state.transform.origin.z)
	var out := from.length() - CURRENT_RANGE
	if out > 0.0:
		state.apply_central_force(-from.normalized() * mass * minf(out * 0.12, 9.0))
		if driver and driver.is_in_group("player") and out < 1.0:
			Events.message.emit("The current out here is too strong, even for a boat.", 3.0)


func _process(delta: float) -> void:
	var turn := Basis(Vector3.UP, -steer_angle)
	if _outboard:
		_outboard.basis = turn
	if model.steering:
		var column := Basis(Vector3.RIGHT, deg_to_rad(spec.column))
		model.steering.basis = column * Basis(Vector3.BACK, clampf(-steer_angle * 1.1, -0.6, 0.6)) * column.inverse()
	if _bow.is_empty():
		return
	var pace := smoothstep(3.0, 16.0, speed) * minf(wet * 1.4, 1.0)
	for i in 2:
		# The side she turns toward digs in and throws more.
		var side := -1.0 if i == 0 else 1.0
		_bow[i].emitting = pace > 0.04
		_bow[i].amount_ratio = clampf(pace * (0.75 + 0.5 * side * steer_angle / max_steer), 0.05, 1.0)
	_wash_sound(delta)


func _wash_sound(delta: float) -> void:
	var level := clampf(absf(speed) / 17.0, 0.0, 1.0) * minf(wet * 1.3, 1.0)
	if level < 0.03 and not is_instance_valid(_wash):
		return
	if not is_instance_valid(_wash):
		_wash = AudioDirector.play_on(&"boat_wash", self, -80.0)
		_wash_level = -60.0
	if not is_instance_valid(_wash):
		return
	var wanted := lerpf(-26.0, float(AudioDirector.sound_info(&"boat_wash").volume), level ** 0.6) if level > 0.03 else -60.0
	_wash_level = lerpf(_wash_level, wanted, 1.0 - exp(-6.0 * delta))
	_wash.volume_db = _wash_level
	_wash.pitch_scale = 0.75 + 0.4 * level
	if level <= 0.03 and _wash_level < -50.0:
		_wash.queue_free()
		_wash = null


## Where someone leaving the boat can go: onto a jetty, a quay or a beach within a long step, or else over the side.
func way_ashore(body: Shape3D) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 0b101
	query.exclude = [get_rid()]
	if driver is CollisionObject3D:
		query.exclude = [get_rid(), (driver as CollisionObject3D).get_rid()]
	var side := body_size.x * 0.5
	for out: float in [0.7, 1.3, 1.9]:
		for along: float in [0.0, -1.6, 1.6, -3.0]:
			for way: float in [-1.0, 1.0]:
				var over := global_transform * Vector3(way * (side + out), 0.0, along)
				over.y = 3.2
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 4.0, 1, query.exclude))
				if hit.is_empty() or hit.normal.y < 0.6 or hit.position.y > 2.4 or hit.position.y < -0.7:
					continue
				query.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * 1.05)
				if space.intersect_shape(query, 1).is_empty():
					return hit.position + Vector3.UP * 0.08
	var spot := global_transform * Vector3(-side - 0.7, 0.0, 0.6)
	return Vector3(spot.x, -Sea.FLOAT_DEPTH, spot.z)


## The heading nearest to the wanted one with enough water and nothing standing in it.
func clear_way(wanted: Vector3, shallow := 1.0, ignored: Object = null) -> Vector3:
	var ahead := -global_basis.z
	wanted.y = 0.0
	wanted = wanted.normalized() if wanted.length() > 0.5 else Vector3(ahead.x, 0, ahead.z).normalized()
	var best := wanted
	var most := -INF
	for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.5, -1.5, 2.2, -2.2, PI]:
		var way := wanted.rotated(Vector3.UP, turn)
		var worth := clear_water(way, shallow, ignored) - absf(turn) * 0.32 - absf(ahead.signed_angle_to(way, Vector3.UP)) * 0.06
		if worth > most:
			most = worth
			best = way
		if turn == 0.0 and worth > 0.9:
			break
	return best


## How far the way is clear, from 0 to 1 of the distance the boat needs at this speed.
func clear_water(way: Vector3, shallow := 1.0, ignored: Object = null) -> float:
	var at := global_position
	var reach := clampf(speed * 2.4, 16.0, FEEL[-1])
	for i in FEEL.size():
		if FEEL[i] > reach + 0.1:
			break
		if Sea.depth(at.x + way.x * FEEL[i], at.z + way.z * FEEL[i]) < shallow:
			return float(i) / FEEL.size()
	var space := get_world_3d().direct_space_state
	var side := way.cross(Vector3.UP) * body_size.x * 0.75
	var nearest := reach
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		var from := Vector3(at.x + offset.x, 0.4, at.z + offset.z)  # low enough to find a floating jetty
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * reach, 0b101, [get_rid()]))
		if not hit.is_empty() and (ignored == null or hit.collider != ignored):
			nearest = minf(nearest, from.distance_to(hit.position))
	return nearest / reach


func exit_position() -> Vector3:
	return global_transform * Vector3(-body_size.x * 0.5 - 0.75, 0.0, 0.1)


func wheel_slide(_i: int) -> float:
	return 0.0
