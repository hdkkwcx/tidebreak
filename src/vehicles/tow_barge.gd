class_name TowBarge
extends RigidBody3D
## A lighter of thirty metres by nine, without an engine: it goes where a tug pulls it, and takes its time about stopping.

const LONG := 30.0
const WIDE := 9.0
const TALL := 3.0
const DRAFT := 1.35
const TONNES := 260.0
const AHEAD := Vector2(5200.0, 3600.0)  # newtons of drag for each metre per second, and for its square
const ACROSS := Vector2(30000.0, 52000.0)
const HEAVE := 3.0
const PADS: Array[Vector3] = [Vector3(0, 3.5, -14.2), Vector3(0, 3.5, 14.2)]  # where a hawser is made fast, at either end
const CARGO: Array[Array] = [  # [middle x, z, width, height, length], as the generator puts them
	[-2.3, -7.2, 3.4, 2.3, 3.2], [1.9, -7.6, 3.6, 1.7, 2.6], [2.1, -4.3, 2.8, 2.5, 2.9], [-2.4, -3.4, 2.9, 1.5, 3.0], [0.0, 2.6, 5.4, 2.1, 6.6], [-2.2, 9.0, 2.6, 2.0, 2.6], [2.0, 9.0, 1.8, 2.3, 2.3]]

var model: VehicleModel
## Ropes hold it where it lies, until `cast_off`.
var moored := false

var _berth := Transform3D.IDENTITY


static func create(paint := Color(0.10, 0.045, 0.03, 0.02)) -> TowBarge:
	var barge := TowBarge.new()
	barge.model = VehicleModel.new()
	barge.model.build(load("res://assets/vehicles/tow_barge.glb"), [] as Array[Vector3])
	barge.model.put(&"paint", paint)
	barge.add_child(barge.model)
	return barge


func _init() -> void:
	mass = TONNES * 1000.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 1.4, 0)
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.0
	collision_layer = 1 << 2
	collision_mask = 0b1101
	set_meta(&"underfoot", &"metal")


func _ready() -> void:
	add_to_group("barges")
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for x: float in [-WIDE * 0.5, WIDE * 0.5]:
		for end: float in [-1.0, 1.0]:
			points.append_array([Vector3(x, TALL, end * LONG * 0.5), Vector3(x, 1.35, end * LONG * 0.5), Vector3(x, 0, end * (LONG * 0.5 - 3.2))])
	hull.points = points
	_solid(hull, Vector3.ZERO)
	for one: Array in CARGO:
		var box := BoxShape3D.new()
		box.size = Vector3(one[2], one[3], one[4])
		_solid(box, Vector3(one[0], TALL + one[3] * 0.5, one[1]))


func _solid(shape: Shape3D, at: Vector3) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	add_child(node)


func moor() -> void:
	moored = true
	_berth = Transform3D(Basis(Vector3.UP, global_rotation.y), global_position)


func cast_off() -> void:
	moored = false


## The pad nearest to whoever pulls, in the lighter's own space.
func tow_point(from: Vector3) -> Vector3:
	return PADS[0] if from.z < 0.0 else PADS[1]


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var xf := state.transform
	var wet := 0.0
	for x: float in [-3.6, 3.6]:
		for z: float in [-11.0, 11.0]:
			var at := xf * Vector3(x, 0, z)
			var sunk := clampf((Sea.height(at.x, at.z) - at.y) / DRAFT, 0.0, 2.2)
			if sunk <= 0.0:
				continue
			wet += 0.25
			var arm := at - xf.origin
			var rising := state.get_velocity_at_local_position(arm).y
			state.apply_force(Vector3.UP * (mass * 9.8 * 0.25 * sunk - rising * mass * 0.25 * HEAVE), arm)
	var v := state.linear_velocity
	var bow := Vector3(-xf.basis.z.x, 0, -xf.basis.z.z).normalized()
	var side := bow.cross(Vector3.UP)
	var ahead := v.dot(bow)
	var across := v.dot(side)
	state.apply_central_force((-bow * (ahead * AHEAD.x + ahead * absf(ahead) * AHEAD.y) - side * (across * ACROSS.x + across * absf(across) * ACROSS.y)) * wet)
	var inertia := mass * (LONG * LONG + WIDE * WIDE) / 12.0
	var spin := state.angular_velocity
	# The water holds her straight behind what pulls her: the sides of the hull steer, like the feathers of an arrow.
	state.apply_torque(Vector3.UP * (-spin.y * 0.5 - clampf(across * ahead, -4.0, 4.0) * 0.006) * inertia * wet)
	state.apply_torque(-(spin - Vector3.UP * spin.y) * inertia * 0.5 * wet)
	state.apply_torque(xf.basis.y.cross(Vector3.UP) * mass * 9.8 * 2.0 * wet)
	if moored:
		var off := _berth.origin - xf.origin
		off.y = 0.0
		state.apply_central_force((off.limit_length(3.0) * 1.2 - Vector3(v.x, 0, v.z) * 1.1) * mass)
		var turn := (-xf.basis.z).signed_angle_to(-_berth.basis.z, Vector3.UP)
		state.apply_torque(Vector3.UP * (turn * 1.0 - spin.y) * inertia)
	var back := Sea.adrift(xf.origin.x, xf.origin.z, Boat.CURRENT_RANGE)
	if back != Vector3.ZERO:
		state.apply_central_force(back.normalized() * mass * minf(back.length() * 0.05, 2.0))
