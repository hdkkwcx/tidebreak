class_name Car
extends RigidBody3D
## Raycast-suspension car. Local forward is -Z.
## A driver (player or AI) writes throttle, brake, steer and handbrake; everything else is simulated.
## Set `spec` before adding it to the tree: `var car := Car.create(&"pickup")`.

signal impact(strength: float, position: Vector3)  ## `struck_wall` says what it was against.
signal damaged(health: float)
signal caught_fire
signal exploded

const AIR_DENSITY_HALF := 0.6
const FRONT_LEFT := 0
const FRONT_RIGHT := 1
const REAR_LEFT := 2
const REAR_RIGHT := 3
const LOOSE_SECONDS := 0.6  ## After the handbrake, until the rear tyres hold as usual again.
const DRIFT_SECONDS := 3.5  ## The same for a driver who keeps a drift going.
const DRIVE_LEAST := 0.35  ## Share of a rear tyre's grip the engine may always use, however hard the car corners.
const RAM_LEAST := 4.0  ## Metres per second at which a ramming vehicle begins to throw others out of its way. Slower, it pushes them.
const RAM_APART := 0.8  ## Seconds until the two can touch again.
const LEAN_FREE := deg_to_rad(3.5)  ## A `steady` vehicle leans this far before it is pulled back.
const LEAN_PULL := 12.0  ## Turning back, in radians per second squared for each radian beyond that.
const LEAN_DAMP := 4.0  ## Share of its rolling and pitching taken away each second meanwhile.
const BASE_SHARE := 0.61  ## Wheelbase that the computer's drivers reckon with, as a share of the length.
const LOCK_FADE := 0.055  ## How much less the front wheels turn for each metre per second, see `lock()`.
const ROLLING := 0.013  ## Rolling resistance, as a share of the load.
const DEFAULT_SPEC := preload("res://assets/vehicles/saloon.tres")

## Hour of the day, kept from Events so cars spawned at night start with their lamps on.
static var hour := 12.0
static var _shapes: Dictionary[StringName, Array] = {}

@export var spec: CarSpec = DEFAULT_SPEC: set = _use_spec
@export_group("Body")
@export var body_size := Vector3(1.84, 0.62, 4.45)
@export var paint := Color(0.09, 0.27, 0.29, 0.5): set = _set_paint
@export var town := &""  ## Whose lettering a patrol car wears: VehicleModel.TOWN, or nothing for Port Maren. Set it before adding the car.
@export var drag_area := 1.1
@export_group("Drivetrain")
@export var engine_power := 165000.0
@export var max_drive_force := 8200.0
@export var gear_ratios: Array[float] = [3.6, 2.2, 1.5, 1.12, 0.88]
@export var final_drive := 3.7
@export var idle_rpm := 850.0
@export var redline_rpm := 6800.0
@export var front_drive_share := 0.0
@export_group("Suspension")
@export var wheel_radius := 0.34
@export var travel := 0.32
@export var spring := 34000.0
@export var damper := 3600.0
@export var anti_roll := 9000.0
@export_group("Tyres")
@export var grip := 1.12
@export var rear_grip := 1.0
@export var rear_hold := 1.0
@export var brake_force := 15500.0
@export var max_steer := 0.62

var bite := 1.0  ## How much more the tyres give while braking, on brakes better than the works' own. See Tuning.
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var handbrake := false
var indicator := 0  ## -1 left, 1 right, 2 hazards.
var struck_wall := false  ## Whether the last impact was against something upright that does not move.
var engine_on := false  ## Set by traffic drivers, who are not in the driver slot.
var beacons := false  ## Roof lights, on vehicles that have them.
var boost := false  ## The rocket's switch, on vehicles that have one.
var burn := 0.0  ## How hard the rocket burns now, 0 to 1.

const CLIP_HIPS := Vector3(0.0, 0.54, 0.31)  ## Hip joint in the shared driving clip, facing -Z.

var driver: Node3D:
	set(next):
		driver = next
		if is_instance_valid(_pose):
			_pose.queue_free()
		_pose = DriverPose.seat_in(self, next) if next else null
