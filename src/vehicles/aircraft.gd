class_name Aircraft
extends Car
## Whatever flies. It is a Car to everyone who boards, damages, paints or keeps it; how it stays up is left to the subclass, in `_fly()`.
## A pilot (player or AI) writes `lean`, `slip`, `rise` and `steer`, all -1 to 1; `searchlight` and `look_at_point` aim its lamp.

const SKID_GRIP := 0.75
const FEEL_FROM := 0.7  # metres over its feet where they start to feel for the ground, so that a firm landing never leaves them under it
const FEEL_DOWN := 400.0  # metres it looks for the ground
const JUMP_FROM := 3.5  # metres up, from here on leaving is a fall
const EDGE := 2300.0  # how far round Port Maren it may go; the other islands bring their own waters

var lean := 0.0  ## Forward is 1.
var slip := 0.0  ## To the right is 1.
var rise := 0.0
var spool := 0.0  ## Of the engine and rotor, 0 at rest to 1.
var clearance := 0.0  ## Metres of air under its wheels or skids.
var ground := Vector3.ZERO  ## What lies below it.
var over_water := false
var searchlight := false
var look_at_point := Vector3.INF  ## Where the searchlight points. Straight ahead and down without one.
var flown := false  ## Has been in the air since it was put here.
var fittings: Dictionary[StringName, StringName] = {}  ## Slot -> what is fitted there. Kept with it in the hangar.
var arms: CraftArms  ## Null on all but the one she had fitted out.
var guns := false  ## The trigger of its gun.
var launches := false  ## Set for one rocket. CraftArms clears it.

var _feel := 0
var _lamp: SpotLight3D
var _wash: GPUParticles3D
var _down := PhysicsRayQueryParameters3D.new()


## Where somebody is for all that lives on the ground: under the machine they fly, else where they stand.
static func below(who: Node3D) -> Vector3:
	var craft: Variant = who.get("car")
	if not craft is Aircraft:
		return who.global_position
	var under := (craft as Aircraft).ground
	var here := (craft as Aircraft).global_position
	return under if Vector2(under.x - here.x, under.z - here.z).length() < 60.0 else here  # it has not looked down yet


## The right class for a spec.
static func make(kind: AircraftSpec) -> Aircraft:
	match kind.lift:
		&"rotor":
			return Helicopter.new()
		&"wing":
			return Aeroplane.new()
	push_error("Nothing flies on " + kind.lift)
	return Helicopter.new()


## Paint and fittings as they were written down.
func fit(kept: Dictionary) -> void:
	paint = kept.paint
	fittings.assign(kept.get("fittings", {}))
	if is_node_ready():
		_show_fittings()
	if arms:
		arms.load_up(kept.get("rounds", 0), kept.get("rockets", 0))


func _show_fittings() -> void:
	model.put(&"band", Livery.band(Livery.of(fittings)))
	dress(model, flight(), fittings)
	var armed := CraftArms.on(fittings) and CraftArms.fits(spec)
	if armed and arms == null:
		arms = CraftArms.new()
		add_child(arms)
	elif arms and not armed:
		arms.queue_free()
		arms = null


## Hangs on a model what is fitted, for a machine that flies as well as for one that is only looked at.
static func dress(model_: VehicleModel, kind: AircraftSpec, with: Dictionary) -> void:
	CraftArms.dress(model_, kind, CraftArms.on(with) and CraftArms.fits(kind))


func flight() -> AircraftSpec:
	return spec as AircraftSpec


func _ready() -> void:
	super()
	add_to_group("aircraft")
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	tyres.queue_free()
	if not fittings.is_empty():
		_show_fittings()
	_down.collision_mask = 1
	_down.exclude = [get_rid()]


## How long a pilot has to wait before it lifts.
func is_ready() -> bool:
	return spool > 0.86


func is_airborne() -> bool:
	return grounded_wheels == 0 and clearance > 0.6


## Reads the player's hands. Called once a tick by Player.
func read_controls() -> void:
	lean = Input.get_axis("move_back", "move_forward")
	steer = Input.get_axis("move_left", "move_right")
	slip = Input.get_axis("fly_left", "fly_right")
	rise = Input.get_axis("fly_sink", "fly_rise")
	throttle = 0.0
	brake = 0.0
	handbrake = false
	if arms:
		guns = Input.is_action_pressed("craft_gun")
		launches = launches or Input.is_action_just_pressed("craft_rocket")


func let_go() -> void:
	guns = false
	launches = false
	lean = 0.0
	slip = 0.0
	rise = 0.0
	steer = 0.0


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	speed = state.linear_velocity.dot(-state.transform.basis.z)
	_feel -= 1
	if _feel <= 0:
		_feel = 6
		_look_down(state)
	_spool(dt)
	_stand(state, dt)
	_fly(state, dt)
	_keep_in(state)
	_float(state, dt)
	_report_impacts(state)


## Lift, drag and steering. For the subclass.
func _fly(_state: PhysicsDirectBodyState3D, _dt: float) -> void:
	pass


## Its engine turns while somebody flies it and it is whole.
func is_powered() -> bool:
	return (driver != null or engine_on) and not wrecked and flooded < 2.0


func _spool(dt: float) -> void:
	var on := is_powered()
	spool = move_toward(spool, 1.0 if on else 0.0, dt / (flight().spool_time if on else 9.0 if not wrecked else 1.5))
	rpm = lerpf(0.0, redline_rpm, spool)


