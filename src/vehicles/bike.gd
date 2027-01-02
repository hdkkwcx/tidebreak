class_name Bike
extends Car
## A motorcycle. It is a Car to everyone who rides, damages, sells or listens to it; two wheels carry it, and it is kept upright on purpose:
## the bar asks for a bend, the bike tips to the lean that bend needs at this speed, and the bend then follows from the lean it really has.
## The wheels count twice (front, front, rear, rear), so `grounded_wheels` is 4 with both on the road.

const G := 9.8
const LEAN_PULL_BIKE := 62.0  ## Radians per second squared for each radian off the wanted lean.
const LEAN_DAMP_BIKE := 14.5
const BAR_IN := 3.4  ## Shares of the possible bend a second that the bar asks for more, and
const BAR_OUT := 5.0  ## lets go.
const TYRE_CURVE := 1.45  ## Of the pull sideways over the slip, as with the cars' tyres,
const TYRE_BITE := 11.0  ## and how soon it comes.
const GRIP_USED := 0.90  ## Share of the tyres' grip a bend may take. The rest is for the engine and the brakes.
const TIGHT := 0.5  ## Share of the lean she dares at a walking pace.
const SLOW := 3.5  ## Metres per second: below, the bar steers. Above FAST only the lean does.
const FAST := 8.0
const REBOUND := 1.7  ## The dampers hold the springs back more than they stop the wheels.
const REVERSE := 1.6  ## Pushed back with the feet.
const WHEELIE_FROM := deg_to_rad(2.0)
const TAIL_PULL := 30.0  ## Radians per second squared for each radian the tail is out.
const TAIL_DAMP := 5.0  ## Share of the turning that its lean does not ask for, taken away each second.
const TAIL_FAR := 2.0  ## So many times that on top, once it is further out than a slide on the handbrake goes.
const EASY := deg_to_rad(5.0)  ## A slide this small belongs to any quick bend.
const SLIDE_HOLD := deg_to_rad(16.0)  ## With the rear wheel locked the tail comes round this far,
const SLIDE_END := deg_to_rad(34.0)  ## and no further than this.
const FEEL: Array[float] = [0.0, 0.45, 0.75, 0.93, -0.6]  ## Where round the wheel it feels for the road, in shares of its radius ahead of the hub.

const THROW_AT := 5.6  ## Metres per second lost at once against something upright: 20 km/h into a wall.
const THROW_LANDING := 9.5  ## The same straight down.
const KNOCKED_AT := 2.4  ## The same for a rider of the computer's whom another vehicle strikes.
const LAND_CROOKED := deg_to_rad(44.0)  ## Coming down further off the slope of the ground than this throws her.
const TIP_AT := 1.6  ## Knocks a bike off its stand.
const RIDERLESS := 3.0  ## Metres per second at which it does not stay up by itself.
const HURT_FROM := 4.0  ## Metres per second that cost nothing, and
const HURT := 3.4  ## health for each one above that. 80 km/h into a wall takes 60 of 100, 120 km/h is the end.
const RISING := 0.75  ## Seconds to stand it up again.

var lean := 0.0  ## Radians to the right.
var fallen := false
var foot_down := 1.0  ## How far the rider's left foot is on the ground, for the pose.

var _bar := 0.0  # what the hands ask for, smoothed
var _front_way := 0.0  # where the front wheel moves, seen from the bike
var _bend := 0.0  # to the right, as one over the radius
var _loads: Array[float] = [0.0, 0.0]
var _airborne := 0.0
var _jolt := 0.0
var _before := Vector3.ZERO  # velocity shortly before a crash
var _closing := 0.0  # metres per second at which another vehicle met it
var _culprit: Node3D
var _still := 0.0
var _alone := 0.0  # seconds rolling without a rider
var _side := -1.0  # the one it falls on
var _toppled := 0.0
var _rise := -1.0
var _rise_from := Transform3D.IDENTITY
var _rise_to := Transform3D.IDENTITY
var _engine_rpm := 0.0
var _fork: Node3D
var _fork_low: Node3D
var _swing: Node3D
var _stand: Node3D
var _folded := 0.0
var _rear_reach := 0.0
var _axis := Vector3.UP


func bike() -> BikeSpec:
	return spec as BikeSpec