var gear := 1
var rpm := 850.0
var speed := 0.0
var steer_angle := 0.0
var skid := 0.0
var slide := 0.0  ## Angle between where the car points and where it goes, in radians. Positive when it moves off to its right.
var loose := 0.0  ## 1 on the handbrake, back to 0 afterwards. Drivers who want a slide get one with it.
var drifting := false  ## Set by a driver who wants the slide to go on after the handbrake.
var grounded_wheels := 0
var health := 1000.0
var wrecked := false
var flooded := 0.0  ## Seconds spent in deep water; the engine dies after two.

var model := VehicleModel.new()
var lamps := VehicleLamps.new()
var damage := VehicleDamage.new()
var tyres := VehicleTyres.new()

var _mounts: Array[Vector3] = []
var _axle_spring: Array[float] = [1.0, 1.0]
var _compression: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _spin: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _slide: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _contacts: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _pose: DriverPose
var _reversing := false
var _shift := 0.0
var _ray := PhysicsRayQueryParameters3D.new()
var _thrown: Dictionary[RigidBody3D, float] = {}  # seconds until they can touch again
var _tram_hit: Node3D  # until the end of this tick
var _plough: PhysicsShapeQueryParameters3D


## A car of the given type, painted from its own range unless a colour is given.
static func create(type: StringName, colour := Color.TRANSPARENT) -> Car:
	var kind := CarSpec.named(type)
	var car: Car = Trawler.new() if type == &"trawler" else HarbourTug.new() if type == &"harbour_tug" else Boat.new() if kind.is_boat() else Aircraft.make(kind) if kind is AircraftSpec else Bike.new() if kind is BikeSpec \
		else Tractor.new() if kind.fifth_wheel != Vector3.ZERO else Trailer.new() if kind.kingpin != Vector3.ZERO else Lifter.new() if kind.lifts != &"" else Car.new()
	car.spec = kind
	if colour.a > 0.0:
		car.paint = colour
	return car


func _init() -> void:
	_use_spec(DEFAULT_SPEC)


func _use_spec(next: CarSpec) -> void:
	spec = next if next else DEFAULT_SPEC
	body_size = spec.body_size
	drag_area = spec.drag_area
	engine_power = spec.engine_power
	max_drive_force = spec.max_drive_force
	gear_ratios = spec.gear_ratios
	final_drive = spec.final_drive
	idle_rpm = spec.idle_rpm
	redline_rpm = spec.redline_rpm
	front_drive_share = spec.front_drive_share
	wheel_radius = spec.wheel_radius
	travel = spec.travel
	anti_roll = spec.anti_roll
	grip = spec.grip
	rear_grip = spec.rear_grip
	rear_hold = spec.rear_hold
	brake_force = spec.brake_force
	max_steer = spec.max_steer
	mass = spec.mass
	health = spec.health
	rpm = idle_rpm
	var corner := mass * 0.25
	var omega := TAU * spec.ride_frequency
	spring = corner * omega * omega
	damper = 2.0 * spec.damping * corner * omega
	if not spec.paints.is_empty():
		paint = spec.paints.pick_random()


func _set_paint(colour: Color) -> void:
	paint = colour
	if is_node_ready():
		model.put(&"paint", paint)


func _ready() -> void:
	_join_groups()
	collision_layer = 1 << 2
	collision_mask = 0b1101  # not people: they count as immovable and would stop a car dead
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = spec.centre_of_mass
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE  # air and rolling resistance are modelled below
	linear_damp = 0.0
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	can_sleep = false
	var surface := PhysicsMaterial.new()
	surface.friction = 0.35
	surface.bounce = 0.08
	physics_material_override = surface
	_ray.collision_mask = 1
	_ray.exclude = [get_rid()]
	_mount_wheels()
	model.build(spec.model, spec.wheel_positions, town)
	model.put(&"paint", paint)
	add_child(model)
	_add_shapes()
	lamps.car = self
	add_child(lamps)
	damage.car = self
	add_child(damage)
	tyres.car = self
	add_child(tyres)
	if spec.thrust > 0.0:
		var rocket := RocketMotor.new()
		rocket.name = "RocketMotor"
		rocket.car = self
		add_child(rocket)


