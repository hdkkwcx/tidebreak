class_name CameraRig
extends Node3D
## Orbit camera for walking, aiming and driving. Follows the interpolated target every rendered frame.

const MOUSE_SENSITIVITY := 0.0024
const PAD_SPEED := Vector2(3.2, 2.2)
const CLEARANCE := 0.22
const TILT := 0.07  ## Share of a motorcycle's lean that the view takes up.
const OVER_LOAD := -0.25  ## How steeply it looks down with a trailer behind, to see the road over its roof.
const LONG := 5.5  ## Metres from which a vehicle needs the view further back.
const STEEP := 0.25  ## Looking down by more than this, the view may come out from under a low ceiling,
const FLAT := 0.18  ## as far as to this, which is clear of beams and lamps.
const CABIN := AABB(Vector3(-1.02, 0.55, -5.25), Vector3(2.04, 2.05, 10.5))  # room for the camera in a tram

static var look_scale := 1.0
static var look_invert := false

var target: Node3D
var car: Car: set = _set_car
var limp: CharacterRagdoll  # her body while she tumbles: the view goes along with it
var cabin: Node3D  # the tram or bus she rides in: the view moves and turns with it and stays between its walls
var cabin_room := CABIN
var _swell := 0.0
var aiming := false
var yaw := 0.0
var pitch := -0.18
var camera := Camera3D.new()

var _distance := 3.4
var _focus := Vector3.ZERO
var _since_look := 10.0
var _climb := Vector2.ZERO  # recoil still to come, yaw and pitch
var _punch := 0.0
var _punch_side := 1.0
var _tilt := 0.0  # with a motorcycle, a little
var _cabin_was := Transform3D.IDENTITY
var _cabin_now := Transform3D.IDENTITY
var _in_cabin := false
var _stand_off := false  # she has just got into something long
var _ducked := 0.0  # how much flatter than her own look the view is
var _probe := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	add_child(camera)
	camera.near = 0.08
	camera.far = 4000.0
	_probe.radius = CLEARANCE
	_query.shape = _probe
	_query.collision_mask = 1
	if target:
		_focus = target.global_position + Vector3.UP * 1.5


## Nearly as far off as it will be, or it starts out inside a lorry's box.
func _set_car(next: Car) -> void:
	_stand_off = next != null and next != car and next is not Boat and next is not Aircraft and next.whole_length() > LONG
	car = next


## Follows the cabin before anything else, so that nothing trails behind it.
func _ride() -> void:
	if cabin == null:
		_in_cabin = false
		return
	_cabin_now = cabin.get_global_transform_interpolated()
	if _in_cabin:
		var by := _cabin_now * _cabin_was.affine_inverse()
		_focus = by * _focus
		yaw = wrapf(yaw + by.basis.get_euler().y, -PI, PI)
	_cabin_was = _cabin_now
	_in_cabin = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var scale := 0.55 if aiming else 1.0
		_look(-event.screen_relative * MOUSE_SENSITIVITY * scale)


func _look(amount: Vector2) -> void:
	amount *= look_scale
	if look_invert:
		amount.y = -amount.y
	yaw = wrapf(yaw + amount.x, -PI, PI)
	pitch = clampf(pitch + amount.y, -1.25, 0.85)
	_since_look = 0.0


## A shot: the aim climbs over the next few frames, and the view itself is knocked back and settles again.
func kick(amount: float) -> void:
	_climb += Vector2(randf_range(-0.4, 0.4), 1.0) * amount
	_punch = minf(_punch + amount * 22.0, 1.3)
	_punch_side = -_punch_side


func _recoil(delta: float) -> void:
	var share := 1.0 - exp(-38.0 * delta)
	yaw += _climb.x * share
	pitch = clampf(pitch + _climb.y * share, -1.25, 0.85)
	_climb -= _climb * share
	_punch *= exp(-11.0 * delta)
	# Along and about the line of sight only, so the crosshair stays true.
	camera.position.z = _punch * 0.055
	_tilt = lerpf(_tilt, -(car as Bike).lean * TILT if car is Bike and not (car as Bike).fallen else 0.0, 1.0 - exp(-5.0 * delta))
	camera.rotation.z = _punch * 0.011 * _punch_side + _tilt