func _ready() -> void:
	super()
	add_to_group("bikes")
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	# Alike in pitch and yaw, or a leaning bike would turn one into the other.
	inertia = Vector3(mass * 0.24, mass * 0.24, mass * 0.07)
	lean = -deg_to_rad(bike().stand_lean) if _is_parked() else 0.0
	_axis = Basis(Vector3.RIGHT, deg_to_rad(bike().rake)) * Vector3.UP
	_fork = model.extras.get(&"Fork")
	_fork_low = model.extras.get(&"ForkLow")
	_swing = model.extras.get(&"Swing")
	_stand = model.extras.get(&"Stand")
	_rear_reach = Vector2(spec.wheel_positions[REAR_LEFT].z - bike().swing.z, spec.wheel_positions[REAR_LEFT].y - bike().swing.y).angle()


func _is_parked() -> bool:
	return driver == null and not engine_on


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	if _rise >= 0.0 or fallen and not _is_parked() and not wrecked:
		_stand_up(state, dt)
		return
	var xf := state.transform
	var forward := -xf.basis.z
	speed = state.linear_velocity.dot(forward)
	# Of the rear wheel: in a tight bend the middle moves askew without anything sliding.
	var tail := state.get_velocity_at_local_position(xf.basis * spec.wheel_positions[REAR_LEFT])
	# Leaning on a slope, the first of these is not square to its nose: it runs wide downhill and turns in too far uphill. Hers was tried and
	# approved like that, so it stays. Whoever the computer has riding could not keep to his lane with it.
	var aside := xf.basis.x.slide(Vector3.UP).normalized() if driver else forward.cross(Vector3.UP).normalized()
	slide = atan2(tail.dot(aside), speed) if speed > 4.0 else 0.0
	_front_way = atan2(state.get_velocity_at_local_position(xf.basis * spec.wheel_positions[FRONT_LEFT]).dot(aside), maxf(speed, 1.0))
	lean = atan2(-xf.basis.x.y, xf.basis.y.y)
	loose = 1.0 if handbrake and driver else move_toward(loose, 0.0, dt / LOOSE_SECONDS)
	skid = 0.0
	grounded_wheels = 0
	for i in 4:
		_slide[i] = 0.0
	var hits := _feel_road(state, xf)
	var ground := Vector3.ZERO
	for hit in hits:
		if not hit.is_empty():
			ground += hit.normal
	var level := ground.normalized() if ground.length() > 0.5 else Vector3.UP
	_steer(dt)
	_carry(state, xf, hits, level, dt)
	_balance(state, forward, ground, dt)
	var v := state.linear_velocity
	state.apply_central_force(-v * v.length() * AIR_DENSITY_HALF * drag_area)
	if fallen:
		state.angular_velocity *= 1.0 - 1.5 * dt
	_float(state, dt)
	_report_impacts(state)
	_watch_over(state, ground, dt)
	# The forces that hold it up would keep it awake for ever.
	_still = _still + dt if _is_parked() and state.linear_velocity.length() < 0.02 and state.angular_velocity.length() < 0.02 else 0.0
	if _still > 1.5 and can_sleep:
		_still = 0.0
		state.sleeping = true


## What each wheel stands on. A wheel meets a kerb with its front, long before its hub is above it, so it feels at several places.
func _feel_road(state: PhysicsDirectBodyState3D, xf: Transform3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{}, {}]
	var tilt := maxf(xf.basis.y.y, 0.5)
	var radius := wheel_radius + bike().tyre_round * (1.0 / tilt - 1.0)  # it stands on the side of the tyre
	var space := state.get_space_state()
	for axle in 2:
		_compression[axle * 2] = 0.0
		if fallen and xf.basis.y.y < 0.6:
			continue
		var from := xf * _mounts[axle * 2]
		for ahead in FEEL:
			var reach := travel + radius - wheel_radius * (1.0 - sqrt(1.0 - ahead * ahead))
			_ray.from = from - xf.basis.z * ahead * wheel_radius
			_ray.to = _ray.from - xf.basis.y * reach
			var hit := space.intersect_ray(_ray)
			if hit.is_empty() or hit.normal.dot(xf.basis.y) < 0.3:
				continue
			var press := reach - _ray.from.distance_to(hit.position)
			if press > _compression[axle * 2]:
				_compression[axle * 2] = press
				out[axle] = hit
		_compression[axle * 2 + 1] = _compression[axle * 2]
	return out