## "vehicles" are all that can stand in the way, trailers too. "cars" are those one can get into.
func _join_groups() -> void:
	add_to_group("vehicles")
	add_to_group("cars")


## Whoever answers for what it runs into.
func answerable() -> Node3D:
	return driver


## Share of its weight that a careful driver asks of the tyres in a bend.
func cornering() -> float:
	return grip


## Metres from its nose to the end of whatever it pulls.
func whole_length() -> float:
	return body_size.z


## Springs match the weight on each axle, and mounts sit so that a parked car rests at its drawn height.
func _mount_wheels() -> void:
	var front := spec.wheel_positions[FRONT_LEFT].z
	var rear := spec.wheel_positions[REAR_LEFT].z
	var on_rear := (center_of_mass.z - front) / (rear - front)
	_axle_spring = [2.0 * (1.0 - on_rear), 2.0 * on_rear]
	var sag := mass * 0.25 * 9.8 / spring
	for at in spec.wheel_positions:
		_mounts.append(at + Vector3.UP * (travel - sag))


func _add_shapes() -> void:
	if not _shapes.has(spec.id):
		var shapes: Array = []
		for points in model.hulls:
			var shape := ConvexPolygonShape3D.new()
			shape.points = points
			shapes.append(shape)
		_shapes[spec.id] = shapes
	for shape: Shape3D in _shapes[spec.id]:
		var collider := CollisionShape3D.new()
		collider.shape = shape
		add_child(collider)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform
	var forward := -xf.basis.z
	speed = state.linear_velocity.dot(forward)
	slide = atan2(state.linear_velocity.dot(xf.basis.x), speed) if speed > 4.0 else 0.0

	# Less steering lock at speed, with a finite steering rate.
	steer_angle = move_toward(steer_angle, _wheel_wanted(), 2.6 * dt)

	loose = 1.0 if handbrake else move_toward(loose, 0.0, dt / (DRIFT_SECONDS if drifting else LOOSE_SECONDS))

	var drive := _drive_force(dt)
	var braking := clampf(brake, 0.0, 1.0) * brake_force
	if _reversing:
		braking = 0.0

	var hits: Array[Dictionary] = []
	var space := state.get_space_state()
	var ray_length := travel + wheel_radius
	for i in 4:
		var from := xf * _mounts[i]
		_ray.from = from
		_ray.to = from - xf.basis.y * ray_length
		var hit := space.intersect_ray(_ray)
		_compression[i] = 0.0 if hit.is_empty() else ray_length - from.distance_to(hit.position)
		hits.append(hit)

	grounded_wheels = 0
	skid = 0.0
	for i in 4:
		_slide[i] = 0.0
		if hits[i].is_empty():
			_spin[i] *= 1.0 - 0.6 * dt
			continue
		grounded_wheels += 1
		var normal: Vector3 = hits[i].normal
		var offset: Vector3 = hits[i].position - xf.origin
		_contacts[i] = hits[i].position
		var velocity := state.get_velocity_at_local_position(offset)
		var other := i ^ 1
		var stiffness := spring * _axle_spring[i >> 1]
		var load := _compression[i] * stiffness - velocity.dot(xf.basis.y) * damper * _axle_spring[i >> 1]
		load += (_compression[i] - _compression[other]) * anti_roll
		# Rubber bump stop over the last stretch of travel.
		load += maxf(_compression[i] - travel * 0.85, 0.0) * stiffness * 5.0
		load = clampf(load, 0.0, mass * 9.8 * 1.6)
		state.apply_force(normal * load, offset)
		_apply_tyre(state, i, normal, offset, velocity, load, drive, braking)

	if handbrake and grounded_wheels >= 3 and state.linear_velocity.length() < 0.3 and xf.basis.y.y > 0.93:
		# The brakes only answer to movement: on a hill a waiting car would creep down, and into whatever stands there.
		state.apply_central_force(-state.total_gravity.slide(xf.basis.y) * mass)

	var v := state.linear_velocity
	state.apply_central_force(-v * v.length() * AIR_DENSITY_HALF * drag_area)
	if spec.downforce > 0.0 and grounded_wheels > 2:
		state.apply_central_force(-xf.basis.y * spec.downforce * speed * speed)
	if spec.thrust > 0.0:
		_fire_rocket(state, forward, dt)
	if spec.steady > 0.0 and not wrecked:
		_stay_upright(state, hits, dt)
	_float(state, dt)
	_report_impacts(state)