func _process(delta: float) -> void:
	if target == null:
		return
	_recoil(delta)
	_ride()
	_since_look += delta
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length_squared() > 0.0:
		_look(-stick * PAD_SPEED * delta * (0.5 if aiming else 1.0))

	var wanted_distance := 3.3
	var wanted_fov := 62.0
	var shoulder := 0.42
	var focus: Vector3
	if car:
		var xf := car.get_global_transform_interpolated()
		focus = xf.origin + Vector3.UP * 1.45
		wanted_distance = 6.4 + clampf(car.speed * 0.03, 0.0, 1.6)
		if car is not Boat:  # over and behind a lorry's load box, not up against it
			wanted_distance += maxf(car.whole_length() - LONG, 0.0) * (1.3 if car.whole_length() == car.body_size.z else 1.5)
			focus.y += maxf(car.body_size.y - 2.3, 0.0) * (2.0 if car.body_size.y < 8.0 else 0.62)
			if car.body_size.y > 8.0:  # taller than wide: back, until one sees what stands between its legs
				wanted_distance += 9.0
		if car is Bike:  # small, so nearer, and lower
			focus = xf.origin + Vector3.UP * 1.3
			wanted_distance = 4.3 + clampf(car.speed * 0.035, 0.0, 1.9)
		if car is Boat:  # further off for a longer hull, and steady while the boat bobs
			_swell = lerpf(_swell, xf.origin.y, 1.0 - exp(-2.5 * delta)) if absf(_swell - xf.origin.y) < 3.0 else xf.origin.y
			focus.y = _swell + 2.1 + maxf(car.spec.draft - 0.66, 0.0) * 2.6
			wanted_distance += (car.body_size.z - 4.4) * 0.8
		if car is Aircraft:
			var craft := car as Aircraft
			focus = xf.origin + Vector3.UP * (craft.flight().rotor_hub.y * 0.8)
			if craft.arms:  # it has to see past itself
				focus.y += 2.3
			wanted_distance = craft.body_size.z * 1.05 + 3.2 + clampf(absf(car.speed) * 0.05, 0.0, 3.5)
		wanted_fov = 64.0 + clampf(absf(car.speed) * 0.32, 0.0, 16.0) + car.burn * 7.0
		shoulder = 0.0
		if _since_look > 1.4 and (car.linear_velocity.length() > 3.0 or car is Aircraft and absf(car.steer) > 0.1):
			# Settle behind the direction of travel, so slides stay readable.
			var travel := car.linear_velocity.normalized().lerp(-xf.basis.z, 0.45)
			var hauls := car is Tractor and (car as Tractor).trailer != null
			if car.speed < -1.0:  # backwards the trailer goes first, so the view stays square behind its doors
				travel = -(car as Tractor).trailer.global_basis.z if hauls else -xf.basis.z
			if car is Aircraft:  # it may drift any way it likes: the view keeps to its nose
				travel = -xf.basis.z
			var weight := 1.0 - exp(-2.8 * delta)
			yaw = lerp_angle(yaw, atan2(-travel.x, -travel.z), weight)
			var tilt := OVER_LOAD if hauls else -0.17
			if car is Aeroplane:  # it goes where it looks: see the ground come up, and the sky when it climbs
				tilt = clampf(-0.14 + atan2(car.linear_velocity.y, maxf(car.speed, 8.0)) * 0.7, -0.55, 0.12)
			pitch = lerpf(pitch, tilt, weight)
	elif is_instance_valid(limp):
		focus = limp.position_now() + Vector3.UP * 0.7
		wanted_distance = 4.2
	else:
		focus = target.get_global_transform_interpolated().origin + Vector3.UP * 1.52
		if aiming:
			wanted_distance = 1.5
			wanted_fov = 48.0
			shoulder = 0.55
		elif cabin:
			wanted_distance = 2.2
			wanted_fov = 70.0
			shoulder = 0.3

	_focus = focus if car else _focus.lerp(focus, 1.0 - exp(-22.0 * delta))
	if _focus.distance_to(focus) > 4.0:
		_focus = focus
	# On deck the ship is in the way too. Elsewhere a car may come between: that is over in a moment.
	_query.collision_mask = 0b101 if car == null and target is Player and (target as Player).on_deck else 1
	if _stand_off:
		_stand_off = false
		_distance = wanted_distance
		_ducked = _flatter(wanted_distance)
	_ducked = lerpf(_ducked, _flatter(wanted_distance) if car else 0.0, 1.0 - exp(-6.0 * delta))
	var look := Basis.from_euler(Vector3(pitch + _ducked, yaw, 0.0))
	var pivot := _focus + look.x * shoulder * _clear_fraction(_focus, look.x * shoulder)
	var clear := wanted_distance * _clear_fraction(pivot, look.z * wanted_distance)
	# Pull in at once when blocked, ease back out when clear.
	_distance = clear if clear < _distance else lerpf(_distance, clear, 1.0 - exp(-5.0 * delta))
	global_transform = Transform3D(look, pivot + look.z * _distance)
	camera.fov = lerpf(camera.fov, wanted_fov, 1.0 - exp(-7.0 * delta))


## How much flatter to look at a long vehicle from above, where a ceiling would press the view down on its roof.
func _flatter(reach: float) -> float:
	if pitch > -STEEP or car is Boat or car is Aircraft or car.whole_length() <= LONG:
		return 0.0
	var best := 0.0
	var most := 0.0
	for share: float in [0.0, 0.35, 0.7, 1.0]:
		var by := (-FLAT - pitch) * share
		var clear := _clear_fraction(_focus, Basis.from_euler(Vector3(pitch + by, yaw, 0.0)).z * reach)
		if clear > 0.95:
			return by
		if clear > most + 0.05:
			most = clear
			best = by
	return best


func _clear_fraction(from: Vector3, motion: Vector3) -> float:
	if motion.is_zero_approx():
		return 1.0
	if _in_cabin:
		var into := _cabin_now.affine_inverse()
		var p := into * from
		if cabin_room.has_point(p):
			# The bodies of a moving tram are a tick ahead of what is drawn, so its walls are worked out instead.
			var way := into.basis * motion
			var share := 1.0
			for axis in 3:
				if absf(way[axis]) > 0.0001:
					share = minf(share, ((cabin_room.end[axis] if way[axis] > 0.0 else cabin_room.position[axis]) - p[axis]) / way[axis])
			return maxf(share, 0.0)
	_query.transform = Transform3D(Basis.IDENTITY, from)
	_query.motion = motion
	return get_world_3d().direct_space_state.cast_motion(_query)[0]


## Movement input turned into a world direction relative to the view.
func planar(input: Vector2) -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3(input.x, 0.0, input.y)