func _look_down(state: PhysicsDirectBodyState3D) -> void:
	var from := state.transform * Vector3(0, 0.5, 0)
	var level := Sea.level(from.x, from.z)
	_down.from = from
	_down.to = from + Vector3.DOWN * FEEL_DOWN
	var hit := state.get_space_state().intersect_ray(_down)
	over_water = hit.is_empty() or hit.position.y < level
	ground = Vector3(from.x, level, from.z) if over_water else hit.position
	clearance = maxf(from.y - 0.5 - ground.y, 0.0)
	flown = flown or clearance > 3.0


## Skids or wheels: a spring under each point it stands on, and the grip of what touches the ground.
func _stand(state: PhysicsDirectBodyState3D, dt: float) -> void:
	grounded_wheels = 0
	var xf := state.transform
	var space := state.get_space_state()
	for i in 4:
		var from := xf * _mounts[i]
		_ray.from = from + xf.basis.y * FEEL_FROM
		_ray.to = from - xf.basis.y * travel
		_compression[i] = 0.0
		if clearance > 6.0:
			continue
		var hit := space.intersect_ray(_ray)
		if hit.is_empty():
			continue
		grounded_wheels += 1
		_compression[i] = travel + FEEL_FROM - _ray.from.distance_to(hit.position)
		_contacts[i] = hit.position
		var normal: Vector3 = hit.normal
		var arm: Vector3 = hit.position - xf.origin
		var velocity := state.get_velocity_at_local_position(arm)
		var load := _compression[i] * spring * _axle_spring[i >> 1] - velocity.dot(normal) * damper
		load += maxf(_compression[i] - travel * 0.8, 0.0) * spring * 6.0
		load = clampf(load, 0.0, mass * 9.8 * 1.8)
		state.apply_force(normal * load, arm)
		var along := velocity.slide(normal)
		var hold := mass * 0.25 / dt * 0.3
		var push := -along * hold
		if flight().rolls:  # wheels only hold sideways until the brakes are on
			var ahead := _wheel_way(i, xf).slide(normal).normalized()
			push -= ahead * push.dot(ahead) * _freewheels()
		state.apply_force(push.limit_length(load * SKID_GRIP), arm)


## Where wheel `i` rolls to.
func _wheel_way(_i: int, xf: Transform3D) -> Vector3:
	return -xf.basis.z


## How freely its wheels turn, 0 with the brakes on to 1.
func _freewheels() -> float:
	return 0.0 if driver == null else 1.0 if absf(lean) > 0.05 else 0.7


## Beyond the last island a head wind brings it back, as the current does a boat.
func _keep_in(state: PhysicsDirectBodyState3D) -> void:
	var back := Sea.adrift(state.transform.origin.x, state.transform.origin.z, EDGE)
	var out := back.length()
	if out <= 0.0:
		return
	state.apply_central_force(back.normalized() * mass * minf(out * 0.05, 14.0))
	if driver and driver.is_in_group("player") and out < 2.0:
		Events.message.emit("The wind out here is against you. There is nothing further on but sea.", 3.5)


func _process(delta: float) -> void:
	if model.steering:
		var column := Basis(Vector3.RIGHT, deg_to_rad(spec.column))
		model.steering.basis = column * Basis(Vector3.BACK, clampf(-steer_angle * 1.1, -0.6, 0.6)) * column.inverse()
	steer_angle = move_toward(steer_angle, clampf(steer + slip * 0.6, -1.0, 1.0) * 0.5, 2.0 * delta)
	_point_lamp(delta)
	_blow()


func _point_lamp(delta: float) -> void:
	var on := searchlight and is_powered() and flight().points.has(&"searchlight")
	if not on:
		if _lamp:
			_lamp.visible = false
		return
	if _lamp == null:
		_lamp = SpotLight3D.new()
		_lamp.light_color = Color(0.93, 0.96, 1.0)
		_lamp.spot_range = 170.0
		_lamp.spot_angle = 9.0
		_lamp.spot_attenuation = 0.6
		_lamp.light_energy = 46.0
		_lamp.light_volumetric_fog_energy = 2.5
		_lamp.shadow_enabled = true
		_lamp.position = flight().point(&"searchlight")
		add_child(_lamp)
	_lamp.visible = true
	var from := _lamp.global_position
	var aim := (look_at_point - from) if look_at_point.is_finite() else global_basis * Vector3(0, -0.45, -1)
	aim = aim.normalized()
	if absf(aim.y) < 0.995:
		var wanted := Basis.looking_at(aim)
		_lamp.global_basis = Basis(_lamp.global_basis.orthonormalized().get_rotation_quaternion().slerp(wanted.get_rotation_quaternion(), 1.0 - exp(-5.0 * delta)))


## Dust off the ground, or spray off the sea, while it hangs low.
func _blow() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var hard := smoothstep(0.55, 1.0, spool) * (1.0 - smoothstep(4.0, 16.0, clearance))
	if hard < 0.03:
		if _wash:
			_wash.emitting = false
		return
	if _wash and _wash.get_meta("wet") != over_water:
		_wash.queue_free()
		_wash = null
	if _wash == null:
		_wash = VehicleFx.downwash(flight().rotor_radius, over_water)
		_wash.set_meta("wet", over_water)
		_wash.top_level = true
		add_child(_wash)
	_wash.global_transform = Transform3D(Basis.IDENTITY, ground + Vector3.UP * 0.15)
	_wash.emitting = true
	_wash.amount_ratio = clampf(hard, 0.05, 1.0)


func wheel_slide(_i: int) -> float:
	return 0.0


## Beside the pilot's door rather than the middle of the airframe.
func exit_position() -> Vector3:
	return global_transform * Vector3(-body_size.x * 0.5 - 0.75, 0.3, spec.seat.z)