## Pushes through the centre of mass, so that it neither squats nor lifts its nose.
func _fire_rocket(state: PhysicsDirectBodyState3D, forward: Vector3, dt: float) -> void:
	var lit := boost and not wrecked and flooded < 1.0
	burn = move_toward(burn, 1.0 if lit else 0.0, dt * (6.0 if lit else 4.0))
	state.apply_central_force(forward * spec.thrust * burn * clampf((spec.thrust_until - speed) / 8.0, 0.0, 1.0))


## Weight cannot do this: against a wall or a bank, which do not give, a heavier truck tips over just the same.
func _stay_upright(state: PhysicsDirectBodyState3D, hits: Array[Dictionary], dt: float) -> void:
	var ground := Vector3.ZERO
	for hit in hits:
		if not hit.is_empty():
			ground += hit.normal
	var level := ground.normalized() if ground.length() > 0.5 else Vector3.UP  # level with a slope it stands on
	var up := state.transform.basis.y
	var beyond := minf(up.angle_to(level) - LEAN_FREE, 1.0)
	if beyond <= 0.0:
		return
	var axis := up.cross(level)
	if axis.length_squared() < 0.0001:  # flat on its roof every way is as good
		axis = state.transform.basis.z
	var rolling := state.angular_velocity.slide(up)
	state.angular_velocity += (axis.normalized() * beyond * LEAN_PULL - rolling * LEAN_DAMP) * spec.steady * dt


## How far the front wheels turn at this speed, in radians. A slide begun on the handbrake may be met with more.
func lock() -> float:
	var usual := max_steer / (1.0 + absf(speed) * LOCK_FADE)
	return minf(usual + absf(slide) * loose, max_steer) if steer * slide > 0.0 else usual


## Where the steering wheel has the front wheels go.
func _wheel_wanted() -> float:
	return clampf(steer, -1.0, 1.0) * lock()


## The key press, -1 to 1, with which a driver of the computer's gets this angle of the front wheels, reckoned for a wheelbase of `BASE_SHARE`.
func steer_for(angle: float) -> float:
	return clampf(angle * (1.0 + maxf(speed, 0.0) * LOCK_FADE) / max_steer, -1.0, 1.0)


func wheelbase() -> float:
	return spec.wheel_positions[REAR_LEFT].z - spec.wheel_positions[FRONT_LEFT].z


## Cars float for a moment, nose down, then fill and sink.
func _float(state: PhysicsDirectBodyState3D, dt: float) -> void:
	var sunk := 0.0
	var level := Sea.level(state.transform.origin.x, state.transform.origin.z)
	for i in 4:
		var at := state.transform * _mounts[i]
		var depth := clampf((0.35 + level - at.y) / 0.7, 0.0, 1.0)
		sunk += depth * 0.25
		var lift := mass * 9.8 * 0.25 * depth * (1.75 if i > FRONT_RIGHT else 1.5) * maxf(1.0 - flooded / 9.0, 0.0)
		state.apply_force(Vector3.UP * lift, at - state.transform.origin)
	if sunk <= 0.0:
		return
	flooded += dt * sunk
	state.linear_velocity *= 1.0 - minf(1.9 * sunk * dt, 0.5)
	state.angular_velocity *= 1.0 - minf(2.6 * sunk * dt, 0.5)