## It goes under as soon as the water is over its hubs, and hardly floats at all.
func _float(state: PhysicsDirectBodyState3D, dt: float) -> void:
	var at := state.transform.origin
	var sunk := clampf((Sea.level(at.x, at.z) - at.y - 0.2) / 0.6, 0.0, 1.0)
	if sunk <= 0.0:
		return
	flooded += dt * sunk
	state.apply_central_force(Vector3.UP * mass * G * 0.7 * sunk)
	state.linear_velocity *= 1.0 - minf(1.9 * sunk * dt, 0.5)
	state.angular_velocity *= 1.0 - minf(2.6 * sunk * dt, 0.5)


## The most it can lean here, as the sideways pull that goes with it in metres per second squared.
func bend_limit() -> float:
	return minf(tan(deg_to_rad(bike().lean_limit)), grip * Weather.grip() * GRIP_USED) * G * lerpf(TIGHT, 1.0, smoothstep(2.0, 11.0, absf(speed)))


func lock() -> float:
	return minf(max_steer, atan(wheelbase() * bend_limit() / maxf(speed * speed, 0.1)))


## Its key asks for a bend rather than for an angle.
func steer_for(angle: float) -> float:
	return clampf(tan(angle) / (body_size.z * BASE_SHARE) * wheelbase() / tan(lock()), -1.0, 1.0)


## From the key to the bar: the bend that is asked for, and the angle of the front wheel that gives the one it leans for.
func _steer(dt: float) -> void:
	var wish := clampf(steer, -1.0, 1.0) if not _is_parked() else 0.0
	_bar = move_toward(_bar, wish, (BAR_OUT if absf(wish) < absf(_bar) or wish * _bar < 0.0 else BAR_IN * bike().lean_speed) * dt)
	var pace := maxf(absf(speed), 0.3)
	var tightest := tan(lock()) / wheelbase()
	var asked := _bar * tightest
	var leaning := tan(clampf(lean, -1.2, 1.2)) * G / (pace * pace)
	var bend := lerpf(asked, clampf(leaning, -tightest * 1.15, tightest * 1.15), smoothstep(SLOW, FAST, speed) * (1.0 - loose))
	_bend = bend
	# Slowly the wheel points along the bend. Faster it points where its own patch of road is going, and as far beyond as the pull it has
	# to give needs: so a tail that comes round is met by itself, as every rider's hands do.
	var share := mass * 0.5 * _axle_spring[0] * pace * pace * absf(bend) / maxf(_loads[0] * grip * Weather.grip(), mass)
	var beyond := tan(asin(minf(share, 0.97)) / TYRE_CURVE) / TYRE_BITE
	var wheel := lerpf(atan(wheelbase() * bend), _front_way + signf(bend) * beyond, smoothstep(SLOW, FAST, speed))
	steer_angle = move_toward(steer_angle, clampf(wheel, -max_steer, max_steer), 4.5 * dt)
	if speed < -0.2:
		steer_angle = move_toward(steer_angle, _bar * max_steer * 0.7, 3.0 * dt)


