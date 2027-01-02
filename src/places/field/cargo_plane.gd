class_name CargoPlane
extends AnimatableBody3D
## The cargo plane of Sollen Field. It comes in from the south on a timetable, rolls out, taxies to its stand, unloads, and leaves the way it
## came. On the ground it moves like something on rails but looks where it goes: it brakes for whatever stands in its way, and shot at
## enough it stays where it is. Standing, it can be taken: from then on it is an Aeroplane, see FieldTimetable.take().

signal halted  ## Held up on the ground for good: by damage, or by something that does not move.
signal landed
signal left

enum Leg { APPROACH, TAXI_IN, STAND, TAXI_OUT, ROLL, CLIMB }

const SPEC := "res://assets/vehicles/goosander.tres"
const FLYING := 62.0  # metres per second at which it lands and lifts
const TAXI := 9.0
const SLOPE := 0.056  # of the way in
const CLIMB_SLOPE := 0.13
const FAR_OUT := 3600.0  # metres from the touchdown where it appears and disappears
const TOUCHDOWN := 640.0  # z on the island
const BRAKING := 3.1
const PUSH := 2.6
const LOOKS := 14.0  # metres before the nose that must be free at the very least
const STAND := Vector2(-6.0, -100.0)
const TOUGH := 420.0  # damage it takes on the ground before the crew gives up
const HELD_FOR := 9.0
const RAMP_DOWN := 0.6  # radians from shut to resting on the ground

var leg := Leg.APPROACH
var speed := FLYING
var damage := 0.0
var is_halted := false
var spec: AircraftSpec
var model := VehicleModel.new()

var _path: Curve3D
var _along := 0.0
var _held := 0.0
var _high := 0.0  # over the path, while in the air
var _pitch := 0.0
var _turn := 0.0
var _props: Array[MeshInstance3D] = []
var _discs: Array[MeshInstance3D] = []
var _spin := 0.0
var _power := 1.0
var _ramp := 0.0
var _drone: AudioStreamPlayer3D
var _look := PhysicsShapeQueryParameters3D.new()
var _look_wait := 0.0
var _blocked := false


func _init() -> void:
	spec = load(SPEC)


func _ready() -> void:
	add_to_group("cargo_plane")
	collision_layer = 0b101  # solid as a wall, and a vehicle to whoever looks for one
	collision_mask = 0
	sync_to_physics = false
	model.build(spec.model, spec.wheel_positions)
	add_child(model)
	model.put(&"paint", spec.paints[0])
	for points in model.hulls:
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		var collider := CollisionShape3D.new()
		collider.shape = shape
		add_child(collider)
	for id: StringName in [&"PropL", &"PropR"]:
		var prop: MeshInstance3D = model.extras.get(id)
		_props.append(prop)
		var disc := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * 3.9
		disc.mesh = plane
		disc.material_override = Helicopter.disc_look(5)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.position = prop.position
		disc.rotation.x = PI * 0.5
		add_child(disc)
		_discs.append(disc)
	var box := BoxShape3D.new()
	box.size = Vector3(9.0, 1.6, 1.0)
	_look.shape = box
	_look.collision_mask = 0b110
	_look.exclude = [get_rid()]
	_place()
	reset_physics_interpolation()


## Puts it at the beginning of a leg.
func begin(on: Leg) -> void:
	leg = on
	_along = 0.0
	_held = 0.0
	match leg:
		Leg.APPROACH:
			speed = FLYING
			_high = FAR_OUT * SLOPE
			_path = _line([Vector2(190, TOUCHDOWN + FAR_OUT), Vector2(190, -300), Vector2(60, -300)], 28.0)
		Leg.TAXI_IN:
			speed = minf(speed, TAXI)
			_path = _line([Vector2(60, -300), Vector2(60, STAND.y), STAND], 24.0)
		Leg.STAND:
			speed = 0.0
			_path = _line([Vector2(60, STAND.y), STAND], 0.0)
			_along = _path.get_baked_length()
		Leg.TAXI_OUT:
			speed = 0.0
			_path = _line([STAND, Vector2(-40, STAND.y), Vector2(-40, -36), Vector2(60, -36), Vector2(60, 930), Vector2(190, 930), Vector2(190, 860)], 22.0)
		Leg.ROLL:
			speed = minf(speed, TAXI)
			_path = _line([Vector2(190, 860), Vector2(190, -FAR_OUT)], 0.0)
		Leg.CLIMB:
			pass  # on along the same line


