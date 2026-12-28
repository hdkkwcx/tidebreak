class_name Aeroplane
extends Aircraft
## Flies on its wings, so it has to keep moving. The pilot sets the engine with a lever that stays where it is put, asks for a climb and
## a bend, and the machine finds the attitude for it: with hands off it flies straight and level, and without engine it glides by itself.
## Only somebody who keeps pulling while it gets too slow can stall it, and letting go brings it back.
## `lean` moves the lever, `rise` is the climb, `steer` the bank (on the ground the nose wheel), `slip` the rudder.

const GRAVITY := 9.8
const HARD := 17.0  ## Metres per second lost at once that tear it apart on the spot.
const LEVER := 0.65  ## Of its way in a second.
const BRAKES := 4.2  ## Metres per second squared.
const LOCK := 34.0  ## Degrees of the nose wheel at walking pace.
const CRITICAL := 14.0  ## Degrees between wing and air at which the flow breaks off.
const ZERO_LIFT := -2.0
const INDUCED := 0.153  ## Drag of the lift itself, as a share of the weight at stalling speed.
const FADES := 0.6  ## Share of its pull that the propeller has lost at top speed.
const MUSH := 15.0  ## Metres per second at which it comes down stalled.
const EASY := 1.4  ## Times the stalling speed. Below it the nose goes down by itself, unless she pulls.

var power := 0.0  ## The lever, 0 to 1.
var stalled := false
var near_stall := 0.0  ## 0 to 1. From about a half the horn sounds.
var attack := 0.0  ## Degrees between the wing and the air.

var ramp := 0.0  ## Of one that has a hold: how far it is down, 0 to 1.

var _props: Array[MeshInstance3D] = []
var _discs: Array[MeshInstance3D] = []
var _angle := randf() * TAU
var _bank := 0.0
var _falls_to := 1.0
var _homeward := 0.0  # bank that brings it back from the edge of the world
var _was := Vector3.ZERO  # its velocity a tick ago
var _gust := randf() * 100.0


func _ready() -> void:
	super()
	for id: StringName in [&"PropL", &"PropR"]:
		var prop: MeshInstance3D = model.extras.get(id)
		if prop == null:
			continue
		prop.visibility_range_end = 900.0
		var box := prop.get_aabb()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * maxf(box.size.x, box.size.y) * 1.02
		var disc := MeshInstance3D.new()
		disc.mesh = plane
		disc.material_override = Helicopter.disc_look(5 if flight().rotor_radius > 6.5 else 2)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.position = prop.position
		disc.rotation.x = PI * 0.5
		disc.visible = false
		add_child(disc)
		_props.append(prop)
		_discs.append(disc)


## The slowest it flies, in metres per second, as it leans now.
func slowest() -> float:
	return flight().stall / sqrt(clampf(global_basis.y.y, 0.4, 1.0))


func let_go() -> void:
	super()
	power = 0.0


func is_airborne() -> bool:
	return grounded_wheels == 0 and clearance > 1.0


func _wheel_way(i: int, xf: Transform3D) -> Vector3:
	var ahead := -xf.basis.z
	if i > FRONT_RIGHT:
		return ahead
	# No tighter than its wheels hold: at speed a small angle turns it as hard as a large one does when taxiing.
	var most := minf(deg_to_rad(LOCK), atan(wheelbase() * 2.4 / maxf(speed * speed, 1.0)))
	return ahead.rotated(xf.basis.y, -steer * most)


func _freewheels() -> float:
	return 1.0 if is_powered() and (power > 0.02 or absf(speed) > 0.6) else 0.0


## How much of its weight the wing carries at stalling speed, by the angle at which it meets the air.
static func carries(angle: float) -> float:
	if angle > CRITICAL:
		return maxf(1.0 - (angle - CRITICAL) * 0.06, 0.4)
	return maxf((angle - ZERO_LIFT) / (CRITICAL - ZERO_LIFT), -0.6)


## The drag of the airframe is whatever leaves it at its top speed with the lever right forward.
func _skin() -> float:
	var kind := flight()
	return (kind.pull * (1.0 - FADES) - INDUCED * GRAVITY * pow(kind.stall / kind.top_speed, 2.0)) / (kind.top_speed * kind.top_speed)