## Springs, tyres, engine and brakes. They turn the bike in yaw and pitch; its rolling is left to `_balance`.
func _carry(state: PhysicsDirectBodyState3D, xf: Transform3D, hits: Array[Dictionary], level: Vector3, dt: float) -> void:
	var forward := -xf.basis.z
	var middle := xf * center_of_mass
	var force := Vector3.ZERO
	var twist := Vector3.ZERO
	var drive := _drive_force(dt)
	var nose := asin(clampf(forward.dot(level), -1.0, 1.0))
	var braking := clampf(brake, 0.0, 1.0) * brake_force if not _reversing else 0.0
	var limit_up := deg_to_rad(bike().wheelie)
	if hits[0].is_empty() and drive > 0.0:  # the front wheel is up: ease off before she sits on the road
		drive *= 1.0 - smoothstep(WHEELIE_FROM, limit_up, nose)
	braking *= 1.0 - 0.45 * pow(minf(absf(lean) / deg_to_rad(bike().lean_limit), 1.0), 2.0)  # leaned over, the tyres have a bend to hold
	# Braking hard, the front eases off before the rear wheel is light enough to come round.
	braking *= lerpf(0.72, 1.0, smoothstep(0.02, 0.16, _loads[1] / (mass * G))) if speed > 1.0 else 1.0
	if hits[1].is_empty():
		braking *= 1.0 - smoothstep(WHEELIE_FROM, limit_up, -nose)
	if _is_parked() and absf(speed) < RIDERLESS:
		braking = brake_force
	var parked := _is_parked() or absf(speed) < 0.5 and throttle <= 0.0 and brake <= 0.0
	var held := parked and not fallen and state.linear_velocity.length() < 0.6
	var total := maxf(_loads[0] + _loads[1], 1.0)
	for axle in 2:
		var i := axle * 2
		if hits[axle].is_empty():
			_loads[axle] = 0.0
			_spin[i] = _spin[i] * (1.0 - 0.6 * dt) if axle == 0 or throttle <= 0.0 else speed / wheel_radius + throttle * 9.0
			continue
		grounded_wheels += 2
		var normal: Vector3 = hits[axle].normal
		var at: Vector3 = hits[axle].position
		_contacts[i] = at
		var velocity := state.get_velocity_at_local_position(at - xf.origin)
		var stiffness := 2.0 * spring * _axle_spring[axle]
		var parting := velocity.dot(normal)
		var load := _compression[i] * stiffness - parting * 2.0 * damper * _axle_spring[axle] * (REBOUND if parting > 0.0 else 1.0)
		# The stop at the end swallows a blow and does not give it back, or every jump would be followed by another.
		load += maxf(_compression[i] - travel * 0.8, 0.0) * stiffness * lerpf(5.0, 0.8, smoothstep(-0.3, 0.6, parting))
		load = clampf(load, 0.0, mass * G * 4.0)
		var push := normal * load
		push += _grip_road(state, axle, forward, normal, velocity, load, drive, braking * load / total, held, dt)
		_loads[axle] = lerpf(_loads[axle], load, 0.2)
		force += push
		twist += (at - middle).cross(push)
	if held and grounded_wheels > 0:
		force -= state.total_gravity.slide(level) * mass  # brakes only answer to movement: without this it would creep down a hill
	state.apply_central_force(force)
	state.apply_torque(twist - forward * twist.dot(forward))
	if grounded_wheels == 2 and absf(nose) > WHEELIE_FROM:  # a wheel in the air comes down softly
		var pitch := xf.basis.x
		state.angular_velocity -= pitch * state.angular_velocity.dot(pitch) * minf(3.0 * dt, 1.0)


func _grip_road(state: PhysicsDirectBodyState3D, axle: int, forward: Vector3, normal: Vector3, velocity: Vector3, load: float, drive: float, braking: float,
		held: bool, dt: float) -> Vector3:
	var i := axle * 2
	var heading := forward.slide(normal).normalized()
	if axle == 0:
		heading = heading.rotated(normal, -steer_angle)
	var side := heading.cross(normal)
	var v_long := velocity.dot(heading)
	var v_side := velocity.dot(side)
	var share := mass * 0.5 * _axle_spring[axle] / dt * 0.35  # what would stop this wheel's part of the bike within a few ticks
	var limit := load * grip * Weather.grip() * (rear_grip if axle == 1 else 1.0)
	if held:
		return (heading * -v_long + side * -v_side).limit_length(limit / share) * share
	var slip := atan2(v_side, absf(v_long) + 0.6)
	var side_force := clampf(-sin(TYRE_CURVE * atan(TYRE_BITE * slip)) * limit, -absf(v_side) * share, absf(v_side) * share)
	var locked := axle == 1 and handbrake
	var long_force := 0.0
	var spinning := false
	if axle == 1 and not locked:
		var room := limit * sqrt(maxf(1.0 - pow(minf(absf(side_force) / maxf(limit, 1.0), 1.0), 2.0), DRIVE_LEAST * DRIVE_LEAST))
		spinning = absf(drive) > limit * 1.02 and absf(v_long) < 14.0
		long_force = clampf(drive, -room, room)
	var stop := minf(braking, limit * 0.96)
	if locked:
		stop = limit * 0.62
		# Enough grip left to come round slowly, and more the further it has.
		side_force *= lerpf(0.42, 1.0, smoothstep(SLIDE_HOLD, SLIDE_END, absf(slide)))
	stop += load * (0.6 if wrecked else ROLLING)
	long_force -= signf(v_long) * minf(stop, absf(v_long) * share)
	var both := Vector2(long_force, side_force)
	if both.length() > limit:  # holding the bend comes first
		both.y = clampf(both.y, -limit, limit)
		both.x = clampf(both.x, -sqrt(maxf(limit * limit - both.y * both.y, 0.0)) - limit * 0.1, sqrt(maxf(limit * limit - both.y * both.y, 0.0)) + limit * 0.1)
	if absf(v_side) > 1.6 and speed > 3.0 or locked and absf(v_long) > 3.0:
		_slide[i] = clampf(absf(v_side) / 7.0, 0.25, 1.0)
	elif spinning:
		_slide[i] = 0.4
	skid = maxf(skid, _slide[i])
	_spin[i] = 0.0 if locked else (v_long + (9.0 if spinning else 0.0)) / wheel_radius
	return heading * both.x + side * both.y