static func _line(points: Array, radius: float) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 2.0
	for i in points.size():
		var p: Vector2 = points[i]
		if radius <= 0.0 or i == 0 or i == points.size() - 1:
			curve.add_point(_on_ground(p))
			continue
		var back: Vector2 = (points[i - 1] as Vector2) - p
		var on: Vector2 = (points[i + 1] as Vector2) - p
		var r := minf(radius, minf(back.length(), on.length()) * 0.49)
		# A quarter circle, near enough: handles of 0.55 of the radius.
		curve.add_point(_on_ground(p + back.normalized() * r), Vector3.ZERO, _flat(-back.normalized() * r * 0.55))
		curve.add_point(_on_ground(p + on.normalized() * r), _flat(-on.normalized() * r * 0.55), Vector3.ZERO)
	return curve


static func _on_ground(p: Vector2) -> Vector3:
	var at := SollenMap.at(p)
	return Vector3(at.x, SollenMap.LEVEL + Airfield.TOP, at.y)


static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


func _physics_process(delta: float) -> void:
	_drive(delta)
	_along += speed * delta
	if _along >= _path.get_baked_length() - 0.05 and leg != Leg.STAND:
		_next()
		if is_queued_for_deletion():
			return
	_place()


func _next() -> void:
	match leg:
		Leg.APPROACH: begin(Leg.TAXI_IN)
		Leg.TAXI_IN: begin(Leg.STAND)
		Leg.TAXI_OUT: begin(Leg.ROLL)
		_:
			left.emit()
			queue_free()


func is_on_ground() -> bool:
	return _high < 0.3


## Metres it needs to stop.
func _room() -> float:
	return speed * speed / (2.0 * BRAKING) + LOOKS


func _drive(delta: float) -> void:
	var goal := TAXI
	var push := 1.2
	var to_end := _path.get_baked_length() - _along
	match leg:
		Leg.APPROACH:
			var to_touch := FAR_OUT - _along
			_high = maxf(to_touch, 0.0) * SLOPE
			if to_touch > 0.0:
				goal = FLYING
			elif not has_meta(&"down"):
				set_meta(&"down", true)
				AudioDirector.play_moment(&"tyre_squeal", global_position, RotorSound.TOUCHES * 1.5, -4.0)
				landed.emit()
		Leg.TAXI_IN:
			goal = minf(TAXI, sqrt(maxf(to_end, 0.0) * 1.2) + 0.4)
		Leg.STAND:
			goal = 0.0
		Leg.ROLL:
			goal = FLYING + 24.0
			push = PUSH
			if speed >= FLYING:
				leg = Leg.CLIMB
		Leg.CLIMB:
			goal = FLYING + 30.0
			push = PUSH * 0.6
			_high += speed * CLIMB_SLOPE * delta * clampf(_high / 6.0 + 0.25, 0.0, 1.0)
	if _high <= 0.0 or leg == Leg.TAXI_IN or leg == Leg.TAXI_OUT or leg == Leg.ROLL:
		_high = 0.0
		_watch(delta)
		if _blocked or is_halted:
			goal = 0.0
	_held = _held + delta if speed < 0.2 and leg != Leg.STAND and _blocked else maxf(_held - delta, 0.0)
	if _held > HELD_FOR and not is_halted:
		give_up()
	if speed < goal:
		speed = minf(speed + push * delta, goal)
	else:
		speed = maxf(speed - (BRAKING if speed > TAXI + 1.0 or goal < 0.1 else 1.4) * delta, goal)
	var wanted := 0.0 if leg == Leg.STAND or is_halted else 0.55 if speed < TAXI + 1.0 and leg != Leg.ROLL else 1.0
	_power = move_toward(_power, wanted, delta * (0.25 if wanted > _power else 0.12))
	_ramp = move_toward(_ramp, 1.0 if (leg == Leg.STAND or is_halted and speed < 0.1) and _power < 0.1 else 0.0, delta * 0.2)