func _apply_tyre(state: PhysicsDirectBodyState3D, i: int, normal: Vector3, offset: Vector3,
		velocity: Vector3, load: float, drive: float, braking: float) -> void:
	var basis := state.transform.basis
	var is_front := i <= FRONT_RIGHT
	var heading := -basis.z
	var turned := spec.axles.x if is_front else spec.axles.y
	if turned != 0.0:
		heading = heading.rotated(basis.y, -steer_angle * turned)
	heading = heading.slide(normal).normalized()
	var side := heading.cross(normal)
	var v_long := velocity.dot(heading)
	var v_side := velocity.dot(side)
	var corner_mass := mass * 0.25
	var limit := load * grip * (1.0 if is_front else rear_grip) * Weather.grip()
	var hold := 1.0 if is_front else lerpf(rear_hold, 1.0, loose)  # sideways only: engine and brakes keep the plain limit

	# Lateral force peaks at a small slip angle, then falls off, which gives a catchable slide.
	var slip := atan2(v_side, absf(v_long) + 0.6)
	var side_force := -sin(1.45 * atan(9.5 * slip)) * limit * hold
	var stopping := absf(v_side) * corner_mass / state.step * 0.35
	side_force = clampf(side_force, -stopping, stopping)

	var share := front_drive_share if is_front else 1.0 - front_drive_share
	var long_force := drive * share * 0.5
	var spinning := absf(long_force) > limit * 1.02 and absf(v_long) < 14.0
	if not is_front:
		# The engine gets what the bend leaves over. Otherwise a held key spins every strong car out of a corner.
		var used := minf(absf(side_force) / maxf(limit * hold, 1.0), 1.0)
		var room := limit * lerpf(maxf(sqrt(1.0 - used * used), DRIVE_LEAST), 1.5, loose) + load * ROLLING
		long_force = clampf(long_force, -room, room)
	var brake_here := braking * (0.5 - 0.19 / bite if is_front else 0.19 / bite)  # what better brakes add goes to the front, or the tail steps out
	if handbrake and not is_front:
		brake_here = limit * 0.8
		side_force *= 0.48
	brake_here += load * (0.6 if wrecked else ROLLING)  # rolling resistance, or burst tyres dragging
	long_force -= signf(v_long) * minf(brake_here, absf(v_long) * corner_mass / state.step * 0.35)

	var total := Vector2(long_force, side_force / hold)
	var more := bite if braking > 0.0 and bite > 1.0 else 1.0  # lengthwise only: what holds it in a bend stays as it is
	total.x /= more
	if total.length() > limit:
		total = total.normalized() * limit
	total.x *= more
	total.y *= hold
	var locked := handbrake and not is_front
	if absf(v_side) > 2.2 or (locked and absf(v_long) > 3.0):
		_slide[i] = clampf(absf(v_side) / 7.0, 0.25, 1.0)
	elif spinning:
		_slide[i] = 0.45
	skid = maxf(skid, _slide[i])
	state.apply_force(heading * total.x + side * total.y, offset)
	_spin[i] = 0.0 if locked else (v_long + (signf(drive) * 9.0 if spinning else 0.0)) / wheel_radius


func _drive_force(dt: float) -> float:
	_reversing = brake > 0.0 and throttle <= 0.0 and speed < 0.6
	var wheel_rpm := absf(speed) / wheel_radius * 60.0 / TAU
	if wrecked or flooded > 2.0:
		rpm = move_toward(rpm, 0.0, 4000.0 * dt)
		return 0.0
	var strength := 1.0 - 0.45 * smoothstep(0.35, 0.0, health / spec.health)
	if _reversing:
		gear = 1
		rpm = clampf(wheel_rpm * gear_ratios[0] * final_drive, idle_rpm, redline_rpm)
		return -brake * max_drive_force * 0.5 * clampf(1.0 + speed / 11.0, 0.0, 1.0) * strength
	var target := wheel_rpm * gear_ratios[gear - 1] * final_drive
	_shift = maxf(_shift - dt, 0.0)
	if target > redline_rpm * 0.92 and gear < gear_ratios.size():
		gear += 1
		_shift = 0.18  # drive drops away while the clutch is in
	elif gear > 1 and wheel_rpm * gear_ratios[gear - 2] * final_drive < redline_rpm * 0.62:
		gear -= 1
	target = maxf(wheel_rpm * gear_ratios[gear - 1] * final_drive, idle_rpm + throttle * 1400.0)
	rpm = lerpf(rpm, minf(target, redline_rpm), 1.0 - exp(-14.0 * dt))
	if target > redline_rpm * 1.02:
		return 0.0
	return clampf(throttle, 0.0, 1.0) * minf(max_drive_force, engine_power / maxf(absf(speed), 1.0)) * strength * (0.2 if _shift > 0.0 else 1.0) * _eased()