## Tips it to the lean its bend needs, about the line its wheels stand on rather than its middle: otherwise the wheels would step aside.
func _balance(state: PhysicsDirectBodyState3D, forward: Vector3, ground: Vector3, dt: float) -> void:
	var roll := state.angular_velocity.dot(forward)
	if fallen:
		if state.transform.basis.y.y > 0.35:
			state.angular_velocity += forward * (_side * 9.0 - roll * 1.5) * dt
		return
	var aim := 0.0
	var pull := LEAN_PULL_BIKE
	var damp := LEAN_DAMP_BIKE
	if grounded_wheels == 0:
		pull *= 0.35
		damp *= 0.45
		_level_out(state, forward, dt)
	elif _is_parked():
		aim = -deg_to_rad(bike().stand_lean) * (1.0 - smoothstep(0.8, RIDERLESS, absf(speed)))
	else:
		var tightest := tan(lock()) / wheelbase()
		aim = atan(_bar * tightest * speed * absf(speed) / G) * (1.0 - 0.3 * loose)
		aim -= deg_to_rad(3.0) * foot_down
	if grounded_wheels > 0 and not _is_parked() and speed > 1.0:  # her weight keeps the tail behind: only the handbrake lets it out, and only so far
		var askew := signf(slide) * maxf(absf(slide) - lerpf(EASY, SLIDE_HOLD, loose), 0.0)
		var yaw := state.angular_velocity.y + speed * _bend
		askew += signf(slide) * maxf(absf(slide) - SLIDE_HOLD, 0.0) * (TAIL_FAR + 2.0 * loose)
		state.angular_velocity.y -= (askew * TAIL_PULL + yaw * lerpf(TAIL_DAMP, 1.0 + 4.0 * brake, loose)) * dt
	foot_down = move_toward(foot_down, 1.0 if absf(speed) < 1.3 and throttle < 0.1 and grounded_wheels > 0 else 0.0, dt * 4.0)
	var off := wrapf(aim - lean, -PI, PI)
	var turn := forward * (clampf(off, -1.0, 1.0) * pull * bike().lean_speed - roll * damp) * dt
	state.angular_velocity += turn
	if ground != Vector3.ZERO:
		var foot := state.transform.origin - state.transform * center_of_mass
		state.linear_velocity -= turn.cross(foot)


## In the air it keeps its nose near the way it flies, as a rider would by shifting about.
func _level_out(state: PhysicsDirectBodyState3D, forward: Vector3, dt: float) -> void:
	var v := state.linear_velocity
	var path := atan2(v.y, maxf(Vector2(v.x, v.z).length(), 4.0))
	var nose := asin(clampf(forward.y, -1.0, 1.0))
	var pitch := state.transform.basis.x
	state.angular_velocity += pitch * ((path * 0.45 - nose) * 9.0 - state.angular_velocity.dot(pitch) * 4.0) * dt


func _drive_force(dt: float) -> float:
	var force := super(dt)
	_shift = minf(_shift, 0.08)  # by foot, and quick
	if _reversing:  # no gear for it: she pushes with her feet
		force = -brake * mass * 1.3 * clampf(1.0 + speed / REVERSE, 0.0, 1.0)
	if bike().automatic and not wrecked and flooded < 2.0:
		var wheels := absf(speed) / wheel_radius * 60.0 / TAU * gear_ratios[0] * final_drive
		var wanted := maxf(lerpf(idle_rpm, redline_rpm * 0.82, clampf(throttle, 0.0, 1.0) * smoothstep(-3.0, 7.0, speed)), minf(wheels, redline_rpm))
		_engine_rpm = lerpf(_engine_rpm, wanted if not _is_parked() else idle_rpm, 1.0 - exp(-6.0 * dt))
		rpm = _engine_rpm
	return force