## Is anything in the way, as far as it needs to stop?
func _watch(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.2
	if speed < 0.1 and leg == Leg.STAND:
		_blocked = false
		return
	var reach := _room()
	(_look.shape as BoxShape3D).size = Vector3(7.0 if speed < 20.0 else 5.0, 1.6, reach)
	var nose := global_transform * Vector3(0, 1.5, -10.6 - reach * 0.5)
	_look.transform = Transform3D(global_basis.orthonormalized(), nose)
	_blocked = false
	for hit in get_world_3d().direct_space_state.intersect_shape(_look, 8):
		var body := hit.collider as Node3D
		if body == null or body is Soldier and speed < TAXI + 1.0 and body.global_position.distance_to(global_position) > 14.0:
			continue  # they see it coming
		_blocked = true
		break
	if leg == Leg.ROLL and speed > FLYING * 0.8:
		_blocked = false  # too late to stop


func give_up() -> void:
	if is_halted:
		return
	is_halted = true
	halted.emit()


func take_damage(info: DamageInfo) -> void:
	damage += info.amount
	if damage > TOUGH and is_on_ground() and not is_halted:
		AudioDirector.play_at(&"impact_heavy_real", info.position)
		give_up()


func _place() -> void:
	var at := _path.sample_baked(_along)
	var on := _path.sample_baked(minf(_along + 4.0, _path.get_baked_length()))
	var from := _path.sample_baked(maxf(_along - 4.0, 0.0))
	var way := on - from
	var climbs := 0.0
	if _high > 0.0:
		climbs = 0.075 if leg == Leg.CLIMB else lerpf(0.05, -0.02, clampf(_high / 40.0, 0.0, 1.0))
	_pitch = lerpf(_pitch, climbs, 0.02)
	global_transform = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, _pitch), at + Vector3.UP * _high)


func _process(delta: float) -> void:
	_spin = wrapf(_spin + _power * 17.0 * TAU * delta, 0.0, TAU)
	var blur := smoothstep(0.2, 0.55, _power)
	for i in 2:
		_props[i].rotation.z = _spin
		_props[i].visible = blur < 0.98
		_discs[i].visible = blur > 0.02
		var look := _discs[i].material_override as ShaderMaterial
		look.set_shader_parameter(&"blur", blur)
		look.set_shader_parameter(&"turn", fmod(Time.get_ticks_msec() * 0.0034, TAU))
	var gear: MeshInstance3D = model.extras.get(&"Gear")
	if gear:
		gear.visible = _high < 90.0
	var ramp: MeshInstance3D = model.extras.get(&"Ramp")
	if ramp:
		ramp.rotation.x = _ramp * RAMP_DOWN
	if _power > 0.03 and not is_instance_valid(_drone):
		_drone = AudioDirector.play_on(&"propellers", self)
	elif _power <= 0.03 and is_instance_valid(_drone):
		AudioDirector.stop_on(_drone, 1.0)
		_drone = null
	if is_instance_valid(_drone):
		_drone.pitch_scale = lerpf(0.45, 1.0, _power)
		_drone.volume_db = float(AudioDirector.sound_info(&"propellers").volume) + linear_to_db(maxf(_power, 0.02))


func _exit_tree() -> void:
	if is_instance_valid(_drone):
		AudioDirector.stop_on(_drone)