## What tuning adds to the engine is for the straight. In a bend or a slide it pulls as the works built it, and holds the road as before.
func _eased() -> float:
	return lerpf(1.0, minf(spec.engine_power / engine_power, 1.0), maxf(loose, clampf(absf(steer) * 8.0, 0.0, 1.0)))


func _report_impacts(state: PhysicsDirectBodyState3D) -> void:
	if spec.rams:
		_ram(state)
	for i in state.get_contact_count():
		var strength := state.get_contact_impulse(i).length() / mass
		var other := state.get_contact_collider_object(i)
		if strength > 1.2:
			var at := state.get_contact_collider_position(i)
			struck_wall = other is StaticBody3D and absf(state.get_contact_local_normal(i).y) < 0.5  # not a kerb or a landing
			impact.emit(strength, at)
			damage.hit.call_deferred(strength, at, state.get_contact_local_normal(i), other)


## Feels just ahead of its nose and throws lighter vehicles aside before they touch. Left to the collision alone they
## roll under it, and it comes to rest on top of them.
func _ram(state: PhysicsDirectBodyState3D) -> void:
	for other: Variant in _thrown.keys():
		if not is_instance_valid(other):
			_thrown.erase(other)
			continue
		_thrown[other] -= state.step
		if _thrown[other] <= 0.0:
			var long: float = other.body_size.z if other is Car else 0.0  # a tram may be touched again at once: it is pushed along
			if long == 0.0 or other.global_position.distance_to(state.transform.origin) > (body_size.z + long) * 0.5 + 0.5:
				_thrown.erase(other)
				remove_collision_exception_with.call_deferred(other)
			else:
				_thrown[other] = 0.1
	if speed < RAM_LEAST or wrecked:
		return
	if _plough == null:
		_plough = PhysicsShapeQueryParameters3D.new()
		_plough.shape = BoxShape3D.new()
		_plough.collision_mask = 1 << 2
		_plough.exclude = [get_rid()]
	var ahead := 0.5 + speed * state.step * 4.0  # what is set now only counts a tick or two later
	(_plough.shape as BoxShape3D).size = Vector3(body_size.x + 0.1, body_size.y * 0.8, ahead)
	_plough.transform = state.transform * Transform3D(Basis.IDENTITY, Vector3(0, body_size.y * 0.5 + 0.1, -(body_size.z + ahead) * 0.5))
	for found in state.get_space_state().intersect_shape(_plough, 8):
		if found.collider is Tram or found.collider is TramWreck:
			_ram_tram(state, found.collider)
			continue
		var other := found.collider as Car
		if other == null or other.mass > mass * 0.6 or _thrown.has(other):
			continue
		var forward := -state.transform.basis.z
		var closing := (state.linear_velocity - other.linear_velocity).dot(forward)
		if closing < RAM_LEAST:
			continue
		_thrown[other] = RAM_APART
		var share := other.mass / (mass + other.mass)
		state.linear_velocity -= forward * closing * share * 0.6
		_throw.call_deferred(other, forward, closing, share)