func _fly(state: PhysicsDirectBodyState3D, dt: float) -> void:
	var kind := flight()
	var xf := state.transform
	var nose := -xf.basis.z
	var side := xf.basis.x
	var velocity := state.linear_velocity
	var spin := state.angular_velocity
	var air := maxf(velocity.dot(nose), 0.0)
	var hold := pow(air / kind.stall, 2.0)
	var level := velocity.y
	var rolls_on := grounded_wheels >= 2
	var health_left := health / spec.health
	if is_powered():
		power = clampf(power + lean * LEVER * (1.0 if lean > 0.0 else 1.5) * dt, 0.0, 1.0)
	attack = rad_to_deg(atan2(-velocity.dot(xf.basis.y), air)) if air > 4.0 else 0.0

	# What pulls and what holds back.
	var works := smoothstep(0.6, 1.0, spool) * (0.0 if damage.burning else 0.6 if health_left < 0.35 else 1.0)
	var force := nose * power * works * kind.pull * maxf(1.0 - FADES * air / kind.top_speed, 0.0)
	var carried := carries(attack) * (0.6 if stalled else 1.0)
	if velocity.length() > 1.0:
		var way := velocity.normalized()
		var lift := clampf(GRAVITY * hold * carried, -1.5 * GRAVITY, 3.4 * GRAVITY)
		force += side.cross(way).normalized() * lift
		var drag := _skin() * velocity.length_squared() + INDUCED * GRAVITY * hold * carried * carried
		if absf(attack) > CRITICAL:
			drag += GRAVITY * minf(hold, 2.0) * 0.25
		force -= way * minf(drag, 30.0)
		force -= side * velocity.dot(side) * 1.4 * minf(hold, 1.0)
	if stalled:  # it falls flat, like a leaf rather than a stone
		var falls := velocity.dot(xf.basis.y)
		force -= xf.basis.y * clampf(falls * absf(falls) / (MUSH * MUSH), -2.5, 2.5) * GRAVITY
	if rolls_on:
		var brakes := BRAKES if not is_powered() or power < 0.02 and (lean < -0.05 or absf(speed) < 3.0) else 0.16
		force -= nose * clampf(speed * 4.0, -brakes, brakes)
	state.apply_central_force(force * mass)

	_watch_flow(air, rolls_on)
	var authority := clampf(hold * 0.9, 0.0, 1.0)
	if authority < 0.02 and not rolls_on:
		return
	var turn := 0.0
	var pitch := 0.0
	var banked := asin(clampf(-side.y, -1.0, 1.0))
	var climbs := atan2(level, Vector2(velocity.x, velocity.z).length())
	var slides := atan2(velocity.dot(side), maxf(air, 5.0))
	var quick := kind.agility
	if rolls_on:
		_bank = 0.0
		turn = steer * 0.25 * minf(hold, 1.0) + slides
		if rise > 0.05 and air > kind.stall * 0.95:
			pitch = deg_to_rad(11.0) * rise * smoothstep(0.95, 1.05, air / kind.stall)
		if pitch <= 0.0:  # its wheels say how it stands
			state.apply_torque(state.inverse_inertia_tensor.inverse() * (-Vector3.UP * (spin.y + turn) * 2.0 * authority - side * spin.dot(side) * 1.5))
			return
		quick = maxf(quick, 0.8) * 1.6
	elif stalled:  # one wing drops, and the nose after it
		_bank = lerpf(_bank, deg_to_rad(24.0) * _falls_to * (1.0 if rise > 0.3 else 0.3) + steer * 0.2, 1.0 - exp(-1.5 * dt))
		pitch = deg_to_rad(-10.0 if rise > 0.3 else -30.0)
		authority = maxf(authority * 0.7, 0.35)
		turn = GRAVITY * tan(banked) / maxf(air, kind.stall) * 0.5
	else:
		var lean_most := deg_to_rad(maxf(kind.lean_limit * smoothstep(1.0, 1.35, air / kind.stall), 12.0) * lerpf(0.25, 1.0, smoothstep(1.0, 16.0, clearance)))
		var wish := _homeward if _homeward != 0.0 else steer
		_gust += dt
		var gust := sin(_gust * 1.7) * sin(_gust * 0.6) * (0.012 + 0.05 * Weather.wetness)
		_bank = move_toward(_bank, wish * lean_most + gust, deg_to_rad(70.0) * kind.agility * dt)
		var load := (1.0 + clampf(1.3 * (_wanted_climb(air, xf.origin.y) - level) / GRAVITY, -0.7, 0.8)) / maxf(cos(banked), 0.5)
		var needs := load * (CRITICAL - ZERO_LIFT) / maxf(hold, 0.1) + ZERO_LIFT
		pitch = clampf(climbs + deg_to_rad(clampf(needs, -8.0, CRITICAL + 6.0 if rise > 0.05 else CRITICAL - 2.5)) * cos(banked), -0.6, 0.5)
		turn = GRAVITY * tan(clampf(banked, -1.2, 1.2)) / maxf(air, kind.stall * 0.6) + slip * 0.22 + slides * 1.5
	var aim := Basis(Vector3.UP, atan2(-nose.x, -nose.z)) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, -_bank)
	var off := (aim * xf.basis.orthonormalized().inverse()).get_rotation_quaternion()
	if off.w < 0.0:
		off = -off
	var twist := Vector3(off.x, off.y, off.z) * 2.0 * 10.0 * quick - (spin + Vector3.UP * turn) * 5.0 * quick
	if health_left < 0.2 and not rolls_on:
		twist += side * sin(_gust * 5.0) * 0.8
	state.apply_torque(state.inverse_inertia_tensor.inverse() * twist * authority)