func _report_impacts(state: PhysicsDirectBodyState3D) -> void:
	super(state)
	_jolt *= 1.0 - minf(18.0 * state.step, 1.0)
	for i in state.get_contact_count():
		var strength := state.get_contact_impulse(i).length() / mass
		var upward := absf(state.get_contact_local_normal(i).y)
		_jolt += strength * lerpf(1.0, THROW_AT / THROW_LANDING, smoothstep(0.5, 0.9, upward))
		var other := state.get_contact_collider_object(i) as Car
		if other and strength > 0.0 and driver == null and engine_on:
			_met(other, state.get_contact_local_normal(i), other.linear_velocity)


## A vehicle has touched one that the computer rides. Whoever came at it answers for that; whoever it ran into does not.
func _met(other: Car, normal: Vector3, way: Vector3) -> void:
	_closing = maxf(_closing, absf((way - _before).dot(normal)))
	if way.dot(global_position - other.global_position) > 1.5 * global_position.distance_to(other.global_position):
		_culprit = other.answerable()


## Sees when she cannot stay on, and when it cannot stay up.
func _watch_over(state: PhysicsDirectBodyState3D, ground: Vector3, dt: float) -> void:
	if _jolt < 0.5:
		_before = state.linear_velocity
	if _jolt < 0.02:
		_closing = 0.0
		_culprit = null
	if fallen:
		return
	var up := state.transform.basis.y
	_toppled = _toppled + dt if up.y < 0.3 else 0.0
	var crooked := _airborne > 0.25 and ground != Vector3.ZERO and up.angle_to(ground.normalized()) > LAND_CROOKED
	if driver == null and engine_on:
		if _jolt > (KNOCKED_AT if _closing > 0.0 else THROW_AT) or crooked or _toppled > 0.25 or damage.burning:
			var lost := (_before - state.linear_velocity).length()
			_fall()
			engine_on = false  # or it would get up again by itself
			_shed.call_deferred(_before, maxf(lost, _closing), _closing > 0.0, _culprit)
	elif driver == null:
		_alone = _alone + dt if absf(speed) > RIDERLESS else 0.0
		if _jolt > TIP_AT or _alone > 0.35 or _toppled > 0.2:
			_fall()
	else:
		_alone = 0.0
		if _jolt > THROW_AT or crooked or _toppled > 0.25:
			_fall()
			_throw_off.call_deferred(_before, (_before - state.linear_velocity).length())
	_airborne = _airborne + dt if grounded_wheels == 0 else 0.0


func _fall() -> void:
	fallen = true
	_side = 1.0 if lean > 0.05 else -1.0
	physics_material_override.friction = 0.62


## Somebody whom the computer had riding comes off. Population makes a person of them again.
func _shed(way: Vector3, lost: float, struck: bool, by: Node3D) -> void:
	var rider := Occupant.remove(self)
	if rider == null:
		return
	var info := DamageInfo.make(maxf(lost - HURT_FROM, 0.0) * HURT, &"fall", global_position, Vector3.UP)
	if struck:  # as hard as for somebody on foot
		info = DamageInfo.make(lost * lost * VehicleDamage.STRUCK, &"vehicle", global_position, way.normalized(), by if is_instance_valid(by) else null)
	Events.rider_thrown.emit(self, rider, way, info)
	if rider.get_parent() == null:
		rider.free()


## A shot has met the rider whom the computer had in the saddle.
func shoot_off(info: DamageInfo) -> void:
	var rider := Occupant.remove(self)
	if rider == null:
		return
	if not fallen:
		_fall()
	engine_on = false  # or it would get up again by itself
	Events.rider_thrown.emit(self, rider, linear_velocity, info)
	if rider.get_parent() == null:
		rider.free()


## She goes on the way she was going. Also when she lets go herself, from too fast to step off.
func throw_rider() -> void:
	if driver == null:
		return
	_fall()
	_throw_off(linear_velocity, linear_velocity.length() * 0.45)


func _throw_off(way: Vector3, lost: float) -> void:
	if not is_instance_valid(driver) or not driver.has_method("thrown_off"):
		return
	driver.thrown_off(way, maxf(lost - HURT_FROM, 0.0) * HURT)