## A third of its own weight, and on rails: this costs a good part of the speed.
func _ram_tram(state: PhysicsDirectBodyState3D, what: Node3D) -> void:
	var loose := what as TramWreck
	if loose and _thrown.has(loose):
		return
	var forward := -state.transform.basis.z
	var theirs := loose.linear_velocity if loose else -what.global_basis.z * (what as Tram).speed
	var closing := (state.linear_velocity - theirs).dot(forward)
	if closing < RAM_LEAST or what == _tram_hit:
		return
	if loose:
		_thrown[loose] = 0.35
	else:
		_tram_hit = what
	state.linear_velocity -= forward * closing * 0.36
	_shove_tram.call_deferred(what, forward, closing)


func _shove_tram(what: Node3D, forward: Vector3, closing: float) -> void:
	_tram_hit = null
	if not is_instance_valid(what):
		return
	var wreck := what as TramWreck
	if wreck == null:
		wreck = (what as Tram).service.derail(what)
		if wreck == null:
			return
		_thrown[wreck] = 0.35
		if driver:
			Events.crime_committed.emit(&"vandalism", global_position, 4.0)
	var at := to_global(Vector3(0, 0.8, -body_size.z * 0.5))
	var local := to_local(wreck.global_position)
	wreck.shove(forward, global_basis.x * (1.0 if local.x >= 0.0 else -1.0), closing, at)
	struck_wall = false
	impact.emit(closing * 0.6, at)
	damage.hit(closing * 0.3, at, -forward, wreck)


func _throw(other: Car, forward: Vector3, closing: float, share: float) -> void:
	if not is_instance_valid(other):
		return
	add_collision_exception_with(other)
	var local := to_local(other.global_position)
	var side := 1.0 if local.x >= 0.0 else -1.0
	var aside := global_basis.x * side
	# A little faster than the truck, or it would drive through it.
	var push := forward * closing * 1.06 + aside * clampf(closing * 0.3, 2.5, 9.0) + Vector3.UP * clampf(closing * 0.1, 0.8, 4.5)
	other.linear_velocity += push
	other.angular_velocity += Vector3.UP * -side * clampf(closing * 0.06, 0.3, 2.5) + forward * side * clampf(closing * 0.05, 0.2, 2.5)
	var at := to_global(Vector3(clampf(local.x, -body_size.x * 0.4, body_size.x * 0.4), 0.8, -body_size.z * 0.5))
	other.struck_wall = false
	other.impact.emit(closing, at)
	other.damage.hit(closing * 1.2, at, forward, self)
	struck_wall = false
	impact.emit(maxf(closing * share * 2.0, 2.0), at)
	damage.hit(closing * share, at, -forward, other)


func take_damage(info: DamageInfo) -> void:
	damage.take(info)


func _process(delta: float) -> void:
	for i in 4:
		var hub := model.wheels[i]
		var drop := travel - clampf(_compression[i], 0.0, travel)
		hub.position = _mounts[i] - Vector3(0, drop, 0)
		hub.rotation.y = -steer_angle * (spec.axles.x if i <= FRONT_RIGHT else spec.axles.y)
		model.spinners[i].rotate_x(-_spin[i] * delta)
	if model.steering:
		# The same turn as DriverPose gives the hands on the rim.
		var column := Basis(Vector3.RIGHT, deg_to_rad(spec.column))
		model.steering.basis = column * Basis(Vector3.BACK, clampf(-steer_angle * 1.1, -0.6, 0.6)) * column.inverse()


## Where to put a character playing the driving clip so the hips land in the seat and the back rests on it.
func seat_transform() -> Transform3D:
	var lean := Basis(Vector3.RIGHT, deg_to_rad(spec.recline))
	return global_transform * Transform3D(lean, spec.seat - lean * CLIP_HIPS)


func exit_position() -> Vector3:
	return global_transform * Vector3(-body_size.x * 0.5 - 0.75, 0.3, 0.1)


## True while someone is driving or the car is moving under power.
func is_running() -> bool:
	return not wrecked and flooded < 2.0 and (driver != null or engine_on or throttle > 0.0)


func is_reversing() -> bool:
	return _reversing


## How hard wheel i is sliding, 0 to 1, and where it touches the ground.
func wheel_slide(i: int) -> float:
	return _slide[i]


func wheel_contact(i: int) -> Vector3:
	return _contacts[i]