## Metres per second up that suit the hands and the speed there is.
func _wanted_climb(air: float, high: float) -> float:
	var kind := flight()
	var share := air / kind.stall
	var pace := rise * kind.climb * smoothstep(1.08, 1.5, share) if rise > 0.0 else rise * kind.sink
	if rise < 0.05:  # slow: rather down than out of the air
		pace = minf(pace, (share - EASY) * kind.stall)
	pace = minf(pace, (kind.ceiling - high) * 0.4)
	# Close to the ground it rounds out by itself. Pressed down, it still lands firmly.
	if clearance < 14.0 and not over_water:
		pace = maxf(pace, -(1.5 if rise < -0.5 else 0.7) - maxf(clearance - 0.4, 0.0) * 0.5)
	return pace


func _watch_flow(air: float, rolls_on: bool) -> void:
	var kind := flight()
	if rolls_on or clearance < 1.0:
		stalled = false
		near_stall = 0.0
		return
	if stalled:
		near_stall = 1.0
		if air > kind.stall * 1.18 and attack < 11.0 and rise < 0.5:
			stalled = false
		return
	near_stall = smoothstep(9.0, 13.0, attack) * smoothstep(3.0, 10.0, air) if rise > 0.05 or attack > 12.5 else 0.0
	if attack > CRITICAL + 0.6 or air < kind.stall * 0.6:
		stalled = true
		_falls_to = 1.0 if randf() < 0.5 else -1.0


## Beyond the last island the wind turns it round: to hold it up, as it does a helicopter, would drop it into the sea.
func _keep_in(state: PhysicsDirectBodyState3D) -> void:
	var at := state.transform.origin
	var back := Sea.adrift(at.x, at.z, EDGE)
	if back.length() <= 0.0 or back.length() < 60.0 and _homeward == 0.0:
		_homeward = 0.0
		return
	var nose := -state.transform.basis.z
	var off := Vector2(nose.x, nose.z).angle_to(Vector2(back.x, back.z))
	if _homeward == 0.0 and driver and driver.is_in_group("player"):
		Events.message.emit("The wind out here turns you round. There is nothing further on but sea.", 3.5)
	_homeward = clampf(off * 1.4, -1.0, 1.0)
	if _homeward == 0.0:
		_homeward = 0.001


func _report_impacts(state: PhysicsDirectBodyState3D) -> void:
	var lost := (state.linear_velocity - _was).length()
	_was = state.linear_velocity
	if lost > HARD and state.get_contact_count() > 0 and not wrecked:
		damage.explode.call_deferred()
		return
	super(state)


## It blows backwards, not down.
func _blow() -> void:
	pass


func _process(delta: float) -> void:
	super(delta)
	var turns := spool * lerpf(0.35, 1.0, power)
	_angle = wrapf(_angle + turns * 17.0 * TAU * delta, 0.0, TAU)
	var blur := smoothstep(0.12, 0.3, turns)
	for i in _props.size():
		_props[i].rotation.z = _angle
		_props[i].visible = blur < 0.98
		_discs[i].visible = blur > 0.02 and not wrecked
		var look := _discs[i].material_override as ShaderMaterial
		look.set_shader_parameter(&"blur", blur)
		look.set_shader_parameter(&"turn", _angle if blur < 0.98 else fmod(Time.get_ticks_msec() * 0.0034, TAU))
	var gear: MeshInstance3D = model.extras.get(&"Gear")
	if gear:
		gear.visible = clearance < 60.0 or grounded_wheels > 0
	var hatch: MeshInstance3D = model.extras.get(&"Ramp")
	if hatch:
		ramp = move_toward(ramp, 0.0, delta * 0.2 if is_powered() else 0.0)
		hatch.rotation.x = ramp * CargoPlane.RAMP_DOWN