## Lifted by whoever gets on: from wherever it lies to standing on its wheels. Moved by hand, not by forces, so nothing near it is flung about.
func _stand_up(state: PhysicsDirectBodyState3D, dt: float) -> void:
	if _rise < 0.0:
		_rise = 0.0
		_rise_from = state.transform
		_rise_to = _upright(state.transform, state.get_space_state())
		physics_material_override.friction = 0.35
	_rise = minf(_rise + dt / RISING, 1.0)
	var share := smoothstep(0.0, 1.0, _rise)
	state.transform = Transform3D(Basis(_rise_from.basis.get_rotation_quaternion().slerp(_rise_to.basis.get_rotation_quaternion(), share)), _rise_from.origin.lerp(_rise_to.origin, share))
	state.linear_velocity = Vector3.ZERO
	state.angular_velocity = Vector3.ZERO
	speed = 0.0
	foot_down = 1.0
	lean = atan2(-state.transform.basis.x.y, state.transform.basis.y.y)
	if _rise >= 1.0:
		_rise = -1.0
		fallen = false
		_jolt = 0.0
		_toppled = 0.0
		_airborne = 0.0
		_bar = 0.0
		_loads = [0.0, 0.0]


## Where it would stand: over the place its middle lies at, on the slope of the ground there.
func _upright(from: Transform3D, space: PhysicsDirectSpaceState3D) -> Transform3D:
	var middle := from * center_of_mass
	_ray.from = middle + Vector3.UP * 0.6
	_ray.to = middle + Vector3.DOWN * 3.0
	var hit := space.intersect_ray(_ray)
	var up: Vector3 = hit.normal if not hit.is_empty() and hit.normal.y > 0.7 else Vector3.UP
	var foot: Vector3 = hit.position if not hit.is_empty() else middle + Vector3.DOWN * 0.4
	var ahead := -from.basis.z.slide(up)
	if ahead.length() < 0.1:
		ahead = from.basis.y.slide(up)
	return Transform3D(Basis.looking_at(ahead.normalized(), up), foot + up * 0.02)


## Where another one of its kind would stand in its place, whether it lies there or not.
func set_up() -> Transform3D:
	return _upright(global_transform, get_world_3d().direct_space_state) if fallen else transform


func _process(delta: float) -> void:
	if can_sleep != _is_parked():  # streets have many of them, and one on its stand has nothing to work out
		can_sleep = _is_parked()
		if not can_sleep:
			sleeping = false
	var spec_ := bike()
	var turn := Basis(_axis, -steer_angle)
	for axle in 2:
		var i := axle * 2
		var hub := model.wheels[axle]
		var rest := spec.wheel_positions[i]
		var drop := travel - clampf(_compression[i], 0.0, travel) if not fallen or _rise >= 0.0 else travel * 0.6
		var rise := _mounts[i].y - drop - rest.y
		if axle == 0:  # along the fork, and round with it
			var at := rest + _axis * rise / _axis.y
			hub.transform = Transform3D(turn, spec_.steering_head + turn * (at - spec_.steering_head))
		else:
			hub.position = rest + Vector3.UP * rise
		model.spinners[axle].rotate_x(-_spin[i] * delta)
	if _fork:
		_fork.transform = Transform3D(turn, spec_.steering_head)
	if _fork_low:
		_fork_low.transform = model.wheels[0].transform
	if _swing:
		var arm := model.wheels[1].position - spec_.swing
		_swing.rotation.x = _rear_reach - Vector2(arm.z, arm.y).angle()
	_folded = move_toward(_folded, 0.0 if _is_parked() and not fallen else 1.0, delta * 3.0)
	if _stand:
		_stand.rotation.x = -smoothstep(0.0, 1.0, _folded) * deg_to_rad(84.0)


## Where the fork has turned something that is fixed to it, in the bike's own space.
func on_fork(at: Vector3) -> Vector3:
	return bike().steering_head + Basis(_axis, -steer_angle) * (at - bike().steering_head)


## While it is being picked up, she already stands where she will sit, with a leg on each side of it.
func seat_transform() -> Transform3D:
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(spec.recline))
	return (_rise_to if _rise >= 0.0 else global_transform) * Transform3D(tilt, spec.seat - tilt * CLIP_HIPS)


func exit_position() -> Vector3:
	return global_position + Basis(Vector3.UP, global_rotation.y) * Vector3(-body_size.x * 0.5 - 0.6, 0.3, 0.1)


## Each wheel leaves one mark and one cloud, though it counts twice.
func wheel_slide(i: int) -> float:
	return _slide[i] if i % 2 == 0 else 0.0
